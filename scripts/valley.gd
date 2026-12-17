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
const MOUTH := BeeCavePassage.MOUTH        # western headwall, beyond the honey pools
const CAVE := BeeCavePassage.CHAMBER      # physically beneath the same ridge as the entrance
const CAVE_R := BeeCavePassage.CHAMBER_R

var gate: Node3D
var houses: Array = []
var turtle: Node3D
var _turtle_ripple: ShaderMaterial
var _turtle_clock := 0.0
var bog: HoneyBog
var tiers: CityTiers
var nest := Vector3.ZERO             # where the Queen Bee sits, on the turtle
var cave_entry := Vector3.ZERO
var mouth_area: Area3D
var cave_chamber: Node3D
var cave_passage: BeeCavePassage
var cave_shelter: CaveShelter
var _cave_seen_slots := {}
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
	h = _sculpt_bog_east(x, z, _sculpt_bog_rim(x, z, h))
	h = _sculpt_bog_wings(x, z, h)
	h = HoneyBog.shape(x, z, GoatShrine.shape(x, z, MedusaHollow.shape(x, z, CityTiers.shape(x, z, h))))
	# Keep the portal bore dry and below its own floor. Rock wraps the north face,
	# but the game still uses the same cave interior and the same dark passage.
	var across := absf(x - MOUTH.x)
	var bore := (1.0 - smoothstep(2.39, 3.30, across)) * smoothstep(MOUTH.z - 12.7, MOUTH.z - 11.1, z) * (1.0 - smoothstep(MOUTH.z - 0.65, MOUTH.z + 0.12, z))
	return lerpf(h, minf(h, MOUTH.y - 0.30), bore)


## Broaden the foothills where the old rectangular valley met the high plateau.
## Floor levels are not touched. The cave mouth, shaft and their rock pillow
## remain independent of the two deep folds around the headland.
static func _sculpt_bog_rim(x: float, z: float, h: float) -> float:
	if x > -106.0 or z > -65.0 or h < -30.5:
		return h
	if z < -142.0 and z > -236.0:
		var flank := 1.0-smoothstep(-147.0,-106.0,x)
		flank *= smoothstep(-220.0,-208.0,x)*smoothstep(-236.0,-211.0,z)*(1.0-smoothstep(-148.0,-142.0,z))
		var shaft_fade := Vector2((x-BeeCavePassage.SHAFT.x)/7.8,(z-BeeCavePassage.SHAFT.y)/5.6).length()
		var protected := 1.0-smoothstep(0.43,1.00,shaft_fade)
		flank *= 1.0-protected
		var foot := -143.5 + sin((x+185.0)*0.21)*2.8 + sin((x+185.0)*0.083)*3.7
		var d := maxf(0.0,foot-z)
		var side_gully := (1.0-smoothstep(1.6,13.1,absf(x-(-203.0+sin((z+154.0)*0.085)*5.0))))
		var east_break := 1.0-smoothstep(2.6,11.5,absf(x+159.0+sin(z*0.091)*3.9))
		var terraces := -31.0 + 12.0*smoothstep(1.0,18.0,d) + 20.0*smoothstep(17.0,35.0,d) \
			+ 28.0*smoothstep(35.0,53.0,d) + 45.0*smoothstep(53.0,86.0,d)
		var pockets := smoothstep(6.0,22.0,d)*(1.0-smoothstep(57.0,76.0,d))
		terraces -= (side_gully*11.7+east_break*10.25)*pockets
		terraces += sin(x*0.597+sin(z*0.22)*0.97)*2.4*smoothstep(13.0,31.0,d)
		# Leave real overburden above the walking tunnel, not a tall narrow
		# column of unchanged heightfield. Its short light shaft still stays fixed.
		if z > -187.0 and absf(x+181.0) < 12.0:
			var roof := BeeCavePassage.floor_at_z(z) + BeeCavePassage.ROOF_H
			var overburden := 5.8*(1.0-smoothstep(2.9,12.0,absf(x+181.0)))
			terraces = maxf(terraces, roof + overburden)
		h = lerpf(h,minf(h,terraces),flank)
	if x < -210.0 and z > -144.0:
		# The west rim falls into a modest saddle toward the far north-west. The
		# actual world boundary stays raised and fixed, and the pools sit in front.
		var opening := 1.0-smoothstep(6.0,27.0,absf(z+115.0))
		var free_basin := 1.0-smoothstep(-215.0,-211.0,x)
		var outer := (x+220.0)/10.0
		var shoulder := 22.0 - 46.0*smoothstep(0.10,1.08,outer)
		shoulder += sin(z*0.29)*3.5 + sin(z*0.117)*4.0
		h = lerpf(h,minf(h,shoulder),opening*free_basin)
	return h


