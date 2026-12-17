extends Node3D
class_name RopeBridge
## A rope-and-plank bridge slung between two peaks: planks on a sagging curve, rope hand-lines on posts at
## each end. Walk on it and it bounces under you (the planks dip where you are and ripple out); it creaks.
## Low (unseen) rails keep you from stepping off by accident, but a jump will take you over.

const WIDTH := 1.8
const PLANK := 0.34                  # each plank's length along the bridge
var a := Vector3.ZERO
var b := Vector3.ZERO
var sag := 1.0
var planks: Array = []              # [mesh, rest position, t]
var body: StaticBody3D
var bounce := 0.0                   # (tests) how much it's been bounced


func build(from: Vector3, to: Vector3, sag_ := 1.0) -> RopeBridge:
	name = "RopeBridge"
	a = from; b = to; sag = sag_
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := flat.length()
	var yaw := atan2(flat.x, flat.z)
	var across := Vector3(flat.z, 0, -flat.x).normalized()
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	var n := int(length / (PLANK + 0.08))
	for k in n:                                                          # the planks
		var t := (k + 0.5) / n
		var p := point(t)
		var m := MeshInstance3D.new(); var bm := BoxMesh.new()
		bm.size = Vector3(WIDTH * randf_range(0.92, 1.05), 0.07, PLANK); bm.material = wood if k % 5 else dark
		m.mesh = bm
		m.position = p
		m.rotation = Vector3(-atan2(slope(t), 1.0), yaw, randf_range(-0.03, 0.03))
		add_child(m)
		planks.append([m, p, t])
	for side in [-1.0, 1.0]:                                             # rope hand-lines, and the ropes under
		for h in [0.95, -0.02]:
			var segs := 24
			for k in segs:
				var t0 := float(k) / segs; var t1 := float(k + 1) / segs
				var p0: Vector3 = point(t0) + across * side * (WIDTH * 0.5 + 0.05) + Vector3.UP * h
				var p1: Vector3 = point(t1) + across * side * (WIDTH * 0.5 + 0.05) + Vector3.UP * h
				_rope(p0, p1, 0.035 if h > 0.5 else 0.03)
		for k in range(0, 13):                                           # ties from hand-line to deck
			var t := float(k) / 12.0
			var base: Vector3 = point(t) + across * side * (WIDTH * 0.5 + 0.05)
			_rope(base, base + Vector3.UP * 0.95, 0.02)
	for end in [[a, 0.0], [b, 1.0]]:                                    # posts at each end
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new(); var pm := CylinderMesh.new()
			pm.top_radius = 0.1; pm.bottom_radius = 0.13; pm.height = 1.9; pm.material = dark
			post.mesh = pm
			post.position = (end[0] as Vector3) + across * side * (WIDTH * 0.5 + 0.12) + Vector3.UP * 0.75
			add_child(post)
	body = StaticBody3D.new()                                            # what you walk on
	add_child(body)
	var segs2 := maxi(6, int(length / 1.2))
	for k in segs2:
		var t0 := float(k) / segs2; var t1 := float(k + 1) / segs2
		var p0 := point(t0); var p1 := point(t1)
		var d := p1 - p0
		var mid := (p0 + p1) * 0.5
		var basis := Basis.looking_at(d.normalized(), Vector3.UP)
		for part in [[Vector3(WIDTH + 0.1, 0.2, d.length() + 0.06), Vector3(0, -0.13, 0)],
				[Vector3(0.12, 0.7, d.length()), Vector3(-(WIDTH * 0.5 + 0.1), 0.35, 0)],
				[Vector3(0.12, 0.7, d.length()), Vector3(WIDTH * 0.5 + 0.1, 0.35, 0)]]:
			var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = part[0]
			cs.shape = bs
			cs.transform = Transform3D(basis, mid + basis * (part[1] as Vector3))
			body.add_child(cs)
	return self


## A point on the deck, [t] 0 at one end, 1 at the other: a straight run with a sag in the middle.
func point(t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)


func slope(t: float) -> float:
	var e := 0.01
	var p0 := point(maxf(t - e, 0.0)); var p1 := point(minf(t + e, 1.0))
	var run := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	return (p1.y - p0.y) / maxf(run, 0.001)


func _rope(p0: Vector3, p1: Vector3, r: float) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = p0.distance_to(p1); cm.radial_segments = 5; cm.rings = 1
	cm.material = _rope_mat()
	m.mesh = cm
	m.position = (p0 + p1) * 0.5
	var d := (p1 - p0).normalized()
	m.basis = _basis_y_to(d)
	add_child(m)


func _basis_y_to(d: Vector3) -> Basis:
	var x := d.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = d.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(d).normalized()
	return Basis(x, d, z)


static var _rm: StandardMaterial3D
static func _rope_mat() -> StandardMaterial3D:
	if _rm == null:
		_rm = StandardMaterial3D.new(); _rm.albedo_color = Color(0.42, 0.31, 0.19); _rm.roughness = 1.0
	return _rm


## The bounce: anyone on it pushes the planks down where they stand, rippling out either side.
var sway := 0.0                       # how far the middle's swinging in the wind (m)


func _process(dt: float) -> void:
	var feet: Array = []
	for p in get_tree().get_nodes_in_group("pet"):
		feet.append(p)
	for n in get_tree().get_nodes_in_group("folk"):
		feet.append(n)
	var on: Array = []                                                   # [t along, weight]
	for f in feet:
		if not is_instance_valid(f):
			continue
		var fp: Vector3 = f.global_position
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var t := clampf(Vector2(fp.x - a.x, fp.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var dp := point(t)
		if absf(fp.y - dp.y) < 1.2 and Vector2(fp.x - dp.x, fp.z - dp.z).length() < WIDTH:
			on.append(t)
	var tt := Time.get_ticks_msec() / 1000.0
	# the wind: the bridge swings a little sideways in it, most in the middle, more in a gust
	var wind = get_node_or_null("/root/Wind")
	var across := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized()
	var blow := 0.0
	if wind:
		var wv: Vector3 = wind.at((a + b) * 0.5)
		blow = clampf(absf(wv.dot(across)) * 0.03 + wind.gust * 0.12, 0.0, 0.3) * signf(wv.dot(across) + 0.001)
	sway = lerpf(sway, blow, minf(1.0, dt * 0.8))
	for pl in planks:
		var dip := 0.0
		for t in on:
			dip += 0.22 * exp(-pow((pl[2] - t) * 14.0, 2.0)) + 0.06 * sin(tt * 9.0 - absf(pl[2] - t) * 30.0) * exp(-absf(pl[2] - t) * 8.0)
		bounce += absf(dip) * dt
		var swing: float = sin(PI * pl[2]) * (sway + sin(tt * 0.9) * absf(sway) * 0.4)
		(pl[0] as Node3D).position = (pl[1] as Vector3) + Vector3.DOWN * dip + Vector3.UP * sin(tt * 1.3 + pl[2] * 6.0) * 0.015 \
			+ across * swing
