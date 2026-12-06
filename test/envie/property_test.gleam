import envie
import envie/decode
import envie/error
import envie/parse
import envie/schema
import envie/testing
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import qcheck

@external(erlang, "envie_native_ffi", "nfc")
@external(javascript, "../envie_native_ffi.mjs", "nfc")
fn nfc(value: String) -> String

@external(erlang, "envie_native_ffi", "leading_combining_mark_crashes")
@external(javascript, "../envie_native_ffi.mjs", "leading_combining_mark_crashes")
fn leading_combining_mark_crashes() -> Bool

@external(erlang, "envie_native_ffi", "supplementary_chars_rejected")
@external(javascript, "../envie_native_ffi.mjs", "supplementary_chars_rejected")
fn supplementary_chars_rejected() -> Bool

// Exceptions become an Error, so a failing input reaches `assert` and qcheck
// shrinks and prints it instead of reporting an unexpected error.
@external(erlang, "envie_ffi", "rescue")
@external(javascript, "../envie_ffi.mjs", "rescue")
fn rescue(f: fn() -> a) -> Result(a, String)

/// Code points, not graphemes: on Erlang `string.replace` works on graphemes
/// and would miss a quote that a combining mark joins.
fn chars(s: String) -> List(String) {
  string.to_utf_codepoints(s)
  |> list.map(fn(cp) { string.from_utf_codepoints([cp]) })
}

fn without(s: String, removed: List(String)) -> String {
  chars(s) |> list.filter(fn(c) { !list.contains(removed, c) }) |> string.concat
}

// -- generators -------------------------------------------------------------

const key_chars =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-"

fn from_chars(chars: String) -> qcheck.Generator(UtfCodepoint) {
  let assert [first, ..rest] = string.to_graphemes(chars)
  qcheck.codepoint_from_strings(first, rest)
}

fn key() -> qcheck.Generator(String) {
  qcheck.non_empty_string_from(from_chars(key_chars))
}

/// Any text the OS accepts as an env value: everything but NUL. Half of the
/// characters are .env syntax or combining marks (U+0301, U+200D), which join
/// the character before them into one grapheme.
fn text() -> qcheck.Generator(String) {
  qcheck.string_from(
    qcheck.from_generators(qcheck.codepoint(), [
      from_chars("\u{301}\u{200D}\"'\\# \t\n"),
    ]),
  )
  |> qcheck.map(without(_, ["\u{0}"]))
}

/// Text for env values, within what the OS env accepts. Where reading a
/// value that starts with a combining mark aborts the VM (OTP on macOS),
/// every value starts with "x". Where os:putenv rejects characters above
/// U+FFFF (OTP on Windows), they are left out.
fn env_text() -> qcheck.Generator(String) {
  text()
  |> qcheck.map(fn(s) {
    case leading_combining_mark_crashes() {
      True -> "x" <> s
      False -> s
    }
  })
  |> qcheck.map(fn(s) {
    case supplementary_chars_rejected() {
      True ->
        string.to_utf_codepoints(s)
        |> list.filter(fn(cp) { string.utf_codepoint_to_int(cp) <= 0xFFFF })
        |> string.from_utf_codepoints
      False -> s
    }
  })
}

/// Text biased towards the characters the .env syntax gives a meaning to.
fn dotenv_text() -> qcheck.Generator(String) {
  qcheck.string_from(
    qcheck.from_generators(
      from_chars("=\"'#\\ \t\n\rexportAZ_\u{FEFF}\u{301}"),
      [
        qcheck.codepoint(),
      ],
    ),
  )
}

fn escape_double_quoted(value: String) -> String {
  chars(value)
  |> list.map(fn(c) {
    case c {
      "\\" -> "\\\\"
      "\"" -> "\\\""
      "\n" -> "\\n"
      "\t" -> "\\t"
      _ -> c
    }
  })
  |> string.concat
}

// -- parser -----------------------------------------------------------------

pub fn parse_never_crashes_test() {
  use content <- qcheck.given(dotenv_text())
  let _ = parse.parse_dotenv(content)
  Nil
}

