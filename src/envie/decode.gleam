/// Composable decoders for environment variable values.
///
/// A `Decoder(a)` turns a `String` into `Result(a, String)`. Use primitives
/// (`string`, `int`, `bool`, …) and combinators (`map`, `then`, `validated`) to
/// build validations without extra dependencies.
import gleam/float
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import gleam/uri.{type Uri}

/// A decoder that converts a raw string value into a typed result.
pub type Decoder(a) {
  Decoder(run: fn(String) -> Result(a, String))
}

// ---------------------------------------------------------------------------
// Primitive decoders
// ---------------------------------------------------------------------------

/// Accept any string as-is.
pub fn string() -> Decoder(String) {
  Decoder(run: fn(s) { Ok(s) })
}

/// Parse an integer.
pub fn int() -> Decoder(Int) {
  Decoder(run: fn(s) {
    int.parse(s)
    |> result.replace_error("Expected integer, got: " <> s)
  })
}

/// Parse a float.
pub fn float() -> Decoder(Float) {
  Decoder(run: fn(s) {
    float.parse(s)
    |> result.replace_error("Expected float, got: " <> s)
  })
}

/// Parse a boolean. Accepts (case-insensitive): true/yes/1/on → True; false/no/0/off → False.
pub fn bool() -> Decoder(Bool) {
  Decoder(run: fn(s) {
    case string.lowercase(s) {
      "true" | "yes" | "1" | "on" -> Ok(True)
      "false" | "no" | "0" | "off" -> Ok(False)
      _ -> Error("Expected boolean, got: " <> s)
    }
  })
}

// ---------------------------------------------------------------------------
// Combinators
// ---------------------------------------------------------------------------

/// Transform the decoded value with a pure function.
pub fn map(decoder: Decoder(a), f: fn(a) -> b) -> Decoder(b) {
  Decoder(run: fn(s) {
    use value <- result.try(decoder.run(s))
    Ok(f(value))
  })
}

/// Chain a decoder with a fallible transformation.
pub fn then(decoder: Decoder(a), f: fn(a) -> Result(b, String)) -> Decoder(b) {
  Decoder(run: fn(s) {
    use value <- result.try(decoder.run(s))
    f(value)
  })
}

/// Run an additional validation on the decoded value.
pub fn validated(
  decoder: Decoder(a),
  validator: fn(a) -> Result(a, String),
) -> Decoder(a) {
  Decoder(run: fn(s) {
    use value <- result.try(decoder.run(s))
    validator(value)
  })
}

// ---------------------------------------------------------------------------
// Common decoders
// ---------------------------------------------------------------------------

/// Parse an integer that must be within `[min, max]`.
pub fn int_range(min min: Int, max max: Int) -> Decoder(Int) {
  int()
  |> validated(fn(n) {
    case n >= min && n <= max {
      True -> Ok(n)
      False ->
        Error(
          "Must be between "
          <> int.to_string(min)
          <> " and "
          <> int.to_string(max),
        )
    }
  })
}

/// Parse a float that must be within `[min, max]`.
pub fn float_range(min min: Float, max max: Float) -> Decoder(Float) {
  float()
  |> validated(fn(n) {
    case n >=. min && n <=. max {
      True -> Ok(n)
      False ->
        Error(
          "Must be between "
          <> float.to_string(min)
          <> " and "
          <> float.to_string(max),
        )
    }
  })
}

/// Parse a valid URI.  Note that this is very permissive (accepts "localhost", etc.).
/// Use `url_with_scheme` or `web_url` for stricter validation.
pub fn url() -> Decoder(Uri) {
  string()
  |> then(fn(s) {
    uri.parse(s)
    |> result.replace_error("Invalid URL format: " <> s)
  })
}

/// Parse a valid URI that must have one of requested schemes (e.g., ["https"]).
pub fn url_with_scheme(schemes: List(String)) -> Decoder(Uri) {
  url()
  |> validated(fn(u) {
    case u.scheme {
      Some(s) -> {
        case list.contains(schemes, s) {
          True -> Ok(u)
          False ->
            Error(
              "Invalid scheme: "
              <> s
              <> ". Expected one of: "
              <> string.join(schemes, ", "),
            )
        }
      }
      None ->
        Error(
          "Missing URL scheme. Expected one of: " <> string.join(schemes, ", "),
        )
    }
  })
}

/// Shortcut for `url_with_scheme(["http", "https"])`.
pub fn web_url() -> Decoder(Uri) {
  url_with_scheme(["http", "https"])
}

/// Require that the string starts with a given prefix.
pub fn string_prefix(prefix: String) -> Decoder(String) {
  string()
  |> validated(fn(s) {
    case string.starts_with(s, prefix) {
      True -> Ok(s)
      False -> Error("Must start with \"" <> prefix <> "\"")
    }
  })
}

/// Require a non-empty (after trimming) string.
pub fn non_empty_string() -> Decoder(String) {
  string()
  |> validated(fn(s) {
    case string.trim(s) {
      "" -> Error("Must not be empty")
      trimmed -> Ok(trimmed)
    }
  })
}

/// Split a string by a separator into a list of trimmed, non-empty strings.
pub fn string_list(separator separator: String) -> Decoder(List(String)) {
  string()
  |> map(fn(s) {
    s
    |> string.split(separator)
    |> list.map(string.trim)
    |> list.filter(fn(x) { x != "" })
  })
}

/// Split a string by a separator and parse each element as an integer.
pub fn int_list(separator separator: String) -> Decoder(List(Int)) {
  string_list(separator: separator)
  |> then(fn(strings) {
    strings
    |> list.try_map(fn(s) {
      int.parse(s)
      |> result.replace_error("Invalid integer in list: " <> s)
    })
  })
}

/// Parse a TCP/UDP port number (1–65 535).
pub fn port() -> Decoder(Int) {
  int_range(min: 1, max: 65_535)
}

/// Accept only values that appear in `allowed` (case-sensitive).
pub fn one_of(allowed: List(String)) -> Decoder(String) {
  Decoder(run: fn(s) {
    case list.contains(allowed, s) {
      True -> Ok(s)
      False ->
        Error(
          "Must be one of: " <> string.join(allowed, ", ") <> "; got: " <> s,
        )
    }
  })
}
