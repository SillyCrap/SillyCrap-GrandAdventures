# Native Linux compile proof — FSR 3.1 history experiment

**Status: renderer object compilation passed; not a linked engine, not a Deck GPU benchmark.** The upstream PR source is Godot 4.6.0-dev (version.py), so this exact candidate is not a replacement for Grand Adventures' Godot 4.8 engine. Forward-port/re-audit against the actual 4.8 baseline remains mandatory.

Reproduce using only public source:
```sh
# From tools/qa/fsr3_deck_experiment in the game repository:
PATCH="$(pwd)/fsr3_history_time_experiment.patch"
mkdir -p /tmp/fsr3-source-qa
cd /tmp/fsr3-source-qa
mkdir godot scons
cd godot
git init
git fetch --depth 1 https://github.com/HydrogenC/godot.git a2f49a1676608b29a0ce39fe20bc43119b609008
git checkout --detach FETCH_HEAD
git apply --check "$PATCH"
git apply "$PATCH"
cd ../scons
git init
git fetch --depth 1 https://github.com/SCons/scons.git refs/tags/4.10.1
git checkout --detach FETCH_HEAD
test "$(git rev-parse HEAD)" = ca4dbeda6d807479e066115736edf92c84de506e
cd ../godot
PYTHONPATH=../scons python ../scons/scripts/scons.py \
 platform=linuxbsd target=template_debug arch=x86_64 \
 x11=no wayland=no alsa=no pulseaudio=no dbus=no speechd=no fontconfig=no udev=no \
 vulkan=yes opengl3=no optimize=none -j3 \
 bin/obj/servers/rendering/renderer_rd/effects/ffx/fsr3_upscaler.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/renderer_rd/renderer_scene_render_rd.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/renderer_rd/storage_rd/render_scene_buffers_rd.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/renderer_viewport.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/rendering_server.linuxbsd.template_debug.x86_64.o
git diff --check
git apply --reverse --check "$PATCH"
```

Actual compiler GCC 14.2.0, Python 3.12.16, 9 logical cores, 3 build jobs. SCons from official source (pip installation unavailable); all six renderer targets and nine bundled AMD SDK dependency sources compiled, real generated shader headers produced automatically. Build exit 0, SCons elapsed 16.72 seconds, no compiler warnings/errors. This intentionally disables desktop/audio/udev integration because those development headers are unavailable and this is compile-only. It does not produce a runnable Deck build; no physical GPU, full link, real dispatch, FPS, image quality or compatibility claim. The full source checkout and object files remain scratch-only. No binary is shipped.

A future 4.8 forward-port must preserve the original release engine, all platform modules, and game APIs. Compile the affected renderer files and SDK against that exact 4.8 tree, then produce a full isolated Vulkan Linux editor/template with actual desktop/Steam support. Follow the physical Deck matrix in README.md before offering a setting.
