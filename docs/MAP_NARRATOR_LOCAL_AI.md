# Optional local map narrator conversation

The map question panel offers genuine inference from a trusted, explicitly configured device-local model. The model receives a compact current-seat evidence snapshot, public fictional character quirks, and a few authentic narrator lines as writing-style examples. The model selects a verified answer ID and writes its own short joke. The factual answer is always the matching canonical game fact; unrecognized IDs, secret-location references and unsafe output are rejected. The map, purchases, journal and gameplay are read-only. No transcript is sent to cloud or retained on disk. The short session history disappears when the panel closes or changes owner.

The exact recorded narrator remains available as fallback. When installed, Kokoro am_fenrir generates the original narrator profile: speed .88, pitch .90, tempo 1.08, echo 0.8:0.5:40:0.12, loudness -16 LUFS. Never substitute the child voices. Silence or transparent text is used if local voice is unavailable. The nearby child has independent spatial speech and uses its approved Bella/Michael profiles; all three are subject to offline voice-worker checks.

## Windows local setup (optional; source-only)

1. Run your own trusted existing LM Studio model as a local HTTP server, typically 127.0.0.1:1234, or an existing Ollama model at 127.0.0.1:11434. Choose a model that follows instructions reliably; a 7B instruction model is a reasonable first local test on a 4090. No cloud API credentials are needed. The game only addresses device loopback. The game's local AI setup panel can detect supported local metadata; a deliberate interaction is required before a fresh opt-in. Explicit disable remains respected.
2. Use the original repository's `tools/child_voice/setup_windows.ps1` with its three adjacent Python source files. Install a **separate** official Python 3.12 x64 into `%APPDATA%\Godot\app_userdata\The Grand Adventures of Stiffles & Larry\child_voice\private-python`; no PATH change is needed. Install standalone FFmpeg (or pass its path). This private interpreter is intentionally separate from any other Python installations.
3. Open an Administrator PowerShell for the **explicit private interpreter outbound firewall block**. From that repository tool directory run:

   ```powershell
   .\setup_windows.ps1 -DownloadModels -ConfigureOfflineFirewall -FfmpegPath "C:\path\to\ffmpeg.exe"
   ```

   Instead of downloading, supply `-ModelDirectory "C:\your\verified\voice\models"`. Dependencies and official original model assets are independently installed by your choice; no native model weights or licensed voice dependencies are bundled by this change. Exact SHA-256 is checked before installation. The script creates outbound-block rules for the dedicated private Python executable(s) only; it never changes the firewall for the system's ordinary Python. It verifies the isolation before loading voice dependencies and tests all three forms in memory. If isolation cannot be proven, prerecorded/text fallback remains usable.
4. Restart the game; use the optional Local AI setup from the map or a deliberate nearby-child conversation. The model server is separate from the voice pack and must be running. No automatic model downloads, mic permission grants or background generation are triggered by this feature.

On Linux the worker installs an inherited seccomp policy before ONNX imports, closes inherited extra descriptors and rejects socket IPC/network system calls. The signed-off source hashes and worker readiness handshake are checked before streaming audio to Godot. An old unguarded voice pack must be updated rather than silently used. Do not bypass the offline checks.

Source-only Windows setup has not been physically exercised on Windows. Linux focused native tests exercise actual model inference and actual speech; the Android optional native narrator voice bridge has a separate source/compatibility manifest, still requiring packaging/license review and a physical handset playtest. These are not claims of an official or device-certified release.
