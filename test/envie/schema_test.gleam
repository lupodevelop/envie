import envie/decode
import envie/inspect
import envie/schema
import envie/testing
import gleeunit/should
import gleam/option.{None, Some}

pub type Config {
  Config(port: Int, debug: Bool)
}

pub fn field_parses_test() {
  testing.with_env([#("PORT", "8080")], fn() {
    let field = schema.field("PORT", decode.int())
    let assert Ok(port) = schema.load_field(field)
    port |> should.equal(8080)
  })
}

pub fn missing_default_test() {
  testing.isolated(fn() {
    let field = schema.default(schema.field("PORT", decode.int()), 3000)
    let assert Ok(port) = schema.load_field(field)
    port |> should.equal(3000)
  })
}

pub fn optional_field_test() {
  testing.isolated(fn() {
    let field = schema.optional(schema.field("OPTIONAL_PORT", decode.int()))
    let assert Ok(maybe_port) = schema.load_field(field)
    maybe_port |> should.equal(None)
  })
}

pub fn aggregate_config_test() {
  testing.with_env([#("PORT", "8080"), #("DEBUG", "true")], fn() {
    let config_schema = schema.build2(
      schema.default(schema.field("PORT", decode.int()), 3000),
      schema.default(schema.field("DEBUG", decode.bool()), False),
      fn(port, debug) {
        Config(port, debug)
      },
    )

    let assert Ok(config) = schema.load(config_schema)
    config.port |> should.equal(8080)
    config.debug |> should.equal(True)
  })
}

pub fn inspect_snapshot_test() {
  testing.with_env([#("PORT", "8080")], fn() {
    let field = schema.secret(schema.field("PORT", decode.int()))
    let config_schema = schema.build1(field)
    let inspect_data = inspect.snapshot(config_schema)

    let assert [inspect_field] = inspect_data.fields
    inspect_field.name |> should.equal("PORT")
    inspect_field.value |> should.equal(Some("********"))
    inspect_field.secret |> should.equal(True)
    inspect_field.used_default |> should.equal(False)
  })
}

pub fn inspect_load_with_trace_test() {
  testing.isolated(fn() {
    let field = schema.default(schema.field("PORT", decode.int()), 3000)
    let config_schema = schema.build1(field)
    let assert Ok(result) = inspect.load_with_trace(config_schema)
    let #(config, inspect_data) = result

    config |> should.equal(3000)
    let assert [inspect_field] = inspect_data.fields
    inspect_field.name |> should.equal("PORT")
    inspect_field.used_default |> should.equal(True)
  })
}

pub fn schema_fields_metadata_test() {
  testing.isolated(fn() {
    let field = schema.default(schema.field("PORT", decode.int()), 3000)
    let config_schema = schema.build1(field)

    let field_meta: schema.FieldMeta = 
      case schema.fields(config_schema) {
        [field, ..] -> field
        _ -> panic as "expected exactly one field"
      }

    field_meta.name |> should.equal("PORT")
    field_meta.optional |> should.equal(False)
    field_meta.has_default |> should.equal(True)
  })
}
