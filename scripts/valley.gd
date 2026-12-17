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
const Y := -32.0                     # well down below the town: you look out over it from the pass
const TRAIL := [Vector3(-17.0, -5.0, 0.0), Vector3(-30.0, -6.0, -3.0), Vector3(-42.0, -3.5, -7.0), Vector3(-53.0, -8.0, -12.0),
	Vector3(-61.0, -18.0, -17.6), Vector3(-66.0, -30.0, -23.6), Vector3(-73.0, -40.0, -28.8), Vector3(-86.0, -44.0, -32.0),
	Vector3(-97.0, -44.0, -32.0)]
const TRAIL_W := 3.6                 # half its width
const OPEN := 30.0                   # how far out the hills ease down to the trail (an open pass)
const CAMP := Vector3(-44.0, -7.6, -13.5)  # a flat clearing off the trail, where somebody's camped (x, y, z)
const CAMP_R := 5.0
const FLOOR := [-196.0, -140.0, -92.0, -36.0, Y]   # (x0, z0, x1, z1, y): the city, and west of it the honey bog
const BANK := 26.0                   # how far the valley floor's edges ease up into the hills (wide: it's open)
const CITY := Rect2(-146.0, -92.0, 52.0, 54.0)       # (x, z, w, d) the walled city
const BOG := Rect2(-213.0, -136.0, 64.0, 96.0)      # (x, z, w, d) the honey bog, round the foot of the cave's cliff
const MOUTH := Vector3(-181.0, Y + 1.98, -135.4)  # western headwall, beyond the honey pools
const CAVE := Vector3(-120.0, -220.0, -60.0)         # the cavern (its own space, deep under everything)
const CAVE_R := 30.0

var gate: Node3D
var houses: Array = []
var turtle: Node3D
var bog: HoneyBog
var tiers: CityTiers
var nest := Vector3.ZERO             # where the Queen Bee sits, on the turtle
var cave_entry := Vector3.ZERO
var mouth_area: Area3D
var exit_area: Area3D
var mouth_end := Vector3.ZERO        # the black far end of the tunnel in (outside)
var inner_end := Vector3.ZERO        # and of the tunnel out (inside the cave)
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
	if best < OPEN:
		var k := 1.0 - smoothstep(TRAIL_W, OPEN, best)                      # (a broad pass, not a slot canyon)
		h = lerpf(h, ty, k)
	var cd := p.distance_to(Vector2(CAMP.x, CAMP.z))                 # the campsite's clearing
	if cd < CAMP_R * 1.8:
		h = lerpf(h, CAMP.y, 1.0 - smoothstep(CAMP_R, CAMP_R * 1.8, cd))
	h = HoneyBog.shape(x, z, GoatShrine.shape(x, z, MedusaHollow.shape(x, z, CityTiers.shape(x, z, h))))
	# Keep the portal bore dry and below its own floor. Rock wraps the north face,
	# but the game still uses the same cave interior and the same dark passage.
	var across := absf(x - MOUTH.x)
	var bore := (1.0 - smoothstep(2.39, 3.30, across)) * smoothstep(MOUTH.z - 12.7, MOUTH.z - 11.1, z) * (1.0 - smoothstep(MOUTH.z - 0.65, MOUTH.z + 0.12, z))
	return lerpf(h, minf(h, MOUTH.y - 0.30), bore)


## Inside the trail or the valley (no trees in the way).
static func clear(x: float, z: float) -> bool:
	if MedusaHollow.clear(x, z) or GoatShrine.clear(x, z) or CityTiers.clear(x, z):
		return true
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
	bog = HoneyBog.new().build(level)
	add_child(bog)
	tiers = CityTiers.new().build(level)                               # the city climbing the hill (scripts/city_tiers.gd)
	add_child(tiers)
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
		_city_laundry(x, -79.5, -76.5)
		_city_laundry(x + 4.0, -52.5, -49.5)
	add_child(SkyLanterns.new().build(Vector3(-119.0, Y, -64.0)))
	var sign := Label3D.new(); sign.text = "JADE VALLEY"; sign.font_size = 72; sign.pixel_size = 0.01
	sign.modulate = Color(0.75, 1.0, 0.8); sign.outline_size = 14; sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = gate.position + Vector3(0.5, 7.2, 0)
	add_child(sign)


