#!/usr/bin/env bash
# The Android app to install by hand, for a GitHub Release:
#   build/Lighthouse-<version>-android-arm64.apk
#
#   tool/build_apk.sh
#
# arm64-v8a only, what phones and tablets of the last years are: the other
# ABIs' libmpv would add ~28 MB. Google Play serves the others, from the
# bundle (tool/build_aab.sh).
#
# Signed with the release key and with the bundle's version code, so the
# store's app and this one update each other. Not beside flutter test or
# tool/check.sh: see tool/build_aab.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

(($# == 0)) || { echo "unknown option: $1" >&2; exit 1; }

step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }
fail() { echo "$*" >&2; exit 1; }

properties=android/key.properties
[[ -s $properties ]] ||
  fail "No $properties: make the release key first (tool/android_key.sh), or copy it from your backup."
property() { sed -n "s/^$1=//p" "$properties"; }

version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
code=$(sed -n 's/^version: *[^+]*+\(.*\)/\1/p' pubspec.yaml)
built=build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
output=build/Lighthouse-$version-android-arm64.apk
sdk=${ANDROID_HOME:?is not set: no Android SDK}
tools=$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)

step "Build $version (version code $code)"
# A failed build must not leave an older APK to be taken for this one.
rm -f "$built" "$output"
# Split per ABI, Flutter adds 2000 to arm64's version code: Google Play,
# with the plain one, could then never update this APK.
flutter build apk --release --split-per-abi --target-platform android-arm64 \
  --android-project-arg force-version-code-ignoring-abi=true

step 'Check the signature, the version code and the ABI'
STORE_PASSWORD=$(property storePassword)
export STORE_PASSWORD
# apksigner writes it in lowercase without colons, keytool the other way.
expected=$(keytool -list -v -keystore "android/$(property storeFile)" \
  -alias "$(property keyAlias)" -storepass:env STORE_PASSWORD |
  sed -n 's/^.*SHA256: *//p' | head -1 | tr -d : | tr '[:upper:]' '[:lower:]')
actual=$("$tools/apksigner" verify --print-certs "$built" |
  sed -n 's/^.*certificate SHA-256 digest: *//p' | head -1)
[[ -n $expected && $actual == "$expected" ]] ||
  fail "The APK is not signed with the release key (its certificate: ${actual:-none})."
badging=$("$tools/aapt2" dump badging "$built")
[[ $badging == *"versionCode='$code'"* ]] ||
  fail "The APK's version code is not $code: $(head -1 <<< "$badging")"
abis=$(unzip -Z1 "$built" 'lib/*' | cut -d/ -f2 | sort -u | tr '\n' ' ')
[[ $abis == 'arm64-v8a ' ]] || fail "The APK carries other ABIs too: $abis"
echo "Signed with the release key, version code $code, arm64-v8a only"

cp "$built" "$output"
ls -lh "$output"
