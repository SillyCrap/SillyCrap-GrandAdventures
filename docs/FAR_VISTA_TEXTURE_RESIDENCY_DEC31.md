# Far vista texture residency, Dec 31

Actual ordinary native Main asset census in isolated QA checkout,
Godot 4.8 Windows headless with mobile world budget and ordinary full
terrain fallback, before this change: 224 cached model/image resources at
title-ready; 2,574.6 MiB engine static total. Engine static is not process
RSS or GPU/Android device measurement. Existing known dummy-renderer teardown
warnings remain unrelated. The observed largest individual raster was
the exact cloud turtle impostor atlas (4096x2048), loaded even where its
existing shader discards every fragment. High Lake also preloaded its two
remote-view-only exact photographs (1536x1024 and 4096x942).
Common terrain, Stiffles/Larry, 2 Spoons, Tarot, original artwork, collision,
quest, checkpoint, LAN and authored layouts are untouched.

The existing real per-Level PhotoVistaResidency manager now supports a
sampler owner with a derived half-size texture. This is not a global
texture quality setting: all three original full source textures are
requested from the native ResourceLoader before their existing visible
camera gates; low art provides immediate transient fallback only if a
view jumps directly into a gate or a native read isn't ready. No shader,
camera, mesh, lighting, animation or collision edits for the cloud turtle
or High Lake photo source. Original outside-view shader rules retain exact
geometry and all viewing directions. Both current desktop and mobile
world builders opt in; standalone/partial owner without the actual level
manager falls back to original eager source, as does absent fallback art.
The existing photo cardboard callers remain unchanged.

Cloud turtle shader visible gate is at most 30m XZ from its existing
lookout and y 109..140; full resource enters the shared queue at 90m
XZ box and y 49..189, keep 120m XZ/y24..214. This leaves at least 60m
horizontal and 49m vertical prefetch lead. High Lake shader gate bounds
x -145..122, z -916..-726, y 138..229; prefetch x -215..192,
z -986..-656, y 93..274, and a further 26m horizontal and 15m vertical
keep margin. Both conservative volumes contain all nonzero shader gate
positions. Actual all local viewport current cameras are unioned by the
existing manager, including replacements for cinematics. A last observer
leaving the keep envelope receives a 1.75s grace before dropping the
original high sampler and restoring exact derived fallback. A second
viewer keeps it alive; repeated visits restore the original full source.
Abandoned native threaded tokens are drained by persistent SceneTree
heartbeat or adopted by a new actual level; no blocking teardown.
Failed reads preserve visible fallback and retry on a bounded 10s
deadline while still wanted, or a later visit; no fake ready data.

New fallback assets are native Godot Lanczos half-size source derivatives
(authored by tools/land/author_far_vista_fallbacks.gd, lossless WebP):
Cloud 2048x1024, NearTeton 768x512, Alaska 2048x471. They preserve
the original licensed/user-provided source shapes and alpha; original
source files remain exactly unchanged. Native texture editor imported all
three with original VRAM compression/mipmap settings, both S3TC and
ETC2 payloads. Each platform-format total:
- original 18,439,452 bytes
- derived 4,611,356 bytes
- cold remote payload delta 13,828,096 bytes (13.19 MiB).
This is actual imported payload bytes, NOT a claimed Android VRAM metric.

Scoped native test uses authentic CloudTurtle.build, actual
HighLakePhotoBackdrop.install, the real level manager and five current
SubViewport cameras. Desktop and mobile-plain profiles both 20/20,
exit0. Actual original first-visible camera samples are full quality
after native prefetch, measured original read readiness 7ms desktop,
14ms mobile-plain on this Windows headless machine, not phone latency.
Direct visible-area jump retains fallback immediately. Exact full
dimensions, last-seat release via weak references, shared camera
retention, camera replacement, complete root teardown/re-entry,
genuine corrupt disposable user-only texture failure (expected native
parse warning), restored source and bounded retry proven. No real
authored assets were corrupted. Existing native photo residency
regression passed; previous original cloud turtle art and motion test
passed all 5,184 opaque support samples and eight original angle frames.
Original cloud shader, scenery paths and collision unmodified.

Matched scoped actual engine-static delta when constructing the three
authentic owner textures (separate identical native programs):
eager original 18,609,336 bytes, streamed final cold 4,789,588 bytes,
difference 13,819,748 bytes (~13.18 MiB), same on desktop and mobile
plain source profiles. This is a measured scope reduction; it is not a
whole-world A/B, not a GPU capture, not a measured phone performance or
claim the remaining Android crash is resolved. No further full-world
benchmark after initial census in order to avoid competing with the
title/travel optimization work.
