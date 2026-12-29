extends Node3D
## The slide: a honey pot as big as a cottage that's been knocked over on top of a scaffold, and what's running out of it. Up the steps, in at the back of
## the pot, and down the honey on your bottom, into the straw.
##
##   load("res://scripts/props/play/honey_slide.gd").put(parent, Transform3D(...))       (you come down it towards +Z)

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const SYNTH := preload("res://scripts/synth.gd")
const HIGH := 2.45                 # the floor in the pot
const FROM := 1.25                 # where the honey starts, and where it ends
const TO := 7.3
const HALF := 0.72                 # half as wide as you can sit on
const ROUND := 1.22                # the pot, inside
const ORDER := {"style": "workshop", "place": "valley", "seed": 3, "finishes": {"jar": Color("9a5a34"), "honey": Color("a8620f")}}

var slid := 0                      # (tests)
var _going := {}
var _near := []
var _look := 0.0


static func put(parent: Node3D, at: Transform3D) -> Node3D:
	var me = new(); me.name = "HoneySlide"; me.transform = at; parent.add_child(me); me.add_child(MAKER.own("honey slide", ORDER, _draw, 60.0))
	var L = load("res://scripts/liquid/liquid.gd"); var line := []; for i in 13: var z := lerpf(-1.3, TO + 0.02, i / 12.0); line.append(Vector3(0.05 * sin(z * 1.7), (top(z) if z > FROM else HIGH) + 0.015, z))
	me.add_child(L.run(line, 1.40, Vector3.UP, 5, 0.10)); me.add_child(L.spill([[Vector3(0, 0.02, TO + 0.45), 0.85], [Vector3(-0.8, 0.02, TO + 0.2), 0.4], [Vector3(0.75, 0.02, TO + 0.6), 0.36]], 4, 0.07))
	var rules := Label3D.new(); rules.name = "Rules"; rules.text = "NO HONEY\nON THE SLIDE"; rules.font_size = 44; rules.pixel_size = 0.0034; rules.outline_size = 8; rules.modulate = Color("ffe3a5"); rules.outline_modulate = Color("2a130a"); rules.visibility_range_end = 26.0; rules.double_sided = false
	rules.position = Vector3(-1.62, 1.29, -3.93); rules.rotation.y = PI; me.add_child(rules); return me


## How high the honey is, [z] along it: over the lip, down, one bump, and out flat.
static func top(z: float) -> float:
	var t := clampf((z - FROM) / (TO - FROM), 0.0, 1.0); return lerpf(HIGH - 0.02, 0.30, smoothstep(0.0, 0.93, t) * 0.75 + 0.25 * minf(t / 0.93, 1.0)) + 0.13 * exp(-pow((t - 0.62) / 0.09, 2.0))


func _physics_process(dt: float) -> void:
	_look -= dt
	if _look < 0.0:
		var cam := get_viewport().get_camera_3d(); _look = 0.2 if cam and cam.global_position.distance_to(global_position) < 50.0 else 1.5; _near = []
		for g in [&"pet", &"folk"]: for p in get_tree().get_nodes_in_group(g): if p.global_position.distance_squared_to(global_position + global_basis.z * 3.0) < 64.0: _near.append(p)
	if _near.is_empty(): _going.clear(); return
	var back := global_transform.affine_inverse()
	for p in _near:
		if not is_instance_valid(p) or not "velocity" in p: continue
		var q: Vector3 = back * p.global_position; var on := q.z > FROM + 0.05 and q.z < TO - 0.05 and absf(q.x) < HALF + 0.15 and q.y > top(q.z) - 0.25 and q.y < top(q.z) + 0.32
		if not on or p.get("frozen") == true:
			if _going.has(p):
				var fast: float = _going[p]; _going.erase(p)
				if q.z >= TO - 0.4 and fast > 3.0: p.velocity = global_basis.z.normalized() * fast + Vector3.UP * 2.6; slid += 1; _noise(p, SYNTH.marimba(SYNTH.note(392.0, 5), 0.5), -8.0)
			continue
		var fall := (top(q.z + 0.1) - top(q.z - 0.1)) / 0.2; var v: float = _going.get(p, maxf(0.8, (global_basis.inverse() * p.velocity).z))
		if not _going.has(p): _noise(p, SYNTH.whistle(1250.0, 0.7), -13.0)
		v = clampf(v + (-fall * 13.0 - 0.5) * dt, 0.8, 8.5); _going[p] = v; var way := Vector3(-q.x * 1.6, fall * v, v)
		p.velocity = global_basis * way
		if "sliding" in p: p.sliding = 0.12; p.facing = global_basis.z.normalized()


