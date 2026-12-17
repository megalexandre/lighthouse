#!/usr/bin/env bash
# Stop hook: before Claude ends a turn, runs the analysis step of
# tool/check.sh if any Dart file changed since the last run. Issues block the
# stop (exit 2) and go back to Claude to fix. A second stop in a row
# (stop_hook_active) is let through with a warning to the user, so issues
# Claude cannot fix (someone else's work in progress) never trap it in a loop.
set -uo pipefail

app="${CLAUDE_PROJECT_DIR:-/workspace}"
stamp="$app/.dart_tool/claude_analyze.stamp"
input=$(cat)

# Folders count too: deleting a Dart file changes only its folder.
changed=$(find "$app" \( -name build -o -name .dart_tool -o -name .git -o -name .related-repos \
  -o -name node_modules \) -prune \
  -o \( -name '*.dart' -o -type d \) -newer "$stamp" -print -quit 2>/dev/null)
# No stamp yet: find fails on -newer and prints nothing, so check it apart.
[[ -f $stamp && -z $changed ]] && exit 0

# Stamped before the run, so an edit made while it runs is seen next time.
touch "$stamp"

out=$(cd "$app" && flutter analyze 2>&1 &&
  cd packages/jellyfin_test_server && dart analyze --fatal-infos 2>&1)
[[ $? -eq 0 ]] && exit 0

if grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' <<<"$input"; then
  echo "flutter analyze still reports issues:" >&2
  echo "$out" >&2
  exit 1
fi
echo "flutter analyze found issues; fix them before finishing:" >&2
echo "$out" >&2
exit 2
