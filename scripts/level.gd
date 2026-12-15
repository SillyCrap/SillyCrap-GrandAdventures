extends Node3D
class_name MountainLevel
## Level 1, "The Goat Path", a 3D climb heading north (towards -Z) up the mountain:
##   A  the lantern town: a snowy plaza ringed by houses, then broad steps up to a terrace
##   B  the high shelf: a sheer cliff to a walled plateau. Stiffles bounces off Larry's back to get up;
##      a plate up there starts the lift for Larry
##   C  the ice canyon: a narrow gorge sealed by a wall of ice under a rock arch. Only Stiffles' head-butt
##   D  the chasm: too wide to jump. Larry's fart-glide crosses it; a plate on the far side slides out a bridge
##   E  the last climb to the summit flag
## Rock walls hem every part in, so each puzzle has to be solved together. Built from boxes in code
## (and tested in code, see tests/run_tests.gd).

const SNOW := 0.3

var lift: Mover
var bridge: Mover
var ice: IceBlock
var shelf_plate: Plate
var bridge_plate: Plate
var summit: Summit
var boulder: Boulder
var houses: Array[Node3D] = []
var snow_ground: SnowGround
## The fallen log's gap: Larry scooting (0.62 m) fits under, nobody standing does.
const LOG_GAP := 0.8
var campfires: Array[Campfire] = []

var rock_mat: StandardMaterial3D
var snow_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D

## Named places (the tests use them too). Z runs north, negative.
const START := Vector3(0, 0, 6)
const TERRACE_TOP := 2.4
const CLIFF_Z := -44.0
const SHELF_TOP := 8.4
const CANYON_Z0 := -78.0           # the canyon runs from here...
const ICE_Z := -88.0
const CANYON_Z1 := -98.0           # ...to here
const CHASM_Z0 := -112.0           # the chasm's near edge
const CHASM_Z1 := -125.0           # and far edge
const SUMMIT := Vector3(0, 13.0, -178.0)
const WALL_TOP := 32.0


