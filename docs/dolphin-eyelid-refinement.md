# Dolphin eyelid refinement

The passenger Seraphic and both ambient dolphin forms already use `scripts/props/dolphin_expression.gd`. Their original skin, body geometry, textures, motion clips, and production role scripts remain unchanged. This is an eye-surface-only refinement, not a route, collision, gameplay, or source-model change.

The old overlay sampled `VERTEX` after the skinned GPU vertex path had moved it; consequently the painted-eye mask wandered during the wing cycle. The existing duplicate eye triangles now carry immutable source-space eye coordinates in UV2 and left/right metadata in vertex color, retaining the same original bone weights and skin. A slightly enlarged mask and a softly feathered alpha-only blend cover the painted pupil at closure without repainting the original eye. The overlay draws no depth or shadows, and FacePose retains its normal hidden-open threshold, individual phase, cadence and timed behavior.

## Native verification

- Exact source asset Git blobs: Seraphic `382738523d03b1f9bffece67bdc54a6a9de6d7de`; Angelwing `6297686f6d61321e65402d213d878ea30bf36077`.
- Godot 4.8 native GL compatibility, matching frozen fly phases 0%, 35%, 70%, both sides, both models. 12 open-eye full frames are pixel exact. All differences at half/full/reopening phases are restricted to the eye ROIs. 12 full-closure cases: 322 dark pixels in old eye ROIs versus 4 in refined eye ROIs at 848×720. This is a local visual metric, not a texture-resolution or geometry improvement.
- Live modifier plus looping actual `fly` clip at 0.4× passenger wait rate, fixed 60 fps: each source has the exact former cadence (27 open, eight half, four closed frames in the 45-frame sample; reopens). Side crops visually confirm softer edges and less black pupil leak.
- The existing passenger and ambient source/role entry points were checked against current main. The full assembled world, actual physical device, Forward+/mobile sorting behavior and multi-camera visual behavior are not covered by this isolated native comparison. The existing anatomy and ferry circuit tests should remain part of full-world QA.

Supplementary native regression passed 142 checks, including each original flight-bone rotation at four phases, source array/material equality, source-space UV2 and left/right correctness, and each timed visibility sample. Run:
```sh
godot --headless --path . --script tests/dolphin_blink_qa.gd
```