## Continue the folds to the east of the Bee Cave. These are above the
## unwalkable headwall; the bog floor, portal, shaft and bowl routes are out
## of the affected bounds. Use a broad blend so the folds join the highland.
static func _sculpt_bog_east(x: float, z: float, h: float) -> float:
	if x <= -166.0 or x >= -72.0 or z >= -146.0 or z <= -255.0 or h < -30.5:
		return h
	var skirt := smoothstep(-166.0, -144.0, x) * (1.0 - smoothstep(-102.0, -72.0, x))
	skirt *= smoothstep(-255.0, -226.0, z) * (1.0 - smoothstep(-153.0, -146.0, z))
	# The base recedes eastward instead of reading as a vertical wall around the basin.
	var east := smoothstep(-153.0, -89.0, x)
	var foot := -145.5 - east * 19.0 + 4.1 * sin((x + 146.0) * 0.23) + 2.3 * cos(x * 0.105)
	var d := maxf(0.0, foot - z)
	# Irregular slanted slots split three heavy beds into smaller snow-catching ledges.
	var slot_a := 1.0 - smoothstep(2.2, 11.7, absf(x + 138.5 - d * 0.10 + sin(z * 0.21) * 1.35))
	var slot_b := 1.0 - smoothstep(2.7, 9.5, absf(x + 116.0 - d * 0.08 + sin(z * 0.17) * 1.7))
	var band := sin(x * 0.36 + z * 0.115) * 2.45 + sin(x * 0.81 - z * 0.091) * 1.10
	var step_a := smoothstep(0.0, 18.5, d + band * 0.85)
	var step_b := smoothstep(17.0, 33.0, d - band)
	var step_c := smoothstep(34.0, 54.5, d + band * 1.40)
	var step_d := smoothstep(53.0, 81.0, d - band * 1.25)
	var rock := -31.0 + step_a * 16.0 + step_b * 21.5 + step_c * 29.0 + step_d * 43.0
	var exposed := smoothstep(3.0, 15.0, d) * (1.0 - smoothstep(50.0, 77.0, d))
	rock -= (11.6 * slot_a + 9.0 * slot_b) * exposed
	# Break the longer bands unevenly near each shoulder without noisy stepping.
	rock += band * smoothstep(5.0, 22.0, d) * (1.0 - smoothstep(62.0, 80.0, d))
	return lerpf(h, minf(h, rock), skirt)

