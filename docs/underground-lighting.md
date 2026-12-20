# Underground lighting profiles

## What to keep

The world already has separate camera environments in split-screen, and Bee Cave's rock is isolated from outdoor sun on its own light layer. Preserve those. Keep the real skylight, visible lamp fixtures, honey pools, weather, and exposure intact. Do not darken the shared world or overlay a dark rectangle on the screen.

## Reusable approach

1. Bind a named profile to the actual interior shape and blend it in through the doorway or passage. The same camera logic can serve caves, mine galleries, and later building interiors; each receives independently tuned settings. Never use a blanket elevation cut.
2. Keep a small legibility floor between light sources. Use short-range warm practicals with visible lamp or honey sources in Bee Cave. Once the mine move is settled, use cool jadeite, amber honey, and warm navigation lamps as distinct cues. Glowing materials mark sources; budget actual 3D lights only where they need to light surrounding rock or characters.
3. Test that dark recesses read as recesses while the tread, drop-offs, signs, and first bend stay readable. Keep the exterior camera unchanged when another seat enters. Compare at the same camera/exposure in Compatibility and Forward+, including looking back toward daylight. No new build or global replacement before that check.

## First test

The Bee Cave candidate lowers residual sky fill only after the skylight and deeper along the original passage. It changes no light nodes, post-processing passes, geometry, or collisions. Native split-screen logic test: deep chamber ambient energy 0.1093 → 0.0404; exterior 0.44 unchanged, skylight sample unchanged, temporary camera environment released on exit. This is an ambient-energy comparison, not a claim about displayed pixel brightness or mobile performance.

Reference: [Godot camera environment overrides](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html#camera3d-node-high-priority). The user-supplied [Godot Shaders library](https://godotshaders.com/shader-tag/lighting/) may be useful for optional fixture effects, not the core system. The [forum add-on](https://github.com/masonkieth/godot4-shader-lights) targets 2D and its rendered light does not respect walls; do not import it for this.
