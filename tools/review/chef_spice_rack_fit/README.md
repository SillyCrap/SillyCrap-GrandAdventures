# Native Chef fitting fixture

Create a fresh outside directory and copy:
- project.godot.review → project.godot
- capture.gd.review and capture.tscn.review → review/capture.gd and review/capture.tscn
- hero_adapter.gd.review, game_stub.gd.review, dummy_xorg.conf.review → review/hero_adapter.gd, review/game_stub.gd, review/dummy_xorg.conf
- catalog_fixture.gd.review → scripts/cosmetic_wardrobe.gd (fixture metadata only)
- native_capture.sh.review → native_capture.sh
- Exact current project scripts/cosmetic_wearable.gd, scripts/visual/chef_gait.gd, scripts/visual/chef_elbow_rebase.gd
- Exact current assets/models/folk/cat_frantic.glb
- Exact current animations/walk/chef_whiskers_player_walk.res, animations/walk/chef_whiskers_player_run.res, animations/moves/cat_frantic.res
- New assets/models/cosmetics/chef_lantern_pass_spice_rack.glb.

From fixture path run: `godot --headless --editor --import --quit`, then `godot --headless res://review/capture.tscn`. With the available Xorg dummy driver and xauth, `REVIEW_DISPLAY=39341 bash native_capture.sh OUTPUT_DIR res://review/capture.tscn` captures actual native rendered frames. Use an unoccupied display. The actor adapter carries original imported rig/mesh, not a claimed production Pet gameplay instance. Existing wardrobe mount source is unchanged; local catalogue fixture metadata matches proposed final descriptor, not a runtime replacement.
