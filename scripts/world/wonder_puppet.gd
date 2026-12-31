extends Node3D
## The puppet (docs/wonderland.md; the owner: "a torn puppet that is dressed like alice"). A marionette, bigger than you, in Alice's blue dress and apron. It's torn, the stuffing's coming out, and one of its
## button eyes is down to the thread. It hangs by its shoulders from a wooden cross, and the string on that goes up into the dark, further than anybody's looked.
##
## It isn't anybody and it never says a word. While you're looking it only hangs there. When nobody is, it's somewhere else, always turned your way. Go right up to it and wait, and its head comes up.
## When the lanterns come back on (wonder_dread.gd) it's in front of you.
##
## It hangs for real: sixteen points, what holds them apart, and strings. Every machine has its own: it's only ever seen, never felt.

const LIFE := preload("res://scripts/world/wonder_life.gd")
const THINGS := preload("res://scripts/world/wonder_things.gd")
const SIZE := 1.45
const COLOURS := {"cream": Color("8f7c5a"), "cloth_blue": Color("35516b"), "cloth": Color("857759"), "rope": Color("836a35"), "banner": Color("17141a"), "dark": Color("171113"), "red_paint": Color("7a332c"), "wool": Color("bdb298"), "hay": Color("96803f"), "wood": Color("40301f"), "cloth_green": Color("4f4a2c"), "earth": Color("453827")}
enum {NECK, HIP, HEAD, SL, SR, EL, ER, HL, HR, JL, JR, KL, KR, FL, FR, FRONT}
const REST := [Vector3(0, 1.16, 0), Vector3(0, 0.74, 0), Vector3(0, 1.45, 0.01), Vector3(0.17, 1.12, 0), Vector3(-0.17, 1.12, 0), Vector3(0.21, 0.85, 0), Vector3(-0.21, 0.85, 0), Vector3(0.22, 0.58, 0.02), Vector3(-0.22, 0.58, 0.02), Vector3(0.085, 0.70, 0), Vector3(-0.085, 0.70, 0), Vector3(0.09, 0.40, 0.03), Vector3(-0.09, 0.40, 0.03), Vector3(0.09, 0.08, 0), Vector3(-0.09, 0.08, 0), Vector3(0, 0.98, 0.16)]
const RIGID := [NECK, HIP, SL, SR, JL, JR, FRONT]
const LIMBS := [[NECK, HEAD], [SL, EL], [EL, HL], [SR, ER], [ER, HR], [JL, KL], [KL, FL], [JR, KR], [KR, FR]]
const HELD := [SL, SR, HEAD, HL, HR, KL, KR]
## How far under the cross each of those is, and how far it's out from the middle of it (across, in front). The shoulders carry it.
const POSES := {
	"limp": [[1.30, 0.17, 0.0], [1.30, -0.17, 0.0], [1.42, 0.0, 0.10], [2.4, 0.42, 0.10], [2.4, -0.42, 0.10], [2.6, 0.2, 0.3], [2.6, -0.2, 0.3]],
	"curtsy": [[1.30, 0.17, 0.0], [1.36, -0.17, 0.0], [1.20, 0.12, 0.06], [1.62, 0.55, 0.05], [1.66, -0.55, 0.05], [1.78, 0.14, 0.24], [2.6, -0.2, 0.3]],
	"wave": [[1.34, 0.17, 0.0], [1.28, -0.17, 0.0], [1.12, 0.10, 0.04], [2.4, 0.42, 0.10], [0.62, -0.50, 0.12], [2.6, 0.2, 0.3], [2.6, -0.2, 0.3]],
	"reach": [[1.30, 0.17, 0.0], [1.30, -0.17, 0.0], [1.05, 0.0, 0.05], [1.36, 0.26, 0.62], [1.30, -0.26, 0.62], [2.6, 0.2, 0.3], [2.6, -0.2, 0.3]],
	"dance": [[1.24, 0.17, 0.0], [1.40, -0.17, 0.0], [1.30, 0.20, 0.0], [0.72, 0.42, 0.06], [1.86, -0.60, 0.0], [2.6, 0.2, 0.3], [1.72, -0.30, 0.30]]}
## Where it hangs: the middle of the cross. Over the edge of things, mostly.
const SPOTS := [Vector3(-10.5, 41.6, -10.6), Vector3(3.6, 34.0, 15.5), Vector3(-4.6, 43.6, 23.0), Vector3(10.6, 27.6, -19.0), Vector3(-0.6, 37.6, -22.4), Vector3(4.6, 35.2, -4.6), Vector3(-0.4, 27.0, 3.0), Vector3(-7.0, 14.2, 3.0), Vector3(-32.6, 48.6, 12.0), Vector3(20.0, 21.8, 14.0), Vector3(-16.4, 35.8, 7.6), Vector3(-9.0, 35.4, 4.0)]

var place: Node3D; var dread: Node3D; var moves := 0; var hits := 0; var stare := 0.0; var pose := "limp"; var cross := Vector3.ZERO; var way := 0.0; var spot := -1
var p := PackedVector3Array(); var was := PackedVector3Array(); var _ties := []; var _parts := {}; var _strings := []; var _blind := 0.0; var _wait := 3.0; var _t := 0.0; var _close := 0.0; var _r := RandomNumberGenerator.new(); var _body: StaticBody3D; var _skirt := Vector3.DOWN; var _bar: Node3D; var _held := []


