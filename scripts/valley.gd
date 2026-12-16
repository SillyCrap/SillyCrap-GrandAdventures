extends Terraces
class_name Valley
## The other side of the mountain: Jade Valley. A road leaves the town plaza westward and winds through a
## pass in the hills into a hidden valley ringed by peaks: a walled city (a paifang gate, houses, pagodas,
## market stalls, lanterns, washing lines, sky lanterns), and beyond it a dark pine forest, and at the foot of
## the far mountainside the mouth of the bee cave. Inside (a cavern of its own): honey running down the
## walls into a golden lake, glowing mushrooms, and the great upside-down turtle with the Queen Bee's nest
## on its belly.

# The way down isn't built, it's the land: a trail winding down the pass from the plaza, and the valley
# floor, both shaped into the terrain (see shape()). Trail points: (x, z, height).
const Y := -16.0
const TRAIL := [Vector3(-17.0, -5.0, 0.0), Vector3(-30.0, -6.0, -1.5), Vector3(-42.0, -3.5, -3.5), Vector3(-53.0, -8.0, -6.0),
	Vector3(-61.0, -18.0, -8.8), Vector3(-66.0, -30.0, -11.8), Vector3(-73.0, -40.0, -14.4), Vector3(-86.0, -44.0, -16.0),
	Vector3(-97.0, -44.0, -16.0)]
const TRAIL_W := 3.6                 # half its width
const CAMP := Vector3(-44.0, -4.6, -13.5)  # a flat clearing off the trail, where somebody's camped (x, y, z)
const CAMP_R := 5.0
const FLOOR := [-148.0, -136.0, -92.0, -36.0, Y]
const BANK := 14.0                   # how far the valley floor's edges ease up into the hills
const CITY := Rect2(-146.0, -92.0, 52.0, 54.0)       # (x, z, w, d) the walled city
const MOUTH := Vector3(-120.0, Y, -134.5)          # the bee cave's mouth
const CAVE := Vector3(-120.0, -220.0, -60.0)         # the cavern (its own space, deep under everything)
const CAVE_R := 30.0

var gate: Node3D
var houses: Array = []
var turtle: Node3D
var nest := Vector3.ZERO             # where the Queen Bee sits, on the turtle
var cave_entry := Vector3.ZERO
var mouth_area: Area3D
var exit_area: Area3D
var visits := 0                      # (tests)


