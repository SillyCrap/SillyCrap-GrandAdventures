extends Node3D
class_name MountainLevel
## Level 1, "The Goat Path": from the lantern town up to the summit, in five parts.
##   A  the town and a few easy steps
##   B  the high shelf: Stiffles bounces off Larry's back to get up, then a plate up there starts the lift for Larry
##   C  the ice wall under an overhang: only Stiffles' head-butt gets through
##   D  the wide gap: only Larry's fart-glide gets across; a plate on the far side slides out a bridge for Stiffles
##   E  the last climb to the summit flag
## Everything is built here from boxes and simple shapes, so it can be laid out (and tested) in code.

const SNOW := 0.25
const DEPTH := 7.0

var lift: Mover
var bridge: Mover
var ice: IceBlock
var shelf_plate: Plate
var bridge_plate: Plate
var summit: Summit
var campfires: Array[Campfire] = []

var rock_mat: StandardMaterial3D
var snow_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D

## Named heights and places (the tests use them too).
const SHELF_X := 58.0
const SHELF_TOP := 8.4
const LOW_TOP := 2.4
const ICE_X := 92.25
const GAP_FROM := 110.0
const GAP_TO := 123.0
const SUMMIT_X := 180.0
const SUMMIT_TOP := 13.0


func build() -> MountainLevel:
	_materials()
	# A: the town and some steps
	block(-14.0, 22.0, 0.0)
	block(22.0, 30.0, 1.2)
	block(30.0, 38.0, LOW_TOP)
	wall(-14.0, 30.0)
	# B: the high shelf
	block(38.0, SHELF_X, LOW_TOP)
	block(SHELF_X, GAP_FROM, SHELF_TOP)
	lift = Mover.new().build(Vector3(56.9, LOW_TOP - 0.25, 0), Vector3(2.2, 0.5, 3.0), Vector3(56.9, SHELF_TOP - 0.25, 0), true, Color(0.55, 0.38, 0.22))
	add_child(lift)
	shelf_plate = Plate.new().build(Vector3(63.0, SHELF_TOP, 0))
	shelf_plate.pressed.connect(lift.start)
	add_child(shelf_plate)
	# C: the ice wall, under an overhang
	rock(Vector3(88.0, 11.2, -DEPTH * 0.5), Vector3(97.0, 18.0, DEPTH * 0.5))
	ice = IceBlock.new().build(Vector3(ICE_X, SHELF_TOP + 1.4, 0), Vector3(1.5, 2.8, 4.0))
	add_child(ice)
	# D: the gap, and the bridge that slides out of the far side
	block(GAP_TO, 150.0, SHELF_TOP)
	var span := GAP_TO - GAP_FROM
	bridge = Mover.new().build(Vector3(GAP_TO + span * 0.5 + 0.2, SHELF_TOP - 0.2, 0), Vector3(span + 0.4, 0.4, 3.0),
		Vector3(GAP_FROM + span * 0.5, SHELF_TOP - 0.2, 0), false, Color(0.6, 0.42, 0.25))
	add_child(bridge)
	bridge_plate = Plate.new().build(Vector3(139.5, SHELF_TOP, 0))
	bridge_plate.pressed.connect(bridge.start)
	add_child(bridge_plate)
	# E: up to the top
	block(150.0, 160.0, 10.0)
	block(160.0, 168.0, 11.5)
	block(168.0, 192.0, SUMMIT_TOP)
	wall(192.0, SUMMIT_TOP + 30.0, true)
	summit = Summit.new().build(Vector3(SUMMIT_X, SUMMIT_TOP, 0))
	add_child(summit)

	for x in [3.0, 44.0, 66.0, 104.0, 145.0]:
		var top := ground_at(x)
		var c := Campfire.new().build(Vector3(x, top, -1.2))
		add_child(c)
		campfires.append(c)
	for p in [Vector2(12, 1.4), Vector2(26, 2.8), Vector2(34, 5.6), Vector2(48, 3.8), Vector2(54.5, 9.6),
			Vector2(72, 9.6), Vector2(84, 10.6), Vector2(100, 11.2), Vector2(116.5, 10.0), Vector2(145, 9.6),
			Vector2(164, 13.2), Vector2(175, 14.3)]:
		add_child(HoneyPot.new().build(Vector3(p.x, p.y, 0)))

	_town()
	_trees()
	_far_mountains()
	return self


