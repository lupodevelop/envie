/// Test helpers for managing environment variables.
///
/// Restore environment state after the test runs.
import envie
import gleam/dict.{type Dict}
import gleam/list
import gleam/option.{type Option, None, Some}

@external(erlang, "envie_ffi", "rescue")
@external(javascript, "../envie_ffi.mjs", "rescue")
fn rescue(f: fn() -> a) -> Result(a, String)

/// Run `test_fn` with the given environment variables set.
/// Previous values are saved and restored afterwards (panic-safe).
pub fn with_env(vars: List(#(String, String)), test_fn: fn() -> a) -> a {
  let original = save_env(vars)

  list.each(vars, fn(pair) {
    let #(key, value) = pair
    envie.set(key, value)
  })

  let result = rescue(test_fn)

  restore_env(original)

  case result {
    Ok(value) -> value
    Error(msg) -> panic as msg
  }
}

/// Run `test_fn` with an empty environment; original env is restored afterwards.
pub fn isolated(test_fn: fn() -> a) -> a {
  let original_env = envie.all()

  dict.keys(original_env)
  |> list.each(envie.unset)

  let result = rescue(test_fn)

  let current_env = envie.all()
  dict.to_list(current_env)
  |> list.each(fn(pair) {
    let #(key, _) = pair
    case dict.get(original_env, key) {
      Ok(_) -> Nil
      Error(_) -> envie.unset(key)
    }
  })

  dict.to_list(original_env)
  |> list.each(fn(pair) {
    let #(key, value) = pair
    envie.set(key, value)
  })

  case result {
    Ok(value) -> value
    Error(msg) -> panic as msg
  }
}

/// Parse `content` as `.env`, set the variables for `test_fn`, then restore the env.
pub fn with_dotenv_content(content: String, test_fn: fn() -> a) -> a {
  let assert Ok(vars) = envie.parse_dotenv(content)
  with_env(vars, test_fn)
}

// -- internal helpers -------------------------------------------------------

fn save_env(vars: List(#(String, String))) -> Dict(String, Option(String)) {
  vars
  |> list.map(fn(pair) {
    let #(key, _) = pair
    let original = case envie.get(key) {
      Ok(value) -> Some(value)
      Error(_) -> None
    }
    #(key, original)
  })
  |> dict.from_list
}

fn restore_env(saved: Dict(String, Option(String))) -> Nil {
  dict.to_list(saved)
  |> list.each(fn(pair) {
    let #(key, maybe_value) = pair
    case maybe_value {
      Some(value) -> envie.set(key, value)
      None -> envie.unset(key)
    }
  })
}
