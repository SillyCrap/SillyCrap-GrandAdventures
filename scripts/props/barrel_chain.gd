extends Node3D
## A barrel chain: tubs on a rope that goes round and round between two wheels, up one side and down the other. It takes one tub as far as the next one was, then it stops for as long as whoever's
## in the treadwheel needs to get their breath back: there's always one at the bottom to get into and one at the top to get out of. Who doesn't get out goes over the top, where they're emptied.
##   var chain = load("res://scripts/props/barrel_chain.gd").new(); parent.add_child(chain)
##   chain.build(foot, 6.1, into, {"tread": Vector3(...), "ground": func(x, z), "place": {...}, "name": "..."})
## foot: the middle of the tub's floor when it's down; you get in from +z and out at the top towards -x. into: where in the world it throws you, over there at +x (a flume, a pond, a heap of hay).
## tread: the middle of the treadwheel, seen from foot; whoever runs in it goes by going and wheel_floor(). A guest's game works it out for itself, like the water lift's.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const BOX := preload("res://scripts/props/water_lift.gd")
const ROUND := 1.5                 # the wheels
const HANG := 2.5                  # a tub's floor is so far under the rope it hangs on
const TUB := 0.98                  # half as wide as it is
const RIM := 0.84                  # how high its sides are
const X := 2.85                    # the tower's legs
const Z := 1.55
const SPEED := 1.35
const BREATH := 4.2                # how long it stops
const CATCH := -0.6                # the hook at the top catches it here, and lets go of it there
const LOOSE := 0.95
const FLING := 0.80                # so long in the air
const TREAD := 1.42                # the treadwheel
const G := 30.0                    # (a pet's)

var rise := 6.0
var pitch := 6.856                 # from one tub to the next
var going := false
var fast := 0.0
var flung := 0                     # (tests)
var rounds := 0
var held := false                  # somebody's in the works
var tubs := []                     # [the body, its two doors [[shape, what you see], ...], how far it's tipped, since when it's swinging]
var _low := 4.0                    # the two axles
var _high := 9.6
var _straight := 5.572
var _s := 0.0
var _left := 0.0
var _t := BREATH
var _air := {}                     # who: [how long, how fast]
var _into := Vector3.ZERO
var _wheels := []
var _tread: Node3D
var _tread_at := Vector3.ZERO
var _gates := []
var _knots: MultiMeshInstance3D
var _creak := 0.0
var _look := 0.0
var _near := []


