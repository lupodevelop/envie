/// Test helpers for managing environment variables.
///
/// Restore environment state after the test runs.
import envie
import gleam/dict
import gleam/list

@external(erlang, "envie_ffi", "rescue")
@external(javascript, "../envie_ffi.mjs", "rescue")
fn rescue(f: fn() -> a) -> Result(a, String)

/// Run `test_fn` with the given environment variables set.
/// Previous values are saved and restored afterwards (panic-safe).
pub fn with_env(vars: List(#(String, String)), test_fn: fn() -> a) -> a {
  envie.with_vars(vars, test_fn)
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