## Laundry expects height relative to its floor. Passing the valley's negative
## world Y made the support poles shoot upward through the whole skyline.
func _city_laundry(x: float, from_z: float, to_z: float) -> void:
	var line := Laundry.new().build(Vector3(0.0, 3.6, from_z), Vector3(0.0, 3.6, to_z), 3)
	line.position = Vector3(x, Y, 0.0)
	add_child(line)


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
		var x := rng.randf_range(BOG.end.x + 4.0, FLOOR[2] - 2.0)            # (the bog's to the west: open)
		var z := rng.randf_range(FLOOR[1] + 3.0, CITY.position.y - 3.0)
		if absf(x - -119.0) < 3.5 or HoneyBog.trail_near(Vector2(x, z), 4.0):
			continue                                                      # both cave approaches stay open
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
	for k in 9:                                                          # stepping stones along the forest walk
		var z := CITY.position.y - 4.0 - k * 4.4
		Kit.place(self, "rocks_d" if k % 3 else "boulders", Vector3(-119.0 + (3.6 if k % 2 else -3.6), Y, z), k * 0.7, 2.2, "box")


# ------------------------------------------------------------------ the bee cave

func _mouth() -> void:
	for p in [[Vector3(-6.5, -0.8, 0.8), "rocks_b", 10.0], [Vector3(6.8, -0.65, -1.1), "rocks_c", 10.9],
			[Vector3(-6.2, 3.4, -4.5), "rocks_c", 12.2], [Vector3(5.4, 4.7, -5.1), "rocks_b", 11.4],
			[Vector3(0, 6.05, -2.4), "rocks_a", 12.0]]:
		Kit.place(self, p[1], MOUTH + p[0], 0.0, p[2])
	mouth_end = Passage.tunnel(self, MOUTH + Vector3(0, 0, -0.4), Vector3(0, 0, -1), 11.0, 4.6, 5.0)   # in under the rock, darker and darker
	HoneyBog.dress_cave_flanks(self, MOUTH)
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.7, 0.25); glow.light_energy = 2.4; glow.omni_range = 9.0
	glow.position = MOUTH + Vector3(0, 2.2, 1.0); add_child(glow)
	var sign := Label3D.new(); sign.text = "~ BEE CAVE ~"; sign.font_size = 56; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.82, 0.3); sign.outline_size = 10; sign.position = MOUTH + Vector3(0, 6.4, 2.2)
	add_child(sign)
	mouth_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4.6, 4.0, 1.6); cs.shape = bs
	mouth_area.add_child(cs); mouth_area.position = mouth_end + Vector3(0, 2.0, 0)
	mouth_area.body_entered.connect(func(b): if b is Pet and not b.puppet: _into_cave(b))
	add_child(mouth_area)


func _into_cave(p) -> void:
	if p.has_meta("passing"):
		return
	visits += 1
	_through(p, cave_entry + Vector3(randf_range(-1, 1), 0.6, 0), Vector3(0, 0, -1))
	Narrator.tell(self, "bee_cave", p)


func _out_of_cave(p) -> void:
	if p.has_meta("passing"):
		return
	_through(p, mouth_end + Vector3(randf_range(-0.8, 0.8), 0.6, 2.6), Vector3(0, 0, 1))   # (the tunnel's dark end: walk on out)


