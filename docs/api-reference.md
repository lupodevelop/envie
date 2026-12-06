# API reference

| Function                    | Returns                       | Notes                                 |
|-----------------------------|-------------------------------|---------------------------------------|
| `get`                       | `Result(String, Nil)`         | Raw access                            |
| `set`                       | `Nil`                         |                                       |
| `unset`                     | `Nil`                         |                                       |
| `all`                       | `Dict(String, String)`        |                                       |
| `get_string`                | `String`                      | Falls back to caller-supplied default |
| `get_int`                   | `Int`                         | Falls back to caller-supplied default |
| `get_float`                 | `Float`                       | Falls back to caller-supplied default |
| `get_bool`                  | `Bool`                        | Falls back to default; true/yes/1/on  |
| `get_string_list`           | `List(String)`                | Falls back to default; splits & trims |
| `require`                   | `Result(a, Error)`            | Decoder-based                         |
| `require_string`            | `Result(String, Error)`       |                                       |
| `require_int`               | `Result(Int, Error)`          |                                       |
| `require_int_range`         | `Result(Int, Error)`          |                                       |
| `require_float`             | `Result(Float, Error)`        |                                       |
| `require_float_range`       | `Result(Float, Error)`        |                                       |
| `require_url`               | `Result(Uri, Error)`          | Permissive RFC parse                  |
| `require_url_with_scheme`   | `Result(Uri, Error)`          | e.g. ["postgres"]                     |
| `require_web_url`           | `Result(Uri, Error)`          | http or https only                    |
| `require_non_empty_string`  | `Result(String, Error)`       |                                       |
| `require_string_prefix`     | `Result(String, Error)`       |                                       |
| `require_string_list`       | `Result(List(String), Error)` |                                       |
| `require_int_list`          | `Result(List(Int), Error)`    |                                       |
| `require_bool`              | `Result(Bool, Error)`         | true/yes/1/on                         |
| `require_port`              | `Result(Int, Error)`          | 1 to 65535                            |
| `require_one_of`            | `Result(String, Error)`       | Allow-list check                      |
| `optional`                  | `Result(Option(a), Error)`    |                                       |
| `load`                      | `Result(Nil, LoadError)`      | `.env` in cwd                         |
| `load_from`                 | `Result(Nil, LoadError)`      | Custom path                           |
| `load_from_string`          | `Result(Nil, LoadError)`      | From string                           |
| `load_override`             | `Result(Nil, LoadError)`      | Overwrites env                        |
| `load_override_from`        | `Result(Nil, LoadError)`      | Overwrites env                        |
| `load_from_string_override` | `Result(Nil, LoadError)`      | Overwrites env                        |
| `format_error`              | `String`                      | Format a single `Error`               |
| `format_errors`             | `String`                      | Format a list of `Error`s             |
| `format_load_error`         | `String`                      | Format a `LoadError`                  |
| `parse_dotenv`              | `Result(pairs, parse errors)` | Parse only, no env mutation           |

## Cross-platform

envie works on Erlang and all major JavaScript runtimes.

- **Erlang/OTP**: uses `os:getenv/1`, `os:putenv/2`, `os:unsetenv/1`.
- **JavaScript (Node.js, Bun)**: uses `process.env` and the `fs` module, loaded with `process.getBuiltinModule` (Node.js 20.16 or later).
- **Erlang/OTP on macOS**: values are returned in Unicode NFC, so `e` followed by U+0301 comes back as `é`. A value that starts with a combining mark aborts the Erlang VM when it is read; this is a bug in OTP itself, not in envie. Linux is not affected.
- **Erlang/OTP on Windows**: `os:putenv` rejects characters above U+FFFF, such as emoji, so `set` and `.env` loading raise `badarg` for such values.
- **JavaScript (Deno)**: uses `Deno.env` and `Deno.readTextFileSync`.
- **JavaScript (Browser)**: environment variables and `.env` loading are safely disabled (returning `Error`) without crashing your build or runtime.

## Requirements

- Gleam **1.14** or newer.
- OTP 27+ on the BEAM.
- Only `gleam_stdlib`: no runtime dependencies.
