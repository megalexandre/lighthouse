#!/usr/bin/env bash
# Builds the release app and packs it as an AppImage:
#   build/Lighthouse-<version>-x86_64.AppImage
#   build/Lighthouse-<version>-x86_64-libraries.tsv  the Ubuntu packages it
#     carries, and their source packages (tool/appimage_sources.sh: their
#     licenses go into the AppImage; "fetch" downloads their source)
#
# One file that runs on most x86_64 Linux desktops: it carries the Flutter
# bundle and the libraries it needs that a desktop may lack (libmpv and
# its ffmpeg, among others). linuxdeploy decides which: glibc, the GPU
# drivers and other parts that must come from the host are left out.
#
#   tool/build_appimage.sh            build, pack, smoke-test
#   tool/build_appimage.sh --no-build pack the existing release bundle
#
# linuxdeploy is downloaded once (pinned version, checked against its
# SHA-256) into ${XDG_CACHE_HOME:-~/.cache}/lighthouse/tools.
set -euo pipefail
cd "$(dirname "$0")/.."

LINUXDEPLOY_VERSION=1-alpha-20251107-1
# Recorded when the version was pinned; upstream publishes no checksums.
LINUXDEPLOY_SHA256=c20cd71e3a4e3b80c3483cef793cda3f4e990aca14014d23c544ca3ce1270b4d

app_id=io.github.megalexandre.lighthouse
binary=lighthouse
version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
bundle=build/linux/x64/release/bundle
appdir=build/appimage/AppDir
output=build/Lighthouse-$version-x86_64.AppImage
libraries=build/Lighthouse-$version-x86_64-libraries.tsv
tools="${XDG_CACHE_HOME:-$HOME/.cache}/lighthouse/tools"

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }

# No other Flutter Linux build meanwhile (tool/with_build_lock.sh says why).
source tool/with_build_lock.sh

if [[ "${1:-}" != "--no-build" ]]; then
  step "Release build"
  flutter build linux --release
fi
[[ -x "$bundle/$binary" ]] || { echo "No release bundle at $bundle." >&2; exit 1; }

# The engine must be the release one: a debug engine (from a debug build
# that ran at the same time) cannot run the AOT code and the app does not
# start.
release_engine="$(dirname "$(readlink -f "$(command -v flutter)")")/cache/artifacts/engine/linux-x64-release/libflutter_linux_gtk.so"
if ! cmp -s "$bundle/lib/libflutter_linux_gtk.so" "$release_engine"; then
  echo "The bundle's Flutter engine is not the release one ($release_engine)." >&2
  echo "Another Flutter build probably ran at the same time: build again." >&2
  exit 1
fi

step "linuxdeploy $LINUXDEPLOY_VERSION"
linuxdeploy="$tools/linuxdeploy-$LINUXDEPLOY_VERSION-x86_64.AppImage"
if [[ ! -x "$linuxdeploy" ]]; then
  mkdir -p "$tools"
  curl -fSL --retry 3 -o "$linuxdeploy.part" \
    "https://github.com/linuxdeploy/linuxdeploy/releases/download/$LINUXDEPLOY_VERSION/linuxdeploy-x86_64.AppImage"
  echo "$LINUXDEPLOY_SHA256  $linuxdeploy.part" | sha256sum --check --quiet
  chmod +x "$linuxdeploy.part"
  mv "$linuxdeploy.part" "$linuxdeploy"
fi
# No FUSE in containers and CI: AppImages run extracted.
export APPIMAGE_EXTRACT_AND_RUN=1

step "AppDir"
rm -rf "$appdir"
mkdir -p "$appdir/usr/bin"
# The Flutter bundle keeps its layout (lib/, data/ next to the binary):
# the engine finds libapp.so and the assets relative to the executable.
cp -a "$bundle/." "$appdir/usr/bin/"
# The jni package (path_provider_android needs it) builds libdartjni.so
# on Linux too, linked against the build machine's JVM, which linuxdeploy
# would then carry. Only Android code opens it: on Linux it is dead weight.
rm "$appdir/usr/bin/lib/libdartjni.so"

