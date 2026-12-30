extends Node3D
## A lift that runs on water. A barrel at one end of a rope, you at the other: at the bottom of the hill the barrel's up under the spout and fills, down it goes, and up you come. At the top it's
## emptied, and you're the heavy one again. Stand in the middle of the floor and it starts; stand on the pad where it isn't and it comes.
##   var lift = load("res://scripts/props/water_lift.gd").new(); parent.add_child(lift)
##   lift.build(foot, 8.0, yaw, {"name": "...", "place": {...}, "seed": 3})      foot: the middle of its floor at the bottom; 8.0: how far up it goes; you get in from local +z and out at -z at the top
## Everybody who's on it goes along, however many that is. A guest's game (scripts/net) works it out for itself from where everybody stands.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const WIDE := 3.5
const DEEP := 3.3
const HUB := 4.05                 # the wheel, over the upper floor
const LOW := 0.62                 # the barrel, down (its middle)
const UP := -1.46                 # and up, against the upper floor: the water it's filled with comes out of the wall under there, so whatever feeds it can be level with that floor
const ROUND := 1.45
const SPEED := 1.55
const PAD := 2.75                 # how far from the middle the pads are
const SILL := 0.18                # its floor's a step over the ground when it's down
enum { WAIT, FILL, GO, STUCK, EMPTY }

var high := 8.0
var less := 0.75                  # the barrel hasn't as far to go as you, so its rope's on a smaller drum
var deck: AnimatableBody3D
var barrel: Node3D
var wheel: Node3D
var spout: Node3D
var waste: Node3D
var gates := []                   # [[the shape, what you see], ...]: at the bottom, at the top; and on the car: front, back
var at_top := false
var phase := WAIT
var trips := 0
var stuck := 0
var _t := 0.0
var _on := 0.0
var _v := 0.0
var _just := false                # (somebody's still standing there from the last time)
var _creak := 0.0
var _halt := INF
var _ropes := []


func build(foot: Vector3, rise: float, turn: float, more := {}) -> Node3D:
	high = rise; less = (rise + UP - LOW) / rise; position = foot; rotation.y = turn; process_physics_priority = -40; name = more.get("name", "WaterLift")
	var o := {"style": "gatehouse", "seed": 4, "place": more.get("place", {})}; o.merge(more.get("order", {}), true)
	var dry := o.duplicate(); dry.place = (o.place as Dictionary).merged({"snow": 0.0}, true)
	var tower := MAKER.own("water lift tower %.2f" % rise, o, _tower.bind(rise, ROUND * (1.0 + less)), 160.0); tower.name = "Tower"; add_child(tower)
	deck = AnimatableBody3D.new(); deck.name = "Car"; deck.sync_to_physics = false; add_child(deck); deck.add_child(MAKER.own("water lift car", dry, _car, 110.0))
	for q in [[Vector3(WIDE, 0.30, DEEP), Vector3(0, -0.15, 0)], [Vector3(0.10, 1.05, DEEP), Vector3(-WIDE * 0.5 + 0.05, 0.52, 0)], [Vector3(0.10, 1.05, DEEP), Vector3(WIDE * 0.5 - 0.05, 0.52, 0)]]: _box(deck, q[0], q[1])
	wheel = MAKER.own("water lift wheel %.2f" % less, dry, _wheel.bind(ROUND * less), 160.0); wheel.position = Vector3(ROUND, rise + HUB, 0); wheel.name = "Wheel"; add_child(wheel)
	barrel = MAKER.own("water lift barrel", dry, _barrel, 110.0); barrel.name = "Barrel"; add_child(barrel)
	var fall = load("res://scripts/land/long_fall.gd"); var far := ROUND * (1.0 + less)
	spout = fall.make(Vector3(far, rise - 0.70, -0.42), rise + UP + 0.36, Vector2(0, 1), 0.30, 0.34); add_child(spout); spout.visible = false
	waste = fall.make(Vector3(far, LOW - 0.38, 1.02), 0.02, Vector2(0, 1), 0.10, 0.16); add_child(waste); waste.visible = false
	var pads := MAKER.own("water lift pads", dry, _pads.bind(rise, far), 60.0); add_child(pads)
	var body := StaticBody3D.new(); body.name = "Gates"; add_child(body)
	for q in [[body, Vector3(0, 0, DEEP * 0.5 + 0.12)], [body, Vector3(0, rise, -DEEP * 0.5 - 0.12)], [deck, Vector3(0, 0, DEEP * 0.5 - 0.04)], [deck, Vector3(0, 0, -DEEP * 0.5 + 0.04)]]:
		var g := MAKER.own("water lift gate", o, _gate, 70.0); g.position = q[1]; q[0].add_child(g); gates.append([_box(q[0], Vector3(WIDE - 0.3, 1.2, 0.10), q[1] + Vector3.UP * 0.6), g])
	for i in 2:
		var rope := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.032; c.bottom_radius = 0.032; c.height = 1.0; c.radial_segments = 6; c.rings = 1; rope.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Color("8a6d45"); m.roughness = 1.0; rope.material_override = m; rope.visibility_range_end = 110.0; add_child(rope); _ropes.append(rope)
	_says(tower, "WATER LIFT\nit goes up because the barrel\nis heavier than you.\nif it isn't: well done.", Vector3(-WIDE * 0.5 - 0.62, 1.50, DEEP * 0.5 + 0.46), 0.00104)
	_put(0.0); _gates(); return self


