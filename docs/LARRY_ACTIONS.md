# Larry's playable moves

Owner direction, Dec 26, 2026. This pass covers the ordinary playable llama. Keep Tarot and capture rigs separate. Carl is the next character in roster order.

| Input | Behavior |
| --- | --- |
| Hold Action on the ground | Larry sits on his rump, brings his back feet forward and alternates foreleg pulls. The existing low collision box, speed, snow groove, under-log test and knockdown remain authoritative. |
| Tap Action for less than 0.18 s or press during a jump | Steerable fart flight. All four hooves extend forward throughout the loop, with the rear pair lower and wider. Pull back to drop. |
| Action with gloves | A short right forehoof jab uses the existing glove hit, range and cooldown rules. The other three pads support Larry. His ungloved attacks are contact during scoot and flight. |
| Signature on the ground | Dodge toward the lateral stick input. Without lateral input he alternates sides. P1 uses C, P2 uses keypad 7, gamepads use RB and local touch uses Dodge. The step lasts 0.36 s with 0.82 s between starts. Normal terrain and walls apply. There are no invulnerability frames. |

## Rig and effects

The action set lives in a shared Godot animation library. Only Larry's private playable library replaces the imported scoot and leap. The three one-shots use the same native skeleton. Runtime gameplay selects and blends clips. The leg solver runs offline.

The original GLB has 33 animations with 2,904 samplers. The cleaner preserves them, the 32-joint bind, embedded images, UVs and triangle order. It removes unreferenced data, narrows safe indices, reconciles 555 split skin positions and feathers the tongue, haunches and tail. The eyes and matching brows move on separate planes. The scarf uses the live chest and neck during death, including replicated poses.

Ordinary death remains a 1.45 s physical collapse. Larry's hard-hit finish waits 0.96–1.12 s before the existing bubbles or regional effect. Shared cone and twist limits are converted from degrees to radians. After checkpoint admission Larry returns to normal height and idle with no residual flight bank or dodge.

The flight trail is one moving SmokePlume emitting into world space. Idle gas, mine bees, return smoke and the map scent use finite bursts. Existing smoke-type death effects use the same billow shader with their seeded trajectories. The separate wind launch keeps its pale tint. The smoke fixture sets the breeze at the chimney after the local shelter adjustment.

## Rebuild from the repository root

Use Godot 4.8 and Python with NumPy. The input below is the original model on the pre-cleanup branch. The cleaner refuses a different source digest.

```sh
work=$(mktemp -d)
git show 477707ac4c9f50e0b40c55c30e0cb945f1ae546a:assets/models/larry.glb > "$work/larry.glb"
python3 tools/rig/clean_larry.py "$work/larry.glb" "$work/clean.glb"
cmp "$work/clean.glb" assets/models/larry.glb
godot --headless --path . --import
godot --headless --path . -s tools/rig/author_larry_actions.gd
godot --headless --path . -s tools/rig/bake_hero_grooms.gd
```

The [shared coat rebuild](STIFFLES_RIG_AND_COAT.md) describes the optional image write and luminance pass. Keep the full original atlas resolution.

## Check before a release

```sh
for test in larry_actions_qa larry_shoulder_qa larry_scarf_qa larry_blink_qa death_ragdoll_qa smoke_qa hero_coat_qa basic_motion_qa
do
    godot --headless --path . --fixed-fps 60 -s "tests/$test.gd" || exit 1
done
```

The isolated fixtures use actual game scripts and physics. On hardware, verify the low log, steering, the plume from each seat, touch button spacing, the shoulder on glove extension and checkpoint recovery. Check a real network guest's scarf during a hard hit. Track Android startup and frame times separately.
