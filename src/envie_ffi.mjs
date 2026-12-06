import { Ok, Error, toList } from "./gleam.mjs";
import { NotFound, Unreadable } from "./envie.mjs";

const getEnv = () => {
  if (globalThis.process?.env) return globalThis.process.env;
  if (globalThis.Deno?.env) return globalThis.Deno.env.toObject();
  return {};
};

export function get_env(name) {
  const env = getEnv();
  const value = env[name];
  // Plain lookups also hit Object.prototype ("toString", "__proto__", ...).
  if (typeof value !== "string") return new Error(undefined);
  return new Ok(value);
}

export function set_env(name, value) {
  if (globalThis.process?.env) globalThis.process.env[name] = value;
  if (globalThis.Deno?.env) globalThis.Deno.env.set(name, value);
  return undefined;
}

export function unset_env(name) {
  if (globalThis.process?.env) delete globalThis.process.env[name];
  if (globalThis.Deno?.env) globalThis.Deno.env.delete(name);
  return undefined;
}

export function all_env() {
  const env = getEnv();
  return toList(Object.entries(env));
}

const utf8 = new TextDecoder("utf-8", { fatal: true });

// Same reasons as the Erlang FFI for the common cases. Deno reports a
// missing --allow-read as NotCapable.
function readFailure(e) {
  if (e?.code === "ENOENT") return new NotFound();
  if (e?.code === "EISDIR") return new Unreadable("is a directory");
  if (e?.code === "EACCES" || e?.name === "NotCapable") {
    return new Unreadable("permission denied");
  }
  return new Unreadable(String(e?.message ?? e));
}

// Browsers cannot read files, so there every file counts as missing.
export function read_file(path) {
  // getBuiltinModule avoids a static import of a Node builtin, which would
  // stop the module from loading in a browser.
  const fs = globalThis.Deno ?? globalThis.process?.getBuiltinModule?.("node:fs");
  if (!fs?.readFileSync) return new Error(new NotFound());

  let bytes;
  try {
    bytes = fs.readFileSync(path);
  } catch (e) {
    return new Error(readFailure(e));
  }
  try {
    return new Ok(utf8.decode(bytes));
  } catch {
    return new Error(new Unreadable("invalid UTF-8"));
  }
}

export function rescue(fn) {
  try {
    return new Ok(fn());
  } catch (e) {
    return new Error(e?.message ?? String(e));
  }
}
