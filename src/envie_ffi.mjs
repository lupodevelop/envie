import { Ok, Error, toList } from "./gleam.mjs";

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

export function read_file(path) {
  // Deno support
  if (globalThis.Deno?.readTextFileSync) {
    try {
      return new Ok(globalThis.Deno.readTextFileSync(path));
    } catch {
      return new Error(undefined);
    }
  }

  // Node and Bun. getBuiltinModule avoids a static import of a Node builtin,
  // which would stop the module from loading in a browser.
  const fs = globalThis.process?.getBuiltinModule?.("node:fs");
  if (fs) {
    try {
      return new Ok(fs.readFileSync(path, "utf8"));
    } catch {
      return new Error(undefined);
    }
  }

  // Impossible to read files synchronously in browser
  return new Error(undefined);
}

export function rescue(fn) {
  try {
    return new Ok(fn());
  } catch (e) {
    return new Error(e?.message ?? String(e));
  }
}
