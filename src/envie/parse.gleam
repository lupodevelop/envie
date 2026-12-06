/// Minimal `.env` parser.
///
/// Parses comments, blank lines, `export`, quoted values, and inline comments.
import envie/error
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// Parse a string in .env format into a list of `#(key, value)` pairs.
///
/// Lines that are empty or start with `#` are silently skipped.
/// Lines that do not contain an `=` produce a `ParseError`.
/// A leading UTF-8 byte order mark is ignored.
pub fn parse_dotenv(
  content: String,
) -> Result(List(#(String, String)), List(error.ParseError)) {
  let content = case content {
    "\u{FEFF}" <> rest -> rest
    _ -> content
  }
  content
  |> string.split("\n")
  |> list.index_map(fn(line, idx) { #(idx + 1, line) })
  |> parse_lines([], [])
}

fn parse_lines(
  lines: List(#(Int, String)),
  vars: List(#(String, String)),
  errors: List(error.ParseError),
) -> Result(List(#(String, String)), List(error.ParseError)) {
  case lines {
    [] -> {
      case errors {
        [] -> Ok(list.reverse(vars))
        _ -> Error(list.reverse(errors))
      }
    }
    [#(line_num, line), ..rest] -> {
      case parse_line(line_num, line) {
        Ok(None) -> parse_lines(rest, vars, errors)
        Ok(Some(pair)) -> parse_lines(rest, [pair, ..vars], errors)
        Error(err) -> parse_lines(rest, vars, [err, ..errors])
      }
    }
  }
}

fn parse_line(
  line_num: Int,
  line: String,
) -> Result(Option(#(String, String)), error.ParseError) {
  let trimmed = string.trim(line)

  case trimmed {
    "" -> Ok(None)
    _ -> {
      case string.starts_with(trimmed, "#") {
        True -> Ok(None)
        False -> parse_assignment(line_num, trimmed)
      }
    }
  }
}

fn parse_assignment(
  line_num: Int,
  line: String,
) -> Result(Option(#(String, String)), error.ParseError) {
  // Strip optional "export " prefix
  let effective = case string.starts_with(line, "export ") {
    True -> string.slice(line, 7, string.length(line) - 7)
    False -> line
  }

  case string.split_once(effective, "=") {
    Ok(#(raw_key, raw_value)) -> {
      let key = string.trim(raw_key)
      case key {
        "" ->
          Error(error.InvalidSyntax(
            line: line_num,
            content: line,
            reason: "Empty variable name",
          ))
        _ ->
          case valid_key(key) {
            False ->
              Error(error.InvalidSyntax(
                line: line_num,
                content: line,
                reason: "Invalid variable name: use letters, digits, _ . -",
              ))
            True ->
              case unquote(string.trim(raw_value)) {
                Ok(value) -> Ok(Some(#(key, value)))
                Error(Nil) ->
                  Error(error.InvalidSyntax(
                    line: line_num,
                    content: line,
                    reason: "Unterminated quoted value",
                  ))
              }
          }
      }
    }
    Error(_) ->
      Error(error.InvalidSyntax(
        line: line_num,
        content: line,
        reason: "Expected KEY=value format",
      ))
  }
}

/// Same character set as the Node `dotenv` package. Anything else (spaces,
/// NUL, `$`, non-ASCII) would be rejected or crash when set in the OS env.
fn valid_key(key: String) -> Bool {
  string.to_utf_codepoints(key)
  |> list.all(fn(cp) {
    case string.utf_codepoint_to_int(cp) {
      c if c >= 0x41 && c <= 0x5A -> True
      c if c >= 0x61 && c <= 0x7A -> True
      c if c >= 0x30 && c <= 0x39 -> True
      0x5F | 0x2E | 0x2D -> True
      _ -> False
    }
  })
}

fn unquote(s: String) -> Result(String, Nil) {
  case string.to_graphemes(s) {
    ["\"", ..rest] -> parse_quoted(rest, "\"", "", True)
    ["'", ..rest] -> parse_quoted(rest, "'", "", False)
    _ -> Ok(strip_inline_comment(s))
  }
}

fn parse_quoted(
  chars: List(String),
  quote: String,
  acc: String,
  process: Bool,
) -> Result(String, Nil) {
  case chars {
    [] -> Error(Nil)
    [q, ..] if q == quote -> {
      case process {
        True -> Ok(process_escapes(acc))
        False -> Ok(acc)
      }
    }
    ["\\", c, ..rest] if process -> {
      // Keep the escape for process_escapes to handle
      parse_quoted(rest, quote, acc <> "\\" <> c, process)
    }
    [c, ..rest] -> parse_quoted(rest, quote, acc <> c, process)
  }
}

/// Process escape sequences inside double-quoted values.
///
/// Supported: `\\n` → newline, `\\t` → tab, `\\\\` → backslash,
/// `\\"` → double-quote.  Unknown sequences are kept as-is.
fn process_escapes(s: String) -> String {
  do_process_escapes(string.to_graphemes(s), "")
}

fn do_process_escapes(chars: List(String), acc: String) -> String {
  case chars {
    [] -> acc
    ["\\", "n", ..rest] -> do_process_escapes(rest, acc <> "\n")
    ["\\", "t", ..rest] -> do_process_escapes(rest, acc <> "\t")
    ["\\", "\\", ..rest] -> do_process_escapes(rest, acc <> "\\")
    ["\\", "\"", ..rest] -> do_process_escapes(rest, acc <> "\"")
    ["\\", c, ..rest] -> do_process_escapes(rest, acc <> "\\" <> c)
    [c, ..rest] -> do_process_escapes(rest, acc <> c)
  }
}

/// Remove an inline comment from an unquoted value.
///
/// `8080 # default port` → `8080`
fn strip_inline_comment(s: String) -> String {
  case string.split_once(s, " #") {
    Ok(#(before, _)) -> string.trim_end(before)
    Error(_) -> s
  }
}
