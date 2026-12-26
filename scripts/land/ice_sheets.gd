class_name IceSheets extends Node3D
## Ice afloat: broken plates that go down a river with the current, jostle, tip over a fall and go to bits in the pool; or lie about on a lake, knocking together.
## They're solid. Whoever steps on one tips it and pushes it under a little; land hard enough and it breaks. features/water.gd puts them wherever it's cold.
##
## On a river's or a lake's order, or on the whole land's: {"sheets": 0} none, {"sheets": 6} that many, {"sheets": [1.0, 2.5]} that big (metres across the middle).

const PATH := preload("res://scripts/land/path.gd")
static var _paint: ShaderMaterial
static var _made := {}                    # seed -> [mesh, shape, outline]

var land
var sheets: Array[Dictionary] = []
var _t := 0.0
var _awake := 0.0


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/ice_sheet.gdshader"); _paint.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png"))
	return _paint


## One plate about 2 m across, 1 m thick (they're scaled): straight breaks, sharp corners. The same seed always gives the same one.
static func plate(seed_: int) -> Array:
	if _made.has(seed_): return _made[seed_]
	var r := RandomNumberGenerator.new(); r.seed = seed_ * 6007 + 5; var line := PackedVector2Array(); var n := 48; var long := r.randf_range(1.05, 1.5)
	for i in n: line.append(Vector2.from_angle(TAU * i / n) * Vector2(long, 1.0 / long))
	for i in r.randi_range(5, 8):                                                  # bits broken off
		var way := Vector2.from_angle(TAU * i / 6.0 + r.randf_range(-0.85, 0.85)); var far := r.randf_range(0.46, 0.98); var out := PackedVector2Array()
		for k in line.size():
			var a := line[k]; var b := line[(k + 1) % line.size()]; var da := a.dot(way) - far; var db := b.dot(way) - far
			if da <= 0.0: out.append(a)
			if (da < 0.0) != (db < 0.0): out.append(a.lerp(b, da / (da - db)))
		line = out
	var rim := PackedVector2Array()                                               # a break is never quite straight
	for k in line.size():
		var a := line[k]; var b := line[(k + 1) % line.size()]; var many := maxi(1, int(a.distance_to(b) / 0.13)); var bow := r.randf_range(-0.05, 0.05)
		for q in many: rim.append(a.lerp(b, float(q) / many) + ((b - a).normalized().orthogonal() * (bow * sin(PI * q / many) + r.randf_range(-0.032, 0.032)) if q else Vector2.ZERO))
	rim.reverse(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var dice := r.randf(); n = rim.size(); var hull := PackedVector3Array()
	var put := func(p: Vector2, y: float, nn: Vector3, edge: float, side: float, uv: Vector2) -> void: st.set_color(Color(dice, edge, side, 0.0)); st.set_normal(nn); st.set_uv(uv); st.add_vertex(Vector3(p.x, y, p.y))
	var round_ := 0.0
	for k in n:
		var a := rim[k]; var b := rim[(k + 1) % n]; var rings := [0.0, 0.55, 0.86, 0.975]; var edges := [0.0, 0.45, 0.80, 1.0]; hull.append(Vector3(a.x, 0.5, a.y)); hull.append(Vector3(a.x * 0.96, -0.5, a.y * 0.96))
		for q in 3:
			var c := [a * rings[q], b * rings[q], a * rings[q + 1], b * rings[q + 1]]
			for w in ([[0, q], [3, q + 1], [2, q + 1], [0, q], [1, q], [3, q + 1]] if q else [[0, 0], [3, 1], [2, 1]]): put.call(c[w[0]], 0.5, Vector3.UP, edges[w[1]], 0.0, c[w[0]])
		var out := Vector2(b.y - a.y, a.x - b.x).normalized(); out = -out if out.dot(a + b) < 0.0 else out; var o3 := Vector3(out.x, 0, out.y); var slant := (o3 + Vector3.UP).normalized(); var step := a.distance_to(b)
		for w in [[a * 0.975, 0.5, slant, 0.0], [b * 0.975, 0.5, slant, 1.0], [b, 0.40, o3, 1.0], [a * 0.975, 0.5, slant, 0.0], [b, 0.40, o3, 1.0], [a, 0.40, o3, 0.0], [a, 0.40, o3, 0.0], [b, 0.40, o3, 1.0], [b * 0.96, -0.5, o3, 1.0], [a, 0.40, o3, 0.0], [b * 0.96, -0.5, o3, 1.0], [a * 0.96, -0.5, o3, 0.0]]: put.call(w[0], w[1], w[2], 1.0, 1.0, Vector2(round_ + step * w[3], w[1]))
		round_ += step
	st.index(); var shape := ConvexPolygonShape3D.new(); shape.points = hull; _made[seed_] = [st.commit(), shape, rim]; return _made[seed_]


## Puts some on every river and lake that wants them. How many there are goes by how cold it is: none when it's mild; on a lake that's frozen right over, none either.
static func afloat(land_, root: Node3D, cold: float) -> void:
	var me := IceSheets.new(); me.name = "IceSheets"; me.land = land_; var r := RandomNumberGenerator.new(); r.seed = land_.seed_ * 31 + 77
	for v in land_.rivers: me._river(v, cold, r)
	for l in land_.lakes: if cold <= 0.75: me._lake(l, cold, r)
	if me.sheets.is_empty(): me.free(); return
	root.add_child(me)


func _wanted(order: Dictionary, auto: int, size: Array) -> Array:
	var o: Variant = order.get("sheets", land.order.get("sheets", null)); return [auto, size] if o == null else [auto, o] if o is Array else [int(o), size]


func _river(v: Dictionary, cold: float, r: RandomNumberGenerator) -> void:
	var line = v.line; var stops := [0]; var n: int = line.at.size()                # the quiet reaches, from one fall to the next
	for i in n - 1: if line.y[i] - line.y[i + 1] > 0.35: stops.append(i)
	stops.append(n - 1)
	for k in stops.size() - 1:
		var a: float = stops[k] + (2.0 if k else 1.0); var b: float = stops[k + 1]; var long := (b - a) * PATH.SHORT; var mid: float = v.half[int((a + b) * 0.5)]
		if long < 5.0 or mid < 1.2: continue
		var want := _wanted(v.order, int(long * mid * 0.055 * smoothstep(0.2, 0.9, cold) + 0.5), [0.34, 0.95]); var most := mid * 0.52
		for i in want[0]:
			var size: float = lerpf(want[1][0], want[1][1], pow(r.randf(), 1.6)); size = minf(size if want[1][1] > 1.0 else size * most / 0.95, most)
			_add({"v": v, "a": a, "b": b, "where": lerpf(a, b, (i + r.randf()) / want[0]), "off": r.randf_range(-0.7, 0.7), "falls": k + 1 < stops.size() - 1, "speed": r.randf_range(0.75, 1.0)}, size, r)


func _lake(l: Dictionary, cold: float, r: RandomNumberGenerator) -> void:
	var want := _wanted(l.order, clampi(int(l.radius * smoothstep(0.2, 0.6, cold) * 0.75), 0, 16), [0.9, 2.6]); var turn := r.randf() * TAU; var pack: Vector2 = l.at + Vector2.from_angle(turn) * l.radius * 0.38; var tries := 0; var got := 0
	while got < want[0] and tries < want[0] * 30:                                    # most of them in one broken-up field, a few gone off by themselves
		tries += 1; var size: float = lerpf(want[1][0], want[1][1], pow(r.randf(), 1.4)); var alone := got % 5 == 4; var p: Vector2 = l.at + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * l.radius * 0.7 if alone else pack + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * l.radius * (0.18 + tries * 0.004); var ring: float = l.ring[int(fposmod((p - l.at).angle(), TAU) / TAU * 40.0) % 40]
		if p.distance_to(l.at) + size * 1.2 > ring * 0.92: continue
		var free_ := true
		for s in sheets: if s.has("l") and s.home.distance_to(p) < (s.size + size) * 0.93: free_ = false; break
		if free_: _add({"l": l, "home": p}, size, r); got += 1


func _add(s: Dictionary, size: float, r: RandomNumberGenerator) -> void:
	var which := r.randi() % 12; var got := plate(which); var thick := clampf(0.05 + size * r.randf_range(0.045, 0.085), 0.07, 0.24); var b := AnimatableBody3D.new(); b.name = "IceSheet"; b.sync_to_physics = true; b.add_to_group("ice_sheet"); b.set_meta(&"ground", "ice")
	var m := MeshInstance3D.new(); m.mesh = got[0]; m.material_override = paint(); m.scale = Vector3(size, thick, size); m.set_instance_shader_parameter(&"thick", thick); m.visibility_range_end = 130.0; b.add_child(m)
	var shape := ConvexPolygonShape3D.new(); var pts := PackedVector3Array()
	for p: Vector3 in got[1].points: pts.append(p * Vector3(size, thick, size))
	shape.points = pts; var c := CollisionShape3D.new(); c.shape = shape; b.add_child(c); add_child(b)
	s.merge({"body": b, "mesh": m, "size": size, "thick": thick, "yaw": r.randf() * TAU, "turn": r.randf_range(-0.12, 0.12), "tip": Vector2.ZERO, "tipping": Vector2.ZERO, "dip": 0.0, "dipping": 0.0, "dice": r.randf() * 50.0, "grow": 1.0, "drop": 0.0, "nose": 0.0, "gone": 0.0, "push": Vector2.ZERO}); sheets.append(s); _place(s, 0.0)


func _physics_process(dt: float) -> void:
	_t += dt; _awake -= dt
	if _awake < -0.5: _awake = 0.5 if _near() else 0.0
	if _awake <= 0.0: return                                                        # (nobody about to see)
	# The same crowd used to be visited twice per sheet. Conservative bounds
	# cover the exact _ride test for every live plate, including moved rivers.
	# The extra centimetre protects inclusive edges from round-off.
	var low := Vector3(INF, INF, INF)
	var high := -low
	for s in sheets:
		if s.gone > 0.0:
			continue
		var center: Vector3 = s.body.global_position
		var reach: float = s.size * 1.3 + 0.01
		low = low.min(center - Vector3(reach, 0.31, reach))
		high = high.max(center + Vector3(reach, 0.71, reach))
	var riders := {}
	var nearby: Array[CharacterBody3D] = []
	if low.is_finite():
		var bounds := AABB(low, high - low)
		for group in [&"pet", &"folk"]:
			for p in get_tree().get_nodes_in_group(group):
				if not p is CharacterBody3D or riders.has(p):
					continue
				riders[p] = true
				if bounds.has_point(p.global_position) and p.is_on_floor():
					nearby.append(p)
	for s in sheets:
		if s.gone > 0.0: s.gone -= dt; (_back(s) if s.gone <= 0.0 else null); continue
		_ride(s, nearby, dt)
		# Preserve landing timing. Previously the first live sheet read the
		# old velocity, then every sheet rewrote the same history. Do this
		# once, at the original point, including airborne and distant bodies.
		if not riders.is_empty():
			for p: CharacterBody3D in riders:
				p.set_meta(&"ice_fell", 0.0 if p.is_on_floor() else p.velocity.y)
			riders.clear()
		_place(s, dt)


func _near() -> bool:
	var eyes := get_tree().get_nodes_in_group("pet"); var cam := get_viewport().get_camera_3d()
	if cam: eyes.append(cam)
	for e in eyes: if e is Node3D and land.g.box().grow(60.0).has_point(Vector2(to_local(e.global_position).x, to_local(e.global_position).z)): return true
	return false


# Who's on it: it goes down on their side.
func _ride(s: Dictionary, riders: Array, dt: float) -> void:
	var b: AnimatableBody3D = s.body; var pull := Vector2.ZERO; var load_ := 0.0; var area: float = s.size * s.size * 3.0
	for p in riders:
		var q: Vector3 = p.global_position - b.global_position
		if absf(q.x) > s.size * 1.3 or absf(q.z) > s.size * 1.3 or q.y < -0.3 or q.y > 0.7 or not p.is_on_floor(): continue
		var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var heavy := tall * tall * 0.42; load_ += heavy; pull += Vector2(q.x, q.z) * heavy; var was: float = p.get_meta(&"ice_fell", 0.0)
		if was < -4.0:                                                              # (just landed)
			s.dipping -= heavy * -was * 0.10 / area; s.tipping += Vector2(q.x, q.z) * heavy * -was * 0.05 / area; if heavy * -was > 5.0 + 9.0 * area * s.thick: shatter(s); break
	var to := (pull / area * 0.16).limit_length(0.30); s.tipping += ((to - s.tip) * 14.0 - s.tipping * 2.6) * dt; s.tip += s.tipping * dt; s.dipping += ((-minf(load_ / area * 0.10, s.thick * 0.8) - s.dip) * 22.0 - s.dipping * 3.4) * dt; s.dip += s.dipping * dt


func _place(s: Dictionary, dt: float) -> void:
	var y: float; var at: Vector2; var b: AnimatableBody3D = s.body; var turn := Basis(Vector3.UP, s.yaw); var bob := sin(_t * 1.1 + s.dice) * 0.012 + sin(_t * 0.63 + s.dice * 1.7) * 0.014; s.grow = minf(s.grow + dt * 0.35, 1.0)
	if s.has("v"):
		var v: Dictionary = s.v; var line = v.line; var half: float = v.half[clampi(int(s.where), 0, v.half.size() - 1)]; var room := maxf(half - s.size * 1.05 - 0.15, 0.0); var way: Vector2 = line.way(s.where); var bend: float = line.bend(s.where)
		if s.drop == 0.0:
			var pace: float = 0.62 * s.speed * (1.0 - 0.35 * absf(s.off)); s.where += (pace * dt + s.push.x) / PATH.SHORT; s.off = clampf(s.off - bend * 0.05 * dt + s.push.y / maxf(room, 0.5), -1.0, 1.0); s.push = Vector2.ZERO; s.yaw += (s.turn + s.off * 0.05) * dt
			for o in sheets:                                                        # keep off one another
				if o == s or not o.has("v") or o.v != v or absf(o.where - s.where) * PATH.SHORT > 6.0 or o.gone > 0.0 or o.drop > 0.0: continue
				var d := Vector2(b.position.x - o.body.position.x, b.position.z - o.body.position.z); var close: float = (s.size + o.size) * 0.95 - d.length()
				if close > 0.0: var away := d.normalized() if d.length() > 0.01 else way; var push := away * minf(close, 0.5) * minf(dt * 2.0, 1.0); s.push += Vector2(push.dot(way), push.dot(way.orthogonal())); s.turn = clampf(s.turn + signf(away.dot(way.orthogonal())) * 0.02 * dt, -0.2, 0.2)
			if s.where >= s.b - (0.2 if s.falls else 1.5):
				if s.falls: s.drop = 0.001
				else: s.gone = randf_range(2.0, 6.0); s.body.visible = false; s.body.process_mode = Node.PROCESS_MODE_DISABLED; return
		at = line.spot(s.where) + way.orthogonal() * s.off * room; y = line.level(s.where)
		if s.drop > 0.0:                                                            # over it goes
			s.drop += dt; var t: float = s.drop; at += way * 1.3 * t; var low: float = line.y[mini(int(s.b) + 1, line.y.size() - 1)]; y = line.y[int(s.b)] - 4.9 * maxf(t - 0.35, 0.0) ** 2.0; s.nose = minf(t * 1.6, 1.35)
			if y < low - 0.1: b.position = Vector3(at.x, low, at.y); shatter(s); return
			turn = Basis(Vector3(way.y, 0, -way.x), -s.nose) * turn
	else:
		var l: Dictionary = s.l; var slow: float = _t * 0.05 + s.dice; at = s.home + Vector2(sin(slow * 1.3), cos(slow)) * 0.22; y = l.y; s.yaw += s.turn * 0.10 * dt * sin(slow * 2.0)
	var tilt := Vector3(s.tip.x + sin(_t * 0.8 + s.dice) * 0.008, 0, s.tip.y + cos(_t * 0.7 + s.dice) * 0.008); var up := Vector3(tilt.x, 1.0, tilt.z).normalized(); b.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * turn, Vector3(at.x, y + s.thick * 0.5 - s.thick * 0.66 + bob + s.dip, at.y)); s.mesh.scale = Vector3(s.size, s.thick, s.size) * maxf(smoothstep(0.0, 1.0, s.grow), 0.02)


