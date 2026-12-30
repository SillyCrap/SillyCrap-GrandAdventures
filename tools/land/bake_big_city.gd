extends SceneTree
## Three Lantern City's ground (scripts/world/city_land.gd), worked out and kept: assets/land/three_lantern_city.res. It takes a quarter of a minute to work out, which nobody wants to wait for.
## Run it after changing anything in that script, or where a house stands (scripts/world/city_town.gd):
##   godot --headless --path . --script res://tools/land/bake_big_city.gd        then tests/three_lantern_city_qa.gd, which says so if it's been forgotten


func _initialize() -> void:
	var t0 := Time.get_ticks_msec(); var city = load("res://scripts/world/city_land.gd"); var land = city.planned(); var t1 := Time.get_ticks_msec(); var baked = load("res://scripts/land/baked_land.gd")
	var it: Resource = baked.of(land); it.notes = {"works": baked.kept_works(land), "made of": city.made_of()}
	var near := 0; var plain := 0; for c in it.cells: near += c[0].surface_get_array_index_len(0) / 3; plain += c[1].surface_get_array_index_len(0) / 3
	var many := {}; for k in it.strewn: many[k] = it.strewn[k].reduce(func(s, q): return s + q[2].size(), 0)
	var error := ResourceSaver.save(it, city.FILE, ResourceSaver.FLAG_COMPRESS)
	print("CITY planned in ", t1 - t0, " ms, ", it.cells.size(), " cells, near ", near, " triangles, plain ", plain, ", strewn ", many); print("CITY saved ", error, ", ", FileAccess.get_file_as_bytes(city.FILE).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)
