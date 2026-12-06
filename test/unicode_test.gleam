import envie
import gleam/dict
import gleeunit/should

@external(erlang, "envie_native_ffi", "native_get")
@external(javascript, "./envie_native_ffi.mjs", "native_get")
fn native_get(name: String) -> Result(String, Nil)

@external(erlang, "envie_native_ffi", "native_set")
@external(javascript, "./envie_native_ffi.mjs", "native_set")
fn native_set(name: String, value: String) -> Nil

@external(erlang, "envie_native_ffi", "leading_combining_mark_crashes")
@external(javascript, "./envie_native_ffi.mjs", "leading_combining_mark_crashes")
fn leading_combining_mark_crashes() -> Bool

const value = "日本 café ✓"

pub fn get_reads_unicode_set_outside_envie_test() {
  native_set("ENVIE_UNI_GET", value)
  let result = envie.get("ENVIE_UNI_GET")
  envie.unset("ENVIE_UNI_GET")
  result |> should.equal(Ok(value))
}

pub fn set_writes_unicode_visible_outside_envie_test() {
  envie.set("ENVIE_UNI_SET", value)
  let result = native_get("ENVIE_UNI_SET")
  envie.unset("ENVIE_UNI_SET")
  result |> should.equal(Ok(value))
}

pub fn all_includes_unicode_values_test() {
  native_set("ENVIE_UNI_ALL", value)
  let result = envie.all() |> dict.get("ENVIE_UNI_ALL")
  envie.unset("ENVIE_UNI_ALL")
  result |> should.equal(Ok(value))
}

pub fn unicode_name_test() {
  envie.set("ENVIE_ÜNI_NAME", "x")
  let seen = native_get("ENVIE_ÜNI_NAME")
  envie.unset("ENVIE_ÜNI_NAME")
  let after = native_get("ENVIE_ÜNI_NAME")
  #(seen, after) |> should.equal(#(Ok("x"), Error(Nil)))
}

// U+0301 right after "=" in NAME=VALUE joined it into one grapheme, so the
// entry was not split and became a key with an empty value.
pub fn all_keeps_value_starting_with_combining_mark_test() {
  case leading_combining_mark_crashes() {
    True -> Nil
    False -> {
      native_set("ENVIE_UNI_MARK", "\u{301}x")
      let result = envie.all() |> dict.get("ENVIE_UNI_MARK")
      envie.unset("ENVIE_UNI_MARK")
      result |> should.equal(Ok("\u{301}x"))
    }
  }
}
