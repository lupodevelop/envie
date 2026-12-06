import { Ok, Error } from "./gleam.mjs";

// Reads and writes process.env directly, so envie can be checked against
// what the runtime actually holds.
export function native_get(name) {
  const value = process.env[name];
  return value === undefined ? new Error(undefined) : new Ok(value);
}

export function native_set(name, value) {
  process.env[name] = value;
  return undefined;
}

export function leading_combining_mark_crashes() {
  return false;
}

export function supplementary_chars_rejected() {
  return false;
}

export function nfc(value) {
  return value.normalize("NFC");
}
