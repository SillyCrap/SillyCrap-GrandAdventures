# Carl’s playable motion

Carl is the male cow. The llama kit only selects his controls. The resident keeps his own routine. His little blue bird and bouquet belong to the original model.

## What to look for

- The walk uses a four-beat footfall pattern. The faster gait pairs diagonals. The player scales clip speed with travel and model size. Returning to a shorter clip clears the extra leg tracks.
- On the first jump, each front pad stays level over available ground. Carl dips, flings his rear hooves up at slightly different times and lowers them early on a tap. At a ledge he can release the plant.
- During a double jump the hind legs extend, the spine curls, the forelegs tuck and the bird flaps clear. Carl opens for a rear-hoof catch, flexes his hocks and rolls back onto all four hooves. The bird bounces back into the nest. Shortening the jump also shortens the flip.
- Test a hard turn or a sudden stop. The ribbon, ear tag, bell, clapper, flowers and tail should settle at different rates. The cheek and bouquet use the jaw. The eyes look up during the flip and narrow on impact.

The player still controls jump impulses, steering, collisions and camera height. Each seat has a private pose and coat material and shares the imported meshes and gait clips. The resident gets facial and accessory movement without the playable jump. No Tarot or capture models are involved.

## Source and rebuild

The pre-fit source has 31 joints and nine embedded clips. The Blender pass adds four carpi or hocks, four fetlocks, two ears, two eyes and two bird wings. It closes the opened nest and bird seams, adds support around the legs, fits the skin weights and gives the tail 56 small tapered locks. All seven parts and the painted coat survive. See the [bovine gait reference](https://www.journalofdairyscience.org/article/S0022-0302%2813%2900228-2/fulltext) for the distinction between stifle, hock and fetlock.

The shipped asset is ready to import. For an authoring pass, work in a clean checkout with Blender 4.3 and Godot 4.8. Save the original outside the project. The Blender tool checks its digest and rejects identical input and output paths.

```sh
work=$(mktemp -d)
model=assets/models/folk/carl.glb
git show bb7ba44625f9ff88a87534c24b10b5133b549297:$model > "$work/original.glb"
godot --headless --editor --import
godot --headless -s tools/rig/bake_carl_gaits.gd
CARL_CAPTURE="$work/poses.json" godot --headless --fixed-fps 60 -s tests/carl_motion_qa.gd
blender -b --factory-startup --python-exit-code 1 -P tools/rig/clean_carl.py -- "$work/original.glb" "$work/fitted.glb" "$work/poses.json"
cp "$work/fitted.glb" "$model"
godot --headless --editor --import
godot --headless -s tools/rig/bake_hero_grooms.gd -- --carl-only --write
godot --headless --editor --import
```

For a new rest rig, first pass `--stage` in place of the pose filename to make an unfitted intermediate, then import that candidate and record the poses. The capture uses the live modifier stack. A new capture can vary with idle timing. Keep authoring files outside the export.

## Verification

Run these from the project root after import. Use a disposable local save for the Main scene test.

```sh
godot --headless --fixed-fps 60 -s tests/carl_contact_probe.gd
godot --headless --fixed-fps 60 -s tests/carl_motion_qa.gd
godot --headless --fixed-fps 60 -s tests/carl_jump_qa.gd
godot --headless --fixed-fps 60 -s tests/roster_moves_qa.gd
SNOW_ROSTER_MODEL=carl godot --headless --fixed-fps 60 -s tests/snow_enemy_playable_roster_qa.gd
```

The contact probe samples skinned sole vertices across 64 positions per gait. The 510-frame motion test measures world-space sole markers on a flat pad, the two catches, the bird’s return, transitions, accessories, coat switching and resident isolation. The Main scene test uses two local Carls, transport and respawn. Check uneven ground, fur filtering, shadows and split-screen cost in device builds separately.
