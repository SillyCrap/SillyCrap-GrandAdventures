# Cast performance and material motion

## Ralph, the Boxing Bear and the snow fighters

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

## Ordinary Gomez and Belton

The player and town rigs share fitted surfaces, materials and skeleton bindings. Each instance has its own pose, cloth and fur state. The player measures the original body for centering and collision before dressing it. Only the matching ordinary NPC role installs these surfaces. Selecting a Tarot, an enemy, or the mountain Bear does not select Belton.

Gomez shivers, rubs his paws and reaches for the fire during his existing barrel routine. Moving away releases the gesture. His lope, Sled Spin and Switchback have separate head, wrist, ear and tail accents. Belton keeps his square stance, feints with both cuffs forward and winds up the playable Rising Cross. His rescue jab skips that windup. Gloves still require the power-up. The guard is visual. No new damage, immunity window, controls, network messages or unlocks are introduced.

Both print sources had pinched connections and an extra triangular flap. The Blender pass repairs the shell in position space, retains UV splits, subdivides long bend strips and assigns identical weights at UV seams. The fitted bodies retain all 27 wolf joints and 26 bull joints. Belton uses four influences per point fitted against the original actions. Gomez keeps eight where the moving coat, arms and tail overlap. Both coats have two reduced detail levels and a shorter draw range in the light world.

Belton's existing jiggle bone has a new weighted core under the actual pelvis attachment. The bounded pendulum uses local gravity, motion of the hips and lead arm, and a landing impulse. It swings farther fore and aft than sideways. The belt, hooves and tail have separate influences. Teleports and hidden actors reset the simulation. This is a cosmetic constraint with angular stops, without per-triangle collisions.

Run from the project root with the same Blender and Godot versions as above. The two flags below select just this pair. Keep the intermediate GLBs local.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blender/fit_cast_bodies.py -- fitted_tmp --travellers
godot --headless --editor --import
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --travellers
godot --headless --fixed-fps 60 -s tests/traveller_motion_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/traveller_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd -- gomez belton
godot --headless --fixed-fps 60 -s tests/frog_dog_gait_qa.gd
```

Check a side view of the crossing cuff and nose ring, a rear view on a sudden stop and landing, and the paw spacing at the fire. The automated checks cover the imported shell, bindings, spring limits, independent seats, rest suspension, clip timing and collision dimensions. They run in isolated scenes.

## Ordinary Granny Ram

The town and player rigs keep the same 25 controls, proportions, paint and three separate prop meshes. The fitted body removes the two fins, repairs the pinches under the hood and gives coincident UV seams matching weights. The coat closures now follow the waist instead of dragging across the body with the cane. The body goes from 7,380 to 7,302 triangles. The 275 short wool tufts add 825 triangles up close, with two cheaper distance levels and the existing platform cutoff. The quilted hem has two independent deformation modes.

The NPC listens when her existing chime event fires. Wind and hook acceleration swing the hanging section while its knot stays in the hand. Only the local visual simulation reads the ring count. It never emits sound or changes the shop, quest, attack, dodge or network state. The head and ears anticipate the cane sweep and rebound at contact. The glasses trail the nose bridge. The elbow corrects the fidget and right pivot when the tip dips below the rig's floor. This uses the actual cane rim and keeps the hand on the grip. It does not solve contact against arbitrary terrain.

Rebuild only Granny from the project root with the same versions as above. Keep the intermediate GLB local.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blender/fit_cast_bodies.py -- fitted_tmp --granny
godot --headless --editor --import
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --granny
godot --headless --fixed-fps 60 -s tests/granny_motion_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/granny_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd
SNOW_ROSTER_MODEL=ram godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
```

For visual review, follow the cuff and front coat seams through the largest swings, then check the chime and cane from the side during a right pivot. Some stretch remains where the original print joins the sleeve and coat. Check contact on uneven terrain in gameplay.

## Chef Whiskers

The playable Chef and the primary kitchen cat use the fitted body. The original GLB, painted eyes, 29 controls, removable hat crown, glove mounts and authored foot tracks are preserved. Farm cats, pirate roles and the deferred jar-carrying alternate keep their own setup.