## 0 at the bottom, `high` at the top.
func height() -> float: return deck.position.y


func _physics_process(dt: float) -> void:
	if deck == null: return
	var tree := get_tree(); var near := false
	for p: Node3D in tree.get_nodes_in_group("pet"): if p.global_position.distance_squared_to(global_position) < 1600.0: near = true; break
	if not near and phase == WAIT: return
	_t -= dt; var y := deck.position.y
	match phase:
		WAIT:
			var middle := false; var aboard := false; var call_ := false; var doorway := false
			for p: Node3D in tree.get_nodes_in_group("pet"):
				var q := to_local(p.global_position); var here := high if at_top else 0.0
				if absf(q.y - here) < 0.9 and absf(q.x) < WIDE * 0.5 and absf(q.z) < DEEP * 0.5 + 0.55:
					aboard = true; if absf(q.x) < 0.95 and absf(q.z) < 0.85: middle = true
					elif absf(q.z) > DEEP * 0.5 - 0.45: doorway = true
				if absf(q.y - (0.0 if at_top else high)) < 0.9 and absf(q.x) < 0.9 and absf(q.z - (PAD if at_top else -PAD)) < 0.8: call_ = true
			if not aboard: _just = false
			_on = _on + dt if middle and not doorway and not _just else 0.0
			if _on > 1.0 or (call_ and not aboard): _start()
		FILL:                                                        # (going up: the barrel fills. Going down: it's been emptied, and you're the heavy one)
			if _t <= 0.0: phase = GO; spout.visible = false; waste.visible = false; _sound(Synth.creak(), 0.8)
		GO:
			var left := y if at_top else high - y; _v = move_toward(_v, minf(SPEED, sqrt(maxf(left, 0.0)) * 1.5 + 0.12), dt * 1.2); var to := move_toward(y, 0.0 if at_top else high, _v * dt); _put(to)
			_creak -= dt; if _creak <= 0.0: _creak = randf_range(1.2, 2.2); _sound(Synth.creak(), randf_range(0.7, 1.0), -15.0)
			if to > _halt and not at_top: _halt = INF; phase = STUCK; _t = 2.4; _v = 0.0; stuck += 1; _sound(Synth.creak(), 0.55, -4.0)
			elif is_equal_approx(to, 0.0 if at_top else high): at_top = not at_top; phase = EMPTY; _t = 1.6; _v = 0.0; _just = true; trips += 1; waste.visible = at_top; _sound(Synth.glug(), 0.8); _gates()
		STUCK:                                                       # it thinks about it. Then it goes on
			_put(y + sin(_t * 9.0) * 0.004 * maxf(_t, 0.0)); if _t <= 0.0: phase = GO; _sound(Synth.glug(), 1.2)
		EMPTY: if _t <= 0.0: phase = WAIT; waste.visible = false


func _start() -> void:
	phase = FILL; _t = 1.5 if not at_top else 0.6; _on = 0.0; spout.visible = not at_top; _sound(Synth.glug(), 1.0); _halt = high * 0.55 if not at_top and trips % 6 == 4 else INF; _gates()


func _gates() -> void:
	for i in 4:
		var open: bool = phase in [WAIT, EMPTY] and at_top == (i % 2 == 1); gates[i][0].set_deferred("disabled", open); gates[i][1].visible = not open


