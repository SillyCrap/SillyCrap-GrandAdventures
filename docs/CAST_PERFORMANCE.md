# Ralph, the Boxing Bear and the snow fighters

This pass applies to the ordinary Ralph, the ordinary Bear at checkpoints, Pom-Eye and General Pom-Kai. Belton is the bull. The alternate Tarot models and capture actors keep their own rigs. Keep the original source scenes, skeletons, textures, accessories and animation libraries in the project. The fitted skins and coats are derived resources.

## How the movement works

- Ralph has a lined pocket, an independently weighted right sleeve and a closed hand built from his own other palm. The free hand comes out on some walks and on runs. The left finger curls at rest and opens during his approach. The regular NPC uses the existing giggle recording. Moored Ralph and Drifting Ralph roll onto their shoulders while floating. The rope samples the final toe pose and smoke follows the end of the roll. Other floaters keep the original action.
- The Bear has revised deformation at the chin, arms and feet. An additive modifier accents the existing right jab and left hook at 0.21 seconds of clip time. His guard, shuffle, four-legged run, stagger and landing use the original source library. The checkpoint win bands still control the corruption masks.
- Pom-Eye covers the eye with its paws. The General guards with his free hand, leaving the staff chain alone. A dodge or survived hit primes one response for 2.75 seconds against that attacker. A normal committed attack spends the response. Attack ownership, reach, damage and hit checks remain with the encounter controller. A dodge must finish inside the surveyed road. Ordinary combat can still continue on the wider shoulder.
- The host uses the existing phase at index 9 of the 14-field snow actor row for slip, guard and counter. These are visual cues. Joint-mounted ribbons use shared mesh frames and separate intensity per actor. No new network event or damage source is required.

## Material motion

The robe and towel have two relative blend shapes for sway and lift. The Bear, Pom-Eye and General have 530, 590 and 305 small fur locks respectively. Each lock inherits the underlying skin influences. Its first two vertices stay pinned. The tips bristle, trail and bend sideways. The baker skips attachment points that move farther than the root inset under corrective morphs.

The skeleton modifier reads the character's velocity, chest movement, turns, animation and world wind. Each character integrates damped springs with substeps no longer than 1/120 second and applies the resulting weights to its own mesh instances. Large position jumps, long stalls and hiding reset the springs. Cloth uses a bounded outward flare. This is secondary motion without cloth self-collision or rigid-body collision. Shared mesh resources have no per-player simulation state.

Fur has a reduced index buffer for distance, casts no extra shadows and is culled at 25 m on desktop or 13 m in the light profile. The base skin stays visible. No mesh generation or texture sampling runs per frame.

## Rebuild the resources

Use a clean working copy with the original assets, Blender 4.3.2 and Godot 4.8. Run from the project root. Players and normal exports only need the committed resources. The following steps are for a deliberate rebake.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blender/fit_cast_bodies.py -- fitted_tmp
godot --headless --editor --import
godot --headless -s tools/rig/bake_battle_coats.gd -- --write
```

The Blender pass checks both source hashes before using the scan-specific seam indices. New source geometry requires refitting those seams. The Godot baker checks bind names and rest transforms before remapping the fitted surface. Only the five generated resources in `assets/models/folk/coat/` belong in version control. Keep the temporary GLBs and their import sidecars out of builds and commits. Remove that temporary directory after baking. Leave the source GLBs unchanged.

## Regression tests

Run in an imported project. The focused stage exercises actual meshes, skeletons, action timing, spring response at 30/60/120 Hz, independent actors, the moored frog, staff clearance and replicated cues. The pack fixture uses the real player controller on a flat road.

```sh
godot --headless --fixed-fps 60 -s tests/cast_performance_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/cast_performance_qa.gd
godot --headless --fixed-fps 60 -s tests/ralph_contact_seams_qa.gd
godot --headless --fixed-fps 60 -s tests/ralph_sole_qa.gd
godot --headless --fixed-fps 60 -s tests/frog_dog_gait_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd -- ralph carl gomez
godot --headless --fixed-fps 60 -s tests/bear_boxing_motion_qa.gd -- res://assets/models/folk/bear.glb
godot --headless --fixed-fps 60 -s tests/checkpoint_bear_corruption_qa.gd
godot --headless --fixed-fps 60 -s tests/snow_enemy_evasion_qa.gd
SNOW_ROSTER_MODEL=ralph godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
```

For device review, watch the pocket in a side view, the inverted float from the waterline, both passing gloves, and the staff in a split-screen fight. Confirm near and far fur transitions and frame pacing on the target renderer. Headless runs do not measure GPU cost.