func _noise(p: Node3D, sound: AudioStream, db: float) -> void:
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(sound, p.global_position, db, 1.0, "SFX", 24.0, 4.0)


static func _draw(s, r: RandomNumberGenerator, _look, _p) -> void:
	var back := -1.75; var front := FROM + 0.15; var yp := HIGH + ROUND * 0.80                                 # the pot's middle line: its floor's a bit flattened with honey
	# the scaffold
	for x in [-1.0, 1.0]:
		for z in [-1.55, 0.75]: var foot := Vector3(x * 1.28, -0.4, z + signf(z) * 0.12); s.post(foot, HIGH + 0.18, 0.12, "red_paint", 10); s.solid(Vector3(0.26, HIGH, 0.26), Vector3(foot.x, HIGH * 0.5, foot.z)); s.turned(PackedVector2Array([Vector2(0.24, 0), Vector2(0.20, 0.12), Vector2(0.13, 0.16)]), Vector3(foot.x, -0.03, foot.z), "stone", 10)
		s.beam(Vector3(x * 1.28, HIGH - 0.24, -2.0), Vector3(x * 1.28, HIGH - 0.24, 1.2), 0.13, 0.17, "wood"); s.beam(Vector3(x * 1.28, 0.35, -1.5), Vector3(x * 1.28, HIGH - 0.45, 0.62), 0.07, 0.10, "wood"); s.beam(Vector3(x * 1.30, 0.35, 0.70), Vector3(x * 1.30, HIGH - 0.45, -1.45), 0.07, 0.10, "wood")
		s.beam(Vector3(x * 1.28, HIGH - 0.05, -1.9), Vector3(x * 1.02, HIGH + 0.16, -1.55), 0.12, 0.10, "wood"); s.box(Vector3(0.16, 0.34, 2.2), Vector3(x * 1.0, HIGH - 0.02, -0.35), "wood", Basis(Vector3.BACK, x * 0.5))      # chocks: it's been stopped from rolling any further
	for k in 12: var z := -2.62 + (k + 0.5) * 0.318; s.box(Vector3(2.9 + r.randf_range(-0.08, 0.08), 0.06, 0.30), Vector3(r.randf_range(-0.03, 0.03), HIGH - 0.11, z), ["floor", "floor", "wood"][k % 3])
	s.solid(Vector3(2.8, 0.22, 3.85), Vector3(0, HIGH - 0.13, -0.70))
	# the pot, on its side: fat in the middle, a rolled lip at both ends (the bottom's gone out of it)
	s.at = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, yp, back)); var long := front - back; var n := 30
	var out_ := PackedVector2Array(); var in_ := PackedVector2Array()
	for i in 15: var t := i / 14.0; var fat := ROUND * (0.86 + 0.36 * pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.8)); out_.append(Vector2(fat, t * long)); in_.append(Vector2(fat - 0.10, t * long))
	in_.reverse(); s.turned(out_, Vector3.ZERO, "jar", n); s.turned(in_, Vector3.ZERO, "jar", n)
	for e in [[0.0, 0], [long, 14]]: var a: float = out_[e[1]].x; s.turned(PackedVector2Array([Vector2(a - 0.11, -0.05), Vector2(a + 0.02, -0.09), Vector2(a + 0.13, -0.04), Vector2(a + 0.14, 0.05), Vector2(a + 0.03, 0.10), Vector2(a - 0.11, 0.05)]), Vector3(0, e[0], 0), "jar", n)
	for q in [[0.30, "gold"], [0.68, "gold"]]: var a2: float = out_[int(q[0] * 14)].x; s.turned(PackedVector2Array([Vector2(a2 - 0.01, -0.07), Vector2(a2 + 0.045, -0.05), Vector2(a2 + 0.045, 0.05), Vector2(a2 - 0.01, 0.07)]), Vector3(0, q[0] * long, 0), q[1], n)
	s.at = Transform3D.IDENTITY
	for x in [-1.0, 1.0]:                                  # what it says on the side: honey
		for k in 7: var c := Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 6.0) * 0.27; var m := Vector3(x * (ROUND * 1.215), yp + c.y, (back + front) * 0.5 + c.x); s.at = Transform3D(Basis(Vector3.BACK, -x * PI * 0.5), m); s.prism(6, 0.145, -0.05, 0.035 - absf(c.y) * 0.10, "gold" if k else "honey", 0.12); s.at = Transform3D.IDENTITY
	for k in 9:                                            # (what you bump into: round the pot)
		var a := lerpf(-0.32, PI + 0.32, k / 8.0); s.hull(_arc(a, 0.27, ROUND * 1.0, ROUND * 1.2, yp, back, front))
	# the chute: boards, worn smooth, between two red rails. (The honey that's running down it is real: see put().)
	var zs := []
	for i in 21: zs.append(lerpf(FROM - 0.25, TO, i / 20.0))
	for k in 5:
		var x := (k - 2) * 0.336; var rows := []
		for z in zs: var y := top(z); rows.append(PackedVector3Array([Vector3(x - 0.162, y - 0.07, z), Vector3(x - 0.162, y - 0.012, z), Vector3(x - 0.15, y - 0.004, z), Vector3(x + 0.15, y - 0.004, z), Vector3(x + 0.162, y - 0.012, z), Vector3(x + 0.162, y - 0.07, z), Vector3(x - 0.162, y - 0.07, z)]))
		s.another(); s.sheet(rows, ["floor", "floor", "wood", "floor", "floor"][k], true)
	for x in [-1.0, 1.0]:
		var rail := PackedVector3Array(); for z in zs: rail.append(Vector3(x * 0.92, top(z) + 0.13, z))
		s.tube(rail, 0.075, "red_paint", 10); s.egg(rail[-1], Vector3(0.10, 0.10, 0.10), "gold"); s.egg(rail[0], Vector3(0.10, 0.10, 0.10), "gold")
		var under := PackedVector3Array(); for z in zs: under.append(Vector3(x * 0.88, top(z) - 0.07, z))
		s.tube(under, 0.06, "wood", 6)
		for i in range(1, 20, 3): s.beam(under[i], rail[i], 0.05, 0.06, "red_paint")
	for i in range(1, 20, 2): s.box(Vector3(1.75, 0.05, 0.09), Vector3(0, top(zs[i]) - 0.095, zs[i]), "wood")
	for i in 8:                                            # (what you slide on, and its edges)
		var a := lerpf(FROM, TO, i / 8.0); var b := lerpf(FROM, TO, (i + 1) / 8.0); s.ramp(Vector3(0, top(a), a), Vector3(0, top(b), b), 1.9)
		for x in [-1.0, 1.0]: s.hull(PackedVector3Array([Vector3(x * 0.86, top(a) - 0.1, a), Vector3(x * 1.04, top(a) - 0.1, a), Vector3(x * 0.94, top(a) + 0.20, a), Vector3(x * 0.86, top(b) - 0.1, b), Vector3(x * 1.04, top(b) - 0.1, b), Vector3(x * 0.94, top(b) + 0.20, b)]))
	for z in [2.9, 4.5]: for x in [-1.0, 1.0]: s.beam(Vector3(x * 0.78, -0.2, z), Vector3(x * 0.70, top(z) - 0.12, z), 0.12, 0.12, "red_paint"); if x > 0.0: s.beam(Vector3(-0.68, top(z) * 0.45, z), Vector3(0.68, top(z) * 0.45, z), 0.07, 0.09, "wood")
	# a heap of straw to land in
	for q in [[0.0, 8.7, 1.35, 0.34], [-0.8, 8.2, 0.9, 0.26], [0.85, 8.35, 0.95, 0.28], [0.2, 9.6, 0.95, 0.24]]: s.another(); s.egg(Vector3(q[0], 0.02, q[1]), Vector3(q[2], q[3], q[2] * 0.85), "hay", Basis(Vector3.UP, r.randf() * 3.0), 18, 10)
	s.springy(Vector3(3.6, 0.6, 2.8), Vector3(0, 0.2, 8.8), 0.35, "straw", Color("d9b45c"))
	# the way up: steps with a rope either side
	var low := Vector3(0, 0.0, -6.15); var high := Vector3(0, HIGH - 0.02, -2.58); s.ramp(low, high, 1.5); var steps := 11
	for x in [-1.0, 1.0]: s.beam(low + Vector3(x * 0.80, -0.12, -0.05), high + Vector3(x * 0.80, -0.14, 0.02), 0.08, 0.24, "wood")
	for k in steps: var t := (k + 0.5) / steps; s.box(Vector3(1.56, 0.055, 0.34), low.lerp(high, t) + Vector3(0, 0.02, 0.03), "floor" if k % 3 else "wood", Basis(Vector3.UP, r.randf_range(-0.02, 0.02)))
	for x in [-1.0, 1.0]:
		var tops := []; for t in [0.04, 0.5, 0.97]: var p := low.lerp(high, t) + Vector3(x * 0.86, -0.2, 0); s.post(p, 1.12, 0.055, "red_paint", 8); s.egg(p + Vector3(0, 1.14, 0), Vector3(0.075, 0.06, 0.075), "gold"); tops.append(p + Vector3(0, 1.02, 0))
		s.solid(Vector3(0.1, 1.0, 0.1), tops[2] - Vector3(0, 0.4, 0))
		for k in 2:
			var rope := PackedVector3Array(); for i in 9: rope.append((tops[k] as Vector3).lerp(tops[k + 1], i / 8.0) - Vector3(0, 0.22 * sin(PI * i / 8.0), 0))
			s.hang(tops[k].y, 0.0, 0.2); s.tube(rope, 0.022, "rope", 6); s.unhang()
		s.beam(Vector3(x * 1.38, HIGH + 0.55, -2.58), Vector3(x * 1.30, HIGH + 0.55, -1.9), 0.05, 0.08, "red_paint"); s.beam(Vector3(x * 0.95, HIGH + 0.55, -2.58), Vector3(x * 1.40, HIGH + 0.55, -2.58), 0.05, 0.08, "red_paint"); s.post(Vector3(x * 1.38, HIGH - 0.1, -2.56), 0.74, 0.05, "red_paint", 8)
	# and the rule
	s.post(Vector3(-1.62, -0.3, -3.83), 1.85, 0.05, "wood", 8); s.box(Vector3(1.02, 0.46, 0.05), Vector3(-1.62, 1.29, -3.90), "sign"); for e in [-1.0, 1.0]: s.box(Vector3(1.10, 0.05, 0.07), Vector3(-1.62, 1.29 + e * 0.235, -3.90), "gold")
	s.solid(Vector3(0.14, 1.6, 0.14), Vector3(-1.62, 0.7, -3.83)); s.socket("top", Vector3(0, HIGH, -2.2)); s.socket("foot", low); s.socket("end", Vector3(0, 0, TO + 0.9))
	if not s.low: s.egg(Vector3(-1.2, 1.56, -3.92), Vector3(0.10, 0.05, 0.05), "honey"); s.tube(PackedVector3Array([Vector3(-1.2, 1.53, -3.94), Vector3(-1.2, 1.30, -3.945), Vector3(-1.2, 1.12, -3.945)]), PackedFloat32Array([0.045, 0.028, 0.04]), "honey", 8)


## A slice of a pipe, for bumping into.
static func _arc(a: float, half: float, in_: float, out_: float, y: float, z0: float, z1: float) -> PackedVector3Array:
	var out := PackedVector3Array(); for t in [a - half, a + half]: for q in [in_, out_]: for z in [z0, z1]: out.append(Vector3(cos(t) * q, y + sin(t) * q, z))
	return out