func setup(w: Node3D, d: Node3D) -> void:
	name = "Puppet"; place = w; dread = d; _r.seed = 1865
	for q in REST: p.append(q * SIZE)
	was = p.duplicate()
	for i in RIGID.size(): for j in range(i + 1, RIGID.size()): _ties.append([RIGID[i], RIGID[j], p[RIGID[i]].distance_to(p[RIGID[j]])])
	for q in LIMBS: _ties.append([q[0], q[1], p[q[0]].distance_to(p[q[1]])])
	for q in [["Torso", torso], ["Skirt", skirt], ["Head", head], ["Hair", hair], ["ArmL", limb.bind(0.27, 0.050, true, false)], ["HandL", hand.bind(0.27)], ["ArmR", limb.bind(0.27, 0.050, true, true)], ["HandR", hand.bind(0.27)], ["ThighL", limb.bind(0.30, 0.058, false, false)], ["ShinL", shin.bind(0.32, true)], ["ThighR", limb.bind(0.30, 0.058, false, true)], ["ShinR", shin.bind(0.32, false)]]:
		var n: Node3D = THINGS.own(self, "puppet " + q[0], q[1], Vector3.ZERO, 0.0, 110.0, COLOURS, q[0]); _parts[q[0]] = n
	_bar = THINGS.own(self, "puppet cross", bar, Vector3.ZERO, 0.0, 110.0, COLOURS, "Cross")
	var thread := CylinderMesh.new(); thread.top_radius = 0.007; thread.bottom_radius = 0.007; thread.height = 1.0; thread.radial_segments = 5; thread.rings = 0; var paint := StandardMaterial3D.new(); paint.albedo_color = Color("8f8468"); paint.roughness = 1.0; thread.material = paint
	for k in HELD.size() + 1: var m := MeshInstance3D.new(); m.name = "String"; m.mesh = thread; m.visibility_range_end = 60.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m, true); _strings.append(m)
	_body = Cloth.new(); _body.name = "Body"; _body.puppet = self; var c := CollisionShape3D.new(); var o := CapsuleShape3D.new(); o.radius = 0.30; o.height = 1.5; c.shape = o; _body.add_child(c); add_child(_body)
	put(0, "limp", PI / 2)


## It's there, and it's been hanging there for a while.
func put(k: int, how: String, turn: float, at := Vector3.INF) -> void:
	spot = k; pose = how; cross = SPOTS[k] if at == Vector3.INF else at; way = turn; moves += 1; stare = 0.0; _close = 0.0; var to := Transform3D(Basis(Vector3.UP, way), cross - Vector3(0, (REST[SL].y + POSES[pose][0][0]) * SIZE, 0))
	for i in p.size(): p[i] = to * (REST[i] * SIZE); was[i] = p[i]
	for i in 150: _hang(1.0 / 60.0, 0.93)
	_draw()


## Cut the strings and it falls down; it does nothing of its own. (Points where they were, points where they're going, and nothing further from its neighbour than it ought to be.)
func _hang(dt: float, keep := 0.988) -> void:
	for i in p.size(): var now := p[i]; p[i] = now + (now - was[i]) * keep + Vector3(0, -9.8 * dt * dt, 0); was[i] = now
	var turn := Basis(Vector3.UP, way + 0.05 * sin(_t * 0.31)) * Basis(Vector3.BACK, 0.05 * sin(_t * 0.47)); var how: Array = POSES[pose]; _held.clear()
	for k in HELD.size(): _held.append(cross + turn * Vector3(how[k][1], -0.04, how[k][2]) * SIZE)
	for n in 5:
		for q in _ties: var d: Vector3 = p[q[1]] - p[q[0]]; var off: Vector3 = d * (0.5 * (1.0 - q[2] / maxf(d.length(), 0.001))); p[q[0]] += off; p[q[1]] -= off
		var down := p[HEAD] - p[FRONT]; if down.length() < 0.24 * SIZE: p[HEAD] += down.normalized() * (0.24 * SIZE - down.length())      # (its chin's on its chest, not in it)
		for k in HELD.size(): var long: float = how[k][0] * SIZE; var d: Vector3 = p[HELD[k]] - _held[k]; if d.length() > long: p[HELD[k]] = _held[k] + d.normalized() * long


func _physics_process(dt: float) -> void:
	if dread.here <= 0.0: return
	_t += dt; var now: Array = dread.guests(); if now.is_empty(): return
	var mid := global_position + p[NECK]; var who: Node3D = null; var near := INF; for q in now: var d: float = q.global_position.distance_to(mid); if d < near: near = d; who = q
	if near < 60.0: _hang(minf(dt, 0.033)); _lift(dt, who, near); _draw()
	if dread.dark > 3.2 and dread.dark < 5.0 and _wait > 0.0: _in_front(who); return
	if dread.dark >= 0.0: return
	if dread.seen(mid, 1.4): _blind = 0.0; return
	_blind += dt; if _blind < _wait: return
	_blind = 0.0; _wait = _r.randf_range(2.0, 7.0); _go(now, who)