func build(foot: Vector3, up: float, into: Vector3, more := {}) -> Node3D:
	rise = up; position = foot; process_physics_priority = -40; name = more.get("name", "BarrelChain"); _into = into - foot
	pitch = ROUND * PI * 0.5 + rise - ROUND; _straight = (3.0 * pitch - TAU * ROUND) * 0.5; _low = HANG + ROUND; _high = _low + _straight; _tread_at = more.get("tread", Vector3(-4.5, 1.2, -1.15))
	var ground: Callable = more.get("ground", func(_x, _z): return foot.y - 0.3); var under := func(x: float, z: float) -> float: return float(ground.call(foot.x + x, foot.z + z)) - foot.y
	var o := {"style": "gatehouse", "seed": 6, "place": more.get("place", {})}; o.merge(more.get("order", {}), true); var dry := o.duplicate(); dry.place = (o.place as Dictionary).merged({"snow": 0.0}, true)
	var tower := MAKER.own("barrel chain tower %.2f" % rise, o, _tower.bind(rise, _low, _high, under), 170.0); tower.name = "Tower"; add_child(tower)
	var landing := MAKER.own("barrel chain landing %.2f" % rise, o, _landing.bind(rise, under), 120.0); landing.name = "Landing"; add_child(landing)
	for y in [_low, _high]: var w := MAKER.own("barrel chain wheels %s" % (y == _low), dry, _pair.bind(y == _low), 150.0); w.position.y = y; add_child(w); _wheels.append(w)
	var tread_o := dry.duplicate(); var frame := MAKER.own("barrel chain tread frame", o, _frame.bind(under.call(_tread_at.x, _tread_at.z) - _tread_at.y, _tread_at, _low), 110.0); frame.position = _tread_at; add_child(frame)
	_tread = MAKER.own("barrel chain treadwheel", tread_o, _treadwheel, 110.0); _tread.name = "Treadwheel"; _tread.position = _tread_at; add_child(_tread)
	for i in 3:
		var b := AnimatableBody3D.new(); b.name = "Tub%d" % i; b.sync_to_physics = false; add_child(b); b.add_child(MAKER.own("barrel chain tub", dry, _tub, 120.0)); var doors := []
		var c := CollisionShape3D.new(); var r := CylinderShape3D.new(); r.radius = TUB + 0.02; r.height = 0.16; c.shape = r; c.position.y = -HANG - 0.08; b.add_child(c)
		for q in [[Vector3(0.10, 0.95, 1.5), Vector3(TUB, 0, 0)], [Vector3(1.5, 0.95, 0.10), Vector3(0, 0, -TUB)], [Vector3(0.45, 0.95, 0.10), Vector3(0.80, 0, 0.62)], [Vector3(0.10, 0.95, 0.45), Vector3(-0.62, 0, -0.80)], [Vector3(0.14, 0.95, 0.14), Vector3(-0.70, 0, 0.70)]]: BOX._box(b, q[0], q[1] + Vector3.UP * (0.47 - HANG))
		for q in [[Vector3(0, -HANG, TUB), 0.0], [Vector3(-TUB, -HANG, 0), PI * 0.5]]:
			var d := MAKER.own("barrel chain door", dry, _door.bind(0.62), 60.0); d.position = q[0]; d.rotation.y = q[1]; b.add_child(d); doors.append([BOX._box(b, Vector3(1.2, 1.1, 0.08) if q[1] == 0.0 else Vector3(0.08, 1.1, 1.2), q[0] + Vector3.UP * 0.55), d])
		tubs.append([b, doors, 0.0, INF])
	var body := StaticBody3D.new(); body.name = "Gates"; add_child(body)
	for q in [[Vector3(0, 0, TUB + 0.13), 0.0], [Vector3(-ROUND - TUB - 0.14, rise, 0), PI * 0.5]]:
		var d := MAKER.own("barrel chain gate", o, _door.bind(1.02), 70.0); d.position = q[0]; d.rotation.y = q[1]; body.add_child(d); _gates.append([BOX._box(body, Vector3(2.0, 1.2, 0.08) if q[1] == 0.0 else Vector3(0.08, 1.2, 2.0), q[0] + Vector3.UP * 0.6), d])
	_knots = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var knot := SphereMesh.new(); knot.radius = 0.075; knot.height = 0.17; knot.radial_segments = 8; knot.rings = 4; mm.mesh = knot; mm.instance_count = 36
	_knots.multimesh = mm; var m := StandardMaterial3D.new(); m.albedo_color = Color("7d6238"); m.roughness = 1.0; _knots.material_override = m; _knots.visibility_range_end = 60.0; _knots.custom_aabb = AABB(Vector3(-2, 2, -2), Vector3(4, 12, 4)); _knots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_knots)
	BOX._says(tower, "BARREL CHAIN\nbarrels go up. barrels come down.\nget out at the top.\nnobody ever reads this far.", Vector3(X - 0.62, 1.62, Z + 0.40), 0.00098); for q in [["OUT. NOW.", -0.043, 0.5], ["IN, IF YOU MUST", -0.157, -0.5]]: BOX._says(tower, q[0], Vector3(-X + q[1], rise + 2.86, 0), 0.0032 if q[2] > 0.0 else 0.0025); (tower.get_child(-1) as Node3D).rotation.y = PI * float(q[2])
	_put(0.0); _open(true); return self


## Where whoever turns it stands: the middle of the bottom of the treadwheel. They run towards +x.
func wheel_floor() -> Vector3: return to_global(_tread_at + Vector3.DOWN * (TREAD - 0.13))


## Where the rope is, [s] metres on from the very bottom, going round by -x.
func along(s: float) -> Vector2:
	var q := ROUND * PI * 0.5; s = fposmod(s, 3.0 * pitch)
	if s < q: return Vector2(-ROUND * sin(s / ROUND), _low - ROUND * cos(s / ROUND))
	s -= q; if s < _straight: return Vector2(-ROUND, _low + s)
	s -= _straight; if s < 2.0 * q: return Vector2(-ROUND * cos(s / ROUND), _high + ROUND * sin(s / ROUND))
	s -= 2.0 * q; if s < _straight: return Vector2(ROUND, _high - s)
	s -= _straight; return Vector2(ROUND * cos(s / ROUND), _low - ROUND * sin(s / ROUND))


func _physics_process(dt: float) -> void:
	if tubs.is_empty(): return
	_look -= dt
	if _look <= 0.0:
		_look = 0.3; _near = []
		for p: Node3D in get_tree().get_nodes_in_group("pet"): if p.global_position.distance_squared_to(global_position) < 3600.0: _near.append(p)
	_fly(dt)
	if _near.is_empty() and not going: return
	var inside := _in_the_works()
	if inside != held: held = inside; _open(held or not going); if held: fast = 0.0; _sound(load("res://scripts/synth.gd").creak(), 0.6, -6.0)
	if not going:
		_t -= dt; if _t <= 0.0 and not held: going = true; _left = pitch; _open(false); _sound(load("res://scripts/synth.gd").creak(), 0.9, -10.0)
	elif not held:
		fast = move_toward(fast, minf(SPEED, sqrt(maxf(_left, 0.0)) * 1.3 + 0.10), dt * 1.3); var by := minf(fast * dt, _left); _left -= by; _creak -= dt
		if _creak <= 0.0: _creak = randf_range(1.0, 2.0); _sound(load("res://scripts/synth.gd").creak(), randf_range(0.8, 1.15), -17.0)
		_put(by, dt)
		if _left <= 0.0001: going = false; fast = 0.0; _t = BREATH; rounds += 1; _open(true); _sound(load("res://scripts/synth.gd").marimba(196.0, 0.3), 1.0, -14.0)


