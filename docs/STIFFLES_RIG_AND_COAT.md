# Stiffles • ordinary player model

The goofy, sleepy goat notices honey and nearby friends. His wandering gaze settles as he paws the ground before charging. The loose tongue keeps moving after a stop. See the [character notes](CHARACTER_BIBLE.md) and [animation handoff](ASTRA_CHARACTER_HANDOFF.md).

## Changes

- The source GLB shrank from 6,362,212 to 3,060,012 bytes. Most of that was unreferenced data from earlier repairs. This is a source-file saving. The imported Godot scene is about 1 MB both ways. The 32 embedded actions, 2,784 animation samplers, 31 joints, rest transforms, inverse binds and ten original embedded images were retained.
- Matching 174 body and 32 tongue skin weights keeps coincident points together under deformation. UVs remain split for texture painting. Removing a doubled zero-volume triangle pair removed a four-face edge without introducing a boundary. No decimation or lower texture settings.
- The player's 0.875-second gallop has separate fore and hind foot paths. A two-link solver runs during authoring. It uses the goat's measured links and opposing knee and hock poles. The old run reached about 170° of front hoof tilt. The replacement peaked at 58° across 193 samples. This checks local stance, not terrain IK or world-space foot sliding at every speed. Existing walk contacts, charge, jump and headbutt still use their existing gameplay selectors.
- The player's private idle now loops. Six existing eye, eyelid and brow joints handle glances, slow blinks, sleep and the charge squint. A per-eye offset corrects the divergent painted pupils. Targeting reuses the head's existing look target. The jaw still drives the three-link physical tongue and the horn carries the bell. Their terminal axes follow each joint's own +Y. The face controller does not key the tongue or bell.
- The earlier coat pass covers the two ordinary heroes. It follows bind-space hair flow across UV cuts, using shorter curled locks for Larry. Fine light and dark fibers are baked into the existing 2048-square colour maps. Directional relief uses the existing 512-square normal maps, including the Ultra variant. No additional mesh, material pass, texture slot or runtime strand simulation. Only the primary body surface participates in coat switching. Larry's neck repair, Stiffles' rigid eye shells, tongue and brass bell retain their own material settings. Larry's rig and animation are outside this pass.

## Reproduce

Normal project builds use the checked-in assets. No extra library, plugin or build step is needed to play.

To reproduce the geometry repair, extract the ordinary pre-cleanup GLB from the parent of this change. The tool checks the source SHA-256 and writes a different path. Review the output before replacing the working asset. Run from the repository root with Python 3 and NumPy.

```sh
git show 1eecae4af01fa68299592ce1560b4ced9f84cb91:assets/models/stiffles.glb > /tmp/stiffles-source.glb
python3 tools/rig/clean_stiffles.py /tmp/stiffles-source.glb /tmp/stiffles-clean.glb
cmp /tmp/stiffles-clean.glb assets/models/stiffles.glb
```

Rebuild the gallop on the imported rig with Godot 4.8. The authoring tool keeps unselected channels from the checked-in run. Omitting the write flag saves a scratch animation in the user data directory.

```sh
godot --headless --path . --import
godot --headless --path . -s tools/rig/author_stiffles_stride.gd -- --write
```

The groom is generated offline from the embedded model inputs, never from a previous bake. Without the write flag the tool checks the normal maps. The optional fine-fiber step needs a C++17 compiler and libjpeg development headers. Only luminance AC coefficients in blocks inside the fur mask change. The original block means, chroma and untouched blocks survive. Generate candidates in a temporary folder and compare them with the tracked colour files.

```sh
work=$(mktemp -d)
godot --headless --path . -s tools/rig/bake_hero_grooms.gd -- --fiber-dir="$work"
c++ -O2 -std=c++17 tools/rig/coat_luma.cpp -ljpeg -o "$work/coat_luma"
for hero in stiffles larry; do
    "$work/coat_luma" "$work/$hero.jpg" "$work/$hero.grain" "$work/$hero-coat.jpg"
    cmp "$work/$hero-coat.jpg" assets/models/"${hero}"_Meshy*.jpg
done
```

## Verification and device handoff

Godot 4.8 Linux headless, with desktop settings and again with LIGHT_WORLD=1 and the compatibility setting. Run each test with `godot --headless --path . --fixed-fps 60 -s tests/<name>.gd`.

| Test | Result per configuration |
| --- | --- |
| stiffles_rig_qa | 44/44 across the imported mesh, animated joints, physical tongue, bell and two players |
| hero_coat_qa | 397/397 across five player instances, independent tints, live texture changes and cleanup |
| hero_ear_motion_qa | 22/22 |
| basic_motion_qa | 155/155 |

The native contact probe from stiffles_contact_qa passed separately in both configurations. Larry's existing blink and detached scarf checks also passed on the desktop fixture. Clean reimports retained the six baked maps. The Blender review uses sampled Godot poses and studio light. No live renderer or hardware claim follows from the headless runs.

Remaining checks on the real build include the full town route, close and distant mip levels on Android and desktop, fast turns in split screen, ragdoll landings and actual device frame times. Recheck the previously reported Android adventure-load crash separately. No release or exporter change is part of this branch.
