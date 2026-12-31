# Optional local generated child voice

Source staged, no binaries/model weights or automatic download. Voice output is
offline and distinct from prerecorded cinematic lines. The approved daughter
profile uses af_bella, synthesis speed 1.03, pitch ratio 1.05, tempo adjustment
0.98. Son uses am_michael at normal speed. Playback volume remains in Godot.

## Desktop local deployment

Install with a private Python 3.12 runtime and pinned kokoro-onnx 0.6.1,
onnxruntime 1.32.0, phonemizer 3.6.0, espeakng-loader 0.2.4, numpy and its
dependency set. These runtime versions are the existing Linux proof environment.
Provide the official Kokoro v1.0 model and voices file from the approved pack
and an FFmpeg executable matching the platform. No dependency is installed by
the game. Preserve all upstream notices and verify file integrity for any
distribution.

The Godot provider looks next to the *game executable* for:
```
child_voice/
  python       (Linux launcher executable; python.exe on Windows)
  worker.py
  kokoro-v1.0.onnx
  voices-v1.0.bin
  ffmpeg       (or ffmpeg.exe; alternatively already in PATH)
```
The launcher must directly execute the configured Python runtime with its
dependencies (e.g. venv launcher on Linux; packaged Python on Windows).
Developer builds may call configure(python_path, worker_path, model_path,
voices_path) before first check_status(). No shell concatenation or external
endpoint used. Never start this worker for players who have not enabled local
dialogue; start warming only when near a child.

check_status(): starting, ready, unavailable. Missing dependencies fail closed.
status_changed(status) can be observed; polling is also safe.
request(serial, form, text): form daughter or son, max 280 chars; returns false
unless ready and a request can be admitted.
cancel(): suppresses all old generations; replacement can queue, in-flight
inference drains without publishing. The owner may cancel on departure, scene
change, mute, or conversation context change. The provider destroys the helper
process on teardown. The worker speaks only in memory and emits bounded native
PCM WAV (24k mono 16-bit) through the subprocess pipe. There is no transcript
logging, local HTTP listener, account key, or network functionality. G2P uses
eSpeak with explicit lexical and unsupported pronunciation guards rather than
the incomplete Kokoro Sherpa lexicon.

## Android adapter boundary, not an installed feature

Embedded Python isn't supported by this desktop transport on Android. An
Android Godot plugin named ChildLocalVoice must supply the same readiness,
request/cancel semantics and completed(serial, WAV PackedByteArray, problem)
signal. Recommended implementation is JNI-native ONNX Runtime/Kokoro plus
eSpeak G2P, persistent inference on a bounded CPU worker, explicit model
provisioning and input limits above, with generation IDs checked on signal
delivery. Native audio must match Bella and Michael rather than substituting
platform TTS. Current cloud has no Android SDK/NDK or Godot Android export
templates; Android plugin is not built, packaged or tested. Windows pack
also needs its runtime bundling and on-device test. Do not claim these
platforms ready until actually tested.

## Linux verification

Godot 4.8 native headless smoke test connected via blocking pipe on a worker
thread, not the main game thread. Existing Linux runtime initialized in
3.771s; daughter novel text (including Larry, Stiffles, snorflebug,
Wonderland) produced 172644-byte WAV (3.596s) and subsequent son text
produced 122924 bytes (2.56s) using same process. Both loaded via
AudioStreamWAV.load_from_buffer with rate=24000. Measured warm second
inference 3.523s. This is a cloud CPU test, not Windows/Android hardware.

Integrated game lookup additionally accepts a manually installed user://child_voice directory. Android optional plugin work is tracked separately; no Google GenAI dependency.