## Walk them through with a fade (main.pass_through); the friend who isn't being played comes along too.
func _through(p, to: Vector3, look: Vector3) -> void:
	var m = get_tree().root.get_node_or_null("Main")
	if m and m.has_method("pass_through"):
		m.pass_through(p, to, look)
		var f = p.get("friend")
		if f and is_instance_valid(f) and not f.controlled and not f.has_meta("passing"):
			m.pass_through(f, to + Vector3(1.5, 0, 0.5), look)
	else:
		p.global_position = to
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
	var lake := honey_pool(13.0, 0.46, 42)
	lake.position = c + Vector3(0, 0.055, 0)
	add_child(lake)
	for k in 5:                                                          # honey running down the walls
		var a := TAU * (k + 0.3) / 5.0
		var at := c + Vector3(cos(a) * (CAVE_R - 1.0), 18.0, sin(a) * (CAVE_R - 1.0))
		var f := _honey_fall(at, 18.0, 3.2, a)
		add_child(f)
		var foot := c + Vector3(cos(a) * (CAVE_R - 2.4), 0.05, sin(a) * (CAVE_R - 2.4))
		var puddle := honey_pool(2.4, 0.36, 71 + k)
		puddle.position = foot - Vector3(0, 0.025, 0)
		add_child(puddle)
		WaterFx.splash(self, foot + Vector3(0, 0.24, 0), 2.4, "honey", Vector3(-cos(a), 0, -sin(a)), k == 0)
		var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.35, 0.12); glow.light_energy = 2.2   # its warm red glow
		glow.omni_range = 7.0; glow.shadow_enabled = false; glow.position = foot + Vector3(0, 2.0, 0) - Vector3(cos(a), 0, sin(a)) * 1.5
		add_child(glow)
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
		var tb := StaticBody3D.new(); tb.position = c                     # (its belly: solid, flat on top)
		var tcs := CollisionShape3D.new(); var tcy := CylinderShape3D.new(); tcy.radius = 6.0; tcy.height = 6.6
		tcs.shape = tcy; tcs.position.y = 3.3; tb.add_child(tcs)
		add_child(tb)
		# a rickety wooden stair spiralling up its side, from the end of the rope bridge to the top
		var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.55, 0.38, 0.22); wood.roughness = 0.9
		var stairs := StaticBody3D.new(); stairs.name = "TurtleStairs"
		for k in 16:
			var a := PI * 0.5 - k * 0.3                                   # (starting at the bridge's side, +z)
			var step := Vector3(cos(a) * 7.4, 0.3 + k * 0.42, sin(a) * 7.4)
			var box := BoxShape3D.new(); box.size = Vector3(2.4, 0.3, 1.3)
			var cs := CollisionShape3D.new(); cs.shape = box; cs.position = step
			cs.rotation.y = -a
			stairs.add_child(cs)
			var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = box.size; bm.material = wood
			mi.mesh = bm; mi.position = step; mi.rotation.y = -a
			stairs.add_child(mi)
		stairs.position = c
		add_child(stairs)
	nest = c + Vector3(0, 7.0, 0)                                        # (on top of the belly: walk right up to her)
	var comb := MeshInstance3D.new(); comb.name = "Comb"; var cm := SphereMesh.new(); cm.radius = 1.6; cm.height = 1.4
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.95, 0.68, 0.15); cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.6, 0.1); cmat.emission_energy_multiplier = 0.6; cm.material = cmat
	comb.mesh = cm; comb.position = nest + Vector3(0, -0.8, 0); add_child(comb)
	inner_end = Passage.tunnel(self, c + Vector3(0, 0, CAVE_R - 13.0), Vector3(0, 0, 1), 10.0, 4.6, 5.0)   # the way out: a tunnel, black at the end
	cave_entry = inner_end + Vector3(0, 0, -2.6)                        # (you come to in its dark end, and walk out into the cave)
	exit_area = Area3D.new()                                             # back out the way you came
	var ecs := CollisionShape3D.new(); var ebs := BoxShape3D.new(); ebs.size = Vector3(4.4, 4.0, 1.2); ecs.shape = ebs
	exit_area.add_child(ecs); exit_area.position = inner_end + Vector3(0, 2.0, 0)
	exit_area.body_entered.connect(func(b): if b is Pet and not b.puppet: _out_of_cave(b))
	add_child(exit_area)
	var arch := Kit.place(self, "dock_gate", c + Vector3(0, 0, CAVE_R - 13.6), PI, 5.5, "")   # the way out: a lit gateway
	if arch == null:
		arch = Kit.place(self, "cliff_gate", c + Vector3(0, 0, CAVE_R - 13.6), PI, 5.5, "")
	var way := Label3D.new(); way.text = "WAY OUT"; way.font_size = 96; way.pixel_size = 0.01
	way.modulate = Color(1.0, 0.95, 0.75); way.outline_size = 18; way.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	way.position = c + Vector3(0, 5.8, CAVE_R - 14.2)
	add_child(way)
	var light_out := OmniLight3D.new(); light_out.light_color = Color(0.85, 0.92, 1.0); light_out.light_energy = 2.0
	light_out.omni_range = 14.0; light_out.light_energy = 3.5; light_out.position = c + Vector3(0, 3.0, CAVE_R - 15.0); add_child(light_out)
	_cave_mood(c)


