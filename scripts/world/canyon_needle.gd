extends RefCounted
## The needle in the middle of the chasm (docs/ice-canyon.md): a rock with a town of birdhouses hung on it. A deck at the level of the two bridges, a walk that winds round the rock to
## a second one and on to the lookout at the top, and wherever there was a hand's breadth of wall left, a house: crooked, patched, with a round front door and a perch. The
## chicks who live here dropped out of Boot Camp. canyon_place.gd puts it up; canyon_folk.gd says who's in.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const LEDGE := preload("res://scripts/buildings/ledge.gd")
const BOARDWALK := preload("res://scripts/buildings/boardwalk.gd")
const PLACE := {"rock": 0.6, "snow": 0.8, "cold": 0.9, "wind": 0.6, "green": 0.1}

const LOW := Vector2(-7.0, -124.4)                       # the middle of the rock up to where the bridges come in,
const HIGH := Vector2(-8.9, -124.2)                      # and from there up
const DECK := 8.45
const BALCONY := [Vector2(-2.6, -120.6), Vector2(0.4, -120.6), Vector2(2.2, -122.4), Vector2(2.2, -125.4), Vector2(0.6, -127.0), Vector2(-2.6, -127.0)]       # beside what's level on the rock itself
const SHELF := 15.45
const LANDING := [Vector2(-7.6, -119.0), Vector2(-5.2, -119.0), Vector2(-4.4, -120.4), Vector2(-4.4, -123.2), Vector2(-5.4, -124.2), Vector2(-7.4, -124.2)]
const CORNER := 10.95
const HALFWAY := [Vector2(-12.6, -130.6), Vector2(-14.2, -127.0), Vector2(-16.4, -127.6), Vector2(-16.6, -129.6), Vector2(-14.6, -131.2)]                       # where the yurts' bridge comes in, on the way up
const ROUND := [Vector3(-5.0, 8.47, -127.6), Vector3(-6.6, 8.75, -128.7), Vector3(-10.0, 9.7, -129.0), Vector3(-13.4, 10.9, -127.4), Vector3(-14.6, 11.8, -124.0), Vector3(-13.4, 12.9, -120.6), Vector3(-10.2, 14.1, -118.8), Vector3(-7.4, 15.45, -119.4)]
const ON_UP := [Vector3(-6.4, 15.45, -122.4), Vector3(-5.9, 16.3, -125.2), Vector3(-7.2, 17.4, -128.0), Vector3(-10.0, 18.4, -129.2), Vector3(-12.9, 19.5, -127.9), Vector3(-14.0, 20.6, -125.0), Vector3(-13.2, 21.6, -122.6), Vector3(-10.6, 22.1, -122.9)]
## The houses: [which side (degrees; 0 looks south, 90 east), how high its floor is, how far out the rock comes there, wide, high, deep, whose it is]
const NESTS := [
	[20.0, 9.7, 3.1, 1.7, 1.7, 1.3, ""], [95.0, 11.3, 2.3, 1.9, 1.9, 1.5, "NO SERGEANTS"], [128.0, 11.0, 2.8, 1.4, 1.5, 1.2, ""], [166.0, 12.7, 3.1, 1.6, 1.8, 1.3, ""], [202.0, 14.3, 3.2, 1.5, 1.6, 1.2, "OUT (FALLING)"],
	[242.0, 14.7, 2.9, 1.8, 1.7, 1.3, ""], [288.0, 16.6, 1.9, 1.3, 1.5, 1.2, ""], [335.0, 15.5, 0.6, 2.3, 2.1, 1.9, "SCORES"], [5.0, 18.0, 1.2, 1.5, 1.6, 1.2, ""], [62.0, 19.2, 1.0, 1.4, 1.7, 1.2, "HIGHEST BIDDER"]]