## Break the two shoulders framing the Bog look-back. The west world boundary
## stays full-height, and the neighboring basin and cave keep their shape.
static func _sculpt_bog_wings(x: float, z: float, h: float) -> float:
	if x < -207.0 and z < -77.0 and z > -169.0 and h > -19.0:
		var west := smoothstep(-220.0, -216.8, x) * (1.0 - smoothstep(-211.0, -207.0, x))
		west *= smoothstep(-169.0, -149.0, z) * (1.0 - smoothstep(-94.0, -77.0, z))
		var pool_distance := Vector2(x + 202.4, z + 109.5).length()
		var above_pool := maxf(smoothstep(13.0, 17.0, pool_distance), smoothstep(-10.0, 4.5, h))
		var chine_a := 1.0 - smoothstep(1.0, 6.7, absf(z + 106.0 + (x + 213.0) * 0.63 + sin(x * 0.68) * 0.7))
		var chine_b := 1.0 - smoothstep(0.95, 6.3, absf(z + 123.5 - (x + 214.0) * 0.55 + sin(x * 0.78) * 0.8))
		var chine_c := 1.0 - smoothstep(0.95, 8.2, absf(z + 144.0 - (x + 213.0) * 0.65))
		var crooked := 1.7 * sin(z * 0.27) + 1.0 * sin(z * 0.55 + x * 0.3) + (z + 122.0) * 0.042
		var bedding := (h + 10.5 + crooked) / 12.2
		var phase := bedding - floorf(bedding)
		var fold := (smoothstep(0.19, 0.62, phase) - phase) * 12.2
		var crack := chine_a * 8.0 + chine_b * 10.4 + chine_c * 11.6
		var rib_a := 1.0 - smoothstep(2.3, 9.7, absf(z + 114.0 - (x + 213.0) * 0.87))
		var rib_b := 1.0 - smoothstep(2.0, 10.9, absf(z + 132.0 + (x + 213.0) * 0.70))
		var ribs := maxf(rib_a, rib_b) * smoothstep(-5.5, 11.0, h) * (1.0 - smoothstep(35.0, 65.0, h))
		var tilt := fold * (1.05 + sin(z * 0.16) * 0.24) - crack * 1.34 + ribs * 13.6
		return h + tilt * west * above_pool * smoothstep(-19.0, -3.5, h)
	if x <= -109.0 or x >= -55.0 or z >= -160.0 or z <= -236.0 or h < -13.0:
		return h
	# Continue the existing east folds into the outer shoulder, then ease
	# their beds into the high ridge before the town/highland terrain seam.
	var east := smoothstep(-109.0, -86.0, x) * (1.0 - smoothstep(-76.0, -55.0, x))
	east *= smoothstep(-236.0, -218.0, z) * (1.0 - smoothstep(-179.0, -160.0, z))
	var spur := smoothstep(-105.0, -64.0, x)
	var foot := -169.5 - spur * 15.0 + sin((x + 97.0) * 0.34) * 3.25 + sin(x * 0.145) * 2.0
	var d := maxf(0.0, foot - z)
	var notch_a := 1.0 - smoothstep(1.0, 7.9, absf(x + 91.0 - d * 0.15 + 0.90 * sin(z * 0.22)))
	var notch_b := 1.0 - smoothstep(1.8, 8.8, absf(x + 76.5 - d * 0.13 + 1.50 * sin(z * 0.14)))
	var curl := sin(x * 0.37 + z * 0.138) * 2.7 + cos(x * 0.79 - z * 0.191) * 1.05
	var shoulder := (-11.8 + 12.5 * smoothstep(0.0, 11.0, d + curl)
		+ 20.3 * smoothstep(9.5, 23.0, d - curl * 0.52)
		+ 25.2 * smoothstep(24.5, 42.0, d + curl * 0.80) + 24.0 * smoothstep(36.0, 58.0, d))
	var split := smoothstep(4.0, 12.0, d) * (1.0 - smoothstep(34.0, 52.0, d))
	shoulder = maxf(-11.8, shoulder - (notch_a * 8.2 + notch_b * 9.9) * split + curl * split * 0.7)
	return lerpf(h, minf(h, shoulder), east)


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
	if BeeCavePassage.protects_fall(at):
		return CAVE.y - 10.0
	if at.y < -150.0:                                                   # independent underground spaces, e.g. Jadeite Mine
		return -230.0
	if at.x < -20.0 and at.z > -150.0 and at.z < 10.0:
		return Y - 12.0
	return -14.0