## Somebody under it who isn't in a tub: then it doesn't go, and the gate's open for them.
func _in_the_works() -> bool:
	for p in _near:
		if not is_instance_valid(p): continue
		var q := to_local(p.global_position); if absf(q.x) > X - 0.2 or absf(q.z) > TUB + 0.05 or q.y > 2.2: continue
		if not tubs.any(func(t): return _aboard(t[0], p)): return true
	return false


func _aboard(b: Node3D, p: Node3D) -> bool: var q := b.global_transform.affine_inverse() * p.global_position; return Vector2(q.x, q.z).length() < TUB + 0.12 and q.y > -HANG - 0.45 and q.y < -HANG + 1.6


func _put(by: float, dt := 0.0) -> void:
	_s = fposmod(_s + by, 3.0 * pitch)
	for w: Node3D in _wheels: w.rotation.z = -_s / ROUND
	_tread.rotation.z -= by * 2.0 / ROUND
	for i in 3:
		var t: Array = tubs[i]; var b: Node3D = t[0]; var s := fposmod(_s + pitch * i, 3.0 * pitch); var at := along(s); var top: bool = at.y > _high and s < 2.0 * pitch; var lean: float = t[2]
		if top and at.x > CATCH and at.x < LOOSE:                       # (its rim's on the hook, and the rope goes on)
			if lean == 0.0 and by > 0.0: _bang(b)
			lean = 1.5 * atan2(at.x - CATCH, HANG - RIM); t[3] = 0.0
		elif t[3] < 6.0: t[3] += dt; lean = 1.5 * atan2(LOOSE - CATCH, HANG - RIM) * exp(-1.3 * t[3]) * cos(t[3] * 4.4)
		else: lean = 0.0
		var was := b.transform; var now := Transform3D(Basis(Vector3.BACK, -lean), Vector3(at.x, at.y, 0)); t[2] = lean
		if lean > 0.68 and at.x < LOOSE: for p in _near: if is_instance_valid(p) and not _air.has(p) and _aboard(b, p): _throw(p)
		if not was.is_equal_approx(now): b.transform = now
	if _knots.visible and not _near.is_empty() or by == 0.0:
		for k in 36: var at := along(_s + (k / 2) * 3.0 * pitch / 18.0 + 0.4); _knots.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(at.x, at.y, 1.15 if k % 2 else -1.15)))


## Out you go.
func _throw(p: Node3D) -> void:
	if p.get("puppet") or p.get("death_active") or not "velocity" in p: return
	var way := to_global(_into) - p.global_position; _air[p] = [0.0, way / FLING + Vector3.UP * 0.5 * G * FLING]; flung += 1
	if "squash" in p: p.squash = 0.35
	if p.has_method("play_sound"): p.play_sound("hello", randf_range(1.15, 1.3))
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("whoosh", p.global_position, -6.0, 0.9)


func _fly(dt: float) -> void:
	for p in _air.keys():
		if not is_instance_valid(p): _air.erase(p); continue
		var q: Array = _air[p]; q[0] += dt; var v: Vector3 = q[1] + Vector3.DOWN * G * q[0]
		if q[0] > FLING + 0.25 or q[0] > FLING * 0.6 and p.global_position.y < to_global(_into).y + 0.45: _air.erase(p); continue      # (and there it's somebody else's business)
		p.velocity = v; if "facing" in p: p.facing = v.slide(Vector3.UP).normalized()


func _open(open: bool) -> void:
	for t in tubs: for d in t[1]: d[0].set_deferred("disabled", open); d[1].visible = not open
	for d in _gates: d[0].set_deferred("disabled", open); d[1].visible = not open


func _bang(b: Node3D) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(load("res://scripts/synth.gd").chime(660.0, 1.2), b.global_position, -9.0, 1.0, "SFX", 40.0, 5.0)


func _sound(what: AudioStream, high := 1.0, db := -9.0) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(what, to_global(Vector3(0, _low, 0)), db, high, "SFX", 28.0, 4.0)

# ------------------------------------------------------------------------------------------- what it's made of