func _put(y: float) -> void:
	var by := y - deck.position.y; deck.position.y = y; wheel.rotation.z += by / ROUND; barrel.position = Vector3(ROUND * (1.0 + less), high + UP - y * less, 0.34)
	var top := high + HUB
	for q in [[_ropes[0], 0.0, y + 2.62, 0.0], [_ropes[1], barrel.position.x, barrel.position.y + 0.92, 0.34]]: q[0].position = Vector3(q[1], (top + q[2]) * 0.5, q[3]); q[0].scale = Vector3(1, top - q[2], 1)


func _sound(what: AudioStream, pitch := 1.0, db := -9.0) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(what, deck.global_position + Vector3.UP * 2.0, db, pitch, "SFX", 26.0, 4.0)


static func _box(on: CollisionObject3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position = at; on.add_child(c, true); return c


static func _says(on: Node3D, text: String, at: Vector3, size: float) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 64; l.pixel_size = size; l.outline_size = 0; l.modulate = Color("f0dfb8"); l.position = at; l.visibility_range_end = 30.0; l.double_sided = false; on.add_child(l)

# ------------------------------------------------------------------------------------------- what it's made of

static func _tower(s, _r, _look, _p, rise: float, far: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var x := WIDE * 0.5 + 0.22; var z := DEEP * 0.5 + 0.16; var top := rise + HUB + ROUND + 0.42
	for a: float in [-x, x]:
		for b: float in [-z, z]: s.another(); s.beam(Vector3(a, -1.6, b), Vector3(a, top, b), 0.24, 0.24, "bark"); s.stand(Vector3(0.52, 0.42, 0.52), Vector3(a, -0.30, b), "rubble"); s.solid(Vector3(0.26, top + 1.6, 0.26), Vector3(a, top * 0.5 - 0.8, b))
		var n := maxi(1, roundi((rise + 1.2) / 2.9)); var step := (rise + 1.2) / n                          # its sides: rails and crosses all the way up
		for k in n + 1: s.beam(Vector3(a, 0.12 + step * k, -z), Vector3(a, 0.12 + step * k, z), 0.15, 0.17, "bark")
		for k in n: for e: float in [-1.0, 1.0]: s.beam(Vector3(a + e * 0.05, 0.20 + step * k, -z * e), Vector3(a + e * 0.05, 0.04 + step * (k + 1), z * e), 0.10, 0.12, "wood")
		s.solid(Vector3(0.16, rise + 1.4, z * 2.0), Vector3(a, (rise + 1.4) * 0.5 - 0.1, 0))
	for b: float in [-z, z]:
		s.beam(Vector3(-x, top - 0.12, b), Vector3(x, top - 0.12, b), 0.22, 0.26, "bark"); s.beam(Vector3(-x, rise + 2.75, b), Vector3(x, rise + 2.75, b), 0.16, 0.20, "red_paint")
	# a wall behind it at the bottom, a rail in front of it at the top
	s.box(Vector3(WIDE + 0.3, 1.25, 0.12), Vector3(0, 0.62, -z), "wood"); s.solid(Vector3(WIDE + 0.3, 1.3, 0.16), Vector3(0, 0.65, -z))
	for y: float in [0.45, 0.95]: s.beam(Vector3(-x, rise + y, z), Vector3(x, rise + y, z), 0.09, 0.11, "red_paint")
	s.solid(Vector3(WIDE + 0.3, 1.1, 0.14), Vector3(0, rise + 0.55, z)); s.beam(Vector3(-x, rise - 0.16, z), Vector3(x, rise - 0.16, z), 0.16, 0.20, "bark"); s.beam(Vector3(-x, rise - 0.16, -z), Vector3(x, rise - 0.16, -z), 0.16, 0.20, "bark")
	# what the wheel sits on, out over where the barrel goes
	for b: float in [-0.42, 0.42]: s.beam(Vector3(-x, rise + HUB - 0.16, b), Vector3(far + 0.6, rise + HUB - 0.16, b), 0.16, 0.22, "bark")
	for b: float in [-1.0, 1.0]: s.beam(Vector3(far + 0.5, rise + HUB - 0.25, b * 0.42), Vector3(x, rise + 2.0, b * 0.42), 0.13, 0.15, "bark")
	s.beam(Vector3(-x, rise + HUB - 0.38, -z), Vector3(-x, rise + HUB - 0.38, z), 0.16, 0.18, "bark"); s.beam(Vector3(x, rise + HUB - 0.38, -z), Vector3(x, rise + HUB - 0.38, z), 0.16, 0.18, "bark")
	# the trough the water comes in by, out of the wall
	var t0 := Vector3(far, rise - 0.74, -2.7); var t1 := Vector3(far, rise - 0.82, -0.36)
	for e in [[Vector3(0, -0.10, 0), 0.44, 0.05], [Vector3(0.20, 0.02, 0), 0.05, 0.26], [Vector3(-0.20, 0.02, 0), 0.05, 0.26]]: s.beam(t0 + e[0], t1 + e[0], e[1], e[2], "wood")
	s.beam(Vector3(x, rise - 0.98, -0.62), Vector3(far + 0.30, rise - 0.98, -0.62), 0.12, 0.13, "bark"); s.box(Vector3(0.80, 0.62, 0.36), Vector3(far, rise - 0.80, -2.36), "rubble")
	# a roof, and the notice
	load("res://scripts/buildings/pieces.gd")._little_roof(s, WIDE + 2.6, DEEP + 2.4, top + 0.05)
	for a: float in [-1.0, 1.0]: s.hull(PackedVector3Array([Vector3(-3.0, top + 0.65, 0), Vector3(3.0, top + 0.65, 0), Vector3(-3.0, top, a * 2.8), Vector3(3.0, top, a * 2.8), Vector3(-3.0, top + 0.2, 0), Vector3(3.0, top + 0.2, 0)]))
	var at := Vector3(-WIDE * 0.5 - 0.62, 0, DEEP * 0.5 + 0.40); s.another(); for e: float in [-0.5, 0.5]: s.post(at + Vector3(e, -0.6, 0), 2.55, 0.05, "bark", 8)
	s.box(Vector3(1.16, 0.72, 0.05), at + Vector3(0, 1.50, 0.02), "sign"); s.box(Vector3(1.28, 0.06, 0.14), at + Vector3(0, 1.90, 0.02), "wood"); s.solid(Vector3(1.1, 1.9, 0.14), at + Vector3(0, 0.95, 0))


static func _pads(s, _r, _look, _p, rise: float, far: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	for q in [Vector3(0, -SILL, PAD), Vector3(0, rise, -PAD)]:
		s.another(); s.turned(PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.60, 0.035), Vector2(0.46, 0.04), Vector2(0.44, 0.025), Vector2(0.0, 0.025)]), q, "bronze", 8)
		for k in 4: var u := Vector3(cos(PI * 0.5 * k), 0, sin(PI * 0.5 * k)); s.egg(q + u * 0.22 + Vector3.UP * 0.03, Vector3(0.07, 0.022, 0.07), "honey", Basis(), 8, 4)
		s.egg(q + Vector3.UP * 0.03, Vector3(0.12, 0.028, 0.10), "honey", Basis(), 8, 4)
	s.another(); s.turned(PackedVector2Array([Vector2(0.86, -0.2), Vector2(0.86, 0.12), Vector2(0.70, 0.14), Vector2(0.66, 0.02), Vector2(0, 0.0)]), Vector3(far, -SILL, 0.55), "rubble", 14)      # what's poured out goes down there
	for k in 5: s.beam(Vector3(far - 0.5 + k * 0.25, 0.05 - SILL, 0.05), Vector3(far - 0.5 + k * 0.25, 0.05 - SILL, 1.05), 0.05, 0.04, "bronze")


