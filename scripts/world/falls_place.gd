extends Node3D
## Two Falls Camp (docs/two-falls-camp.md): what stands on falls_land.gd.
const LAND := preload("res://scripts/world/falls_land.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const AT := "res://assets/models/two_falls/"
const ROCKS := preload("res://scripts/land/rocks.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const CAMP := preload("res://scripts/world/falls_camp.gd")
const PLACE := {"rock": 0.6, "snow": 0.8, "cold": 0.9, "wind": 0.6, "green": 0.1}
## The way over, in three goes: on legs from the brink to the rock in the middle, round that on its ledge, and under a roof, because of the spray, to the far bank.
const TRESTLE := [Vector3(37.8, LAND.DOORSTEP + 0.03, -245.6), Vector3(50.3, LAND.BRINK + 0.03, -249.5)]
const COVERED := [Vector3(70.8, LAND.BANK + 0.03, -250.1), Vector3(82.3, LAND.BANK + 0.03, -256.4)]
var made := {}


func build(_level: Node, live := true) -> Node3D:
	name = "TwoFallsCamp"
	if live: var earth: Node3D = LAND.land().build(); earth.name = "FallsLand"; add_child(earth)
	_sculpted(); _brink(); _crossing(); CAMP.build(self, live)
	if live: made["Gold"] = GoldNugget.new().build(Vector3(LAND.PILLAR.x, LAND.TOP + 0.5, LAND.PILLAR.y)); add_child(made["Gold"])      # (for whoever went to the top)
	return self


func _piece(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 60.0, more := {}) -> Node3D:
	var o := {"style": "dock", "seed": 5, "place": PLACE}; o.merge(more, true); var n := MAKER.own("falls " + key, o, draw, far); n.name = called; n.position = at; n.rotation.y = deg_to_rad(turn); add_child(n); made[called] = n; return n


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)


func _crossing() -> void:
	var body := StaticBody3D.new(); body.name = "Crossing"; body.add_to_group("land"); add_child(body); made["Crossing"] = body; var bed := func(x: float, z: float) -> float: return LAND.ground_y(x, z)
	made["Trestle"] = load("res://scripts/buildings/trestle.gd").put(body, TRESTLE[0], TRESTLE[1], {"bed": bed, "wide": 3.4, "seed": 4, "place": PLACE})
	made["Covered"] = load("res://scripts/buildings/covered_bridge.gd").put(body, COVERED[0], COVERED[1], {"wide": 3.6, "seed": 6, "place": PLACE, "names": ["THREE LANTERN CITY", "TWO FALLS CAMP (TEA)"]})
	made["Winding"] = load("res://scripts/buildings/boardwalk.gd").lay(body, winding(), {"bed": bed, "cliff": true, "heart": LAND.PILLAR, "wide": 2.2, "seed": 5, "wander": 0.05, "lamps": 7.0, "place": PLACE, "age": 0.4, "open": [[0.0, 1.6], [21.0, 40.0]]})


## Up from the ledge's far end, round the back of the rock, where the big fall is, to the top.
static func winding() -> Array:
	var out := []; for i in 10: var t := i / 9.0; var a := -PI * (0.07 + 0.78 * t); var far := 8.0 + 0.8 * sin(PI * minf(t * 1.6, 1.0)) - 0.7 * t; out.append(Vector3(LAND.PILLAR.x + cos(a) * far, LAND.BANK + 0.03 + (LAND.TOP - LAND.BANK) * smoothstep(0.0, 1.0, t * 0.92 + 0.04) if t > 0.0 and t < 1.0 else (LAND.BANK + 0.03 if t < 0.5 else LAND.TOP + 0.03), LAND.PILLAR.y + sin(a) * far))
	var last := -PI * 0.90; out.append(Vector3(LAND.PILLAR.x + cos(last) * 4.4, LAND.TOP + 0.03, LAND.PILLAR.y + sin(last) * 4.4)); return out


static var _ice: ShaderMaterial
static var _rock: ShaderMaterial
## The same stone as the land's.
static func rock() -> ShaderMaterial:
	if _rock == null: _rock = load("res://scripts/land/skin.gd").material(LAND.HOW, "", false, {"climate": true}); load("res://scripts/land/tread.gd").tell(_rock)
	return _rock


static func ice() -> ShaderMaterial:
	if _ice == null: _ice = preload("res://scripts/world/canyon_place.gd").ice().duplicate(); _ice.set_shader_parameter("fell", 1.0)
	return _ice


## The fall that froze, and the ice the running one's spray has put on the rock beside it.
func _sculpted() -> void:
	for name_ in ["still", "spray", "pillar", "hollow"]:
		var body := StaticBody3D.new(); body.name = "Ground_" + name_; body.add_to_group("land"); add_child(body); made[name_] = body
		var c := CollisionShape3D.new(); c.shape = load(AT + name_ + "_solid.res"); body.add_child(c)
		for light in [false, true]:
			if FINE.lite and not light: continue
			for q in load(AT + name_ + ("_light" if light else "") + ".res").get_meta("blocks"):
				var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = rock() if name_ in ["pillar", "hollow"] else ice(); body.add_child(m)
				if FINE.lite: continue
				if light: m.visibility_range_begin = 75.0
				else: m.visibility_range_end = 75.0


## Stones along the edge of the gorge, wherever there's nobody's way: it's broken off there, not cut.
func _brink() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21; var some := [[], [], [], []]; var bare: Array = LAND.bare().filter(func(q): return q[1] != 4.4);      # (not the river's: that's far below)
	var line: Array = LAND.GORGE; var into := Vector2(58.0, -230.0); var last := Vector2(INF, INF)
	for i in line.size():
		var a: Vector2 = line[i]; var b: Vector2 = line[(i + 1) % line.size()]; var out := (b - a).orthogonal().normalized(); if out.dot(into - a) > 0.0: out = -out
		for k in int(a.distance_to(b) / 1.2):
			var p := a.lerp(b, k * 1.2 / a.distance_to(b)); if p.y > -168.0 or p.y < -276.0: continue
			var from := p + out * 5.0; var y := LAND.ground_y(from.x, from.y); var at := Vector2(INF, INF)
			for t in 14:
				var q := from - out * t * 0.6; var h := LAND.ground_y(q.x, q.y)
				if h < y - 0.75:
					at = q + out * 0.55; break
				y = h
			var main: Vector3 = LAND.beside(LAND.MAIN, at) if at.x < INF else Vector3(INF, 0, 0); var on_: Vector3 = LAND.beside(LAND.ONWARD, at) if at.x < INF else main; var way := main if main.x < on_.x else on_
			if at.x == INF or way.x > 17.0 or absf(LAND.ground_y(at.x, at.y) - way.y) > 2.6 or at.distance_to(last) < 1.3 or r.randf() < (0.22 if i > 0 else 0.0): continue
			var much := r.randf_range(0.45, 1.15) * (1.0 if i > 0 else 1.45);      # (the nook's edge is the barest)
			if bare.any(func(q): return at.distance_to(q[0]) < q[1] - 1.6 + much * 0.5) or at.distance_to(Vector2(TRESTLE[0].x, TRESTLE[0].z)) < 3.6 or at.distance_to(Vector2(COVERED[1].x, COVERED[1].z)) < 4.2: continue
			last = at; var low := INF; for w in 6: var q := at + Vector2.from_angle(w * TAU / 6.0) * 0.6 * much; low = minf(low, maxf(LAND.ground_y(q.x, q.y), LAND.ground_y(at.x, at.y) - 0.28 * much))
			some[r.randi() % 4].append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.12, 0.12), r.randf() * TAU, r.randf_range(-0.12, 0.12))).scaled(Vector3(much, much * r.randf_range(0.7, 1.0), much)), Vector3(at.x, low + 0.02, at.y)))
	var body := StaticBody3D.new(); body.name = "BrinkStones"; body.add_to_group("land"); add_child(body); made["Brink"] = body
	for k in 4:
		if some[k].is_empty(): continue
		var m: ArrayMesh = ROCKS.boulder(60 + k); var hull := m.create_convex_shape(true, true); var buffer := PackedFloat32Array()
		for t: Transform3D in some[k]:
			buffer.append_array(PackedFloat32Array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, 1, 1, 1, 1, r.randf(), 0.85, 0.0, 0.1]))
			var c := CollisionShape3D.new(); c.shape = hull; c.transform = t; body.add_child(c)
		var it := MultiMeshInstance3D.new(); it.multimesh = load("res://scripts/land/dress.gd").many(m, buffer); it.material_override = ROCKS.paint(LAND.HOW, Color.WHITE, true); it.visibility_range_end = 120.0; body.add_child(it)