pub fn double_quoted_value_round_trips_test() {
  use #(key, value) <- qcheck.given(qcheck.tuple2(key(), text()))
  let line = key <> "=\"" <> escape_double_quoted(value) <> "\""
  assert parse.parse_dotenv(line) == Ok([#(key, value)])
}

pub fn single_quoted_value_round_trips_test() {
  let value = text() |> qcheck.map(without(_, ["'", "\n"]))
  use #(key, value) <- qcheck.given(qcheck.tuple2(key(), value))
  assert parse.parse_dotenv(key <> "='" <> value <> "'") == Ok([#(key, value)])
}

pub fn inline_comment_after_unquoted_value_is_dropped_test() {
  let value = qcheck.non_empty_string_from(from_chars("abcXYZ019"))
  let comment = text() |> qcheck.map(without(_, ["\n"]))
  use #(key, value, comment) <- qcheck.given(qcheck.tuple3(
    key(),
    value,
    comment,
  ))
  assert parse.parse_dotenv(key <> "=" <> value <> " #" <> comment)
    == Ok([#(key, value)])
}

pub fn export_prefix_does_not_change_the_result_test() {
  use #(key, value) <- qcheck.given(qcheck.tuple2(key(), text()))
  let line = key <> "=\"" <> escape_double_quoted(value) <> "\""
  assert parse.parse_dotenv("export " <> line) == parse.parse_dotenv(line)
}

// -- environment ------------------------------------------------------------

// Erlang's os:getenv returns values in Unicode NFC on some platforms, so the
// value comes back canonically equivalent rather than byte for byte.
pub fn set_then_get_round_trips_test() {
  use value <- qcheck.given(env_text())
  let outcome =
    rescue(fn() {
      envie.set("ENVIE_PROPERTY", value)
      envie.get("ENVIE_PROPERTY") |> result.map(nfc)
    })
  envie.unset("ENVIE_PROPERTY")
  assert outcome == Ok(Ok(nfc(value)))
}

pub fn load_from_string_sets_what_parse_returns_test() {
  use value <- qcheck.given(env_text())
  let content = "ENVIE_PROPERTY=\"" <> escape_double_quoted(value) <> "\""
  let outcome =
    rescue(fn() {
      let assert Ok(Nil) = envie.load_from_string_override(content)
      envie.get("ENVIE_PROPERTY") |> result.map(nfc)
    })
  envie.unset("ENVIE_PROPERTY")
  assert outcome == Ok(Ok(nfc(value)))
}

// -- secrets ----------------------------------------------------------------

pub fn secret_value_never_appears_in_error_test() {
  // The trailing "!" keeps the value from decoding as an integer.
  let secret = env_text() |> qcheck.map(fn(s) { s <> "!" })
  use value <- qcheck.given(secret)
  let outcome =
    rescue(fn() {
      testing.with_env([#("ENVIE_SECRET", value)], fn() {
        let assert Error(err) =
          schema.field("ENVIE_SECRET", decode.int())
          |> schema.secret
          |> schema.load_field
        error.format(err) <> string.inspect(err)
      })
    })
  let assert Ok(shown) = outcome as { "crashed: " <> string.inspect(outcome) }
  assert !string.contains(shown, value)
  assert !string.contains(shown, nfc(value))
}

// -- decoders ---------------------------------------------------------------

fn run(decoder: decode.Decoder(a), input: String) -> Result(a, String) {
  decoder.run(input)
}

pub fn int_decodes_its_own_string_test() {
  use n <- qcheck.given(qcheck.bounded_int(-1_000_000_000, 1_000_000_000))
  assert run(decode.int(), int.to_string(n)) == Ok(n)
}

pub fn int_range_accepts_exactly_the_range_test() {
  let ints = qcheck.bounded_int(-50, 50)
  use #(a, b, n) <- qcheck.given(qcheck.tuple3(ints, ints, ints))
  let #(min, max) = #(int.min(a, b), int.max(a, b))
  let decoded = run(decode.int_range(min:, max:), int.to_string(n))
  assert result.is_ok(decoded) == { n >= min && n <= max }
}

pub fn port_accepts_exactly_1_to_65535_test() {
  use n <- qcheck.given(qcheck.bounded_int(-10, 70_000))
  let decoded = run(decode.port(), int.to_string(n))
  assert result.is_ok(decoded) == { n >= 1 && n <= 65_535 }
}

pub fn bool_ignores_case_test() {
  let words = ["true", "yes", "1", "on", "false", "no", "0", "off"]
  let flips = qcheck.list_from(qcheck.bool())
  use #(index, flips) <- qcheck.given(qcheck.tuple2(
    qcheck.bounded_int(0, 7),
    flips,
  ))
  let assert Ok(word) = list.drop(words, index) |> list.first
  let mixed =
    string.to_graphemes(word)
    |> list.index_map(fn(c, i) {
      case list.drop(flips, i) |> list.first {
        Ok(True) -> string.uppercase(c)
        _ -> c
      }
    })
    |> string.concat
  assert run(decode.bool(), mixed) == Ok(index < 4)
}

pub fn bool_rejects_everything_else_test() {
  let words = ["true", "yes", "1", "on", "false", "no", "0", "off"]
  use input <- qcheck.given(text())
  let decoded = run(decode.bool(), input)
  assert result.is_ok(decoded) == list.contains(words, string.lowercase(input))
}

pub fn string_list_round_trips_test() {
  let item =
    qcheck.non_empty_string_from(from_chars("abcXYZ019_-. "))
    |> qcheck.map(string.trim)
  let items =
    qcheck.list_from(item) |> qcheck.map(list.filter(_, fn(s) { s != "" }))
  use items <- qcheck.given(items)
  assert run(decode.string_list(separator: ","), string.join(items, ","))
    == Ok(items)
}

pub fn non_empty_string_test() {
  use input <- qcheck.given(text())
  let decoded = run(decode.non_empty_string(), input)
  let expected = case string.trim(input) {
    "" -> Error(Nil)
    trimmed -> Ok(trimmed)
  }
  assert result.replace_error(decoded, Nil) == expected
}

pub fn one_of_accepts_exactly_the_allowed_values_test() {
  let words = qcheck.list_from(qcheck.non_empty_string_from(from_chars("abc")))
  use #(allowed, input) <- qcheck.given(qcheck.tuple2(
    words,
    qcheck.string_from(from_chars("abc")),
  ))
  let decoded = run(decode.one_of(allowed), input)
  assert result.is_ok(decoded) == list.contains(allowed, input)
}