func build() -> MountainLevel:
	_materials()
	snow_ground = SnowGround.new()
	add_child(snow_ground)
	# A: the town plaza and the steps up
	ground(Vector3(-18, 0, -14), Vector3(18, 0, 16))
	ground(Vector3(-10, 0.8, -20), Vector3(10, 0.8, -14))
	ground(Vector3(-10, 1.6, -26), Vector3(10, 1.6, -20))
	ground(Vector3(-14, TERRACE_TOP, CLIFF_Z), Vector3(14, TERRACE_TOP, -26))
	rock(Vector3(-22, -20, -14), Vector3(-18, 10, 16)); rock(Vector3(18, -20, -14), Vector3(22, 10, 16))   # town walls
	rock(Vector3(-22, -20, 16), Vector3(22, 10, 20))
	rock(Vector3(-18, -20, -26), Vector3(-10, 6, -14)); rock(Vector3(10, -20, -26), Vector3(18, 6, -14))     # beside the steps
	side_walls(-18.0, 18.0, CLIFF_Z, -26.0, 14.0)
	# B: the cliff and the walled plateau
	ground(Vector3(-14, SHELF_TOP, CANYON_Z0), Vector3(14, SHELF_TOP, CLIFF_Z))
	side_walls(-18.0, 18.0, CANYON_Z0, CLIFF_Z, 14.0)
	lift = Mover.new().build(Vector3(-8.0, TERRACE_TOP - 0.25, CLIFF_Z + 1.6), Vector3(3.0, 0.5, 3.0),
		Vector3(-8.0, SHELF_TOP - 0.25, CLIFF_Z + 1.6), true, Color(0.55, 0.38, 0.22))
	add_child(lift)
	shelf_plate = Plate.new().build(Vector3(4.0, SHELF_TOP, CLIFF_Z - 8.0))
	shelf_plate.pressed.connect(lift.start)
	add_child(shelf_plate)
	# C: the ice canyon (6 m wide) with a rock arch over the ice
	ground(Vector3(-3, SHELF_TOP, CANYON_Z1), Vector3(3, SHELF_TOP, CANYON_Z0))
	rock(Vector3(-18, -20, CANYON_Z1), Vector3(-3, WALL_TOP, CANYON_Z0))
	rock(Vector3(3, -20, CANYON_Z1), Vector3(18, WALL_TOP, CANYON_Z0))
	rock(Vector3(-3, SHELF_TOP + 2.8, ICE_Z - 1.0), Vector3(3, WALL_TOP, ICE_Z + 1.0))
	ice = IceBlock.new().build(Vector3(0, SHELF_TOP + 1.4, ICE_Z), Vector3(6.0, 2.8, 1.4))
	add_child(ice)
	# D: past the canyon, out onto a ledge, the chasm, the far side
	ground(Vector3(-12, SHELF_TOP, CHASM_Z0), Vector3(12, SHELF_TOP, CANYON_Z1))
	side_walls(-16.0, 16.0, CHASM_Z0, CANYON_Z1, 12.0)
	side_walls(-16.0, 16.0, CHASM_Z1, CHASM_Z0, 12.0)             # the chasm's sides
	ground(Vector3(-12, SHELF_TOP, -150), Vector3(12, SHELF_TOP, CHASM_Z1))
	side_walls(-16.0, 16.0, -150.0, CHASM_Z1, 12.0)
	var span := CHASM_Z0 - CHASM_Z1
	bridge = Mover.new().build(Vector3(0, SHELF_TOP - 0.2, CHASM_Z1 - span * 0.5 - 0.2), Vector3(4.0, 0.4, span + 0.4),
		Vector3(0, SHELF_TOP - 0.2, (CHASM_Z0 + CHASM_Z1) * 0.5), false, Color(0.6, 0.42, 0.25))
	add_child(bridge)
	bridge_plate = Plate.new().build(Vector3(7.0, SHELF_TOP, -144.0))
	bridge_plate.pressed.connect(bridge.start)
	add_child(bridge_plate)
	# E: up to the top
	ground(Vector3(-12, 10.0, -158), Vector3(12, 10.0, -150))
	ground(Vector3(-12, 11.5, -166), Vector3(12, 11.5, -158))
	ground(Vector3(-12, SUMMIT.y, -190), Vector3(12, SUMMIT.y, -166))
	side_walls(-16.0, 16.0, -190.0, -150.0, 12.0)
	rock(Vector3(-16, -20, -194), Vector3(16, WALL_TOP, -190))
	summit = Summit.new().build(SUMMIT)
	add_child(summit)

	for at in [Vector3(4, 0, 2), Vector3(6, TERRACE_TOP, -36), Vector3(8, SHELF_TOP, -60),
			Vector3(6, SHELF_TOP, -104), Vector3(-6, SHELF_TOP, -140)]:
		var c := Campfire.new().build(at)
		add_child(c)
		campfires.append(c)
	for p in [Vector3(-10, 1.2, 8), Vector3(12, 1.2, -6), Vector3(0, 2.4, -22), Vector3(-11, 3.8, -32),
			Vector3(-3, SHELF_TOP - 2.0, CLIFF_Z + 1.0), Vector3(-4, 9.6, -66), Vector3(10, 9.6, -56),
			Vector3(0, 10.6, -94), Vector3(9, 9.6, -108), Vector3(0, 10.2, (CHASM_Z0 + CHASM_Z1) * 0.5),
			Vector3(-9, 9.6, -132), Vector3(0, 11.0, -155), Vector3(-8, 14.3, -184)]:
		add_child(HoneyPot.new().build(p))

	_town()
	_trees()
	_details()
	_pockets()
	_far_mountains()
	return self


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


## Snowy ground: solid rock from deep down up to [a].y, over the rectangle a.xz .. b.xz.
func ground(a: Vector3, b: Vector3) -> void:
	var top := a.y
	rock(Vector3(a.x, -20.0, a.z), Vector3(b.x, top - SNOW, b.z))
	var size := Vector3(b.x - a.x, SNOW, b.z - a.z)
	var cap := MeshInstance3D.new(); var m := BoxMesh.new()
	m.size = size + Vector3(0.2, -0.04, 0.2); m.material = snow_mat      # the sides (the top is the powder below)
	cap.mesh = m
	cap.position.y = -0.02
	var sb := StaticBody3D.new()
	sb.position = Vector3((a.x + b.x) * 0.5, top - SNOW * 0.5, (a.z + b.z) * 0.5)
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size
	cs.shape = box
	sb.add_child(cs); sb.add_child(cap)
	add_child(sb)
	add_child(snow_ground.surface(Vector3(a.x, top, a.z), Vector3(b.x, top, b.z)))   # powder you sink into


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


## Tall rock on both sides of a stretch: from x_left to -inner and from inner to x_right, z0 to z1.
func side_walls(x_left: float, x_right: float, z0: float, z1: float, inner: float) -> void:
	rock(Vector3(x_left, -20, z0), Vector3(-inner, WALL_TOP, z1))
	rock(Vector3(inner, -20, z0), Vector3(x_right, WALL_TOP, z1))


