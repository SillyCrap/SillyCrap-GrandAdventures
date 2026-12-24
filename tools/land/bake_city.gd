extends SceneTree
## The city south of Lantern Town (scripts/world/valley_city.gd), worked out and kept: assets/land/valley_city.res. Run it after changing anything in that script:
##   godot --headless --path . --script res://tools/land/bake_city.gd        then tests/valley_city_qa.gd


var OUT := OS.get_environment("CITY_OUT")            # (somewhere else than where it belongs, to try something)
const ROAD := [Vector2(7, 110), Vector2(12, 108), Vector2(20, 109), Vector2(32, 113), Vector2(50, 115), Vector2(68, 114), Vector2(84, 110.5), Vector2(92, 108)]      # from the gate along under the wall, and off round the rocks


func _initialize() -> void:
	var t0 := Time.get_ticks_msec(); var city = load("res://scripts/world/valley_city.gd"); var slopes = load("res://scripts/world/lower_slopes.gd"); var town = load("res://scripts/world/lantern_land.gd")
	town.old = slopes.ground_y; city.old = func(x: float, z: float) -> float: return town.ground_y(x, z) if town.covers(x, z) else slopes.ground_y(x, z)
	var o: Dictionary = city.order(); var land = load("res://scripts/land/land_maker.gd").plan(o); var where: Array = city.homes(land.height); var floors := []
	for q in where: var h: Dictionary = city.HOMES[q[0]]; floors.append([Vector2(q[1].origin.x, q[1].origin.z), maxf(h.w, h.d) * 0.5 + 0.8])
	for t in city.TOWERS: floors.append([Vector2(t[0], t[1]), 6.0 * t[2]])
	o.floors = floors; land = load("res://scripts/land/land_maker.gd").plan(o)
	# the streets: trodden snow and paving between the houses, and all the way up the middle
	var g = land.g; var road: PackedFloat32Array = g.layer("road"); var snow: PackedFloat32Array = g.layer("snow")
	for k in g.h.size():
		var p: Vector2 = g.spot(k); if absf(p.x - city.MID) > city.WIDE + 4.0: continue
		var on := smoothstep(4.0, 2.4, absf(p.x - city.MID)) if p.y > 114.0 and p.y < 285.0 else 0.0
		for i in ROAD.size() - 1: on = maxf(on, smoothstep(3.2, 1.6, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ROAD[i], ROAD[i + 1]))))
		for b in city.BANDS.size(): on = maxf(on, smoothstep(2.6, 1.0, absf(p.y - city.front(b, p.x) - 11.2)))
		road[k] = maxf(road[k], on); snow[k] *= 1.0 - 0.75 * on
	g.lies.road = road; g.lies.snow = snow
	var grain := PackedFloat32Array(); grain.resize(g.h.size()); grain.fill(1.0)
	var it = load("res://scripts/land/baked_land.gd").of(land, {"grain": grain}); it.notes = city.things(land.height); it.notes.water = load("res://scripts/land/features/water.gd").kept(land)
	for c in it.cells: if c[0].get_aabb().get_center().z < 135.0 and absf(c[0].get_aabb().get_center().x + 20.0) < 75.0: c[1] = c[0]      # (the river's bed: any plainer and the banks close over the water)
	for c in it.cells: if c[0].get_aabb().get_center().z > 165.0: c[0] = c[1]                              # (nobody's ever nearer than 100 m to those)
	var near := 0; var plain := 0; for c in it.cells: near += c[0].surface_get_array_index_len(0) / 3; plain += c[1].surface_get_array_index_len(0) / 3
	var size := func(m: ArrayMesh) -> int:
		var n := 0
		for k in m.get_surface_count(): var i := m.surface_get_array_index_len(k); n += (i if i else m.surface_get_array_len(k)) / 3
		return n
	var homes := 0
	for q in it.notes.homes: homes += size.call(q[0]) * q[1].size() / 16; print("CITY home ", size.call(q[0]), " triangles, ", q[1].size() / 16, " of them")
	var rest := 0
	for q in it.notes.one: rest += size.call(q[0])
	var trees := {}
	for k in it.strewn: trees[k] = it.strewn[k].reduce(func(s, q): return s + q[2].size(), 0)
	var error := ResourceSaver.save(it, OUT if OUT else city.FILE, ResourceSaver.FLAG_COMPRESS)
	print("CITY hill ", near, " / ", plain, ", ", it.notes.many, " homes ", homes, ", towers, walls and stairs ", rest, ", ", trees, ", water ", it.notes.water.size()); print("CITY saved ", error, ", ", FileAccess.get_file_as_bytes(OUT if OUT else city.FILE).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)
