#!/usr/bin/env bash
set -euo pipefail

output=${1:?Supply the directory for the signed APKs}
mkdir -p "$output"
output=$(cd "$output" && pwd)
: "${ANDROID_HOME:?Set the Android SDK path}"
: "${RELEASE_KEYSTORE:?Set the release keystore path}"
: "${RELEASE_KEY_ALIAS:?Set the release key alias}"
: "${RELEASE_STORE_PASS_FILE:?Set the path to the release keystore password file}"
sdk_tools="$ANDROID_HOME/build-tools/35.0.0"
test -r "$RELEASE_KEYSTORE"
test -r "$RELEASE_STORE_PASS_FILE"
test -x "$sdk_tools/apksigner"

cd "$(dirname "$0")/.."
./gradlew --no-daemon -PphoneRelease assembleRelease
staging=$(mktemp -d "$output/.signing.XXXXXX")
trap 'find "$staging" -depth -delete' EXIT
for abi in arm64-v8a armeabi-v7a; do
  unsigned="app/build/outputs/apk/release/app-$abi-release-unsigned.apk"
  signed="$staging/super-game-$abi.apk"
  "$sdk_tools/apksigner" sign --ks "$RELEASE_KEYSTORE" --ks-type PKCS12 \
    --ks-key-alias "$RELEASE_KEY_ALIAS" --ks-pass "file:$RELEASE_STORE_PASS_FILE" \
    --out "$signed" "$unsigned"
  "$sdk_tools/apksigner" verify "$signed"
done
for abi in arm64-v8a armeabi-v7a; do
  mv "$staging/super-game-$abi.apk" "$output/"
done