func _town() -> void:
	var roof_mat := StandardMaterial3D.new(); roof_mat.albedo_color = Color(0.55, 0.13, 0.1); roof_mat.roughness = 0.7
	var paper := StandardMaterial3D.new(); paper.albedo_color = Color(1.0, 0.85, 0.55)
	paper.emission_enabled = true; paper.emission = Color(1.0, 0.7, 0.35); paper.emission_energy_multiplier = 1.2
	var lantern_mat := StandardMaterial3D.new(); lantern_mat.albedo_color = Color(0.9, 0.1, 0.08)
	lantern_mat.emission_enabled = true; lantern_mat.emission = Color(1.0, 0.2, 0.1); lantern_mat.emission_energy_multiplier = 2.0
	# houses round the plaza: [position, which way the front faces (yaw)]
	for h in [[Vector3(-14, 0, 10), PI * 0.5], [Vector3(-14, 0, 1), PI * 0.5], [Vector3(-14, 0, -8), PI * 0.5],
			[Vector3(14, 0, 10), -PI * 0.5], [Vector3(14, 0, 1), -PI * 0.5], [Vector3(14, 0, -8), -PI * 0.5],
			[Vector3(-6, 0, 13), PI], [Vector3(6, 0, 13), PI]]:
		_house(h[0], h[1], roof_mat, paper)
	for i in 6:                                                   # lanterns strung along the plaza
		for side in [-1.0, 1.0]:
			var l := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.3; sm.height = 0.7; sm.material = lantern_mat
			l.mesh = sm; l.position = Vector3(side * (4.0 + (i % 2) * 1.5), 4.2 + sin(i * 1.3) * 0.2, 11.0 - i * 4.0)
			add_child(l)
	for at in [Vector3(0, 4.0, 6), Vector3(0, 4.0, -6)]:
		var lt := OmniLight3D.new(); lt.light_color = Color(1, 0.45, 0.25); lt.omni_range = 12; lt.light_energy = 1.3
		lt.position = at
		add_child(lt)
	var gate := Node3D.new(); gate.position = Vector3(0, 0, -12.5)   # a red gate at the foot of the steps
	add_child(gate)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.3; pm.bottom_radius = 0.35; pm.height = 6.0
		pm.material = roof_mat; post.mesh = pm; post.position = Vector3(side * 4.5, 3.0, 0)
		gate.add_child(post)
	var beam := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(11.5, 0.6, 0.8); bm.material = roof_mat
	beam.mesh = bm; beam.position.y = 6.0
	gate.add_child(beam)
	var beam2 := MeshInstance3D.new(); var bm2 := BoxMesh.new(); bm2.size = Vector3(10.0, 0.35, 0.5); bm2.material = wood_mat
	beam2.mesh = bm2; beam2.position.y = 5.0
	gate.add_child(beam2)


func _house(at: Vector3, yaw: float, roof_mat: Material, paper: Material) -> void:
	var house := Node3D.new(); house.position = at; house.rotation.y = yaw
	add_child(house)
	houses.append(house)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(6, 3.0, 4.5)
	cs.shape = box; cs.position.y = 1.5
	body.add_child(cs)
	house.add_child(body)
	var mesh := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(6, 3.0, 4.5); bm.material = wood_mat
	mesh.mesh = bm; mesh.position.y = 1.5
	house.add_child(mesh)
	for wx in [-1.6, 1.6]:
		var window := MeshInstance3D.new(); var wm := BoxMesh.new(); wm.size = Vector3(1.2, 0.9, 0.05); wm.material = paper
		window.mesh = wm; window.position = Vector3(wx, 1.8, 2.28)
		house.add_child(window)
	var door := MeshInstance3D.new(); var dm := BoxMesh.new(); dm.size = Vector3(1.0, 2.0, 0.05)
	var dmat := StandardMaterial3D.new(); dmat.albedo_color = Color(0.25, 0.14, 0.08); dm.material = dmat
	door.mesh = dm; door.position = Vector3(0, 1.0, 2.28)
	house.add_child(door)
	for tier in 2:                                           # two-tier roofs, snow on top
		var roof := MeshInstance3D.new(); var rm := PrismMesh.new()
		rm.size = Vector3(7.4 - tier * 1.8, 1.3, 5.6 - tier * 1.0); rm.material = roof_mat
		roof.mesh = rm; roof.position.y = 3.65 + tier * 1.2
		house.add_child(roof)
		var cap := MeshInstance3D.new(); var cm := PrismMesh.new()
		cm.size = Vector3(6.2 - tier * 1.8, 0.5, 5.7 - tier * 1.0); cm.material = snow_mat
		cap.mesh = cm; cap.position.y = 4.2 + tier * 1.2
		house.add_child(cap)


