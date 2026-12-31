# Desktop local AI setup

Settings → Voice Conversation → Set up local AI. Auto checks LM Studio's local developer server at 127.0.0.1:1234 and Ollama at 127.0.0.1:11434 on desktop startup. It inspects metadata only, never starts a service, loads weights, downloads a model, or sends a prompt. Auto prefers a verified already-loaded LM Studio model, then a verified available local model within conservative system-RAM headroom. This is advisory, not a measured GPU VRAM benchmark. Existing explicit manual choices and Off preferences survive migration. A fresh, unset local-AI preference can be enabled on an actual first Ask only if a verified Auto model and guarded voice-pack files are present. The microphone preference and OS permission are separate.

**LM Studio:** Open Developer in the already installed app, start its local server, then check again. Models listed must be positive-size GGUF local LLMs from GET /api/v1/models and also visible in GET /v1/models; choose a loaded instance ID or server-visible downloaded model key. If no model is visible, load one in LM Studio and refresh; no LM Studio download/load is initiated by the game. Manage downloaded disk models through LM Studio’s My Models area. Its documented unload operation only frees RAM/VRAM, not disk files; the game does not invent a deletion endpoint or touch another app’s files. API authentication is not automatically configured. Voice pack is separate from the model.

**Ollama:** Start installed Ollama or use the official install information via explicit click. Check to discover local GGUF completion models (GET /api/tags plus POST /api/show, with exact ID on selection). The separate Download button initiates only an allowlisted Qwen2.5 model in Ollama via 127.0.0.1 POST /api/pull, streaming progress. Closing or canceling closes the game request; your local service may finish pending transfer itself. Pull completion is verified with current tags/show before saving selection. Installed Ollama models can be removed individually with **Delete Model**. The game shows the exact tag and reported bytes; shared blobs mean actual space freed can differ, and other apps may use that tag. Cancel is the default. An explicit confirmation is followed by fresh tags/show checks, a loaded-model check (/api/ps), and a game-request lease. The game refuses loaded or uncertain models, then sends one loopback DELETE /api/delete and verifies disappearance before clearing a matching selected model. It never removes old models automatically or re-downloads a deleted model. No overwriting is offered. Model downloads have their own bandwidth/storage cost and can be resumed by the service. Approximate published weights: 1.5B 986 MB; 3B 1.9 GB (Qwen license); 7B 4.7 GB (desktop recommendation, not a GPU benchmark). No app-distributed weights. Models selected manually through other providers remain supported.

The voice status checks local launcher and guarded worker files, hashes only the small scripts, and does not spawn or warm voice synthesis. Presence isn't a physical playback test. Missing voice packs leave fixed recorded replies available. For Windows the explicit optional guarded voice setup script is documented separately.

Official API documentation:
- https://lmstudio.ai/docs/developer/rest/list
- https://lmstudio.ai/docs/developer/openai-compat/models
- https://lmstudio.ai/docs/developer/core/server
- https://docs.ollama.com/api/tags
- https://docs.ollama.com/api/pull
- https://ollama.com/library/qwen2.5
- https://ollama.com/download


### Android app-private storage

The optional Android local dialogue import bridge keeps one validated file at its app-owned no-backup path, named `child-local-model.gguf`. Import stages one temporary file, validates it, then atomically renames it over the target; failed/canceled imports clean their temporary file. It does not accumulate a new model copy for every import. Android does not expose a direct model-delete bridge in the current build; replacing the imported model is supported. Do not clear all app data to remove the model, since that can remove game preferences/save data.

Additional official references:
- https://docs.ollama.com/api/delete
- https://docs.ollama.com/api/ps
- https://lmstudio.ai/docs/developer/rest/unload
