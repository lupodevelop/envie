# Schema

As your app grows, configuration tends to spread across modules and become harder to validate and reason about.

`envie/schema` keeps everything in one place.

```gleam
import envie/schema
import envie/decode

pub type Config {
  Config(
    port: Int,
    debug: Bool,
  )
}

let config_schema =
  schema.build2(
    schema.field("PORT", decode.int())
    |> schema.default(3000),

    schema.field("DEBUG", decode.bool())
    |> schema.default(False),

    Config,
  )

let assert Ok(config) = schema.load(config_schema)
```

This gives you:

- one place for config declarations
- typed parsing and validation
- explicit defaults and optional values

Mark sensitive fields with `schema.secret`. Their value is masked in inspection data and never appears in errors, so a failed load can be logged safely:

```gleam
schema.field("API_KEY", decode.non_empty_string())
|> schema.secret
```

`schema.secret` only covers schema fields. Errors from `envie.require*` still include the raw value.

## Debugging configuration

When configuration becomes non-trivial, it's often unclear:

- which values were actually read
- which defaults were applied
- where a failure happened

`envie/inspect` lets you trace configuration loading.

`load_with_trace` returns the parsed config plus an `InspectData` snapshot of every field (decoded value, default applied, error, secret masking).

```gleam
import envie/inspect

let assert Ok(#(config, trace)) = inspect.load_with_trace(config_schema)
// trace.fields: List(schema.InspectField)
```

`inspect.snapshot(schema)` returns just the snapshot without loading.

Useful for debugging production issues or validating deployments.