bundle_libraries=()
for lib in "$appdir"/usr/bin/lib/*.so; do bundle_libraries+=(--library "$lib"); done

# The GPU video stack must be the host's, like its OpenGL: a bundled libva
# looks for its drivers where the build machine (Ubuntu) keeps them, finds
# none on other distributions, and hardware decoding silently falls back
# to the CPU. libvdpau and libdrm go with it.
excluded=()
for pattern in 'libva.so*' 'libva-*.so*' 'libvdpau.so*' 'libdrm.so*' 'libdrm_*.so*'; do
  excluded+=(--exclude-library "$pattern")
done
# GTK and the GLib under it are the host's too: GTK loads the host's own
# modules (GIO's gvfs, gdk-pixbuf's SVG loader for the icon theme), built
# against the host's GLib and librsvg. Bundled older ones lack their newer
# symbols and the app aborts at start ("undefined symbol:
# g_variant_builder_init_static"). Every desktop has GTK 3, and a newer
# one runs what was built against this one. The libraries GTK and the
# host's GIO modules load with it (xkbcommon, png, pixman, the GnuTLS of
# GIO's TLS module...) go the same way: only those GTK 3 itself needs, so
# a desktop that runs GTK has them all. The rest stays in, as libmpv's own
# X11 extensions (Xpresent, Xss, Xv), which a desktop may lack: leaving
# those out stops the app at start ("libXpresent.so.1: cannot open").
for pattern in \
  'libglib-2.0.so*' 'libgio-2.0.so*' 'libgobject-2.0.so*' 'libgmodule-2.0.so*' \
  'libgthread-2.0.so*' 'libgtk-3.so*' 'libgdk-3.so*' 'libgdk_pixbuf-2.0.so*' \
  'librsvg-2.so*' 'libcairo.so*' 'libcairo-gobject.so*' 'libpango-1.0.so*' \
  'libpangocairo-1.0.so*' 'libpangoft2-1.0.so*' 'libharfbuzz.so*' \
  'libfontconfig.so*' 'libfreetype.so*' 'libatk-1.0.so*' 'libatk-bridge-2.0.so*' \
  'libatspi.so*' 'libepoxy.so*' 'libwayland-*.so*' 'libxcb*.so*' \
  'libX11.so*' 'libX11-xcb.so*' 'libXau.so*' 'libXdmcp.so*' 'libXext.so*' \
  'libXrender.so*' 'libXfixes.so*' 'libXi.so*' 'libXcursor.so*' \
  'libXrandr.so*' 'libXinerama.so*' 'libXcomposite.so*' 'libXdamage.so*' \
  'libffi.so*' 'libpcre2-*.so*' 'libselinux.so*' 'libmount.so*' 'libblkid.so*' \
  'libdbus-1.so*' 'libsystemd.so*' \
  'libxkbcommon.so*' 'libpng16.so*' 'libpixman-1.so*' 'libthai.so*' \
  'libdatrie.so*' 'libgraphite2.so*' 'libbrotli*.so*' 'libbz2.so*' \
  'liblzma.so*' 'libzstd.so*' 'libgcrypt.so*' 'libudev.so*' 'libcap.so*' \
  'libgnutls.so*' 'libnettle.so*' 'libhogweed.so*' 'libp11-kit.so*' \
  'libtasn1.so*' 'libidn2.so*' 'libunistring.so*'; do
  excluded+=(--exclude-library "$pattern")
done

step "AppDir: libraries"
deploy=(
  "$linuxdeploy"
  --appdir "$appdir"
  --executable "$appdir/usr/bin/$binary"
  "${bundle_libraries[@]}"
  "${excluded[@]}"
  --desktop-file "linux/packaging/$app_id.desktop"
  --icon-file "linux/packaging/$app_id.png"
)
"${deploy[@]}"

step "AppDir: where each library came from, and its license"
rm -f "$libraries"
tool/appimage_sources.sh list "$bundle" "$appdir" "$libraries"

step "AppImage"
rm -f "$output"
# The same arguments: linuxdeploy deploys again what the AppDir needs,
# and without them it would bring back what was left out.
LDAI_OUTPUT="$output" "${deploy[@]}" --output appimage

step "Smoke test: the AppImage starts"
# It must get as far as writing its log: Dart code running, plugins and
# libmpv loaded. A missing library would stop it before that.
# Stopped as soon as it has: the app never exits on its own.
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
# Its own process group (setsid), so stopping it stops Xvfb and the app.
XDG_DATA_HOME="$logs" setsid timeout 20 xvfb-run -a "$output" >/dev/null 2>&1 &
app=$!
while kill -0 "$app" 2>/dev/null; do
  grep -q 'starting' "$logs/lighthouse/logs/app.log" 2>/dev/null && break
  sleep 0.5
done
kill -- "-$app" 2>/dev/null || true
wait "$app" 2>/dev/null || true
if ! grep -q 'starting' "$logs/lighthouse/logs/app.log" 2>/dev/null; then
  echo "The AppImage did not start (no log written); removed." >&2
  rm -f "$output"
  exit 1
fi
grep -m1 'starting' "$logs/lighthouse/logs/app.log"

step "OK: $output ($(du -h "$output" | cut -f1))"
