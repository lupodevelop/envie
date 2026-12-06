/// Minimal `.env` loader for `envie`.
///
/// Supports optional, required, and override file loading.
import envie
import envie/error
import envie/parse
import envie/schema
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result

pub type DotenvSource {
  Override(path: String)
  Optional(path: String)
  Required(path: String)
}

pub fn override(path: String) -> DotenvSource {
  Override(path)
}

pub fn optional(path: String) -> DotenvSource {
  Optional(path)
}

pub fn required(path: String) -> DotenvSource {
  Required(path)
}

pub fn parse(
  content: String,
) -> Result(List(#(String, String)), List(error.ParseError)) {
  parse.parse_dotenv(content)
}

pub fn parse_file(
  path: String,
) -> Result(List(#(String, String)), error.LoadError) {
  case do_read_file(path) {
    Ok(content) ->
      case parse.parse_dotenv(content) {
        Ok(vars) -> Ok(vars)
        Error(errors) -> Error(error.ParseError(errors))
      }
    Error(_) -> Error(error.FileNotFound(path))
  }
}

pub type LoadSchemaError {
  LoadError(error.LoadError)
  ConfigError(error.Error)
}

pub fn load(sources: List(DotenvSource)) -> Result(Nil, error.LoadError) {
  case vars_from_sources(sources) {
    Ok(vars) -> Ok(set_env(vars))
    Error(err) -> Error(err)
  }
}

pub fn load_schema(
  source: DotenvSource,
  schema: schema.Schema(a),
) -> Result(a, LoadSchemaError) {
  load_schema_from([source], schema)
}

pub fn load_schema_from(
  sources: List(DotenvSource),
  schema: schema.Schema(a),
) -> Result(a, LoadSchemaError) {
  case vars_from_sources(sources) {
    Ok(vars) ->
      with_temp_env(vars, fn() {
        schema.load(schema)
        |> result.map_error(fn(err) { ConfigError(err) })
      })
    Error(err) -> Error(LoadError(err))
  }
}

// -- internal helpers -------------------------------------------------------

fn vars_from_source(
  source: DotenvSource,
) -> Result(List(#(String, String)), error.LoadError) {
  case source {
    Override(path) -> parse_file(path)
    Optional(path) ->
      case do_read_file(path) {
        Ok(content) ->
          case parse.parse_dotenv(content) {
            Ok(vars) -> Ok(vars)
            Error(errors) -> Error(error.ParseError(errors))
          }
        Error(_) -> Ok([])
      }
    Required(path) -> parse_file(path)
  }
}

/// Collect the variables to set, in source order, so a later file wins over
/// an earlier one. Only `Override` sources may replace a variable that was
/// already in the environment before loading; this runs before anything is
/// set, so `envie.get` sees that original environment.
fn vars_from_sources(
  sources: List(DotenvSource),
) -> Result(List(#(String, String)), error.LoadError) {
  list.try_map(sources, fn(source) {
    use vars <- result.map(vars_from_source(source))
    case source {
      Override(_) -> vars
      Optional(_) | Required(_) ->
        list.filter(vars, fn(pair) { result.is_error(envie.get(pair.0)) })
    }
  })
  |> result.map(list.flatten)
}

fn with_temp_env(
  a: List(#(String, String)),
  f: fn() -> Result(b, LoadSchemaError),
) -> Result(b, LoadSchemaError) {
  let original = save_env(a)
  set_env(a)
  let result = rescue(f)
  restore_env(original)
  case result {
    Ok(value) -> value
    Error(msg) -> panic as msg
  }
}

fn save_env(vars: List(#(String, String))) -> List(#(String, Option(String))) {
  vars
  |> list.map(fn(pair) {
    let #(name, _) = pair
    let original = case envie.get(name) {
      Ok(value) -> Some(value)
      Error(_) -> None
    }
    #(name, original)
  })
}

fn set_env(vars: List(#(String, String))) -> Nil {
  list.each(vars, fn(pair) {
    let #(name, value) = pair
    envie.set(name, value)
  })
}

fn restore_env(saved: List(#(String, Option(String)))) -> Nil {
  list.each(saved, fn(pair) {
    let #(name, maybe_value) = pair
    case maybe_value {
      Some(value) -> envie.set(name, value)
      None -> envie.unset(name)
    }
  })
}

@external(erlang, "envie_ffi", "rescue")
@external(javascript, "../envie_ffi.mjs", "rescue")
fn rescue(f: fn() -> a) -> Result(a, String)

@external(erlang, "envie_ffi", "read_file")
@external(javascript, "../envie_ffi.mjs", "read_file")
fn do_read_file(path: String) -> Result(String, Nil)
