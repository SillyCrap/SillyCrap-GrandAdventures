# Optional Android child voice experiment

This is the **separately staged ARM64** local voice bridge, not an Android
release. It does not use MLKit, cloud TTS, a paid API, network permissions,
an automatic model download, or built-in device TTS. The G2P JNI dependency
is eSpeak-ng 1.52.0 (GPL-3.0-or-later). Before distributing the optional
AAR or pack, verify licensing obligations and supply the corresponding
source and required notices; the stock game must not enable it automatically.
The upstream source archive is staged at `deps/espeak.tar.gz` (SHA256
bb4338102ff3b49a81423da8a1a158b420124b055b60fa76cfb4b18677130a23).
The JNI wrapper is `src/main/cpp/child_voice_g2p.c`, and this native-linked
component is GPL-3.0-or-later.

## Build

- Android ARM64/API26; NDK r27d with 16 KB ELF alignment.
- Official Godot 4.8.0.stable plugin API and ONNX Runtime Android **1.32.0**.
- Godot AAR is source-generated optional plugin; dependencies pulled at
  developer build time only. Its `addons/child_local_voice/export_plugin.gd`
  uses `SILLYCRAP_CHILD_LOCAL_VOICE_ANDROID=1` to opt into Android export.
- Compile JNI via the supplied build_native.sh. Build AAR using standard
  Gradle Android library task with installed SDK/Gradle or the verified
  ECJ compile + AAR zip process documented below.
- AAR contains only Java classes, 1.3 MB ARM64 native G2P, licenses/notice.
  It does not contain model data or the large ONNX Runtime dependency.
- Current AAR SHA256: ec5d5c040b5affd2adda8cac30fbba426cde9723480fc0f8c99d2dfece33a608.
- Maven official ONNX 1.32.0 AAR SHA256:
  8e8dbb412ed4939675a157702f0c1e3621b436a645af7f7244536ac20bfad628.

## Explicit user installation

With the previously obtained approved local v1.0 Kokoro weights, approved
voice vectors and eSpeak data installed on development computer, run
```
python prepare_pack.py --model /path/kokoro-v1.0.onnx \
 --voices /path/voices-v1.0.bin \
 --espeak-data /path/espeak-ng-data --output child-voice-pack.zip
```
The default local ZIP contains 11 paths (327,926,728 bytes of file data), including the exact optional am_fenrir narrator style. Pass `--legacy-child-only` for the original 10-member pack (327,404,488 bytes), which remains importable and supports only daughter/son. The data itself is not stored in the game repository. Never distribute
a pack without upstream model/data notices and the appropriate corresponding
source licensing review. Android's `import_voice_pack(serial)` opens the
user's document picker; the user selects the ZIP. The importer checks
the precise approved SHA256 and size of each member, rejects unexpected
paths, duplicate files, corruption, missing files and excessive lengths;
replaces the old pack only after all verification. The pack is placed at
`getNoBackupFilesDir()/child_voice`, internal to the application, not
accessible to other apps. No broad storage permission. This explicit picker
avoids manual Android/data access. The plugin result is
`import_result(serial, "imported"|"unavailable", problem)`.

## Runtime

Singleton ChildLocalVoice:
- check_status() -> starting, ready, unavailable; starts loading only on
  demand with pack present. Model and G2P are resident for nearby conversation.
- request(serial, form, text) -> bool; daughter or son, at most 280 chars.
- completed(serial, byte[] WAV, problem) -> actual PCM24k mono 16-bit.
- cancel() invalidates the lease, suppresses stale replies and permits a
  replacement. Work is single-threaded. An in-flight ORT call drains;
  stale output is never emitted.
- release() cancels and closes ORT session/native G2P, releases warm model.
  Pause and destroy call release; game should release when leaving proximity.

The native phonemizer covers open-vocabulary words, including project-specific
names and fabricated words; each input lexical token must generate supported
IPA, or the entire speech response is rejected. Text/control characters not
supported by the tokenizer fail closed. The model uses original Bella at
synthesis speed 1.03 and original Michael at speed 1.0. The C/JNI G2P and
Java resampling/WSOLA apply the daughter's approved pitch 1.05 and tempo .98
without FFmpeg or device voice substitution.

## Verified, not verified

- Native C eSpeak-ng ARM64 compiled successfully; JNI linked with 16KB page
  alignment. ORT 1.32.0 official ARM64 artifact also has 16KB LOAD alignment.
- Java source compiled against the real published Godot API and ORT API
  using ECJ (Java17), Android baseline stub jar. Standalone AAR packaged.
- Same Java code+JNI source tested via real desktop ORT 1.32.0 and native
  Linux eSpeak-ng with exact minimal approved pack: cold ready 3379 ms;
  Bella novel speech WAV 215786 bytes in 4216 ms; Michael WAV 116444 bytes in
  1782 ms; unknown novel word phonemized; unsupported symbol rejected whole
  utterance. Sine wave pitch test 210.216 Hz target 210.0, final length
  23323 samples matches 1.05 pitch and .98 tempo. Full streaming ZIP import
  SHA256 verification passed, including rejection of traversal, truncated
  model and unknown paths.
- Android SDK full export, installation, SAF picker interaction, ARM CPU
  runtime inference/Snapdragon SIGILL compatibility and actual voice playback
  on OnePlus are not verified. 16K alignment and current runtime are useful
  compatibility evidence, not proof. Gate stock builds off.