static func _tower(s, _r, _look, _p, rise_: float, low: float, high: float, under: Callable) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var top := high + ROUND + 1.38
	for a: float in [-X, X]: for b: float in [-Z, Z]: var g: float = under.call(a, b); s.another(); s.beam(Vector3(a, g - 0.7, b), Vector3(a * 0.94, top, b), 0.27, 0.27, "bark"); s.stand(Vector3(0.60, 0.62, 0.60), Vector3(a, g - 0.36, b), "rubble"); s.solid(Vector3(0.28, top - g + 0.6, 0.28), Vector3(a * 0.97, (top + g) * 0.5 - 0.3, b))
	# what the axles lie on, and what keeps it from leaning
	for b: float in [-Z, Z]:
		for y: float in [low, high]: s.beam(Vector3(-X, y - 0.16, b), Vector3(X, y - 0.16, b), 0.20, 0.26, "bark"); s.turned(PackedVector2Array([Vector2(0, -0.16), Vector2(0.17, -0.16), Vector2(0.17, 0.16), Vector2(0, 0.16)]), Vector3(0, y, b), "bronze", 10)
		s.beam(Vector3(-X, top - 0.14, b), Vector3(X, top - 0.14, b), 0.22, 0.26, "bark")
		for e: float in [-1.0, 1.0]: s.beam(Vector3(e * X, low + 0.1, b), Vector3(e * 0.25, high - 0.35, b), 0.12, 0.15, "wood"); s.beam(Vector3(e * X, high - 1.5, b), Vector3(e * 1.7, high - 0.26, b), 0.11, 0.14, "wood")
	for a: float in [-X, X]:
		s.beam(Vector3(a * 0.95, top - 0.14, -Z), Vector3(a * 0.95, top - 0.14, Z), 0.20, 0.24, "bark"); s.beam(Vector3(a, low - 0.30, -Z), Vector3(a, low - 0.30, Z), 0.17, 0.20, "bark")
		for e: float in [-1.0, 1.0]: s.beam(Vector3(a, maxf(under.call(a, -Z * e), under.call(a, Z * e)) + 0.4, -Z * e), Vector3(a, low - 0.4, Z * e), 0.10, 0.13, "wood")
	s.beam(Vector3(-X - 0.10, rise_ + 2.86, -Z), Vector3(-X - 0.10, rise_ + 2.86, Z), 0.10, 0.52, "sign"); s.beam(Vector3(X, rise_ - 0.5, -Z), Vector3(X, rise_ - 0.5, Z), 0.15, 0.18, "red_paint")
	# boards round the bottom of it, so nobody walks in under
	for q in [[Vector3(-X, 0, -Z), Vector3(X, 0, -Z)], [Vector3(-X, 0, -Z), Vector3(-X, 0, Z)], [Vector3(X, 0, -Z), Vector3(X, 0, Z)], [Vector3(-X, 0, Z), Vector3(-1.12, 0, Z)], [Vector3(1.12, 0, Z), Vector3(X, 0, Z)]]:
		var a: Vector3 = q[0]; var b: Vector3 = q[1]; var g: float = minf(under.call(a.x, a.z), under.call(b.x, b.z)); var way := (b - a).normalized(); var mid := (a + b) * 0.5
		for k in 5 if not s.low else 1:
			var tall := 0.30 if not s.low else 1.6; var y := g + 0.1 + k * 0.32 + (tall * 0.5 if s.low else 0.0); s.another(); if y < 1.35: s.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, tall, ["wood", "floor", "bark"][k % 3])
		s.solid(Vector3(absf(b.x - a.x) + 0.12, 1.5 - g, absf(b.z - a.z) + 0.12), Vector3(mid.x, (1.5 + g) * 0.5, mid.z)); if way.x == 0.0: s.beam(a + Vector3.UP * 1.42, b + Vector3.UP * 1.42, 0.13, 0.10, "red_paint")
	# in at the front: a few boards and the steps up to them
	var dock := TUB + 0.10; var out := dock + 1.35; var foot := out + 2.45; var down: float = under.call(0.0, foot)
	for k in 5: s.another(); s.box(Vector3(2.3, 0.08, 0.265), Vector3(0, -0.04, dock + 0.135 + k * 0.27), ["floor", "wood"][k % 2])
	s.solid(Vector3(2.3, 0.30, 1.35), Vector3(0, -0.15, dock + 0.675)); for a: float in [-1.0, 1.0]: s.stand(Vector3(0.16, 0.9 - down * 0.5, 0.16), Vector3(a, -0.96 + down * 0.5, out - 0.12), "bark"); s.beam(Vector3(a * 1.08, -0.12, dock), Vector3(a * 1.08, -0.12, out), 0.12, 0.14, "bark")
	var n := maxi(3, ceili(-down / 0.24)); s.ramp(Vector3(0, down, foot), Vector3(0, 0, out), 2.0)
	for k in n: var t := (k + 0.5) / n; s.another(); s.box(Vector3(2.0, 0.07, 0.40), Vector3(0, lerpf(0.0, down, t) + 0.03, lerpf(out, foot, t)), ["floor", "wood"][k % 2])
	for a: float in [-1.02, 1.02]: s.beam(Vector3(a, -0.10, out), Vector3(a, down - 0.08, foot), 0.09, 0.26, "bark")
	# the hook that tips them out, with a bell on it for whoever isn't looking
	var tip := Vector3(CATCH - TUB - 0.10, high + ROUND - HANG + RIM + 0.10, 0)
	for b: float in [-0.42, 0.42]: s.beam(Vector3(-X * 0.95, top - 0.2, b), tip + Vector3(0, 0.15, b), 0.11, 0.15, "red_paint")
	s.beam(tip + Vector3(0, 0.12, -0.62), tip + Vector3(0, 0.12, 0.62), 0.20, 0.20, "red_paint"); s.beam(tip + Vector3(0.10, 0.10, -0.5), tip + Vector3(0.10, 0.10, 0.5), 0.10, 0.24, "straw"); s.beam(Vector3(-X * 0.95, top - 0.75, -0.42), Vector3(-X * 0.95, top - 0.75, 0.42), 0.12, 0.14, "red_paint")
	s.hang(top - 0.3, 0.25, 0.3); s.turned(PackedVector2Array([Vector2(0.0, 0.30), Vector2(0.08, 0.30), Vector2(0.13, 0.20), Vector2(0.15, 0.02), Vector2(0.21, -0.06), Vector2(0.18, -0.05), Vector2(0.12, 0.05)]), Vector3(-1.9, top - 1.0, 0.0), "bronze", 14); s.tube(PackedVector3Array([Vector3(-1.9, top - 0.72, 0), Vector3(-1.9, top - 0.3, 0)]), 0.014, "rope", 5); s.unhang()
	s.beam(Vector3(-X, top - 0.26, 0), Vector3(X, top - 0.26, 0), 0.13, 0.15, "bark")
	# the ropes: they only seem to go round because of the knots in them (_knots)
	for b: float in [-1.15, 1.15]:
		var line := PackedVector3Array(); var n_ := 14 if not s.low else 8
		for i in n_ + 1: var a := PI * i / n_; line.append(Vector3(-ROUND * cos(a), high + ROUND * sin(a), b))
		for i in n_ + 1: var a := PI * i / n_; line.append(Vector3(ROUND * cos(a), low - ROUND * sin(a), b))
		line.append(line[0]); s.tube(line, 0.036, "rope", 6 if not s.low else 4)
	# a roof, and the notice
	load("res://scripts/buildings/pieces.gd")._little_roof(s, X * 2.0 + 1.3, Z * 2.0 + 1.7, top + 0.02)
	var at := Vector3(X - 0.62, 0, Z + 0.36); var g_: float = under.call(at.x, at.z); s.another(); for e: float in [-0.5, 0.5]: s.post(at + Vector3(e, g_ - 0.3, 0), 2.06 - g_ + 0.3, 0.05, "bark", 8)
	s.box(Vector3(1.16, 0.78, 0.05), at + Vector3(0, 1.62, 0.0), "sign"); s.box(Vector3(1.28, 0.06, 0.14), at + Vector3(0, 2.05, 0.0), "wood")