func build(level) -> Terraces:
	name = "Valley"
	_trail_dressing(level.terrain)
	_city()
	_forest(level.terrain)
	add_child(preload("res://scripts/bog_cliff_shelves.gd").new().build(level.terrain))
	_mouth(level.terrain)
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
		var angle := rng.randf() * TAU
		if HoneyBog.wetland_planting(x, z):
			continue
		xfs.append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3(s * 0.9, s, s * 0.9)), Vector3(x, Y - 0.2, z)))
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

func _mouth(terrain: Terrain) -> void:
	BeeCaveFacade.add_to(self, terrain, MOUTH)
	cave_passage = BeeCavePassage.new().build(terrain, CAVE_LAYER)
	add_child(cave_passage)
	var points := BeeCavePassage.centerline()
	# End the shelter spine at the chamber center (the final node is also its local radius).
	points.append(CAVE)
	cave_shelter = CaveShelter.new().setup(points, 4.7, 27.0, CAVE_R + 0.7)
	add_to_group(CaveShelter.OWNER_GROUP)
	BeeCaveDaylight.add_to(cave_passage, cave_passage.skylight_ceiling, cave_passage.skylight_surface,
		cave_passage.skylight_patch, 1 | CAVE_LAYER, BeeCavePassage.SHAFT_R * 0.89, 0.58)
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.7, 0.25); glow.light_energy = 2.05; glow.omni_range = 12.0
	glow.position = MOUTH + Vector3(0, 2.2, 1.0); add_child(glow)
	var sign := Label3D.new(); sign.text = "~ BEE CAVE ~"; sign.font_size = 56; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.82, 0.3); sign.outline_size = 10; sign.position = MOUTH + Vector3(0, 6.4, 2.2)
	add_child(sign)
	# A discovery trigger only; the character walks through the same collision surface.
	cave_entry = BeeCavePassage.ROUTE[-2]
	mouth_area = Area3D.new()
	mouth_area.name = "BeeCaveDiscovery"
	var cs := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(6.2, 4.4, 4.0)
	cs.shape = bounds
	mouth_area.add_child(cs)
	mouth_area.position = cave_entry + Vector3(0, 2.1, -2.3)
	mouth_area.body_entered.connect(_on_bee_cave_discovered)
	add_child(mouth_area)


func _on_bee_cave_discovered(body: Node3D) -> void:
	if not body is Pet or body.puppet or not body.controlled or _cave_seen_slots.has(body.get_instance_id()):
		return
	_cave_seen_slots[body.get_instance_id()] = true
	visits += 1
	Narrator.tell(self, "bee_cave", body)


