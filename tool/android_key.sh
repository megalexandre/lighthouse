#!/usr/bin/env bash
# Makes the key that signs the Android app's releases, once:
#   android/release.jks       the key (PKCS12, alias "lighthouse")
#   android/key.properties    where it is and its password, read by
#                             android/app/build.gradle.kts
#
# Both are ignored by git. BACK THEM UP somewhere safe, together: Android
# installs an update only when the same key signed it, so losing this one
# means everybody has to uninstall the app first.
#
# The password is random and never printed: it is in key.properties. On
# another machine, copy the two files instead of running this again.
set -euo pipefail
cd "$(dirname "$0")/../android"

for file in release.jks key.properties; do
  [[ ! -e $file ]] || {
    echo "android/$file already exists: not replacing the release key." >&2
    exit 1
  }
  git check-ignore -q "$file" || {
    echo "git does not ignore android/$file: fix android/.gitignore first." >&2
    exit 1
  }
done

umask 077
KEY_PASSWORD=$(openssl rand -hex 24)
export KEY_PASSWORD
# The certificate is public, in every copy of the app: no personal name in
# it. Google Play wants it valid past October 2033; this is about 30 years.
keytool -genkeypair -keystore release.jks -storetype PKCS12 -alias lighthouse \
  -keyalg RSA -keysize 4096 -validity 11000 -dname 'CN=Lighthouse' \
  -storepass:env KEY_PASSWORD
cat > key.properties << EOF
storeFile=release.jks
storePassword=$KEY_PASSWORD
keyAlias=lighthouse
keyPassword=$KEY_PASSWORD
EOF

echo 'Made android/release.jks and android/key.properties. Back up both now, together.'
