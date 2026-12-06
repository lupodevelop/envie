import envie
import envie/decode
import envie/error
import envie/testing
import gleam/dict
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit
import gleeunit/should

pub fn main() -> Nil {
  gleeunit.main()
}

// ---------------------------------------------------------------------------
// Core API
// ---------------------------------------------------------------------------

pub fn get_existing_test() {
  envie.set("ENVY_TEST", "value")
  let result = envie.get("ENVY_TEST")
  envie.unset("ENVY_TEST")
  result |> should.equal(Ok("value"))
}

pub fn get_missing_test() {
  envie.get("ENVY_MISSING_XYZ_123")
  |> should.equal(Error(Nil))
}

pub fn set_test() {
  envie.set("ENVY_SET", "hello")
  let result = envie.get("ENVY_SET")
  envie.unset("ENVY_SET")
  result |> should.equal(Ok("hello"))
}

pub fn set_overwrite_test() {
  envie.set("ENVY_OW", "first")
  envie.set("ENVY_OW", "second")
  let result = envie.get("ENVY_OW")
  envie.unset("ENVY_OW")
  result |> should.equal(Ok("second"))
}

pub fn unset_test() {
  envie.set("ENVY_DEL", "x")
  envie.unset("ENVY_DEL")
  envie.get("ENVY_DEL") |> should.equal(Error(Nil))
}

pub fn unset_nonexistent_test() {
  // Must not crash
  envie.unset("ENVY_NEVER_SET_99")
}

pub fn all_test() {
  envie.set("ENVY_ALL1", "a")
  envie.set("ENVY_ALL2", "b")
  let env = envie.all()
  dict.get(env, "ENVY_ALL1") |> should.equal(Ok("a"))
  dict.get(env, "ENVY_ALL2") |> should.equal(Ok("b"))
  envie.unset("ENVY_ALL1")
  envie.unset("ENVY_ALL2")
}

// ---------------------------------------------------------------------------
// Type-safe getters
// ---------------------------------------------------------------------------

pub fn get_string_test() {
  envie.set("STR", "hello")
  let r = envie.get_string("STR", "default")
  envie.unset("STR")
  r |> should.equal("hello")
}

pub fn get_string_default_test() {
  envie.get_string("MISSING_STR_99", "fallback")
  |> should.equal("fallback")
}

pub fn get_int_test() {
  envie.set("NUM", "42")
  let r = envie.get_int("NUM", 0)
  envie.unset("NUM")
  r |> should.equal(42)
}

pub fn get_int_negative_test() {
  envie.set("NUM_NEG", "-7")
  let r = envie.get_int("NUM_NEG", 0)
  envie.unset("NUM_NEG")
  r |> should.equal(-7)
}

pub fn get_int_invalid_test() {
  envie.set("NUM_INV", "abc")
  let r = envie.get_int("NUM_INV", 99)
  envie.unset("NUM_INV")
  r |> should.equal(99)
}

pub fn get_int_missing_test() {
  envie.get_int("NUM_MISS_99", 10)
  |> should.equal(10)
}

pub fn get_float_test() {
  envie.set("FLT", "3.14")
  let r = envie.get_float("FLT", 0.0)
  envie.unset("FLT")
  r |> should.equal(3.14)
}

pub fn get_float_invalid_test() {
  envie.set("FLT_INV", "not_a_number")
  let r = envie.get_float("FLT_INV", 1.5)
  envie.unset("FLT_INV")
  r |> should.equal(1.5)
}

pub fn get_bool_true_test() {
  envie.set("BOOL_T", "true")
  let r = envie.get_bool("BOOL_T", False)
  envie.unset("BOOL_T")
  r |> should.equal(True)
}

pub fn get_bool_yes_test() {
  envie.set("BOOL_Y", "yes")
  let r = envie.get_bool("BOOL_Y", False)
  envie.unset("BOOL_Y")
  r |> should.equal(True)
}

pub fn get_bool_one_test() {
  envie.set("BOOL_1", "1")
  let r = envie.get_bool("BOOL_1", False)
  envie.unset("BOOL_1")
  r |> should.equal(True)
}

