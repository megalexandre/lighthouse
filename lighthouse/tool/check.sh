#!/usr/bin/env bash
# Everything a change must pass before it is committed. CI runs the same,
# split into parallel jobs (.github/workflows/flutter.yml), one group each.
#
#   tool/check.sh                    all checks (needs the test server)
#   tool/check.sh --fast             format, analysis and the tests that need no server
#   tool/check.sh --only g1,g2...    only these groups:
#     static   code generation, texts, format, analysis, plugin build, unit tests
#     server   the server tests (they also set the test server up)
#     linux    integration tests on the Linux app (Xvfb)
#     web      integration tests in Chrome
#     plugin   the Jellyfin plugin end to end (restarts the test server)
#     docs     the documentation site (website/): builds, no broken links
#
# Order: code generation, texts, format and analysis first (the rest reads
# what they write); then side by side the unit tests, the server tests
# and the integration tests (Linux, then web: see linux_then_web), each
# writing build/check/<group>.log (a failed one's log is printed); the
# plugin last, alone. Side by side is safe: they share only the test
# server, where every test makes its own user. LIGHTHOUSE_CHECK_SERIAL=1
# runs them one by one, output as it comes.
set -euo pipefail
cd "$(dirname "$0")/.."

all_groups=(static server linux web plugin docs)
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
# Process groups of the groups run side by side (run_groups): each killed
# whole, its flutter, Xvfb and Chrome too.
side_groups=()
cleanup() {
  ((${#background[@]})) && kill "${background[@]}" 2>/dev/null || true
  local pgid
  for pgid in "${side_groups[@]}"; do kill -TERM -- "-$pgid" 2>/dev/null || true; done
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

  # Waited for here, not beside the tests: only this shell can wait for
  # it, not the subshells they run in.
  step "Server plugin (dotnet build, started in the background)"
  if ! wait "$dotnet_pid"; then
    cat "$dotnet_log" >&2
    exit 1
  fi
  cat "$dotnet_log"
}

unit_tests() {
  # LIGHTHOUSE_COVERAGE=1 (CI's job "checks", for Codecov) also writes
  # coverage/lcov.info. Off by default: collecting it slows the run down.
  local coverage=()
  [[ -n ${LIGHTHOUSE_COVERAGE:-} ]] && coverage=(--coverage)
  flutter test --exclude-tags server "${coverage[@]}"
}

server_up() {
  step "Test server: ${JELLYFIN_TEST_URL:-<unset>}"
  if ! curl -fsS --max-time 5 "${JELLYFIN_TEST_URL:?is not set; rebuild the dev container}/System/Info/Public" >/dev/null; then
    echo "Test server is not answering. Rebuild the dev container (it starts 'jellyfin-test')." >&2
    exit 1
  fi
}

server_tests() {
  (cd packages/jellyfin_test_server && dart test)
  # Only test/server/ is compiled for them (all of test/ took twice as long
  # just to find the tag), so a server test elsewhere would go unrun.
  local strays
  if strays=$(grep -rl --include='*.dart' "@Tags(\['server'\])" test | grep -v '^test/server/'); then
    echo "Server tests outside test/server/ (move them there):" >&2
    echo "$strays" >&2
    exit 1
  fi
  # No test assets: they use none, and on a clean checkout (CI) both runs
  # wrote build/unit_test_assets at once. impellerc failed to write the
  # shader, flutter retried it without SkSL, and the unit tests' page curl
  # found only Vulkan data.
  flutter test --no-test-assets --tags server test/server
}

linux_tests() {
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
  tool/web_test.sh
}

# The two integration runs one after the other, never side by side: both
# build into build/flutter_assets, and the web one, served from there in
# debug, got the Linux build's shader (Impeller's format, not the web's)
# and its reader tests failed. Both run, even when the first fails.
linux_then_web() {
  local status=0
  printf '== %s\n' "${titles[linux_tests]}"
  # In the background and waited for: in an `||` the function would run
  # with `set -e` off, and go on past a failure.
  (trap cleanup EXIT; linux_tests) &
  wait $! || status=$?
  printf '\n== %s\n' "${titles[web_tests]}"
  (trap cleanup EXIT; web_tests) &
  wait $! || status=$?
  return "$status"
}

declare -A titles=(
  [unit_tests]='Unit and widget tests'
  [server_tests]='Server tests'
  [linux_tests]='Integration tests (Linux, Xvfb)'
  [web_tests]='Integration tests (web, Chrome)'
  [linux_then_web]='Integration tests (Linux, then web)'
)

# Runs the given groups (functions above) side by side, each in a subshell
# writing build/check/<group>.log; one alone, or with
# LIGHTHOUSE_CHECK_SERIAL set, runs here, its output as it comes. Every
# group runs to its end, so one run shows every failure.
run_groups() {
  (($#)) || return 0
  if (($# == 1)) || [[ -n ${LIGHTHOUSE_CHECK_SERIAL:-} ]]; then
    local group
    for group; do
      step "${titles[$group]}"
      "$group"
    done
    return
  fi

  local names='' group
  for group; do names+="${names:+; }${titles[$group]}"; done
  step "Side by side: $names"
  local dir=build/check
  mkdir -p "$dir"
  local -A pids=()
  # Job control: each group in a process group of its own, so cleanup can
  # end it whole. Without it, background jobs ignore Ctrl-C and would run on.
  set -m
  for group; do
    rm -f "$dir/$group.log" "$dir/$group.time"
    (
      # Its own files and processes only: the parent's (the plugin build's
      # log, the other groups) are not its to remove.
      cleanup_files=()
      background=()
      side_groups=()
      started=$SECONDS
      trap "echo \$((SECONDS - started)) > '$dir/$group.time'; cleanup" EXIT
      "$group"
    ) < /dev/null > "$dir/$group.log" 2>&1 &
    pids[$group]=$!
    side_groups+=("$!")
  done
  set +m
  trap 'exit 130' INT TERM
  echo "Logs: $dir/<group>.log"

  local failed=() pid status left=$#
  while ((left--)); do
    status=0
    wait -n -p pid "${pids[@]}" || status=$?
    for group in "${!pids[@]}"; do [[ ${pids[$group]} == "$pid" ]] && break; done
    unset "pids[$group]"
    local secs
    secs=$(cat "$dir/$group.time" 2>/dev/null || echo '?')
    times+=("$(printf '%4ss  %s (side by side)' "$secs" "${titles[$group]}")")
    if ((status)); then
      failed+=("$group")
      printf '  \033[1;31mFAILED\033[0m %s (%ss): %s\n' "${titles[$group]}" "$secs" "$dir/$group.log"
    else
      printf '  ok     %s (%ss)\n' "${titles[$group]}" "$secs"
    fi
  done
  side_groups=()
  trap - INT TERM

  # In CI every log, folded; here only the failed ones.
  if [[ -n ${CI:-} ]]; then
    for group; do
      [[ " ${failed[*]} " == *" $group "* ]] && continue
      echo "::group::${titles[$group]}"
      cat "$dir/$group.log"
      echo '::endgroup::'
    done
  fi
  ((${#failed[@]})) || return 0
  for group in "${failed[@]}"; do
    printf '\n\033[1;31m== %s failed: %s\033[0m\n' "${titles[$group]}" "$dir/$group.log"
    cat "$dir/$group.log"
  done
  exit 1
}

plugin_test() {
  step "Jellyfin plugin, end to end (test server)"
  # Last and alone: it restarts the test server three times and puts it
  # under a base URL for a while, which every other server test would trip on.
  tool/plugin_test.sh
}

docs_site() {
  step "Documentation site (website/, Docusaurus)"
  # The guides as the release will publish them: a link to a page or
  # anchor that does not exist fails here, not on release day.
  command -v npm >/dev/null || {
    echo "npm is not installed: rebuild the dev container" >&2
    exit 1
  }
  # npm ci from the lockfile; until one is committed, npm install (the
  # direct dependencies are pinned exactly, theirs float) writes it.
  local install=(npm ci)
  [[ -f website/package-lock.json ]] || install=(npm install)
  (cd website && "${install[@]}" --no-audit --no-fund && npm run build)
}

if runs static; then static_checks; fi
if runs server || runs linux || runs web || runs plugin; then server_up; fi
groups_now=()
if runs static; then groups_now+=(unit_tests); fi
if runs server; then groups_now+=(server_tests); fi
if runs linux && runs web && [[ -z ${LIGHTHOUSE_CHECK_SERIAL:-} ]]; then
  groups_now+=(linux_then_web)
else
  if runs linux; then groups_now+=(linux_tests); fi
  if runs web; then groups_now+=(web_tests); fi
fi
run_groups "${groups_now[@]}"
if runs plugin; then plugin_test; fi
if runs docs; then docs_site; fi

summary
step "OK (${groups[*]})"
