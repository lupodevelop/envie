// Loads the JavaScript build of envie as native ES modules in Chromium,
// Firefox and WebKit, and checks that it works as a no-op in a browser.
// Run `gleam build --target javascript` first.
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { dirname, join, normalize, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { chromium, firefox, webkit } from "playwright";

const here = dirname(fileURLToPath(import.meta.url));
const build = join(here, "..", "..", "build", "dev", "javascript");
const types = { ".html": "text/html", ".mjs": "text/javascript" };

// "/" is the check page, "/build/..." the Gleam JavaScript build.
const server = createServer(async (req, res) => {
  const url = new URL(req.url, "http://localhost");
  const file =
    url.pathname === "/"
      ? join(here, "check.html")
      : normalize(join(build, url.pathname.replace(/^\/build\//, "")));
  if (file !== join(here, "check.html") && !file.startsWith(build + sep)) {
    res.writeHead(403).end();
    return;
  }
  try {
    const body = await readFile(file);
    const ext = file.slice(file.lastIndexOf("."));
    res.writeHead(200, { "content-type": types[ext] ?? "application/octet-stream" });
    res.end(body);
  } catch {
    res.writeHead(404).end();
  }
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const origin = `http://127.0.0.1:${server.address().port}/`;

let failed = false;
for (const engine of [chromium, firefox, webkit]) {
  const browser = await engine.launch();
  try {
    const page = await browser.newPage();
    await page.goto(origin);
    const out = page.locator("#out");
    await out.filter({ hasNotText: "module script did not run" }).waitFor({ timeout: 10_000 })
      .catch(() => {});
    const result = await out.textContent();
    console.log(`${engine.name()}: ${result}`);
    if (result !== "PASS") failed = true;
  } finally {
    await browser.close();
  }
}
server.close();
process.exit(failed ? 1 : 0);
