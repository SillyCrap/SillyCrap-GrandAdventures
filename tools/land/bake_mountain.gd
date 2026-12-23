extends SceneTree
## The sculpted mountain (sculpt_mountain.py's .bin) as a land the game can put up straight away: assets/land/high_mountain.res.
## Run by tools/land/mountain.sh:  godot --headless --script res://tools/land/bake_mountain.gd -- <sculpted.bin> <survey folder> [strew=0]
const GROUND := preload("res://scripts/land/ground.gd")
const OUT := "res://assets/land/high_mountain.res"
const LAYERS := ["h", "base", "road", "snow", "green", "scree", "wet", "ash", "hidden", "kept", "grain", "open"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args(); var t0 := Time.get_ticks_msec(); var f := FileAccess.open(args[0], FileAccess.READ); var head := f.get_buffer(16).to_int32_array(); var w := head[0]; var d := head[1]; var got := {}
	for n in LAYERS: got[n] = f.get_buffer(w * d * 4).to_float32_array()
	var g = GROUND.new(Vector2(head[2], head[3]), Vector2(w - 1, d - 1) * 2.0, 2.0); g.h = got.h
	var scree: PackedFloat32Array = got.scree; var hidden: PackedFloat32Array = got.hidden
	for i in scree.size(): if scree[i] < hidden[i] * 0.6: scree[i] = -hidden[i]                    # (one number for both: under nought is how much sky's hidden)
	for n in ["road", "snow", "green", "scree", "wet", "ash", "kept"]: g.lies[n] = got[n]
	var order: Dictionary = load("res://scripts/world/mountain_rock.gd").ORDER; var land = load("res://scripts/land/works.gd").new(g, order)
	var open := PackedByteArray(); open.resize(w * d); for i in open.size(): open[i] = int(got.open[i])
	land.set_meta("open", open); var it = load("res://scripts/land/baked_land.gd").of(land, {"grain": got.grain}, not args.has("strew=0")); print("BAKE ", it.cells.size(), " cells after ", Time.get_ticks_msec() - t0, " ms")
	# What the game needs besides: the ground as it was written down (to tell when this is out of date), the rock round the tunnels.
	var hole := FileAccess.get_file_as_bytes(args[1] + "/apron.bin").to_float32_array(); var faces := PackedVector3Array(); for i in range(0, hole.size(), 3): faces.append(Vector3(hole[i], hole[i + 1], hole[i + 2]))
	var written := PackedFloat32Array(); for j in 191: for i in 131: written.append(got.base[((-1000 - head[3]) / 2 + j * 2) * w + (-260 - head[2]) / 2 + i * 2])
	it.notes = {"written": written, "mouths": mouths(land, faces), "open": open}
	var tris := 0; var plain := 0; for c in it.cells: tris += c[0].surface_get_array_index_len(0) / 3; plain += c[1].surface_get_array_index_len(0) / 3
	var many := {}; for k in it.strewn: many[k] = [it.strewn[k].size(), it.strewn[k].reduce(func(s, q): return s + q[2].size(), 0)]
	DirAccess.make_dir_recursive_absolute("res://assets/land"); var error := ResourceSaver.save(it, OUT, ResourceSaver.FLAG_COMPRESS)
	print("BAKE near ", tris, " triangles, plain ", plain, ", strewn ", many); print("BAKE saved ", error, ", ", FileAccess.get_file_as_bytes(OUT).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)


## The rock round a tunnel's mouth, painted like the ground it's part of.
func mouths(land, faces: PackedVector3Array) -> ArrayMesh:
	var g = land.g; var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var a := PackedVector2Array(); var b := PackedVector2Array(); var idx := PackedInt32Array(); var seen := {}
	for p in faces:
		if not seen.has(p):
			seen[p] = v.size(); v.append(p); n.append(g.normal(p.x, p.z)); c.append(Color(g.read(g.layer("road"), p.x, p.z), g.read(g.layer("wet"), p.x, p.z), g.read(g.layer("snow"), p.x, p.z), g.read(g.layer("green"), p.x, p.z))); a.append(Vector2(g.read(g.layer("ash"), p.x, p.z), 0)); b.append(Vector2(0, g.read(g.layer("scree"), p.x, p.z)))
		idx.append(seen[p])
	var made := []; made.resize(Mesh.ARRAY_MAX); made[Mesh.ARRAY_VERTEX] = v; made[Mesh.ARRAY_NORMAL] = n; made[Mesh.ARRAY_COLOR] = c; made[Mesh.ARRAY_TEX_UV] = a; made[Mesh.ARRAY_TEX_UV2] = b; made[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made); return m
