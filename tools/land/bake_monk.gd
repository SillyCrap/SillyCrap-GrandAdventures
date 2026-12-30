extends SceneTree
## The ground of the monks' forest (scripts/world/monk_land.gd), worked out and kept: assets/land/monk_forest.res. Run it after changing anything in that script,
## and open_mountain.gd after it:
##   godot --headless --path . --script res://tools/land/bake_monk.gd        then tests/monk_forest_qa.gd, which says so if it's been forgotten


func _initialize() -> void:
	var t0 := Time.get_ticks_msec(); var forest = load("res://scripts/world/monk_land.gd"); var land = forest.planned(); var baked = load("res://scripts/land/baked_land.gd")
	var it: Resource = baked.of(land); it.notes = {"works": baked.kept_works(land), "made of": forest.made_of()}; var near := 0; for c in it.cells: near += c[0].surface_get_array_index_len(0) / 3
	var many := {}; for k in it.strewn: many[k] = it.strewn[k].reduce(func(s, q): return s + q[2].size(), 0)
	var error := ResourceSaver.save(it, forest.FILE, ResourceSaver.FLAG_COMPRESS)
	print("MONK saved ", error, ", ", it.cells.size(), " cells, ", near, " triangles, strewn ", many, ", ", FileAccess.get_file_as_bytes(forest.FILE).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)
