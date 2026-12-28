# Weaver Maiden's Loom — independent native review

Owner reference: Weaver Maiden's Loom illustration (Library ref libfile_66ed2400ac0c8191aa3ef6b1afb4cfc4). This is a new independent playable native Godot 4.8 interior, not a reskin of Hall of Mirrors. No campaign location or recipe grant is assigned by this scene. The jade shuttle is an original preview component, not a released reward.

## Scene and mechanics
- Five stone workshop islands over a deep enchanted-amber cavern; four actual loom machines, including an oversized pagoda-roofed central loom. Original wood/rock/stone/Claude cave meshes and PBR surface maps are used throughout.
- Four authenticated source-island levers shift through physical mechanical detents. Their corresponding toothed gears and rollers animate and colored silk redirects from slack into a route strand. A real articulated bridge rotates from near vertical into the proper traversable inclination. Its native AnimatableBody3D deck and rail collision move with it. The material runner is decorative, not fake collision.
- Gold warp → jade workshop → violet center loom → selvedge gallery → jade shuttle altar. Each lever reverses its own bridge when no downstream tension is installed; activating downstream levers requires the preceding route be physically deployed. No arbitrary collectible counters; puzzle state is actual bridge topology.
- Real arrival at the altar (floor/proximity/visibility checks) emits one preview-only weaver_maiden_jade_shuttle_preview receipt. No campaign inventory, quest ledger, checkpoint, or recipe mutation. The player can physically return over all four bridges or leave at the source return arch.
- Portal contract: entry_position(), exit_position(), begin(seat), end(seat), interact(seat,actor), dungeon_finished(seat,receipt), fall_recovery_position(seat,actor), optional update_safe_position(seat,actor). Authenticated portal caller remains responsible for authenticating network/device seat ownership; internal checks bind the actor after valid first lever operation and reject duplicate native interaction timestamps. End releases owner and resets geometry/state. Falls below the chamber return the owner to a dry previous island without campaign checkpoint rewrite.
- Native preview asset assets/models/dungeons/weaver_jade_shuttle_preview.scn is separately packed/reloaded, four batched native mesh surfaces, original jade vein and thread materials. It is a visual-only reusable component. Runtime interior authors the identical art procedurally; no export dependency.

## Local testing
Run godot --headless --fixed-fps 60 --path <project> --script res://tests/weaver_loom_native_qa.gd. Tests take real CharacterBody3D physics steps, with all four decks crossed both ways without a jump or teleport shortcut; closed deck ray misses, moving gear/ribbon and detent checks, source lever reverse/redeploy, seat and spoof guard, one receipt, reset and fall recovery. 72 checks passed on Godot 4.8. Native renderer screenshots show actual generated geometry with interaction labels deliberately hidden for art inspection and links staged deployed; not concept renders. Standalone review uses an explicitly labeled capsule proxy, not production playable actor. No production Main, physical Steam Deck/Android, LAN integration, performance benchmark or release tested. Preserve high-detail source meshes; static material/pivot batching preserves original triangle counts (3.05M+ scene triangles) while reducing native instances from roughly 7,700 to roughly 610. Device performance still requires actual measurement.

## Donor provenance
Exact local copies from previously repository-verified Hall art-native and Cauldron fixture donor stages, following docs/asset-scan-handoff.md (no acquisition from unverified URLs and no source overwrites). The repository blobs below are existing assets; no duplicated donor files proposed in this stage. Hashes computed from exact consumed bytes. Native scene-specific material overrides on the cave foundation/rock detail do not modify the original models. Builder stone tile is a preloaded available donor but not required as live geometry.

