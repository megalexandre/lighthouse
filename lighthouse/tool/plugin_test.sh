#!/usr/bin/env bash
# The Jellyfin plugin end to end, on the test server (JELLYFIN_TEST_URL), as
# an admin installs it: from a plugin repository (a manifest.json and the
# zip, served from here), then a restart. Checks what it serves at
# /Lighthouse/, that the server's own web client and API still answer,
# and the same under a base URL.
#
# It changes the server for everyone (a plugin, its base URL, three
# restarts): tool/check.sh runs it last, alone. The server must have been
# set up (the server tests do it). Each run installs a newer version
# (0.x.y.<seconds>), which supersedes the last one: the update path too.
#
# The server downloads from this machine: JELLYFIN_TEST_CALLBACK_HOST is the
# address it reaches it at (CI: host.docker.internal); by default this
# container's own address, which the dev container's network routes.
set -euo pipefail
cd "$(dirname "$0")/.."

server=${JELLYFIN_TEST_URL:?is not set; rebuild the dev container}
host=${JELLYFIN_TEST_CALLBACK_HOST:-$(hostname -I | awk '{print $1}')}
port=8765
guid=$(sed -n 's/.*PluginId = new("\([0-9a-f-]*\)").*/\1/p' plugin/Plugin.cs)
version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
status() { curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "$@"; }
expect_status() { # expected, url, curl options...
  local want=$1 url=$2 got
  shift 2
  got=$(status "$@" "$url")
  [[ $got == "$want" ]] || fail "$url: $got, expected $want"
  echo "ok  $want $url"
}

step "Sign in as admin"
[[ $(curl -fsS "$server/System/Info/Public") == *'"StartupWizardCompleted":true'* ]] ||
  fail "the test server is not set up yet: run the server tests first (tool/check.sh does)"
client='MediaBrowser Client="lighthouse-plugin-test", Device="tool", DeviceId="lighthouse-plugin-test", Version="1"'
token=$(curl -fsS -X POST "$server/Users/AuthenticateByName" -H "Authorization: $client" \
  -H 'Content-Type: application/json' -d '{"Username":"admin","Pw":"admin-password"}' |
  python3 -c 'import json,sys; print(json.load(sys.stdin)["AccessToken"])')
auth="$client, Token=\"$token\""

