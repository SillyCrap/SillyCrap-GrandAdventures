# Dec 26: less rapid sun motion and fewer lighting state submissions

Jeff reported the sun moving too quickly and suspected excessive shadow work. The original DayCycle took 420 real gameplay seconds (7 min) for the midnight-sun orbit and submitted sun direction, sky shader, global cloud/weather and environment updates every rendered frame.

- Orbit length is 1,200 active game seconds (20 min). Game time for quests, shops, transport and other independent systems is untouched; the dawn title/narrator and dawn-sensitive effects still follow the same solar phase. Pause/title still do not advance this cycle.
- Normal DayCycle processing advances phase continuously each frame, but submits shared sun/sky/environment state at most every 0.1s. Direct phase advances still apply immediately. Weather light, cloud and ambient transitions preserve their previous real-time easing (60-Hz reference alpha compounded for elapsed seconds). Sun height, color/temperature, window dusk, shadow enabling, shadow distance/pancake and other existing quality controls are untouched.
- Directional shadows in Godot can still render as the scene/camera/objects move. No global directional-shadow cache or measured device FPS increase is claimed.

## Native verification

Actual source scenes/main.tscn two-seat mobile-budget gameplay entry; new regression tests/day_cycle_performance_qa.gd exit 0, 13/13. Over ten simulated gameplay seconds at 60 rendered frames/s, direct-update baseline (same new cycle speed, every frame) produced 600 directional state changes and bounded cadence 100. At 30 frames/s there were 100; 144 frames/s had 96. All three rates advanced the same logical phase within 1e-6. Maximum sampled angular delta 0.02635° at 30/60 FPS and 0.02745° at 144 FPS compared with ~0.03° azimuth per nominal 0.1-second tick. Sun disk and actual sun agree; continuous direction across orbit wrap, original +0.45° low sun, matched shared sky for both seats, one day announcement, original shadow quality/range, and frequency-invariant easing all verified.

Headless script benchmark only (includes vector read/angle check, not actual rendering): 5,326 µs total for direct per-frame updating vs 1,445 µs bounded at 60 FPS across ten simulated seconds. This is not device or actual shadow-map performance.

Existing daylight-grade and window-room QA passed. Isolated dusk-spill runner passed with the current production low-sun value of +0.45° (the unchanged legacy test's +3° assertion already disagrees with the original day cycle). Existing minor ObjectDB cleanup warnings occurred but no new script errors; both main and focused runs returned success. Real device FPS and perceived smoothness still need playtest.
