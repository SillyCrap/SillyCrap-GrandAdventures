# Advanced graphics and visible controller slider focus

Candidate / no release, 23 Dec 2026. Shared title and pause Settings → Graphics
opens an Advanced Graphics page. Rendering preferences apply device-wide;
selection belongs to each local controller. Existing graphics controls,
camera ownership, saves, authored world, and gameplay are preserved.

## Added options and their actual engine state

- Desktop render scale 125/150/200%: real bilinear supersampling (GPU-heavy).
  Phone/Deck cap is 100%; saved high desktop preferences remain.
- FPS limit: Engine.max_fps, unlimited/30/40/45/60/90/120/144/165/240.
- VSync: desktop DisplayServer setting; display/driver-managed elsewhere.
- FSR 1: native scaling filter on Forward+ below 100%; bilinear otherwise.
- Texture filtering: native viewport anisotropy Off through 16×.
- Mesh detail: native viewport LOD threshold 0/full, 1/standard, 2/reduced,
  4/low. Does not change distance visibility, collision or far-world budgets.
- Bloom: Environment.glow_enabled, existing default on.
- Ambient occlusion: Environment.ssao_enabled, Forward+/Compatibility in
  Godot 4.8 (not Mobile).
- Indirect lighting (SSIL): Environment.ssil_enabled, Forward+ only.
- Debanding: Viewport.use_debanding, Forward+/Mobile only.

New expensive optional effects default off; existing authored lighting,
texture/mesh assets and render defaults are retained. Unsupported controls
are disabled/labelled and skipped in navigation. Regions' cached
camera-local environment effects update when live and on re-entry.
[Godot 4.8 renderer support](https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html)
and [resolution scaling](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html).

The old Graphics marker cast the new StyleBoxTexture to StyleBoxFlat and
crashed selection. Fixed with deliberate contrasting filled row/chevron,
restore original skin on move. Sliders now have whole-row cyan border,
white arrow, amber handle/fill, live % or camera mode, and directional hint.
Actual controller D-pad/stick adjustments follow selected slider, including
title; standard mouse/touch-emulated pointer input remains. Enabled switches
no longer resemble focused rows. Other split menus synchronize Graphics
labels immediately without changing independent focus; audio slider changes
likewise synchronize the matching audio row without touching per-seat camera.

## Validation: full Main pre-final and final scoped regression
Actual Main/GUI with exact changed scripts and older compatible imported
world fixture (not latest world overhaul): **35/36** checks before final
minor patch. Passed actual title D-pad slider selection/adjustment and
pointer action, camera value, Advanced page/back, FPS cap, five active
seat/root viewports, independent split slider focus, renderer gating,
regional environment update/re-entry, FSR fallback and config persistence.
The one failure was the other split menu's updated anisotropy label not
refreshing within five test frames (250ms periodic refresh). Immediate
cross-menu update added, original AA/scale navigation assertions expanded.
The final full-world rerun was interrupted by cloud executor reset. The
candidate source and QA were reconstructed from the exact recorded patch.
The isolated final native regression below verifies the only previous failure;
a complete final world run on the latest world assets remains recommended before release.

Final focused native regression: **11/11 passed**, headless and graphical,
using exact candidate settings/graphics functions and original fieldbook
theme in a scoped fixture (root + two local viewports, unrelated world
services stubbed). This verifies independent advanced selection, native
P2 8× anisotropy input, synchronous cross-seat label refresh, preserved
controller focus, actual engine properties on all three viewports,
independent slider marks, D-pad slider/value change and settings.cfg
round-trip, immediate same-key audio synchronization across seats and
preservation of per-seat camera and controller focus. This is not a final
36/36 full-world integration claim.

Real OpenGL software Compatibility render probe passed 5/5 including
framebuffer bloom difference, actual gated environment properties,
anisotropy/LOD/debanding, FSR fallback, and 150% scale. Real Forward+ launch
failed Vulkan (VK_KHR_surface missing) and fell back to GL, so Forward+
framebuffer and physical hardware are not verified. Native screenshot
fixture of production pause UI (world omitted) was visibly reviewed at
desktop, portrait and split; after cloud reset the original fieldbook
assets and exact settings UI were restored and screenshot captures repeated.

Run after importing project, with disposable settings directories:
```sh
XDG_DATA_HOME=/tmp/graphics-test-data XDG_CONFIG_HOME=/tmp/graphics-test-config \
 godot --headless --path . --fixed-fps 60 --script tests/graphics_advanced_settings_qa.gd
XDG_DATA_HOME=/tmp/graphics-render-data XDG_CONFIG_HOME=/tmp/graphics-render-config \
 godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script tests/graphics_renderer_effects_qa.gd
# Repeat renderer probe with --rendering-method forward_plus --rendering-driver vulkan on actual Vulkan-capable system.
mkdir -p /tmp/graphics-shots
GRAPHICS_SHOT_DIR=/tmp/graphics-shots XDG_DATA_HOME=/tmp/graphics-preview-data \
 godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script tests/graphics_menu_preview_local.gd
```

Rerun existing graphics_selection_qa.gd, graphics_resolution_aa_qa.gd,
title_controller_input_qa.gd and pause_adventure_qa.gd. Actual Android,
Windows GPU, Steam Deck and device performance remain separate.