## The terrain's height at (x, z) with the trail and the valley floor shaped in.
static func shape(x: float, z: float, h: float) -> float:
	# the valley floor: flat at Y, its edges easing up into the hills
	var dx := maxf(maxf(FLOOR[0] - x, x - FLOOR[2]), 0.0); var dz := maxf(maxf(FLOOR[1] - z, z - FLOOR[3]), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d < BANK and h > Y:
		h = lerpf(Y, h, smoothstep(0.0, BANK, d) * smoothstep(0.0, BANK, d))
	# the trail: its own height down the middle, the land easing back up either side
	var best := INF; var ty := 0.0
	var p := Vector2(x, z)
	for i in TRAIL.size() - 1:
		var a := Vector2(TRAIL[i].x, TRAIL[i].y); var b := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var dd := p.distance_to(a.lerp(b, t))
		if dd < best:
			best = dd; ty = lerpf(TRAIL[i].z, TRAIL[i + 1].z, t)
	if best < TRAIL_W * 3.0:
		var k := 1.0 - smoothstep(TRAIL_W, TRAIL_W * 3.0, best)
		h = lerpf(h, ty, k)
	var cd := p.distance_to(Vector2(CAMP.x, CAMP.z))                 # the campsite's clearing
	if cd < CAMP_R * 1.8:
		h = lerpf(h, CAMP.y, 1.0 - smoothstep(CAMP_R, CAMP_R * 1.8, cd))
	return h


## Inside the trail or the valley (no trees in the way).
static func clear(x: float, z: float) -> bool:
	if x > FLOOR[0] - 2.0 and x < FLOOR[2] + 2.0 and z > FLOOR[1] - 2.0 and z < FLOOR[3] + 2.0:
		return true
	var p := Vector2(x, z)
	if p.distance_to(Vector2(CAMP.x, CAMP.z)) < CAMP_R + 1.0:
		return true
	for i in TRAIL.size() - 1:
		var a := Vector2(TRAIL[i].x, TRAIL[i].y); var b := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < TRAIL_W * 1.6:
			return true
	return false


## How far down you can go here before you've fallen off the world (the valley's lower than the town;
## the bee cave's far below everything).
static func fall_limit(at: Vector3) -> float:
	if at.y < -150.0:
		return CAVE.y - 10.0
	if at.x < -20.0 and at.z > -150.0 and at.z < 10.0:
		return Y - 12.0
	return -14.0


func build(level) -> Terraces:
	name = "Valley"
	_trail_dressing(level.terrain)
	_city()
	_forest(level.terrain)
	_mouth()
	_cavern()
	return self


## Along the trail down: lantern posts at the bends, a few rocks and pines from the kit, a signpost.
func _trail_dressing(terrain) -> void:
	for i in range(1, TRAIL.size() - 1, 2):
		var p: Vector3 = TRAIL[i]
		_lantern(Vector3(p.x + TRAIL_W + 0.6, terrain.ground_y(p.x + TRAIL_W + 0.6, p.y), p.y))
	for i in range(2, TRAIL.size() - 1, 2):
		var p: Vector3 = TRAIL[i]
		Kit.place(self, "rocks_c", Vector3(p.x - TRAIL_W - 2.0, terrain.ground_y(p.x - TRAIL_W - 2.0, p.y) - 0.3, p.y), i * 0.9, 3.0, "box")
	var sign := Label3D.new(); sign.text = "JADE VALLEY  ->"; sign.font_size = 48; sign.pixel_size = 0.007
	sign.modulate = Color(0.75, 1.0, 0.8); sign.outline_size = 10
	sign.position = Vector3(-21.0, 2.6, -9.5); sign.rotation.y = PI * 0.5
	add_child(sign)


# ------------------------------------------------------------------ the city

func _city() -> void:
	var stone := Mats.stone()
	var x0 := CITY.position.x; var z0 := CITY.position.y; var x1 := CITY.end.x; var z1 := CITY.end.y
	# the walls, with a gate on the east (towards the road) and one on the north (towards the forest)
	var walls := [[Vector3(x0, Y, z0), Vector3(x1, Y, z0), Vector2(-122.0, -116.0)], [Vector3(x0, Y, z1), Vector3(x1, Y, z1), Vector2(999, 999)],
		[Vector3(x0, Y, z0), Vector3(x0, Y, z1), Vector2(999, 999)], [Vector3(x1, Y, z0), Vector3(x1, Y, z1), Vector2(-46.0, -40.0)]]
	for w in walls:
		_wall(w[0], w[1], w[2], stone)
	gate = Architecture.paifang(7.0, 6.0)
	gate.position = Vector3(x1 + 0.3, Y, -43.0); gate.rotation.y = PI * 0.5
	add_child(gate)
	var north_gate := Architecture.paifang(6.0, 5.0)
	north_gate.position = Vector3(-119.0, Y, z0 - 0.3)
	add_child(north_gate)
	# houses in rows either side of a main street (east-west, z -64) and a cross street (x -119)
	var rng := RandomNumberGenerator.new(); rng.seed = 808
	for row in [[-82.0, PI], [-74.0, 0.0], [-55.0, PI], [-47.0, 0.0]]:
		var x := x0 + 6.0
		while x < x1 - 6.0:
			if absf(x - -119.0) > 6.5:
				var h := Architecture.house(rng.randf_range(4.2, 5.6), 4.0, 2 if rng.randf() < 0.45 else 1, ["grey", "red", "green"][rng.randi() % 3])
				h.position = Vector3(x, Y, row[0]); h.rotation.y = row[1]
				add_child(h)
				houses.append(h)
			x += rng.randf_range(8.0, 9.5)
	for p in [[Vector3(-138.0, Y, -64.0), 5], [Vector3(-100.0, Y, -64.0), 4]]:   # two tall pagodas
		var pg := Architecture.pagoda(4.5, p[1])
		pg.position = p[0]
		add_child(pg)
	# the market down the cross street: stalls with awnings and produce
	for z in [-70.0, -66.0, -60.0]:
		for side in [-1.0, 1.0]:
			_stall(Vector3(-119.0 + side * 3.4, Y, z), side)
	# lanterns along the streets, washing between the houses, sky lanterns going up
	for x in range(-140, -95, 7):
		_lantern(Vector3(float(x), Y, -60.5))
		_lantern(Vector3(float(x), Y, -68.0))
	for z in range(-88, -40, 8):
		_lantern(Vector3(-123.0, Y, float(z)))
	for k in 4:
		var x := x0 + 10.0 + k * 11.0
		add_child(Laundry.new().build(Vector3(x, Y + 3.6, -79.5), Vector3(x, Y + 3.6, -76.5), 3))
		add_child(Laundry.new().build(Vector3(x + 4.0, Y + 3.6, -52.5), Vector3(x + 4.0, Y + 3.6, -49.5), 3))
	add_child(SkyLanterns.new().build(Vector3(-119.0, Y, -64.0)))
	var sign := Label3D.new(); sign.text = "JADE VALLEY"; sign.font_size = 72; sign.pixel_size = 0.01
	sign.modulate = Color(0.75, 1.0, 0.8); sign.outline_size = 14; sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = gate.position + Vector3(0.5, 7.2, 0)
	add_child(sign)


## A city wall from [a] to [b] with a gap where the coordinate along it falls in [gap] (x or z).
func _wall(a: Vector3, b: Vector3, gap: Vector2, stone: Material) -> void:
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var lo := minf(a.x, b.x) if along_x else minf(a.z, b.z)
	var hi := maxf(a.x, b.x) if along_x else maxf(a.z, b.z)
	var parts := [[lo, gap.x], [gap.y, hi]] if gap.x < 900 else [[lo, hi]]
	for p in parts:
		var l: float = p[1] - p[0]
		if l < 0.5:
			continue
		var mid: float = (p[0] + p[1]) * 0.5
		var w := StaticBody3D.new()
		w.position = Vector3(mid, a.y + 1.4, a.z) if along_x else Vector3(a.x, a.y + 1.4, mid)
		var size := Vector3(l, 2.8, 0.8) if along_x else Vector3(0.8, 2.8, l)
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; bm.material = stone
		m.mesh = bm; w.add_child(m)
		var cap := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = size * Vector3(1, 0, 1) + Vector3(0.3 if not along_x else 0.0, 0.25, 0.3 if along_x else 0.0)
		cm.material = Mats.roof("grey"); cap.mesh = cm; cap.position.y = 1.5; w.add_child(cap)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; w.add_child(cs)
		add_child(w)


func _stall(at: Vector3, side: float) -> void:
	var s := StaticBody3D.new(); s.position = at; s.rotation.y = -side * PI * 0.5
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	var counter := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(2.4, 0.9, 1.0); cm.material = wood
	counter.mesh = cm; counter.position.y = 0.45; s.add_child(counter)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = cm.size; cs.shape = bs; cs.position.y = 0.45; s.add_child(cs)
	for px in [-1.1, 1.1]:
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.1, 2.3, 0.1); pm.material = dark
		post.mesh = pm; post.position = Vector3(px, 1.15, 0.45); s.add_child(post)
	var awn := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(2.7, 0.06, 1.6)
	var amat := StandardMaterial3D.new(); amat.albedo_color = [Color(0.8, 0.2, 0.15), Color(0.25, 0.55, 0.35), Color(0.9, 0.7, 0.2)][randi() % 3]
	am.material = amat; awn.mesh = am; awn.position = Vector3(0, 2.3, 0.1); awn.rotation.x = 0.18; s.add_child(awn)
	for k in 6:                                                          # produce
		var f := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.24
		var fm := StandardMaterial3D.new(); fm.albedo_color = [Color(0.85, 0.2, 0.15), Color(0.95, 0.6, 0.1), Color(0.4, 0.7, 0.2)][k % 3]
		sm.material = fm; f.mesh = sm; f.position = Vector3(-0.8 + k * 0.32, 1.0, randf_range(-0.2, 0.2)); s.add_child(f)
	add_child(s)


