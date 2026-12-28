# Cauldron of Reincarnation — isolated playable interior trial

Owner concept: Cauldron of Reincarnation, supplied 1000061084.jpg, SHA-256 e40dbbe86c4bcad8bc7be7b58b221a11e46220071aff98e716d1132cdbd4beaf. Composition: gold basin, bronze cast vessel with gilt beast relief and three feet, stone bridges between islands, temple gates and bells, hanging multicolour lanterns and golden waterfalls. This is a new independent test scene, not a deployed dungeon/overworld connection. Existing artwork remains intact.

## Gameplay
Use existing B/interact seam when grounded near each bell. Physical clue of decreasing bell size and corresponding ascending pitch; three bronze disks near the central path light as gold channels turn on. Large (east), medium (entry/center), small (west) is correct; wrong notes reset the visible channels (a valid first note starts again). Native world-space interaction, line-of-sight, seat identity, input freshness and collision prevent remote or duplicate pulls. Original bell audio is pitched locally. The rear gate lifts as a solid body only after all three, and crossing the dry rear causeway permits interaction with the ornamental trial handbell. One preview receipt only per visit (cauldron_reincarnation_bell_preview); explicitly no wallet, character, Tarot, honey, Jui conversion part or recipe mutation. A visit ends/reset only for the owner. Falling into the basin returns the authenticated active owner to the entry marker via existing review controller seam; no checkpoint credit. No UI marker, text solution prompt or gameplay shortcut grants.

Same review seam as Hall: EntryMarker, ExitGate, begin(seat), entry_position, exit_position, interact(seat,actor), end(seat), fall_recovery_position(seat,actor) + dungeon_finished(seat,receipt). Adapter must verify authenticated live actor and fresh B; do not wire an unverified site or actual campaign recipe.

## Art provenance
New original source and generated GLBs, authored from supplied concept (no external asset):
- tools/art/cauldron/build_cauldron.py (Blender deterministic geometry script, cast bronze body + gold bands, triple beast feet, scroll handles, relief teeth/clouds, 3 merged surface groups; standalone ornate handbell, 2 grouped meshes). Run blender -b -t 2 -P tools/art/cauldron/build_cauldron.py -- "$PWD/assets/models/dungeons/reincarnation_cauldron.glb" to regenerate both. Native import: 104240 cauldron triangles, 9792 handbell triangles. Geometry is authored, not single primitive placeholder; materials are metallic gold/patina standard PBR, not final photoreal sculpt scans.
- Authentic in-repo assets fetched/compared to current default branch by exact Git blob:
  - assets/models/kit/bell_post.glb — 15951df12e9b251ccd2d2519c8390d57a47896ce
  - assets/models/kit/bridge_stone.glb — 3ca96610cc3a5f34e189bed9cdf0c7c94dd35cf0
  - assets/models/kit/lantern_post.glb — ed7e847dbd4a6a1e7d53bbbbf9a90ecdf8632db8
  - assets/models/kit/dock_gate.glb — f187f4c53e75ca60c2064dd51a02e87c1e42a43e
  - assets/models/kit/boulders.glb — a75aaeadc4ad13ad2439260fba769893c4fcb5c9
  - assets/textures/painted/rock.png — e10dc08ae806732c8e2ac75027df1a1954c2e3b4
  - assets/textures/painted/rock_n.png — f6908e287659e1c0b75a6be6b05792906fab1265
  - assets/textures/painted/cobbles.png — a9039f9fee47ffd75023d7ea8aff4ee044003319
  - assets/textures/painted/cobbles_n.png — a9055b0ed58c53decbacb27cc0f4398f4bc0f676
  - assets/audio/bees/great_bell.ogg — 0219460a85bf5d42da8eb255563e6f88b1b26c6e
  - assets/audio/bog/honey_pour_loop.ogg — 8cd82ab3c41c6bc84f69e25ba78ed541b09f0c2f
  - assets/models/kit/rocks_a.glb — c7947f4e1c7f794d40dd657c3d4ae4ae3390ed00
  - assets/models/kit/rocks_b.glb — 5db40a0a27dae6f5781db6bb6a200dc8b2bf3978
  - assets/models/kit/rocks_c.glb — 75ad758a389c6be2d53b6edf21b0fe6dbfdc2e5c
  - assets/models/kit/rocks_d.glb — 5b9d8d9eba2bc6b43dcf7cc99d8b10964fe01b85
  - assets/shared/world_detail/stony_dirt_path_color.webp — c882ece5e8cc9740b24b35b66aee4f26987a398c
  - assets/shared/world_detail/stony_dirt_path_normal.webp — 96ae64ae7dea92ce1f673ccad1ce5d3b868a3322
  - assets/shared/world_detail/stony_dirt_path_roughness.webp — 78a29bf7480e5390ccdbec36e44363c75eef9750

Claude handoff reviewed (docs/asset-scan-handoff.md); original high-resolution external master scans are not in the recovered checkout. Reused exact existing four stone-model variants and the shared stony dirt PBR set without altering original sources; donor dimensions are fitted using real imported mesh AABBs, avoiding entry/camera/bridge clipping. Runtime scene includes actual textured bridge, bell post, temple gate and boulder instances; original casts, bevelled wedge-cut annular flagstones, radial stone archwork, raised bridge rails, collision floors and animated gold shader. Existing meshes are reused; not edited. Art is an authored gameplay trial, not final owner concept parity. Final cave sculpt, detailed pagoda interiors, embossed masonry, chains/flags, smoke and exact room dressing are next-stage art.

