#!/usr/bin/env bash
# Pirate RPG: use only the already-established studio certificate. Never mint a key.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
PIN=112b66ecc537306b810a1895f0b094a7e30fb983
BLOB=5f9bb1eb7028167b5efeb9d0c1ee6e80bbf5b401
# signing/keystone.sha256 from that same pinned starter revision, without colons.
CERT=f46723eedc1833de9f170584e254547ce15e37c171559317454d3b55d9497a27
fail() { echo "::error::$1" >&2; exit 1; }

if [[ $# == 2 && $1 == --verify-apk ]]; then
  # Match Godot 4.8's Android exporter. SDK 37 renamed the signer lines.
  apksigner="$ANDROID_HOME/build-tools/36.0.0/apksigner"
  [[ -x $apksigner ]] || fail "Build Tools 36.0.0 apksigner is required."
  report=$("$apksigner" verify --print-certs "$2") || fail "APK signature invalid."
  digests=$(printf '%s\n' "$report" | sed -nE 's/^Signer #[0-9]+ certificate SHA-256 digest: (.*)$/\1/p')
  [[ ${digests,,} == "$CERT" ]] || fail "Expected exactly one studio APK signer."
  echo "APK certificate verified: $CERT"
  exit 0
fi
[[ $# == 0 ]] || fail "Unexpected arguments."
KP=$(printf '%s' "${KEYSTONE_PASS:-}" | tr -d '[:space:]`')
unset KEYSTONE_PASS
[[ -n $KP ]] || fail "KEYSTONE_PASS is missing or blank."
[[ ! -e debug.keystore && ! -L debug.keystore ]] || fail "Refusing to overwrite a local key."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
curl -fsS --proto '=https' --retry 3 --max-time 30 -o "$tmp/input" \
  "https://raw.githubusercontent.com/duffpowell-commits/godot-game-starter/$PIN/signing/keystone.keystore.enc" \
  || fail "Cannot fetch the pinned keystone."
[[ $(git hash-object "$tmp/input") == "$BLOB" ]] || fail "Pinned input mismatch."
KP="$KP" openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in "$tmp/input" \
  -out "$tmp/key" -pass env:KP 2>/dev/null || fail "Keystone unlock failed."
unset KP
actual=$(keytool -exportcert -keystore "$tmp/key" -alias androiddebugkey -storepass android \
  | sha256sum | cut -d' ' -f1) || fail "Cannot read signing certificate."
[[ $actual == "$CERT" ]] || fail "Studio certificate mismatch."
mv "$tmp/key" debug.keystore