func _lantern(p: Vector3) -> void:
	var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.16, 2.8, 0.16)
	pm.material = Mats.dark_wood(); post.mesh = pm; post.position = p + Vector3(0, 1.4, 0)
	add_child(post)
	var arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.7, 0.1, 0.1)
	am.material = Mats.dark_wood(); arm.mesh = am; arm.position = p + Vector3(0.3, 2.75, 0)
	add_child(arm)
	add_child(HangingLantern.new().build(p + Vector3(0.6, 2.7, 0), 0.4, false))


# ------------------------------------------------------------------ the forest

func _forest(terrain) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 909
	var xfs: Array = []
	for k in 120:
		var x := rng.randf_range(FLOOR[0] + 2.0, FLOOR[2] - 2.0)
		var z := rng.randf_range(FLOOR[1] + 3.0, CITY.position.y - 3.0)
		if absf(x - MOUTH.x) < 3.5:                                       # (a path through, to the cave)
			continue
		var s := rng.randf_range(4.5, 9.0)
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 0.9, s, s * 0.9)), Vector3(x, Y - 0.2, z)))
	var kit := Terrain.pine_kit()
	if not kit.is_empty():
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			var hh: float = xf.basis.get_scale().y
			xfs[i] = Transform3D(xf.basis.scaled(Vector3.ONE * (kit[1] as float) * 0.95), xf.origin + Vector3.DOWN * hh * 0.04)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kit[0] if not kit.is_empty() else Terrain._pine_mesh(); mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "Forest"
	if kit.is_empty():
		var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.95; m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mi.material_override = m
	add_child(mi)
	for k in 9:                                                          # stepping stones up the path
		var z := CITY.position.y - 4.0 - k * 4.4
		Kit.place(self, "rocks_d" if k % 3 else "boulders", Vector3(MOUTH.x + (3.6 if k % 2 else -3.6), Y, z), k * 0.7, 2.2, "box")