pub fn get_bool_on_test() {
  envie.set("BOOL_ON", "ON")
  let r = envie.get_bool("BOOL_ON", False)
  envie.unset("BOOL_ON")
  r |> should.equal(True)
}

pub fn get_bool_false_test() {
  envie.set("BOOL_F", "false")
  let r = envie.get_bool("BOOL_F", True)
  envie.unset("BOOL_F")
  r |> should.equal(False)
}

pub fn get_bool_no_test() {
  envie.set("BOOL_NO", "no")
  let r = envie.get_bool("BOOL_NO", True)
  envie.unset("BOOL_NO")
  r |> should.equal(False)
}

pub fn get_bool_zero_test() {
  envie.set("BOOL_0", "0")
  let r = envie.get_bool("BOOL_0", True)
  envie.unset("BOOL_0")
  r |> should.equal(False)
}

pub fn get_bool_off_test() {
  envie.set("BOOL_OFF", "off")
  let r = envie.get_bool("BOOL_OFF", True)
  envie.unset("BOOL_OFF")
  r |> should.equal(False)
}

pub fn get_bool_invalid_test() {
  envie.set("BOOL_INV", "maybe")
  let r = envie.get_bool("BOOL_INV", True)
  envie.unset("BOOL_INV")
  r |> should.equal(True)
}

pub fn get_string_list_test() {
  envie.set("LIST", "a,b,c")
  let r = envie.get_string_list("LIST", separator: ",", default: [])
  envie.unset("LIST")
  r |> should.equal(["a", "b", "c"])
}

pub fn get_string_list_with_spaces_test() {
  envie.set("LIST_SP", "a , b , c")
  let r = envie.get_string_list("LIST_SP", separator: ",", default: [])
  envie.unset("LIST_SP")
  r |> should.equal(["a", "b", "c"])
}

pub fn get_string_list_drops_empty_items_test() {
  envie.set("LIST_EMPTY", "a,,b, ,")
  let r = envie.get_string_list("LIST_EMPTY", separator: ",", default: [])
  envie.unset("LIST_EMPTY")
  r |> should.equal(["a", "b"])
}

pub fn get_string_list_default_test() {
  envie.get_string_list("MISSING_LIST_99", separator: ",", default: ["x"])
  |> should.equal(["x"])
}

// ---------------------------------------------------------------------------
// Decoder-based API
// ---------------------------------------------------------------------------

pub fn require_string_present_test() {
  envie.set("REQ_STR", "value")
  let result = envie.require_string("REQ_STR")
  envie.unset("REQ_STR")
  result |> should.equal(Ok("value"))
}

