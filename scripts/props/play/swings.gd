extends Node3D
## Two swings on one frame. Jump on to one and it goes, higher every time you lean into it (that is, for as long as you're on); run into an empty one
## and it swings; and one that's coming back at you doesn't stop for you.
##
##   load("res://scripts/props/play/swings.gd").put(parent, Transform3D(...))        (they swing along Z)

const TOP := 3.35                  # what they hang from
const SEAT := 0.52                 # how high they hang, still
const APART := 1.95
const ORDER := {"style": "workshop", "place": "valley", "seed": 6}

var seats := []


static func put(parent: Node3D, at: Transform3D) -> Node3D:
	var me = new(); me.name = "Swings"; me.transform = at; parent.add_child(me); me.add_child(load("res://scripts/buildings/building_maker.gd").own("swing frame", ORDER, _frame, 50.0))
	for k in 2: var one := One.new(); one.name = "Swing%d" % k; one.home = Transform3D(Basis.IDENTITY, Vector3((k - 0.5) * APART, 0, 0)); one.tint = k; me.seats.append(one); me.add_child(one)
	return me


class One extends "res://scripts/props/play/toy.gd":
	var swing := 0.0
	var speed := 0.0
	var tint := 0
	var rider: Node3D
	var _sore := {}

	func _ready() -> void:
		var here: Node3D = get_parent(); var mine := home; home = here.global_transform * mine; reach = 3.4
		add_child(MAKER.own("swing seat %d" % tint, ORDER_, load("res://scripts/props/play/swings.gd")._seat.bind(tint), 45.0)); shape(Vector3(0.95, 0.09, 0.62), Vector3(0, 0.52, 0)); top_level = true; _place()

	const ORDER_ := {"style": "workshop", "place": "valley", "seed": 6}

	func _place() -> void: global_transform = home * Transform3D(Basis(Vector3.RIGHT, -swing), Vector3(0, 3.35, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, -3.35, 0))

	func bounced(_where: Vector3, fast: float, _heavy := 1.0) -> float: speed += (0.35 if speed >= 0.0 else -0.35) * clampf(fast / 6.0, 0.4, 1.6); return 0.0

	func _physics_process(dt: float) -> void:
		if not awake(dt, absf(swing) + absf(speed) < 0.004): return
		var long := 3.35 - 0.52; var back := global_transform.affine_inverse(); rider = null
		for p in near:
			var q: Vector3 = back * p.global_position
			if absf(q.x) < 0.6 and absf(q.z) < 0.5 and q.y > 0.45 and q.y < 0.95: rider = p; continue
			var flat: Vector3 = home.affine_inverse() * p.global_position; if absf(flat.x) > 0.75 or flat.y > 1.6: continue
			var z := sin(swing) * long; var gap: float = flat.z - z                                                                        # somebody in the way
			if absf(gap) < 0.45 + 0.42 * weight(p) and "velocity" in p:
				var into: float = (home.basis.inverse() * p.velocity).z; var goes := speed * long
				if absf(goes) > 2.6 and signf(goes) == signf(gap) and _t > _sore.get(p, 0.0) and p.has_method("swatted"): _sore[p] = _t + 1.2; p.swatted(home.basis.z.normalized() * signf(goes), absf(goes) * 0.9); speed *= -0.3; noise(SYNTH.marimba(196.0, 0.3), -8.0)
				elif into * gap < -0.4 and absf(into) > 0.8: speed += clampf(into, -6.0, 6.0) / long * 0.16
		if rider and grounded(rider): speed += signf(speed if absf(speed) > 0.05 else 1.0) * 0.55 * dt * (1.0 if absf(swing) < 0.62 else -0.8)      # (they know how it's done)
		speed += (-9.8 / long * sin(swing) - 0.16 * speed) * dt; var was := swing; swing = clampf(swing + speed * dt, -1.15, 1.15)
		if was * swing < 0.0 and absf(speed) > 0.35: noise(SYNTH.creak(), -24.0 + minf(absf(speed), 2.0) * 5.0, 1.25 if speed > 0.0 else 1.08)
		_place()


