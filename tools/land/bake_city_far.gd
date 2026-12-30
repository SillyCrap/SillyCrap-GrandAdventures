extends SceneTree
## Three Lantern City as you see it from far off (scripts/buildings/far_town.gd), for when its houses aren't up yet. Run it after changing what stands in scripts/world/city_town.gd
## (tests/three_lantern_city_qa.gd tells you if it's needed):
##   godot --headless --path . --script res://tools/land/bake_city_far.gd

func _initialize() -> void:
	var t0 := Time.get_ticks_msec(); var town = load("res://scripts/world/city_town.gd"); var land = load("res://scripts/world/city_land.gd"); var root := Node3D.new(); get_root().add_child(root); var made := {}
	for q in town.steps(root, land.ground_y, made): if not q[0].ends_with("Street") and not q[0].ends_with("Lane"): q[1].call()
	var far = load("res://scripts/buildings/far_town.gd").of(root, town.made_of()); var error := ResourceSaver.save(far, town.FAR, ResourceSaver.FLAG_COMPRESS)
	print("CITY FAR ", far.pieces.size(), " pieces, ", far.triangles, " triangles, of ", far.pieces.map(func(q): return q[1]), "; saved ", error, ", ", FileAccess.get_file_as_bytes(town.FAR).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)