## The cave's own light, like the concept: no sun down here (the cave is on its own light layer, CAVE_LAYER,
## which the sun leaves alone), a warm golden fill, shafts of daylight falling from cracks in the roof with dust
## turning in them, and a low golden haze over the floor. The honey glows on its own.
const CAVE_LAYER := 2
## The turtle's alive (just very relaxed): a slow breath, a gentle rock on its shell.
func _process(_dt: float) -> void:
	if turtle == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var breath := sin(t * 0.7)
	turtle.scale = Vector3(9.0 + breath * 0.08, 9.0 + breath * 0.16, 9.0 + breath * 0.08)
	turtle.rotation.z = sin(t * 0.33) * 0.025
	turtle.rotation.x = sin(t * 0.27 + 1.0) * 0.018


func _cave_mood(c: Vector3) -> void:
	# the rock: a warm, dark brown wash over the cave's walls and floor (the sky's cool light reaches down here)
	var wash := ShaderMaterial.new(); var wsh := Shader.new()
	wsh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_never, cull_disabled;\nvoid fragment() { ALBEDO = vec3(0.62, 0.42, 0.27); }"
	wash.shader = wsh
	for n in get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).position.y < CAVE.y + 30.0 and ((n as MeshInstance3D).mesh is SphereMesh) \
				and ((n as MeshInstance3D).mesh as SphereMesh).radius > 20.0:
			(n as MeshInstance3D).material_overlay = wash
	var cf = get_node_or_null("CaveFloor")
	if cf:
		for m in cf.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = wash
	var fill := OmniLight3D.new(); fill.light_color = Color(1.0, 0.7, 0.35); fill.light_energy = 1.1
	fill.omni_range = 38.0; fill.omni_attenuation = 0.8; fill.position = c + Vector3(0, 14.0, 0); fill.shadow_enabled = false
	add_child(fill)
	for s in [[Vector3(-6.0, 0, 4.0), 0.18], [Vector3(9.0, 0, -7.0), -0.12], [Vector3(-2.0, 0, -12.0), 0.08]]:
		var foot: Vector3 = c + s[0]
		var top := foot + Vector3(s[1] * 20.0, 24.0, 0.0)
		var spot := SpotLight3D.new(); spot.light_color = Color(1.0, 0.8, 0.5); spot.light_energy = 6.0
		spot.spot_range = 32.0; spot.spot_angle = 9.0; spot.shadow_enabled = false
		spot.transform = Transform3D(Basis.looking_at(foot - top, Vector3.FORWARD), top)
		add_child(spot)
		var beam := MeshInstance3D.new(); var cm := CylinderMesh.new()       # the shaft itself, in the dusty air
		var length := top.distance_to(foot)
		cm.top_radius = 0.6; cm.bottom_radius = 2.6; cm.height = length; cm.cap_top = false; cm.cap_bottom = false
		beam.mesh = cm; beam.material_override = _beam_material()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.transform = Transform3D(Basis(Quaternion(Vector3.UP, (top - foot).normalized())), (top + foot) * 0.5)
		add_child(beam)
		var dust := CPUParticles3D.new(); dust.amount = 40; dust.lifetime = 8.0     # motes turning in the light
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = Vector3(1.8, length * 0.45, 1.8)
		dust.gravity = Vector3(0, -0.02, 0); dust.initial_velocity_min = 0.02; dust.initial_velocity_max = 0.12; dust.spread = 180.0
		var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05)
		var qm := StandardMaterial3D.new(); qm.albedo_color = Color(1.0, 0.92, 0.7, 0.8); qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = qm; dust.mesh = q
		dust.position = (top + foot) * 0.5
		add_child(dust)
	var haze := CPUParticles3D.new(); haze.amount = 24; haze.lifetime = 10.0          # low golden haze
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; haze.emission_ring_radius = 18.0; haze.emission_ring_inner_radius = 6.0
	haze.emission_ring_height = 0.5; haze.emission_ring_axis = Vector3.UP
	haze.gravity = Vector3.ZERO; haze.initial_velocity_min = 0.05; haze.initial_velocity_max = 0.2
	haze.scale_amount_min = 3.0; haze.scale_amount_max = 6.0
	var hq := QuadMesh.new(); hq.size = Vector2(1.5, 1.0)
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(1.0, 0.75, 0.4, 0.07); hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; hm.albedo_texture = WaterFx._soft_dot()
	hq.material = hm; haze.mesh = hq
	haze.position = c + Vector3(0, 0.8, 0)
	add_child(haze)