const BELOW := [[10.0, 5.0, 4.5, 1.9, 1.8, 1.4, ""], [345.0, 2.4, 4.1, 1.5, 1.6, 1.2, "MIND THE STEP"], [32.0, 0.0, 4.2, 1.6, 1.7, 1.3, ""], [318.0, 5.7, 5.2, 1.5, 1.5, 1.2, ""], [200.0, 4.5, 3.9, 1.8, 1.8, 1.3, ""], [172.0, 1.3, 3.4, 1.4, 1.6, 1.2, "BASEMENT"]]

const GRID := 0.4
static var _top := PackedFloat32Array(); static var _from := Vector2.ZERO; static var _w := 0


## How high the rock is there (its top, wherever that is).
static func bed(x: float, z: float) -> float:
	if _top.is_empty(): _raster()
	var i := roundi((x - _from.x) / GRID); var j := roundi((z - _from.y) / GRID); return _top[j * _w + i] if i >= 0 and i < _w and j >= 0 and j * _w + i < _top.size() else -60.0


## The rock itself, for whatever has to be propped against it.
static func rock() -> TriangleMesh:
	var it := TriangleMesh.new(); it.create_from_faces(load("res://assets/models/ice_canyon/needle_solid.res").get_faces()); return it


static func _raster() -> void:
	var f: PackedVector3Array = load("res://assets/models/ice_canyon/needle_solid.res").get_faces(); var box := AABB(f[0], Vector3.ZERO)
	for v in f: box = box.expand(v)
	_from = Vector2(box.position.x, box.position.z); _w = ceili(box.size.x / GRID) + 1; var d := ceili(box.size.z / GRID) + 1; _top.resize(_w * d); _top.fill(-60.0)
	for k in range(0, f.size(), 3):
		var a := f[k]; var b := f[k + 1]; var c := f[k + 2]; var area := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z); if absf(area) < 0.0001: continue
		for j in range(maxi(ceili((minf(a.z, minf(b.z, c.z)) - _from.y) / GRID), 0), mini(floori((maxf(a.z, maxf(b.z, c.z)) - _from.y) / GRID), d - 1) + 1):
			for i in range(maxi(ceili((minf(a.x, minf(b.x, c.x)) - _from.x) / GRID), 0), mini(floori((maxf(a.x, maxf(b.x, c.x)) - _from.x) / GRID), _w - 1) + 1):
				var x := _from.x + i * GRID; var z := _from.y + j * GRID; var u := ((x - a.x) * (c.z - a.z) - (c.x - a.x) * (z - a.z)) / area; var v := ((b.x - a.x) * (z - a.z) - (x - a.x) * (b.z - a.z)) / area
				if u > -0.001 and v > -0.001 and u + v < 1.001: _top[j * _w + i] = maxf(_top[j * _w + i], a.y + (b.y - a.y) * u + (c.y - a.y) * v)


static func build(place: Node3D, live: bool) -> void:
	var o := {"bed": bed, "heart": HIGH, "place": PLACE, "age": 0.6, "rock": rock()}; var its_rock: TriangleMesh = o.rock; var made: Dictionary = place.made
	made["Balcony"] = LEDGE.put(place, BALCONY, DECK, o.merged({"heart": LOW, "open": [5, 4], "lamps": 3, "seed": 3, "name": "Balcony"}))
	made["Landing"] = LEDGE.put(place, LANDING, SHELF, o.merged({"open": [4, 5, [0, 0.0, 2.4], [2, 0.0, 1.9]], "lamps": 0, "seed": 5, "name": "Landing"}))
	made["Halfway"] = LEDGE.put(place, HALFWAY, CORNER, o.merged({"open": [0, 3], "lamps": 2, "seed": 8, "name": "Halfway"}))
	made["Round"] = BOARDWALK.lay(place, ROUND, {"bed": bed, "cliff": true, "heart": HIGH, "rock": its_rock, "wide": 2.1, "seed": 6, "wander": 0.06, "lamps": 7.0, "place": PLACE, "age": 0.55, "open": [[0.0, 1.4], [8.4, 12.2, -1], [21.5, 40.0, -1]]})
	made["OnUp"] = BOARDWALK.lay(place, ON_UP, {"bed": bed, "cliff": true, "heart": HIGH, "rock": its_rock, "wide": 2.2, "seed": 9, "wander": 0.05, "lamps": 7.0, "place": PLACE, "age": 0.6, "open": [[0.0, 1.0], [21.0, 40.0]]})
	for set_ in [[NESTS, HIGH], [BELOW, LOW]]:
		for i in set_[0].size():
			var n: Array = set_[0][i]; var a := deg_to_rad(n[0]); var way := Vector2(sin(a), cos(a)); var p: Vector2 = set_[1] + way * n[2]; var low: bool = set_[1] == LOW
			var it: Node3D = place._piece("nest %d %d" % [int(low), i], _nest.bind(Vector3(n[3], n[4], n[5]), i + (7 if low else 0)), Vector3(p.x, n[1], p.y), n[0], "Nest%s%d" % ["Low" if low else "", i], 110.0, {"seed": 11 + i * 5 + (40 if low else 0)})
			if n[6] != "": _says(it, n[6], Vector3(0, n[4] * 0.93, n[5] + 0.10))
	_ladders(place); _lookout(place); _strings(place, live)