## Reproduce QA
In actual checkout with dependencies: Godot 4.8 --headless --editor --path . --import and --headless --path . --fixed-fps 60 -s tests/cauldron_of_reincarnation_qa.gd. Scoped test uses native CharacterBody3D capsule and real movement/collision, not Main/Pet. 50/50: supported entry, wrong seat/duplicate/reach refusal, genuine low/medium/high tones configured, both bridges, sequence mistake and retry, gate collider, physical opening + approach, once-only receipt, return to exit, owner-end reset, independent next seat and fall recovery; true bridge gap/native crossing support and real imported rock AABB clearance. Headless does not play samples (dummy audio backend); native audio playback/device listening unverified. No full campaign/real character physics, Android, LAN/online, real terrain placement or release verification. Portal adapter integration requires additional actual test.

## Visual review
tools/review/cauldron/export_native.gd exports live native scene geometry from Godot GLTFDocument to a user-supplied path, shows all solved sluices and gate open for art review, substitutes a standard material for nonportable shader (does not call award path). tools/review/cauldron/render_snapshot.py imports this actual geometry into Blender, substitutes procedural gold visual, approximates the native triplanar stone mapping, and adds three review lights, renders two review stills. This is explicitly offline review, NOT a native game screenshot or validation of native GPU rendering. The cloud environment has no usable graphical display (local Xorg socket failed); no native visual or audio claim.

## Portal integration correction
The isolated portal adapter exposed the original entry marker at z=2.0 beyond the committed 1.9m interaction depth and y=0.1 above the native floor compared to the recovery tolerance. Corrected the marker to actual dry floor (0,0,1.6) and exit to (0,0,0), matching Hall's proven active seam. No controller, puzzle rule, source asset, reward, or art behavior changed. Both native interior 50/50 and exact controller standalone portal/actual ENet 87/87 pass, including early deliberate exit, physical fall to interior entry, remote sender authentication, both real puzzle routes and returns, exact checkpoint retention and recovery. See separate Cauldron review adapter.

## Separate art candidate (not the frozen mechanical trial)
The owner's later request targeted richer real stone geometry and a less flat fire/gold cavern. This variant keeps the tested marker, all gameplay colliders, bell order/placement/ownership, rear gate, tool and reward behavior unchanged. It adds:
- Two real native terrain mesh donors across 21 authored wall/overhang locations and an irregular continuous overhead vault; native imported bounds proof ensures no visual invasion of the entire player/camera runway. Stone gate wings use donor footing material and authored real stone wall veneer.
- Original packed Cloud Dock headwall relief is decoded R/G to normal XY, reconstructed Z, B to grayscale roughness (never treating roughness as normal Z), and paired with its original albedo. Footing albedo/normal paired correctly. No donor bytes altered.
- Existing central vessel preserved byte-for-byte, new original sculpted bronze/gilt dragon and demon mask reliefs layered on it (see tools/art/cauldron/build_reincarnation_relief.py and separate assets/models/dungeons/reincarnation_dragon_relief.glb); this is artistic authored relief, not a sourced historic artifact.
- Irregular molten basin shape, tapered curving gold channels, widening falls and tiny offshoots, two actual spill ribbons descending from giant vessel into stone floor/pool, low density visual shader wisps, hanging warm amber/red/purple lanterns connected by strands, one directional shadow. These are noncolliding art; native gold shader and real GPU frame output still require device test.
- All exact donor bytes and SHA-256 referenced in the checked Hall art donor manifest, repeated below for self-contained review.
  - assets/models/bog/cave_rock.res — 83df1a8df1884d225d08fea61119d84ca5114d67a80cdc164698c525954ea76d
  - assets/models/lantern/overhang.res — 405111b5bc4afc24f57e6d3dbd55e4908f8e5326ad7d7eb5355bb1ee3f4175af
  - assets/models/kit/wall_stone.glb — 1663c94f356e93337a0526b48e7d23df77e94383205a9e6a313658d7ae7f81f8
  - assets/textures/cloud_dock_stone/headwall_albedo.webp — e12fca912a89074d099726f00c6bf4d0087e38e6354daf805ef293a5b2f84599
  - assets/textures/cloud_dock_stone/headwall_relief.webp — 374baa663f6cdc429542543f1dde8a2b6b16bdf42a8484c8953b16ec5196bcc7
  - assets/textures/cloud_dock_stone/footing_albedo.webp — 80e682b2a623767558043bc0b9fdd96e6169bed569da58ecb3027a5bb8b4113f
  - assets/textures/cloud_dock_stone/footing_normal.webp — 713e2d6419168299eb4a5065e3a3309e164211f30ea25e1a104c079b95ecb1dc
This art variant is an isolated visual candidate, not final concept fidelity. Native scoped 51/51 (extra authored cave/overhang donor mesh route clearance). Offline Blender review uses an exported native scene snapshot, explicitly approximate gold/mist shader, native triplanar projection, and review lighting; not a game screenshot.
Full isolated portal/ENet adapter re-run against this art candidate: 87/87 again, including both real native traversal and early return/fall recovery. Mechanical candidate kept frozen independently.

Visual finish candidate additionally adds continuous irregular donor-textured cave rock bank behind the real cave mesh donors, double-sided cave material to prevent one-sided terrain gaps, and fine ribbed/tasseled saturated paper lanterns. No collision/rules changes. Native 52/52 including actual mesh minimum-radius clearance for the enclosing bank; exact portal ENet adapter again 87/87. Earlier art-next and mechanical candidates remain unchanged. Offline review pending and not native GPU evidence.