## Somewhere else: near enough to be seen, not so near that you'd have heard it, and not where anybody's looking.
func _go(now: Array, who: Node3D) -> void:
	var best := -1; var good := -INF
	for k in SPOTS.size():
		var at: Vector3 = global_position + SPOTS[k] - Vector3(0, 1.8, 0); var d: float = now.map(func(q): return q.global_position.distance_to(at)).min(); if k == spot or d < 5.0 or dread.seen(at, 1.6): continue
		var score := -absf(d - 11.0) + _r.randf() * 7.0; if score > good: good = score; best = k
	if best >= 0: put(best, POSES.keys()[_r.randi() % POSES.size()], _toward(global_position + SPOTS[best], who))
func _toward(from: Vector3, who: Node3D) -> float: var d := who.global_position - from; return atan2(d.x, d.z)


## In the dark it's let down in front of somebody, with its arms out. It'll be hanging there quite still when the light's back.
func _in_front(who: Node3D) -> void:
	_wait = -1.0; _blind = 0.0; var out := Vector3.FORWARD; if who.get("cam") is Node3D: out = -who.cam.global_basis.z
	out.y = 0.0; if out.length() < 0.1: return
	out = out.normalized(); var at: Vector3 = who.global_position + out * 5.6 + Vector3(0, (REST[SL].y + POSES.reach[0][0]) * SIZE + 0.15, 0); var space := get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 1.0, at - Vector3.UP * 2.4, 1)).is_empty() or not space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 3.4, 1)).is_empty(): return
	put(spot, "reach", _toward(at, who), at - global_position)


## Right up to it, and wait. The head's the only thing that moves.
func _lift(dt: float, who: Node3D, near: float) -> void:
	_close = _close + dt if near < 6.5 else maxf(_close - dt * 2.0, 0.0); stare = move_toward(stare, 1.0 if _close > 2.2 else 0.0, dt * (0.30 if _close > 2.2 else 1.5)); if stare > 0.0: _face = global_transform.affine_inverse() * (who.global_position + Vector3.UP * 0.9)
	if _wait < 0.0 and dread.dark < 0.0: _wait = 3.0
var _face := Vector3.ZERO; var _locks := Vector3.UP


func _draw() -> void:
	var right := (p[SL] - p[SR]).normalized(); var up := (p[NECK] - p[HIP]).normalized(); var front := right.cross(up).normalized(); up = front.cross(right).normalized(); var chest := Basis(right, up, front); _parts.Torso.transform = Transform3D(chest.scaled(Vector3.ONE * SIZE), p[HIP])
	var knees := ((p[KL] + p[KR]) * 0.5 - p[HIP]).normalized(); _skirt = (_skirt.lerp((Vector3.DOWN * 1.2 + knees).normalized(), 0.12)).normalized(); _parts.Skirt.transform = Transform3D(_along(-_skirt, front).scaled(Vector3.ONE * SIZE), p[HIP] + up * 0.05)
	var hang := _along((p[HEAD] - p[NECK]).normalized(), front); if stare > 0.001: hang = Basis(hang.get_rotation_quaternion().slerp(Basis.looking_at(p[HEAD] - _face, Vector3.UP).get_rotation_quaternion() * Quaternion(Vector3.BACK, 0.35), smoothstep(0.0, 1.0, stare)))
	_parts.Head.transform = Transform3D(hang.scaled(Vector3.ONE * SIZE), p[NECK])
	var skull := p[NECK] + hang * Vector3(0, 0.175, 0.005) * SIZE; var level := (hang.y * 0.25 + Vector3.UP * 0.85 + (p[HEAD] - was[HEAD]) * 6.0).normalized(); _locks = _locks.lerp(level, 0.10).normalized(); _parts.Hair.transform = Transform3D(_along(_locks, hang.z if absf(hang.z.dot(_locks)) < 0.95 else front).scaled(Vector3.ONE * SIZE), skull)
	for q in [["ArmL", SL, EL], ["HandL", EL, HL], ["ArmR", SR, ER], ["HandR", ER, HR], ["ThighL", JL, KL], ["ShinL", KL, FL], ["ThighR", JR, KR], ["ShinR", KR, FR]]: _parts[q[0]].transform = Transform3D(_along((p[q[1]] - p[q[2]]).normalized(), front).scaled(Vector3.ONE * SIZE), p[q[1]])
	_bar.transform = Transform3D((Basis(Vector3.UP, way + 0.05 * sin(_t * 0.31)) * Basis(Vector3.BACK, 0.05 * sin(_t * 0.47))).scaled(Vector3.ONE * SIZE), cross); _body.transform = Transform3D(chest, p[HIP])
	for k in HELD.size(): _tie(_strings[k], _held[k], p[HELD[k]])
	_tie(_strings[-1], cross, cross + Vector3(0.0, 30.0, 0.0))
func _tie(m: MeshInstance3D, a: Vector3, b: Vector3) -> void: var d := b - a; m.transform = Transform3D(_along(d.normalized(), Vector3.BACK) * Basis.from_scale(Vector3(1, d.length(), 1)), (a + b) * 0.5)
static func _along(up: Vector3, front: Vector3) -> Basis:
	var side := up.cross(front); if side.length() < 0.05: side = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.UP)
	side = side.normalized(); return Basis(side, up, side.cross(up))


