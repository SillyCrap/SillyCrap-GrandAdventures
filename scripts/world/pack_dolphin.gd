extends Node3D
## A dolphin at work: round and round over a town with a net full of barrels under it, slow and heavy. The net swings out in the turns, and now and then something in it leaks: a dollop of honey comes
## down on the street, or on whoever's there.
##   var d = load("res://scripts/world/pack_dolphin.gd").new(); parent.add_child(d)
##   d.build(middle, Vector2(95, 58), 112.0, func(x, z) -> height, {"place": {...}, "drips": func(Vector3) -> bool: may one land there})
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const MODEL := "res://assets/models/sky/dolphin_seraphic.glb"
const FLIGHT_POSE=preload("res://scripts/props/dolphin_flight_pose.gd")
const SCALE := 17.0
const SPEED := 6.5
const ROPES := 7.5                  # from its belly to the top of the net

var middle := Vector3.ZERO; var wide := Vector2.ONE; var over := Callable(); var mine := {}
var beast: Node3D; var net: Node3D; var anim: AnimationPlayer
var a := 0.6; var lands := 0; var hit := 0
var _high := PackedFloat32Array(); var _swing := 0.0; var _fast := 0.0; var _t := 6.0; var _drop: Node3D; var _to := Vector3.ZERO; var _v := 0.0; var _bank := 0.0; var _look := 0.0; var _near := false


func build(middle_: Vector3, wide_: Vector2, high: float, ground: Callable, more := {}) -> Node3D:
	name = "PackDolphin"; middle = middle_; wide = wide_; over = ground; mine = more
	for i in 48:                                                                # (as high as it has to be to stay well clear of whatever's under it)
		var y := high
		for k in 7: var q := _course(TAU * i / 48.0, 1.0 + (k - 3) * 0.09); y = maxf(y, float(ground.call(q.x, q.z)) + 34.0)
		_high.append(y)
	for r in 4: var was := _high.duplicate(); for i in 48: _high[i] = maxf(was[i], (was[(i + 47) % 48] + was[i] * 2.0 + was[(i + 1) % 48]) * 0.25)
	beast = Node3D.new(); beast.name = "Beast"; add_child(beast); beast.add_to_group("dolphin"); beast.set_meta("wingspan", SCALE * 1.6)
	var body: Node3D = load(MODEL).instantiate(); body.transform = FLIGHT_POSE.model_pose(Vector3(0,-SCALE*.4,0),SCALE,PI,1.0,Vector3(0,.27,0)); load("res://scripts/anime.gd").toonify(body); beast.add_child(body); load("res://scripts/props/dolphin_expression.gd").attach(body, 2.1)
	for p: AnimationPlayer in body.find_children("*", "AnimationPlayer", true, false): anim = p
	if anim and anim.has_animation("fly"): anim.get_animation("fly").loop_mode = Animation.LOOP_LINEAR; anim.play("fly"); anim.speed_scale = 0.5
	net = MAKER.own("pack dolphin's net", {"style": "dock", "place": more.get("place", {}), "seed": 4}, _load, 420.0); net.name = "Net"; add_child(net); _step(0.0); return self


func _course(at: float, much := 1.0) -> Vector3: return middle + Vector3(cos(at) * wide.x, 0, sin(at) * wide.y) * much + Vector3(sin(at * 2.0) * 9.0, 0, 0)


func where(at: float) -> Vector3:
	var p := _course(at); var f := fposmod(at / TAU, 1.0) * 48.0; var i := int(f) % 48; p.y = lerpf(_high[i], _high[(i + 1) % 48], f - floorf(f)) + sin(at * 5.0) * 1.6; return p


func _process(dt: float) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.5; _near = get_tree().root.get_node_or_null("Main") == null              # (somebody's only looking at the town)
		for p: Node3D in get_tree().get_nodes_in_group("pet"): if p.global_position.distance_squared_to(middle) < 420.0 * 420.0: _near = true
		visible = _near; if anim: anim.active = _near
	if _near: _step(minf(dt, 0.1))


func _step(dt: float) -> void:
	var p := where(a); var ahead := (where(a + 0.02) - p); a = fposmod(a + SPEED * dt / maxf(ahead.length() / 0.02, 1.0), TAU); var way := ahead.normalized(); var turn := way.cross((where(a + 0.04) - where(a + 0.02)).normalized()).y / (0.02)
	_bank = lerpf(_bank, clampf(turn * 0.16, -0.30, 0.30), minf(1.0, dt * 0.8)); beast.global_transform = Transform3D(FLIGHT_POSE.course(way,way,_bank), p)
	_fast += (-_swing * 1.2 - _fast * 0.25 + turn * 0.10) * dt; _swing += _fast * dt                  # (it hangs, so it swings out)
	net.global_transform = Transform3D(Basis.looking_at(way.slide(Vector3.UP).normalized(), Vector3.UP) * Basis(Vector3.BACK, clampf(_swing, -0.35, 0.35)), p + Vector3.DOWN * SCALE * 0.13)
	_leak(dt)


