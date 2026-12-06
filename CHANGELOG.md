# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.1] - 2026-12-06

### Fixed

- **Erlang: Unicode names and values**: `get`, `set`, `unset` and `all` now handle non-ASCII text. Before, a value such as `日本` crashed `get` and `all` with `badarg`, `café` came back as invalid UTF-8, and values written by `set` reached the OS double-encoded. (Daniele)
- **Secret values leaked in errors**: a `schema.secret` field that failed to decode put its raw value in the `InvalidValue` error, both in the value and in the decoder's reason, so `format_error` and the inspect snapshot printed it. The value is now replaced with `********` in both places. (Daniele)
- **Invalid `.env` variable names**: names with characters other than ASCII letters, digits, `_`, `.` and `-` are now a `ParseError` with the line number. Before, they were accepted, and names such as one containing NUL crashed the load on Erlang and Deno. (Daniele)
- **Unclosed quotes in `.env`**: a value such as `KEY="abc` is now a `ParseError`. Before, it loaded silently with escapes left unprocessed, and a multi-line quoted value kept only its first line. (Daniele)
- **UTF-8 BOM in `.env`**: a leading byte order mark, common in files saved on Windows, is now ignored. Before, it became part of the first variable name. (Daniele)
- **`dotenv` sources overwrote the environment**: `dotenv.optional` and `dotenv.required` now keep variables that were already set, as documented; only `dotenv.override` replaces them. This also applies to `load_schema` and `load_schema_from`, where a `.env` file used to win over the real environment. Between files, a later one still wins. (Daniele)
- **Environment not restored after a panic**: `dotenv.load_schema` and `load_schema_from` now restore the environment even if decoding the schema panics. (Daniele)
- **JavaScript: prototype names**: `get("toString")`, `get("__proto__")` and similar returned values from `Object.prototype` instead of `Error(Nil)`. (Daniele)
- **Browser builds**: the JavaScript FFI no longer imports the Node builtin `module`, which made browser bundles fail. `.env` files are now read through `process.getBuiltinModule`, so Node.js 20.16 or later is needed to load them. (Daniele)
- **`.env` read errors**: a file that exists but cannot be read (a directory, no permission, invalid UTF-8) is now a `ReadError` with the reason, instead of `FileNotFound`. `dotenv.optional` still skips missing files but now reports unreadable ones. Before, invalid UTF-8 was accepted on Erlang as a corrupt string and replaced with `\u{FFFD}` on JavaScript. (Daniele)
- **Combining marks in `.env` values**: the parser now reads values code point by code point. Before, a combining mark such as U+0301 right after a quote, backslash, `#` or space merged with it, so quotes and escapes were not recognised, inline comments were kept on Erlang only, and Erlang and JavaScript returned different values. (Daniele)
- **Erlang: `all()` with combining marks**: a variable whose value starts with a combining mark such as U+0301 came back under the key `NAME=<value>` with an empty value. Hidden Windows entries such as `=C:` are no longer returned either. (Daniele)

## [1.2.0] - 2026-04-27

### Added

- **Docs folder**: split README into `docs/quickstart.md`, `docs/validation.md`, `docs/dotenv.md`, `docs/schema.md`, `docs/testing.md`, `docs/api-reference.md`. The README now points to these for detailed usage.
- **New logo**: replaced `assets/img/envie.png` with `assets/img/logo.png` and updated the README to reference the new asset via a relative path.

### Changed

- **README**: slimmed down to a short overview (install, features, doc links). Detailed examples and the full API table moved to `docs/`.
- **Error formatter output**: `Error` messages now use `":"` instead of an em-dash as separator. `InvalidValue` formats as `NAME: invalid value "value": reason`; `DecodeError` formats as `NAME: decode error: details`. Update any string-matching tests or log assertions accordingly.


## [1.1.0] - 2026-04-11

### Added

- **Schema support**: new `envie/schema` module with typed config definitions, `field`, `default`, `optional`, `secret`, `build1`, `build2`, `build3`, `load`, and schema metadata inspection.
- **Advanced dotenv loading**: new `envie/dotenv` module with `override`, `optional`, and `required` file sources, plus `load`, `load_schema`, and `load_schema_from` for predictable multi-file loading.
- **Inspection tooling**: new `envie/inspect` module with `snapshot` and `load_with_trace` to trace schema field loading, defaults, secrets, and validation errors.

### Fixed

- **JavaScript target**: improved Node.js ESM support in `envie_ffi.mjs` so `.env` file loading works correctly in JS tests.

### Changed

- Nothing removed or renamed from the public API surface. All additions are backwards-compatible.

## [1.0.0] - 2026-02-28

### Added

- **Core API**: `get`, `set`, `unset`, `all` for basic environment variable access.
- **Type-safe getters**: `get_int`, `get_float`, `get_bool`, `get_string_list` return a parsed value or a caller-supplied default.
- **Decoder system**: composable `Decoder(a)` type with primitives (`string`, `int`, `float`, `bool`) and combinators (`map`, `then`, `validated`).
- **Common decoders**: `int_range`, `float_range`, `url`, `port`, `non_empty_string`, `string_prefix`, `string_list`, `int_list`.
- **Validated access**: `require`, `require_string`, `require_int`, `require_int_range`, `require_float`, `require_float_range`, `require_url`, `require_url_with_scheme`, `require_web_url`, `require_non_empty_string`, `require_string_prefix`, `require_string_list`, `require_int_list`, `require_bool`, `require_port`, `require_one_of`.
- **`one_of` decoder**: composable decoder that accepts only values present in an allow-list, with a clear error message listing the valid options.
- **Optional access**: `optional(name, decoder)` returns `Ok(None)` for missing variables and `Ok(Some(value))` for valid ones.
- **.env file loading**: `load`, `load_from`, `load_from_string` parse and inject variables from `.env` files supporting comments, inline comments, blank lines, `export` prefix, and single/double-quoted values. By default existing environment variables are **not** overwritten; use `load_override`, `load_override_from`, or `load_from_string_override` to force overwrite. Double-quoted values support `\n`, `\t`, `\\`, and `\"` escape sequences.
- **Structured errors**: `Error`, `LoadError`, `ParseError` types with `format_error`, `format_errors`, `format_load_error` for human-readable messages.
- **Testing utilities**: `with_env`, `isolated`, `with_dotenv_content` in `envie/testing` guarantee environment restoration after each test; these helpers are panic-safe and restore the environment even if a test panics.
- **Cross-platform**: full support for Erlang/OTP and JavaScript (Node.js, Deno where applicable) targets through platform-specific FFI.
- **Zero runtime dependencies**: only `gleam_stdlib` is required at runtime. `gleeunit` is used as a development/test dependency.

### Fixed

- **Deduplicated boolean parsing**: the internal `parse_bool` helper in the main module was identical to `decode.bool()`. Removed the duplicate and `get_bool` now delegates to the canonical decoder, ensuring a single source of truth for accepted boolean representations.

### Changed

- Nothing in the public API surface has been removed or renamed. All additions are backwards-compatible.
