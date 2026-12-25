# Godot 4.8 forward-port feasibility — experimental FSR 3.1

**Not yet integrated into the scene renderer, not a runnable engine, not GPU tested.** This is the first verified bridge layer for the actual 4.8 engine.

The installed official game engine reports `4.8.stable.official.6b1d9928d`; official upstream tag `6b1d9928daae3867beddb1110a99468b4b09cf34` matches. The old PR's actual merge base is `7716a4cba0e4d96e170488bd4f332d22395f7bdb`, PR head `a2f49a1676608b29a0ce39fe20bc43119b609008`. Source-only Git fetch and isolated worktree succeeded. The PR changes 223 files (30,798 insertions, 9,002 deletions). A complete binary/full-index diff applied with `git apply --3way` onto actual 4.8 failed atomically: 21 conflict messages, 12 changed/missing-path error messages (some duplicated per failed file), zero changed worktree paths. See verification log. This is why simply transplanting the 4.6 PR is unsafe.

## Narrow bridge experiment (actual 4.8 native object builds)

Starting with separate official source checkouts:
```sh
# In scratch; PATCH_DIR is absolute path to game tools/qa/fsr3_deck_experiment.
git clone --no-checkout --filter=blob:none https://github.com/godotengine/godot.git official48
cd official48
git checkout --detach 6b1d9928daae3867beddb1110a99468b4b09cf34
cd ..
git init pr46
cd pr46
git fetch --depth 1 https://github.com/HydrogenC/godot.git a2f49a1676608b29a0ce39fe20bc43119b609008
git checkout --detach FETCH_HEAD
git apply --check "$PATCH_DIR/fsr3_history_time_experiment.patch"
git apply "$PATCH_DIR/fsr3_history_time_experiment.patch"
cd ..
# Obtain official source SCons per NATIVE_COMPILE.md in ./scons
cd official48
BRIDGE=servers/rendering/renderer_rd/effects/ffx
mkdir -p "$BRIDGE"
cp ../pr46/"$BRIDGE"/{ffx_common.cpp,ffx_common.h,fsr3_upscaler.cpp,fsr3_upscaler.h,fsr3_history_state.h} "$BRIDGE/"
cp -r ../pr46/thirdparty/amd-ffx thirdparty/
cp -r ../pr46/servers/rendering/renderer_rd/shaders/effects/ffx servers/rendering/renderer_rd/shaders/effects/
find servers/rendering/renderer_rd/shaders/effects/ffx -name '*.gen.h' -delete
cp "$PATCH_DIR"/forward_port_48/{fsr3_adapter.h,fsr3_adapter.cpp,fsr3_facade_header_probe.cpp} "$BRIDGE/"
python - <<'PY'
from pathlib import Path
p=Path("servers/rendering/renderer_rd/effects/ffx/ffx_common.cpp")
s=p.read_text()
old="\tLocalVector<uint32_t> dynamic_list_copy = scratch.resources.dynamic_list;"
assert s.count(old)==1
p.write_text(s.replace(old,"\tLocalVector<uint32_t> dynamic_list_copy;\n\tfor (uint32_t resource_id : scratch.resources.dynamic_list) {\n\t\tdynamic_list_copy.push_back(resource_id);\n\t}"))
PY
# Only create compile targets. Do not append SDK or adapter objects to servers_sources.
cat >> servers/rendering/renderer_rd/effects/SCsub <<'EOF'
env_fsr3_probe = env.Clone()
env_fsr3_probe.Prepend(CPPPATH=["#thirdparty/amd-ffx/"])
env_fsr3_probe.Append(CPPDEFINES=["FFX_GCC"])
fsr3_probe_obj = []
env_fsr3_probe.add_source_files(fsr3_probe_obj, "ffx/*.cpp")
EOF
printf '\nSConscript("ffx/SCsub")\n' >> servers/rendering/renderer_rd/shaders/effects/SCsub

# Real SCons 4.8 renderer/shader object compiler.
PYTHONPATH=../scons python ../scons/scripts/scons.py \
 platform=linuxbsd target=template_debug arch=x86_64 x11=no wayland=no alsa=no \
 pulseaudio=no dbus=no speechd=no fontconfig=no udev=no accesskit=no vulkan=yes opengl3=no optimize=none -j2 \
 bin/obj/$BRIDGE/fsr3_upscaler.linuxbsd.template_debug.x86_64.o \
 bin/obj/$BRIDGE/ffx_common.linuxbsd.template_debug.x86_64.o \
 bin/obj/$BRIDGE/fsr3_adapter.linuxbsd.template_debug.x86_64.o \
 bin/obj/$BRIDGE/fsr3_facade_header_probe.linuxbsd.template_debug.x86_64.o \
 bin/obj/servers/rendering/renderer_rd/effects/fsr2.linuxbsd.template_debug.x86_64.o
```