## Out at the top: boards on posts, and round the corner to where there's ground again.
static func _landing(s, _r, _look, _p, rise_: float, under: Callable) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var x1 := -ROUND - TUB - 0.10; var x0 := x1 - 2.0; var z1 := Z - 0.05; var z0 := -Z - 0.05; var w1 := x0 + 1.75; var far := z0
	while far > z0 - 12.0 and under.call((x0 + w1) * 0.5, far) < rise_ - 0.22: far -= 0.25
	far -= 0.6; var n := 8
	for k in n: s.another(); var t := (k + 0.5) / n; s.box(Vector3(2.0 / n - 0.012, 0.08, z1 - z0), Vector3(lerpf(x0, x1, t), rise_ - 0.04, (z0 + z1) * 0.5), ["floor", "wood", "floor"][k % 3])
	var m := roundi((z0 - far) / 0.29); for k in m: s.another(); s.box(Vector3(w1 - x0, 0.07, 0.275), Vector3((x0 + w1) * 0.5, rise_ - 0.035, lerpf(z0, far, (k + 0.5) / m)), ["floor", "wood", "floor", "floor"][k % 4])
	s.solid(Vector3(x1 - x0, 0.30, z1 - z0), Vector3((x0 + x1) * 0.5, rise_ - 0.15, (z0 + z1) * 0.5)); s.solid(Vector3(w1 - x0, 0.30, z0 - far), Vector3((x0 + w1) * 0.5, rise_ - 0.15, (z0 + far) * 0.5))
	for x: float in [x0 + 0.12, x1 - 0.10]: s.beam(Vector3(x, rise_ - 0.17, z0), Vector3(x, rise_ - 0.17, z1), 0.15, 0.18, "bark")
	for x: float in [x0 + 0.14, w1 - 0.14]: s.beam(Vector3(x, rise_ - 0.16, far), Vector3(x, rise_ - 0.16, z0), 0.14, 0.17, "bark")
	var feet := [Vector2(x0 + 0.14, z1 - 0.12), Vector2(x0 + 0.14, z0 + 0.1)]; var z := z0 - 2.4; while z > far + 1.0: feet.append(Vector2(x0 + 0.14, z)); feet.append(Vector2(w1 - 0.14, z)); z -= 2.4
	for q: Vector2 in feet: var g: float = under.call(q.x, q.y); if g > rise_ - 0.6: continue
	for q: Vector2 in feet:
		var g: float = under.call(q.x, q.y); if g > rise_ - 0.5: continue
		s.another(); s.beam(Vector3(q.x, g - 0.6, q.y), Vector3(q.x, rise_ - 0.2, q.y), 0.19, 0.19, "bark"); s.stand(Vector3(0.42, 0.44, 0.42), Vector3(q.x, g - 0.24, q.y), "rubble"); if rise_ - g > 2.0: s.solid(Vector3(0.2, rise_ - g, 0.2), Vector3(q.x, (rise_ + g) * 0.5 - 0.1, q.y))
	# its rails: everywhere but at the tub and at the end
	for q in [[Vector3(x0 + 0.08, 0, far + 0.3), Vector3(x0 + 0.08, 0, z1)], [Vector3(x0 + 0.08, 0, z1 - 0.06), Vector3(x1, 0, z1 - 0.06)], [Vector3(w1 - 0.08, 0, far + 0.3), Vector3(w1 - 0.08, 0, z0 + 0.06)], [Vector3(w1, 0, z0 + 0.06), Vector3(x1, 0, z0 + 0.06)]]:
		var a: Vector3 = q[0] + Vector3.UP * rise_; var b: Vector3 = q[1] + Vector3.UP * rise_; var long := a.distance_to(b); var posts := maxi(1, roundi(long / 1.6)); if long < 0.2: continue
		for k in posts + 1: s.another(); s.beam(a.lerp(b, float(k) / posts), a.lerp(b, float(k) / posts) + Vector3.UP * 1.06, 0.10, 0.10, "red_paint")
		for y: float in [0.45, 0.98]: s.beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, 0.09, "red_paint")
		s.solid(Vector3(absf(b.x - a.x) + 0.10, 1.1, absf(b.z - a.z) + 0.10), (a + b) * 0.5 + Vector3.UP * 0.55)
	for q: Vector2 in [Vector2(x0 + 0.08, z1 - 0.06), Vector2(x0 + 0.08, far + 0.3)]: s.another(); s.beam(Vector3(q.x, rise_, q.y), Vector3(q.x, rise_ + 1.9, q.y), 0.10, 0.10, "red_paint"); s.beam(Vector3(q.x, rise_ + 1.84, q.y), Vector3(q.x + 0.5, rise_ + 1.84, q.y), 0.07, 0.08, "red_paint"); s.hang(rise_ + 1.8, 0.3, 0.3); s.egg(Vector3(q.x + 0.42, rise_ + 1.50, q.y), Vector3(0.17, 0.15, 0.17), "lantern", Basis(), 12, 8); s.tube(PackedVector3Array([Vector3(q.x + 0.42, rise_ + 1.62, q.y), Vector3(q.x + 0.42, rise_ + 1.82, q.y)]), 0.012, "rope", 5); s.unhang()