## Hit it and it swings, and loses some more of what's in it. It doesn't mind. It'll remember, though.
func hurt(push: Vector3) -> void:
	hits += 1; for i in p.size(): was[i] -= push * (0.055 if i in RIGID else 0.09) * _r.randf_range(0.7, 1.3)
	LIFE.sfx(_body, "thud", -14.0, 0.7, 0.5); var bits = load("res://scripts/effects/bits.gd").of(self); if bits: bits.burst(global_position + p[FRONT], "wool", Color("e4dcc8"), 10, push.normalized(), Vector3(0.15, 0.2, 0.15), 2.2, false)
	_wait = 0.4


class Cloth extends StaticBody3D:
	var puppet: Node3D
	func smash_at(charged: bool, _at: Vector3, normal: Vector3) -> bool: puppet.hurt(-normal * (2.2 if charged else 1.3)); return true
	func get_hit(dir: Vector3, hard: float, _who = null) -> void: puppet.hurt(dir.normalized() * clampf(hard * 0.2, 0.8, 2.2))


# ------------------------------------------------------------------------------------------- what it's sewn from (a doll of 1.6, 0 at its own joint, +z in front)

static func _stitch(s, a: Vector3, b: Vector3, n: int, out: Vector3, finish := "dark") -> void:
	s.tube(PackedVector3Array([a, b]), 0.0035, finish, 4); var side := (b - a).cross(out).normalized() * 0.018; for k in n: var m := a.lerp(b, (k + 0.5) / n) + out.normalized() * 0.003; s.tube(PackedVector3Array([m - side, m + side * 0.8 + (b - a) * 0.02]), 0.0035, finish, 4)
static func _stuffing(s, r: RandomNumberGenerator, at: Vector3, out: Vector3, much: float) -> void:
	for k in 9: s.egg(at + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * 0.035 * much + out * r.randf_range(0.0, 0.05) * much, Vector3(r.randf_range(0.016, 0.034), r.randf_range(0.014, 0.028), r.randf_range(0.016, 0.034)) * much, "wool", Basis(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * 3.0), 8, 5)
	for k in 7: var d := (out + Vector3(r.randf_range(-1, 1), r.randf_range(-1.2, 0.4), r.randf_range(-1, 1)) * 0.7).normalized(); s.tube(THINGS.bent([at, at + d * 0.06 * much, at + d * 0.12 * much + Vector3(0, -0.03, 0)], 4), 0.0028, "hay", 4)


static func torso(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); s.egg(Vector3(0, 0.05, 0), Vector3(0.135, 0.11, 0.105), "cloth_blue", Basis.IDENTITY, 18, 10)
	var rows := []; for q in [[0.03, 0.128, 0.098], [0.12, 0.112, 0.088], [0.22, 0.135, 0.100], [0.32, 0.150, 0.102], [0.385, 0.125, 0.085], [0.42, 0.060, 0.055]]:
		var row := PackedVector3Array(); for k in 25: var a := TAU * k / 24.0; row.append(Vector3(sin(a) * q[1], q[0], cos(a) * q[2]) * Vector3(1.0 + 0.02 * sin(k * 5.0), 1, 1.0 + 0.02 * sin(k * 7.0)))
		rows.append(row)
	s.sheet(rows, "cloth_blue", true); s.turned(PackedVector2Array([Vector2(0.044, 0.385), Vector2(0.040, 0.46)]), Vector3.ZERO, "cream", 12)
	var bib := []; for i in 7:
		var t := i / 6.0
		var row := PackedVector3Array()
		for k in 9: var u := k / 8.0 - 0.5; row.append(Vector3(u * lerpf(0.19, 0.155, t), 0.04 + 0.30 * t, sqrt(maxf(1.0 - pow(u * 0.19 / 0.15, 2.0), 0.0)) * lerpf(0.100, 0.112, sin(t * PI)) + 0.006))
		bib.append(row)
	s.sheet(bib, "cloth", true); s.sheet(bib, "cloth", false)
	for x: float in [-1.0, 1.0]:                                           # the apron's shoulders, in frills, and what were puffed sleeves
		s.tube(THINGS.bent([Vector3(x * 0.075, 0.33, 0.10), Vector3(x * 0.105, 0.415, 0.03), Vector3(x * 0.09, 0.36, -0.09), Vector3(x * 0.02, 0.06, -0.105)], 10), 0.016, "cloth", 6)
		for k in 7: var a := 0.3 + k * 0.32; s.egg(Vector3(x * (0.115 + 0.012 * (k % 2)), 0.375 + 0.035 * sin(a), 0.085 * cos(a)), Vector3(0.030, 0.007, 0.022), "cloth", Basis(Vector3.BACK, x * -0.5), 8, 4)
		if x > 0.0: s.egg(Vector3(x * 0.165, 0.385, 0), Vector3(0.058, 0.062, 0.060), "cloth_blue", Basis(Vector3.BACK, x * -0.5), 14, 8)
		else: _stuffing(s, r, Vector3(-0.165, 0.375, 0.0), Vector3(-1, 0.1, 0.1), 0.55); s.tube(THINGS.bent([Vector3(-0.135, 0.40, 0.04), Vector3(-0.19, 0.36, 0.05), Vector3(-0.20, 0.27, 0.045)], 5), PackedFloat32Array([0.018, 0.020, 0.017, 0.013, 0.008, 0.002]), "cloth_blue", 5)
	s.turned(PackedVector2Array([Vector2(0.052, 0.415), Vector2(0.085, 0.408), Vector2(0.098, 0.388), Vector2(0.090, 0.384)]), Vector3.ZERO, "cloth", 18)
	# the tear, from the ribs down to the waist, and what's in there
	var cut := PackedVector3Array(); var y := 0.31; for k in 6: cut.append(Vector3(-0.055 - 0.012 * k + 0.012 * (k % 2), y - 0.045 * k, 0.108 - 0.004 * k))
	s.tube(cut, PackedFloat32Array([0.003, 0.016, 0.024, 0.026, 0.017, 0.003]), "dark", 7); _stuffing(s, r, Vector3(-0.078, 0.185, 0.108), Vector3(-0.2, -0.3, 1), 0.85)
	for k in 3: var m: Vector3 = cut[1 + k]; s.tube(PackedVector3Array([m + Vector3(-0.035, 0.008, 0.008), m + Vector3(0, 0, 0.022), m + Vector3(0.035, -0.006, 0.012)]), 0.0032, "dark", 4)
	for k in 3: s.egg(Vector3(0.0, 0.10 + 0.085 * k, -0.092), Vector3(0.011, 0.011, 0.006), "wool", Basis.IDENTITY, 7, 4)
	for e: float in [-1.0, 1.0]: s.egg(Vector3(e * 0.075, 0.055, -0.125), Vector3(0.075, 0.042, 0.018), "cloth", Basis(Vector3.BACK, e * 0.35), 10, 6); s.tube(THINGS.bent([Vector3(e * 0.01, 0.05, -0.125), Vector3(e * 0.05, -0.10, -0.150), Vector3(e * 0.07, -0.26, -0.165)], 5), PackedFloat32Array([0.012, 0.016, 0.018, 0.018, 0.016, 0.006]), "cloth", 5)
	s.egg(Vector3(0, 0.055, -0.13), Vector3(0.024, 0.026, 0.02), "cloth", Basis.IDENTITY, 8, 5)