static func _frame(s, r, _look, _p) -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var foot := Vector3(x * 2.35, -0.3, z * 1.15); var top := Vector3(x * 2.05, TOP + 0.22, -z * 0.10); s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5) + Vector3(0.02, 0, 0.02 * z), top]), PackedFloat32Array([0.105, 0.095, 0.08]), "red_paint", 10)
			s.solid(Vector3(0.24, 2.4, 0.24), foot.lerp(top, 0.30)); s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.21, 0.10), Vector2(0.12, 0.14)]), Vector3(foot.x, -0.02, foot.z), "stone", 10)
		s.beam(Vector3(x * 2.27, 0.85, -0.82), Vector3(x * 2.27, 0.85, 0.82), 0.07, 0.10, "wood")
	s.tube(PackedVector3Array([Vector3(-2.55, TOP + 0.06, 0), Vector3(0, TOP + 0.03, 0), Vector3(2.55, TOP + 0.06, 0)]), 0.095, "bark", 12); s.solid(Vector3(4.6, 0.2, 0.2), Vector3(0, TOP + 0.04, 0))
	for x in [-1.0, 1.0]:
		s.turned(PackedVector2Array([Vector2(0.10, -0.02), Vector2(0.14, 0.05), Vector2(0.13, 0.15), Vector2(0.07, 0.24), Vector2(0, 0.25)]), Vector3(x * 2.05, TOP + 0.18, 0), "gold", 12)
		var wrap := PackedVector3Array(); for i in 26: var a := i * 1.05; wrap.append(Vector3(x * 2.05 + (i - 13) * 0.012, TOP + 0.05 + cos(a) * 0.115, sin(a) * 0.115))
		s.tube(wrap, 0.017, "rope", 5)
	if s.low: return
	s.hang(TOP, 0.0, 0.25)                                  # rags tied along the top, for luck
	for i in 9: var x := lerpf(-1.8, 1.8, i / 8.0); if absf(absf(x) - APART * 0.5) > 0.12: s.curtain(0.10, r.randf_range(0.18, 0.34), Vector3(x, TOP - 0.05, r.randf_range(-0.05, 0.05)), ["banner", "cloth_blue", "knit_gold", "cloth_green"][i % 4])
	s.unhang()


static func _seat(s, _r, _look, _p, tint: int) -> void:
	s.box(Vector3(0.92, 0.07, 0.30), Vector3(0, SEAT, -0.152), "floor"); s.box(Vector3(0.92, 0.07, 0.30), Vector3(0, SEAT, 0.152), "floor"); for x in [-0.36, 0.36]: s.box(Vector3(0.08, 0.05, 0.60), Vector3(x, SEAT - 0.055, 0), "wood")
	s.cushion_of(Vector2(0.62, 0.50), Vector3(0, SEAT + 0.03, 0), 0.06, ["knit", "knit_green"][tint])
	for x in [-1.0, 1.0]:
		var ring := Vector3(x * 0.40, TOP - 0.06, 0); s.tube(PackedVector3Array([ring, Vector3(x * 0.415, SEAT + 0.75, 0)]), 0.021, "rope", 6)
		for z in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(x * 0.415, SEAT + 0.75, 0), Vector3(x * 0.42, SEAT + 0.35, z * 0.16), Vector3(x * 0.42, SEAT - 0.02, z * 0.26)]), 0.019, "rope", 6); s.egg(Vector3(x * 0.42, SEAT - 0.06, z * 0.26), Vector3(0.036, 0.04, 0.036), "rope")
		s.egg(Vector3(x * 0.415, SEAT + 0.76, 0), Vector3(0.045, 0.06, 0.045), "rope"); s.turned(PackedVector2Array([Vector2(0.045, 0), Vector2(0.06, 0.03), Vector2(0.045, 0.06)]), ring - Vector3(0, 0.05, 0), "bronze", 10)
