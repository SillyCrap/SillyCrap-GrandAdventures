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
- FSR 1: spatial filter on Forward+ below 100%. FSR 2.2 is now the actual native temporal option on Forward+ at or below 100%; at 100% it performs native-resolution temporal AA. Above 100% or on unsupported renderers use bilinear. See [upscaler implementation and vendor-engine research](graphics-fsr2-and-vendor-path.md).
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

Final focused native regression: **9/9 passed**, headless and graphical,
using exact candidate settings/graphics functions and original fieldbook
theme in a scoped fixture (root + two local viewports, unrelated world
services stubbed). This verifies independent advanced selection, native
P2 8× anisotropy input, synchronous cross-seat label refresh, preserved
controller focus, actual engine properties on all three viewports,
independent slider marks, D-pad slider/value change and settings.cfg
round-trip. Audio row sync was added after this 9-check run; see the final
candidate summary for its extra scoped assertion. This is not a final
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


### Final verified retest — Dec 23 08:10 CST
After the cloud reset, recovered the exact candidate's settings/graphics/menu/host functions in a native Godot scoped fixture and restored the exact original fieldbook script, fonts, timber and shader. Final **11/11 headless and 11/11 rendered OpenGL Compatibility**. This directly reproduces the previously failing immediate P2→P1 graphics-label assertion (before any frame, without moving either selection), actual root and two viewport properties, owned D-pad selection/adjustment, highlighted row, actual settings.cfg roundtrip, and added same-key device-wide audio slider synchronization using no-signal value changes (other camera and both focus selections unchanged). Both open menus now show the same edited audio value. Actual native final rendered screenshots visually reviewed (single settings, advanced settings, independent split settings). Prior full Main fixture 35/36 before final synchronization patch; restored final scoped checks cover that failure, but complete current mountain/5-seat rerun and physical Windows/Steam Deck/Android + Forward+ GPU remain pending. This is not a device performance claim or release.

Reproducible scoped fixture from `tools/qa/graphics_retest_scope/`: copy to a scratch checkout, remove its `.gdignore`, and copy `assets/ui/roster_cards/Caveat_700Bold.ttf` and `assets/textures/painted/timber.png` from game repo preserving paths; use fresh XDG_DATA_HOME and XDG_CONFIG_HOME. Run `godot --headless --editor --import --path . --quit` then `godot --headless --fixed-fps 60 --path . --script test_final_scope.gd`; graphical mode captures exact test UI to `shots/` (minimal host, not full mountain). This extracted fixture is test evidence for this revision, not a second production menu implementation. Future edits should re-extract from their current scripts rather than accidentally testing stale functions.


### Location-responsive fieldbook trim — owner 23 Dec 08:17–08:19 CST
The owner requested a fun frost look, then slight regional variation. Four distinct decorative-only finishes: snow/unknown/title frost (ice fronds, slow flakes), Honey Bog/Bee Cave/known honey region amber drops, Jadeite Mine and lower works crystalline green, Rider–Waite violet fractured accents. Cached immutable original frame textures and localized non-input shader particles keep the original wood/jade journal, hand-drawn headings and gold controller slider highlight. Original layout, margins and shared graphics/audio logic unchanged. The actual discovered per-seat exploration marker plus read-only authored interior checks selects finish from that player's real grounded position; no new discovery, labels, hidden-location signal before discovery, save or HUD changes. Independent seat updates, title/unknown/bubble safe frost fallback. 18/18 native classifier checks against actual extracted authored predicates (known/unknown estate, altitude, bog/cave/royal walkway/mine, separate markers and invalid position; no state mutation); 18/18 headless and 18/18 graphical Godot Compatibility scope checks, including prior 11 graphics/controller tests + seven location/seat/focus tests. Native rendered split honey/jade and honey/violet plus snowy settings reviewed. Real full latest mountain, physical devices and Forward+ renderer still separate. Repro: `tests/fieldbook_location_theme_qa.gd`, `tools/qa/make_fieldbook_location_scope.py` applying to prior standalone fixture with exact current world predicate sources. No release.

## Single-card fieldbook turn (2026-12-23)
The actual pause shell now turns from front to reverse in 0.18 seconds; the active page swaps at the centered edge-on midpoint. Back reverses direction. A single card is drawn, with no overlapping page or fading. Pointer/controller repeat is guarded; independent seat focus and local region finishes remain. Scoped native fixture: 33/33 headless and 33/33 GL, including actual Joy A/B mapping, rapid selects, touch, resize, independent seats and title settings. The full-world regression scripts now wait for the animation; full current-world execution remains pending.

## Living fieldbook finish (Dec 23)
A visible framed pause/roster card gets a passive Node2D decorative layer: slow traveling rail glints, tiny breathing corner gleams, short independent focus response. It has no layout or input surface, with a restrained regional shader shimmer and motion. Hidden panels stop processing, no extra duplicate layer at the turn. Existing text/selected controls remain highest contrast. Native scoped 13/13 headless and GL; previous 33/33 graphics/turn and 19/19 Extras headless regressions and integrated Tarot 13/13 pass. Actual pixel comparison confirmed rail motion and zero sampled text-center flicker. See scoped generator `tools/qa/make_fieldbook_life_scope.py`; full-world and physical-device certification remains separate. No release.

## High-standard fieldbook finishing pass (Dec 23)
Refined carved-walnut lacquer, recessed gold/jade joinery and etched corner ornaments, matte tactile slate plaques, clearer primary treatment, crisp white hover/pressed/focus text and a calmer surface. Preserved 224/64px source rasters and 55/16px nine-slice margins, all content minimums, regional identity and existing animation. Full-size seats receive a modest 96px vertical allowance instead of 82; compact split seats keep prior fit. Native 15/15 material/5-seat fit tests, 33/33 original scope, 19/19 Extras, 13/13 FrameLife, actual current inventory 13/13 headless + GL. Repro `tools/qa/make_fieldbook_quality_scope.py`; no physical-device or complete-world performance certification, no release.

## Subtle moving background glow (Dec 23)
The owner's requested slight glowing swirl is a broad feathered, slow radius-dependent curved color veil behind the existing compass/contour projection, using current regional rim hues. Alpha is exactly the previous value; hero projection, controls and layout unchanged. No new setting or screen sampling. Native GL 14/14 (mean additional max channel 1.72–2.08/255, peak 6–8; temporal 1.37–1.64/255 over 2.5s), scoped graphics/Extras/FrameLife 33/19/13 pass. Repro `tools/qa/make_fieldbook_swirl_scope.py`. No release.

Owner follow-up: initial slight glow was too faint to see. Two visible, soft regional curling ribbons now counter-rotate in exposed side flanks; the center stays quiet under the card. GL 14/14, actual exposed mean +7.33–9.29/255 / peak +19–24, alpha exact previous, hero unchanged, prior 33+19+13 graphics/Extras/FrameLife green. Durable `tools/qa/make_fieldbook_visible_swirl_scope.py`; no full-world/device performance certification or release.
