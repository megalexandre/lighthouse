#!/usr/bin/env bash
# The Samsung TV app (Tizen): the web app in a .wgt, signed with your Samsung
# certificate:
#   build/Lighthouse-<version>.wgt
#
#   tool/build_tizen.sh              builds the web app, packs and signs it
#   tool/build_tizen.sh --no-build   reuses build/web (tool/build_web.sh,
#                                    base href /)
#
# Then tool/tizen_emulator.sh install puts it on the emulator. The same
# build/web serves the browser, the plugin and the TV: only the copy here
# changes (see "S — Samsung TV" in docs/PLAN.md):
#   - <base href="./">: the TV opens index.html from a folder of its own
#     (file://), so everything loads relative to the page;
#   - CanvasKit's multi-surface rasterizer: the default one shows each frame
#     in a "bitmaprenderer" canvas, which the TV emulator shows black;
#   - web/tizen.js, loaded before Flutter: the remote's keys under the names
#     Flutter knows (it is in every web build, unused but here).
#
# Signing. Samsung TVs, and the TV emulator, install only a package signed
# with a Samsung certificate, made in Tizen Studio's Certificate Manager with
# a Samsung account (tool/tizen_certificate.sh opens it). Its distributor
# certificate lists the devices (DUIDs) the package may go on. Kept out of
# git, both survive a container rebuild:
#   .devcontainer/tizen-certs/author.p12, distributor.p12
#   TIZEN_AUTHOR_PASSWORD, TIZEN_DISTRIBUTOR_PASSWORD (.devcontainer/secrets.env;
#   read from that file when the container was made before they were set)
# The Tizen signing profile ("lighthouse") is made again from them on every
# run: it lives in the container's home, which a rebuild empties.
set -euo pipefail
cd "$(dirname "$0")/.."

build=true
while (($#)); do
  case $1 in
    --no-build) build=false; shift ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }
fail() { echo "$*" >&2; exit 1; }

# The Tizen tools print with tput.
export TERM=${TERM:-dumb}
command -v tizen > /dev/null ||
  fail 'No Tizen Studio in this container: run "Rebuild Container" (.devcontainer/Dockerfile, stage "tizen").'

certs=../.devcontainer/tizen-certs
secrets=../.devcontainer/secrets.env
for file in author.p12 distributor.p12; do
  [[ -s $certs/$file ]] ||
    fail "No $certs/$file: make your Samsung certificate first (tool/tizen_certificate.sh; .devcontainer/README.md, \"Samsung TV\")."
done
# A variable from the environment, else from secrets.env (without quotes).
secret() {
  local value=${!1:-}
  if [[ -z $value && -f $secrets ]]; then
    value=$(sed -n "s/^$1=//p" "$secrets" | tail -1)
    value=${value%\"} value=${value#\"} value=${value%\'} value=${value#\'}
  fi
  [[ -n $value ]] || fail "$1 is not set (in $secrets)."
  printf '%s' "$value"
}
author_password=$(secret TIZEN_AUTHOR_PASSWORD)
distributor_password=$(secret TIZEN_DISTRIBUTOR_PASSWORD)

version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
output=build/Lighthouse-$version.wgt
staging=build/tizen/wgt

if $build; then
  tool/build_web.sh --no-zip
fi
[[ -s build/web/main.dart.js ]] || fail 'No build/web: run without --no-build.'
grep -q '<base href="/">' build/web/index.html ||
  fail 'build/web was built for another base href: run without --no-build.'

step "Package for the TV"
rm -rf "$staging"
mkdir -p "$(dirname "$staging")"
cp -r build/web "$staging"
# Source maps: nobody debugs from the TV with them, and they are ~10 % of it.
find "$staging" -name '*.map' -delete
sed -i 's|<base href="/">|<base href="./">|' "$staging/index.html"
bootstrap='<script src="flutter_bootstrap.js" async></script>'
[[ $(grep -cF "$bootstrap" "$staging/index.html") == 1 ]] ||
  fail "index.html no longer loads flutter_bootstrap.js as $bootstrap: put tizen.js before it by hand."
sed -i "s|$bootstrap|<script src=\"tizen.js\"></script>\n  $bootstrap|" "$staging/index.html"
loader='_flutter.loader.load({'
[[ $(grep -cF "$loader" "$staging/flutter_bootstrap.js") == 1 ]] ||
  fail "flutter_bootstrap.js no longer calls $loader once: check the rasterizer option by hand."
sed -i "s|_flutter\.loader\.load({|_flutter.loader.load({\n  config: {canvasKitForceMultiSurfaceRasterizer: true},|" \
  "$staging/flutter_bootstrap.js"
sed "s/@VERSION@/$version/" tizen/config.xml > "$staging/config.xml"
cp web/icons/Icon-512.png "$staging/icon.png"

step "Sign with your Samsung certificate"
data=$(sed -n 's/^TIZEN_SDK_DATA_PATH=//p' "$(dirname "$(command -v tizen)")/../../../sdk.info")
tizen cli-config "profiles.path=$data/profile/profiles.xml" > /dev/null
tizen security-profiles remove -n lighthouse > /dev/null 2>&1 || true
tizen security-profiles add -n lighthouse \
  -a "$(realpath "$certs/author.p12")" -p "$author_password" \
  -d "$(realpath "$certs/distributor.p12")" -dp "$distributor_password" > /dev/null
# Its output does not tell a failure apart: the package is the check.
rm -f "$staging/Lighthouse.wgt"
tizen package -t wgt -s lighthouse -- "$PWD/$staging" > build/tizen/package.log 2>&1 || true
[[ -s $staging/Lighthouse.wgt ]] || {
  cat build/tizen/package.log >&2
  fail 'tizen package made no .wgt (log above).'
}
mv "$staging/Lighthouse.wgt" "$output"
ls -lh "$output"