## The net, from where it's tied on: four ropes, a hoop, and what's in it.
static func _load(s, r: RandomNumberGenerator, _look_, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var top := -ROPES; var B := []
	for q in [Vector3(-1.0, 0, -1.9), Vector3(1.0, 0, -1.9), Vector3(-1.0, 0, 1.9), Vector3(1.0, 0, 1.9)]: s.tube(PackedVector3Array([q * Vector3(0.7, 1, 1.5), Vector3(q.x * 1.5, top, q.z)]), 0.09, "rope", 7); s.tube(PackedVector3Array([Vector3(q.x * 1.5, top, q.z), Vector3(q.x * 1.75, top - 1.7, q.z * 1.12), Vector3(q.x * 1.3, top - 3.3, q.z * 0.9), Vector3(0, top - 3.7, q.z * 0.45)]), 0.075, "rope", 7)
	for e: float in [-1.0, 1.0]:
		s.beam(Vector3(-1.65, top, e * 1.9), Vector3(1.65, top, e * 1.9), 0.17, 0.17, "bark"); s.beam(Vector3(e * 1.5, top + 0.02, -2.1), Vector3(e * 1.5, top + 0.02, 2.1), 0.17, 0.17, "bark")
		for y: float in [-0.9, -1.8, -2.7]: var g := 1.72 - 0.10 * absf(y + 1.5); s.tube(PackedVector3Array([Vector3(e * g, top + y, -2.15), Vector3(e * (g + 0.16), top + y - 0.05, 0), Vector3(e * g, top + y, 2.15)]), 0.045, "rope", 5); s.tube(PackedVector3Array([Vector3(-g, top + y, e * 2.15), Vector3(0, top + y - 0.05, e * 2.35), Vector3(g, top + y, e * 2.15)]), 0.045, "rope", 5)
	for x: float in [-1.05, 0.0, 1.05]: for z: float in [-1.4, -0.45, 0.5, 1.45]: B.append(Vector3(x, top - 2.9, z))
	for x: float in [-0.55, 0.55]: for z: float in [-0.95, 0.05, 1.0]: B.append(Vector3(x, top - 2.0, z))
	B.append(Vector3(0, top - 1.2, -0.4))
	for q: Vector3 in B:
		s.another(); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, r.randf() * TAU), q + Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)))
		s.turned(PackedVector2Array([Vector2(0, -0.44), Vector2(0.34, -0.46), Vector2(0.45, -0.18), Vector2(0.465, 0.0), Vector2(0.45, 0.18), Vector2(0.34, 0.46), Vector2(0, 0.44)]), Vector3.ZERO, "wood", 14)
		for y: float in [-0.34, 0.0, 0.34]: var w := 0.472 - 0.75 * y * y; s.turned(PackedVector2Array([Vector2(w - 0.02, y - 0.035), Vector2(w + 0.006, y - 0.03), Vector2(w + 0.006, y + 0.03), Vector2(w - 0.02, y + 0.035)]), Vector3.ZERO, "bronze", 14)
		s.at = was
	s.sheet([PackedVector3Array([Vector3(-1.75, top - 0.1, 2.22), Vector3(0, top - 0.14, 2.42), Vector3(1.75, top - 0.1, 2.22)]), PackedVector3Array([Vector3(-1.6, top - 1.6, 2.36), Vector3(0, top - 1.5, 2.56), Vector3(1.6, top - 1.6, 2.36)])], "cloth"); s.egg(Vector3(0.4, top - 3.72, 0.2), Vector3(0.30, 0.20, 0.34), "honey", Basis(), 12, 8)


## Something in there's not shut properly.
func _leak(dt: float) -> void:
	_t -= dt; var liquid = load("res://scripts/liquid/liquid.gd")
	if _drop == null:
		if _t > 0.0 or not mine.has("drips"): return
		var from: Vector3 = net.global_transform * Vector3(0.4, -ROPES - 3.9, 0.2); var y: float = over.call(from.x, from.z); if not mine.drips.call(Vector3(from.x, y, from.z)): _t = 0.6; return
		_to = Vector3(from.x, y, from.z); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, _to + Vector3.DOWN, 1)); if not h.is_empty(): _to = h.position
		_t = randf_range(16.0, 30.0); _v = 0.0; _drop = liquid.blob(0.34); _drop.name = "Dollop"; _drop.top_level = true; add_child(_drop); _drop.global_position = from; return
	_v = minf(_v + 9.8 * dt, 22.0); _drop.global_position.y -= _v * dt; var on: Node3D = null
	for p: Node3D in get_tree().get_nodes_in_group("pet"): var d := _drop.global_position - p.global_position; if d.slide(Vector3.UP).length() < 0.9 and d.y < 1.5 and d.y > -0.5: on = p
	if on == null and _drop.global_position.y > _to.y + 0.1: return
	lands += 1; var at := _drop.global_position; _drop.queue_free(); _drop = null; liquid.splash(at, 0.8, "honey", true)
	if on:
		hit += 1; liquid.smeared(on, 9.0); if "squash" in on: on.squash = -0.4
	else: liquid.puddle(get_parent(), _to, 0.8, 40.0)