## The dress, from the waist: folds, a hem that's been caught on things, a petticoat, and the apron over it with half its frill gone.
static func skirt(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var n := 48
	for q in [["cloth", 0.205, 0.33, 0.30, 0.018], ["cloth_blue", 0.235, 0.30, 0.0, 0.030]]:
		var hem := []; for k in n: hem.append((0.0 if r.randf() < 0.45 else r.randf_range(0.01, 0.070)) + (0.170 if k in [9, 10, 30, 41] else 0.09 if k in [8, 11, 29, 31, 40, 42, 20] else 0.0))
		var rows := []
		for i in 8:
			var t := i / 7.0; var row := PackedVector3Array()
			for k in n + 1: var a := TAU * k / n; var fold := 1.0 + (0.10 * sin(a * 9.0 + 0.6 * sin(a * 2.0)) + 0.05 * sin(a * 14.0 + 1.0)) * t; var wide := lerpf(0.110, q[1], pow(t, 0.72)) * fold; row.append(Vector3(sin(a) * wide * 1.08, 0.03 - (q[2] - hem[k % n]) * t, cos(a) * wide))
			rows.append(row)
		s.sheet(rows, q[0], true); s.sheet(rows, q[0], false)
	var apron := []; for i in 7:
		var t := i / 6.0
		var row := PackedVector3Array()
		for k in 15: var u := (k / 14.0 - 0.5) * lerpf(1.5, 1.75, t); var wide := lerpf(0.118, 0.250, pow(t, 0.72)) * (1.0 + 0.05 * sin(u * 11.0) * t); row.append(Vector3(sin(u) * wide * 1.08, 0.035 - (0.235 - [0.0, 0.02, 0.0, 0.115, 0.130, 0.05, 0.0, 0.015, 0.0, 0.0, 0.035, 0.0, 0.075, 0.02, 0.05][k]) * t, cos(u) * wide + 0.004))
		apron.append(row)
	s.sheet(apron, "cloth", true); s.sheet(apron, "cloth", false)
	for q in [[-0.30, 0.16, 0.040, 0.034], [0.22, 0.085, 0.030, 0.022], [0.10, 0.185, 0.052, 0.020], [-0.55, 0.10, 0.024, 0.030], [0.52, 0.17, 0.030, 0.026]]:
		var wide := lerpf(0.118, 0.250, pow(q[1] / 0.235, 0.72)); s.egg(Vector3(sin(q[0]) * wide * 1.08, 0.035 - q[1], cos(q[0]) * wide + 0.002), Vector3(q[2], q[3], 0.0045), "earth", Basis(Vector3.UP, q[0]) * Basis(Vector3.RIGHT, -0.55), 11, 4)
	for k in [0, 1, 5, 6, 8]: var u: float = (k / 10.0 - 0.5) * 1.72; s.egg(Vector3(sin(u) * 0.274, -0.200, cos(u) * 0.254), Vector3(0.030, 0.020, 0.007), "cloth", Basis(Vector3.UP, u), 8, 4)
	s.turned(PackedVector2Array([Vector2(0.121, 0.045), Vector2(0.128, 0.030), Vector2(0.122, 0.012)]), Vector3.ZERO, "cloth", 22)
	for q in [[0.9, 0.30, "cloth_blue"], [2.3, 0.25, "cloth"], [3.9, 0.36, "cloth_blue"], [5.4, 0.22, "cloth"], [-0.42, 0.20, "cloth"]]:          # and strips of it, hanging
		var a := Vector3(sin(q[0]) * 0.222, -0.17, cos(q[0]) * 0.206); var side := Vector3(cos(q[0]), 0, -sin(q[0])) * 0.016; var strip := []
		for i in 6: var m := a + Vector3(sin(q[0]) * 0.02, -q[1] * i / 5.0, cos(q[0]) * 0.02) + side * sin(i * 1.7 + q[0]) * 0.6; var w := 1.0 - 0.14 * i; strip.append(PackedVector3Array([m - side * w, m, m + side * w]))
		s.sheet(strip, q[2], true); s.sheet(strip, q[2], false)
	var at := Vector3(0.150, -0.155, 0.185); var turn := Basis(Vector3.UP, 0.68) * Basis(Vector3.RIGHT, -0.28); s.box(Vector3(0.085, 0.075, 0.006), at, "cloth_green", turn)          # somebody mended it once, with whatever they had
	for k in 10: var e := Vector3([-0.045, -0.02, 0.01, 0.04, 0.045, 0.045, 0.02, -0.01, -0.04, -0.045][k], [0.036, 0.04, 0.036, 0.04, 0.012, -0.018, -0.040, -0.036, -0.04, -0.005][k], 0.006); s.tube(PackedVector3Array([at + turn * e * 0.82, at + turn * e * 1.18]), 0.0032, "dark", 4)


## A head of sacking. The mouth's been sewn on, and whoever did it didn't know when to stop.
static func head(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var c := Vector3(0, 0.17, 0.005); s.egg(c, Vector3(0.142, 0.155, 0.135), "cream", Basis.IDENTITY, 22, 14); s.egg(c + Vector3(0, -0.065, 0.035), Vector3(0.105, 0.080, 0.095), "cream", Basis.IDENTITY, 18, 10)
	var on := func(x: float, y: float, up := 0.0) -> Vector3: return c + Vector3(x, y, sqrt(maxf(1.0 - pow(x / 0.142, 2.0) - pow(y / 0.155, 2.0), 0.02)) * 0.135 + up + (0.012 if y < -0.03 else 0.0))
	_stitch(s, on.call(0.004, 0.146), on.call(0.010, 0.035, 0.004), 6, Vector3.BACK); s.egg(on.call(0.0, -0.012, 0.004), Vector3(0.014, 0.013, 0.014), "cream", Basis.IDENTITY, 9, 6)
	for x: float in [-1.0, 1.0]: s.egg(on.call(x * 0.082, -0.030, -0.004), Vector3(0.030, 0.024, 0.008), "red_paint", Basis(Vector3.UP, x * 0.6), 12, 6)
	var grin := []; for k in 15: var u := k / 14.0 * 2.0 - 1.0; grin.append(on.call(u * 0.126, -0.088 + 0.074 * pow(absf(u), 1.8), 0.007))
	s.tube(PackedVector3Array(grin), 0.0062, "dark", 5); for k in 14: var u := (k + 0.5) / 14.0 * 2.0 - 1.0; var m: Vector3 = on.call(u * 0.126, -0.088 + 0.074 * pow(absf(u), 1.8), 0.010); var e := 0.021 + 0.007 * sin(k * 2.4); s.tube(PackedVector3Array([m + Vector3(0.005, e, -0.001), m + Vector3(-0.004, -e, 0.001)]), 0.0044, "dark", 4)
	# one eye's on. The other's hanging down its cheek
	var eye: Vector3 = on.call(-0.054, 0.028, 0.006); _button(s, eye, Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, -0.10), 0.043)
	var gone: Vector3 = on.call(0.054, 0.030, 0.004); s.egg(gone, Vector3(0.034, 0.030, 0.006), "dark", Basis(Vector3.UP, 0.38), 12, 6); for q in [[0.046, 0.075], [0.058, 0.105], [-0.052, 0.085], [-0.064, 0.055]]: s.tube(PackedVector3Array([on.call(q[0], 0.005, 0.0015), on.call(q[0] * 1.02, 0.005 - q[1] * 0.5, 0.0015), on.call(q[0] * 1.03, 0.005 - q[1], 0.0008)]), PackedFloat32Array([0.0065, 0.0050, 0.0012]), "earth", 5); for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([gone + Vector3(-0.028, 0.024 * e, 0.007), gone + Vector3(0.028, -0.024 * e, 0.001)]), 0.0036, "dark", 4)
	var low := gone + Vector3(0.020, -0.105, 0.012); s.tube(THINGS.bent([gone + Vector3(0, 0, 0.006), gone + Vector3(0.012, -0.045, 0.016), low + Vector3(0, 0.03, 0.0)], 6), 0.0030, "dark", 4); _button(s, low, Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.5), 0.041); _stuffing(s, r, gone + Vector3(0.012, -0.012, 0), Vector3(0.2, -0.4, 1), 0.36)
	# yarn. There used to be more of it
	for k in 34: var a := PI * (0.34 + 1.32 * (k + 0.5) / 34.0); var side := sin(a); var back := cos(a); s.tube(THINGS.bent([c + Vector3(side * 0.03, 0.152, back * 0.030 - 0.01), c + Vector3(side * 0.112, 0.122, back * 0.105 - 0.01), c + Vector3(side * 0.147, 0.055, back * 0.138 - 0.010), c + Vector3(side * 0.150, -0.015, back * 0.142 - 0.010)], 6), 0.0090, "rope", 5)
	for q in [[-0.105, 0.050], [-0.088, 0.066], [-0.070, 0.078], [-0.030, 0.088], [0.012, 0.074], [0.040, 0.094], [0.074, 0.060], [0.094, 0.040], [0.108, 0.020]]: s.tube(THINGS.bent([c + Vector3(q[0] * 0.4, 0.158, 0.0), on.call(q[0] * 0.86, 0.128 - 0.2 * absf(q[0]), 0.004), on.call(clampf(q[0] * 1.12 + 0.012, -0.128, 0.128), q[1] - 0.004, 0.007)], 6), PackedFloat32Array([0.0080, 0.0080, 0.0080, 0.0075, 0.0065, 0.0055, 0.0035]), "rope", 5)
	var band := PackedVector3Array(); for k in 15: var a := PI * k / 14.0; band.append(c + Vector3(cos(a) * 0.166, 0.030 + sin(a) * 0.140, -0.012))
	s.tube(band, 0.013, "banner", 6)
	for e: float in [-1.0, 1.0]: s.egg(c + Vector3(e * 0.052 + 0.01, 0.198, -0.010), Vector3(0.056, 0.030, 0.014), "banner", Basis(Vector3.BACK, e * 0.45 + 0.12), 10, 6)
	s.egg(c + Vector3(0.01, 0.186, -0.010), Vector3(0.016, 0.018, 0.018), "banner", Basis.IDENTITY, 8, 5)


