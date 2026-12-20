# Public Chasm Settlements

[Chasm Settlements concept](https://drive.google.com/file/d/1Pty1jWuOni1X3yBWJoqca1XFiTo9bG1D/view?usp=drivesdk) · `assets/concept_atlas/chasm_settlements.jpg`

Leave Ice Canyon and turn left just beyond the arch. The striped counter marks the south approach. A timber incline leads to a suspended span, a walk-through survey room inside the stone needle and a second span down toward the north kiln. The bell marks the high line. The lower rope still runs between the two walk-in survey lodges. The public settlement stays separate from the secret Golden Honey Chasm.

The concept places a tower in the middle of the gorge. The playable version shifts it west to x = −3.42 m, between the original rope at −7 and Larry’s straight glide at 0. The reward pillar at +8 stays detached. The two inclines rise 4.2 m above the snow. Their guard collision follows each slope and sag. There is no jump, warp, or new floor across the flight lanes.

The upper bell, nest boxes, counter and kiln are scenery. The survey room and two original lodges are open. The snowy canyon keeps its existing climate. The concept's garden terraces, working forge and residents still need a pass.

## Recheck in Godot 4.8

Use an isolated test profile. The gameplay harness resets its test save.

```sh
godot --headless --fixed-fps 60 --script tests/public_chasm_landmark_qa.gd
godot --headless --fixed-fps 60 --script tests/run_tests.gd -- test_stiffles_cant_cross_the_chasm test_larry_glides_across_the_chasm test_the_rope_bridge_over_the_chasm_and_the_pillar_treat test_falling_off_goes_back_to_the_campfire
godot --headless --fixed-fps 60 --script tests/checkpoint_coverage_qa.gd -- --walk
```

For matched frames, look from (12.25, 16.75, −117.2) toward (−4, 11.9, −118.5) at 68° and from (−1, 10.58, −98.6) toward (−4.9, 11.4, −118.5) at 62°. Also inspect the sightline from inside the tower and both bridge returns. Check camera clipping and frame times on real hardware separately.