## A thing that turns about z: drawn lying down, stood up.
static func _upright(s, draw: Callable) -> void: var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO); draw.call(); s.at = was


static func _hoop(s, far: float, y: float, wide: float, deep: float, finish: String, many := 28) -> void: s.turned(PackedVector2Array([Vector2(far - deep, y - wide), Vector2(far, y - wide), Vector2(far, y + wide), Vector2(far - deep, y + wide), Vector2(far - deep, y - wide)]), Vector3.ZERO, finish, many)


static func _pair(s, _r, _look, _p, driven: bool) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var many := 28 if not s.low else 16
	_upright(s, func(): for b: float in [-1.15, 1.15]: _hoop(s, ROUND - 0.02, b - 0.085, 0.03, 0.17, "wood", many); _hoop(s, ROUND - 0.02, b + 0.085, 0.03, 0.17, "wood", many); _hoop(s, ROUND - 0.10, b, 0.06, 0.08, "bark", many); s.turned(PackedVector2Array([Vector2(0, b - 0.15), Vector2(0.17, b - 0.15), Vector2(0.17, b + 0.15), Vector2(0, b + 0.15)]), Vector3.ZERO, "bronze", 12))
	for b: float in [-1.15, 1.15]: for k in 6: var a := TAU * k / 6.0; var u := Vector3(cos(a), sin(a), 0); s.another(); s.beam(u * 0.12 + Vector3(0, 0, b), u * (ROUND - 0.12) + Vector3(0, 0, b), 0.09, 0.13, "red_paint")
	s.beam(Vector3(0, 0, -Z - (0.72 if driven else 0.2)), Vector3(0, 0, Z + 0.2), 0.13, 0.13, "bronze")
	if driven:                                             # (the one the belt from the treadwheel goes round)
		_upright(s, func(): var y := Z + 0.45; _hoop(s, 0.96, y - 0.10, 0.03, 0.14, "wood", many); _hoop(s, 0.96, y + 0.10, 0.03, 0.14, "wood", many); _hoop(s, 0.88, y, 0.07, 0.07, "bark", many))
		for k in 4: var a := TAU * k / 4.0; var u := Vector3(cos(a), sin(a), 0); s.beam(u * 0.1 + Vector3(0, 0, -Z - 0.45), u * 0.84 + Vector3(0, 0, -Z - 0.45), 0.08, 0.10, "wood")


