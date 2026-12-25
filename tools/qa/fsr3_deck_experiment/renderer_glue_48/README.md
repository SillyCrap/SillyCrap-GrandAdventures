# Godot 4.8 experimental FSR 3.1 renderer glue

**Source candidate only. Native object compilation and relocatable object linking pass; a full linked engine and GPU dispatch have not been run. Do not package as a release or add the game setting yet.**

This advances the bridge under ../forward_port_48 to the real viewport/Forward+ renderer. Official Godot 4.8 stable `6b1d9928daae3867beddb1110a99468b4b09cf34`, upstream FSR3 PR head `a2f49a1676608b29a0ce39fe20bc43119b609008`, prior verified history patch. The 17-file exact 4.8 patch preserves numeric IDs 0..5, existing FSR2 shader/SDK implementation, and all ordinary renderer paths. No stock settings/inspector entry. New flag `fsr3_experimental` defaults false; source build requires LinuxBSD x86_64, Vulkan and Forward+. A process must also have `GODOT_EXPERIMENTAL_FSR3=1` and explicitly request the experimental enum. Device eligibility requires actual Vulkan compute subgroup 32/64 width and basic/vote/arithmetic/ballot/shuffle/quad operations. The backend reports actual default subgroup size (no invented forced wave capability). Independently checks renderer eligibility even when render buffer configuration bypasses a viewport. For unsupported viewports, existing FSR2/bilinear fallback logic applies; direct unsupported FSR3 buffer path skips dispatch and tonemaps current internal color.

FSR3 uses existing Forward+ color/depth/motion/reactive/exposure input textures, output size, explicit radian FOV, actual time in milliseconds, lazy independent context per render buffer, one failed creation attempt per configuration, finite input checks, camera/model/viewport generation and explicit history reset. Context cleanup happens via existing render buffer free lifecycle. Preserves ordinary FSR2. Orthographic/multiview FSR3 is not supported. Failure clears valid-output flag before each scene render, uses current internal image rather than stale FSR3 output; disables size-sensitive optional post-processes on failed frame. Shader and SDK output success alone does not prove visible image or GPU execution.

## Exact preparation and compilation

Use the pinned source checkouts (both exact SHA and patch), not binaries. In scratch:
```sh
# GLUE is absolute path to this folder; QA is its parent tools/qa/fsr3_deck_experiment
# source_48 = untouched official Godot exact 4.8 checkout
# source_checkout = exact PR 4.6-dev checkout with history patch already applied
# scons_source = official SCons 4.10.1 checkout ca4dbeda6d807479e066115736edf92c84de506e
cd source_48
test "$(git rev-parse HEAD)" = 6b1d9928daae3867beddb1110a99468b4b09cf34
B=servers/rendering/renderer_rd/effects/ffx
mkdir -p "$B"
cp ../source_checkout/"$B"/{ffx_common.cpp,ffx_common.h,fsr3_upscaler.cpp,fsr3_upscaler.h,fsr3_history_state.h} "$B/"
cp -r ../source_checkout/thirdparty/amd-ffx thirdparty/
cp -r ../source_checkout/servers/rendering/renderer_rd/shaders/effects/ffx servers/rendering/renderer_rd/shaders/effects/
find servers/rendering/renderer_rd/shaders/effects/ffx -name '*.gen.h' -delete
cp "$GLUE"/{fsr3_adapter.h,fsr3_adapter.cpp} "$B/"
git apply --check "$GLUE/fsr3_48_renderer_glue.patch"
git apply "$GLUE/fsr3_48_renderer_glue.patch"
git apply --check "$GLUE/fsr3_48_bridge_adjustments.patch"
git apply "$GLUE/fsr3_48_bridge_adjustments.patch"
git diff --check
bash "$GLUE/verify_renderer_objects.sh"
```

The bridge adjustments retain the explicit LocalVector snapshot adaptation and add actual subgroup width and dispatch input validity accessor. Unlike previous bridge-only compile experiment, final SCons experimental option explicitly adds only the 4 minimum new SDK sources + 3 proprietary-engine bridge sources to the selected engine build. Private assertion symbol renames and hidden visibility apply only to the new source group. Stock FSR2 environment stays unchanged. Do not apply earlier temporary SCsub probe modifications; this patch includes its own opt-in SCsub integration. The new shader source directory itself is official upstream source copied from the pinned PR; only authored changes are stored here.

Actual verification:
- Exact official 4.8 index: patch apply-check PASS and reverse-check PASS. Bridge reverse-check PASS. Native GCC14/SCons 4.10.1, one build job; 10 target objects compiled opt-in 39.51s, final device/camera guards 3 object rebuild passed 12.04s. No compiler warnings/errors on final passes.
- Actual object-only `ld -r` included 6 core translated renderer/viewport sources, 3 FSR3 bridge objects, 1 real stock FSR2 effect, 4 new SDK objects, 2 old SDK objects. Real stock and FSR3 context-create symbols remain present; no unresolved SDK calls. Other Godot symbols intentionally unresolved (not full engine link).
- All 6 changed renderer/viewport targets compiled with experiment OFF, 31.05s. Actual `nm` found no FSR3/FFXCommon references or definitions. 32 history CPU tests passed using the final 4.8 helper header.
- Full engine executable NOT built; no Vulkan shader runtime validation, no on-device measurements, no distribution.

## Future GPU smoke test (only after isolated full engine link)

With opt-in process and a rendered perspective viewport, request `Viewport.SCALING_3D_MODE_FSR3_EXPERIMENTAL` when the constant is actually present. Get viewport RID, explicitly call `RenderingServer.viewport_reset_fsr3_history(rid)` for teleport/model swaps. The experimental `RenderingServer.viewport_get_fsr3_dispatch_recorded(rid)` reports last rendered frame's successful SDK recording, not GPU completion or display. It must stay false on capability rejection, context creation failure, invalid input or failed dispatch; a viewport not drawn this frame can retain its previous rendered-frame status. Use frame progression, GPU validation layers and image/time traces together. This diagnostic is only bound when the experimental engine flag is present; it does not belong in the shipping game yet.

Strict release gate remains: full linked 4.8 Linux experiment with actual desktop/Steam controller dependencies, complete renderer boot and GPU driver/SDK validation, per-seat camera/cuts/resizing/recreate/failure proof, real Deck benchmark at 1280x800/40Hz (e.g. 832x520 internal), same world/quality comparison FSR2 vs FSR3, frametime percentiles and GPU cost/VRAM, visual ghosting/transparency and particle/weather tests, physical Windows/Android separately. No frame generation or Windows FSR4 claim. Full compile intentionally deferred while real game QA uses shared memory.
