import envie/decode
import gleam/list
import gleam/result
import gleeunit/should

// ---------------------------------------------------------------------------
// Primitive decoders
// ---------------------------------------------------------------------------

pub fn string_decoder_test() {
  let decoder = decode.string()
  let decode.Decoder(run) = decoder
  run("hello") |> should.equal(Ok("hello"))
}

pub fn int_decoder_valid_test() {
  let decoder = decode.int()
  let decode.Decoder(run) = decoder
  run("123") |> should.equal(Ok(123))
}

pub fn int_decoder_negative_test() {
  let decoder = decode.int()
  let decode.Decoder(run) = decoder
  run("-42") |> should.equal(Ok(-42))
}

pub fn int_decoder_invalid_test() {
  let decoder = decode.int()
  let decode.Decoder(run) = decoder
  case run("abc") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn float_decoder_valid_test() {
  let decoder = decode.float()
  let decode.Decoder(run) = decoder
  run("3.14") |> should.equal(Ok(3.14))
}

pub fn float_decoder_invalid_test() {
  let decoder = decode.float()
  let decode.Decoder(run) = decoder
  case run("abc") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn bool_decoder_true_test() {
  let decoder = decode.bool()
  let decode.Decoder(run) = decoder
  run("true") |> should.equal(Ok(True))
}

pub fn bool_decoder_yes_test() {
  let decoder = decode.bool()
  let decode.Decoder(run) = decoder
  run("YES") |> should.equal(Ok(True))
}

pub fn bool_decoder_false_test() {
  let decoder = decode.bool()
  let decode.Decoder(run) = decoder
  run("false") |> should.equal(Ok(False))
}

pub fn bool_decoder_off_test() {
  let decoder = decode.bool()
  let decode.Decoder(run) = decoder
  run("OFF") |> should.equal(Ok(False))
}

pub fn bool_decoder_invalid_test() {
  let decoder = decode.bool()
  let decode.Decoder(run) = decoder
  case run("maybe") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// Combinators
// ---------------------------------------------------------------------------

pub fn map_test() {
  let decoder = decode.int() |> decode.map(fn(n) { n * 2 })
  let decode.Decoder(run) = decoder
  run("5") |> should.equal(Ok(10))
}

pub fn then_success_test() {
  let decoder =
    decode.int()
    |> decode.then(fn(n) {
      case n > 0 {
        True -> Ok(n)
        False -> Error("Must be positive")
      }
    })
  let decode.Decoder(run) = decoder
  run("5") |> should.equal(Ok(5))
}

pub fn then_failure_test() {
  let decoder =
    decode.int()
    |> decode.then(fn(n) {
      case n > 0 {
        True -> Ok(n)
        False -> Error("Must be positive")
      }
    })
  let decode.Decoder(run) = decoder
  case run("-5") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn validated_success_test() {
  let decoder =
    decode.int()
    |> decode.validated(fn(n) {
      case n > 0 {
        True -> Ok(n)
        False -> Error("Must be positive")
      }
    })
  let decode.Decoder(run) = decoder
  run("5") |> should.equal(Ok(5))
}

pub fn validated_failure_test() {
  let decoder =
    decode.int()
    |> decode.validated(fn(n) {
      case n > 0 {
        True -> Ok(n)
        False -> Error("Must be positive")
      }
    })
  let decode.Decoder(run) = decoder
  case run("-5") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// Common decoders
// ---------------------------------------------------------------------------

pub fn int_range_valid_test() {
  let decoder = decode.int_range(min: 10, max: 20)
  let decode.Decoder(run) = decoder
  run("15") |> should.equal(Ok(15))
}

pub fn int_range_at_min_test() {
  let decoder = decode.int_range(min: 10, max: 20)
  let decode.Decoder(run) = decoder
  run("10") |> should.equal(Ok(10))
}

pub fn int_range_at_max_test() {
  let decoder = decode.int_range(min: 10, max: 20)
  let decode.Decoder(run) = decoder
  run("20") |> should.equal(Ok(20))
}

pub fn int_range_too_low_test() {
  let decoder = decode.int_range(min: 10, max: 20)
  let decode.Decoder(run) = decoder
  case run("5") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn int_range_too_high_test() {
  let decoder = decode.int_range(min: 10, max: 20)
  let decode.Decoder(run) = decoder
  case run("25") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn url_valid_test() {
  let decoder = decode.url()
  let decode.Decoder(run) = decoder
  case run("https://example.com") {
    Ok(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn string_prefix_valid_test() {
  let decoder = decode.string_prefix("sk-")
  let decode.Decoder(run) = decoder
  run("sk-1234") |> should.equal(Ok("sk-1234"))
}

pub fn string_prefix_invalid_test() {
  let decoder = decode.string_prefix("sk-")
  let decode.Decoder(run) = decoder
  case run("bad-key") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn non_empty_string_valid_test() {
  let decoder = decode.non_empty_string()
  let decode.Decoder(run) = decoder
  run("hello") |> should.equal(Ok("hello"))
}

pub fn non_empty_string_trim_test() {
  let decoder = decode.non_empty_string()
  let decode.Decoder(run) = decoder
  run("  hello  ") |> should.equal(Ok("hello"))
}

pub fn non_empty_string_blank_test() {
  let decoder = decode.non_empty_string()
  let decode.Decoder(run) = decoder
  case run("   ") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn string_list_test() {
  let decoder = decode.string_list(separator: ",")
  let decode.Decoder(run) = decoder
  run("a,b,c") |> should.equal(Ok(["a", "b", "c"]))
}

pub fn string_list_with_spaces_test() {
  let decoder = decode.string_list(separator: ",")
  let decode.Decoder(run) = decoder
  run("a , b , c") |> should.equal(Ok(["a", "b", "c"]))
}

pub fn int_list_valid_test() {
  let decoder = decode.int_list(separator: ",")
  let decode.Decoder(run) = decoder
  run("1,2,3") |> should.equal(Ok([1, 2, 3]))
}

pub fn int_list_invalid_test() {
  let decoder = decode.int_list(separator: ",")
  let decode.Decoder(run) = decoder
  case run("1,abc,3") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn port_valid_test() {
  let decoder = decode.port()
  let decode.Decoder(run) = decoder
  run("8080") |> should.equal(Ok(8080))
}

pub fn port_too_low_test() {
  let decoder = decode.port()
  let decode.Decoder(run) = decoder
  case run("0") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn port_privileged_test() {
  let decoder = decode.port()
  let decode.Decoder(run) = decoder
  run("80") |> should.equal(Ok(80))
}

// ---------------------------------------------------------------------------
// one_of decoder
// ---------------------------------------------------------------------------

pub fn one_of_valid_test() {
  let decoder = decode.one_of(["dev", "staging", "prod"])
  let decode.Decoder(run) = decoder
  run("staging") |> should.equal(Ok("staging"))
}

pub fn one_of_invalid_test() {
  let decoder = decode.one_of(["dev", "staging", "prod"])
  let decode.Decoder(run) = decoder
  case run("testing") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn one_of_case_sensitive_test() {
  let decoder = decode.one_of(["dev", "prod"])
  let decode.Decoder(run) = decoder
  case run("DEV") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// float_range decoder
// ---------------------------------------------------------------------------

pub fn float_range_valid_test() {
  let decoder = decode.float_range(min: 0.0, max: 1.0)
  let decode.Decoder(run) = decoder
  run("0.5") |> should.equal(Ok(0.5))
}

pub fn float_range_at_min_test() {
  let decoder = decode.float_range(min: 0.0, max: 1.0)
  let decode.Decoder(run) = decoder
  run("0.0") |> should.equal(Ok(0.0))
}

pub fn float_range_at_max_test() {
  let decoder = decode.float_range(min: 0.0, max: 1.0)
  let decode.Decoder(run) = decoder
  run("1.0") |> should.equal(Ok(1.0))
}

pub fn float_range_too_low_test() {
  let decoder = decode.float_range(min: 0.0, max: 1.0)
  let decode.Decoder(run) = decoder
  case run("-0.5") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn float_range_too_high_test() {
  let decoder = decode.float_range(min: 0.0, max: 1.0)
  let decode.Decoder(run) = decoder
  case run("1.5") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

// ---------------------------------------------------------------------------
// strict URL decoders
// ---------------------------------------------------------------------------

pub fn url_with_scheme_valid_test() {
  let decoder = decode.url_with_scheme(["https"])
  let decode.Decoder(run) = decoder
  case run("https://example.com") {
    Ok(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn url_with_scheme_invalid_scheme_test() {
  let decoder = decode.url_with_scheme(["https"])
  let decode.Decoder(run) = decoder
  case run("http://example.com") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn url_with_scheme_missing_scheme_test() {
  let decoder = decode.url_with_scheme(["https"])
  let decode.Decoder(run) = decoder
  case run("localhost") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn web_url_valid_http_test() {
  let decoder = decode.web_url()
  let decode.Decoder(run) = decoder
  case run("http://example.com") {
    Ok(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn web_url_invalid_test() {
  let decoder = decode.web_url()
  let decode.Decoder(run) = decoder
  case run("postgres://localhost") {
    Error(_) -> True
    _ -> False
  }
  |> should.be_true()
}

pub fn port_boundaries_test() {
  let decoder = decode.port()
  ["0", "1", "65535", "65536"]
  |> list.map(fn(s) { decoder.run(s) |> result.is_ok })
  |> should.equal([False, True, True, False])
}
