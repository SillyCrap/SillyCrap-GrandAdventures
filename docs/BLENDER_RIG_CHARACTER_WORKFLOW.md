# Blender character rigging and animation authoring — candidate workflow

Owner direction 25 Dec 2026: all characters, not only the two heroes. Use headless Blender's actual bpy armature, mesh weights, pose, Action, NLA and exporter APIs. Do not hand-edit glTF/GLB/FBX/Godot bone or keyframe data. This is authoring work, not replacement of the existing runtime characters or their authored animation libraries.

## Run

From the Godot project's root, with Blender 4.x (tested 4.3.2):

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --manifest tools/blender/rig_roster.json --project-root .
```

The manifest lists the real existing repository sources with SHA-256 pins and the per-anatomy profiles in `tools/blender/rig_profiles/`. For each character the single script runs an isolated Blender process, writes `assets/characters/<id>_rigged.glb` and an adjacent verification JSON, records a batch report, and continues after a failed job. Outputs are non-destructive derivatives. For a new pose or re-run, explicitly use `--overwrite` only for the derivative. If the input hash changed, inspect the new source, update its profile and pin; never silently use an old guide.

For one character:

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --model assets/models/stiffles.glb --character Stiffles --body quadruped \
  --facing +Z --landmarks stiffles --rebind-existing --project-root .
```

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_character.py -- \
  --model assets/models/larry.glb --character Larry --body quadruped \
  --facing +Z --landmarks existing --rebind-existing \
  --profile tools/blender/rig_profiles/larry.json --project-root .
```

For a genuinely unrigged OBJ/GLB, omit `--rebind-existing` and `--landmarks`. Choose biped or quadruped (normalized bounding-box template) or provide a measured ordered `--anatomy` JSON and `--profile` using `--body custom`. The anatomy list defines name, head and tail normalized within measured body bounds, parent, deform and accessory flags. With Meshy Y-up OBJ input use `--obj-y-up --facing +Z`; Blender Z-up OBJ uses horizontal +Y or -Y. Review anatomy before exporting. For a pre-rigged source, existing rest-joint landmarks and roll are measured and retained (no invented generic skeleton); the script explicitly refuses rebinding an existing rig unless requested.

Profile roles refer to normalized lowercase source bones. Signed local-axis rotations or an exact local hinge axis vector, optional gain and a measured neutral pose accommodate legless coils, wings, tails, four arms and non-walking creatures. Their `walk` clip represents the appropriate locomotion, not an invented humanoid gait. Automatic bone heat is attempted; on failure nearest-source-vertex weight transfer is used when a real fitted source exists and vertices are coincident, otherwise nearest-bone distance weighting. Separate facial meshes remain attached to their own fitted controls. No remesh is required for preserved source topology.

Both loops are keyed at 30fps; `idle` 1–60 and `walk` 1–30, identical first/last, Bezier interpolation. Root remains stationary; glTF export uses Y-up, apply transforms, skinning, animation and unmuted NLA tracks named idle/walk. Actual GLB round-trip checks animation names, frame ranges, nonzero motion, loop seams, bones, weight coverage and deformation. The report includes maximum edge extension and count of edges that both doubled and grew over 1 cm. Finite and fully weighted does not equal visually approved; inspect actual poses, facial pieces, cloth, hoof contacts and texture parity before adopting a derivative.

The source content is retained, including original texture masters, all original animation libraries and source runtime paths. Do not introduce large duplicate models into the shipped game or change its spawn paths until reviewed. Keep these derivatives in a separate review project or distribute the authoring review archive if the runtime doesn't need them yet. Never edit `.godot/` or `.import` in this workflow.

## Coverage and pending sources

The roster includes repository-backed heroes, character variants, ordinary folk, narrator pair, Doc/Marty, snow enemies, flyers/swimmers, beasts and available Tarot boss rigs. Static Stiffles shrine sculpture is not a living character. Pirate cat uses the existing cat source; unrigged duplicates of mine bee, turtle and miniature Walter use authentic fitted derivatives. Walter/Walter playable, Casey/Overdrive and Cheeks/airhorn are genuinely separate source files. Locally authored Tarot variants not yet in main have pinned entries in `external_source_jobs`; obtain those exact authentic sources before adding them to `jobs`. Pending unrigged/newly unlabelled Drive source archives require identity and anatomical intake, not guesswork. Do not mark absent forms complete. Refer to the shared checklist for batch progress and limits.

No new release or runtime replacement is part of this authoring commit.