## Put everything of the cave's (all of [node]'s pictures down at cave depth) on the cave's light layer.
static func cave_layers(node: Node) -> void:
	for v in node.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if vi.global_position.y < CAVE.y + 60.0 and not (vi is Light3D):
			vi.layers = 1 << (CAVE_LAYER - 1)


static var _beam: ShaderMaterial
static func _beam_material() -> ShaderMaterial:
	if _beam:
		return _beam
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);  // brightest down the middle, soft at the sides
	float along = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = vec3(1.0, 0.72, 0.32) * edge * along * 0.045;
}
"""
	_beam = ShaderMaterial.new(); _beam.shader = sh
	return _beam


## Honey running down the cave wall: a broad sheet and a few thinner strands either side, each sliding at its
## own pace (their own time offset), drippy at the edges; and drops letting go off the lip, plopping below.
var honey_drips: WaterFx
func _honey_fall(at: Vector3, h: float, w: float, a: float) -> Node3D:
	var root := Node3D.new(); root.position = at; root.rotation.y = atan2(-cos(a), -sin(a))   # (facing the middle)
	var rng := RandomNumberGenerator.new(); rng.seed = int(a * 1000.0)
	for strand in [[w * 0.32, 0.0, 1.0, 0.5], [w * 0.16, -w * 0.55, 0.85, 0.45], [w * 0.13, w * 0.5, 0.72, 0.4], [w * 0.08, w * 0.95, 0.55, 0.35]]:
		var tube := MeshInstance3D.new(); var cm := CylinderMesh.new()       # a round rope of honey
		var len: float = h * strand[2]
		cm.height = len; cm.top_radius = strand[0]; cm.bottom_radius = strand[0]
		cm.radial_segments = 14; cm.rings = 48; cm.cap_top = false
		tube.mesh = cm; tube.material_override = goop_material()
		tube.set_instance_shader_parameter("shift", rng.randf() * 10.0)
		tube.set_instance_shader_parameter("len", len)
		tube.set_instance_shader_parameter("lands", 1.0 if strand[2] >= 1.0 else 0.0)
		tube.position = Vector3(strand[1], -len * 0.5, strand[3])
		root.add_child(tube)
	if honey_drips == null:
		honey_drips = WaterFx.dripper(self, "honey")
	for k in 3:                                                          # drops off the lip, down onto the floor
		var lip: Vector3 = at + root.basis * Vector3(rng.randf_range(-w, w), -0.2, 0.6)
		honey_drips.add_drip(lip, at.y - h + 0.06, rng.randf_range(1.5, 3.5))
	return root


## Render-only, rounded pools. Connected mounds collect into one irregular
## footprint instead of overlapping flat disks. No collision or pickup changes.
static func honey_pool(radius: float, depth: float, seed_: int) -> MeshInstance3D:
	const RINGS := 18
	const SPOKES := 64
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var phase := rng.randf_range(0.0, TAU)
	var clumps: Array[Vector4] = [Vector4(0.0, 0.0, 0.21, 0.56)]
	for k in 5:
		var a := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(0.22, 0.70)
		clumps.append(Vector4(cos(a) * dist, sin(a) * dist, rng.randf_range(0.15, 0.26), rng.randf_range(0.42, 0.85)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_honey_pool_vertex(st, Vector2.ZERO, 0.0, radius, depth, clumps)
	for ring in range(1, RINGS + 1):
		var t := float(ring) / RINGS
		for spoke in SPOKES:
			var a := TAU * float(spoke) / SPOKES
			var edge := 0.91 + 0.07 * sin(3.0 * a + phase) + 0.035 * sin(7.0 * a - phase)
			var p := Vector2(cos(a), sin(a)) * t * edge
			_honey_pool_vertex(st, p, t, radius, depth, clumps)
	for spoke in SPOKES:
		var next := (spoke + 1) % SPOKES
		st.add_index(0); st.add_index(1 + spoke); st.add_index(1 + next)
	for ring in range(1, RINGS):
		var inner := 1 + (ring - 1) * SPOKES
		var outer := inner + SPOKES
		for spoke in SPOKES:
			var next := (spoke + 1) % SPOKES
			st.add_index(inner + spoke); st.add_index(outer + spoke); st.add_index(outer + next)
			st.add_index(inner + spoke); st.add_index(outer + next); st.add_index(inner + next)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = goop_material()
	m.set_instance_shader_parameter("is_pool", 1.0)
	m.set_instance_shader_parameter("pool_depth", depth)
	m.extra_cull_margin = 0.08
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _honey_pool_vertex(st: SurfaceTool, p: Vector2, t: float, radius: float, depth: float, clumps: Array[Vector4]) -> void:
	var bulk := 0.14 + 0.10 * (1.0 - t)
	for c in clumps:
		var q := (p - Vector2(c.x, c.y)) / c.z
		bulk += exp(-q.length_squared() * 1.5) * c.w
	var lip := (1.0 - smoothstep(0.74, 1.0, t))
	var thickness := clampf(bulk, 0.0, 1.12) * lip
	st.set_color(Color(minf(thickness, 1.0), t, 0.0))
	st.add_vertex(Vector3(p.x * radius, thickness * depth, p.y * radius))


## Honey as goop: round, glossy and sticky. On a strand (len > 0) fat globs slide down it, swelling the rope
## as they pass, and it piles out wider where it lands; lit properly, a wet highlight, a rim, and a warm glow
## where it's thin (light coming through it).
static var _goop: ShaderMaterial
static func goop_material() -> ShaderMaterial:
	if _goop:
		return _goop
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back;
instance uniform float shift = 0.0;
instance uniform float len = 0.0;
instance uniform float lands = 1.0;                 // 1: it reaches the floor and piles out; 0: it hangs, ending in a drop
instance uniform float is_pool = 0.0;
instance uniform float pool_depth = 0.0;
varying float glob;
varying float body;
varying vec2 pool_pos;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	glob = 0.0;
	body = COLOR.r;
	pool_pos = VERTEX.xz;
	if (is_pool > 0.5) {
		float creep = vn(VERTEX.xz * 0.95 + vec2(TIME * 0.11, -TIME * 0.07)) - 0.5;
		VERTEX.y += creep * min(0.046, pool_depth * 0.12) * (1.0 - smoothstep(0.72, 1.0, COLOR.g));
		glob = creep + 0.5;
	} else if (len > 0.0) {
		float down = clamp(0.5 - VERTEX.y / len, 0.0, 1.0);                 // 0 at the top .. 1 at the bottom
		float d = down * len;
		float n1 = vn(vec2(shift, d * 0.35 - TIME * 0.7));
		float n2 = vn(vec2(shift + 5.0, d * 0.8 - TIME * 1.0));
		float g = smoothstep(0.35, 0.95, n1) * 0.7 + smoothstep(0.5, 1.0, n2) * 0.3;   // soft fat globs sliding down
		float thin = 0.8 + 0.1 * sin(d * 0.6 + shift * 3.0);
		float k = thin + g;
		if (lands > 0.5) {
			k += smoothstep(0.8, 1.0, down) * smoothstep(0.8, 1.0, down) * 2.2;     // spreading out where it lands
		} else {
			float e = smoothstep(0.78, 0.9, down);                              // narrowing to a neck...
			float drop = exp(-pow((down - 0.95) / 0.035, 2.0)) * 1.1;          // ...then a fat hanging drop
			k = mix(k, 0.25, e) + drop;
			k *= 1.0 - smoothstep(0.985, 1.0, down);                            // closed off at the very end
		}
		VERTEX.xz *= k;
		VERTEX.x += sin(d * 0.35 + TIME * 0.6 + shift) * 0.06 * down;       // a slow sway
		glob = g;
	} else {
		float wob = vn(VERTEX.xz * 1.2 + TIME * 0.2);                        // the mound: slowly heaving
		VERTEX.y += (wob - 0.5) * 0.18 * smoothstep(0.0, 1.0, VERTEX.y + 0.5);
		glob = wob;
	}
}
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	if (is_pool > 0.5) {
		float drift = vn(pool_pos * 0.65 + vec2(TIME * 0.08, -TIME * 0.045));
		float mound = smoothstep(0.12, 0.85, body);
		vec3 thin_amber = vec3(0.64, 0.29, 0.054);
		vec3 deep_amber = vec3(0.32, 0.105, 0.019);
		ALBEDO = mix(thin_amber, deep_amber, mound) * (0.91 + drift * 0.18);
		EMISSION = vec3(0.74, 0.26, 0.041) * (0.055 + fres * 0.045);
		ROUGHNESS = mix(0.21, 0.34, mound) + drift * 0.028;
		SPECULAR = 0.51;
		CLEARCOAT = mix(0.58, 0.26, mound);
		CLEARCOAT_ROUGHNESS = mix(0.14, 0.29, mound);
		RIM = 0.42;
		RIM_TINT = 0.34;
	} else {
	vec3 deep = vec3(0.6, 0.22, 0.0), light = vec3(1.0, 0.62, 0.08);
	vec3 col = mix(light, deep, clamp(glob * 0.6 + fres * 0.5, 0.0, 1.0));
	float redk = len > 0.0 ? 1.0 : 0.15;                                          // (the lake: only a touch)
	col = mix(col, vec3(0.75, 0.12, 0.02), smoothstep(0.25, 0.9, fres) * 0.6 * redk);     // deep red round the edges
	// the shine: a crisp wet streak down each rope (where it faces back at you a little off-centre), and glints
	// riding on the globs
	float streak = smoothstep(0.82, 0.97, 1.0 - abs(NORMAL.x - 0.35) * 2.2) * smoothstep(-0.2, 0.4, NORMAL.z);
	float glint = smoothstep(0.75, 0.95, glob) * smoothstep(0.88, 0.98, 1.0 - abs(NORMAL.x + 0.25) * 2.0);
	ALBEDO = col + vec3(0.96, 0.82, 0.61) * (streak * 0.27 + glint * 0.19);
	// the glow: warm from inside, running to a deep red at the edges, where light comes through it
	vec3 red = vec3(1.0, 0.22, 0.04);
	EMISSION = mix(vec3(1.0, 0.55, 0.1), red, clamp((fres * 1.3 + glob * 0.3) * redk, 0.0, 1.0)) * (0.42 + fres * 0.36)
		+ vec3(0.98, 0.83, 0.64) * streak * 0.14;
	// Gloss follows the larger globs rather than making the whole honey surface a mirror.
	ROUGHNESS = mix(0.13, 0.23, smoothstep(0.24, 0.82, glob));
	SPECULAR = 0.59;
	CLEARCOAT = 0.60; CLEARCOAT_ROUGHNESS = 0.17;
	RIM = 0.6; RIM_TINT = 0.4;
	}
}
"""
	_goop = ShaderMaterial.new(); _goop.shader = sh
	return _goop


