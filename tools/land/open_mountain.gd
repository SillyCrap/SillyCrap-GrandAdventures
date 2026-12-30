extends SceneTree
## Leaves room in the baked high mountain (assets/land/high_mountain.res) for the pieces of land that have been rebuilt by hand (PIECES): scripts/world/falls_land.gd lies half on it.
## Inside the piece its rock, its trees and its snow go; along the edge it goes on a little way under the piece, just below it; and its own heights become the piece's,
## so that whoever asks the mountain how high it is gets the ground that's really there. What they were before stays in notes.before. Not a rock moves anywhere else.
##
##   godot --headless --path . --script res://tools/land/open_mountain.gd -- [whole=<a bake nothing's been opened in>] [out=res://assets/land/high_mountain.res]
##
## tools/land/mountain.sh runs this at the end. Moved the piece's outline? A mountain with a hole in it can't be opened again, so give it a whole one:
##   git show b8d0027a:assets/land/high_mountain.res > /tmp/whole.res      and then      ... -- whole=/tmp/whole.res
## Afterwards run tools/land/lower.sh, which starts on this one's edge.

const FILE := "res://assets/land/high_mountain.res"
const PIECES := ["res://scripts/world/falls_land.gd", "res://scripts/world/city_land.gd", "res://scripts/world/saddle_land.gd", "res://scripts/world/monk_land.gd"]
const FOUR := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const SEAM := -240.0                       # where the lower slopes begin
const TUCK := 1.7                          # how far in its own edge the piece is on top,
const UNDER := 4.2                         # and how far in the rock under it stops


func _initialize() -> void:
	var from := FILE; var out := FILE; var t0 := Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args(): if a.begins_with("whole="): from = a.trim_prefix("whole=")
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.trim_prefix("out=")
	var it: Resource = load(from)
	if it.notes.has("before"): push_error("OPEN there's a hole in this one already: give it a whole mountain (see the top of this file)"); quit(1); return
	var open: PackedByteArray = it.notes.open; var h: PackedFloat32Array = it.h.duplicate(); var before := {}; var shut := 0
	var spare := 0
	for q in it.cells:
		var plain := _shown(q[1], it, open)
		if plain == q[1]: continue
		spare += 1
		if plain != null: q[1] = plain
	print("OPEN ", spare, " cells whose plain mesh went on where the lower slopes are")
	for path in PIECES: load(path)._peak = it.h                    # (they meet it, and each other, where it's still whole)
	for path in PIECES:
		var piece = load(path); var box: Rect2 = piece.BOX; var a := Vector2i(floori((box.position.x - it.from.x) / it.step), floori((box.position.y - it.from.y) / it.step)); var b := Vector2i(ceili((box.end.x - it.from.x) / it.step), mini(ceili((box.end.y - it.from.y) / it.step), it.d - 2))
		var was := PackedFloat32Array(); var rims := {}
		for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1):
			var x: float = it.from.x + i * it.step; var z: float = it.from.y + j * it.step; var k: int = j * it.w + i; was.append(it.h[k]); var far: float = piece.rim(Vector2(x, z)); rims[Vector2i(i, j)] = far
			if far > 1.6: h[k] = piece.ground_y(x, z)
		for j in range(a.y, b.y): for i in range(a.x, b.x): if [rims[Vector2i(i, j)], rims[Vector2i(i + 1, j)], rims[Vector2i(i, j + 1)], rims[Vector2i(i + 1, j + 1)]].min() > UNDER: open[j * it.w + i] = 3; shut += 1
		before[path] = {"at": a, "w": b.x - a.x + 1, "h": was}; var cells: Array[Array] = []; var cut := 0
		for q in it.cells:
			var bb: AABB = q[0].get_aabb(); if not box.intersects(Rect2(bb.position.x, bb.position.z, bb.size.x, bb.size.z)): cells.append(q); continue
			var made := [_cut(q[0], piece), _cut(q[1], piece)]; cut += 1
			if made[0] == null: continue                  # (nothing left of it)
			cells.append([made[0], made[1] if made[1] != null else made[0]])
		print("OPEN ", path.get_file(), ": ", cut, " cells cut, ", it.cells.size() - cells.size(), " gone altogether"); it.cells = cells; var gone := 0; var left := {}
		for n in it.strewn:
			var some := []
			for q in it.strewn[n]:
				var where: Array = q[2]; if where.is_empty(): some.append(q); continue
				var each: int = q[1].size() / where.size(); var row := PackedFloat32Array(); var spots := []
				for i in where.size(): if piece.rim(Vector2(q[1][i * each + 3], q[1][i * each + 11])) < 0.4: row.append_array(q[1].slice(i * each, (i + 1) * each)); spots.append(where[i])
				gone += where.size() - spots.size(); if spots.size() == where.size(): some.append(q)
				elif not spots.is_empty(): some.append([q[0], row, spots])
			left[n] = some
		it.strewn = left; print("OPEN ", gone, " things on it taken away")
	# and nothing of what was strewn on the mountain stands in a hidden gate or on its steps
	var fitted: Array = load("res://scripts/dungeons/dragon_highlake_tread_source.gd").TARGETS.values()      # (four drifts at the Dragon's gate were cut to fit by hand: they stay)
	var swept := 0; var bare: Array = it.order.get("floors", []).duplicate()
	for row: Dictionary in load("res://scripts/dungeons/dungeon_catalog.gd").APPROVED_SITES.values():
		var home: Transform3D = row.surface_world_transform.affine_inverse()
		for q: Vector3 in [Vector3(-2.9, 0, 0.3), Vector3(0, 0, 0.3), Vector3(2.9, 0, 0.3), Vector3(0, 0, 3.4)]: var p: Vector3 = row.surface_world_transform * q; bare.append([Vector2(p.x, p.z), 2.2])      # (nor does any grass grow there later on)
		for n in it.strewn:
			var some := []
			for q in it.strewn[n]:
				var where: Array = q[2]; if where.is_empty(): some.append(q); continue
				var each: int = q[1].size() / where.size(); var kept := PackedFloat32Array(); var spots := []
				for i in where.size():
					var p: Vector3 = home * Vector3(q[1][i * each + 3], q[1][i * each + 7], q[1][i * each + 11])
					if absf(p.x) < 4.9 and p.z > -1.9 and p.z < 5.4 and absf(p.y) < 6.0 and not str(where[i][0]) in fitted: continue
					kept.append_array(q[1].slice(i * each, (i + 1) * each)); spots.append(where[i])
				swept += where.size() - spots.size()
				if spots.size() == where.size(): some.append(q)
				elif not spots.is_empty(): some.append([q[0], kept, spots])
			it.strewn[n] = some
	it.order["floors"] = bare; print("OPEN ", swept, " things swept off the hidden gates' steps")
	it.h = h; it.notes.open = open; it.notes["before"] = before
	var error := ResourceSaver.save(it, out, ResourceSaver.FLAG_COMPRESS); print("OPEN ", shut, " squares; saved ", error, ", ", FileAccess.get_file_as_bytes(out).size() / 1024, " kB, ", Time.get_ticks_msec() - t0, " ms"); quit(0 if error == OK else 1)


