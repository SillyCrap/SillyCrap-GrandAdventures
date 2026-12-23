extends "res://scripts/props/play/toy.gd"
## A roundabout. Run against its rim, or run on the spot on top of it, and it goes round; get it going fast enough and it throws everybody off, dizzy.
##
##   load("res://scripts/props/play/roundabout.gd").put(parent, Transform3D(...))

const WIDE := 1.95                 # to its rim
const HIGH := 0.30                 # (as high as you can step up)
const FLING := 2.8                 # radians a second: hold on
const ORDER := {"style": "workshop", "place": "valley", "seed": 4}

var angle := 0.0
var speed := 0.0
var flung := 0                     # (tests)
var _ridden := {}
var _tick := 0.0


static func put(parent: Node3D, at: Transform3D) -> Node3D: var me = new(); me.name = "Roundabout"; me.home = at; me.transform = at; parent.add_child(me); return me


func _ready() -> void:
	reach = 4.0; add_child(MAKER.own("roundabout", ORDER, _draw, 45.0))
	var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = WIDE; c.shape.height = HIGH; c.position.y = HIGH * 0.5; add_child(c)
	c = CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 0.16; c.shape.height = 1.5; c.position.y = HIGH + 0.75; add_child(c)


func _physics_process(dt: float) -> void:
	if not awake(dt, absf(speed) < 0.01): _ridden.clear(); return
	for p in near:
		var q: Vector3 = p.global_position - global_position; var flat := Vector3(q.x, 0, q.z); var far := flat.length(); if far < 0.05 or q.y < -0.6 or q.y > 1.0 or not "velocity" in p: continue
		var round_ := Vector3.UP.cross(flat / far); var on: bool = far < WIDE + 0.1 and q.y > HIGH - 0.12 and grounded(p); var goes: float = (p.velocity as Vector3).dot(round_)
		if on:
			speed -= goes * 0.30 * dt * weight(p); _ridden[p] = _ridden.get(p, 0.0) + dt * absf(speed)                                    # (their feet push it the other way)
			if absf(speed) > FLING:
				var off := (flat / far * 1.0 + round_ * signf(speed) * 0.7).normalized(); flung += 1; noise(SYNTH.whistle(900.0, 0.3), -10.0)
				if p.has_method("gusted"): p.gusted(off, 5.2)
				elif "velocity" in p: p.velocity = off * 6.0 + Vector3.UP * 4.0
				Anime.emote(p, "dizzy", 2.0); _ridden.erase(p)
		else:
			if _ridden.get(p, 0.0) > 9.0: Anime.emote(p, "dizzy", 2.0)
			_ridden.erase(p)
			if far < WIDE + 0.95 and absf(goes) > 1.0: speed += (goes / WIDE - speed) * clampf(absf(goes) * 0.13 * dt, 0.0, 1.0) if absf(goes / WIDE) > absf(speed) or signf(goes) != signf(speed) else 0.0; speed += signf(goes) * 0.55 * dt
	speed = clampf(speed * (1.0 - 0.20 * dt), -4.4, 4.4); speed = move_toward(speed, 0.0, 0.05 * dt); angle = fposmod(angle + speed * dt, TAU); _tick += absf(speed) * dt
	if _tick > TAU / 6.0:                                  # it plays a tune as it goes round, a note for every hoop
		_tick = 0.0; var step: int = [0, 2, 4, 5, 4, 2][int(angle / TAU * 6.0) % 6]; noise(SYNTH.marimba(SYNTH.note(523.25, step), 0.6), -17.0 + minf(absf(speed) * 2.0, 7.0))
	transform = home * Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO)


static func _draw(s, _r, _look, _p) -> void:
	var n := 18
	s.turned(PackedVector2Array([Vector2(0.5, 0.0), Vector2(WIDE - 0.25, 0.10), Vector2(WIDE - 0.03, 0.14), Vector2(WIDE, 0.17), Vector2(WIDE, HIGH - 0.035), Vector2(WIDE - 0.03, HIGH), Vector2(WIDE - 0.13, HIGH)]), Vector3.ZERO, "red_paint", 40)
	for i in n:                                            # wedges of board
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var gap := 0.006; var u := Vector2.from_angle(a + gap); var v := Vector2.from_angle(b - gap); var y := HIGH + 0.002
		s.another(); s.slab(PackedVector2Array([u * 0.24, u * (WIDE - 0.12), Vector2.from_angle((a + b) * 0.5) * (WIDE - 0.105), v * (WIDE - 0.12), v * 0.24]), y - 0.03, y + 0.008, "floor" if i % 3 else "wood")
	s.turned(PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.27, 0.03), Vector2(0.14, 0.07), Vector2(0.09, 0.16), Vector2(0.075, 0.9), Vector2(0.10, 1.0), Vector2(0.075, 1.05)]), Vector3(0, HIGH, 0), "gold", 16)
	s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.17, 0.03), Vector2(0.24, 0.14), Vector2(0.235, 0.24), Vector2(0.16, 0.33), Vector2(0.11, 0.35), Vector2(0.135, 0.40), Vector2(0.10, 0.41), Vector2(0.09, 0.36), Vector2(0, 0.34)]), Vector3(0, HIGH + 1.05, 0), "jar", 18)
	s.turned(PackedVector2Array([Vector2(0.105, 0.0), Vector2(0.142, 0.01), Vector2(0.10, 0.045), Vector2(0, 0.06)]), Vector3(0, HIGH + 1.435, 0), "honey", 14)
	for k in 4:                                            # hoops to hang on to
		var a := TAU * k / 4.0 + 0.3; var out := Vector3(cos(a), 0, sin(a)); var hoop := PackedVector3Array(); for i in 13: var t := i / 12.0 * PI; hoop.append(out * (0.92 - 0.72 * cos(t)) + Vector3.UP * (HIGH + 0.78 * pow(sin(t), 0.55)))
		s.tube(hoop, 0.032, ["blue_paint", "red_paint"][k % 2], 8)
		for q in [0.2, 1.64]: s.turned(PackedVector2Array([Vector2(0.07, 0), Vector2(0.06, 0.02), Vector2(0.03, 0.03)]), out * q + Vector3.UP * (HIGH + 0.005), "bronze", 8)