The Blender pass separates the right arm from the cheek and seals both sides of the shoulder and finger contacts. The original 1,067 arm triangles and their new lining move as a separate closed shell on the same skinned mesh. Both pupil inlays follow the head. The tongue follows the lower jaw. A relaxed elbow fold leaves room for the slap and for counter-swing opposite the planted paw. The idle pose still reaches toward the temple.

The waistcoat panels and 425 clusters of fur use the existing per-actor spring solver. The crown catches local wind, overshoots on braking and settles on the brim. The extra fur costs 1,275 triangles up close and uses two distance levels before cutoff. The primary surface gains 29 triangles overall for the repair. The fitted mesh and fur share the original skin and materials across seats, with separate animation state.

Rebuild just Chef with the versions listed above. Keep the temporary export local.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/blender/fit_cast_bodies.py -- fitted_tmp --chef
godot --headless --editor --import
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --chef
godot --headless --fixed-fps 60 -s tests/chef_motion_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/chef_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd
SNOW_ROSTER_MODEL=cat_frantic godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
```

Review the inside shoulder, vest and thigh from the side during a sprint and both pounces. Some stretching remains at the inner legs and back. The local contact test uses two actual player rigs and the game's existing Honey Slap. Multiplayer rules, hit timing, inventory and unlocks are unchanged.

## Super Slug

Hold jump to climb. The existing controller supplies the lift. While under power, the airborne Slug looks up on vertical takeoff, leads with his chest when travelling, rolls into turns and brings his boots back under him on release. The moving signature input still dodges in either direction. The stationary signature input lets him drink even in flight. The model eases upright for a sip without changing his trajectory. The upper arm, wrist and hand still use the fitted milk grip. The two glove mounts remain attached to the real hand bones.

The cape, tail, shin and hip meet in a single print. Twisting each side separately pulled the lower folds apart during a dodge. Ground banks now rock over sole and tail landmarks. In the air the pivot moves to the belt. The hem and tail lag through a bounded spring driven by wind, turns and changes in velocity. The body follows the player's actual direction and speed. Only the visual child moves relative to the controller. The original Mountain Snail, both source skins, ring clock, unlock and hit rules stay intact. Ground support uses the rig's local floor and does not probe uneven terrain.

Run in Godot 4.8 from an imported project. The first test uses two real player controllers on a flat floor, including hard landing recovery, and checks the ring actor after unloading and remounting the two forms.

```sh
godot --headless --fixed-fps 60 -s tests/super_slug_flight_qa.gd
LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/super_slug_flight_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd -- super_slug alf
godot --headless --fixed-fps 60 -s tests/original_slug_art_qa.gd
godot --headless --fixed-fps 60 -s tests/original_slug_gloves_qa.gd
godot --headless --fixed-fps 60 -s tests/super_slug_wrist_qa.gd
godot --headless --fixed-fps 60 -s tests/super_slug_waist_qa.gd
godot --headless --fixed-fps 60 -s tests/super_slug_shoulder_qa.gd
SNOW_ROSTER_MODEL=super_slug godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
```

Check the lower folds and the hand-to-bottle seam in a close rear and side view. The original mixed weights at the grip still stretch during the sip. Full island traversal, network presentation and hardware rendering need separate review.

## Alf and action effects

Alf's playable, street and farm models use the original 22 controls and painted maps. The loaded body has 7,946 triangles. The separate guitar pose swaps to a 6,854-triangle body, keeping the same skin, headband pose and 585 fleece tufts. Both surfaces now share the same joint weights at the tuft roots. The rebuild closes print defects in the right foreleg and the guitar opening. The source GLB and the original guitar-free resource stay intact.

The ears lead a sleepy double take. The tail and ears lag through turns, the hooves curl during swing, and the jaw responds to the existing voice driver. The hoof sweep has a windup and head snap. Each retreat looks back on its own side. When he rears up with his guitar upside down, the strumming cue drives the nod and the late ear flick. The existing hoof solver keeps the last word on the strings.

- Stand still and press X to play. Moving X still performs Parting Hoof. Each musical cue launches a colored note from the sound hole for the street musician and playable Alf. The first waits for the instrument to come out. Each actor reuses five slots, three on light settings. The notes face each viewport independently. Music, quest counts and calming rules stay unchanged.
- Hold jump as Super Slug. A short gold trail follows each cape hem for 0.21 seconds under power. Release jump to stop leaving trails. The crawling form has none.
- Chef Whiskers leaves a 0.12-second honey arc behind the fingertips during the contact portion of Honey Slap. Chef's farm and jar-carry models stay unchanged.

The trails use world positions and taper in three dimensions. Each actor owns its history, and only the unshaded paint is shared. Sample spacing limits work on high refresh displays. The strokes have no hitboxes and do not change combat timing. The isolated snow test now gives Alf a moving attack tap within hoof range and a chance to retreat during a windup. It keeps the same enemies, health, hits and no-respawn requirement.

From an imported checkout, rebuild only Alf with Blender 4.3 and Godot 4.8. Keep the staging folder local.

```sh
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --stage-alf
blender --background --factory-startup --python-exit-code 1 --python tools/blender/fit_cast_bodies.py -- fitted_tmp --alf
godot --headless --editor --import
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --alf
```

Run the following from the project root. The standalone snow fixture has no other authored roads, so the unrelated approaches can warn that no safe spawn window exists.

```sh
for role in alf_motion chef_motion super_slug_flight; do
    godot --headless --fixed-fps 60 -s tests/${role}_qa.gd
    LIGHT_WORLD=1 godot --headless --fixed-fps 60 -s tests/${role}_qa.gd