static func _says(on: Node3D, text: String, at: Vector3, size := 0.0024) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = Color("f0dfb8"); l.position = at; l.visibility_range_end = 30.0; l.double_sided = false; on.add_child(l)


## A house: its back in the rock at the origin, its floor at 0, and the front door a hole you fly in at.
static func _nest(s, r: RandomNumberGenerator, look: Dictionary, p, size: Vector3, which: int) -> void:
	var w := size.x; var h := size.y; var d := size.z; var was: Transform3D = s.at; var tilt := r.randf_range(-0.055, 0.055); s.at = was * Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, r.randf_range(-0.02, 0.03)), Vector3.ZERO)
	var boards := ["wood", "wood", "bark", "under", "trim", ["red_paint", "blue_paint", "cream", "pink_paint"][which % 4], ["cream", "blue_paint", "red_paint"][which % 3]]; var half := w * 0.5
	for x in [-half + 0.14, half - 0.14]: s.beam(Vector3(x, -0.16, -0.7), Vector3(x, -0.16, d + 0.42), 0.13, 0.15, "bark"); s.beam(Vector3(x, -0.18, d * 0.86), Vector3(x, -0.18 - d * 1.05, -0.12), 0.11, 0.11, "bark")
	var n := maxi(4, roundi((d + 1.0) / 0.26)); for i in n: s.another(); s.box(Vector3(w + 0.26 + r.randf() * 0.14, 0.06, (d + 1.0) / n - 0.02), Vector3(r.randf_range(-0.04, 0.04), -0.05, -0.6 + (i + 0.5) * (d + 1.0) / n), ["floor", "wood", "under"][r.randi() % 3])
	# its sides, board by board
	for e in [-1.0, 1.0]:
		var z := -0.6
		while z < d - 0.02: var b := minf(r.randf_range(0.16, 0.30), d - z); s.another(); s.box(Vector3(0.06, h + r.randf() * 0.05, b - 0.012), Vector3(e * half + r.randf_range(-0.012, 0.012), h * 0.5, z + b * 0.5), boards[r.randi() % boards.size()] if r.randf() < 0.6 else "wood"); z += b
	for e in [-1.0, 1.0]: s.box(Vector3(0.13, h + 0.1, 0.13), Vector3(e * half, h * 0.5, d), "bark")
	# the front, with the hole in it; dark inside, and somebody's lamp on
	var rad := minf(w, h) * 0.27; var hole := Vector2(r.randf_range(-0.08, 0.08), h * 0.50); var front: String = ["wood", "blue_paint", "cream", "red_paint", "wood", "trim"][which % 6]; var up: Transform3D = s.at
	s.at = up * Transform3D(Basis.IDENTITY, Vector3(0, 0, d)); PIECES._round_hole(s, Vector3(w, h, 0.07), hole, rad, front); s.at = up
	s.box(Vector3(w - 0.1, h - 0.1, 0.03), Vector3(0, h * 0.5, d - 0.62), "paper"); s.box(Vector3(w - 0.1, 0.05, 0.6), Vector3(0, hole.y - rad - 0.05, d - 0.32), "straw"); s.lamp(Vector3(hole.x, hole.y, d + 0.5))
	var nest := PackedVector3Array(); for turn in 3:
		nest.clear(); for i in 21: var a := TAU * i / 20.0; var q := rad + 0.035 + 0.03 * turn + r.randf_range(-0.016, 0.016); nest.append(Vector3(hole.x + cos(a) * q, hole.y + sin(a) * q, d + 0.05 + 0.02 * r.randf()))
		s.tube(nest, 0.030, ["straw", "bark", "straw"][turn], 5)
	for k in (0 if s.low else 26): var a := r.randf() * TAU; var q := Vector3(hole.x + cos(a) * (rad + 0.06), hole.y + sin(a) * (rad + 0.06), d + 0.07); s.leaf(q, q + Vector3(cos(a + r.randf_range(-1.0, 1.0)), sin(a + r.randf_range(-1.0, 1.0)), r.randf() * 0.5) * r.randf_range(0.10, 0.20), 0.022, "straw")
	for i in 2: var y := h * (0.10 if i == 0 else 0.86); s.beam(Vector3(-half, y, d + 0.05), Vector3(half, y + r.randf_range(-0.04, 0.04), d + 0.05), 0.09, 0.045, "bark")
	s.tube(PackedVector3Array([Vector3(hole.x - 0.05, hole.y - rad - 0.16, d - 0.05), Vector3(hole.x, hole.y - rad - 0.17, d + 0.52)]), 0.035, "bark", 7)            # the perch
	# the roof: whatever there was to nail on
	var over := 0.30; var rise := w * r.randf_range(0.36, 0.52); var eaves := h - 0.02; var long := d + 0.6 + over + 0.10; var skins := [["red_paint", "wood", "under"], ["blue_paint", "wood", "bark"], ["copper", "bronze", "wood"], ["straw", "straw", "straw"], ["wood", "cream", "under"]][which % 5] as Array
	for e in [-1.0, 1.0]:
		var foot := Vector2(e * (half + over), eaves - rise * over / half * 0.55); var top := Vector2(0.0, eaves + rise); var run := foot.distance_to(top); var lie := atan2(top.y - foot.y, (top.x - foot.x)); var rows := maxi(3, roundi(run / 0.34))
		for i in rows:
			var c := foot.lerp(top, (i + 0.5) / rows); var z := -0.6
			while z < d + over - 0.02: var b := minf(r.randf_range(0.3, 0.75), d + over - z); s.another(); s.box(Vector3(run / rows + 0.09, 0.045, b - 0.01), Vector3(c.x, c.y + 0.02, z + b * 0.5), skins[r.randi() % 3], Basis(Vector3.BACK, lie + 0.10 * (1.0 if e < 0.0 else -1.0) + r.randf_range(-0.02, 0.02)) * Basis(Vector3.UP, r.randf_range(-0.03, 0.03))); z += b
		s.beam(Vector3(foot.x, foot.y - 0.02, d + over), Vector3(0, top.y - 0.02, d + over), 0.13, 0.05, "bark"); s.tri(Vector3(-half, eaves - 0.02, d), Vector3(half, eaves - 0.02, d), Vector3(0, eaves + rise, d), front)
		if p.snow > 0.05: var mid := foot.lerp(top, 0.52); s.cushion(Vector2(run * 0.98, long), Vector3(mid.x, mid.y + 0.05, d + over - long * 0.5), 0.09 + 0.16 * p.snow, Basis(Vector3.BACK, atan2(top.y - foot.y, absf(top.x - foot.x)) * (1.0 if e < 0.0 else -1.0)))
	s.tube(PackedVector3Array([Vector3(0, eaves + rise + 0.03, -0.6), Vector3(0, eaves + rise + 0.03, d + over + 0.05)]), 0.05, "bark", 7)
	# and what makes it theirs
	if which % 3 == 0: s.tube(PackedVector3Array([Vector3(half - 0.2, h, 0.1), Vector3(half - 0.2, eaves + rise + 0.32, 0.1), Vector3(half - 0.12, eaves + rise + 0.46, 0.1)]), 0.075, "bronze", 9); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.02, 0.13), Vector2(0, 0.13)]), Vector3(half - 0.10, eaves + rise + 0.50, 0.1), "bronze", 10); s.socket("smoke", Vector3(half - 0.10, eaves + rise + 0.6, 0.1))
	var here: Transform3D = s.at; var arm := Vector3((-1.0 if which % 2 else 1.0) * (half + 0.02), h * 0.86, d + 0.10); s.beam(arm - Vector3(0, 0, 0.1), arm + Vector3(0, 0.03, 0.42), 0.05, 0.05, "wood"); s.at = here * Transform3D(Basis.IDENTITY, arm + Vector3(0, 0, 0.36)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.3, 0.46, 0.3), r, look.merged({"lantern": "red_lantern" if which % 2 else "lantern"}, true)); s.at = here
	if which % 4 == 1: s.box(Vector3(0.62, 0.40, 0.05), Vector3(half + 0.06, h * 0.52, d * 0.45), "paper", Basis(Vector3.UP, PI * 0.5)); s.box(Vector3(0.05, 0.05, 0.74), Vector3(half + 0.07, h * 0.52 + 0.22, d * 0.45), "bark"); s.box(Vector3(0.24, 0.10, 0.70), Vector3(half + 0.16, h * 0.52 - 0.27, d * 0.45), "red_paint")
	s.solid(Vector3(w + 0.1, h + 0.1, d + 0.5), Vector3(0, h * 0.5, (d - 0.5) * 0.5)); s.solid(Vector3(w * 0.6, rise * 0.9, d + 0.4), Vector3(0, h + rise * 0.4, (d - 0.4) * 0.5)); s.at = was


