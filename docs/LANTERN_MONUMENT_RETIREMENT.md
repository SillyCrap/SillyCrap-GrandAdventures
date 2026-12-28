# Lantern Town monument retirement (owner decision, December 28)
The owner reviewed native, current-project square and West Gate screenshots, then explicitly requested removal of the three legacy Gomez/Belton character monuments. Remove the three authored monument placements, plinths, plaques, statue-only collision shapes and private stone override, not the characters, models, shared stone materials, buildings or paths. Keep the `statues` array as an empty compatibility field. Retire the old duplicate terrace GuruStatue and its dedicated cylinder/plinth; the separate Goat Shrine's actual meditation model, lift, altar/offerings, worshipper anchor and story sanctuary remain intact in **this** change. The owner has separately chosen Frostbite Monastery for the later single meditation statue relocation; that relocation requires its own native placement, route and shrine-anchor verification and is not included here. Do not remove Medusa's petrified lore victims.
 
## Actual native validation
Official complete original archive commit `432a35a24a6514d5d5d1fb4e377682d5b92bebba`, Godot 4.8 Linux, isolated fresh user settings and unmodified original asset packs. Original source verified by Git blob; temporary candidate applied to copied/imported project only, all four changed files byte-restored afterward.
 
- Original real LanternPlace native scope 10/10; candidate 19/19. Both have 35 authored placement roots, 16 houses (including pagoda), 18 smashable pots, original snowman, sky lanterns and flock. All 2,051 **non-monument static collision shape** fingerprints are identical (`b2f2a131c5c4a997d57ec8ace2a580210389d0a4f1ddf2a2ec2dc42d08298d74`), as are original entity placement and pot transforms. Original six monument-only static shapes became zero; no old `OUR HERO` plaque or named roots remain.
- Native Godot Compatibility visual A/B: 4 matching camera positions, actual authored LowerSlopes bake + exact LanternLand seam + actual complete LanternPlace scene + current source lighting and normal desktop WorldBudget. Candidate is visibly open without all three monuments. No visibility or culling forced; these scoped images are not physical Android captures.
- Actual complete headless Main LIGHT_WORLD native fresh adventure: **10/10**, standard controlled seat, native town fully mounted, no monument trees and no duplicate terrace GuruStatue, exactly one original Guru model under the Goat Shrine, all original shrine offerings/lift, and unchanged Medusa story victims. All source tests exit 0 without script errors; no hardware/release claim. Full graphical Main is unavailable in this cloud machine because the software rasterizer exhausted RAM after world registration; native complete world checks are headless.
 
Historic monument-material review images and document remain historical evidence; the old isolated review builder/test template (which depends on the retired private helper) are no longer current runnable QA.
 
## Run native focused regressions
From the complete current project use a disposable XDG data folder, `LIGHT_WORLD=1`, native Godot 4.8:
 
```sh
godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/lantern_monument_retirement_qa.gd -- candidate tools/qa/lantern_monument_retirement_baseline.json
godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/monument_retirement_main_qa.gd -- --no-thread --startup-profile
```
 
The first regression compares exact original native scope fingerprints; if genuine unrelated terrain/props change later, review and deliberately regenerate the baseline rather than weaken the test. The shrine keeper assertion must be revised by the separately approved monastery relocation, not removed without replacement. 


**Superseding owner decision:** Sole original meditation Stiffles model subsequently relocated to the surveyed Frostbite Monastery shoulder. See [meditation relocation](GURU_MONASTERY_RELOCATION.md). The original 10/10 evidence above describes the preceding retirement-only commit; the current keeper assertion verifies Frostbite Monastery instead, with Goat Shrine original altar anchor, offerings, worshippers and lift retained.


Later owner correction: the sole authentic statue moved again to Monk Forest near Three Lantern City, not Frostbite Monastery. See [current meditation relocation](GURU_MONASTERY_RELOCATION.md). The Frostbite evidence remains historical. The separate Goat Shrine now lies across a secluded old bridge; see [remote ruin](GOAT_SHRINE_REMOTE_RUIN.md).