Measured: FSR3 effect compiled unchanged against actual 4.8 APIs; common backend initially failed at noncopyable LocalVector (corrected with explicit ID snapshot above, preserving order), then passed. Facade initial standalone header exposed missing explicit Vector2 include (corrected in attached final source). Facade and actual old-FSR2 + facade same-translation-unit probe then compiled, 2.06s. Stock FSR2 effect compiled untouched, 2.62s. Real 4.8 shader generators and real vendored SDK headers used, no mocks.

## SDK coexistence proof (Linux x86_64 diagnostic, not general ABI guarantee)
Stock FSR2's two C++ SDK sources define 14 global symbols; the four minimum FSR3 SDK sources define 23. `nm` showed only `ffxAssertReport` and `ffxAssertSetPrintingCallback` duplicated. Direct unmodified `ld -r` proved both duplicate-definition failures. Compile-side private rename for the two globals in *new SDK only* and hidden visibility permitted relocatable coexistence. The exact command is in `sdk_coexistence_probe.sh`. Includes both real renderer effects plus adapter/common; no unresolved FFX calls. Ordinary unresolved Godot engine references are expected from a relocatable object. This is stronger than a header/syntax check, but does not prove actual Godot link, runtime safety, SDK C++ ODR correctness, shader dispatch or graphics. For production consider isolating the SDK in a private ABI library or applying explicit namespace/visibility checks, including shared types/templates and compiler configurations. Keep FSR2 public names and all numeric enum values intact. Do not link unneeded frame interpolation or optical-flow SDK modules.

## Minimal next renderer-side port

- `rendering_server_enums.h`: append FSR3 before MAX, maintain numeric values for Bilinear/FSR1/FSR2/MetalFX/Nearest; classify as temporal. 4.8 enum moved from old RenderingServer. Update `scene/main/viewport.*`, inspector property metadata and bindings/docs without reordering persistent values.
- `renderer_viewport.cpp/.h`: retain mobile/Compatibility/MetalFX fallback. Only allow FSR3 for Vulkan Forward+ single-view render targets; generation changes on resolution, mode, camera/scenario, explicit reset. Independent contexts for split-screen viewports; no new FSR3 path for XR multiview. RenderingServer declarations/bindings/default FUNC adapter use existing 4.8 APIs, preserving 4.8 accessibility/renderer changes.
- `forward_clustered/render_forward_clustered.*`: include opaque adapter **not** direct `fsr3_upscaler.h` alongside stock `fsr2.h`. Add per-render-buffer lazy context; dispose context before destroying owning effect; copy exact time/history/target-size/radians logic from verified patch; current-frame valid-output guard on every failure. Do not cast FSR2 to FSR3. Stock FSR2 unchanged.
- `storage_rd/render_scene_buffers_rd.*` plus `storage/render_scene_buffers.*` and `renderer_scene_render_rd.cpp`: generation/valid-output flags, no stale resized texture; fallback current internal color on failure and avoid mismatched size-sensitive post-processing. Audit fallback terrain/pause transitions and 4.8 external render-buffer extension ABI.
- New SCsub in dedicated Linux Vulkan build flag: build only the four minimum SDK sources and adapter/common; explicit include paths/disjoint SDK types, private assertion namespaces, no production target until fully linked and all engine SDK symbols/ODR audited. Existing FSR2 shader/header pipeline and source untouched.
- Compile **all** changed renderer translation units then full isolated 4.8 engine/editor/export template. Run full GPU validation (single/split view, resize/menu/teleport/particles/weather, image quality + frame-time + VRAM, device loss and failure) before any settings addition. Native Deck actual Vulkan AMD Mesa/RDNA2 evidence is mandatory. See README.md benchmark plan.
- Windows signed FSR4 remains separate, no assumed Deck support. Frame generation remains out of scope.

Neither source checkout nor SDK/object/test binary belongs in the game repository. Public official source is pinned for reproduction; only authored facade/probe, commands, and logs are stored here.