## From one house to the next down where there's no walk. Nobody who's heavier than a chick should.
static func _ladders(place: Node3D) -> void:
	# Only a native ready scene with the original current author constants.
	# If unavailable, late, or inconsistent, the same source builder below
	# remains authoritative. Never delay physical publication for decoration.
	if place.has_method("take_ladder_scene"):
		var scene:Node3D=place.take_ladder_scene()
		if scene!=null:
			var use:=_attach_ladders(place,scene)
			scene.free()
			if use:return
	for q in [[BELOW[0], BELOW[1], LOW], [BELOW[1], BELOW[2], LOW], [BELOW[4], BELOW[5], LOW], [NESTS[3], NESTS[4], HIGH], [NESTS[8], NESTS[0], HIGH]]:
		var ends := []
		for k in 2: var n: Array = q[k]; var a := deg_to_rad(n[0]); var way := Vector2(sin(a), cos(a)); var c: Vector2 = q[2] + way * (n[2] + n[5] + 0.30); var side: Vector2 = way.orthogonal() * (n[3] * 0.5 + 0.02) * (1.0 if (k == 0) == (sin(deg_to_rad(q[1][0] - q[0][0])) < 0.0) else -1.0); ends.append(Vector3(c.x + side.x, n[1] - 0.05, c.y + side.y))
		place._piece("rope ladder %d" % int(q[0][0]), _ladder.bind(ends[1] - ends[0]), ends[0], 0.0, "RopeLadder", 60.0)


