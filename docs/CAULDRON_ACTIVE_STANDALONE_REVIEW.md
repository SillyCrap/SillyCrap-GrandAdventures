# Cauldron stand-alone portal and network review

Independent review-only adaptation of the existing Hall native review controller seam. Exact current default-branch committed controller, policy, ledger, main catalog and portal shader copied by SHA from the Hall source snapshot, reconfirmed with GitHub:
- dungeon_catalog.gd 17afc7c1dd27087a577dfd8cfc88d50cc2ed98e0
- dungeon_entry_policy.gd 835d5766f675d1125cf91d1ca651f56949bca8e7
- dungeon_portal_controller.gd 6a6bb56c9816c594abba031e8a56de280e5a5038
- dungeon_visit_ledger.gd 1007d71e328faddfdb6a8d8b073b49939fd74155
- shadow_portal.gd e16089368e082a55c11f4832ad64bae9d58503ec
- gateway_shadow_vortex.gdshader 9566cd932c2f46e001d754765c67c01f95c35d1a

The builder pins every exact source byte by SHA-256; its scoped authoring override admits only the isolated Cauldron test row and never alters the actual campaign catalog. Existing verified framed gate and portal shader render at both ends. A real Godot ENet client/server under separate MultiplayerAPI roots uses actual remote sender ID and the committed host eligibility checks, not a client-provided player index. Walk/jump/interaction are real CharacterBody3D physics with test capsules rather than full game hero rigs. Surface test pads and chamber position are deliberately stand-alone, not actual world placements.

Observed correction: original dry entry marker z=2.0 was outside controller MAX_FRONT=1.9, and y=0.1 + 0.06 recovery exceeded .12m return-floor tolerance. Correct native floor marker (0,0,1.6), exit (0,0,0) keeps exact policy unchanged. Original 50/50 scene snapshot preserved separately; test rerun against corrected marker passed.

Reproduce from root with exact files: python tools/review/cauldron_portal/build_review.py /tmp/cauldron-check (new empty path). Optional final argument points at an exact source tree for scoped fixture reproduction. Import native Godot 4.8 with --headless --editor --path /tmp/cauldron-check --import. Run --headless --path /tmp/cauldron-check --fixed-fps 60 -s tests/cauldron_review_qa.gd -- --qa. Native result 87/87: physical portal auth, no automatic proximity transfer, immediate early exit before puzzle, no receipt, repeat visit, fall to validated entry with unchanged checkpoint, deliberate bell routes and one receipt per seat, remote unadmitted sender refusal, occupied pad denial, admitted host-authoritative seat, remote physical puzzle and return, exact retained checkpoints and native checkpoint recovery. No real Main/Pet, multiplayer gameplay/release/device verification or actual surface location. No recipe/part mapping, save mutation or normal campaign activation.

Separate art candidate rerun: same exact committed controller and actual ENet adapter, pinned new cauldron source and genuine cave/overhang/PBR donors. 87/87 again; no portal/network/game logic change or receipt mapping. Use this review manifest only with the separate richer-art scene candidate, not the prior frozen mechanical stage.
Visual finish rerun after the continuous stone bank and ribbed lanterns: again clean 87/87. Exact input manifest for art-finish only; independent mechanical and art-next hashes remain frozen.

## Owner expanded-cavern/honey/breath candidate rerun
Exact committed host controller unchanged. Review input manifest pins final cavern art and authentic native honey/ooze/cloud assets and derivatives. Isolated project declares existing real game's liquid_now/window_dusk shader globals and supplies local standalone shared 4/2/6 breathing math only because no actual campaign driver binds here. Native portal/ENet 87/87 pass again, underlying independent scene 62/62. Review still contains no campaign placement, actual recipe, or altered checkpoint. Normal game external shared clock will own the material-only set_dungeon_breath method.

Local-light art-only rerun: pin new scene script, unchanged mechanics/markers/exact original host controller. Native interior 65/65, actual isolated portal/ENet 87/87 again. Actual separate native viewport capture verifies no ambient/daylight and bounded genuine local sources. Full Main should bind this dungeon environment per camera explicitly during active visits, restoring outside.

Per-view environment lease: active local interior camera binds get_dungeon_camera_environment() after native arrival; clears on native return and checkpoint recovery. Remote P2 entry does not bind outside P1 camera. Actual production scene contains no global WorldEnvironment, so scene loading cannot darken a different seat. Native 66/66 and actual portal ENet 91/91 with added 4 camera lease assertions. Separate earlier local-light stage remains frozen.

Source-glow-only candidate rerun: native 69/69 and exact portal/actual ENet 91/91, prior camera environment freeze preserved. Input manifest pins authored source halo shader and honey/steam visual derivatives. Native glow default disabled after actual Compatibility A/B; physically localized halo visual source unaffected by renderer-wide glow. No ambient, global world environment, gameplay, recipe or checkpoint modifications.