func _cavern() -> void:
	var c := CAVE
	cave_chamber = Node3D.new()
	cave_chamber.name = "BeeCavern"
	add_child(cave_chamber)
	var floor_ := StaticBody3D.new(); floor_.name = "CaveFloor"; floor_.position = c
	var fm := MeshInstance3D.new(); var cyl := CylinderMesh.new(); cyl.top_radius = CAVE_R; cyl.bottom_radius = CAVE_R; cyl.height = 1.0
	var earth := Mats.snowy(Mats.painted("rock") if Mats.painted("rock") else Mats.stone_texture(), 0.25, 0.0, Color(0.62, 0.5, 0.38), false, 0.95, 0.8)
	fm.mesh = cyl; fm.material_override = earth; fm.position.y = -0.5; floor_.add_child(fm)   # (warm cave rock: no snow down here)
	var fcs := CollisionShape3D.new(); var fcy := CylinderShape3D.new(); fcy.radius = CAVE_R; fcy.height = 1.0
	fcs.shape = fcy; fcs.position.y = -0.5; floor_.add_child(fcs)
	for k in 16:                                                         # leave the south opening to the tunnel
		if k == 4:
			continue
		var a := TAU * k / 16.0
		var wcs := CollisionShape3D.new(); var wb := BoxShape3D.new(); wb.size = Vector3(12.5, 30.0, 2.0)
		wcs.shape = wb; wcs.position = Vector3(cos(a) * (CAVE_R + 0.5), 14.0, sin(a) * (CAVE_R + 0.5)); wcs.rotation.y = -a + PI * 0.5
		floor_.add_child(wcs)
	cave_chamber.add_child(floor_)
	_cavern_shell(c)
	BeeCaveRockDetails.add_to(cave_chamber, c, CAVE_R + 0.7, CAVE_LAYER, _cave_wall_detail_point)
	var lake := honey_pool(13.0, 0.46, 42)
	lake.position = c + Vector3(0, 0.055, 0)
	lake.material_override = _chamber_honey_lake()
	cave_chamber.add_child(lake)
	for k in 5:                                                          # honey running down the walls
		var a := TAU * (k + 0.3) / 5.0
		var run: float = 27.8 - float(k % 2) * 0.65
		var origin_y := chamber_roof_height(run) - 0.39
		var at := c + Vector3(cos(a) * run, origin_y, sin(a) * run)
		var seam := MeshInstance3D.new()
		var ledge := BoxMesh.new()
		ledge.size = Vector3(2.9 + float(k % 2), 0.82, 1.82)
		ledge.material = BeeCaveFacade.stone_material()
		seam.mesh = ledge
		seam.position = at + Vector3(cos(a) * 0.58, -0.14, sin(a) * 0.58)
		seam.rotation = Vector3(0.17 * sin(a), -a + PI * 0.5, -0.17)
		cave_chamber.add_child(seam)
		var f := _honey_fall(at, origin_y, 2.25 + float(k % 2) * 0.45, a)
		cave_chamber.add_child(f)
		var foot := c + Vector3(cos(a) * (CAVE_R - 2.4), 0.05, sin(a) * (CAVE_R - 2.4))
		var puddle := honey_pool(2.4, 0.36, 71 + k)
		puddle.position = foot - Vector3(0, 0.025, 0)
		cave_chamber.add_child(puddle)
		WaterFx.splash(cave_chamber, foot + Vector3(0, 0.24, 0), 2.4, "honey", Vector3(-cos(a), 0, -sin(a)), k == 0)
		var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.35, 0.12); glow.light_energy = 2.2   # its warm red glow
		glow.omni_range = 7.0; glow.shadow_enabled = false; glow.position = foot + Vector3(0, 2.0, 0) - Vector3(cos(a), 0, sin(a)) * 1.5
		cave_chamber.add_child(glow)
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for k in 26:                                                         # glowing mushrooms
		var a := rng.randf() * TAU; var r := rng.randf_range(15.5, CAVE_R - 2.0)
		var mush := MeshInstance3D.new(); var mm := SphereMesh.new(); var s := rng.randf_range(0.25, 0.6)
		mm.radius = s; mm.height = s * 0.9
		var mmat := StandardMaterial3D.new(); mmat.albedo_color = Color(0.5, 0.9, 1.0); mmat.emission_enabled = true
		mmat.emission = [Color(0.3, 0.9, 1.0), Color(0.9, 0.5, 1.0), Color(0.6, 1.0, 0.5)][k % 3]; mmat.emission_energy_multiplier = 2.0
		mm.material = mmat; mush.mesh = mm; mush.position = c + Vector3(cos(a) * r, s * 0.4 + 0.2, sin(a) * r)
		cave_chamber.add_child(mush)
	for k in 6:
		var a := TAU * k / 6.0
		var lt := OmniLight3D.new(); lt.light_color = Color(1.0, 0.75, 0.35); lt.light_energy = 2.2; lt.omni_range = 22.0
		lt.position = c + Vector3(cos(a) * 14.0, 9.0, sin(a) * 14.0); cave_chamber.add_child(lt)
	# the turtle, on its back in the middle of the lake, and the nest on its belly
	var path := "res://assets/models/props/turtle.glb"
	if ResourceLoader.exists(path):
		turtle = (load(path) as PackedScene).instantiate()
		turtle.scale = Vector3.ONE * 9.0
		turtle.position = c + Vector3(0, -0.6, 0)
		turtle.rotation.y = PI * 0.25
		Anime.toonify(turtle, 0.0)
		cave_chamber.add_child(turtle)
		_turtle_wake(c)
		_turtle_boardwalk(c)
		var tb := StaticBody3D.new(); tb.name = "TurtleStandingSurface"; tb.position = c                     # (its belly: solid, flat on top)
		var tcs := CollisionShape3D.new(); var tcy := CylinderShape3D.new(); tcy.radius = 6.0; tcy.height = 6.6
		tcs.shape = tcy; tcs.position.y = 3.3; tb.add_child(tcs)
		cave_chamber.add_child(tb)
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
		cave_chamber.add_child(stairs)
	nest = c + Vector3(0, 7.0, 0)                                        # (on top of the belly: walk right up to her)
	var comb := MeshInstance3D.new(); comb.name = "Comb"; var cm := SphereMesh.new(); cm.radius = 1.6; cm.height = 1.4
	var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.95, 0.68, 0.15); cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.6, 0.1); cmat.emission_energy_multiplier = 0.6; cm.material = cmat
	comb.mesh = cm; comb.position = nest + Vector3(0, -0.8, 0); cave_chamber.add_child(comb)
	var arch := Kit.place(cave_chamber, "dock_gate", CAVE + Vector3(0, 0, 12.1), PI, 5.5)
	if arch == null:
		Kit.place(cave_chamber, "cliff_gate", CAVE + Vector3(0, 0, 12.1), PI, 5.5)
	var way := Label3D.new()
	way.text = "WAY OUT"
	way.font_size = 86
	way.pixel_size = 0.008
	way.outline_size = 16
	way.modulate = Color(1.0, 0.95, 0.75)
	way.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	way.position = CAVE + Vector3(0, 4.5, 11.8)
	cave_chamber.add_child(way)
	_cave_mood(c)
	_mark_bee_cave_lighting(cave_chamber)


