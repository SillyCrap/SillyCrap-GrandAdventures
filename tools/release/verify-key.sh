#!/usr/bin/env bash
# Never print passwords or private key bytes. The public fingerprint is the release identity.
set -euo pipefail
set +x
: "${ANDROID_KEYSTORE_PATH:?missing keystore path}"
: "${ANDROID_KEYSTORE_PASSWORD:?missing keystore password}"
: "${ANDROID_KEY_ALIAS:?missing key alias}"
: "${EXPECTED_CERT_SHA256:?missing expected certificate fingerprint}"
expected=$(printf '%s' "$EXPECTED_CERT_SHA256" | tr -d ':' | tr '[:lower:]' '[:upper:]')
[[ "$expected" =~ ^[0-9A-F]{64}$ ]] || { echo 'Invalid expected certificate fingerprint' >&2; exit 2; }
actual=$(keytool -exportcert -keystore "$ANDROID_KEYSTORE_PATH" -alias "$ANDROID_KEY_ALIAS" -storepass:env ANDROID_KEYSTORE_PASSWORD -rfc | openssl x509 -noout -fingerprint -sha256 | cut -d= -f2 | tr -d ':' | tr '[:lower:]' '[:upper:]')
[[ "$actual" == "$expected" ]] || { echo 'Rejected: certificate does not match existing release' >&2; exit 3; }
printf 'Original release certificate verified: %s\n' "$actual"