# One past the installed one (a DLL's version parts stop at 65534): each
# run is an update of the last.
installed=$(curl -fsS "$server/Plugins" -H "Authorization: $auth" | python3 -c '
import json, sys
print(max([int(p["Version"].split(".")[3]) for p in json.load(sys.stdin)
           if p["Id"].replace("-", "") == sys.argv[1].replace("-", "")] or [0]))' "$guid")
plugin_version=$version.$((installed + 1))

# Built with that version: the server shows the DLL's. LIGHTHOUSE_REUSE_WEB=1
# reuses the web build already in build/web (CI makes it once).
build=()
[[ ${LIGHTHOUSE_REUSE_WEB:-} == 1 ]] && build=(--no-web-build)
LIGHTHOUSE_PLUGIN_VERSION=$plugin_version tool/build_plugin.sh "${build[@]}"
zip=build/Lighthouse-$version-jellyfin-plugin.zip

step "Plugin repository at http://$host:$port/"
repo=$(mktemp -d)
cp "$zip" "$repo/plugin.zip"
cp plugin/thumb.png "$repo/thumb.png"
# The release's own manifest writer: what the server accepts here is what
# a release publishes.
tool/release_manifest.py --zip "$zip" --url "http://$host:$port/plugin.zip" \
  --image-url "http://$host:$port/thumb.png" \
  --changelog 'Test build.' --out "$repo/manifest.json"
python3 -I -m http.server "$port" --bind 0.0.0.0 --directory "$repo" >/dev/null 2>&1 &
http_pid=$!
for _ in $(seq 1 20); do
  [[ $(status "http://$host:$port/manifest.json") == 200 ]] && break
  sleep 0.5
done

base=''   # the server's base URL while the test runs
api() { # method, path, [json body]
  curl -fsS -X "$1" "$server$base$2" -H "Authorization: $auth" \
    ${3:+-H 'Content-Type: application/json' -d "$3"}
}
set_base_url() { # Takes effect at the next restart.
  local config
  config=$(api GET /System/Configuration/network)
  api POST /System/Configuration/network \
    "$(python3 -c 'import json,sys; c=json.loads(sys.argv[1]); c["BaseUrl"]=sys.argv[2]; print(json.dumps(c))' "$config" "$1")"
}
answers() { [[ $(status "$server$1") == 200 ]]; }
restart_until() { # a check that passes only once restarted
  api POST /System/Restart
  for _ in $(seq 1 60); do
    "$@" 2>/dev/null && return
    sleep 2
  done
  fail "the server did not come back ($*)"
}
cleanup() {
  kill "$http_pid" 2>/dev/null || true
  rm -rf "$repo"
  # Never leave the server under a base URL: every other test expects it
  # at its root.
  if [[ -n $base ]]; then
    echo "putting the server back at its root" >&2
    set_base_url '' && restart_until answers /System/Info/Public || true
  fi
}
trap cleanup EXIT

step "Install $plugin_version from the repository"
repos=$(api GET /Repositories)
api POST /Repositories "$(python3 -c '
import json, sys
repos = [r for r in json.loads(sys.argv[1]) if r["Name"] != "Lighthouse test"]
repos.append({"Name": "Lighthouse test", "Url": sys.argv[2], "Enabled": True})
print(json.dumps(repos))' "$repos" "http://$host:$port/manifest.json")"
# The catalog writes the guid without its dashes.
api GET /Packages | grep -q "\"guid\":\"${guid//-/}\"" || fail "the catalog does not list the plugin"
api POST "/Packages/Installed/Lighthouse?assemblyGuid=$guid&version=$plugin_version&repositoryUrl=http://$host:$port/manifest.json"
plugin_state() {
  api GET /Plugins | python3 -c '
import json, sys
# 12.4 lists a version waiting for a restart twice, during an update.
print(" ".join(sorted({p["Status"] for p in json.load(sys.stdin)
    if p["Id"].replace("-", "") == sys.argv[1].replace("-", "") and p["Version"] == sys.argv[2]})))' "$guid" "$plugin_version"
}
for _ in $(seq 1 30); do [[ -n $(plugin_state) ]] && break; sleep 1; done
[[ $(plugin_state) == Restart ]] || fail "downloaded and checked: expected Restart, got '$(plugin_state)'"
echo "ok  installed, waiting for a restart"

step "Restart: the plugin loads"
# Not "/Lighthouse/ answers": on an update the last version answers it
# until the server has gone down.
plugin_active() { [[ $(plugin_state) == Active ]]; }
restart_until plugin_active
echo "ok  $plugin_version Active"
[[ $(curl -sS -o /dev/null -w '%{content_type}' "$server/Plugins/$guid/$plugin_version/Image") == image/png ]] ||
  fail "the server does not serve the plugin's image"
echo "ok  plugin image"

check_served() { # the server's base URL
  local at=$server$1/Lighthouse page
  expect_status 302 "$at"
  [[ $(curl -sS -o /dev/null -w '%{redirect_url}' "$at") == "$at/" ]] || fail "$at does not redirect to $at/"
  page=$(curl -fsS -D - "$at/")
  [[ $page == *'<base href="'"$1"'/Lighthouse/">'* ]] || fail "base href for '$1'"
  [[ $page == *'<meta name="jellyfin-server" content="'"$1"'/">'* ]] || fail "jellyfin-server meta for '$1'"
  [[ $page == *'Cache-Control: no-cache'* ]] || fail "the page is not no-cache"
  echo "ok  page with base href $1/Lighthouse/"
  [[ $(curl -sS -o /dev/null -w '%{content_type}' "$at/canvaskit/canvaskit.wasm") == application/wasm ]] ||
    fail "canvaskit.wasm is not application/wasm"
  echo "ok  application/wasm"
  expect_status 200 "$at/main.dart.js"
  expect_status 200 "$at/main.dart.js" -I
  local etag
  etag=$(curl -fsS -D - -o /dev/null "$at/main.dart.js" | sed -n 's/^[Ee][Tt]ag: *//p' | tr -d '\r')
  expect_status 304 "$at/main.dart.js" -H "If-None-Match: $etag"
  expect_status 206 "$at/main.dart.js" -H 'Range: bytes=0-99'
  expect_status 404 "$at/no-such-file.js"
  expect_status 404 "$at/%2e%2e/meta.json" --path-as-is
  # The server's own client and API, untouched.
  expect_status 200 "$server$1/web/"
  expect_status 200 "$server$1/System/Info/Public"
}

step "Served at /Lighthouse/"
check_served ''

# A base URL is applied at the next restart, but redirects right away
# (everything outside it): only a request inside it reaches the restart.
# Base URL /System keeps /System/Restart inside it, so the restart that
# applies it can be asked for.
step "Under a base URL (/System)"
set_base_url /System
restart_until answers /System/System/Info/Public
base=/System
check_served /System

step "Back at the root"
set_base_url ''
restart_until answers /System/Info/Public
base=''
expect_status 200 "$server/Lighthouse/"

step "OK (plugin)"