## What hangs off that: it hangs down, whichever way the head's gone. 0 is the middle of the head.
static func hair(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); var n := 36 if s.low else 62
	for k in n:
		var a := PI * (0.34 + 1.32 * (k + 0.5) / n); var side := sin(a); var back := cos(a); if absf(a - 4.55) < 0.13: continue
		var row := k % 3; var top := Vector3(side * (0.140 + 0.008 * row), 0.045 + 0.020 * row, back * (0.134 + 0.008 * row) - 0.010); var long := r.randf_range(0.34, 0.62) * (0.42 if r.randf() < 0.22 else 1.0); var foot := top + Vector3(side * 0.030 + r.randf_range(-0.035, 0.035), -long, back * 0.014 - 0.012 + r.randf_range(-0.03, 0.03))
		s.tube(THINGS.bent([top, top + Vector3(side * 0.020, -0.05, back * 0.016), (top + foot) * 0.5 + Vector3(side * 0.012 + r.randf_range(-0.030, 0.030), 0, back * 0.010 + r.randf_range(-0.022, 0.022)), foot], 6 if s.low else 11), PackedFloat32Array([0.0085, 0.0085, 0.0085, 0.0080, 0.0080, 0.0075, 0.0070, 0.0065, 0.0060, 0.0050, 0.0040, 0.0030].slice(0, 7 if s.low else 12)), "rope", 5)


