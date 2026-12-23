# Walter regular and playable — articulated beak, web toes and flipper tips

The two source files have the same 17,241-vertex stylized bird but different
existing play/NPC details. Both formerly shared a 16-joint hierarchy.
The playable already had its fitted contact soles and unique grounded
waddle, belly-flop and continuous rapid second-jump flutter. This pass
preserves every source vertex, normal, UV, index, embedded texture and
all ten original animation payloads exactly, along with the first 16
binds. The previous exact source assets remain in Git history.

Eight additional weighted joints are anatomically placed on the actual scan:
a lower-bill hinge, tongue, two independent flipper tips, two web-toe fan
hinges and the two scarf-tail joints. The upper skull/goggles no longer
borrow inappropriate near-flipper skin weights, and the red scarf's trailing
end is not counted as a flipper. The web toes retain their original parent's
motion and planted neutral surface; the new controls can flex subtly.

Walter-only `FacePose` now attaches `WalterBeakMotion` instead of the legacy
generic mouth mesh shape when these new controls exist. Idle birds close
their actual bill and tuck their tongue inside; speech and signature
flight/action open their original comic face smoothly. The retraction
uses the rotated jaw's local frame — a naive backward translation left a
tongue fragment visible through the chin. Both variants' native closed
front/side poses were visually checked until no dangling fragment remained.
Other animals' facial systems are unchanged, and Walter's collision,
movement, physics, existing player flight and NPC roles are preserved.
The existing local waddle/flight modifiers use restrained new tip/toe flex.

Rebuild each from its exact previous source:
```
python tools/rig/augment_walter.py ORIGINAL_WALTER.glb AUGMENTED_WALTER.glb
```
Use the corresponding regular or playable original as input; do not copy
the regular scan over the independently fitted playable feet.

Native Godot 4.8 checks:
- Both native imports: 24 real joints and all original fly/walk/run/special
  clips retained; sixteen front/side rest, clean closed-beak, additive tip
  flex and flap inspection views.
- Actual two playable Pet seats and the named regular Walter NPC: 8/8
  role/skin/motion assertions, independent idle closure, speech opening
  only the speaking owner, return to closed, and actual NPC speech.
- The existing scoped grounded-flipper test passed: shoulder .290,
  tip .269, eight alternating movements. Existing scoped loose-foot
  flight passed: 6.38 cycles, 13 left/right alternations.
- Existing weighted-web test passed its original contact and movement
  thresholds: .01454 contact area, 108 contact vertices, toe z .14047,
  independent wing/body separation .266/.210, 75 weighted flight samples,
  14 foot alternations, 8.217 cycles and 4.367m climb. The test membership
  includes the new descendant toe/flipper joints and excludes independently
  weighted scarf cloth from the torso silhouette; numerical gates unchanged.

```
godot --headless --path . --fixed-fps 60 --script res://tests/walter_beak_articulation_qa.gd
godot --headless --path . --fixed-fps 60 --script res://tests/walter_weighted_web_qa.gd
godot --headless --path . --fixed-fps 60 --script res://tests/walter_ground_flippers_qa.gd
godot --headless --path . --fixed-fps 60 --script res://tests/walter_rebuilt_flight_qa.gd
```

No full-world Main load in this pass: standalone real Pet/Npc fixtures
were used to avoid concurrent memory exhaustion. No release.

Final recheck: `walter_rescue_flock_qa` passed 10/10 against both updated 24-joint sources, including all three live cargo contacts and the existing distant 13-joint proxy.
