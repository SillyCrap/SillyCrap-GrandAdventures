# Dec 26 — 40-minute daylight-biased midnight sun

Owner wants the sun to linger around its peak, then move a little quicker during sunset/rise instead of spending half the cycle in darker environments.

The actual DayCycle now advances a continuous elapsed solar clock over 2,400 active seconds (40 minutes), mapped to the authored solar phase by a smooth monotonic sinusoidal warp. The coefficient is chosen so that the existing dusk-grade threshold (sun elevation 14 degrees) is crossed at elapsed phase .375 and .625. The sun therefore spends exactly 30 minutes at/above 14 degrees and ten minutes below it (combined sunset and sunrise). More pronounced golden dusk (dusk > .5) occupies about 6 minutes 38 seconds. Window/lantern warmth can begin slightly earlier at the existing authored 19-degree spill onset; the full daylight grade stays until 14 degrees. Weather still varies independently.

The phase rate is continuously differentiable, with the slowest positive speed near the peak and faster motion near the lowest sun. At 10 Hz the maximum azimuth step is approximately .026 degrees. Shared sun/sky/environment update cadence remains bounded to 10 Hz and weather smoothing remains normalized to elapsed seconds. Direct authored solar-phase edits/advances retain their prior semantics; gameplay uses the elapsed warp. Day announcement tracks crossings exactly once, including an elapsed step that crosses both low sun and dawn. Time is not advanced while on title; independent quest, restock, transport and other simulation clocks are unchanged. Existing +.45 degree minimum sun, shadow range/enabling/pancake, colors, authored weather and dusk grading preserved.

## Native source verification

Actual scenes/main.tscn mobile-budget two-seat adventure, tests/day_cycle_performance_qa.gd, **22/22 passed, exit 0**:
- Midpoint samples across every second of full runtime elapsed orbit: 1,800 bright / 600 dusk / 398 stronger dusk seconds; phase wraps correctly and dawn announcement once.
- Peak actual sampled direction step .003412 degrees, low-sun .025687 degrees (7.5x faster), no angle jump at orbit wrap, max bounded by original quality goal. Smooth monotonic warp and inverse verified against 1,000 samples.
- Identical phase progression at simulated 30, 60 and 144 FPS; 100 / 100 / 96 directional state updates in ten seconds, versus 600 with immediate every-frame code. Both views share sky and actual sun direction, shadows unchanged; existing daylight-grade test passes.
- Headless script-state measurement with angular reads: 7,295 microseconds direct/every-frame and 1,210 microseconds bounded at 60 FPS for ten simulated seconds. This is not actual GPU shadow-map time or device FPS. Godot can still redraw directional shadows when cameras or movers change. Device perception and performance remain unverified.
