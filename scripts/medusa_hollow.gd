extends Node3D
class_name MedusaHollow
## Medusa's hollow: her own little place, cut into the mountainside above the pass down to Jade Valley. A faint
## path slips off the trail between the pines and climbs to a nook in the rock: her hut, a bubbling green
## cauldron, odd lanterns, and a few stone statues of folk who looked her in the eye. Nobody signposts it: you
## find it by wandering. She sells the weather here.

const CENTER := Vector3(-50.0, -12.0, -33.0)   # the nook's floor (x, height, z)
const R := 7.0                                 # its flat floor's radius
const PATH := [Vector3(-61.0, -17.6, -18.0), Vector3(-58.0, -16.2, -21.0), Vector3(-54.0, -14.2, -26.0)]   # off the trail, up
const PATH_W := 1.4

var home := Vector3.ZERO             # where Medusa keeps shop
var statues: Array = []


## The land: the nook flattened into the slope, the path up to it.
static func shape(x: float, z: float, h: float) -> float:
	var p := Vector2(x, z)
	var d := p.distance_to(Vector2(CENTER.x, CENTER.z))
	if d < R * 1.8:
		h = lerpf(CENTER.y, h, smoothstep(R, R * 1.8, d))
	var best := INF; var ty := 0.0
	var pts: Array = PATH + [Vector3(CENTER.x, CENTER.y, CENTER.z + R * 0.6)]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z); var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var dd := p.distance_to(a.lerp(b, t))
		if dd < best:
			best = dd; ty = lerpf(pts[i].y, pts[i + 1].y, t)
	if best < PATH_W * 2.6:
		h = lerpf(h, ty, 1.0 - smoothstep(PATH_W, PATH_W * 2.6, best))
	return h


## No trees on the floor or the path (the pines either side of it stay: that's what hides it).
static func clear(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(Vector2(CENTER.x, CENTER.z)) < R + 1.0:
		return true
	var pts: Array = PATH + [Vector3(CENTER.x, CENTER.y, CENTER.z + R * 0.6)]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z); var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < PATH_W * 1.5:
			return true
	return false


func build(terrain) -> MedusaHollow:
	name = "MedusaHollow"
	var c := CENTER
	var hut := Architecture.house(4.6, 4.0, 1, "green", true, true)
	hut.name = "MedusaHut"
	hut.position = c + Vector3(0, -0.1, -4.2)                          # at the back, facing the way in
	_hut_mark(hut)
	add_child(hut)
	home = c + Vector3(0.8, 0.3, -0.6)
	# the cauldron, bubbling green
	if Kit.place(self, "cook_pot", c + Vector3(-2.6, 0, 0.6), 0.4, 1.4) == null:
		var pot := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.6; pm.bottom_radius = 0.45; pm.height = 0.8
		var iron := StandardMaterial3D.new(); iron.albedo_color = Color(0.19, 0.20, 0.18)
		iron.metallic = 0.52; iron.roughness = 0.69
		pm.material = iron; pot.mesh = pm; pot.position = c + Vector3(-2.6, 0.4, 0.6)
		add_child(pot)
	var brew := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.42; bm.bottom_radius = 0.42; bm.height = 0.04
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.17, 0.57, 0.30); gm.emission_enabled = true
	gm.emission = Color(0.17, 0.64, 0.32); gm.emission_energy_multiplier = 0.93
	gm.roughness = 0.32
	bm.material = gm; brew.mesh = bm; brew.position = c + Vector3(-2.6, 0.78, 0.6)
	add_child(brew)
	add_child(_bubbles(c + Vector3(-2.6, 0.85, 0.6)))
	var glow := OmniLight3D.new(); glow.light_color = Color(0.43, 0.86, 0.57); glow.light_energy = 0.84; glow.omni_range = 4.1
	glow.position = c + Vector3(-2.6, 1.4, 0.6)
	add_child(glow)
	# Existing red lanterns warm the approach; the emerald cast stays near the cauldron.
	for k in [Vector3(3.6, 0, -1.6), Vector3(-3.8, 0, -2.4)]:
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.14, 2.6, 0.14); pm.material = Mats.dark_wood()
		post.mesh = pm; post.position = c + k + Vector3(0, 1.3, 0)
		add_child(post)
		add_child(HangingLantern.new().build(c + k + Vector3(0, 2.5, 0.3), 0.35, false))
	# folk who looked her in the eye
	var stone := Mats.stone()
	for st in [[Vector3(3.2, 0, 2.6), 0.9, 0.6], [Vector3(-4.6, 0, 3.4), 1.2, -0.4], [Vector3(5.4, 0, -3.4), 0.7, 2.0]]:
		statues.append(_statue(c + st[0], st[1], st[2], stone))
	# rocks round the rim, and pines either side of the way in (they hide it from the trail)
	for k in 5:                                                         # (round the back only: the front's open)
		var a := PI * 1.12 + k * PI * 0.19
		Kit.place(self, "rocks_c" if k % 2 else "rocks_a", c + Vector3(cos(a) * (R + 1.2), -0.3, sin(a) * (R + 1.2)), k * 1.3, 2.6, "box")
	var surface := PackedVector3Array()
	if terrain is Terrain:
		surface = terrain.visual_surface_vertices()
	for side in [-1.0, 1.0]:
		for k in 3:
			var p: Vector3 = PATH[0].lerp(PATH[1], k * 0.4)
			var at := Vector3(p.x + side * (PATH_W + 1.4 + k * 0.4), 0, p.z)
			at.y = terrain.ground_y(at.x, at.z) if terrain else p.y
			# The two trails meet here. A molded snow shelf is wider than its
			# *root*, so leave the clumps deeper in the approach and put the
			# same trimmed pines on the downhill side of the main corridor.
			var near_jade := terrain is Terrain and Terrain._near_jade_pass(at, 7.5)
			var pine := Kit.place(self, "pines" if near_jade else "pine_clump", at, k * 2.1 + side, 4.0 + k)
			if near_jade and pine != null:
				pine.transform = terrain._seat_jade_verge(pine.transform, Kit._bounds(pine), surface)
	return self


