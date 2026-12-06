# Testing utilities

Helpers that guarantee the environment is restored after each test.

```gleam
import envie
import envie/testing

pub fn my_feature_test() {
  testing.with_env([#("PORT", "3000"), #("DEBUG", "true")], fn() {
    let port = envie.get_int("PORT", 8080)
    port |> should.equal(3000)
  })
  // Original environment is restored automatically
}

pub fn isolated_test() {
  testing.isolated(fn() {
    envie.get("PATH") |> should.equal(Error(Nil))
  })
  // Everything restored
}
```

> [!WARNING]
> **Test concurrency**: environment variables are global to the process. gleeunit runs tests one after another, so the `testing.*` helpers do not interfere with each other. With a test runner that runs tests concurrently, tests that change the same variables can see each other's values.
