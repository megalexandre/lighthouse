#!/usr/bin/env bash
# How long the web app takes to load with the cache off (Ctrl+F5), in
# headless Chrome: first byte, DOMContentLoaded, Flutter's first frame, the
# slowest requests and the bytes. tool/web_load_time.mjs does the measuring
# and explains the numbers.
#
#   tool/web_load_time.sh                  builds the release (build/web) and
#                                          serves it on a local port
#   tool/web_load_time.sh --no-build       serves the build/web already there
#   tool/web_load_time.sh --url URL        a server that is already up, e.g.
#                                          the debug one of the "Web" launch
#                                          config: --url http://localhost:8090
#   --runs N                               loads per measurement (default 3)
#   --mbps N                               over a link of N Mbit/s (40 ms
#                                          latency), not the local one
#
# The local server (Python's) sends no gzip, unlike a real one: the sizes
# are the raw files.
set -euo pipefail
cd "$(dirname "$0")/.."

url=
build=true
runs=3
port=8091
while (($#)); do
  case $1 in
    --url) url=${2:?--url needs an address}; shift 2 ;;
    --no-build) build=false; shift ;;
    --runs) runs=${2:?--runs needs a number}; shift 2 ;;
    --mbps) export LOAD_MBPS=${2:?--mbps needs a number}; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

if [[ -z $url ]]; then
  if $build; then
    tool/build_web.sh --no-zip
  fi
  [[ -s build/web/main.dart.js ]] || { echo "no web build in build/web: run without --no-build" >&2; exit 1; }
  # Served at its base href (tool/build_plugin.sh leaves /Lighthouse/ there):
  # a folder whose link at that path is build/web.
  base_href=$(sed -n 's|.*<base href="\([^"]*\)">.*|\1|p' build/web/index.html)
  if [[ $base_href == / ]]; then
    root=$PWD/build/web
    cleanup=
  else
    root=$(mktemp -d)
    cleanup=$root
    mkdir -p "$root$(dirname "${base_href%/}")"
    ln -s "$PWD/build/web" "$root${base_href%/}"
  fi
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$root" > /dev/null 2>&1 &
  server=$!
  trap 'kill $server 2> /dev/null; [[ -n $cleanup ]] && rm -rf "$cleanup"' EXIT
  url=http://127.0.0.1:$port$base_href
  for _ in $(seq 50); do
    curl -fs -o /dev/null "$url" && break
    sleep 0.1
  done
fi

node tool/web_load_time.mjs "$url" "$runs"
