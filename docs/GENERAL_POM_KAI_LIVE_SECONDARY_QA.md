# General Pom-Kai: fitted live cape and armor follow-through
**Scope:** authentic 67-joint General source, ordinary idle/walk/run/hit only. Attack keeps the committed heavy planted Queen-cloth bake; buried/claw-first emerge and defeated clips remain unchanged. No HP, strike timing, movement, collision, spawn, player or capture mechanic changes.

## Template and source
- Directly instantiates the repository's actual `queen_cape_cloth.gd` RefCounted positional-Verlet cloth implementation, including the 3×3 pinned collar, distance constraint solver and dorsal collision. No substitute cape, source geometry or original base-color edit.
- The attached native source cape has nine existing fitted controls. Three collar points remain pinned; six mid/hem control positions follow bounded physics. Actual source-fit data reconstructs the General body grid from 61,165 original body sample vertices and 1,623 actual weighted cape vertices. The existing Queen grid dimensions and three pose slots are reused; the actual General neutral fit is stored in all slots, while the independent dynamic source contact check compares current posed body with posed cape.
- Existing Belton damped spring pattern (92 stiffness/9 damping) gives mild independent armor plate, tail and plume counter-motion from actual body translation/acceleration. Metal plates are not elastic cloth. No new controls, no fake parts, no changes to source artwork or bind pose.
- Per actor state; ordinary role transitions retain momentum, while hidden, displaced/teleported or nonordinary actions reset. Bone pose edits only through a SkeletonModifier3D, with no source vertex writes or replicated gameplay state.

## Native and source quality gates
- Standalone Godot native actual source: 10/10. Idempotent attach, original 67 controls, actual automatic SkeletonModifier callback, actor-local cleanup, unchanged attack/emerge/defeated transforms. Measured live cape .0506m in idle and .108m in walk/run/hit, .1001 rad damped armor state. Tested movement profiles include 3.5m/s, above the General's current 2.3m/s pace, lateral turns and a decaying impact/recoil.
- 72 native actual complete weighted source pose samples compared with the unmodified clip pose. Maximum source edge length ratios idle 1.3793×, walk 1.5520×, run 1.5602×, hit 1.5831×. Zero new or total >1.6× severe edges, zero >1cm severe expansion, source ground contact delta exactly zero.
- Independent 24 native pose dynamic back/cape contact samples compare actual source skin, not just the generalized solver proxy. Zero sampled new crossings and zero worse penetrations.
- The initial .125m cape cap was rejected after complete source analysis found two 1.606×/1.612× edge excursions; the final .108m bound passes the sampled quality gates.
- Quality is measured on the sampled current animation/velocity envelope, not arbitrary impossible forced source poses or physical hardware performance. This adds runtime secondary motion, not a fully collision-simulated cloth mesh.

## Actual actor integration
The General-only actor hook is designed to leave Pom-Eye's separately authored source and physics, dimensional FX, blink and snow callbacks intact. See scoped actor regression and source audit scripts for reproducibility.

Final paired source: exact stable 23-control Pom-Eye with six-phase face clearance and actual Commander heavy source, fresh native import. General actual runtime actor 13/13 (pursuit .108m, emergence 1.5s, one accepted strike, native hit/life/defeat, species isolation and cleanup), Commander emergence 14/14, combined roles 15/15, blink cadence 12/12, dimensional FX 64/64 and actual FX actor 35/35. The shared actor patch changes exactly two lines: preload and attach inside the existing Commander-only branch. The actual prior actor source SHA ef74a68a89eb14fa2a81784aa5e3c273948cace2 becomes 050095ea9ff576595eb1748830866935734f918b. Native visual preview is a continuous rendered 180 actual frame silent sample of ordinary roles.
