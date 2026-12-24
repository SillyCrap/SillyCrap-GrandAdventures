# Tarot #3 — Swarm Blight Queen (source and animation readiness)

**Stable ID:** `tarot_03_swarm_blight_queen`  
**Role:** `tarot_dimension_superboss`. The owner has designated Queen's Cave as her summon location. This is not the ordinary Tiny Bee Queen of the honey story. No normal activation, portal, reward, arena, HP, capture, progression, or enemy-spawn changes are made by this asset intake.

## Owner source / preservation

Owner's non-Archive Tarot folder, original archive: [The Wasp Queen_Meshy_AI_2026-12-24_b2297c.obj (1)](https://drive.google.com/file/d/1ocEANGy2J1h2cvN_f2rxvxwT0_e6RYMP/view). Original archive remains unchanged in Drive. Exact downloaded size 62,946,709 B; MD5 `9d753d05a625f42dcaad7d24e222a7d8`, SHA256 `9fe39d0eb673898e1701bdf62b2951a5233fd6e97eba45bcacdc9da062709440`. Original OBJ 730,784 vertices / 1,461,620 triangles, OBJ+MTL+original 2048×2048 PNG. Runtime derivative 239,996 triangles; source-grid clustering retained original corner UVs, then native UV-preserving reduction and edited skin. Original albedo bytes SHA256 `f103ba8c63277784b44e00ed6839291ee44f36b135f6f56484439df1a48f0443` match byte-for-byte. No new texture substitution.
 
Runtime: `res://assets/characters/tarot/tarot_03_swarm_blight_queen.gltf`. Native AABB dimensions X/Y/Z 1.642706 × 1.903647 × 0.695883 source metres, centered at feet. Source is not yet assigned an encounter scale; encounter owns that policy. External glTF is standard, no custom runtime geometry reconstruction. The unchanged owner master can regenerate higher-detail derivatives; do not delete it.

## Fitted anatomy

69 joint controls: root/pelvis/waist/thorax/collar/neck/head; three actual veined wing pairs as six separate root-tip chains (12 controls); four arms, each with shoulder, upper arm, forearm, hand, claws and opposing thumb; paired thigh/knee/ankle/feet/toes; three-tier mirrored antenna chains; paired actually sculpted mandibles; rear segmented abdomen/stinger and drop. Integral sculpted crown rigid to head. Original source topology is a single component; long honey streaks embedded into the chest stay attached; no invented detached jaw, eyes or individual teeth. Three larger claw tips are grouped per hand (thumb separate), not fully independent phalanges. Future explicit close-up finger and idle facial morph work remains.

Native clips (previews, not hitboxes/attack execution):
- `Idle`: lowered guard stance, six-wing sweep, gentle antenna/jaw movement and hovering bob.
- `Six_Wing_Razor_Surge_Preview`: four-arm telegraph, sweep and return, flight fan, mouth and antenna reaction.
- `Venom_Stinger_Dive_Preview`: hover lift, thorax press, rear segmented abdomen/stinger tuck and recover.

Use the root position animation as visual offset on a model subtree; encounter authority should own actual actor translation/hitboxes. Preview clips leave character in matching neutral guard at endpoints. Set idle loop mode in runtime adapter if needed.

## Verification

Godot 4.8 fresh native import and actual skeleton animation tests **61/61** before runtime registration. All 263,983 UV-split native vertices carry normalized eight-slot skinning. All six wings independently articulate in all clips; .334 rad wing root, .353 rad lower forearm, .155 rad mandible and .172 rad stinger peak motions. Original albedo exact hash and 2048² native resolution.

Linear-native skin audit: 75 sampled actual Godot matrices × 472,980 imported unique triangle edges. No new severe expansions (>1.6× and >1 cm) in all three clips; peak p99 ratio: Idle 1.117, Razor 1.237, Stinger 1.290. Maximum absolute expansion across sampled edges 1.872 cm; small edges can retain a larger relative ratio (up to 3.875×). Scoped native deformation, not a guarantee of extreme pose/physics or complete game behavior. Workbench renders of original art/posed attack and idle were visually inspected; distal lower-claw stretching was resolved by source-specific reweighting. No final game arena render or online behavior asserted.

Reproduction, in a separate work folder: unpack owner archive, copy original MTL+PNG to root alongside `wasp_cluster.obj`; compile `tarot_wasp_source_cluster.cpp` and pass input OBJ, output OBJ, 0.0035 grid and MTL filename. Run `tarot_wasp_import.py -- wasp` with Blender 4.3 headless (240,000-triangle target); `tarot_wasp_rig.py` then `tarot_wasp_weight_projection.py`. Output `tarot_03_swarm_blight_queen_production.glb` and editable Blend master. Copy GLB to the canonical basename before externalizing via `tarot_boss_externalize.py` (preserves every binary view and exact albedo). The editable weighted file remains in the scoped work folder; the original archive is still the canonical master.

Native regression: `godot --headless --path . --script res://tests/tarot_wasp_native_qa.gd`; set `WASP_QA` to an external output directory for metrics. Run `python tools/asset_pipeline/tarot_wasp_native_skin_qa.py "$WASP_QA"` to re-evaluate all sampled linear skin matrices (NumPy).

## Subsequent motion pass

The initial three readiness clips were refined, and three additional purpose-built clips were added; see [the Wasp Queen motion pass](tarot_03_swarm_blight_queen_motion.md) for current runtime clip durations, contact/roll behavior, exact action markers and native checks.