static var _honey := {}
func _honey_material(falling := false) -> ShaderMaterial:
	if _honey.has(falling):
		return _honey[falling]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform bool falling = false;
instance uniform float shift = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float t = falling ? TIME * 0.45 + shift : TIME * 0.05;
	float n;
	if (falling) {
		// thick runs sliding down at their own pace, bulging; the edges drip and wander
		float run = vn(vec2(uv.x * 6.0, uv.y * 1.5 - t));
		float bead = pow(vn(vec2(uv.x * 10.0, uv.y * 3.0 - t * 1.6)), 3.0);
		n = run * 0.6 + bead * 0.8;
		float wob = vn(vec2(uv.y * 2.5 - t * 1.2, 3.0));
		ALPHA = smoothstep(0.0, 0.06, uv.x - wob * 0.18) * smoothstep(1.0, 0.94, uv.x + (1.0 - wob) * 0.18)
			* (1.0 - smoothstep(0.93, 1.0, uv.y) * (1.0 - step(0.6, vn(vec2(uv.x * 14.0, 1.0)))));
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	} else {
		// the lake: a slow swirl, the odd glossy bulge
		vec2 p = uv * 2.0 - 1.0;
		float a = atan(p.y, p.x) + length(p) * 2.5 - TIME * 0.08;
		n = vn(vec2(a * 3.0, length(p) * 8.0 - TIME * 0.1)) * 0.6 + vn(uv * 13.0 + t) * 0.4;
	}
	vec3 col = mix(vec3(0.85, 0.48, 0.05), vec3(1.0, 0.82, 0.3), n);
	ALBEDO = col;
	EMISSION = col * 0.35;
	ROUGHNESS = mix(0.18, 0.04, n);
	SPECULAR = 0.95;
	RIM = 0.4; RIM_TINT = 0.6;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("falling", falling)
	_honey[falling] = m
	return m
