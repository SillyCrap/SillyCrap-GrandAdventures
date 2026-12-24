extends SceneTree
## The sculpted lower slopes (sculpt_lower.py's .bin) as a land the game can put up straight away: assets/land/lower_slopes.res.
## Run by tools/land/lower.sh:  godot --headless --script res://tools/land/bake_lower.gd -- <sculpted.bin> [strew=0]
var OUT := OS.get_environment("SLOPES_OUT") if OS.get_environment("SLOPES_OUT") else "res://assets/land/lower_slopes.res"
const LAYERS := ["h", "base", "road", "snow", "green", "scree", "wet", "ash", "hidden", "kept", "grain", "open"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args(); var t0 := Time.get_ticks_msec(); var f := FileAccess.open(args[0], FileAccess.READ); var head := f.get_buffer(16).to_int32_array(); var w := head[0]; var d := head[1]; var got := {}
	for n in LAYERS: got[n] = f.get_buffer(w * d * 4).to_float32_array()
	var g = load("res://scripts/land/ground.gd").new(Vector2(head[2], head[3]), Vector2(w - 1, d - 1) * 2.0, 2.0); g.h = got.h
	var scree: PackedFloat32Array = got.scree; var hidden: PackedFloat32Array = got.hidden
	for i in scree.size(): if scree[i] < hidden[i] * 0.6: scree[i] = -hidden[i]                    # (one number for both: under nought is how much sky's hidden)
	for n in ["road", "snow", "green", "scree", "wet", "ash", "kept"]: g.lies[n] = got[n]
	var land = load("res://scripts/land/works.gd").new(g, load("res://scripts/world/lower_slopes.gd").ORDER)
	var open := PackedByteArray(); open.resize(w * d); for i in open.size(): open[i] = int(got.open[i])
	var bees = load("res://scripts/bee_cave_passage.gd"); var from: Vector2 = land.g.from; var step: float = land.g.step                # (the way down to the Queen: no rock across it)
	for j in d - 1:
		for i in w - 1:
			for q in 2: if bees.terrain_opening(from.x + (i + (q + 1) / 3.0) * step, from.y + (j + (q + 1) / 3.0) * step): open[j * w + i] |= q + 1
	for j in d - 1:                                                                    # (and at its mouth the bog's floor runs right up to the cave's: nothing of ours between them to trip over)
		for i in w - 1: var x: float = from.x + (i + 0.5) * step; var z: float = from.y + (j + 0.5) * step; if absf(x + 181.0) < 6.0 and z > -138.0 and z < -134.0: open[j * w + i] = 3
	land.set_meta("open", open); var it = load("res://scripts/land/baked_land.gd").of(land, {"grain": got.grain}, not args.has("strew=0")); it.notes = {"written": got.base, "open": open}
	var tris := 0; var plain := 0; for c in it.cells: tris += c[0].surface_get_array_index_len(0) / 3; plain += c[1].surface_get_array_index_len(0) / 3
	var many := {}; for k in it.strewn: many[k] = it.strewn[k].reduce(func(s, q): return s + q[2].size(), 0)
	var error := ResourceSaver.save(it, OUT, ResourceSaver.FLAG_COMPRESS)
	print("BAKE ", it.cells.size(), " cells, near ", tris, " triangles, plain ", plain, ", strewn ", many); print("BAKE saved ", error, ", ", FileAccess.get_file_as_bytes(OUT).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)