static func _tub(s, r: RandomNumberGenerator, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var n := 26; var wide := func(t: float) -> float: return TUB - 0.05 + 0.07 * sin(PI * clampf(0.16 + 0.62 * t, 0.0, 1.0))
	for k in 7: s.another(); var x := (k - 3) * 0.265; var long := sqrt(maxf(0.93 * 0.93 - x * x, 0.04)); s.box(Vector3(0.255, 0.07, long * 2.0), Vector3(x, -HANG - 0.035, 0), ["floor", "wood"][k % 2])
	for x: float in [-0.5, 0.5]: s.beam(Vector3(x, -HANG - 0.12, -0.78), Vector3(x, -HANG - 0.12, 0.78), 0.12, 0.11, "bark")
	# its staves, but for the two ways in (in at the front, out at the side)
	for k in n:
		var a := wrapf(TAU * (k + 0.5) / n, -PI, PI); if absf(a) < 0.66 or absf(a + PI * 0.5) < 0.66: continue
		s.another(); var rows := []; var top := RIM + r.randf_range(-0.025, 0.02)
		for i in 4:
			var t := i / 3.0; var row := PackedVector3Array(); for e: float in [-0.48, 0.0, 0.48]: var b := a + TAU / n * e; row.append(Vector3(sin(b), 0, cos(b)) * wide.call(t) + Vector3.UP * (-HANG - 0.13 + t * (top + 0.13)))
			rows.append(row)
		s.sheet(rows, ["wood", "floor", "under"][r.randi() % 3], false); var back := []
		for q in rows:
			var row := PackedVector3Array(); for v: Vector3 in q: var f := Vector3(v.x, 0, v.z).normalized(); row.append(v - f * 0.055)
			back.append(row)
		s.sheet(back, "wood", true); var lip: PackedVector3Array = rows[3]; var lin: PackedVector3Array = back[3]; for j in 2: s.quad(lip[j], lip[j + 1], lin[j + 1], lin[j], "wood")
	for q in [[0.10, 0.0], [0.62, 0.012]]:
		for part in [[0.66, PI * 1.5 - 0.66], [-PI * 0.5 + 0.66, -0.66]]:
			var line := PackedVector3Array(); var steps := maxi(2, roundi((part[1] - part[0]) / 0.2)); for i in steps + 1: var a := lerpf(part[0], part[1], float(i) / steps); line.append(Vector3(sin(a), 0, cos(a)) * (wide.call(q[0]) + 0.012 + q[1]) + Vector3.UP * (-HANG - 0.13 + q[0] * (RIM + 0.13)))
			s.tube(line, 0.026, "bronze", 5)
	# what it hangs by: four posts, a frame, and the bar between the ropes
	for a: float in [-0.72, 0.72]:
		for b: float in [-0.70, 0.70]: s.beam(Vector3(a, -HANG - 0.1, b), Vector3(a, -0.17, b), 0.085, 0.085, "red_paint")
		s.beam(Vector3(a, -0.19, -0.76), Vector3(a, -0.19, 0.76), 0.09, 0.10, "red_paint")
	for b: float in [-0.70, 0.70]: s.beam(Vector3(-0.78, -0.10, b), Vector3(0.78, -0.10, b), 0.09, 0.11, "red_paint")
	s.beam(Vector3(0, 0, -1.24), Vector3(0, 0, 1.24), 0.085, 0.085, "bronze"); for b: float in [-0.70, 0.70]: s.box(Vector3(0.18, 0.16, 0.12), Vector3(0, -0.02, b), "bronze")
	s.another(); s.hang(-0.15, 0.3, 0.3); s.egg(Vector3(0.44, -0.52, -0.42), Vector3(0.15, 0.13, 0.15), "lantern", Basis(), 12, 8); s.tube(PackedVector3Array([Vector3(0.44, -0.40, -0.42), Vector3(0.44, -0.16, -0.42)]), 0.012, "rope", 5); s.unhang()


## Two bars and a bit of cloth: shut as long as it's going.
static func _door(s, _r, _look, _p, half: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; for y: float in [0.42, 0.86]: s.beam(Vector3(-half, y, 0), Vector3(half, y, 0), 0.06, 0.08, "red_paint")
	for k in 3: var x := lerpf(-half, half, k / 2.0) * 0.94; s.beam(Vector3(x, 0.34, 0), Vector3(x, 0.94, 0), 0.055, 0.055, "wood")


static func _treadwheel(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var many := 24 if not s.low else 14; var deep := 0.48
	_upright(s, func(): for b: float in [-deep, deep]: _hoop(s, TREAD + 0.03, b, 0.035, 0.17, "wood", many))
	for k in many: var a := TAU * (k + 0.5) / many; var u := Vector3(cos(a), sin(a), 0); s.another(); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, a), u * (TREAD - 0.045)); s.box(Vector3(0.05, TAU * TREAD / many - 0.03, deep * 2.0), Vector3.ZERO, ["floor", "wood"][k % 2]); s.at = was
	for k in 6: var a := TAU * k / 6.0; var u := Vector3(cos(a), sin(a), 0); s.beam(u * 0.08 + Vector3(0, 0, -deep), u * (TREAD - 0.1) + Vector3(0, 0, -deep), 0.08, 0.10, "red_paint")      # (spokes only at the back: there's somebody in it)
	s.beam(Vector3(0, 0, -deep - 0.85), Vector3(0, 0, -deep + 0.08), 0.11, 0.11, "bronze")
	_upright(s, func(): var y := deep + 0.72; _hoop(s, 0.48, y - 0.10, 0.03, 0.46, "wood", many); _hoop(s, 0.48, y + 0.10, 0.03, 0.46, "wood", many); _hoop(s, 0.42, y, 0.07, 0.12, "bark", many))


## What the treadwheel turns in, and the belt from it up to the tower. [down]: how far it is to the ground.
static func _frame(s, _r, _look, _p, down: float, at: Vector3, low: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for b: float in [-0.66, -1.02]: for e: float in [-1.0, 1.0]: s.another(); s.beam(Vector3(e * 0.95, down - 0.3, b), Vector3(e * 0.08, 0.16, b), 0.14, 0.15, "bark"); s.stand(Vector3(0.36, 0.30, 0.34), Vector3(e * 0.95, down - 0.16, b), "rubble")
	for b: float in [-0.66, -1.02]: s.beam(Vector3(-0.62, down * 0.55, b), Vector3(0.62, down * 0.55, b), 0.10, 0.12, "wood")
	# (nobody's to put their nose in it)
	s.solid(Vector3(TREAD * 2.0 + 0.1, 2.0, 0.10), Vector3(0, down + 0.95, 0.56)); for y: float in [0.45, 0.95]: s.beam(Vector3(-1.5, down + y, 0.60), Vector3(1.5, down + y, 0.60), 0.06, 0.08, "red_paint")
	for e: float in [-1.0, 1.0]: s.beam(Vector3(e * 1.5, down - 0.4, 0.60), Vector3(e * 1.5, down + 1.05, 0.60), 0.10, 0.10, "red_paint"); s.solid(Vector3(0.10, 2.0, 1.2), Vector3(e * 1.5, down + 0.95, 0))
	var there := Vector3(-at.x, low - at.y, 0); var way := Vector2(there.x, there.y).normalized(); var side := Vector2(-way.y, way.x); var open := asin(clampf((0.88 - 0.42) / Vector2(there.x, there.y).length(), -1.0, 1.0)); var line := PackedVector3Array(); var z := -1.20
	for i in 9: var a := PI * 0.5 + open + (PI - 2.0 * open) * i / 8.0; var u := way * cos(a) + side * sin(a); line.append(Vector3(u.x * 0.43, u.y * 0.43, z))
	for i in 11: var a := -PI * 0.5 - open + (PI + 2.0 * open) * i / 10.0; var u := way * cos(a) + side * sin(a); line.append(Vector3(there.x + u.x * 0.89, there.y + u.y * 0.89, z))
	line.append(line[0]); s.tube(line, 0.034, "rope", 6)
