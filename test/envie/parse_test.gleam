import envie/error
import envie/parse
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should

// ---------------------------------------------------------------------------
// Basic parsing
// ---------------------------------------------------------------------------

pub fn parse_simple_test() {
  parse.parse_dotenv("KEY=value")
  |> should.equal(Ok([#("KEY", "value")]))
}

pub fn parse_multiple_test() {
  parse.parse_dotenv("KEY1=value1\nKEY2=value2")
  |> should.equal(Ok([#("KEY1", "value1"), #("KEY2", "value2")]))
}

pub fn parse_empty_value_test() {
  parse.parse_dotenv("KEY=")
  |> should.equal(Ok([#("KEY", "")]))
}

pub fn parse_value_with_equals_test() {
  parse.parse_dotenv("KEY=a=b=c")
  |> should.equal(Ok([#("KEY", "a=b=c")]))
}

// ---------------------------------------------------------------------------
// Comments & blank lines
// ---------------------------------------------------------------------------

pub fn parse_comments_test() {
  parse.parse_dotenv("# Comment\nKEY=value")
  |> should.equal(Ok([#("KEY", "value")]))
}

pub fn parse_empty_lines_test() {
  parse.parse_dotenv("KEY1=value1\n\n\nKEY2=value2")
  |> should.equal(Ok([#("KEY1", "value1"), #("KEY2", "value2")]))
}

pub fn parse_only_comments_test() {
  parse.parse_dotenv("# comment 1\n# comment 2\n")
  |> should.equal(Ok([]))
}

pub fn parse_empty_string_test() {
  parse.parse_dotenv("")
  |> should.equal(Ok([]))
}

// ---------------------------------------------------------------------------
// Quoting
// ---------------------------------------------------------------------------

pub fn parse_double_quotes_test() {
  parse.parse_dotenv("KEY=\"value with spaces\"")
  |> should.equal(Ok([#("KEY", "value with spaces")]))
}

pub fn parse_single_quotes_test() {
  parse.parse_dotenv("KEY='value with spaces'")
  |> should.equal(Ok([#("KEY", "value with spaces")]))
}

pub fn parse_unquoted_test() {
  parse.parse_dotenv("KEY=plain_value")
  |> should.equal(Ok([#("KEY", "plain_value")]))
}

// ---------------------------------------------------------------------------
// Export syntax
// ---------------------------------------------------------------------------

pub fn parse_export_test() {
  parse.parse_dotenv("export KEY=value")
  |> should.equal(Ok([#("KEY", "value")]))
}

pub fn parse_export_quoted_test() {
  parse.parse_dotenv("export KEY=\"quoted\"")
  |> should.equal(Ok([#("KEY", "quoted")]))
}

// ---------------------------------------------------------------------------
// Spaces
// ---------------------------------------------------------------------------

pub fn parse_spaces_around_equals_test() {
  parse.parse_dotenv("KEY = value")
  |> should.equal(Ok([#("KEY", "value")]))
}

pub fn parse_leading_trailing_whitespace_test() {
  parse.parse_dotenv("  KEY=value  ")
  |> should.equal(Ok([#("KEY", "value")]))
}

// ---------------------------------------------------------------------------
// Error cases
// ---------------------------------------------------------------------------

pub fn parse_invalid_no_equals_test() {
  case parse.parse_dotenv("INVALID_LINE") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn parse_empty_key_test() {
  case parse.parse_dotenv("=value") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// Inline comments
// ---------------------------------------------------------------------------

pub fn parse_inline_comment_test() {
  parse.parse_dotenv("PORT=8080 # default port")
  |> should.equal(Ok([#("PORT", "8080")]))
}

pub fn parse_inline_comment_no_space_before_hash_test() {
  // Only " #" triggers comment stripping; bare "#" inside value is kept
  parse.parse_dotenv("KEY=val#ue")
  |> should.equal(Ok([#("KEY", "val#ue")]))
}

pub fn parse_inline_comment_quoted_preserved_test() {
  // Inline comment inside quotes must be kept
  parse.parse_dotenv("KEY=\"value # not a comment\"")
  |> should.equal(Ok([#("KEY", "value # not a comment")]))
}

pub fn parse_inline_comment_single_quoted_preserved_test() {
  parse.parse_dotenv("KEY='value # kept'")
  |> should.equal(Ok([#("KEY", "value # kept")]))
}

// ---------------------------------------------------------------------------
// Complex / realistic
// ---------------------------------------------------------------------------

pub fn parse_realistic_test() {
  let content =
    "# Database config\nDB_HOST=localhost\nDB_PORT=5432\n\n# API\nexport API_URL=https://api.example.com\nAPI_KEY='secret-key-123'\n\n# Flags\nFEATURE_NEW_UI=true"

  let assert Ok(vars) = parse.parse_dotenv(content)

  vars
  |> should.equal([
    #("DB_HOST", "localhost"),
    #("DB_PORT", "5432"),
    #("API_URL", "https://api.example.com"),
    #("API_KEY", "secret-key-123"),
    #("FEATURE_NEW_UI", "true"),
  ])
}

// ---------------------------------------------------------------------------
// Escape sequences in double-quoted values
// ---------------------------------------------------------------------------

pub fn parse_escape_newline_test() {
  parse.parse_dotenv("KEY=\"line1\\nline2\"")
  |> should.equal(Ok([#("KEY", "line1\nline2")]))
}

pub fn parse_escape_tab_test() {
  parse.parse_dotenv("KEY=\"col1\\tcol2\"")
  |> should.equal(Ok([#("KEY", "col1\tcol2")]))
}

pub fn parse_escape_backslash_test() {
  parse.parse_dotenv("KEY=\"path\\\\to\\\\file\"")
  |> should.equal(Ok([#("KEY", "path\\to\\file")]))
}

pub fn parse_escape_quote_test() {
  parse.parse_dotenv("KEY=\"say \\\"hello\\\"\"")
  |> should.equal(Ok([#("KEY", "say \"hello\"")]))
}

pub fn parse_single_quote_no_escape_test() {
  // Single-quoted values should NOT process escape sequences
  parse.parse_dotenv("KEY='no\\nescape'")
  |> should.equal(Ok([#("KEY", "no\\nescape")]))
}

// ---------------------------------------------------------------------------
// Variable names
// ---------------------------------------------------------------------------

pub fn parse_key_allowed_characters_test() {
  parse.parse_dotenv("app.db-host_2=x")
  |> should.equal(Ok([#("app.db-host_2", "x")]))
}

pub fn parse_invalid_keys_report_their_lines_test() {
  let assert Error(errors) =
    parse.parse_dotenv("OK=1\nMY KEY=1\nA\u{0000}B=1\nCAFÉ=1\nA$B=1\nexport =1")
  errors
  |> list.map(fn(e) {
    let assert error.InvalidSyntax(line:, ..) = e
    line
  })
  |> should.equal([2, 3, 4, 5, 6])
}

// ---------------------------------------------------------------------------
// Unterminated quotes and BOM
// ---------------------------------------------------------------------------

fn error_lines(content: String) -> List(Int) {
  let assert Error(errors) = parse.parse_dotenv(content)
  list.map(errors, fn(e) {
    let assert error.InvalidSyntax(line:, ..) = e
    line
  })
}

pub fn parse_unterminated_quotes_test() {
  "OK=1\nA=\"abc\nB='abc\nC=\"\nD=\"abc\\\"\nE=\"\\"
  |> error_lines
  |> should.equal([2, 3, 4, 5, 6])
}

pub fn parse_closed_quotes_still_parse_test() {
  parse.parse_dotenv("A=\"\"\nB=''\nC=\"a\\\"b\"")
  |> should.equal(Ok([#("A", ""), #("B", ""), #("C", "a\"b")]))
}

pub fn parse_leading_bom_is_ignored_test() {
  parse.parse_dotenv("\u{FEFF}KEY=1\nOTHER=2")
  |> should.equal(Ok([#("KEY", "1"), #("OTHER", "2")]))
}

// ---------------------------------------------------------------------------
// Combining marks: U+0301 joins the character before it into one grapheme
// ---------------------------------------------------------------------------

pub fn parse_combining_mark_after_opening_quote_test() {
  parse.parse_dotenv("A=\"\u{301}x\"\nB='\u{301}x'")
  |> should.equal(Ok([#("A", "\u{301}x"), #("B", "\u{301}x")]))
}

pub fn parse_combining_mark_after_escape_test() {
  parse.parse_dotenv("A=\"a\\\\\u{301}\"\nB=\"a\\\"\u{301}b\"")
  |> should.equal(Ok([#("A", "a\\\u{301}"), #("B", "a\"\u{301}b")]))
}

pub fn parse_combining_mark_after_comment_hash_test() {
  parse.parse_dotenv("A=x #\u{301}comment")
  |> should.equal(Ok([#("A", "x")]))
}

pub fn parse_combining_mark_after_whitespace_test() {
  parse.parse_dotenv("A= \u{301}x\nB=\t\u{301}")
  |> should.equal(Ok([#("A", "\u{301}x"), #("B", "\u{301}")]))
}

pub fn parse_key_character_range_edges_test() {
  ["A", "Z", "a", "z", "0", "9"]
  |> list.map(fn(key) { parse.parse_dotenv(key <> "=1") })
  |> should.equal([
    Ok([#("A", "1")]),
    Ok([#("Z", "1")]),
    Ok([#("a", "1")]),
    Ok([#("z", "1")]),
    Ok([#("0", "1")]),
    Ok([#("9", "1")]),
  ])
}

pub fn parse_key_just_outside_ranges_test() {
  ["@", "[", "`", "{", "/", ":"]
  |> list.map(fn(key) { parse.parse_dotenv(key <> "=1") |> result.is_error })
  |> should.equal([True, True, True, True, True, True])
}

pub fn parse_error_keeps_line_up_to_40_characters_test() {
  let keep = string.repeat("x", 40)
  let cut = string.repeat("y", 41)
  let assert Error(errors) = parse.parse_dotenv(keep <> "\n" <> cut)
  let formatted = error.format_parse_errors(errors)
  #(string.contains(formatted, keep), string.contains(formatted, cut))
  |> should.equal(#(True, False))
}

pub fn parse_error_truncates_line_to_first_37_characters_test() {
  let line = "0123456789abcdefghijklmnopqrstuvwxyzABCDE"
  let assert Error(errors) = parse.parse_dotenv(line)
  let shown = error.format_parse_errors(errors)
  #(
    string.contains(shown, string.slice(line, 0, 37) <> "..."),
    string.contains(shown, string.slice(line, 0, 38)),
  )
  |> should.equal(#(True, False))
}