# Script-free ladder visuals are authored with the original Maker.own
# builder. Restore its shared live weather/wind/surrounding material and
# original direct child/made identity; no serialized script references.
static func _attach_ladders(place:Node3D,scene:Node3D)->bool:
	if scene.get_script()!=null or scene.get_child_count()!=5 or scene.get_meta("schema",0)!=1:return false
	if scene.get_meta("author_constants","")!=var_to_bytes([NESTS,BELOW,LOW,HIGH]).hex_encode().sha256_text():return false
	var mat:Material=MAKER.surface(MAKER.roll({"style":"dock","seed":5,"place":PLACE}))
	for child in scene.get_children():
		if not child is Node3D or child.get_script()!=null or not child.transform.is_finite() or child.get_child_count()!=3 or not child.get_meta("sockets",{}).is_empty():return false
		for name_ in ["Near","Far","Shade"]:
			var m=child.get_node_or_null(name_)
			if not m is MeshInstance3D or m.get_script()!=null or m.get_child_count()!=0 or m.mesh==null or m.mesh.get_surface_count()!=1:return false
			var original:Material=m.mesh.surface_get_material(0)
			if not original is ShaderMaterial or original.shader!=mat.shader:return false
	for child in scene.get_children():
		for m in child.get_children():
			m.mesh.surface_set_material(0,mat)
			m.owner=null
		child.owner=null
		scene.remove_child(child)
		child.name="RopeLadder"
		place.add_child(child)
		place.made["RopeLadder"]=child
	return true