static func _button(s, at: Vector3, turn: Basis, size: float) -> void:
	s.at = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2), at); s.turned(PackedVector2Array([Vector2(0.0, -0.002), Vector2(size, 0.0), Vector2(size * 1.03, 0.004), Vector2(size * 0.94, 0.009), Vector2(size * 0.78, 0.006), Vector2(0.0, 0.006)]), Vector3.ZERO, "dark", 18)
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(-size * 0.30, 0.0085, e * size * 0.30), Vector3(size * 0.30, 0.0085, -e * size * 0.30)]), 0.0028, "wool", 4)
	s.at = Transform3D.IDENTITY


## A length of arm or leg, down from where it's joined on. [torn]: it's hardly joined on at all.
static func limb(s, r: RandomNumberGenerator, _look, _p, long: float, wide: float, arm: bool, torn: bool) -> void:
	THINGS._deep(s); var top := -0.045 if torn else 0.0; var line := PackedVector2Array([Vector2(0.0, -long), Vector2(wide * 0.62, -long + 0.004), Vector2(wide * 0.86, -long * 0.72), Vector2(wide, -long * 0.38), Vector2(wide * 0.92, top - 0.03), Vector2(wide * 0.60, top), Vector2(0.0, top + 0.006)])
	s.turned(line, Vector3.ZERO, "cream", 14)
	if arm: s.turned(PackedVector2Array([Vector2(wide * 1.10, -long * 0.46), Vector2(wide * 1.42, -long * 0.30), Vector2(wide * 1.30, top - 0.02), Vector2(wide * 0.72, top + 0.004)]), Vector3.ZERO, "cloth_blue", 14)
	else: _stripes(s, long, wide)
	_stitch(s, Vector3(wide * 0.93, -long * 0.25, 0.0), Vector3(wide * 0.80, -long * 0.92, 0.0), 6, Vector3.RIGHT)
	if torn:
		_stuffing(s, r, Vector3(0, top + 0.004, 0), Vector3.UP, 0.62); for q in [Vector3(0.018, 0, 0.012), Vector3(-0.012, 0, -0.014), Vector3(0.0, 0, 0.022)]: s.tube(PackedVector3Array([q + Vector3(0, top - 0.02, 0), q * 1.4 + Vector3(0, 0.012, 0)]), 0.0030, "dark", 4)