static func _car(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var x := WIDE * 0.5 - 0.06; var z := DEEP * 0.5 - 0.06
	for i in 9: s.another(); s.box(Vector3(WIDE / 9.0 - 0.02, 0.09, DEEP), Vector3((i - 4) * WIDE / 9.0, -0.045, 0), "floor")
	for b: float in [-1.2, 0.0, 1.2]: s.beam(Vector3(-x, -0.17, b), Vector3(x, -0.17, b), 0.16, 0.16, "bark")
	for a: float in [-x, x]:
		for b: float in [-z, z]: s.beam(Vector3(a, -0.2, b), Vector3(a, 2.36, b), 0.12, 0.12, "red_paint")
		for y: float in [0.10, 0.55, 1.0]: s.beam(Vector3(a, y, -z), Vector3(a, y, z), 0.07, 0.10, "red_paint")
		s.beam(Vector3(a, 2.32, -z), Vector3(a, 2.32, z), 0.12, 0.12, "red_paint"); s.beam(Vector3(a, 2.34, 0), Vector3(0, 2.52, 0), 0.10, 0.12, "bark")
	for b: float in [-z, z]: s.beam(Vector3(-x, 2.32, b), Vector3(x, 2.32, b), 0.12, 0.12, "red_paint")
	s.beam(Vector3(0, 2.36, -z), Vector3(0, 2.36, z), 0.12, 0.14, "bark"); s.turned(PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.13, 0.04), Vector2(0.10, 0.12), Vector2(0.03, 0.16)]), Vector3(0, 2.44, 0), "bronze", 10)
	s.another(); s.hang(2.3, 0.3, 0.3); s.egg(Vector3(-x + 0.42, 1.98, 0), Vector3(0.17, 0.15, 0.17), "lantern", Basis(), 12, 8); s.tube(PackedVector3Array([Vector3(-x + 0.42, 2.10, 0), Vector3(-x + 0.42, 2.42, 0)]), 0.012, "rope", 5); s.unhang()