static func _ladder(s, r: RandomNumberGenerator, _look, _p, to: Vector3) -> void:
	var flat := Vector3(to.x, 0, to.z); var side := (flat.normalized() if flat.length() > 0.4 else Vector3.RIGHT).cross(Vector3.UP) * 0.19; var long := to.length(); var n := maxi(3, roundi(long / 0.34)); var on := func(t: float) -> Vector3: return to * t - Vector3.UP * 0.10 * long * 4.0 * t * (1.0 - t) * flat.length() / long
	for e in [-1.0, 1.0]:
		var line := PackedVector3Array(); for i in 13: line.append(on.call(i / 12.0) + side * e)
		s.tube(line, 0.018, "rope", 5)
	for i in n: var c: Vector3 = on.call((i + 0.5) / n); s.another(); s.beam(c - side * 1.2 + Vector3.UP * r.randf_range(-0.02, 0.02), c + side * 1.2, 0.05, 0.03, "wood")


## The top: a floor, a roof on four poles, a bell for when somebody's coming, two megaphones for when somebody's falling, and a flag.
static func _lookout(place: Node3D) -> void:
	var at := Vector3(-10.1, 22.08, -125.1); place.made["Lookout"] = place._piece("needle's lookout", _crow, at, -30.0, "Lookout", 160.0, {"tiles": "red"}); _says(place.made["Lookout"], "GRAVITY WATCH", Vector3(0, 2.42, 1.62), 0.0034)


