#!/usr/bin/env bash
# Writes one entry file that imports every integration test and runs each
# one's main(), so they all run in one app: `flutter test`/`flutter drive`
# on a folder builds and starts the app once per file, which is most of
# the time they take (an AOT or dart2js build each).
#
#   tool/all_in_one.sh linux   integration_test/all_in_one_test.dart
#                              (every *_test.dart but the web build's own)
#   tool/all_in_one.sh web     integration_test/web_all_in_one_test.dart
#                              (the web_*_test.dart files, for Chrome)
#
# Prints the entry file's path. The caller removes it when done (by hand,
# `flutter test integration_test` would run every test twice); both are
# in .gitignore.
set -euo pipefail
cd "$(dirname "$0")/.."

case ${1:-} in
  linux)
    out=integration_test/all_in_one_test.dart
    filter=(-name '*_test.dart' ! -name all_in_one_test.dart ! -name 'web_*_test.dart')
    ;;
  web)
    out=integration_test/web_all_in_one_test.dart
    filter=(-maxdepth 1 -name 'web_*_test.dart' ! -name web_all_in_one_test.dart)
    ;;
  *) echo "usage: tool/all_in_one.sh linux|web" >&2; exit 1 ;;
esac

mapfile -t tests < <(cd integration_test && find . "${filter[@]}" | sed 's|^\./||' | sort)
((${#tests[@]})) || { echo "no integration tests found for $1" >&2; exit 1; }
{
  echo "// Made by tool/all_in_one.sh: every $1 integration test in one app run."
  for i in "${!tests[@]}"; do echo "import '${tests[$i]}' as t$i;"; done
  echo 'void main() {'
  for i in "${!tests[@]}"; do echo "  t$i.main();"; done
  echo '}'
} > "$out"
echo "$out"
