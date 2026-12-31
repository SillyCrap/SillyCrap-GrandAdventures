#!/usr/bin/env bash
set -euo pipefail
: "${ANDROID_NDK_HOME:?set installed NDK r27d path}"
: "${ESPEAK_SOURCE:?set extracted official eSpeak-ng 1.52.0 source path}"
: "${ECJ_JAR:?set Eclipse ECJ 3.40 jar path}"
: "${GODOT_JAR:?set classes.jar extracted from official Godot Android 4.8.0.stable AAR}"
: "${ANDROID_JAR:?set Android API stub jar path}"
: "${ORT_JAR:?set classes.jar extracted from official ORT Android 1.32.0 AAR}"
check() { printf '%s  %s\n' "$1" "$2" | sha256sum -c -; }
check 05cc22a24e7982970f63a405fc6c820bc80b806f27f3c5a6236fc475f8f7152b "$ECJ_JAR"
check fe23a63538b81fa50fb2bcc73940e9e88d0cdd74f130c462cc3e3c0b8d43d79e "$GODOT_JAR"
check 84072541cbb711eff89f7277100ff854929a446dba7ceb1b195c340e0b4fd3cb "$ANDROID_JAR"
check c58e888b612da032242b74ca3d516f8984de38cb34e740973c06f4454ab77db9 "$ORT_JAR"
./build_native.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/classes" "$tmp/aar/META-INF"
java -jar "$ECJ_JAR" -17 -cp "$GODOT_JAR:$ANDROID_JAR:$ORT_JAR" -d "$tmp/classes" src/main/java/com/sillycrap/childvoice/*.java
cp src/main/AndroidManifest.xml "$tmp/aar/"
cp consumer-rules.pro "$tmp/aar/proguard.txt"
touch "$tmp/aar/R.txt"
cp "$ESPEAK_SOURCE/COPYING" "$tmp/aar/META-INF/LICENSE-espeak-ng.txt"
cp "$ESPEAK_SOURCE/COPYING.APACHE" "$tmp/aar/META-INF/LICENSE-espeak-extra-apache.txt"
cp "$ESPEAK_SOURCE/COPYING.BSD2" "$tmp/aar/META-INF/LICENSE-espeak-extra-bsd.txt"
cp "$ESPEAK_SOURCE/COPYING.UCD" "$tmp/aar/META-INF/LICENSE-espeak-extra-ucd.txt"
cp NOTICE.txt "$tmp/aar/META-INF/NOTICE.txt"
cp -r jni "$tmp/aar/"
(cd "$tmp/classes" && zip -q -r "$tmp/aar/classes.jar" com/sillycrap/childvoice)
out="$(pwd)/addons/child_local_voice/child-local-voice.aar"
rm -f "$out"
(cd "$tmp/aar" && zip -q -r "$out" .)
sha256sum "$out"
