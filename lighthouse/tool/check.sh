#!/usr/bin/env bash
# Everything a change must pass before it is committed. CI runs the same,
# split into parallel jobs (.github/workflows/flutter.yml), one group each.
#
#   tool/check.sh                    all checks (needs the test server)
#   tool/check.sh --fast             format, analysis and the tests that need no server
#   tool/check.sh --only g1,g2...    only these groups, in this order:
#     static   code generation, texts, format, analysis, plugin build, unit tests
#     server   the server tests (they also set the test server up)
#     linux    integration tests on the Linux app (Xvfb)
#     web      integration tests in Chrome
#     plugin   the Jellyfin plugin end to end (restarts the test server)
set -euo pipefail
cd "$(dirname "$0")/.."

all_groups=(static server linux web plugin)
groups=("${all_groups[@]}")
case ${1:-} in
  '') ;;
  --fast) groups=(static) ;;
  --only)
    IFS=, read -ra groups <<< "${2:?--only needs groups, e.g. --only static,server}"
    for g in "${groups[@]}"; do
      [[ " ${all_groups[*]} " == *" $g "* ]] || { echo "unknown group: $g" >&2; exit 1; }
    done
    ;;
  *) echo "unknown option: $1" >&2; exit 1 ;;
esac
runs() { [[ " ${groups[*]} " == *" $1 "* ]]; }

# Each step's time, printed at the end (and as it goes): what to make
# faster next.
times=()
step_name=''
step_start=$SECONDS
end_step() {
  [[ -n $step_name ]] && times+=("$(printf '%4ds  %s' $((SECONDS - step_start)) "$step_name")")
  step_name=$1
  step_start=$SECONDS
}
step() {
  end_step "$*"
  printf '\n\033[1;35m== %s\033[0m\n' "$*"
}
summary() {
  end_step ''
  printf '\n\033[1;35m== Times (%dm%02ds)\033[0m\n' $((SECONDS / 60)) $((SECONDS % 60))
  printf '%s\n' "${times[@]}"
}

cleanup_files=()
background=()
cleanup() {
  ((${#background[@]})) && kill "${background[@]}" 2>/dev/null || true
  ((${#cleanup_files[@]})) && rm -rf "${cleanup_files[@]}" || true
}
trap cleanup EXIT

static_checks() {
  # The plugin (plugin/, tool/build_plugin.sh) builds with another
  # toolchain: in the background, while the Dart steps run. It must
  # compile, warnings included.
  command -v dotnet >/dev/null || {
    echo "dotnet is not installed: rebuild the dev container" >&2
    exit 1
  }
  local dotnet_log
  dotnet_log=$(mktemp)
  cleanup_files+=("$dotnet_log")
  dotnet build plugin/Jellyfin.Plugin.Lighthouse.csproj -c Release --nologo -v quiet \
    > "$dotnet_log" 2>&1 &
  local dotnet_pid=$!
  background+=("$dotnet_pid")

  step "Code generation (freezed, json_serializable)"
  # build_runner skips an output whose inputs did not change, even when the
  # file on disk was edited (by dart format, say): the edit would pass here
  # and fail CI, which generates from scratch. Removing the outputs first
  # makes it write them all again, so an edit shows up in git status.
  find lib test integration_test \( -name '*.g.dart' -o -name '*.freezed.dart' \) -delete
  find test integration_test -name '*.feature' -print0 \
    | while IFS= read -r -d '' f; do rm -f "${f%.feature}_test.dart"; done
  dart run build_runner build

  step "Texts (flutter gen-l10n): every key translated"
  rm -f build/untranslated_messages.json
  flutter gen-l10n
  # gen-l10n lists, per language, the keys of app_en.arb that a translation
  # lacks; the app would show them in English.
  if [[ -s build/untranslated_messages.json ]] && [[ "$(tr -d ' \n' < build/untranslated_messages.json)" != "{}" ]]; then
    echo "Keys without a translation (lib/l10n/app_pt.arb):" >&2
    cat build/untranslated_messages.json >&2
    exit 1
  fi

  step "Format"
  # Generated files are left as the generators write them: *.g.dart,
  # *.freezed.dart, and the tests bdd_widget_test makes from a .feature
  # (x_test.dart beside x.feature).
  find lib test integration_test packages -name '*.dart' \
    ! -name '*.g.dart' ! -name '*.freezed.dart' \
    ! -name all_in_one_test.dart ! -name web_all_in_one_test.dart -print0 \
    | while IFS= read -r -d '' f; do
        [[ -f "${f%_test.dart}.feature" ]] || printf '%s\0' "$f"
      done \
    | xargs -0 dart format --output=none --set-exit-if-changed

  step "Analyze"
  flutter analyze
  (cd packages/jellyfin_test_server && dart analyze --fatal-infos)

  step "Server plugin (dotnet build, started in the background)"
  if ! wait "$dotnet_pid"; then
    cat "$dotnet_log" >&2
    exit 1
  fi
  cat "$dotnet_log"

  step "Unit and widget tests"
  flutter test --exclude-tags server
}

server_up() {
  step "Test server: ${JELLYFIN_TEST_URL:-<unset>}"
  if ! curl -fsS --max-time 5 "${JELLYFIN_TEST_URL:?is not set; rebuild the dev container}/System/Info/Public" >/dev/null; then
    echo "Test server is not answering. Rebuild the dev container (it starts 'jellyfin-test')." >&2
    exit 1
  fi
}

server_tests() {
  step "Server tests"
  (cd packages/jellyfin_test_server && dart test)
  # Only test/server/ is compiled for them (all of test/ took twice as long
  # just to find the tag), so a server test elsewhere would go unrun.
  local strays
  if strays=$(grep -rl --include='*.dart' "@Tags(\['server'\])" test | grep -v '^test/server/'); then
    echo "Server tests outside test/server/ (move them there):" >&2
    echo "$strays" >&2
    exit 1
  fi
  flutter test --tags server test/server
}

linux_tests() {
  step "Integration tests (Linux, Xvfb)"
  # They build the Linux app: no other Flutter Linux build meanwhile (an
  # AppImage built at the same time got this build's debug engine, and this
  # run hung). See tool/with_build_lock.sh.
  source tool/with_build_lock.sh
  # All in one app run (tool/all_in_one.sh says why). The web build's own
  # (web_*_test.dart) run in Chrome: tool/web_test.sh.
  local all
  all=$(tool/all_in_one.sh linux)
  cleanup_files+=("$all")
  xvfb-run -a flutter test "$all" -d linux
}

web_tests() {
  step "Integration tests (web, Chrome)"
  tool/web_test.sh
}

plugin_test() {
  step "Jellyfin plugin, end to end (test server)"
  # Last and alone: it restarts the test server three times and puts it
  # under a base URL for a while, which every other server test would trip on.
  tool/plugin_test.sh
}

if runs static; then static_checks; fi
if runs server || runs linux || runs web || runs plugin; then server_up; fi
if runs server; then server_tests; fi
if runs linux; then linux_tests; fi
if runs web; then web_tests; fi
if runs plugin; then plugin_test; fi

summary
step "OK (${groups[*]})"