## The cave's own light, like the concept: no sun down here (the cave is on its own light layer, CAVE_LAYER,
## which the sun leaves alone), a warm golden fill, shafts of daylight falling from cracks in the roof with dust
## turning in them, and a low golden haze over the floor. The honey glows on its own.
const CAVE_LAYER := 2
## The turtle's alive (just very relaxed): a slow breath, a gentle rock on its shell.
func _process(dt: float) -> void:
	if turtle == null:
		return
	_turtle_clock = fposmod(_turtle_clock + dt, 900.0)
	# The enormous sleeper breathes roughly every thirteen seconds. Only the
	# artwork moves; the walkable belly, stairs and throne remain stable.
	var breathe := sin(_turtle_clock * 0.47)
	turtle.scale = Vector3(9.0 + breathe * 0.15, 9.0 + breathe * 0.21, 9.0 + breathe * 0.12)
	turtle.position.y = CAVE.y - 0.6 + breathe * 0.13
	turtle.rotation.z = sin(_turtle_clock * 0.31) * 0.038
	turtle.rotation.x = sin(_turtle_clock * 0.23) * 0.029
	if _turtle_ripple:
		_turtle_ripple.set_shader_parameter("turtle_time", _turtle_clock)


## Locate the small bridge from the dry bank, rather than snapping it to the roof above.
func _turtle_boardwalk(center: Vector3) -> void:
	var shore := center + Vector3(0, -0.025, 15.24)
	var toe := center + Vector3(0, 0.43, 7.12)
	var dir := (shore - toe).normalized()
	var across := Vector3.RIGHT
	var span := toe.distance_to(shore)
	var boards := StaticBody3D.new()
	boards.name = "TurtleLakeBoardwalk"
	boards.position = (shore + toe) * 0.5
	boards.basis = Basis(across, dir.cross(across), dir)
	var wood := Mats.wood()
	var dark := Mats.dark_wood()
	var steps := ceili(span / 0.32)
	var run := span / steps
	for i in steps:
		var local_z := (float(i) + 0.5) * run - span * 0.5
		Architecture._box(boards, Vector3(2.55, 0.14, run - 0.014),
			Vector3(0.02 * sin(float(i) * 2.1), -0.07, local_z), dark if i % 5 == 0 else wood)
	var solid := BoxShape3D.new()
	solid.size = Vector3(2.55, 0.16, span)
	var deck := CollisionShape3D.new()
	deck.shape = solid
	deck.position.y = -0.08
	boards.add_child(deck)
	for side: float in [-1.0, 1.0]:
		var x := side * 1.20
		for z: float in [-span * 0.34, 0.0, span * 0.34]:
			Architecture._box(boards, Vector3(0.16, 0.93, 0.19), Vector3(x, 0.42, z), dark)
		Architecture._box(boards, Vector3(0.09, 0.09, span * 0.68), Vector3(x, 0.73, 0), dark)
	cave_chamber.add_child(boards)


