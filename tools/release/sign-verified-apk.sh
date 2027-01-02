#!/usr/bin/env bash
# Sign only an exact reviewed, unsigned APK. Run on a protected release runner.
set -euo pipefail
set +x
umask 077
: "${EXPECTED_APK_SHA256:?missing reviewed input SHA}"
: "${EXPECTED_VERSION:?missing version name}"
: "${EXPECTED_VERSION_CODE:?missing version code}"
: "${ANDROID_KEY_PASSWORD:?missing key password}"
: "${ANDROID_SDK_ROOT:?missing Android SDK path}"
input=$(realpath "${1:?unsigned APK}")
output=$(realpath -m "${2:?signed APK}")
[[ "$input" != "$output" && ! -e "$output" ]]
[[ "$(sha256sum "$input" | cut -d' ' -f1)" == "${EXPECTED_APK_SHA256,,}" ]]
"$(dirname "$0")/verify-key.sh"
signer=$(find -L "$ANDROID_SDK_ROOT/build-tools" -type f -name apksigner | sort -V | tail -1)
zipalign=$(dirname "$signer")/zipalign
aapt2=$(dirname "$signer")/aapt2
[[ -x "$signer" && -x "$zipalign" && -x "$aapt2" ]]
metadata=$("$aapt2" dump badging "$input")
export metadata
python3 - <<'MANIFEST'
import os,re
line=next(x for x in os.environ['metadata'].splitlines() if x.startswith('package: ')); fields=dict(re.findall(r"(\w+)='([^']*)'",line))
assert fields['name']=='io.github.sillycrap.grandadventures'
assert fields['versionName']==os.environ['EXPECTED_VERSION']
assert fields['versionCode']==os.environ['EXPECTED_VERSION_CODE']
MANIFEST
unset metadata
# Reject already signed input; no silent resigning of a different build.
if "$signer" verify "$input" >/dev/null 2>&1; then echo 'Input already signed' >&2; exit 4; fi
# Godot release APKs should already be aligned; do not silently change reviewed bytes.
"$zipalign" -c -P 16 4 "$input"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
"$signer" sign --ks "$ANDROID_KEYSTORE_PATH" --ks-key-alias "$ANDROID_KEY_ALIAS" --ks-pass env:ANDROID_KEYSTORE_PASSWORD --key-pass env:ANDROID_KEY_PASSWORD --out "$work/signed.apk" "$input"
"$signer" verify --verbose --print-certs "$work/signed.apk" > "$work/cert.txt"
actual=$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' "$work/cert.txt" | tr -d ':' | tr '[:lower:]' '[:upper:]')
expected=$(printf '%s' "$EXPECTED_CERT_SHA256" | tr -d ':' | tr '[:lower:]' '[:upper:]')
[[ "$actual" == "$expected" ]]
[[ "$(grep -c '^Signer #[0-9]\+ certificate SHA-256 digest: ' "$work/cert.txt")" == 1 ]]
"$zipalign" -c -P 16 4 "$work/signed.apk"
# APK signature blocks are not ZIP entries. Compare every original payload byte and reject unexpected entries.
python3 - "$input" "$work/signed.apk" <<'PY'
import hashlib,sys,zipfile
with zipfile.ZipFile(sys.argv[1]) as a,zipfile.ZipFile(sys.argv[2]) as b:
    def digest(z,n):
        with z.open(n) as f:return hashlib.file_digest(f,'sha256').hexdigest()
    names=set(a.namelist()); signed=set(b.namelist()); assert len(names)==len(a.namelist()); assert len(signed)==len(b.namelist()); assert names<=signed
    assert all(n.startswith('META-INF/') and n.upper().endswith(('.SF','.RSA','.DSA','.EC','MANIFEST.MF')) for n in signed-names)
    for n in names: assert digest(a,n)==digest(b,n),n
    assert 'lib/arm64-v8a/libgodot_android.so' in names
PY
mv "$work/signed.apk" "$output"
sha256sum "$output"