done
godot --headless --fixed-fps 60 -s tests/alf_articulation_qa.gd
godot --headless --fixed-fps 60 -s tests/alf_flank_role_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd -- super_slug alf
for model in alf cat_frantic super_slug; do
    SNOW_ROSTER_MODEL=$model godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
done
```

Review the instrument draw, color and depth against bright snow with both game renderers. Check distant NPC streaming, close rear camera views and simultaneous seats on hardware. Headless checks cover motion, placement and state changes. They cannot verify final shading or live network presentation.

## Eating and Spicy Jui Jui · Dec 29, 2026

A plain berry goes into the pouch. When a character actually eats, FacePose catches the fruit, chews with alternating cheek movement and swallows. The 13 playable rigs have individual timings and mouth, eye and steam positions in `scripts/visual/jui_acting.gd`. Cheeks uses the existing lower bill blend shape, Walter uses his articulated beak, and Super Slug's tears follow the eye stalks. The fruit prop is collision-free.

Spicy is one of four equally weighted outcomes inside the existing 30% wild power roll in offline play. The orange shimmer marks it. Aim with the usual camera when the ring appears, 0.73 seconds after the bite starts. Press X to spit early or wait 1.70 seconds for the automatic shot. The hips dip and the feet patter in place, with diagonal pairs on four-legged rigs. Jump and flight remain available. The seed travels up to 28 metres from the animated mouth, with a narrow swept sphere and no target selection. A wall, a miss or a raised frontal guard can stop the hit. Only ordinary Pom-Eye and General Pom-Kai actors in their own active road or dungeon encounters accept contacts. Boss and Tarot rules stay separate.

Wild Spicy fruit never adds a charge. The Doc route supports saving and equipping the kind after delivery of an approved tool and conversion of ten ordinary berries. No such tool has been assigned yet. LAN sessions keep the original wild powers until the host has an authenticated camera aim for each guest. A blocked use leaves the pickup or charge intact.

Run `godot --headless --fixed-fps 60 -s tests/spicy_jui_qa.gd` and repeat with `LIGHT_WORLD=1`. The test measures actual ankle or hoof lift in the final skeleton pose, checks two simultaneous local views, and fires at live collision bodies with controlled positions. The elevated target is an ordinary Pom-Eye held above the floor. The recipe mapping exists only inside the test.

Stiffles and Larry now load fitted skin meshes with independent cheek shapes. Their original neutral vertices, UVs, material slots, jaw joints, props, colliders and detail levels are preserved. The new coats have 708 and 786 skinned tufts respectively, with two distance reductions. A spring drives bristling through the heat reaction and releases on cancellation. All 26 eye patches follow the weights of their own curved eye surfaces. The effect fades per actor. Ears, wings, hands, tails or stalks accent the bite and recoil according to the rig.

Run `godot --headless --fixed-fps 60 -s tests/jui_contact_qa.gd` to check the final weighted soles, cheek shapes, coat response and eye binding. The stationary shuffle test uses a flat floor and a fixed view. It covers all 36 feet, including Granny Ram's weighted hooves and the separate surface on Casey's repaired foot. The support limits are 8 mm of vertical error at the sole and 3 mm of horizontal ankle drift. The guard fixture in `tests/cast_performance_qa.gd` now checks a real planted guard after recovery. A surviving hit primes the counter without raising a false block.

To regenerate from the original models in an imported Godot 4.8 project, run both commands in order.

```sh
godot --headless -s tools/rig/bake_battle_coats.gd -- --write --heroes
godot --headless -s tools/rig/bake_jui_eyes.gd -- --write
```

Headless tests cover rig motion and gameplay in isolated scenes. Review the final lighting, fur and eye materials in both game renderers on hardware, including split-screen views.

## Casey, Walter and Cheeks · Dec 29, 2026

- **Casey** catches his chin skid with one front hoof and then the other. The leading hoof alternates. Releasing sprint on level ground carries the catch through to idle while the bottle reels in and the hat floats back down. A jump, a cast or lost footing releases the leg pose. The playable animation library supplies missing rest keys for the rebuilt gait joints so a last running sample cannot leave a hoof twisted at idle. The original town model keeps its own clips.
- **Walter** leans into powered turns. The scarf trails the turn and the flipper tips flex with the stroke while the feet keep kicking independently. A dry belly flop scatters blue and white feathers at the landing point.
- **Cheeks** carries his hop angle into the catch, fans his toes and banks after the rebound. Baby Cheeks leaves a gold and cream feather spray at the cap. When Cheeks lands at speed, the chest and air horns absorb the impact while his feet keep running. A stationary landing still crouches.

The tests use actual playable rigs in an isolated Godot 4.8 scene. Run the following in an imported project.

```sh
godot --headless --fixed-fps 60 -s tests/roster_follow_through_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd -- casey walter cheeks
godot --headless --fixed-fps 60 -s tests/jui_contact_qa.gd -- casey walter cheeks
godot --headless --fixed-fps 60 -s tests/spicy_jui_qa.gd -- casey walter cheeks
godot --headless --fixed-fps 60 -s tests/casey_square_walk_bends_qa.gd
```

The first four passed 52/52, 417/417, 56/56 and 54/54 in both default and `LIGHT_WORLD=1` headless runs. The first suite also passed at 30 and 120 fixed FPS. At 60 FPS the weighted front soles landed 83 ms apart for both a held sprint and a release. In the release sample the lowest forehoof vertex reached 5.3 mm below the test plane at most. The separate 96-pose walk bend check passed.

Check slopes and stairs, feather visibility over snow, camera angles and simultaneous players in the full game on physical devices. These tests cover local animation and input on a level floor. They do not establish rendering speed, network behavior or device acceptance.

## Casey · Dec 30, 2026

Casey leads a reversal with his neck and keeps stepping as speed crosses zero. The visible turn is limited to 12 radians per second. Facing, acceleration and collisions still come from Pet. Near a solid wall the forward probe starts the existing catch early and Casey turns his muzzle aside. The chin skid still needs broad, nearly level support.

On a walk, each hoof uses its own sample of the ground, the current clip phase and points on the weighted sole. A low horizontal probe locates the front of a step between rendered poses. The pelvis yields on the downhill side. The leg solve keeps link lengths and the original ankle orientation. A jump, cast, dodge or lost support releases the targets.

Run `godot --headless --fixed-fps 60 -s tests/casey_footing_qa.gd` in the imported project. The 29 checks also passed at 30 and 120 fixed FPS, and at 60 with `LIGHT_WORLD=1`. The 180° reversal used zero idle ticks. On the 6.3° ramp and 105 mm step, settled sole error stayed under 11 mm. No sampled moving sole crossed either test surface. The lip marker stayed over 93 mm from the wall. A second local Casey kept an independent pose.

These are isolated Godot 4.8 tests. Moving platforms opt out. Steeper or diagonal stairs, oblique wall approaches, the full campaign, split-screen rendering, LAN and physical devices still need review.