### Reproducible raw AAR build (no binary checked into stock source)

From this Android staging directory, supply local pinned sources/jars through
the environment and run `./build_aar.sh`; it verifies all exact Java dependency
hashes, invokes `build_native.sh`, compiles into a fresh scratch directory, and
packages the optional AAR. It does not fetch anything. Source downloads for
this separate experiment came from:

- eSpeak-ng 1.52.0:
  https://codeload.github.com/espeak-ng/espeak-ng/tar.gz/refs/tags/1.52.0
  SHA256 bb4338102ff3b49a81423da8a1a158b420124b055b60fa76cfb4b18677130a23.
- Godot Android 4.8.0.stable from Maven Central, artifact
  `org.godotengine:godot:4.8.0.stable`, original AAR SHA256
  a7e308917ebb6e39ef584d4d36b06cd7b5c8cd8b74bb42e9973eb1c079a9c6d9,
  extracted classes.jar SHA256 fe23a63538b81fa50fb2bcc73940e9e88d0cdd74f130c462cc3e3c0b8d43d79e.
- ORT 1.32.0:
  https://repo.maven.apache.org/maven2/com/microsoft/onnxruntime/onnxruntime-android/1.32.0/onnxruntime-android-1.32.0.aar
  extracted classes.jar SHA256 c58e888b612da032242b74ca3d516f8984de38cb34e740973c06f4454ab77db9.
- ECJ 3.40 from Maven Central `org.eclipse.jdt:ecj:3.40.0`,
  SHA256 05cc22a24e7982970f63a405fc6c820bc80b806f27f3c5a6236fc475f8f7152b.
- Android compile-baseline stub jar from Maven Central
  `com.google.android:android:4.1.1.4`, SHA256
  84072541cbb711eff89f7277100ff854929a446dba7ceb1b195c340e0b4fd3cb.
  This stub was sufficient to compile the Java bridge; real export requires
  current Android SDK and Gradle. No claim that the baseline jar is runtime SDK.

`pack_manifest.json` lists every exact ZIP member, approved SHA256 and byte
count. Both pack preparation and Java SAF importer enforce this manifest.
No data or compiled GPL binary needs to be checked into the primary repo:
build the optional experimental AAR only after appropriate licensing review,
and separately provide corresponding source and notices to recipients.

## Optional narrator voice (source and bridge compilation, not device approval)

This extension retains the original child voice methods and style/speed/DSP. It
adds the accepted hash of `am_fenrir.f32` as the single optional pack member. The
same approved Kokoro model, phonemizer and license/notice process apply. Legacy
packs still work for both children. Missing, corrupt or unavailable narrator
style returns unavailable, never substitutes the child or device TTS.

Narrator API on the same `ChildLocalVoice` singleton:

- `narrator_status()` returns starting, ready, busy, unavailable. Call only
  while an explicitly enabled narrator conversation needs local speech; it
  claims a separate exclusive voice-engine lease.
- `narrator_request(serial,text)` accepts bounded 280-character dialogue and
  emits `narrator_completed(serial, PCM24k WAV bytes, problem)`.
- `narrator_cancel(serial)` suppresses the matching in-flight request only.
- `narrator_release()` releases only the narrator lease. Always call on panel
  close, failure, mute, ownership change, or cancellation of the conversation.
- Child `cancel()`/`release()` cannot disrupt the narrator lease; narrator cannot
  disrupt a child engagement. Busy/unavailable means use the existing text or
  recorded hint instead of preempting another owner. Android lifecycle pause or
  destroy releases all. JNI phonemizer is process-global, so no simultaneous
  child+narrator ONNX session is attempted.

The narrator uses actual am_fenrir speech at .88 synthesis speed with the
original pronunciation replacements; Android applies .90 resampling pitch,
1.08 WSOLA tempo, .8/.5/40ms/.12 echo (same measured impulse gains as FFmpeg),
BS.1770-style −16 LUFS normalization and conservative lookahead peak control
below the −1.5 dBFS threshold. This is a parameter-matched mobile adaptation,
not bit-identical desktop FFmpeg, and host speech has not been auditioned by
the owner on Android. No new FFmpeg dependency or license is added.

Native host verification: `tests/NarratorSmoke.java` with the existing exact
v1.0 model, styles, host ORT 1.32 and eSpeak JNI. 19/19 checks passed, including
actual narrator/daughter/son WAV synthesis, legacy no-narrator failure closed,
streamed strict v1/v2 ZIP imports, ownership/cancellation/stale callbacks and
synthetic pitch/tempo/echo. Host narrator sample: −16.66 integrated LUFS,
−1.81 dBTP (independent FFmpeg measurement), 179.26 Hz against 180 target on
200 Hz synthetic input. New Java compiled against the real pinned Android
Godot/ORT classes; unchanged ARM64 G2P JNI repackaged with its existing source
and notices, four LOAD segments aligned to 16KiB. No model/audio or GPL binary
is checked into source. AAR build artifact is optional local verification,
not signed APK, installation or proven phone playback. Existing licensing,
corresponding-source and physical Snapdragon test gates remain in force.

The local voice provider explicitly disables ORT runtime telemetry before model session creation; the Android Java API was compiled against the pinned ORT jar after this change. Repackaged the same previously verified ARM64 JNI + notices. Physical network and device verification remain pending.