## The height of the ground at [x] (its snowy top), for placing things.
func ground_at(x: float) -> float:
	if x < 22.0: return 0.0
	if x < 30.0: return 1.2
	if x < SHELF_X: return LOW_TOP
	if x < GAP_FROM: return SHELF_TOP
	if x < GAP_TO: return -20.0
	if x < 150.0: return SHELF_TOP
	if x < 160.0: return 10.0
	if x < 168.0: return 11.5
	return SUMMIT_TOP


func _materials() -> void:
	var noise := FastNoiseLite.new(); noise.frequency = 0.06
	noise.fractal_octaves = 3
	var ramp := Gradient.new()                                       # gentle: weathered stone, not camouflage
	ramp.set_color(0, Color(0.72, 0.7, 0.72)); ramp.set_color(1, Color(1.0, 0.98, 0.97))
	var tex := NoiseTexture2D.new(); tex.noise = noise; tex.width = 256; tex.height = 256; tex.seamless = true
	tex.color_ramp = ramp
	rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.58, 0.54, 0.56)
	rock_mat.albedo_texture = tex
	rock_mat.uv1_triplanar = true; rock_mat.uv1_scale = Vector3.ONE * 0.25
	rock_mat.roughness = 1.0
	snow_mat = StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.8, 0.84, 0.92)
	snow_mat.roughness = 0.95
	snow_mat.rim_enabled = true; snow_mat.rim = 0.15
	wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.42, 0.26, 0.16)
	wood_mat.roughness = 0.9


## Solid mountain from x0 to x1, its snowy top at [top].
func block(x0: float, x1: float, top: float) -> void:
	rock(Vector3(x0, -20.0, -DEPTH * 0.5), Vector3(x1, top - SNOW, DEPTH * 0.5))
	var cap := MeshInstance3D.new(); var m := BoxMesh.new()
	m.size = Vector3(x1 - x0 + 0.2, SNOW, DEPTH + 0.3); m.material = snow_mat
	cap.mesh = m; cap.position = Vector3((x0 + x1) * 0.5, top - SNOW * 0.5, 0)
	add_child(cap)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(x1 - x0, SNOW, DEPTH)
	cs.shape = b; sb.add_child(cs); sb.position = cap.position
	add_child(sb)


## A plain rock box from corner [a] to corner [b], solid.
func rock(a: Vector3, b: Vector3) -> void:
	var size := b - a
	var mi := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = size; m.material = rock_mat
	mi.mesh = m
	var sb := StaticBody3D.new()
	sb.position = (a + b) * 0.5
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size
	cs.shape = box
	sb.add_child(cs); sb.add_child(mi)
	add_child(sb)


## A wall at the end of the world (or the start of it).
func wall(x: float, height: float, right := false) -> void:
	var x0 := x if right else x - 4.0
	rock(Vector3(x0, -20.0, -DEPTH * 0.5), Vector3(x0 + 4.0, height, DEPTH * 0.5))


func _town() -> void:
	var roof_mat := StandardMaterial3D.new(); roof_mat.albedo_color = Color(0.55, 0.13, 0.1); roof_mat.roughness = 0.7
	var paper := StandardMaterial3D.new(); paper.albedo_color = Color(1.0, 0.85, 0.55)
	paper.emission_enabled = true; paper.emission = Color(1.0, 0.7, 0.35); paper.emission_energy_multiplier = 1.2
	var lantern_mat := StandardMaterial3D.new(); lantern_mat.albedo_color = Color(0.9, 0.1, 0.08)
	lantern_mat.emission_enabled = true; lantern_mat.emission = Color(1.0, 0.2, 0.1); lantern_mat.emission_energy_multiplier = 2.0
	for i in 4:
		var x := -9.0 + i * 7.5
		var house := Node3D.new(); house.position = Vector3(x, 0, -9.0)
		add_child(house)
		var body := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(4.6, 3.0, 3.5); bm.material = wood_mat
		body.mesh = bm; body.position.y = 1.6
		house.add_child(body)
		var window := MeshInstance3D.new(); var wm := BoxMesh.new(); wm.size = Vector3(1.4, 1.0, 0.05); wm.material = paper
		window.mesh = wm; window.position = Vector3(0, 1.8, 1.78)
		house.add_child(window)
		for tier in 2:                                           # two-tier roofs, snow on top
			var roof := MeshInstance3D.new(); var rm := PrismMesh.new()
			rm.size = Vector3(6.4 - tier * 1.6, 1.3, 4.4 - tier * 0.8); rm.material = roof_mat
			roof.mesh = rm; roof.position.y = 3.8 + tier * 1.2
			house.add_child(roof)
			var cap := MeshInstance3D.new(); var cm := PrismMesh.new()
			cm.size = Vector3(5.2 - tier * 1.6, 0.5, 4.5 - tier * 0.8); cm.material = snow_mat
			cap.mesh = cm; cap.position.y = 4.35 + tier * 1.2
			house.add_child(cap)
	var plaza := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(40, 0.5, 12); pm.material = snow_mat
	plaza.mesh = pm; plaza.position = Vector3(4, -0.25, -10.5)
	add_child(plaza)
	for i in 5:                                                   # lanterns on a string over the path
		var l := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.3; sm.height = 0.7; sm.material = lantern_mat
		l.mesh = sm; l.position = Vector3(-7.0 + i * 5.5, 4.2 + sin(i * 1.3) * 0.2, -3.0)
		add_child(l)
	for x in [-2.0, 12.0]:
		var lt := OmniLight3D.new(); lt.light_color = Color(1, 0.45, 0.25); lt.omni_range = 9; lt.light_energy = 1.3
		lt.position = Vector3(x, 4.0, -2.5)
		add_child(lt)