static func _chamber_honey_lake() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley;
varying vec2 plan;
varying float deep;
varying float edge;
void vertex() {
	plan = VERTEX.xz;
	deep = COLOR.r;
	edge = COLOR.g;
	VERTEX.y += sin(plan.x * 0.74 + plan.y * 0.48 - TIME * 0.76) * 0.013 * (1.0 - smoothstep(0.68, 0.99, edge));
}
void fragment() {
	float edgefade = smoothstep(0.80, 1.0, edge);
	float warp = sin(plan.x * 0.72 + plan.y * 0.69 - TIME * 0.31) * 0.33;
	float flow = 0.5 + 0.5 * sin(plan.y * 1.76 + plan.x * 0.47 + warp - TIME * 0.50);
	float fleck = sin(plan.x * 1.80 - plan.y * 1.22 + TIME * 0.48) * sin(plan.y * 2.86) * 0.05;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 amber = mix(vec3(0.77, 0.383, 0.049), vec3(0.41, 0.174, 0.013), clamp(deep, 0.0, 1.0) * 0.82);
	ALBEDO = mix(amber * (0.88 + flow * 0.19 + fleck), vec3(0.35, 0.19, 0.032), edgefade * 0.53);
	EMISSION = vec3(0.73, 0.36, 0.06) * (0.026 + fres * 0.065 + smoothstep(0.78, 0.98, flow) * 0.027);
	ROUGHNESS = mix(0.26, 0.46, edgefade) + flow * 0.054;
	SPECULAR = 0.55;
	CLEARCOAT = 0.44;
	CLEARCOAT_ROUGHNESS = 0.22;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _turtle_wake(center: Vector3) -> void:
	var wake := MeshInstance3D.new()
	wake.name = "TurtleHoneyWake"
	var plane := PlaneMesh.new()
	plane.size = Vector2(23.0, 23.0)
	wake.mesh = plane
	wake.position = center + Vector3(0, 0.082, 0)
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float turtle_time = 0.0;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 23.0;
	float radius = length(p * vec2(0.98, 1.06));
	float turn = atan(p.y, p.x);
	float patches = smoothstep(-0.20, 0.74, sin(turn * 3.0 + turtle_time * 0.18) * 0.6 + cos(turn * 5.0 - 0.75) * 0.4);
	float boundary = smoothstep(5.1, 6.1, radius) * (1.0 - smoothstep(9.1, 11.3, radius));
	float swell = (1.0 - smoothstep(0.0, 0.26, abs(sin(radius * 2.1 - turtle_time * 0.88 + sin(turn * 3.0) * 0.24))));
	ALBEDO = vec3(1.0, 0.64, 0.22);
	ALPHA = boundary * patches * swell * 0.065 * (0.65 + sin(turtle_time * 0.47) * 0.28);
}
"""
	_turtle_ripple = ShaderMaterial.new()
	_turtle_ripple.shader = shader
	wake.material_override = _turtle_ripple
	cave_chamber.add_child(wake)


func _cave_mood(c: Vector3) -> void:
	# The daylight is at the real upper fissure; the cavern glows from honey and mushrooms.
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.69, 0.36)
	fill.light_energy = 0.85
	fill.omni_range = 34.0
	fill.omni_attenuation = 0.83
	fill.position = c + Vector3(0, 11.5, 0)
	cave_chamber.add_child(fill)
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
	cave_chamber.add_child(haze)


## Put everything of the cave's (all of [node]'s pictures down at cave depth) on the cave's light layer.
static func cave_layers(node: Node) -> void:
	for v in node.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if vi.global_position.y < -150.0 and not (vi is Light3D):
			vi.layers = 1 << (CAVE_LAYER - 1)


static func _mark_bee_cave_lighting(node: Node) -> void:
	if node is Light3D:
		(node as Light3D).light_cull_mask = CAVE_LAYER
	elif node is MeshInstance3D or node is GPUParticles3D or node is CPUParticles3D:
		(node as VisualInstance3D).layers = CAVE_LAYER
	for child in node.get_children():
		_mark_bee_cave_lighting(child)


## Interior roof and walls use a concave rock shell with a deliberate southern notch
## where the continuous tunnel meets the existing turtle chamber.
func _cavern_shell(center: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const RINGS := 13
	const SIDES := 48
	for ring in RINGS:
		for side in SIDES:
			var theta := (float(side) + 0.5) * TAU / SIDES
			if ring >= RINGS - 3 and absf(theta - PI * 0.5) < 0.29:
				continue
			var p := _roof_vertex(center, ring, side, RINGS, SIDES)
			var q := _roof_vertex(center, ring, side + 1, RINGS, SIDES)
			var r := _roof_vertex(center, ring + 1, side, RINGS, SIDES)
			var t := _roof_vertex(center, ring + 1, side + 1, RINGS, SIDES)
			for v: Vector3 in [p, q, r, q, t, r]:
				st.set_uv(Vector2(v.x + v.y * 0.36, v.z + v.y * 0.4) * 0.27)
				st.add_vertex(v)
	for side in SIDES:
		var a := (float(side) + 0.5) * TAU / SIDES
		if absf(a - PI * 0.5) < 0.29:
			continue
		var q := _roof_vertex(center, RINGS, side, RINGS, SIDES)
		var r := _roof_vertex(center, RINGS, side + 1, RINGS, SIDES)
		var p := Vector3(q.x, center.y - 0.38, q.z)
		var t := Vector3(r.x, center.y - 0.38, r.z)
		for v: Vector3 in [p, q, t, q, r, t]:
			st.set_uv(Vector2(v.x + v.y * 0.36, v.z + v.y * 0.4) * 0.27)
			st.add_vertex(v)
	st.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "CarvedCavernShell"
	shell.mesh = st.commit()
	shell.material_override = BeeCaveFacade.stone_material()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	cave_chamber.add_child(shell)


static func _roof_vertex(c: Vector3, ring: int, side: int, rings: int, sides: int) -> Vector3:
	var t := float(ring) / rings
	var a := float(side % sides) * TAU / sides
	var rough := sin(a * 7.0 + t * 8.3) * 0.54 + cos(a * 13.0 - t * 4.0) * 0.31
	var r := (CAVE_R + 0.7 + rough * t) * t
	var h := 6.4 + sqrt(maxf(0.0, 1.0 - t * t)) * 14.6 + rough * (0.32 + t * 0.94)
	return c + Vector3(cos(a) * r, h, sin(a) * r)


static func _cave_wall_detail_point(a: float, lift: float) -> Vector3:
	var rough := sin(a * 7.0 + 8.3) * 0.54 + cos(a * 13.0 - 4.0) * 0.31
	var r := CAVE_R + 0.7 + rough
	return CAVE + Vector3(cos(a) * r, (6.4 + rough) * lift, sin(a) * r)


static func chamber_roof_height(radius: float) -> float:
	return 6.4 + sqrt(maxf(0.0, 1.0 - pow(radius / (CAVE_R + 0.7), 2.0))) * 14.6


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
