extends SceneTree
## The land round the lower places as it stands without its own rock (scripts/world/lower_slopes.gd left out): how high it is, whose it is,
## what's built on it, hangs over it and runs through it. sculpt_lower.py works from this. Run by tools/land/lower.sh, with OUT=<folder>
const X0 := -320; const X1 := 340; const Z0 := -240; const Z1 := 210
var out_ := OS.get_environment("OUT")
func _initialize(): run.call_deferred()
func save(n: String, a) -> void: var f := FileAccess.open(out_ + "/" + n, FileAccess.WRITE); f.store_buffer(a.to_byte_array()); f.close()
func box(few: PackedFloat32Array, a: AABB) -> void: few.append_array([a.position.x, a.position.y, a.position.z, a.end.x, a.end.y, a.end.z])
func away(a: AABB) -> bool: return a.end.x < X0 or a.position.x > X1 or a.end.z < Z0 or a.position.z > Z1 or a.size.length() < 0.01 or a.position.y > 200.0

func run():
	var MINE = load("res://scripts/world/lower_slopes.gd"); MINE.bare = true
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	for i in 10: await physics_frame
	var L = main.level; var T = L.terrain; var P = load("res://scripts/paths.gd"); var W = load("res://scripts/world/stump_wood.gd"); var TT = load("res://scripts/terrain.gd"); var high: Resource = L.high.rock
	var hf := PackedFloat32Array(); var who := PackedFloat32Array(); var ink := PackedFloat32Array(); var before := PackedFloat32Array()
	var farm = load("res://scripts/world/farm_land.gd"); farm._land = null; farm.old = Callable()        # (the farm's hill was made without the old one under it: here it's this land that comes to meet that)
	var dock = load("res://scripts/world/dock_land.gd"); dock._land = null; dock.old = Callable()          # (and so was Cloud Dock's shelf)
	var west = load("res://scripts/world/pass_land.gd"); west._land = null; west.old = Callable()          # (and the pass)
	var ice = load("res://scripts/world/canyon_land.gd"); ice._land = null; ice.old = Callable()          # (and the canyon)
	var falls = load("res://scripts/world/falls_land.gd"); falls._land = null; falls.old = Callable(); var own := [farm, dock, west, ice, falls]          # (and Two Falls Camp)
	for z in range(Z0, Z1 + 1, 2): for x in range(X0, X1 + 1, 2):       # whose: 0 nobody's, 1 the old land's and so ours now, 2.. the pieces' (5 the farm, 6 Cloud Dock, the pass and any after it), 7 still the old land's, 8 the high mountain's, 9 the hidden wood's
		var y := -999.0; var w := 0.0; var o := -999.0
		if x >= -220 and x <= 160 and z <= 110:
			var piece = null; var n := 0
			for k in TT.SET_IN.size(): if TT.SET_IN[k].covers(x, z): piece = TT.SET_IN[k]; n = k; break
			y = T.ground_y(x, z); o = y if piece == null or not piece.old.is_valid() else piece.old.call(x, z); w = 1.0 if piece == null else 2.0 + mini(n, 4)
			for q in own: if q.BOX.has_point(Vector2(x, z)) and (piece == q or w == 1.0 and q.rim(Vector2(x, z)) > -5.0): o = q.ground_y(x, z); y = o
		elif z <= high.from.y + (high.d - 1) * high.step and x >= high.from.x: y = high.h[roundi((z - high.from.y) / high.step) * high.w + roundi((x - high.from.x) / high.step)]; w = 8.0
		elif W.has(x, z): y = W.ground_y(x, z); w = 9.0
		hf.append(y); who.append(w); before.append(o); ink.append(P.weight(x, z) if w == 1.0 else 0.0)
	save("h.bin", hf); save("who.bin", who); save("ink.bin", ink); save("old.bin", before)
	var row := PackedFloat32Array(); for x in range(X0, X1 + 1, 2): row.append(high.h[roundi((-240 - high.from.y) / high.step) * high.w + roundi((x - high.from.x) / high.step)] if x >= high.from.x else -999.0)
	save("join.bin", row)
	var names := []; var bigs := []; var few := PackedFloat32Array(); var tris := PackedVector3Array()
	var skip := ["Terrain/", "HighMountain/", "SkyDolphins", "Parallax", "DistantRanges", "SkyClouds", "SkyLife", "Skyline", "Mountains/", "Backdrop", "MountGloom", "BearWharf", "JadeMine", "EasternVale", "StumpHome", "CameraWall", "CloudDockRange", "CumulusBanks", "FarHarborAlpineScarp", "BogLand/", "JadeLand/", "LanternLand/", "FarmLand/", "DockLand/", "PassLand/", "IceCanyon/"]      # (those come up to whatever this land does)
	for m in L.find_children("*", "GeometryInstance3D", true, false):
		var q := str(L.get_path_to(m)); if skip.any(func(s): return q.contains(s)) or m is Label3D or m is GPUParticles3D or m is CPUParticles3D or m is Sprite3D or m.is_in_group(&"cloud_bank") or not m.is_inside_tree(): continue
		var mesh: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else m.mesh if m is MeshInstance3D else null
		if mesh == null: continue
		var many: int = m.multimesh.instance_count if m is MultiMeshInstance3D else 1; var bb := mesh.get_aabb(); var faces := PackedVector3Array()
		for i in many:
			var x: Transform3D = m.global_transform * m.multimesh.get_instance_transform(i) if m is MultiMeshInstance3D else m.global_transform; var a: AABB = x * bb
			if away(a): continue
			if maxf(a.size.x, a.size.z) < 5.0: box(few, a); names.append(q); continue
			if faces.is_empty(): faces = mesh.get_faces()
			if faces.is_empty(): continue
			tris.append_array(x * faces); bigs.append("%s %d %s" % [q, faces.size() / 3, a])
	for c in L.find_children("*", "CollisionShape3D", true, false):
		var q := str(L.get_path_to(c)); if c.shape == null or c.disabled or c.shape is HeightMapShape3D or c.shape is WorldBoundaryShape3D or skip.any(func(s): return q.contains(s)) or c.get_parent() is Area3D or c.get_parent().is_in_group("invisible_traversal_wall"): continue
		var a: AABB = c.global_transform * c.shape.get_debug_mesh().get_aabb(); if away(a): continue
		if a.size.y > 80.0: continue
		if maxf(a.size.x, a.size.z) < 5.0: box(few, a); names.append("#" + q); continue
		var fs := PackedVector3Array(); if c.shape is ConcavePolygonShape3D: fs = c.shape.get_faces()
		elif c.shape is BoxShape3D: var bm := BoxMesh.new(); bm.size = c.shape.size; fs = bm.get_faces()
		if fs.is_empty(): box(few, a); names.append("#" + q); continue
		tris.append_array(c.global_transform * fs); bigs.append("#%s %d %s" % [q, fs.size() / 3, a])
	save("few.bin", few); save("tris.bin", tris)
	for n in [["names.txt", names], ["big.txt", bigs], ["floors.txt", T.floors.map(func(q): return "%.2f %.2f %.2f %.2f %.2f" % [q[0], q[1], q[2], q[3], q[4]])]]: var f := FileAccess.open(out_ + "/" + n[0], FileAccess.WRITE); f.store_string("\n".join(n[1])); f.close()
	var J = load("res://scripts/jade_bores.gd"); var bore := PackedVector3Array()
	for route in [J.DESCENT, J.CLIFF, J.GLOOM, J.SECRET.WEST, J.SECRET.EAST, J.FALLS.ROCK, J.FALLS.TRACK, J.MARKET.PASSAGE, J.SOUTH_WET.KNOTS]: bore.append_array(J.line(route))
	save("bores.bin", bore)
	var ways := PackedFloat32Array()                 # the dolphins' ways: no ridge may stand in them (x, y, z, how far round)
	for boat in L.find_children("*", "Node", true, false):
		if boat.has_method("circuit_point") and boat.get("stops") != null:
			for leg in boat.stops.size(): for i in 201: var p: Vector3 = boat.circuit_point(leg, i / 200.0); ways.append_array([p.x, p.y - 24.0, p.z, 20.0])
		if boat.has_method("_far_course"):
			for pod in boat._pods: for i in 400: var p: Vector3 = boat._far_course(pod, i * TAU / 400.0); ways.append_array([p.x, p.y - 16.0, p.z, 24.0])
		if boat.has_method("_dolphin_course"):
			for lane in 3: for i in 200: var p: Vector3 = boat.global_transform * boat._dolphin_course(i * TAU / 200.0, lane) if boat is Node3D else boat._dolphin_course(i * TAU / 200.0, lane); ways.append_array([p.x, p.y - 12.0, p.z, 14.0])
	save("ways.bin", ways); print("SURV few ", few.size() / 6, " tris ", tris.size() / 3, " ways ", ways.size() / 4); quit()