# ------------------------------------------------------------------ the bee cave

func _mouth() -> void:
	for p in [[Vector3(-5.2, 0, 0.5), "rocks_b", 7.0], [Vector3(5.2, 0, 0.5), "rocks_c", 7.0], [Vector3(0, 5.6, 1.2), "rocks_a", 10.0]]:
		Kit.place(self, p[1], MOUTH + p[0], 0.0, p[2], "box")
	var dark := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(5.0, 5.4)
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.12, 0.07, 0.03); dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = dm; dark.mesh = qm; dark.position = MOUTH + Vector3(0, 2.7, -0.6)
	add_child(dark)
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.7, 0.25); glow.light_energy = 2.4; glow.omni_range = 9.0
	glow.position = MOUTH + Vector3(0, 2.2, 1.0); add_child(glow)
	var sign := Label3D.new(); sign.text = "~ BEE CAVE ~"; sign.font_size = 56; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.82, 0.3); sign.outline_size = 10; sign.position = MOUTH + Vector3(0, 6.4, 2.2)
	add_child(sign)
	mouth_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4.6, 4.0, 1.6); cs.shape = bs
	mouth_area.add_child(cs); mouth_area.position = MOUTH + Vector3(0, 2.0, 0.2)
	mouth_area.body_entered.connect(func(b): if b is Pet and not b.puppet: _into_cave(b))
	add_child(mouth_area)


func _into_cave(p) -> void:
	visits += 1
	p.global_position = cave_entry + Vector3(randf_range(-1, 1), 0.6, 0)
	p.velocity = Vector3.ZERO
	Narrator.tell(self, "bee_cave", p)


func _out_of_cave(p) -> void:
	p.global_position = MOUTH + Vector3(randf_range(-1, 1), 0.6, 4.5)
	p.velocity = Vector3.ZERO