static func _crow(s, r: RandomNumberGenerator, look: Dictionary, p) -> void:
	for i in 11: s.another(); s.box(Vector3(3.5 + r.randf() * 0.16, 0.07, 0.30), Vector3(r.randf_range(-0.05, 0.05), -0.04, -1.6 + i * 0.32), ["floor", "wood", "under"][r.randi() % 3])
	s.solid(Vector3(3.4, 0.3, 3.4), Vector3(0, -0.15, 0))
	for x in [-1.45, 0.0, 1.45]: s.beam(Vector3(x, -0.16, -1.7), Vector3(x, -0.16, 1.7), 0.14, 0.16, "bark")
	for x in [-1.5, 1.5]: for z in [-1.5, 1.5]:
		s.tube(PackedVector3Array([Vector3(x, -1.4, z), Vector3(x * 0.99, 1.2, z), Vector3(x * 0.95, 2.72, z * 0.95)]), 0.085, "bark", 8); s.solid(Vector3(0.24, 2.6, 0.24), Vector3(x, 1.2, z))
	for e in [-1.0, 1.0]:                                                      # rails, all but where you come up
		for y in [0.5, 0.98]: s.tube(PackedVector3Array([Vector3(e * 1.5, y, -1.5), Vector3(e * 1.52, y - 0.05, 0), Vector3(e * 1.5, y, 1.5)]), 0.028, "rope", 6)
		if e < 0.0: for y in [0.5, 0.98]: s.tube(PackedVector3Array([Vector3(-1.5, y, e * 1.5), Vector3(0, y - 0.05, e * 1.52), Vector3(1.5, y, e * 1.5)]), 0.028, "rope", 6)
		s.solid(Vector3(0.12, 1.1, 3.0), Vector3(e * 1.52, 0.5, 0)); s.beam(Vector3(e * 1.75, 2.66, -1.75), Vector3(e * 1.75, 2.66, 1.75), 0.12, 0.14, "post"); s.beam(Vector3(-1.75, 2.60, e * 1.45), Vector3(1.75, 2.60, e * 1.45), 0.12, 0.14, "post")
	s.solid(Vector3(3.0, 1.1, 0.12), Vector3(0, 0.5, -1.52)); s.box(Vector3(1.75, 0.34, 0.05), Vector3(0, 2.42, 1.57), "door")
	PIECES._little_roof(s, 4.4, 4.0, 2.76); s.solid(Vector3(3.6, 0.5, 1.6), Vector3(0, 3.0, 0)); if p.snow > 0.05: for e in [-1.0, 1.0]: s.cushion(Vector2(3.9, 1.6), Vector3(0, 3.12, e * 0.95), 0.13 + 0.12 * p.snow, Basis(Vector3.RIGHT, e * 0.26))
	s.tube(PackedVector3Array([Vector3(0, 3.1, 0), Vector3(0.05, 5.7, 0)]), 0.045, "bark", 7); s.hang(5.6, 0.05, 0.6)                                                      # the flag: a boot, crossed out
	var rows := []
	for j in 7:
		var row := PackedVector3Array(); for i in 9: var u := i / 8.0; row.append(Vector3(0.05 + u * 1.5, 4.55 + j / 6.0 * 1.0 - 0.10 * u, 0.12 * sin(u * 5.0 + j * 0.4) * u))
		rows.append(row)
	s.sheet(rows, "red_paint"); s.sheet(rows, "red_paint", true); s.unhang()
	for e in [-1.0, 1.0]:                                                      # megaphones, both ways off
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, 0.5 * e + (0.0 if e > 0.0 else PI)) * Basis(Vector3.RIGHT, 0.28), Vector3(1.05 * e, 1.18, 1.35 * e)); s.beam(Vector3(0, -1.1, 0), Vector3(0, -0.12, 0), 0.07, 0.07, "bark"); s.at = s.at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		s.turned(PackedVector2Array([Vector2(0.05, -0.34), Vector2(0.075, -0.30), Vector2(0.09, 0.0), Vector2(0.16, 0.30), Vector2(0.34, 0.62), Vector2(0.36, 0.63), Vector2(0.33, 0.61), Vector2(0.14, 0.28), Vector2(0.03, 0.0)]), Vector3.ZERO, "copper", 16); s.at = was
	var b: Transform3D = s.at; s.at = b * Transform3D(Basis.IDENTITY, Vector3(-0.8, 2.58, -0.4)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.36, 0.55, 0.36), r, look); s.at = b; s.lamp(Vector3(-0.8, 2.0, -0.4))


## Lanterns, flags and somebody's washing, from house to house and over to the banks.
static func _strings(place: Node3D, _live: bool) -> void:
	var JOINS = load("res://scripts/buildings/joins.gd"); var o := {"style": "dock", "place": PLACE}; var top := Vector3(-8.7, 24.7, -123.7)
	for q in [[top, Vector3(-13.4, 13.4, -108.6), "prayer_flags", 3], [Vector3(-11.5, 24.7, -126.5), Vector3(-20.5, 14.6, -141.6), "prayer_flags", 5], [top, Vector3(18.8, 17.2, -104.2), "prayer_flags", 9], [Vector3(2.1, 10.5, -125.3), Vector3(2.0, 11.0, -136.6), "lanterns", 4], [Vector3(0.4, 10.5, -120.7), Vector3(2.6, 11.0, -109.8), "lanterns", 6],
			[Vector3(-6.2, 13.0, -124.4), Vector3(-9.6, 13.9, -127.6), "washing", 7], [Vector3(-8.4, 7.4, -119.4), Vector3(-4.9, 5.4, -119.2), "washing", 8]]: place.add_child(JOINS.string(MAKER, q[0], q[1], q[2], q[3], o))
