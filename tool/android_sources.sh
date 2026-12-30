#!/usr/bin/env bash
# The source of the native libraries the Android app carries (libmpv, with
# FFmpeg, libass and the rest built into it), for the LGPL and the GPL:
# whoever gets the APK can get the exact source next to it.
#
#   tool/android_sources.sh    → build/Lighthouse-<version>-android-sources.tar
#
# The binaries are media_kit's (media_kit_libs_android_video downloads them),
# "default" flavour, built by github.com/media-kit/libmpv-android-video-build.
# The versions below are the ones its buildscripts/include/depinfo.sh and
# download-deps.sh pin at that tag, by commit: a tag moved upstream cannot
# change what goes out. Its own archive has the build scripts and patches.
#
# Bumping media_kit_libs_android_video fails here until the list follows, and
# assets/licenses/android/ with it.
#
# Each archive is downloaded once, into ~/.cache/lighthouse/android-sources
# (CI keeps that folder in its cache).
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "android_sources: $*" >&2; exit 1; }

release=v1.1.7
# name, version, commit, repository
sources="
libmpv-android-video-build $release fe8c3ac1a91c09aa6fb1deccbc833f1bafa54768 https://github.com/media-kit/libmpv-android-video-build
media-kit-android-helper 42054e5 42054e5d479f39ccbb0ae604862e2bcaf59b74c2 https://github.com/media-kit/media-kit-android-helper
mpv 78d4374 78d43740f52db817d98bcf24fb30a76ab6fa13ff https://github.com/mpv-player/mpv
ffmpeg n6.0 ea3d24bbe3c58b171e55fe2151fc7ffaca3ab3d2 https://github.com/FFmpeg/FFmpeg
mbedtls v3.4.0 1873d3bfc2da771672bd8e7e8f41f57e0af77f33 https://github.com/Mbed-TLS/mbedtls
dav1d 1.2.0 676a864a11af2c0522e1f992e770589543894686 https://code.videolan.org/videolan/dav1d.git
libxml2 v2.10.3 f507d167f1755b7eaea09fb1a44d29aab828b6d1 https://gitlab.gnome.org/GNOME/libxml2.git
libass 0.17.1 e8ad72accd3a84268275a9385beb701c9284e5b3 https://github.com/libass/libass
freetype VER-2-13-0 de8b92dd7ec634e9e2b25ef534c54a3537555c11 https://gitlab.freedesktop.org/freetype/freetype.git
fribidi v1.0.12 6428d8469e536bcbb6e12c7b79ba6659371c435a https://github.com/fribidi/fribidi
harfbuzz 7.2.0 a321c4fee56b15247c10f9aa3db7e7ccb3b8173b https://github.com/harfbuzz/harfbuzz
"

# The package in use, and the binaries it downloads.
package=$(sed -n '/"name": "media_kit_libs_android_video"/,/}/s/.*"rootUri": "file:\/\/\(.*\)".*/\1/p' \
  .dart_tool/package_config.json)
[[ -s $package/android/build.gradle ]] || fail 'media_kit_libs_android_video not found: run flutter pub get'
used=$(grep -oE 'libmpv-android-video-build/releases/download/[^/]+/default-' "$package/android/build.gradle" |
  cut -d/ -f4 | sort -u)
[[ $used == "$release" ]] ||
  fail "the app now carries libmpv-android-video-build ${used:-(unknown)}, not $release: update the list above"

cache=${XDG_CACHE_HOME:-$HOME/.cache}/lighthouse/android-sources
mkdir -p "$cache"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One commit's files, as a .tar.gz in the cache; git checks it is that commit.
download() {
  local name=$1 version=$2 commit=$3 url=$4 archive=$cache/$1-$3.tar.gz attempt
  [[ -s $archive ]] && return
  git init -q "$work/$name"
  for attempt in 1 2 3; do
    git -C "$work/$name" fetch -q --depth 1 "$url" "$commit" && break
    ((attempt < 3)) || { echo "android_sources: cannot download $name from $url" >&2; return 1; }
    sleep $((attempt * 5))
  done
  git -C "$work/$name" archive --format=tar.gz --prefix="$name-$version/" -o "$archive.part" "$commit"
  mv "$archive.part" "$archive"
  echo "  $name $version"
}

export GIT_TERMINAL_PROMPT=0
pids=()
while read -r name version commit url; do
  [[ -n $name ]] || continue
  download "$name" "$version" "$commit" "$url" &
  pids+=("$!")
done <<< "$sources"
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
((failed == 0)) || fail 'some sources could not be downloaded (above)'

version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
folder=Lighthouse-$version-android-sources
mkdir "$work/$folder"
{
  cat << EOF
The source of the native libraries in Lighthouse $version for Android:
libmpv.so (mpv, with the others built into it) and
libmediakitandroidhelper.so, as media_kit's binaries $release were built
("default" flavour: FFmpeg and mpv without their GPL parts, LGPL v3).

To build them: libmpv-android-video-build, buildscripts/bundle_default.sh
(it has the patches too, buildscripts/patches/).

Lighthouse's own source is the "Source code" archive of the same release.

EOF
  while read -r name version commit url; do
    [[ -z $name ]] || printf '%s %s\n    %s\n    commit %s\n' "$name" "$version" "$url" "$commit"
  done <<< "$sources"
} > "$work/$folder/README.txt"
while read -r name version commit _; do
  [[ -z $name ]] || cp "$cache/$name-$commit.tar.gz" "$work/$folder/$name-$version.tar.gz"
done <<< "$sources"
output=build/$folder.tar
mkdir -p build
tar -cf "$output" -C "$work" "$folder"
ls -lh "$output"