pub fn require_string_missing_test() {
  case envie.require_string("REQ_MISSING_STR_99") {
    Error(error.Missing(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_int_valid_test() {
  envie.set("REQ_INT", "42")
  let result = envie.require_int("REQ_INT")
  envie.unset("REQ_INT")
  result |> should.equal(Ok(42))
}

pub fn require_int_invalid_test() {
  envie.set("REQ_INT_INV", "abc")
  let result = envie.require_int("REQ_INT_INV")
  envie.unset("REQ_INT_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_int_range_valid_test() {
  envie.set("REQ_PORT", "8080")
  let result = envie.require_int_range("REQ_PORT", min: 1024, max: 65_535)
  envie.unset("REQ_PORT")
  result |> should.equal(Ok(8080))
}

pub fn require_int_range_too_low_test() {
  envie.set("RI_LOW", "5")
  let result = envie.require_int_range("RI_LOW", min: 10, max: 20)
  envie.unset("RI_LOW")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_non_empty_test() {
  envie.set("REQ_NE", "hello")
  let result = envie.require_non_empty_string("REQ_NE")
  envie.unset("REQ_NE")
  result |> should.equal(Ok("hello"))
}

pub fn require_non_empty_blank_test() {
  envie.set("REQ_NE_BLANK", "   ")
  let result = envie.require_non_empty_string("REQ_NE_BLANK")
  envie.unset("REQ_NE_BLANK")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_string_prefix_test() {
  envie.set("REQ_PFX", "sk-1234")
  let result = envie.require_string_prefix("REQ_PFX", prefix: "sk-")
  envie.unset("REQ_PFX")
  result |> should.equal(Ok("sk-1234"))
}

pub fn require_string_prefix_fail_test() {
  envie.set("REQ_PFX_FAIL", "bad-key")
  let result = envie.require_string_prefix("REQ_PFX_FAIL", prefix: "sk-")
  envie.unset("REQ_PFX_FAIL")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_string_list_test() {
  envie.set("REQ_LST", "x,y,z")
  let result = envie.require_string_list("REQ_LST", separator: ",")
  envie.unset("REQ_LST")
  result |> should.equal(Ok(["x", "y", "z"]))
}

pub fn require_int_list_test() {
  envie.set("REQ_ILST", "1,2,3")
  let result = envie.require_int_list("REQ_ILST", separator: ",")
  envie.unset("REQ_ILST")
  result |> should.equal(Ok([1, 2, 3]))
}

pub fn require_int_list_invalid_test() {
  envie.set("REQ_ILST_INV", "1,two,3")
  let result = envie.require_int_list("REQ_ILST_INV", separator: ",")
  envie.unset("REQ_ILST_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn optional_present_test() {
  envie.set("OPT_VAL", "hello")
  let result = envie.optional("OPT_VAL", decode.string())
  envie.unset("OPT_VAL")
  result |> should.equal(Ok(Some("hello")))
}

pub fn optional_missing_test() {
  let result = envie.optional("OPT_MISS_99", decode.int())
  result |> should.equal(Ok(None))
}

pub fn optional_invalid_test() {
  envie.set("OPT_INV", "abc")
  let result = envie.optional("OPT_INV", decode.int())
  envie.unset("OPT_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_with_custom_decoder_test() {
  envie.set("CUSTOM", "8080")
  let result = envie.require("CUSTOM", decode.port())
  envie.unset("CUSTOM")
  result |> should.equal(Ok(8080))
}

// ---------------------------------------------------------------------------
// require_bool
// ---------------------------------------------------------------------------

pub fn require_bool_true_test() {
  envie.set("RB_T", "true")
  let result = envie.require_bool("RB_T")
  envie.unset("RB_T")
  result |> should.equal(Ok(True))
}

pub fn require_bool_yes_test() {
  envie.set("RB_Y", "YES")
  let result = envie.require_bool("RB_Y")
  envie.unset("RB_Y")
  result |> should.equal(Ok(True))
}

pub fn require_bool_false_test() {
  envie.set("RB_F", "false")
  let result = envie.require_bool("RB_F")
  envie.unset("RB_F")
  result |> should.equal(Ok(False))
}

pub fn require_bool_invalid_test() {
  envie.set("RB_INV", "maybe")
  let result = envie.require_bool("RB_INV")
  envie.unset("RB_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_bool_missing_test() {
  case envie.require_bool("RB_MISS_99") {
    Error(error.Missing(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// require_port
// ---------------------------------------------------------------------------

pub fn require_port_valid_test() {
  envie.set("RP_OK", "8080")
  let result = envie.require_port("RP_OK")
  envie.unset("RP_OK")
  result |> should.equal(Ok(8080))
}

pub fn require_port_too_low_test() {
  envie.set("RP_LOW", "0")
  let result = envie.require_port("RP_LOW")
  envie.unset("RP_LOW")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_port_privileged_test() {
  envie.set("RP_PRIV", "80")
  let result = envie.require_port("RP_PRIV")
  envie.unset("RP_PRIV")
  result |> should.equal(Ok(80))
}

pub fn require_port_too_high_test() {
  envie.set("RP_HIGH", "99999")
  let result = envie.require_port("RP_HIGH")
  envie.unset("RP_HIGH")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_port_missing_test() {
  case envie.require_port("RP_MISS_99") {
    Error(error.Missing(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// .env loading
// ---------------------------------------------------------------------------

pub fn load_from_string_simple_test() {
  let content = "PORT=8080\nDEBUG=true"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("PORT") |> should.equal(Ok("8080"))
  envie.get("DEBUG") |> should.equal(Ok("true"))

  envie.unset("PORT")
  envie.unset("DEBUG")
}

pub fn load_from_string_quotes_test() {
  let content = "API_KEY=\"secret-123\"\nDB_NAME='mydb'"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("API_KEY") |> should.equal(Ok("secret-123"))
  envie.get("DB_NAME") |> should.equal(Ok("mydb"))

  envie.unset("API_KEY")
  envie.unset("DB_NAME")
}

pub fn load_from_string_quotes_with_comment_test() {
  let content = "QUOTED=\"value\" # and comment\nSINGLE='val' # comment"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("QUOTED") |> should.equal(Ok("value"))
  envie.get("SINGLE") |> should.equal(Ok("val"))

  envie.unset("QUOTED")
  envie.unset("SINGLE")
}

pub fn load_from_string_comments_test() {
  let content = "# a comment\nKEY=value\n\n# another\nKEY2=val2"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("KEY") |> should.equal(Ok("value"))
  envie.get("KEY2") |> should.equal(Ok("val2"))

  envie.unset("KEY")
  envie.unset("KEY2")
}

pub fn load_from_string_export_test() {
  let content = "export MY_VAR=hello"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("MY_VAR") |> should.equal(Ok("hello"))
  envie.unset("MY_VAR")
}

// ---------------------------------------------------------------------------
// load does not overwrite existing variables
// ---------------------------------------------------------------------------

pub fn load_from_string_no_overwrite_test() {
  envie.set("LNO_KEY", "original")
  let content = "LNO_KEY=from_dotenv"
  let assert Ok(Nil) = envie.load_from_string(content)

  // Existing value is preserved
  envie.get("LNO_KEY") |> should.equal(Ok("original"))
  envie.unset("LNO_KEY")
}

pub fn load_from_string_sets_new_test() {
  envie.unset("LNO_NEW")
  let content = "LNO_NEW=fresh"
  let assert Ok(Nil) = envie.load_from_string(content)

  envie.get("LNO_NEW") |> should.equal(Ok("fresh"))
  envie.unset("LNO_NEW")
}

pub fn load_from_string_override_test() {
  envie.set("LOV_KEY", "original")
  let content = "LOV_KEY=overwritten"
  let assert Ok(Nil) = envie.load_from_string_override(content)

  envie.get("LOV_KEY") |> should.equal(Ok("overwritten"))
  envie.unset("LOV_KEY")
}

pub fn load_from_missing_file_test() {
  case envie.load_from("/tmp/envy_nonexistent_file_99.env") {
    Error(error.FileNotFound(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// Error formatting
// ---------------------------------------------------------------------------

// Distinct characters, so the shown prefix pins down where the cut is.
const digits = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

pub fn format_error_truncates_to_first_47_characters_test() {
  let value = string.slice(digits, 0, 51)
  let shown = error.format(error.InvalidValue(name: "N", value:, reason: "r"))
  #(
    string.contains(shown, string.slice(value, 0, 47) <> "..."),
    string.contains(shown, string.slice(value, 0, 48)),
  )
  |> should.equal(#(True, False))
}

pub fn format_error_keeps_value_up_to_50_characters_test() {
  let keep = string.repeat("x", 50)
  let cut = string.repeat("y", 51)
  let format = fn(value) {
    error.format(error.InvalidValue(name: "N", value:, reason: "r"))
  }
  #(string.contains(format(keep), keep), string.contains(format(cut), cut))
  |> should.equal(#(True, False))
}

pub fn format_error_missing_test() {
  let msg = envie.format_error(error.Missing("API_KEY"))
  msg |> should.equal("API_KEY: missing required environment variable")
}

pub fn format_error_invalid_test() {
  let msg = envie.format_error(error.InvalidValue("PORT", "abc", "need int"))
  msg |> should.equal("PORT: invalid value \"abc\": need int")
}

// ---------------------------------------------------------------------------
// require_float
// ---------------------------------------------------------------------------

pub fn require_float_valid_test() {
  envie.set("RF_OK", "3.14")
  let result = envie.require_float("RF_OK")
  envie.unset("RF_OK")
  result |> should.equal(Ok(3.14))
}

pub fn require_float_invalid_test() {
  envie.set("RF_INV", "not_a_number")
  let result = envie.require_float("RF_INV")
  envie.unset("RF_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_float_missing_test() {
  case envie.require_float("RF_MISS_99") {
    Error(error.Missing(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_float_range_valid_test() {
  envie.set("RFR_OK", "0.5")
  let result = envie.require_float_range("RFR_OK", min: 0.0, max: 1.0)
  envie.unset("RFR_OK")
  result |> should.equal(Ok(0.5))
}

pub fn require_float_range_invalid_test() {
  envie.set("RFR_INV", "1.5")
  let result = envie.require_float_range("RFR_INV", min: 0.0, max: 1.0)
  envie.unset("RFR_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// require_one_of
// ---------------------------------------------------------------------------

pub fn require_one_of_valid_test() {
  envie.set("ROO_ENV", "production")
  let result =
    envie.require_one_of("ROO_ENV", ["development", "staging", "production"])
  envie.unset("ROO_ENV")
  result |> should.equal(Ok("production"))
}

pub fn require_one_of_invalid_test() {
  envie.set("ROO_INV", "testing")
  let result =
    envie.require_one_of("ROO_INV", ["development", "staging", "production"])
  envie.unset("ROO_INV")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_one_of_missing_test() {
  case envie.require_one_of("ROO_MISS_99", ["a", "b"]) {
    Error(error.Missing(_)) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// Strict URL getters
// ---------------------------------------------------------------------------

pub fn require_url_with_scheme_test() {
  envie.set("STR_URL", "https://example.com")
  let result = envie.require_url_with_scheme("STR_URL", ["https"])
  envie.unset("STR_URL")
  case result {
    Ok(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_url_with_scheme_invalid_test() {
  envie.set("STR_URL", "http://example.com")
  let result = envie.require_url_with_scheme("STR_URL", ["https"])
  envie.unset("STR_URL")
  case result {
    Error(error.InvalidValue(_, _, _)) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn require_web_url_test() {
  envie.set("WEB_URL", "http://example.com")
  let result = envie.require_web_url("WEB_URL")
  envie.unset("WEB_URL")
  case result {
    Ok(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn load_from_string_invalid_key_is_error_not_crash_test() {
  let assert Error(error.ParseError(_)) =
    envie.load_from_string("ENVIE_OK=1\nENVIE\u{0000}BAD=1")
  envie.get("ENVIE_OK") |> should.equal(Error(Nil))
}

pub fn get_ignores_object_prototype_names_test() {
  ["toString", "constructor", "__proto__", "hasOwnProperty"]
  |> list.map(envie.get)
  |> should.equal([Error(Nil), Error(Nil), Error(Nil), Error(Nil)])
}

pub fn get_reads_real_variable_named_like_prototype_key_test() {
  envie.set("toString", "set")
  let result = envie.get("toString")
  envie.unset("toString")
  #(result, envie.get("toString")) |> should.equal(#(Ok("set"), Error(Nil)))
}

pub fn load_from_directory_is_read_error_test() {
  envie.load_from("test/fixtures")
  |> should.equal(
    Error(error.ReadError(path: "test/fixtures", reason: "is a directory")),
  )
}

pub fn load_from_invalid_utf8_is_read_error_test() {
  let assert Error(error.ReadError(path: "test/fixtures/invalid_utf8.env", ..)) =
    envie.load_from("test/fixtures/invalid_utf8.env")
}

pub fn load_from_keeps_existing_and_override_replaces_test() {
  let path = "test/fixtures/dotenv_basic.env"
  testing.with_env([#("PORT", "8080")], fn() {
    let assert Ok(Nil) = envie.load_from(path)
    let kept = envie.get("PORT")
    let assert Ok(Nil) = envie.load_override_from(path)
    #(kept, envie.get("PORT")) |> should.equal(#(Ok("8080"), Ok("9090")))
  })
}
