extends SceneTree
## Puts what stands about in Wonderland down on the ground, once, and writes down where that is (assets/models/wonderland/spots.res), so that nobody's game has to look.
## Again after tools/land/sculpt_wonder.gd, and after moving anything in scripts/world/wonder_life.gd:   godot --headless --path . --script res://tools/land/settle_wonder.gd
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var W = load("res://scripts/world/wonderland.gd"); if ResourceLoader.exists(W.AT + "spots.res"): DirAccess.remove_absolute(ProjectSettings.globalize_path(W.AT + "spots.res"))
	W.spots = {"": Vector3.ZERO}; var it: Node3D = W.new(); root.add_child(it); it.build(null); W.spots.erase(""); var r := Resource.new(); r.set_meta("spots", W.spots); print("SETTLED ", W.spots.size(), " ", ResourceSaver.save(r, W.AT + "spots.res")); quit()