## A plain mesh (what's shown from far off) without the squares the mountain leaves to the lower slopes. The near ones never had them.
## (Mount Gloom's crater is still shut from far off: look at it from there before opening that one, SEAM's what leaves it out.)
## It goes in steps of two squares, so where only some of the four are open the others are put in one by one.
static func _shown(m: ArrayMesh, it: Resource, open: PackedByteArray) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var now := PackedInt32Array(); var parts := {}; var middle := m.get_aabb().get_center()
	for t in range(0, idx.size(), 3):
		var mid := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0; mid += Vector3(middle.x - mid.x, 0, middle.z - mid.z).normalized() * 0.2      # (the skirt hangs right on the line between two cells: it's ours)
		var i := clampi(floori((mid.x - it.from.x) / it.step), 0, it.w - 2) & ~1; var j := clampi(floori((mid.z - it.from.y) / it.step), 0, it.d - 2) & ~1; var gone := 0
		if it.from.y + j * it.step < SEAM: now.append_array([idx[t], idx[t + 1], idx[t + 2]]); continue
		for q: Vector2i in FOUR: gone += int(open[mini(j + q.y, it.d - 2) * it.w + mini(i + q.x, it.w - 2)] == 3)
		if gone == 0: now.append_array([idx[t], idx[t + 1], idx[t + 2]])
		elif gone < 4:
			var key := Vector2i(i, j)
			if not parts.has(key): parts[key] = []
			parts[key].append_array([idx[t], idx[t + 1], idx[t + 2]])
	if now.size() == idx.size(): return m
	var wide := {}                                  # (how many numbers each thing it carries has for a point)
	for slot in Mesh.ARRAY_MAX: if a[slot] != null and slot != Mesh.ARRAY_INDEX: wide[slot] = a[slot].size() / v.size()
	for key: Vector2i in parts:
		for q: Vector2i in FOUR:
			var i := key.x + q.x; var j := key.y + q.y
			if i > it.w - 2 or j > it.d - 2 or open[j * it.w + i] == 3: continue
			var from: int = a[Mesh.ARRAY_VERTEX].size()
			for c: Vector2i in FOUR:
				var k: int = (j + c.y) * it.w + i + c.x; var p := Vector3(it.from.x + (i + c.x) * it.step, it.h[k], it.from.y + (j + c.y) * it.step); var like: int = parts[key][0]
				for e: int in parts[key]: if Vector2(v[e].x - p.x, v[e].z - p.z).length() < Vector2(v[like].x - p.x, v[like].z - p.z).length(): like = e
				for slot: int in wide:
					var row = a[slot]
					for n: int in wide[slot]: row.append(row[like * wide[slot] + n])
					if slot == Mesh.ARRAY_VERTEX: row[row.size() - 1] = p
					a[slot] = row
			now.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2])
	return null if now.is_empty() else _packed(a, now)


## What's left of a mesh: what lies inside the piece goes, and what goes on under it is put just below it.
static func _cut(m: ArrayMesh, piece) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var far := PackedFloat32Array(); far.resize(v.size()); var any := false
	for k in v.size():
		far[k] = piece.rim(Vector2(v[k].x, v[k].z)); if far[k] <= TUCK: continue
		any = true; if far[k] < 9.0: v[k].y = minf(v[k].y, piece.ground_y(v[k].x, v[k].z) - 0.22 - 0.25 * (far[k] - TUCK))
	if not any: return m
	var now := PackedInt32Array(); for i in range(0, idx.size(), 3): if minf(far[idx[i]], minf(far[idx[i + 1]], far[idx[i + 2]])) <= UNDER: now.append(idx[i]); now.append(idx[i + 1]); now.append(idx[i + 2])
	if now.is_empty(): return null
	a[Mesh.ARRAY_VERTEX] = v; return _packed(a, now)


static func _packed(a: Array, now: PackedInt32Array) -> ArrayMesh:
	a[Mesh.ARRAY_INDEX] = now; var st := SurfaceTool.new(); st.create_from_arrays(a); st.deindex(); st.index(); var small := st.commit_to_arrays()      # (without the points nobody uses any more)
	small[Mesh.ARRAY_TANGENT] = null; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, small, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return out
