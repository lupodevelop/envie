/// Schema-aware inspection utilities for `envie`.
///
/// Opt-in inspection for schema loads.

import envie/error
import envie/schema as schema

pub type InspectData {
  InspectData(fields: List(schema.InspectField))
}

/// Return a snapshot of the schema fields with decoded values, defaults,
/// errors, and secret masking.
pub fn snapshot(a: schema.Schema(b)) -> InspectData {
  InspectData(schema.inspect_fields(a))
}

/// Load a schema and return both the parsed config and inspection data.
pub fn load_with_trace(a: schema.Schema(b)) -> Result(#(b, InspectData), error.Error) {
  case schema.load(a) {
    Ok(value) -> Ok(#(value, InspectData(schema.inspect_fields(a))))
    Error(err) -> Error(err)
  }
}
