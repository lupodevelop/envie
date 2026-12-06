import envie/decode
import envie/error
import envie/inspect
import envie/schema
import envie/testing
import gleam/string
import gleeunit/should

const secret_value = "sk_live_do_not_log"

fn leaks(err: error.Error) -> Bool {
  string.contains(error.format(err), secret_value)
  || string.contains(string.inspect(err), secret_value)
}

fn load_error(field: schema.Field(a)) -> error.Error {
  let assert Error(err) = schema.load_field(field)
  err
}

pub fn secret_invalid_value_is_not_in_error_test() {
  testing.with_env([#("API_KEY", secret_value)], fn() {
    let err =
      schema.field("API_KEY", decode.int())
      |> schema.secret
      |> load_error

    let assert error.InvalidValue(name: "API_KEY", ..) = err
    leaks(err) |> should.be_false
  })
}

pub fn secret_then_default_or_optional_is_not_in_error_test() {
  testing.with_env([#("API_KEY", secret_value)], fn() {
    let field = schema.field("API_KEY", decode.int()) |> schema.secret

    field |> schema.default(0) |> load_error |> leaks |> should.be_false
    field |> schema.optional |> load_error |> leaks |> should.be_false
  })
}

pub fn default_then_secret_is_not_in_error_test() {
  testing.with_env([#("API_KEY", secret_value)], fn() {
    schema.field("API_KEY", decode.int())
    |> schema.default(0)
    |> schema.secret
    |> load_error
    |> leaks
    |> should.be_false
  })
}

pub fn secret_is_not_in_inspect_snapshot_test() {
  testing.with_env([#("API_KEY", secret_value)], fn() {
    schema.field("API_KEY", decode.int())
    |> schema.secret
    |> schema.build1
    |> inspect.snapshot
    |> string.inspect
    |> string.contains(secret_value)
    |> should.be_false
  })
}

pub fn secret_empty_value_still_reports_error_test() {
  testing.with_env([#("API_KEY", "")], fn() {
    let err =
      schema.field("API_KEY", decode.non_empty_string())
      |> schema.secret
      |> load_error

    let assert error.InvalidValue(name: "API_KEY", ..) = err
  })
}

pub fn non_secret_error_keeps_value_test() {
  testing.with_env([#("PORT", secret_value)], fn() {
    schema.field("PORT", decode.int())
    |> load_error
    |> leaks
    |> should.be_true
  })
}
