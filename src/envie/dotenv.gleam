/// Minimal `.env` loader for `envie`.
///
/// Supports optional, required, and override file loading.
import envie
import envie/error
import envie/parse
import envie/schema
import gleam/list
import gleam/result

pub type DotenvSource {
  Override(path: String)
  Optional(path: String)
  Required(path: String)
}

pub fn override(path: String) -> DotenvSource {
  Override(path)
}

pub fn optional(path: String) -> DotenvSource {
  Optional(path)
}

pub fn required(path: String) -> DotenvSource {
  Required(path)
}

pub fn parse(
  content: String,
) -> Result(List(#(String, String)), List(error.ParseError)) {
  parse.parse_dotenv(content)
}

pub fn parse_file(
  path: String,
) -> Result(List(#(String, String)), error.LoadError) {
  use content <- result.try(envie.read_dotenv_file(path))
  parse.parse_dotenv(content) |> result.map_error(error.ParseError)
}

pub type LoadSchemaError {
  LoadError(error.LoadError)
  ConfigError(error.Error)
}

pub fn load(sources: List(DotenvSource)) -> Result(Nil, error.LoadError) {
  use vars <- result.map(vars_from_sources(sources))
  list.each(vars, fn(pair) { envie.set(pair.0, pair.1) })
}

pub fn load_schema(
  source: DotenvSource,
  schema: schema.Schema(a),
) -> Result(a, LoadSchemaError) {
  load_schema_from([source], schema)
}

pub fn load_schema_from(
  sources: List(DotenvSource),
  schema: schema.Schema(a),
) -> Result(a, LoadSchemaError) {
  use vars <- result.try(
    vars_from_sources(sources) |> result.map_error(LoadError),
  )
  envie.with_vars(vars, fn() {
    schema.load(schema) |> result.map_error(ConfigError)
  })
}

// -- internal helpers -------------------------------------------------------

fn vars_from_source(
  source: DotenvSource,
) -> Result(List(#(String, String)), error.LoadError) {
  case source {
    Override(path) | Required(path) -> parse_file(path)
    Optional(path) ->
      case parse_file(path) {
        Error(error.FileNotFound(_)) -> Ok([])
        other -> other
      }
  }
}

/// Collect the variables to set, in source order, so a later file wins over
/// an earlier one. Only `Override` sources may replace a variable that was
/// already in the environment before loading; this runs before anything is
/// set, so `envie.get` sees that original environment.
fn vars_from_sources(
  sources: List(DotenvSource),
) -> Result(List(#(String, String)), error.LoadError) {
  list.try_map(sources, fn(source) {
    use vars <- result.map(vars_from_source(source))
    case source {
      Override(_) -> vars
      Optional(_) | Required(_) ->
        list.filter(vars, fn(pair) { result.is_error(envie.get(pair.0)) })
    }
  })
  |> result.map(list.flatten)
}