static func hand(s, r: RandomNumberGenerator, _look, _p, long: float) -> void:
	THINGS._deep(s); s.egg(Vector3.ZERO, Vector3(0.036, 0.036, 0.036), "cream", Basis.IDENTITY, 10, 7); s.turned(PackedVector2Array([Vector2(0.0, -long), Vector2(0.026, -long + 0.004), Vector2(0.036, -long * 0.60), Vector2(0.040, -long * 0.28), Vector2(0.028, -0.01)]), Vector3.ZERO, "cream", 12)
	s.egg(Vector3(0, -long - 0.012, 0.004), Vector3(0.036, 0.046, 0.020), "cream", Basis.IDENTITY, 12, 8); s.turned(PackedVector2Array([Vector2(0.030, -long + 0.018), Vector2(0.037, -long + 0.028), Vector2(0.036, -long + 0.040)]), Vector3.ZERO, "cloth_blue", 12)
	for k in 4: var x := -0.024 + 0.016 * k; s.tube(THINGS.bent([Vector3(x, -long - 0.040, 0.004), Vector3(x * 1.25, -long - 0.075, 0.012), Vector3(x * 1.3, -long - 0.100 + 0.010 * absf(k - 1.5), 0.026 + r.randf_range(0, 0.012))], 4), 0.0092, "cream", 6)
	s.tube(PackedVector3Array([Vector3(0.030, -long - 0.004, 0.006), Vector3(0.052, -long - 0.036, 0.018)]), 0.0095, "cream", 6)


static func shin(s, r: RandomNumberGenerator, _look, _p, long: float, shoe: bool) -> void:
	THINGS._deep(s); s.egg(Vector3.ZERO, Vector3(0.046, 0.046, 0.046), "cream", Basis.IDENTITY, 12, 8); s.turned(PackedVector2Array([Vector2(0.0, -long), Vector2(0.030, -long + 0.01), Vector2(0.042, -long * 0.58), Vector2(0.046, -long * 0.26), Vector2(0.036, -0.01)]), Vector3.ZERO, "cream", 14); _stripes(s, long, 0.045)
	if shoe: s.egg(Vector3(0, -long - 0.012, 0.042), Vector3(0.042, 0.034, 0.080), "dark", Basis.IDENTITY, 14, 8); s.box(Vector3(0.07, 0.014, 0.13), Vector3(0, -long - 0.042, 0.040), "dark"); s.tube(PackedVector3Array([Vector3(-0.036, -long + 0.006, 0.012), Vector3(0, -long + 0.028, 0.040), Vector3(0.036, -long + 0.006, 0.012)]), 0.008, "dark", 5); s.egg(Vector3(0.034, -long + 0.008, 0.016), Vector3.ONE * 0.010, "wool", Basis.IDENTITY, 7, 4)
	else: s.egg(Vector3(0, -long - 0.008, 0.032), Vector3(0.032, 0.026, 0.066), "cream", Basis.IDENTITY, 12, 7); _stitch(s, Vector3(0, -long + 0.018, 0.034), Vector3(0, -long - 0.004, 0.094), 4, Vector3.UP); _stuffing(s, r, Vector3(0.0, -long - 0.012, 0.094), Vector3(0, -0.3, 1), 0.5)
static func _stripes(s, long: float, wide: float) -> void: for k in 5: var y := -long * (0.16 + 0.18 * k); s.turned(PackedVector2Array([Vector2(wide * 0.80, y - 0.022), Vector2(wide * 1.035, y - 0.014), Vector2(wide * 1.035, y + 0.010), Vector2(wide * 0.80, y + 0.018)]), Vector3.ZERO, "banner", 14)


## What it hangs from: two bits of wood nailed across each other, one end broken off, and a string with nothing on it any more.
static func bar(s, r: RandomNumberGenerator, _look, _p) -> void:
	THINGS._deep(s); s.box(Vector3(1.24, 0.045, 0.065), Vector3(0, 0, 0), "wood", Basis(Vector3.FORWARD, 0.02)); s.box(Vector3(0.060, 0.045, 0.92), Vector3(0, 0.043, 0.18), "wood"); for k in 5: s.beam(Vector3(-0.60, -0.015 + 0.012 * k, 0.02 * (k - 2)), Vector3(-0.67 - r.randf() * 0.05, -0.012 + 0.012 * k, 0.018 * (k - 2)), 0.014, 0.012, "wood")
	for x in [0.42, -0.42, 0.17, -0.17]: s.turned(PackedVector2Array([Vector2(0.034, -0.03), Vector2(0.040, -0.02), Vector2(0.040, 0.02), Vector2(0.034, 0.03)]), Vector3(x, 0, 0), "rope", 8)
	s.egg(Vector3(0, 0.075, 0), Vector3(0.022, 0.012, 0.022), "bronze", Basis.IDENTITY, 7, 4); s.tube(THINGS.bent([Vector3(0.55, 0, 0.0), Vector3(0.56, -0.30, 0.02), Vector3(0.53, -0.62, -0.02), Vector3(0.56, -0.70, 0.02)], 9), 0.0075, "rope", 4)