func _cavern() -> void:
	var c := CAVE
	var rock := Terrain.material()
	var floor_ := StaticBody3D.new(); floor_.name = "CaveFloor"; floor_.position = c
	var fm := MeshInstance3D.new(); var cyl := CylinderMesh.new(); cyl.top_radius = CAVE_R; cyl.bottom_radius = CAVE_R; cyl.height = 1.0
	var earth := Mats.snowy(Mats.painted("rock") if Mats.painted("rock") else Mats.stone_texture(), 0.25, 0.0, Color(0.62, 0.5, 0.38), false, 0.95, 0.8)
	fm.mesh = cyl; fm.material_override = earth; fm.position.y = -0.5; floor_.add_child(fm)   # (warm cave rock: no snow down here)
	var fcs := CollisionShape3D.new(); var fcy := CylinderShape3D.new(); fcy.radius = CAVE_R; fcy.height = 1.0
	fcs.shape = fcy; fcs.position.y = -0.5; floor_.add_child(fcs)
	for k in 16:                                                         # the walls (solid, all round)
		var a := TAU * k / 16.0
		var wcs := CollisionShape3D.new(); var wb := BoxShape3D.new(); wb.size = Vector3(12.5, 30.0, 2.0)
		wcs.shape = wb; wcs.position = Vector3(cos(a) * (CAVE_R + 0.5), 14.0, sin(a) * (CAVE_R + 0.5)); wcs.rotation.y = -a + PI * 0.5
		floor_.add_child(wcs)
	add_child(floor_)
	var dome := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = CAVE_R + 1.5; sm.height = (CAVE_R + 1.5) * 1.3
	sm.flip_faces = true; sm.radial_segments = 32; sm.rings = 16
	dome.mesh = sm; dome.material_override = rock; dome.position = c + Vector3(0, 6.0, 0)
	add_child(dome)
	var lake := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 13.0; lm.bottom_radius = 13.0; lm.height = 0.12
	lake.mesh = lm; lake.material_override = _honey_material(); lake.position = c + Vector3(0, 0.08, 0)
	add_child(lake)
	for k in 5:                                                          # honey running down the walls
		var a := TAU * (k + 0.3) / 5.0
		var at := c + Vector3(cos(a) * (CAVE_R - 1.0), 18.0, sin(a) * (CAVE_R - 1.0))
		var f := _honey_fall(at, 18.0, 2.4, a)
		add_child(f)
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for k in 26:                                                         # glowing mushrooms
		var a := rng.randf() * TAU; var r := rng.randf_range(15.5, CAVE_R - 2.0)
		var mush := MeshInstance3D.new(); var mm := SphereMesh.new(); var s := rng.randf_range(0.25, 0.6)
		mm.radius = s; mm.height = s * 0.9
		var mmat := StandardMaterial3D.new(); mmat.albedo_color = Color(0.5, 0.9, 1.0); mmat.emission_enabled = true
		mmat.emission = [Color(0.3, 0.9, 1.0), Color(0.9, 0.5, 1.0), Color(0.6, 1.0, 0.5)][k % 3]; mmat.emission_energy_multiplier = 2.0
		mm.material = mmat; mush.mesh = mm; mush.position = c + Vector3(cos(a) * r, s * 0.4 + 0.2, sin(a) * r)
		add_child(mush)
	for k in 6:
		var a := TAU * k / 6.0
		var lt := OmniLight3D.new(); lt.light_color = Color(1.0, 0.75, 0.35); lt.light_energy = 2.2; lt.omni_range = 22.0
		lt.position = c + Vector3(cos(a) * 14.0, 9.0, sin(a) * 14.0); add_child(lt)
	# the turtle, on its back in the middle of the lake, and the nest on its belly
	var path := "res://assets/models/props/turtle.glb"
	if ResourceLoader.exists(path):
		turtle = (load(path) as PackedScene).instantiate()
		turtle.scale = Vector3.ONE * 9.0
		turtle.position = c + Vector3(0, -0.6, 0)
		turtle.rotation.y = PI * 0.25
		Anime.toonify(turtle, 0.0)
		add_child(turtle)
		var tb := StaticBody3D.new(); tb.position = c                     # (its shell: solid, climbable-ish)
		var tcs := CollisionShape3D.new(); var tcy := CylinderShape3D.new(); tcy.radius = 6.0; tcy.height = 6.0
		tcs.shape = tcy; tcs.position.y = 3.0; tb.add_child(tcs)
		add_child(tb)
	nest = c + Vector3(0, 9.6, 0)
	var comb := MeshInstance3D.new(); comb.name = "Comb"; var cm := SphereMesh.new(); cm.radius = 1.6; cm.height = 1.4
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.95, 0.68, 0.15); cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.6, 0.1); cmat.emission_energy_multiplier = 0.6; cm.material = cmat
	comb.mesh = cm; comb.position = nest + Vector3(0, -0.8, 0); add_child(comb)
	cave_entry = c + Vector3(0, 0, CAVE_R - 4.0)
	exit_area = Area3D.new()                                             # back out the way you came
	var ecs := CollisionShape3D.new(); var ebs := BoxShape3D.new(); ebs.size = Vector3(5.0, 4.0, 1.5); ecs.shape = ebs
	exit_area.add_child(ecs); exit_area.position = c + Vector3(0, 2.0, CAVE_R - 1.2)
	exit_area.body_entered.connect(func(b): if b is Pet and not b.puppet: _out_of_cave(b))
	add_child(exit_area)
	var light_out := OmniLight3D.new(); light_out.light_color = Color(0.85, 0.92, 1.0); light_out.light_energy = 2.0
	light_out.omni_range = 7.0; light_out.position = c + Vector3(0, 3.0, CAVE_R - 1.5); add_child(light_out)


func _honey_fall(at: Vector3, h: float, w: float, a: float) -> Node3D:
	var root := Node3D.new(); root.position = at; root.rotation.y = atan2(-cos(a), -sin(a))   # (facing the middle)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(w, h)
	q.mesh = qm; q.material_override = _honey_material(true); q.position = Vector3(0, -h * 0.5, 0.2)
	root.add_child(q)
	return root


static var _honey := {}
func _honey_material(falling := false) -> ShaderMaterial:
	if _honey.has(falling):
		return _honey[falling]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform bool falling = false;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float t = falling ? TIME * 0.6 : TIME * 0.05;
	float n = vn(vec2(uv.x * (falling ? 8.0 : 5.0), uv.y * (falling ? 2.0 : 5.0) - t)) * 0.6 + vn(uv * 13.0 + t) * 0.4;
	vec3 col = mix(vec3(0.85, 0.48, 0.05), vec3(1.0, 0.82, 0.3), n);
	ALBEDO = col;
	EMISSION = col * 0.35;
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("falling", falling)
	_honey[falling] = m
	return m