| Existing repository path | Git blob SHA-1 | SHA-256 |
| --- | --- | --- |
| assets/models/bog/cave_rock.res | 136e31f11c89b0d5c9cc2acae91569c513a139c1 | 83df1a8df1884d225d08fea61119d84ca5114d67a80cdc164698c525954ea76d |
| assets/models/lantern/overhang.res | 8159ab8cfa126a7830e581af65cba7a6ae7eb780 | 405111b5bc4afc24f57e6d3dbd55e4908f8e5326ad7d7eb5355bb1ee3f4175af |
| assets/models/kit/base_stone.glb | c680bcaabccb249aef070d35778eb0257c2abe65 | ebe63eae87ad3f77fa32866d2858ae78f695c2295b27ed715430843955d7b9c1 |
| assets/models/kit/wall_stone.glb | 809de122df4c6ab19380ec61a3ab9ecdae302ec8 | 1663c94f356e93337a0526b48e7d23df77e94383205a9e6a313658d7ae7f81f8 |
| assets/models/kit/bridge_stone.glb | 3ca96610cc3a5f34e189bed9cdf0c7c94dd35cf0 | 41297ffe330525e5ca3830ab1616ba3bbf65f753108a2b830288f9b479fdf92b |
| assets/models/kit/rocks_a.glb | c7947f4e1c7f794d40dd657c3d4ae4ae3390ed00 | 1d829c78f8595222500968444ed48758d50dc2681dfec485c8f65b4455729d31 |
| assets/models/kit/rocks_b.glb | 5db40a0a27dae6f5781db6bb6a200dc8b2bf3978 | 2ecbea521285828fba842089d38f2399abb01bb50ead45d61e1d2e1d4294a311 |
| assets/models/kit/rocks_c.glb | 75ad758a389c6be2d53b6edf21b0fe6dbfdc2e5c | 6201972949f2e2a2dccc8bd16fcff53fb426d091c25e9b7ffcdad143aaf7e7cd |
| assets/models/kit/rocks_d.glb | 5b9d8d9eba2bc6b43dcf7cc99d8b10964fe01b85 | 157c7a6b02a22401c8ee1d3ce0d8dd48cbde98f4bf52d6fb0951745c61c86fd6 |
| assets/models/kit/boulders.glb | a75aaeadc4ad13ad2439260fba769893c4fcb5c9 | 300ddcf3de70e7bf6fe01ddc36343a68a31ac3ded2828b1a60a2e2b5aa880800 |
| assets/textures/painted/rock.png | e10dc08ae806732c8e2ac75027df1a1954c2e3b4 | 7ee8a100327170a8bbf90f03090faddfbddf3da95a9caa7bbc9852fce047d2b4 |
| assets/textures/painted/rock_n.png | f6908e287659e1c0b75a6be6b05792906fab1265 | e5656335f8820d07db4c357f13966fde9b576297041ef3bba8a8cd312a1f7c14 |
| assets/textures/painted/planks.png | 22d7b11a49cc25cdd0d4af7d97283e99c2a9232e | 40904ce573a804f9f5bf08614da5eca377895201d8f1916f2892c8a15334d861 |
| assets/textures/painted/planks_n.png | 6bc031814904d5858d078d304aa37a734b442314 | 0c0f77acafa6cf05a37741b870530ed8ea05eb68bdda5a4cd188e7578dbcc9ac |
| assets/textures/cloud_dock_stone/headwall_albedo.webp | 6c791a57412b69780d243d3463c04802c3cc6f98 | e12fca912a89074d099726f00c6bf4d0087e38e6354daf805ef293a5b2f84599 |
| assets/textures/cloud_dock_stone/footing_normal.webp | ba463cddeb184088d94eafeaafe3bc46ea23c5fe | 713e2d6419168299eb4a5065e3a3309e164211f30ea25e1a104c079b95ecb1dc |
| assets/shared/world_detail/stony_dirt_path_color.webp | c882ece5e8cc9740b24b35b66aee4f26987a398c | 6bd444c3d0858844005bde36c96d8d015b652e8953758f942cb42cac1088188a |
| assets/shared/world_detail/stony_dirt_path_normal.webp | 96ae64ae7dea92ce1f673ccad1ce5d3b868a3322 | 82e0ad68cde208393d053c7b4ee47784d44f534bf980c6d00e985510cb584f6b |
| assets/shared/world_detail/stony_dirt_path_roughness.webp | 78a29bf7480e5390ccdbec36e44363c75eef9750 | f7a45ee319ced30905b33e8bdd37b32205c72f72fdeef525e2377ffcfa527478 |