func _trees() -> void:
	var pine := StandardMaterial3D.new(); pine.albedo_color = Color(0.13, 0.32, 0.22); pine.roughness = 0.9
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var x := 20.0
	while x < 190.0:
		var top := ground_at(x)
		if top > -5.0 and absf(x - ICE_X) > 6.0:
			var t := Node3D.new(); t.position = Vector3(x, top, -rng.randf_range(2.4, 3.2))
			var h := rng.randf_range(2.5, 4.5)
			for k in 3:
				var c := MeshInstance3D.new(); var cm := CylinderMesh.new()
				cm.top_radius = 0.0; cm.bottom_radius = h * (0.38 - k * 0.08); cm.height = h * 0.5; cm.material = pine
				c.mesh = cm; c.position.y = h * (0.3 + k * 0.22)
				t.add_child(c)
				var s := MeshInstance3D.new(); var sm := CylinderMesh.new()
				sm.top_radius = 0.0; sm.bottom_radius = h * (0.2 - k * 0.04); sm.height = h * 0.22; sm.material = snow_mat
				s.mesh = sm; s.position.y = h * (0.44 + k * 0.22)
				t.add_child(s)
			add_child(t)
		x += rng.randf_range(5.0, 11.0)


func _far_mountains() -> void:
	var far_rock := StandardMaterial3D.new(); far_rock.albedo_color = Color(0.48, 0.5, 0.6); far_rock.roughness = 1.0
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 12:
		var h := rng.randf_range(45.0, 95.0)
		var r := h * rng.randf_range(0.55, 0.8)
		var at := Vector3(-60.0 + i * 28.0 + rng.randf_range(-8, 8), -22.0, -rng.randf_range(80.0, 140.0))
		_peak(at, h, r, far_rock)
	# The bear: a great dark peak with two round ears, watching from the back of the range.
	var bear := StandardMaterial3D.new(); bear.albedo_color = Color(0.32, 0.33, 0.4); bear.roughness = 1.0
	var at := Vector3(150.0, -22.0, -190.0)
	_peak(at, 150.0, 85.0, bear)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new(); var em := SphereMesh.new(); em.radius = 16.0; em.height = 30.0; em.material = bear
		ear.mesh = em; ear.position = at + Vector3(side * 26.0, 128.0, 0)
		add_child(ear)
	var valley := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(900, 400); pm.material = snow_mat
	valley.mesh = pm; valley.position = Vector3(90, -20.5, -120)
	add_child(valley)


func _peak(at: Vector3, h: float, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.0; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 7; cm.material = mat
	m.mesh = cm; m.position = at + Vector3(0, h * 0.5, 0)
	add_child(m)
	var cap := MeshInstance3D.new(); var sm := CylinderMesh.new()
	sm.top_radius = 0.0; sm.bottom_radius = r * 0.36; sm.height = h * 0.36; sm.radial_segments = 7; sm.material = snow_mat
	cap.mesh = sm; cap.position = at + Vector3(0, h * 0.82 + 0.3, 0)
	add_child(cap)
