extends "res://scripts/props/play/toy.gd"
## A seesaw. It tips to whoever's heavier or further out, and it thumps; and if somebody lands on one end, whoever's on the other goes up in the air.
## The harder they land, and the heavier they are, the higher.
##
##   load("res://scripts/props/play/seesaw.gd").put(parent, Transform3D(...))         (its plank lies along Z, on the ground at the origin)

const HALF := 2.35                 # half the plank
const HIGH := 0.66                 # what it turns on
const MOST := 0.285                # as far as it tips: an end is on the ground
const ORDER := {"style": "workshop", "place": "valley", "seed": 2}

var tip := MOST                    # radians; more than nothing is +Z down
var speed := 0.0
var launched := 0                  # (tests: how many have been sent up)


static func put(parent: Node3D, at: Transform3D) -> Node3D:
	var base := MAKER.own("seesaw foot", ORDER, _foot, 40.0); base.name = "SeesawFoot"; base.transform = at; parent.add_child(base)
	var me = new(); me.name = "Seesaw"; me.home = at; me.transform = at; parent.add_child(me); return me


func _ready() -> void:
	reach = 3.6; add_child(MAKER.own("seesaw plank", ORDER, _plank, 40.0)); shape(Vector3(0.72, 0.10, HALF * 2.0), Vector3(0, HIGH, 0)); _place()


func _place() -> void: transform = home * Transform3D(Basis(Vector3.RIGHT, tip), Vector3(0, HIGH, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, -HIGH, 0))


func _riders() -> Array:
	var out := []; var back := global_transform.affine_inverse()
	for p in near:
		var q: Vector3 = back * p.global_position
		if absf(q.x) < 0.55 and absf(q.z) < HALF + 0.15 and q.y > HIGH - 0.1 and q.y < HIGH + 0.42: out.append([p, clampf(q.z, -HALF, HALF)])
	return out


## Somebody's come down on it (pet.gd asks everything it lands on).
func bounced(where: Vector3, fast: float, heavy := 1.0) -> float:
	var z: float = (global_transform.affine_inverse() * where).z; if absf(z) < 0.35 or fast < 3.0: return 0.0
	var hit := fast * absf(z) / HALF * (0.8 + 0.35 * heavy); speed += signf(z) * hit / HALF * 0.85
	if signf(z) * tip < MOST - 0.12:                       # (this end was up: the other one's about to be)
		for r in _riders():
			if signf(r[1]) == signf(z) or absf(r[1]) < 0.5 or not r[0] is CharacterBody3D: continue
			var up: float = clampf(hit * absf(r[1]) / HALF * 1.5 / (0.55 + 0.45 * weight(r[0])), 5.0, 17.0); r[0].velocity.y = up; r[0].global_position.y += 0.12; launched += 1
			if "bounced" in r[0]: r[0].bounced = true; r[0].squash = -0.2
			noise(SYNTH.marimba(SYNTH.note(392.0, int(up * 0.6)), 0.5), -6.0)
	return 0.0


func _physics_process(dt: float) -> void:
	if not awake(dt, absf(speed) < 0.01): return
	var pull := 0.0; for r in _riders(): pull += weight(r[0]) * r[1]
	var turn := clampf(pull * 1.9, -5.0, 5.0); if absf(pull) < 0.15: turn = signf(tip) * 0.5          # (left to itself, one end's always down)
	speed = (speed + turn * dt) * (1.0 - 0.9 * dt); var was := tip; tip += speed * dt
	if absf(tip) > MOST:
		tip = signf(tip) * MOST
		if absf(was) < MOST and absf(speed) > 0.45: noise(SYNTH.marimba(130.0 + 60.0 * minf(absf(speed), 2.0), 0.4), -12.0 + minf(absf(speed) * 4.0, 9.0)); noise(SYNTH.creak(), -18.0, 1.1)
		speed *= -0.22
	_place()


static func _foot(s, _r, _look, _p) -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: s.beam(Vector3(x * 0.46, -0.12, z * 0.42), Vector3(x * 0.40, HIGH - 0.02, z * 0.03), 0.10, 0.09, "wood")
		s.beam(Vector3(x * 0.45, 0.16, -0.36), Vector3(x * 0.45, 0.16, 0.36), 0.05, 0.07, "red_paint")
	s.at = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.52, HIGH - 0.075, 0)); s.turned(PackedVector2Array([Vector2(0.0, 0), Vector2(0.05, 0.005), Vector2(0.05, 1.035), Vector2(0.0, 1.04)]), Vector3.ZERO, "bark", 10)
	s.at = Transform3D.IDENTITY; s.solid(Vector3(0.95, HIGH - 0.1, 0.5), Vector3(0, (HIGH - 0.1) * 0.5, 0))
	for z in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(0.26, 0), Vector2(0.31, 0.05), Vector2(0.28, 0.12), Vector2(0.0, 0.14)]), Vector3(0, -0.02, z * (HALF - 0.15)), "straw", 12)      # something soft for it to come down on


static func _plank(s, _r, _look, _p) -> void:
	for x in [-1.0, 1.0]: s.box(Vector3(0.33, 0.075, HALF * 2.0), Vector3(x * 0.172, HIGH, 0), "floor"); s.box(Vector3(0.035, 0.095, HALF * 2.0 - 0.1), Vector3(x * 0.350, HIGH, 0), "red_paint")
	for z in [-2.05, -0.95, 0.0, 0.95, 2.05]: s.box(Vector3(0.68, 0.05, 0.11), Vector3(0, HIGH - 0.055, z), "wood")
	for e in [-1.0, 1.0]:                                  # a cushion with a hoofprint worn in it, and a goat's horns to hang on to
		s.cushion_of(Vector2(0.56, 0.62), Vector3(0, HIGH + 0.035, e * (HALF - 0.42)), 0.07, "knit_gold" if e > 0.0 else "knit_blue")
		s.post(Vector3(0, HIGH + 0.02, e * (HALF - 1.02)), 0.36, 0.035, "wood", 8)
		for x in [-1.0, 1.0]:
			var horn := PackedVector3Array(); var fat := PackedFloat32Array(); for i in 8: var a := i / 7.0 * 2.5; horn.append(Vector3(x * (0.02 + 0.15 * sin(a)), HIGH + 0.37 + 0.13 * (1.0 - cos(a)) * 0.9, e * (HALF - 1.02 + 0.05 * a))); fat.append(lerpf(0.036, 0.010, i / 7.0))
			s.tube(horn, fat, "cream", 8)