## A small unlabeled serpent plaque, not a signpost. It stays inside the existing facade.
func _hut_mark(hut: Node3D) -> void:
	var plaque := MeshInstance3D.new()
	var board := BoxMesh.new(); board.size = Vector3(0.56, 0.43, 0.07)
	board.material = Mats.dark_wood()
	plaque.mesh = board
	plaque.position = Vector3(0.0, 2.72, 2.01)
	hut.add_child(plaque)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.41, 0.55, 0.40)
	bronze.metallic = 0.33
	bronze.roughness = 0.61
	var curve := [Vector2(-0.13, -0.115), Vector2(-0.06, -0.10), Vector2(0.105, -0.066),
		Vector2(0.13, -0.012), Vector2(0.075, 0.027), Vector2(-0.07, 0.045),
		Vector2(-0.105, 0.093), Vector2(-0.045, 0.13), Vector2(0.042, 0.127)]
	for i in range(1, curve.size()):
		var p: Vector2 = curve[i - 1]
		var q: Vector2 = curve[i]
		var segment := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.019; rod.bottom_radius = 0.019; rod.height = p.distance_to(q) + 0.012
		rod.radial_segments = 6; rod.rings = 1; rod.material = bronze
		segment.mesh = rod
		var center := p.lerp(q, 0.5)
		segment.position = Vector3(center.x, center.y, 0.046)
		segment.rotation.z = Vector2.UP.angle_to(q - p) + PI
		plaque.add_child(segment)


## A stone figure, frozen mid-surprise: a body, a head, arms up.
func _statue(at: Vector3, size: float, turn: float, stone: Material) -> Node3D:
	var b := StaticBody3D.new(); b.position = at; b.rotation.y = turn
	var parts := [[CapsuleMesh.new(), Vector3(0, 0.55, 0), Vector3(0.32, 0.55, 0.32)], [SphereMesh.new(), Vector3(0, 1.25, 0.05), Vector3(0.24, 0.24, 0.24)],
		[CapsuleMesh.new(), Vector3(0.32, 1.15, 0), Vector3(0.08, 0.3, 0.08)], [CapsuleMesh.new(), Vector3(-0.32, 1.15, 0), Vector3(0.08, 0.3, 0.08)],
		[CylinderMesh.new(), Vector3(0, 0.08, 0), Vector3(0.5, 0.08, 0.5)]]
	for p in parts:
		var m: PrimitiveMesh = p[0]
		if m is CapsuleMesh:
			(m as CapsuleMesh).radius = 1.0; (m as CapsuleMesh).height = 4.0
		elif m is SphereMesh:
			(m as SphereMesh).radius = 1.0; (m as SphereMesh).height = 2.0
		elif m is CylinderMesh:
			(m as CylinderMesh).top_radius = 1.0; (m as CylinderMesh).bottom_radius = 1.0; (m as CylinderMesh).height = 2.0
		m.material = stone
		var mi := MeshInstance3D.new(); mi.mesh = m
		mi.position = (p[1] as Vector3) * size; mi.scale = (p[2] as Vector3) * size * Vector3(1, 0.5, 1) if m is CapsuleMesh else (p[2] as Vector3) * size
		b.add_child(mi)
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.35 * size; cap.height = 1.5 * size
	cs.shape = cap; cs.position.y = 0.75 * size
	b.add_child(cs)
	add_child(b)
	return b


func _bubbles(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at; p.amount = 14; p.lifetime = 1.6
	var q := SphereMesh.new(); q.radius = 0.06; q.height = 0.12
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.5, 1.0, 0.4, 0.8); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true; m.emission = Color(0.29, 0.73, 0.40); m.emission_energy_multiplier = 0.72
	q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP; p.spread = 15.0; p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.1; p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.4
	return p
