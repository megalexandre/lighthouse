#!/usr/bin/env bash
# Builds the web app for release and packs it:
#   build/Lighthouse-<version>-web.zip
#
# Static files: any web server serves them (see README.md, "Web"). The
# app then talks to the Jellyfin server the user signs in to, which
# answers CORS from any origin.
#
#   tool/build_web.sh                     served at the site's root
#   tool/build_web.sh --base-href /lh/    served under /lh/ (slashes both ends)
#   tool/build_web.sh --no-zip            build/web only (tool/build_plugin.sh)
#
# Everything the page loads is in the zip: --no-web-resources-cdn keeps
# CanvasKit (Flutter's renderer) here too, not on Google's CDN, so the app
# works on a network with no internet and tells no third party who opens
# it. Ends with a check that the parts that only load at run time are in
# (hls.js, PDFium's WebAssembly, CanvasKit).
set -euo pipefail
cd "$(dirname "$0")/.."

base_href=/
zip=true
while (($#)); do
  case $1 in
    --base-href)
      base_href=${2:?--base-href needs a path, e.g. /lighthouse/}
      [[ $base_href == /*/ || $base_href == / ]] || {
        echo "--base-href must start and end with a slash: $base_href" >&2
        exit 1
      }
      shift 2
      ;;
    --no-zip) zip=false; shift ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
output=build/Lighthouse-$version-web.zip

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }

step "flutter build web (release, base href $base_href)"
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run \
  --base-href "$base_href"

step "Check: what loads at run time is in the build"
for file in \
  index.html main.dart.js flutter_bootstrap.js manifest.json \
  canvaskit/canvaskit.wasm \
  assets/packages/media_kit/assets/web/hls1.4.10.js \
  assets/packages/pdfrx/assets/pdfium.wasm \
  assets/assets/themes/lanterna.json; do
  [[ -s build/web/$file ]] || { echo "missing in build/web: $file" >&2; exit 1; }
done
grep -q "<base href=\"$base_href\">" build/web/index.html || {
  echo "index.html does not have base href $base_href" >&2
  exit 1
}
# CanvasKit from here: the loader still holds the CDN's address, for builds
# that use it, but this one tells it not to.
grep -q '"useLocalCanvasKit":true' build/web/flutter_bootstrap.js || {
  echo "flutter_bootstrap.js would load CanvasKit from Google's CDN" >&2
  exit 1
}

# The GPL travels with every copy.
cp ../LICENSE build/web/LICENSE

$zip || exit 0

step "Pack"
rm -f "$output"
(cd build/web && zip -qr "../../$output" .)
ls -lh "$output"
