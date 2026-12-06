# `.env` file loading

Load `.env` files with comments, quoted values, and `export` prefixes.
By default, existing environment values are preserved.
Variable names may use ASCII letters, digits, `_`, `.` and `-`; any other name is a parse error.
A quoted value must close on the same line: multi-line values are not supported, and an unclosed quote is a parse error.
Use `load_override` / `load_override_from` to overwrite.

```gleam
let assert Ok(Nil) = envie.load()
let assert Ok(Nil) = envie.load_from("config/.env.local")
let assert Ok(Nil) = envie.load_from_string("PORT=8080")

let assert Ok(Nil) = envie.load_override()
```

Example `.env` file:

```env
# Application
PORT=8080
DEBUG=true

# Secrets
export API_KEY="sk-1234567890"
DB_PASSWORD='hunter2'
```

## Multiple environments

For more complex setups (multiple environments, overrides, deployments), load multiple `.env` files with explicit priority.

```gleam
import envie/dotenv

let assert Ok(Nil) =
  dotenv.load([
    dotenv.override(".env"),
    dotenv.optional(".env.local"),
    dotenv.required(".env.production"),
  ])
```

- `override` overwrites existing values
- `optional` is ignored if missing
- `required` fails if missing

`optional` and `required` never replace a variable that was already set before loading, so the real environment wins over files. Between files, a later one wins over an earlier one.
