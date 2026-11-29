#!/usr/bin/env bash
# Runs the web build's integration tests (integration_test/web_*_test.dart)
# in Chrome, headless, against the test server: `flutter drive` on the web-server
# device, steered by chromedriver. Chrome for Testing and its chromedriver
# come with the dev container (.devcontainer/README.md, "Web").
#
#   tool/web_test.sh [--profile] [integration_test/web_x_test.dart ...]
#
# With no files, every web test in one app run: one build instead of one
# per file (tool/all_in_one.sh). Files given run one by one.
#
# --profile: on a build compiled as the release one is (dart2js, minified,
# no asserts), where JavaScript interop can break in ways a debug build
# (DDC) hides; a release build itself cannot be driven by a test.
#
# Chrome runs inside the container, so it reaches the test server by its
# container name; the server answers CORS from any origin. It plays video
# with sound without a click (--autoplay-policy): a user's first click in
# the app does that in a real browser. The microphone is Chrome's fake one
# (a tone), its permission given without asking: for the voice notes.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${JELLYFIN_TEST_URL:?is not set; it comes from the dev container}"
port=4444
mode=()
if [[ ${1:-} == --profile ]]; then
  mode=(--profile)
  shift
fi

all=''
chromedriver --port="$port" --silent >/dev/null 2>&1 &
driver=$!
trap 'kill "$driver" 2>/dev/null || true; [[ -z $all ]] || rm -f "$all"' EXIT
for _ in $(seq 50); do
  curl -sf "http://localhost:$port/status" >/dev/null && break
  sleep 0.1
done

if (($#)); then
  tests=("$@")
else
  all=$(tool/all_in_one.sh web)
  tests=("$all")
fi
failed=()
for test in "${tests[@]}"; do
  printf '\n\033[1;35m== %s (web%s)\033[0m\n' "$test" "${mode:+, profile}"
  started=$SECONDS
  if ! flutter drive "${mode[@]}" -d web-server --browser-name=chrome --headless \
      --driver-port="$port" --chrome-binary="${CHROME_EXECUTABLE:?is not set; it comes from the dev container}" \
      --web-browser-flag=--autoplay-policy=no-user-gesture-required \
      --web-browser-flag=--use-fake-ui-for-media-stream \
      --web-browser-flag=--use-fake-device-for-media-stream \
      --dart-define=JELLYFIN_TEST_URL="$JELLYFIN_TEST_URL" \
      --driver test_driver/integration_test.dart --target "$test"; then
    failed+=("$test")
  fi
  printf '%ds: %s\n' $((SECONDS - started)) "$test"
done

if ((${#failed[@]})); then
  printf '\nFailed on the web:\n' >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
printf '\n\033[1;35m== OK (web)\033[0m\n'