func _trees() -> void:
	var pine := StandardMaterial3D.new(); pine.albedo_color = Color(0.13, 0.32, 0.22); pine.roughness = 0.9
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var spots := []
	for z in range(-30, -190, -8):                              # along both sides of the path
		if (z < CANYON_Z0 + 3 and z > CANYON_Z1 - 3) or (z < CHASM_Z0 + 2 and z > CHASM_Z1 - 2):
			continue
		for side in [-1.0, 1.0]:
			var inner := 14.0 if z > CANYON_Z0 else 12.0
			var at := Vector3(side * rng.randf_range(inner - 3.2, inner - 1.5), _top_at(z), z + rng.randf_range(-2, 2))
			if z < -54 and z > CANYON_Z0 - 2:
				continue                                         # keep clear of the corner pockets and their ways in
			spots.append(at)
	for at in [Vector3(-16, 0, -11), Vector3(16, 0, -11), Vector3(-16.5, 0, 15), Vector3(16.5, 0, 15)]:   # the plaza corners
		spots.append(at)
	for at in spots:
		add_child(PineTree.new().build(at, rng.randf_range(3.0, 5.5), pine, snow_mat))


## The little things: rock outcrops on the walls, drifts at their feet, icicles, fences, prayer flags.
func _details() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var ice_mat := StandardMaterial3D.new(); ice_mat.albedo_color = Color(0.75, 0.9, 1.0, 0.8)
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ice_mat.roughness = 0.1; ice_mat.metallic_specular = 0.9
	# rocks stuck out of the walls, so they're not flat boxes, and drifts piled at their feet
	var stretches := [[-26.0, CLIFF_Z, 14.0, TERRACE_TOP], [CLIFF_Z, CANYON_Z0, 14.0, SHELF_TOP],
		[CANYON_Z1, CHASM_Z0, 12.0, SHELF_TOP], [CHASM_Z1, -150.0, 12.0, SHELF_TOP], [-150.0, -190.0, 12.0, SUMMIT.y]]
	var k := 0
	for st in stretches:
		var z: float = st[0]
		while z > st[1]:
			for side in [-1.0, 1.0]:
				var size := rng.randf_range(1.6, 3.6)
				var x: float = side * (st[2] + size * 0.15)
				Decor.rock(self, Vector3(x, st[3] + rng.randf_range(-0.6, 3.0), z), size, rock_mat, snow_mat, k, false)
				if rng.randf() < 0.6:
					Decor.drift(self, Vector3(side * (st[2] - 0.7), st[3] - 0.1, z + rng.randf_range(-1, 1)), rng.randf_range(2.5, 5.0), snow_mat)
				k += 1
			z -= rng.randf_range(4.0, 7.0)
	for x in range(-12, 13, 4):                                    # the cliff face
		Decor.rock(self, Vector3(x + rng.randf_range(-1, 1), rng.randf_range(3.0, 7.0), CLIFF_Z + 0.4), rng.randf_range(1.5, 2.8), rock_mat, snow_mat, k, false)
		k += 1
	# loose rocks about the plateau and the far side (solid: walk round or jump them)
	for p in [Vector3(-6, SHELF_TOP, -52), Vector3(9, SHELF_TOP, -64), Vector3(-9, SHELF_TOP, -108), Vector3(8, SHELF_TOP, -146),
			Vector3(-7, SUMMIT.y, -172), Vector3(10, 0, 6), Vector3(-10, TERRACE_TOP, -38)]:
		Decor.rock(self, p, rng.randf_range(1.0, 1.6), rock_mat, snow_mat, k)
		k += 1
	# icicles: under the arch over the ice, and along the house roofs
	Decor.icicles(self, Vector3(-3, SHELF_TOP + 2.8, ICE_Z + 1.0), Vector3(3, SHELF_TOP + 2.8, ICE_Z + 1.0), ice_mat, rng)
	for h in houses:
		var a: Vector3 = h.transform * Vector3(-3.6, 3.05, 2.75)
		var b: Vector3 = h.transform * Vector3(3.6, 3.05, 2.75)
		Decor.icicles(self, a, b, ice_mat, rng)
	# fences along the chasm's lip (the middle left open for the bridge and the glide)
	Decor.fence(self, Vector3(-11.5, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(-3.0, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(3.0, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(11.5, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(-13.5, TERRACE_TOP, -27.0), Vector3(-10.5, TERRACE_TOP, -27.0), wood_mat)
	Decor.fence(self, Vector3(10.5, TERRACE_TOP, -27.0), Vector3(13.5, TERRACE_TOP, -27.0), wood_mat)
	# prayer flags: over the plaza, across the canyon, at the top
	Decor.flags(self, Vector3(-13, 6.5, 0), Vector3(13, 6.5, 0))
	Decor.flags(self, Vector3(-13, 6.5, -8), Vector3(13, 6.5, 4))
	Decor.flags(self, Vector3(-3, SHELF_TOP + 9, CANYON_Z0 - 2), Vector3(3, SHELF_TOP + 9, CANYON_Z0 - 6))
	Decor.flags(self, Vector3(-10, SUMMIT.y + 5, -182), Vector3(10, SUMMIT.y + 5, -186))


## Two pockets in the plateau's back corners, each with a treat: one sealed by a cracked boulder
## (Stiffles' charge), one only reachable under a fallen log (Larry's scoot).
func _pockets() -> void:
	var y := SHELF_TOP
	# east: walls round x 8..14, z -78..-70, the way in blocked by a boulder
	rock(Vector3(7.5, y - 0.5, CANYON_Z0), Vector3(8.5, y + 5.0, -70.5))
	rock(Vector3(8.5, y - 0.5, -71.0), Vector3(9.6, y + 5.0, -70.0))
	rock(Vector3(12.6, y - 0.5, -71.0), Vector3(14.0, y + 5.0, -70.0))
	boulder = Boulder.new().build(Vector3(11.1, y, -70.5), 2.7, rock_mat, snow_mat, 2)
	add_child(boulder)
	add_child(HoneyPot.new().build(Vector3(11, y + 1.0, -75)))
	# west: the same, but the way in is under a fallen log, low to the ground
	rock(Vector3(-8.5, y - 0.5, CANYON_Z0), Vector3(-7.5, y + 5.0, -70.5))
	rock(Vector3(-9.6, y - 0.5, -71.0), Vector3(-8.5, y + 5.0, -70.0))
	rock(Vector3(-14.0, y - 0.5, -71.0), Vector3(-12.6, y + 5.0, -70.0))
	rock(Vector3(-12.6, y + LOG_GAP + 0.6, -71.0), Vector3(-9.6, y + 5.0, -70.0))   # rock over the log
	var log_ := StaticBody3D.new()
	log_.position = Vector3(-11.1, y + LOG_GAP + 0.3, -70.5)
	var lm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.3; cm.bottom_radius = 0.32; cm.height = 3.4
	cm.material = wood_mat; lm.mesh = cm; lm.rotation.z = PI * 0.5
	log_.add_child(lm)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(3.4, 0.6, 0.8); cs.shape = bs
	log_.add_child(cs)
	add_child(log_)
	Decor.drift(self, Vector3(-11.1, y + LOG_GAP + 0.65, -70.5), 3.2, snow_mat)
	add_child(HoneyPot.new().build(Vector3(-11, y + 0.6, -75)))


func _top_at(z: float) -> float:
	if z > -26: return 0.0
	if z > CLIFF_Z: return TERRACE_TOP
	if z > -150: return SHELF_TOP
	if z > -158: return 10.0
	if z > -166: return 11.5
	return SUMMIT.y


func _far_mountains() -> void:
	var far_rock := StandardMaterial3D.new(); far_rock.albedo_color = Color(0.48, 0.5, 0.6); far_rock.roughness = 1.0
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 16:                                                   # a ring of peaks all round
		var a := TAU * i / 16.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(170.0, 230.0)
		var h := rng.randf_range(50.0, 110.0)
		_peak(Vector3(sin(a) * r, -22.0, -90.0 + cos(a) * r), h, h * rng.randf_range(0.55, 0.8), far_rock)
	# The bear: a great dark peak with two round ears, watching from beyond the summit.
	var bear := StandardMaterial3D.new(); bear.albedo_color = Color(0.32, 0.33, 0.4); bear.roughness = 1.0
	var at := Vector3(20.0, -22.0, -330.0)
	_peak(at, 170.0, 95.0, bear)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new(); var em := SphereMesh.new(); em.radius = 18.0; em.height = 34.0; em.material = bear
		ear.mesh = em; ear.position = at + Vector3(side * 30.0, 146.0, 0)
		add_child(ear)
	var valley := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(900, 900); pm.material = snow_mat
	valley.mesh = pm; valley.position = Vector3(0, -20.5, -100)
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
