/// A small schema builder for environment-based config.
///
/// It reuses `envie/decode` for parsing and validation and keeps the API explicit.
import envie
import envie/decode
import envie/error
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string

const mask = "********"

pub type FieldMeta {
  FieldMeta(name: String, optional: Bool, has_default: Bool, secret: Bool)
}

pub type InspectField {
  InspectField(
    name: String,
    value: Option(String),
    used_default: Bool,
    optional: Bool,
    secret: Bool,
    error: Option(error.Error),
  )
}

pub type Field(a) {
  Field(
    meta: FieldMeta,
    run: fn() -> Result(a, error.Error),
    trace: fn() -> InspectField,
  )
}

pub type Schema(a) {
  Schema(
    fields: List(FieldMeta),
    run: fn() -> Result(a, error.Error),
    trace: fn() -> List(InspectField),
  )
}

pub fn field(name: String, decoder: decode.Decoder(a)) -> Field(a) {
  Field(
    FieldMeta(name, False, False, False),
    fn() {
      case envie.get(name) {
        Ok(value) -> decode_value(name, decoder, value)
        Error(_) -> Error(error.Missing(name))
      }
    },
    fn() {
      case envie.get(name) {
        Ok(value) ->
          case decoder.run(value) {
            Ok(_) ->
              InspectField(
                name,
                Some(mask_value(value, False)),
                False,
                False,
                False,
                None,
              )
            Error(reason) ->
              InspectField(
                name,
                Some(mask_value(value, False)),
                False,
                False,
                False,
                Some(error.InvalidValue(
                  name: name,
                  value: value,
                  reason: reason,
                )),
              )
          }
        Error(_) -> InspectField(name, None, False, False, False, None)
      }
    },
  )
}

/// Mark a field as secret: its value is masked in inspection data and
/// removed from `InvalidValue` errors, including the decoder's reason.
pub fn secret(field: Field(a)) -> Field(a) {
  Field(
    FieldMeta(
      field.meta.name,
      field.meta.optional,
      field.meta.has_default,
      True,
    ),
    fn() { field.run() |> result.map_error(redact) },
    fn() {
      let trace = field.trace()
      InspectField(
        trace.name,
        case trace.value {
          Some(_) -> Some(mask)
          None -> None
        },
        trace.used_default,
        trace.optional,
        True,
        option.map(trace.error, redact),
      )
    },
  )
}

pub fn default(field: Field(a), value: a) -> Field(a) {
  Field(
    FieldMeta(field.meta.name, field.meta.optional, True, field.meta.secret),
    fn() {
      case field.run() {
        Ok(v) -> Ok(v)
        Error(error.Missing(_)) -> Ok(value)
        Error(err) -> Error(err)
      }
    },
    fn() {
      let trace = field.trace()
      case trace.value {
        Some(_) -> trace
        None ->
          InspectField(
            trace.name,
            Some(mask_value("<default>", trace.secret)),
            True,
            trace.optional,
            trace.secret,
            None,
          )
      }
    },
  )
}

pub fn optional(field: Field(a)) -> Field(Option(a)) {
  Field(
    FieldMeta(field.meta.name, True, field.meta.has_default, field.meta.secret),
    fn() {
      case field.run() {
        Ok(value) -> Ok(Some(value))
        Error(error.Missing(_)) -> Ok(None)
        Error(err) -> Error(err)
      }
    },
    fn() {
      let trace = field.trace()
      InspectField(
        trace.name,
        trace.value,
        trace.used_default,
        True,
        trace.secret,
        trace.error,
      )
    },
  )
}

pub fn build1(field: Field(a)) -> Schema(a) {
  Schema([field.meta], fn() { run_field(field) }, fn() { [trace_field(field)] })
}

pub fn load_field(field: Field(a)) -> Result(a, error.Error) {
  run_field(field)
}

pub fn build2(
  first: Field(a),
  second: Field(b),
  build: fn(a, b) -> c,
) -> Schema(c) {
  Schema(
    [first.meta, second.meta],
    fn() {
      case run_field(first) {
        Ok(a) ->
          case run_field(second) {
            Ok(b) -> Ok(build(a, b))
            Error(err) -> Error(err)
          }
        Error(err) -> Error(err)
      }
    },
    fn() { [trace_field(first), trace_field(second)] },
  )
}

pub fn build3(
  first: Field(a),
  second: Field(b),
  third: Field(c),
  build: fn(a, b, c) -> d,
) -> Schema(d) {
  Schema(
    [first.meta, second.meta, third.meta],
    fn() {
      case run_field(first) {
        Ok(a) ->
          case run_field(second) {
            Ok(b) ->
              case run_field(third) {
                Ok(c) -> Ok(build(a, b, c))
                Error(err) -> Error(err)
              }
            Error(err) -> Error(err)
          }
        Error(err) -> Error(err)
      }
    },
    fn() { [trace_field(first), trace_field(second), trace_field(third)] },
  )
}

pub fn map2(
  first: Field(a),
  second: Field(b),
  build: fn(a, b) -> c,
) -> Schema(c) {
  build2(first, second, build)
}

pub fn load(schema: Schema(a)) -> Result(a, error.Error) {
  schema.run()
}

pub fn fields(schema: Schema(a)) -> List(FieldMeta) {
  schema.fields
}

pub fn inspect_fields(schema: Schema(a)) -> List(InspectField) {
  schema.trace()
}

// -- internal helpers -------------------------------------------------------

fn run_field(field: Field(a)) -> Result(a, error.Error) {
  field.run()
}

fn trace_field(field: Field(a)) -> InspectField {
  field.trace()
}

fn decode_value(
  name: String,
  decoder: decode.Decoder(a),
  raw: String,
) -> Result(a, error.Error) {
  case decoder.run(raw) {
    Ok(value) -> Ok(value)
    Error(reason) ->
      Error(error.InvalidValue(name: name, value: raw, reason: reason))
  }
}

fn mask_value(value: String, secret: Bool) -> String {
  case secret {
    True -> mask
    False -> value
  }
}

/// Decoders often repeat the raw value in their reason, so it is masked there
/// too. An empty value is left alone: there is nothing to hide and replacing
/// "" would put the mask between every character.
fn redact(err: error.Error) -> error.Error {
  case err {
    error.InvalidValue(name:, value: "", reason:) ->
      error.InvalidValue(name:, value: mask, reason:)
    error.InvalidValue(name:, value:, reason:) ->
      error.InvalidValue(
        name:,
        value: mask,
        reason: string.replace(reason, value, mask),
      )
    _ -> err
  }
}