## Breaks it. Another one comes down after a while.
func shatter(s: Dictionary) -> void:
	var b: AnimatableBody3D = s.body; var where := b.global_position; var L = load("res://scripts/liquid/liquid.gd"); L.splash(where, clampf(s.size, 0.4, 1.6), "water"); var bits := Bits.of(self)
	for i in clampi(int(6 + s.size * 9.0), 8, 24): var q: Vector3 = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * s.size * 0.8; var k: float = randf_range(0.10, 0.34) * clampf(s.size, 0.5, 1.4); bits.throw(where + q + Vector3.UP * 0.1, q * 1.3 + Vector3.UP * randf_range(1.0, 3.2), Vector3(k, s.thick * 0.7, k * randf_range(0.5, 1.0)), Color(0.72, 0.86, 0.92), "ice")
	s.gone = randf_range(5.0, 12.0); b.visible = false; b.process_mode = Node.PROCESS_MODE_DISABLED


func _back(s: Dictionary) -> void:
	s.gone = 0.0; s.drop = 0.0; s.nose = 0.0; s.grow = 0.0; s.tip = Vector2.ZERO; s.tipping = Vector2.ZERO; s.dip = 0.0; s.dipping = 0.0; s.body.visible = true; s.body.process_mode = Node.PROCESS_MODE_INHERIT
	if s.has("v"): s.where = s.a; s.off = randf_range(-0.7, 0.7)
