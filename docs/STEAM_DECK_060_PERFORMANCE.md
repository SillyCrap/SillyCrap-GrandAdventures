# Steam Deck performance acceptance — 0.5.9.1

Owner report (2027-01-02): 0.5.9 is unplayable on Steam Deck, both sustained low FPS and long freezes. Owner subsequently approved official 0.5.9.1 for Windows, Android and Linux (both standard and Deck Lite).

## Confirmed source/package gap

The official Linux 0.5.9 PCK used the exact Full desktop profile (lite=false, plain=false, handheld=0). The same-source Linux mobile reference was independently tested for Android (lite=true, plain=true, handheld=1). Desktop native smoke 117/117 was not a physical Deck playtest. The original Deck detection constrained worker count and supersampling but left 100% rendering, high shadows, screen refraction, full weather and the Full world. Selecting Lightweight materials on the desktop package is not a compatible baked-geometry change and can cause ordinary full-world construction rather than certified streaming.

Native source/package artifact totals: Linux Full 341 MiB; Android portable Lite 273 MiB. These are serialized artifact sizes, NOT peak memory or measured FPS. Existing collision, save and LAN authority must remain unchanged.

## First source correction

Detect Steam Deck by Steam flag or actual Valve Jupiter/Galileo Linux DMI identity. Keep Full package admission compatible; default Deck rendering to 75% (43.75% fewer 3D pixels), FSR1 when supported, Medium two-split sun shadows, more aggressive native mesh LOD and no fluid refraction. Do not override previously saved explicit preferences. Remove duplicate title snow during gameplay and use the tested smaller per-camera haze budget without disabling GPU particles. Existing desktop and Android profiles remain independent.

Godot 4.8 native policy checks: 21/21 normal Linux and 21/21 SteamDeck=1, including actual native viewport/shadow/sky/title snow and CPU/GPU particle property checks; no physical Deck GPU performance result.

## Dedicated Linux Lite candidate

The new Linux (Deck Lite) export preset has the explicit `deck_native_stream` feature. It selects the native mobile-reference terrain/material budget while retaining Linux desktop texture formats and GPU weather support. The menu locks the baked terrain material profile to Lightweight; it does not silently rebuild a Full world when a saved desktop preference is present. Only exact native Linux Lite/Plain/1 compiled profiles are admitted, with the existing immutable payload and certificate checks unchanged. Ordinary Linux/Windows and Android package admission remain separate. Native source tests passed 94/94 per launch profile; a small real Linux export confirmed the actual compiled feature activates Lite and plain materials even with SteamDeck=0. This is not proof of the final exported game's package or Deck FPS.

Native writer: `LIGHT_WORLD=1 godot --headless --path . --script res://tools/land/prepare_shipped_cache.gd -- target=Linux physical_stream=1 handheld=1 ...`. Requires freshly bound exact Linux mobile reference and desktop import bytes. Version 0.5.9.1 and Android code 515 advance; publish only after all requested packages verify.

## Required before the next release

- Author a dedicated exact Linux Lite package from the same native mobile reference workflow, using desktop S3TC/BPTC imports and native Linux certificates. Never relabel Android artifacts, weaken integrity checks, or select lite/plain without a compatible baked pack.
- Verify the actual exported package reaches the certified partial-world path (no ordinary fallback), including fresh/Continue, collision and the tested LAN modes. Existing physical certificate admission must remain intact.
- Actual Deck: capture cold launch and warmed hut-to-Bog-through-mountain-pass, Lantern Town, and Jade routes at the native 1280x800 output; record steady FPS, 1% lows, worst frame, >100ms and >500ms stalls, CPU/GPU times, memory and stream decisions. Use the existing `-- --hitch-profile --hitch-viewport-times` diagnostic and Steam/MangoHud telemetry. Compare the released Full package and candidate at the same settings, then change renderer/graphics independently. A headless route does not measure real Deck performance.
- Target stable 30 FPS with meaningful headroom, no near-second freezes, no obvious terrain pop-in, and no regression on Windows/Linux Desktop/Android. Do not publish solely on structural checks.

References: [Valve Deck specifications](https://www.steamdeck.com/en/tech), [Godot 4.8 resolution scaling](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html), [Linux DMI Steam Deck hardware matching](https://github.com/torvalds/linux/blob/master/drivers/gpu/drm/drm_panel_orientation_quirks.c).
