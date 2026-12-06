#!/bin/sh
# Loads the JavaScript build of envie as native ES modules in headless Chrome
# and checks that it works as a no-op there. Run `gleam build --target
# javascript` first. Set CHROME to the browser binary if it is not on PATH.
set -eu

root=$(cd "$(dirname "$0")/../.." && pwd)
chrome=${CHROME:-$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)}
[ -n "$chrome" ] || { echo "Chrome not found: set CHROME" >&2; exit 1; }

site=$(mktemp -d)
cp "$root/scripts/browser/check.html" "$site/index.html"
ln -s "$root/build/dev/javascript" "$site/build"

port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$site" >/dev/null 2>&1 &
server=$!
trap 'kill $server 2>/dev/null; wait $server 2>/dev/null || true; rm -rf "$site"' EXIT
sleep 1

result=$("$chrome" --headless=new --disable-gpu --no-sandbox \
  --virtual-time-budget=5000 --dump-dom "http://127.0.0.1:$port/" 2>/dev/null \
  | python3 -c 'import html, re, sys; m = re.search(r"<pre id=\"out\">(.*?)</pre>", sys.stdin.read(), re.S); print(html.unescape(m.group(1)) if m else "FAIL: no output")')

echo "$result"
[ "$result" = "PASS" ]
