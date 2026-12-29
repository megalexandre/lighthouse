#!/usr/bin/env bash
# The Android app bundle, the file Google Play takes:
#   build/Lighthouse-<version>.aab
#
#   tool/build_aab.sh
#
# Google Play makes each device's APK from it, so it carries every ABI
# (arm64-v8a, armeabi-v7a, x86_64) and does not install by hand: for that,
# flutter build apk (docs/guides/releasing.md, "Android").
#
# Signed with the release key (tool/android_key.sh makes it). Google Play
# refuses a version code it has already seen: raise the number after the "+"
# of pubspec.yaml's version for each upload.
#
# Not beside flutter test or tool/check.sh: flutter test writes the test
# plugins into GeneratedPluginRegistrant.java, and a release build that reads
# it then fails ("package dev.flutter.plugins.integration_test does not exist").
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
built=build/app/outputs/bundle/release/app-release.aab
output=build/Lighthouse-$version.aab

step "Build $version (version code $code)"
# A failed build must not leave an older bundle to be taken for this one.
rm -f "$built" "$output"
flutter build appbundle --release

step 'Check the signature'
fingerprint() { sed -n 's/^.*SHA256: *//p' | head -1; }
STORE_PASSWORD=$(property storePassword)
export STORE_PASSWORD
expected=$(keytool -list -v -keystore "android/$(property storeFile)" \
  -alias "$(property keyAlias)" -storepass:env STORE_PASSWORD | fingerprint)
actual=$(keytool -printcert -jarfile "$built" | fingerprint)
[[ -n $expected && $actual == "$expected" ]] ||
  fail "The bundle is not signed with the release key (its certificate: ${actual:-none})."
echo "Signed with the release key, SHA-256 $actual"

cp "$built" "$output"
ls -lh "$output"