static func _wheel(s, _r, _look, _p, small: float) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	for y: float in [-0.12, 0.12]: s.turned(PackedVector2Array([Vector2(ROUND - 0.18, y - 0.035), Vector2(ROUND + 0.09, y - 0.035), Vector2(ROUND + 0.09, y + 0.035), Vector2(ROUND - 0.18, y + 0.035), Vector2(ROUND - 0.18, y - 0.035)]), Vector3.ZERO, "wood", 28)
	s.turned(PackedVector2Array([Vector2(ROUND - 0.05, -0.10), Vector2(ROUND - 0.03, 0.0), Vector2(ROUND - 0.05, 0.10)]), Vector3.ZERO, "bark", 28); s.turned(PackedVector2Array([Vector2(0, -0.30), Vector2(0.20, -0.30), Vector2(0.20, 0.30), Vector2(0, 0.30)]), Vector3.ZERO, "bronze", 12)
	for y: float in [0.24, 0.44]: s.turned(PackedVector2Array([Vector2(small - 0.14, y - 0.03), Vector2(small + 0.07, y - 0.03), Vector2(small + 0.07, y + 0.03), Vector2(small - 0.14, y + 0.03), Vector2(small - 0.14, y - 0.03)]), Vector3.ZERO, "wood", 24)
	s.turned(PackedVector2Array([Vector2(small - 0.04, 0.25), Vector2(small - 0.02, 0.34), Vector2(small - 0.04, 0.43)]), Vector3.ZERO, "bark", 24)
	s.at = was
	for k in 4: var a := TAU * (k + 0.25) / 4.0; var u := Vector3(cos(a), sin(a), 0); s.beam(u * 0.15 + Vector3(0, 0, 0.34), u * (small - 0.10) + Vector3(0, 0, 0.34), 0.09, 0.12, "red_paint")
	for k in 8: var a := TAU * k / 8.0; var u := Vector3(cos(a), sin(a), 0); s.another(); s.beam(u * 0.15, u * (ROUND - 0.12), 0.11, 0.15, "red_paint")
	s.beam(Vector3(0, 0, -0.62), Vector3(0, 0, 0.62), 0.10, 0.10, "bronze")


static func _barrel(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0
	s.turned(PackedVector2Array([Vector2(0, -0.50), Vector2(0.40, -0.50), Vector2(0.50, -0.22), Vector2(0.52, 0.02), Vector2(0.50, 0.26), Vector2(0.42, 0.52), Vector2(0.37, 0.52), Vector2(0.40, 0.36)]), Vector3.ZERO, "wood", 18); s.turned(PackedVector2Array([Vector2(0.405, 0.36), Vector2(0, 0.37)]), Vector3.ZERO, "water", 18)
	for q in [[-0.40, 0.455], [-0.14, 0.525], [0.16, 0.525], [0.42, 0.465]]: s.turned(PackedVector2Array([Vector2(q[1] - 0.02, q[0] - 0.035), Vector2(q[1], q[0] - 0.03), Vector2(q[1], q[0] + 0.03), Vector2(q[1] - 0.02, q[0] + 0.035)]), Vector3.ZERO, "bronze", 18)
	for a: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(a * 0.44, 0.42, 0), Vector3(a * 0.30, 0.74, 0), Vector3(0, 0.94, 0)]), 0.026, "rope", 6)
	s.tube(PackedVector3Array([Vector3(0, -0.34, 0.44), Vector3(0, -0.34, 0.60), Vector3(0, -0.42, 0.63)]), 0.05, "bronze", 8)


static func _gate(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var x := WIDE * 0.5 - 0.22
	for y: float in [0.22, 0.98]: s.beam(Vector3(-x, y, 0), Vector3(x, y, 0), 0.07, 0.09, "red_paint")
	for k in 9: s.beam(Vector3(lerpf(-x, x, k / 8.0), 0.12, 0), Vector3(lerpf(-x, x, k / 8.0), 1.12, 0), 0.05, 0.06, "red_paint")
