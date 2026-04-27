# Quick start

Install:

```sh
gleam add envie
```

Use:

```gleam
import envie

pub fn main() {
  let port = envie.get_int("PORT", 3000)
  let debug = envie.get_bool("DEBUG", False)

  // That's it. No setup, no ceremony.
}
```

## Core API

Read, write, and remove environment variables on any target.

```gleam
envie.get("HOME")           // -> Ok("/Users/you")
envie.set("APP_ENV", "production")
envie.unset("TEMP_TOKEN")
let all = envie.all()       // -> Dict(String, String)
```

## Type-safe getters

Parse common types with defaults.

```gleam
let port    = envie.get_int("PORT", 3000)
let ratio   = envie.get_float("RATIO", 1.0)
let debug   = envie.get_bool("DEBUG", False)
let origins = envie.get_string_list("ORIGINS", separator: ",", default: [])
```

Boolean parsing accepts:

- `true`, `yes`, `1`, `on`
- `false`, `no`, `0`, `off`

## Next steps

- [Validated access](validation.md): fail fast on missing or invalid values
- [`.env` files](dotenv.md): load from disk, multiple environments
- [Schema](schema.md): structured config in one place
- [Testing utilities](testing.md): restore env after tests
- [API reference](api-reference.md): full function list
