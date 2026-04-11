import envie
import envie/decode
import envie/dotenv
import envie/error
import envie/schema
import envie/testing
import gleeunit/should

pub fn parse_simple_dotenv_test() {
  let assert Ok(vars) = dotenv.parse("PORT=8080\nDEBUG=true")
  vars |> should.equal([#("PORT", "8080"), #("DEBUG", "true")])
}

pub fn parse_quoted_value_test() {
  let assert Ok(vars) =
    dotenv.parse("DB_PASSWORD='hunter2'\nAPI_KEY=\"sk-123\"")
  vars |> should.equal([#("DB_PASSWORD", "hunter2"), #("API_KEY", "sk-123")])
}

pub fn load_schema_override_test() {
  // This fixture file should exist with PORT=9090
  let source = dotenv.override("test/fixtures/dotenv_basic.env")
  let schema = schema.build1(schema.field("PORT", decode.int()))

  testing.with_env([#("PORT", "8080")], fn() {
    let assert Ok(port) = dotenv.load_schema(source, schema)
    port |> should.equal(9090)
  })
}

pub fn load_schema_optional_missing_test() {
  let source = dotenv.optional("test/fixtures/does_not_exist.env")
  let schema =
    schema.build1(schema.default(schema.field("PORT", decode.int()), 3000))

  testing.isolated(fn() {
    let assert Ok(port) = dotenv.load_schema(source, schema)
    port |> should.equal(3000)
  })
}

pub fn load_schema_required_missing_test() {
  let source = dotenv.required("test/fixtures/does_not_exist.env")
  let schema = schema.build1(schema.field("PORT", decode.int()))

  let assert Error(err) = dotenv.load_schema(source, schema)
  case err {
    dotenv.LoadError(error.FileNotFound(path)) ->
      path |> should.equal("test/fixtures/does_not_exist.env")
    _ -> panic as "expected FileNotFound error"
  }
}

pub fn load_sources_override_test() {
  let sources = [
    dotenv.optional("test/fixtures/does_not_exist.env"),
    dotenv.required("test/fixtures/dotenv_basic.env"),
    dotenv.override("test/fixtures/dotenv_override.env"),
  ]

  testing.isolated(fn() {
    let assert Ok(_) = dotenv.load(sources)
    let assert Ok(value) = envie.get("PORT")
    value |> should.equal("9091")
  })
}

pub fn load_schema_from_sources_override_test() {
  let sources = [
    dotenv.required("test/fixtures/dotenv_basic.env"),
    dotenv.override("test/fixtures/dotenv_override.env"),
  ]
  let schema = schema.build1(schema.field("PORT", decode.int()))

  testing.with_env([#("PORT", "8080")], fn() {
    let assert Ok(port) = dotenv.load_schema_from(sources, schema)
    port |> should.equal(9091)
  })
}
