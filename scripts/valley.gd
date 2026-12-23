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
const STUMP_WOOD := preload("res://scripts/world/stump_wood.gd")
const RIVER_MARKET := preload("res://scripts/jade_river_market.gd")
const NORTH_WARD := preload("res://scripts/jade_north_ward.gd")

const Y := -32.0                     # well down below the town: you look out over it from the pass
const TRAIL := [Vector3(-17.0, -5.0, 0.0), Vector3(-30.0, -6.0, -3.0), Vector3(-42.0, -3.5, -7.0), Vector3(-53.0, -8.0, -12.0),
	Vector3(-61.0, -18.0, -17.6), Vector3(-66.0, -30.0, -23.6), Vector3(-73.0, -40.0, -28.8), Vector3(-86.0, -44.0, -32.0),
	Vector3(-97.0, -44.0, -32.0)]
# The original height profile remains for the hillside, but the actual
# public entry turns through the clear southern alley rather than the
# former straight line through the Market Lodge's solid foundation.
const WEST_ENTRY := [Vector3(-9.5,6.75,0.), Vector3(-13.4,6.75,0.), Vector3(-15.8,5.65,0.),Vector3(-17.6,5.35,0.),
	Vector3(-19.2,5.55,-.07), Vector3(-21.5,4.5,-.30),
	Vector3(-23.5,.75,-.80), Vector3(-26.,-3.,-1.8)]
static var _public_trail:Array=[]
static func public_trail()->Array:
	if _public_trail.is_empty():
		# Enter the actual central ceremonial gate bay at z=-43. The
		# former z=-44 centerline led straight into its inner stone column.
		_public_trail=WEST_ENTRY+TRAIL.slice(1,TRAIL.size()-1)+[Vector3(-90.,-43.,-32.),Vector3(-97.,-43.,-32.)]
	return _public_trail

## A narrow, continuous terrace-to-road blend. The plaza slab stays at
## y=0, while its hidden underlying terrain meets the curving new route
## just below the lip, preventing a one-way drop at the western edge.
static func west_entry_grade(x:float,z:float,h:float)->float:
	if x>-16.0 or x<-32.5 or z<-9.5 or z>10.2:return h
	var points:Array=public_trail()
	var p:=Vector2(x,z)
	var best:=INF;var target:=h
	for i in WEST_ENTRY.size():
		var a:Vector3=points[i];var b:Vector3=points[i+1]
		var u:Vector2=Vector2(a.x,a.y);var v:Vector2=Vector2(b.x,b.y)
		var f:=clampf((p-u).dot(v-u)/maxf(.001,(v-u).length_squared()),0.,1.)
		var dist:=p.distance_to(u.lerp(v,f))
		if dist<best:best=dist;target=lerpf(a.z,b.z,f)
	if best>4.25:return h
	var weight:=1.-smoothstep(1.75,4.25,best)
	target=minf(target,-.065)
	# Match the plaza collider with a tiny rise rather than a vertical lip.
	# The deformation snow covers this narrow buried transition.
	target=lerpf(target,.022,smoothstep(-22.,-20.,x))
	return lerpf(h,target,weight)

const TRAIL_W := 3.6                 # half its width
const OPEN := 30.0                   # how far out the hills ease down to the trail (an open pass)
const CAMP := Vector3(-44.0, -7.6, -13.5)  # a flat clearing off the trail, where somebody's camped (x, y, z)
const CAMP_R := 5.0
const FLOOR := [-196.0, -140.0, -92.0, -36.0, Y]   # (x0, z0, x1, z1, y): the city, and west of it the honey bog
const NORTH_FOOTHILLS := Rect2(-220.0, -194.0, 148.0, 45.0) # overlaps the basin by 1 m
const BANK := 26.0                   # how far the valley floor's edges ease up into the hills (wide: it's open)
const CITY := Rect2(-146.0, -92.0, 52.0, 54.0)       # (x, z, w, d) the walled city
const BOG := Rect2(-213.0, -136.0, 64.0, 96.0)      # (x, z, w, d) the honey bog, round the foot of the cave's cliff
const MOUTH := BeeCavePassage.MOUTH        # western headwall, beyond the honey pools
const CAVE := BeeCavePassage.CHAMBER      # physically beneath the same ridge as the entrance
const CAVE_R := BeeCavePassage.CHAMBER_R

const QUAY_JOINERY := preload("res://scripts/jade_quay_joinery.gd")
const HERITAGE := preload("res://scripts/jade_heritage.gd")
const CONTACT_SNOW := preload("res://scripts/contact_snow.gd")

var gate: Node3D
var houses: Array = []
var turtle: Node3D
var _turtle_ripple: ShaderMaterial
var _turtle_clock := 0.0
var _honey_wake_timer := 0.0
var _queen_pools: Array[MeshInstance3D] = []
var bog: HoneyBog
var tiers: CityTiers
var nest := Vector3.ZERO             # where the Queen Bee sits, on the turtle
var queen_prompt: Label3D
const ROYAL_PATH := preload("res://scripts/bee_latis_path.gd")
const QUEEN_COURT := preload("res://scripts/bee_queen_court.gd")
const CHAMBER_LIGHTS := preload("res://scripts/bee_chamber_lights.gd")
const CHAMBER_FLOOR := preload("res://scripts/bee_chamber_floor.gd")
const CHAMBER_HONEY := preload("res://scripts/bee_chamber_honey.gd")
const CHAMBER_FORMS := preload("res://scripts/bee_chamber_forms.gd")
const CHAMBER_TEXTILES := preload("res://scripts/bee_chamber_textiles.gd")
const CHAMBER_TERRACES := preload("res://scripts/bee_chamber_terraces.gd")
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
	h = _pass_camp_seam(x, z, h)
	return STUMP_WOOD.notch(x,z,NORTH_WARD.grade(x,z,RIVER_MARKET.grade(x,z,_old_town_benches(x,z,lerpf(h, minf(h, MOUTH.y - 0.30), bore)))))



## Blend one coarse HeightMap diagonal at the campsite bend into a shallow
## planar tread. The two adjacent faces had different uphill collision
## normals at this grid boundary. Keep the side banks and lower pass rough.
static func _pass_camp_seam(x: float, z: float, h: float) -> float:
	if x <= -59.0 or x >= -45.5 or z <= -14.0 or z >= 0.0:
		return h
	var center_z := -7.8 + (x + 52.5) * 0.49
	var across := z - center_z
	var length_fade := smoothstep(-59.0, -55.1, x) * (1.0 - smoothstep(-49.7, -45.5, x))
	var width_fade := 1.0 - smoothstep(3.25, 4.9, absf(across))
	var tread := -11.76 + (x + 52.5) * 0.41 + (z + 7.8) * 0.14
	return lerpf(h, tread, length_fade * width_fade)


## Small knuckles of the valley slope hold the oldest house courts.
## Fade them before the gate spine, bridges, and contested alley bends.
static func _old_town_benches(x: float, z: float, h: float) -> float:
	if x < -154.0 or x > -102.5 or z < -93.5 or z > -40.0:
		return h
	var hill := 0.0
	var p := Vector2(x,z)
	for shelf in [Vector4(-142.0,-80.4,5.8,1.20),Vector4(-141.8,-54.7,7.0,1.17),
		Vector4(-135.0,-43.0,3.9,0.52),Vector4(-110.4,-85.6,5.5,0.63)]:
		var q: float = p.distance_to(Vector2(shelf.x,shelf.y))
		hill = maxf(hill, shelf.w * (1.0-smoothstep(shelf.z*0.48,shelf.z,q)))
	return maxf(h, Y + hill) if hill > 0.0 else h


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
	if MedusaHollow.clear(x, z) or GoatShrine.clear(x, z) or CityTiers.clear(x, z) or RIVER_MARKET.clear(x,z):
		return true
	if x > FLOOR[0] - 2.0 and x < FLOOR[2] + 2.0 and z > FLOOR[1] - 2.0 and z < FLOOR[3] + 2.0:
		return true
	var p := Vector2(x, z)
	if p.distance_to(Vector2(CAMP.x, CAMP.z)) < CAMP_R + 1.0:
		return true
	var trail:=public_trail()
	for i in trail.size() - 1:
		var a := Vector2(trail[i].x, trail[i].y); var b := Vector2(trail[i + 1].x, trail[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < TRAIL_W * 1.6:
			return true
	return false


## How far down you can go here before you've fallen off the world (the valley's lower than the town;
## the bee cave's far below everything).
static func fall_limit(at: Vector3) -> float:
	if ROYAL_PATH.inside(at, 3.0):
		return ROYAL_PATH.ORIGIN.y - 8.0
	if BeeCavePassage.protects_fall(at):
		return CAVE.y - 10.0
	if at.y < -150.0 or (at.y<0.0 and preload("res://scripts/jade_bores.gd").contains(at)):                                                   # independent underground spaces, e.g. Jadeite Mine
		return -230.0
	if at.x < -20.0 and at.z > -150.0 and at.z < 10.0 or STUMP_WOOD.has(at.x, at.z):
		return Y - 12.0
	# The forest meets the low northern foothills before they rise to the ridge.
	# The old z=-150 cutoff cuts through solid ground; keep real falls below the basin.
	if NORTH_FOOTHILLS.has_point(Vector2(at.x, at.z)):
		return Y - 12.0
	return -14.0


func build(level) -> Terraces:
	name = "Valley"
	_trail_dressing(level.terrain)
	preload("res://scripts/jade_survey_perch.gd").attach(self, level.terrain)
	_city(level.terrain)
	add_child(RIVER_MARKET.new().build(level.terrain))
	add_child(NORTH_WARD.new().build(level.terrain))
	_forest(level.terrain)
	_mouth(level.terrain)
	_cavern()
	bog = HoneyBog.new().build(level)
	add_child(bog)
	tiers = CityTiers.new().build(level)                               # the city climbing the hill (scripts/city_tiers.gd)
	add_child(tiers)
	return self


## Along the trail down: lantern posts at the bends, a few rocks and pines from the kit, a signpost.
func _trail_dressing(terrain) -> void:
	var buildup := CONTACT_SNOW.new().start(terrain)
	add_child(load("res://scripts/west_pass_guides.gd").new().build(terrain,public_trail(),Vector2(CAMP.x,CAMP.z),TRAIL))
	var seated=load("res://scripts/west_pass_rocks.gd").install(self,terrain,TRAIL,public_trail())
	for row in seated.get_meta("root_records",[]):
		buildup.against_rock(row.root,2.2,int(row.root.x))
	buildup.install(self,"SnowGatheredAtPassBoulders")


# ------------------------------------------------------------------ the city

func _city(field: Terrain = null) -> void:
	var buildup := CONTACT_SNOW.new().start(field) if field else null
	var stone := Mats.jade_slated_wall()
	var x0 := CITY.position.x; var z0 := CITY.position.y; var x1 := CITY.end.x; var z1 := CITY.end.y
	# Keep all four public gates; break the old rectangular outline at the
	# river and wooded corners. The west rampart bends around the oldest lane.
	var walls := [[Vector3(-138.0, Y, z0), Vector3(x1, Y, z0), Vector2(-122.0, -116.0)],
		[Vector3(x1, Y, z0), Vector3(x1, Y, -56.0), Vector2(-78.0, -70.0)],
		[Vector3(x1, Y, -56.0), Vector3(x1, Y, z1), Vector2(-46.0, -40.0)]]
	for w in walls:
		_wall(w[0], w[1], w[2], stone)
	var west := [Vector2(-138.0, z0), Vector2(x0 + 0.8, -86.0), Vector2(x0, -72.0), Vector2(x0 - 0.65, -65.5)]
	for i in west.size() - 1:
		_old_rampart(west[i], west[i + 1], stone, [2.75, 2.9, 2.6][i])
	# The south quay is public waterfront, not a defensive wall. Just the
	# short return where the high southwest bank actually needs a footing.
	_old_rampart(Vector2(x0 - 0.55, -55.7), Vector2(x0 + 2.7, -47.5), stone, 1.08)
	gate = HERITAGE.gateway(7.0,6.0,"JADE VALLEY")
	gate.position = Vector3(x1 + 0.3, Y, -43.0); gate.rotation.y = PI * 0.5
	add_child(gate)
	var north_gate := HERITAGE.gateway(6.0,5.0,"NORTH GATE")
	north_gate.position = Vector3(-119.0, Y, z0 - 0.3)
	add_child(north_gate)
	# Courtyards and little pockets rather than four interchangeable rows.
	# x, z, width, depth, storeys, roof, street-facing angle, base lift, roof profile.
	const PARCELS := [
		[-138.0,-84.4,5.7,4.4,1,"grey",-14.0,1.03,1],
		[-130.8,-86.0,4.3,4.8,2,"green",14.0,0.53,2],
		[-141.0,-76.6,4.2,4.3,1,"red",68.0,1.55,2],
		[-132.6,-76.3,5.2,4.0,2,"grey",-9.0,0.22,1],
		[-110.1,-84.2,6.2,4.4,2,"grey",12.0,0.88,2],
		[-100.9,-85.6,4.8,4.6,1,"green",-16.0,0.06,1],
		[-110.5,-76.4,4.1,3.8,1,"red",177.0,0.11,2],
		[-101.8,-76.9,5.7,3.8,1,"grey",156.0,0.31,1],
		[-139.3,-53.1,5.7,4.5,2,"green",138.0,1.40,2],
		[-130.6,-55.3,4.4,3.6,1,"red",164.0,0.07,1],
		[-135.0,-43.9,5.5,3.8,1,"grey",188.0,0.74,2],
		[-125.5,-46.3,4.1,4.1,2,"grey",-25.0,0.25,1],
		[-111.5,-52.3,5.8,4.5,2,"red",158.0,0.19,1],
		[-103.0,-52.7,4.8,4.1,1,"green",190.0,0.31,2],
		[-108.2,-43.6,5.7,3.9,1,"grey",-7.0,0.09,2],
	]
	var stone_skirt := Mats.jade_slated_wall(true)
	for i in PARCELS.size():
		var p: Array = PARCELS[i]
		var w: float = p[2]
		var d: float = p[3]
		var rise: float = p[7]
		var h: Node3D
		if i in [3, 6, 8, 10, 11, 12, 13, 14]:
			h = QUAY_JOINERY.house(w, d, p[4], (i+1)%3, rise)
		else:
			h = Architecture.house(w, d, p[4], p[5], false, false, true, p[8], i in [1,4])
		h.position = Vector3(p[0], Y + rise, p[1])
		h.rotation.y = deg_to_rad(p[6])
		# Real stepped foundations, not a gap under a lifted house.
		if not i in [3, 6, 8, 10, 11, 12, 13, 14]:
			Architecture._box(h, Vector3(w+0.78,0.19+rise,d+0.78), Vector3(0,0.045-rise*0.5,0), stone_skirt)
		if i in [2, 6, 9, 11, 14]:
			var z: float = d * 0.5 + 0.45
			var canopy := Architecture.roof(w * 0.51, 0.95, 0.40, 0.28, 0.24, Mats.roof(p[5]))
			canopy.position = Vector3(0, 2.76, z)
			h.add_child(canopy)
			for side in [-1.0, 1.0]:
				var brace := Architecture._box(h, Vector3(0.12,0.73,0.12),Vector3(side*w*0.23,2.44,z-0.18),Mats.dark_wood())
				brace.rotation.x = -0.69
		add_child(h)
		houses.append(h)
		if buildup: buildup.against_house(h.transform,w,d,i)
	if buildup: buildup.install(self,"SnowGatheredAtJadeFoundations")
	# West landmark remains. The east tower moves out of the center
	# to give the children a real play court without narrowing the street.
	var pg := Architecture.pagoda(4.5, 5)
	pg.position = Vector3(-138.0, Y, -64.0)
	add_child(pg)
	if field:
		add_child(preload("res://scripts/jade_play_court.gd").new().build(field))
	else:
		var east := Architecture.pagoda(4.5,4)
		east.position=Vector3(-101.8,Y,-69.1)
		add_child(east)
	# Stalls sit in uneven groups along the market, leaving the gate spine open.
	for p in [Vector3(-123.1,Y,-70.8),Vector3(-115.4,Y,-68.4),Vector3(-123.9,Y,-66.7),
		Vector3(-114.9,Y,-60.3),Vector3(-124.0,Y,-58.8),Vector3(-115.3,Y,-55.1)]:
		_stall(p, signf(p.x+119.0))
	for p in [Vector2(-138.2,-69.3),Vector2(-132.4,-61.8),Vector2(-126.7,-63.0),Vector2(-113.8,-66.8),
		Vector2(-101.6,-59.8),Vector2(-122.8,-84.0),Vector2(-123.2,-77.8),Vector2(-121.9,-49.1),Vector2(-113.9,-43.5)]:
		_lantern(Vector3(p.x,Y,p.y))
	_city_laundry(-136.0,-81.3,-78.2)
	_city_laundry(-109.6,-81.7,-79.0)
	_city_laundry(-129.4,-51.8,-48.5)
	QUAY_JOINERY.hang(self)
	add_child(SkyLanterns.new().build(Vector3(-119.0, Y, -64.0)).with_near_spill(1))



## Short straight masonry bays meeting at angles, with a continuous collision line.
func _old_rampart(a: Vector2, b: Vector2, stone: Material, height: float) -> void:
	var d := b - a
	var wall := StaticBody3D.new()
	var center := (a+b)*0.5
	wall.position = Vector3(center.x, Y + height * 0.5, center.y)
	wall.rotation.y = -d.angle()
	var size := Vector3(d.length()+0.62,height,0.94)
	Architecture._box(wall,size,Vector3.ZERO,stone)
	Architecture._box(wall,Vector3(size.x,0.27,1.24),Vector3(0,height*0.5+0.10,0),Mats.roof("grey"))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = size
	cs.shape = box; wall.add_child(cs)
	add_child(wall)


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

func _forest(terrain, north_ward_clear := true) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 909
	var xfs: Array = []
	for k in 120:
		var x := rng.randf_range(BOG.end.x + 4.0, FLOOR[2] - 2.0)            # (the bog's to the west: open)
		var z := rng.randf_range(FLOOR[1] + 3.0, CITY.position.y - 3.0)
		if absf(x - -119.0) < 3.5 or HoneyBog.trail_near(Vector2(x, z), 4.0):
			continue                                                      # both cave approaches stay open
		var s := rng.randf_range(4.5, 9.0)
		var angle := rng.randf() * TAU
		if HoneyBog.wetland_planting(x, z) or (north_ward_clear and NORTH_WARD.clear_forest(Vector2(x,z))):
			continue
		xfs.append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3(s * 0.9, s, s * 0.9)), Vector3(x, Y - 0.2, z)))
	var kit := Terrain.pine_kit()
	if not kit.is_empty():
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			var hh: float = xf.basis.get_scale().y
			xfs[i] = Transform3D(xf.basis.scaled(Vector3.ONE * (kit[1] as float) * 0.95), xf.origin + Vector3.DOWN * hh * 0.04)
	if not kit.is_empty() and Terrain._foliage_cells_supported():
		preload("res://scripts/pine_render_chunks.gd").add_to(self, kit[0], xfs, "Forest", 40.0)
	else:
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
		var z := CITY.position.y - 4.0 - k * 4.4 - (3.0 if k == 0 else 0.0)
		var x := -119.0 + (3.6 if k % 2 else -3.6)
		var y:=Y
		if north_ward_clear and NORTH_WARD.clear_forest(Vector2(x,z)):
			x=-125.6
			y=terrain.ground_y(x,z)
		Kit.place(self, "rocks_d" if k % 3 else "boulders", Vector3(x, y, z), k * 0.7, 2.2, "box")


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
	# The approach is signed at the timber landing. Keep the skyline clear.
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
	var earth := CHAMBER_FLOOR.material()
	fm.mesh = cyl; fm.material_override = earth; fm.position.y = -0.5; floor_.add_child(fm)   # (warm cave rock: no snow down here)
	var fcs := CollisionShape3D.new(); var fcy := CylinderShape3D.new(); fcy.radius = CAVE_R; fcy.height = 1.0
	fcs.shape = fcy; fcs.position.y = -0.5; floor_.add_child(fcs)
	for k in 16:                                                         # leave the south opening to the tunnel
		if k == 4:
			continue
		var a := TAU * k / 16.0
		var wcs := CollisionShape3D.new(); var wb := BoxShape3D.new(); wb.size = Vector3(12.5, 30.0, 2.0)
		wcs.shape = wb; wcs.position = Vector3(cos(a) * (CAVE_R + 0.5), 14.0, sin(a) * (CAVE_R + 0.5)); wcs.rotation.y = -a + PI * 0.5
		if k == 11:
			# Keep the solid wall above and beneath the Old Hive threshold.
			for panel: Vector4 in [Vector4(-4.26,14,3.98,30),Vector4(4.26,14,3.98,30),
					Vector4(0,3.5,4.56,9),Vector4(0,21.5,4.56,15)]:
				var flank := CollisionShape3D.new()
				var block := BoxShape3D.new()
				block.size = Vector3(panel.z,panel.w,2)
				flank.shape = block
				flank.rotation = wcs.rotation
				flank.position = wcs.position + wcs.basis * Vector3(panel.x,panel.y-14,0)
				floor_.add_child(flank)
			wcs.free()
		else:
			floor_.add_child(wcs)
	cave_chamber.add_child(floor_)
	_cavern_shell(c)
	_chamber_threshold_rock(c)
	BeeCaveRockDetails.add_to(cave_chamber, c, CAVE_R + 0.7, CAVE_LAYER, _cave_wall_detail_point)
	var lake := honey_pool(QUEEN_COURT.RADIUS, 0.46, QUEEN_COURT.LAKE_SEED, true)
	lake.position = c + Vector3(0, 0.055, 0)
	CHAMBER_HONEY.set_pool(lake,0,QUEEN_COURT.LAKE_SEED)
	_queen_pools.append(lake)
	cave_chamber.add_child(lake)
	# Reflective side basins carry the scene's honey out to the rock shelves.
	for key in QUEEN_COURT.SIDE_POOLS.size():
		var side: Vector3 = QUEEN_COURT.SIDE_POOLS[key]
		var pond := honey_pool(side.z,0.235,QUEEN_COURT.SIDE_SEED+key)
		pond.name="CaveSideHoney_%d"%key
		pond.position = c + Vector3(side.x,0.035,side.y)
		CHAMBER_HONEY.set_pool(pond,1,QUEEN_COURT.SIDE_SEED+key)
		_queen_pools.append(pond)
		cave_chamber.add_child(pond)
	Liquid.sea(self, func(at: Vector3) -> Array: var deep := cave_honey(at); return ["honey", at.y + deep * 0.35] if deep > 0.1 else [])
	for k in QUEEN_COURT.SPILLS:
		var a := CHAMBER_LIGHTS.honey_angle(k)
		var orient := Vector2(cos(a),sin(a))
		var art_lip := {0:0,2:1,4:3}
		var target: Vector3 = CHAMBER_TERRACES.lip(art_lip[k]) if art_lip.has(k) else CHAMBER_LIGHTS.honey_landing(k)
		var outlet_y := target.y
		var ledge_top := c+target
		var feeder_lands := ledge_top + Vector3(orient.x*1.08,0.20,orient.y*1.08)
		CHAMBER_LIGHTS.install_honey_origin(cave_chamber,c,feeder_lands,k)
		# A weathered ledge interrupts the falling ribbon like the concept.
		# Its wax lip is in front of the rock, so the lower ribbon has a source.
		var ledge_mesh := SphereMesh.new()
		ledge_mesh.radius=0.50; ledge_mesh.height=0.81
		ledge_mesh.radial_segments=10; ledge_mesh.rings=4
		for j in (0 if art_lip.has(k) else 3):
			var rock := MeshInstance3D.new()
			rock.mesh=ledge_mesh; rock.material_override=BeeCaveFacade.stone_material()
			var side := Vector3(-orient.y,0,orient.x)
			rock.position=ledge_top-Vector3.UP*(0.52+j*1.03)+side*(sin(k*3.16+j*1.63)*0.60) + Vector3(orient.x,0,orient.y)*(0.66+j*0.58)
			rock.rotation=Vector3(sin(k+j)*0.12,-a+PI*0.5,j*0.065)
			rock.scale=Vector3(3.62-j*0.45,1.30+j*0.37,2.46+j*0.22)
			cave_chamber.add_child(rock)
		var lip := honey_pool(1.54,0.16,53+k)
		lip.position=ledge_top+Vector3.UP*0.075+Vector3(orient.x*0.28,0,orient.y*0.28)
		lip.scale=Vector3(0.75,1.0,0.75)
		CHAMBER_HONEY.set_pool(lip,3,53+k)
		cave_chamber.add_child(lip)
		for step in 3:
			var streak := honey_pool(0.49+float(step)*0.08,0.12,104+k*3+step)
			streak.position=ledge_top+Vector3(orient.x,0.18,orient.y)*(1.07-float(step)*0.41)
			CHAMBER_HONEY.set_pool(streak,3,104+k*3+step)
			cave_chamber.add_child(streak)
		var drip_top := ledge_top-Vector3(orient.x,0.12,orient.y)*0.84
		var f := _honey_fall(drip_top,outlet_y-0.09,0.91+float(k%3)*0.18,a)
		f.name="HoneyOverflowFromLedge_%d"%k
		cave_chamber.add_child(f)
		var puddle_at := QUEEN_COURT.spill_at(k)
		var foot := c + Vector3(puddle_at.x, 0.05, puddle_at.y)
		var puddle := honey_pool(QUEEN_COURT.SPILL_RADIUS, 0.36, 71 + k)
		puddle.position = foot - Vector3(0, 0.025, 0)
		CHAMBER_HONEY.set_pool(puddle,2,71+k)
		_queen_pools.append(puddle)
		cave_chamber.add_child(puddle)
		WaterFx.splash(cave_chamber, foot + Vector3(0, 0.24, 0), 2.4, "honey", Vector3(-cos(a), 0, -sin(a)), k == 0)
		CHAMBER_HONEY.install_bounce(cave_chamber,foot,a,k)
	# the turtle, on its back in the middle of the lake, and the nest on its belly
	var path := "res://assets/models/props/turtle_rigged.glb" if ResourceLoader.exists("res://assets/models/props/turtle_rigged.glb") else "res://assets/models/props/turtle.glb"
	if ResourceLoader.exists(path):
		turtle = (load(path) as PackedScene).instantiate()
		turtle.scale = Vector3(9.0, 7.50, 9.0)
		turtle.position = c + Vector3(0, -0.75, 0)
		turtle.rotation.y = PI * 0.25
		preload("res://scripts/bee_colossus_turtle.gd").apply_to(turtle)
		cave_chamber.add_child(turtle)
		QUEEN_COURT.decorate_turtle(turtle)
		CHAMBER_TEXTILES.decorate_turtle(turtle)
		_turtle_ripple = CHAMBER_BASIN.add_contact(cave_chamber,c,lake)
	# The route and standing platform work even if a model has not imported.
	var tb := StaticBody3D.new(); tb.name = "TurtleStandingSurface"; tb.position = c
	var tcs := CollisionShape3D.new(); var tcy := CylinderShape3D.new(); tcy.radius = 6.0; tcy.height = QUEEN_COURT.COURT_HEIGHT
	tcs.shape = tcy; tcs.position.y = QUEEN_COURT.COURT_HEIGHT*0.5; tb.add_child(tcs)
	cave_chamber.add_child(tb)
	QUEEN_COURT.build_ramp(cave_chamber,c)
	nest = c + Vector3(0, QUEEN_COURT.COURT_HEIGHT+0.53, 0)                                        # (on top of the belly: walk right up to her)
	queen_prompt = QUEEN_COURT.dress(cave_chamber,c,nest)
	# The concept uses a rough timber crossing, not a courtyard arch. Keep
	# exit wayfinding along the shore, low enough not to cut across the reveal.
	var marker := Node3D.new()
	marker.name="CaveReturnTrailMarker"
	marker.position=c+Vector3(2.35,0.0,15.84)
	marker.rotation.y=-0.20
	cave_chamber.add_child(marker)
	Architecture._box(marker,Vector3(0.16,1.82,0.16),Vector3(0.0,0.91,0.0),Mats.dark_wood())
	Architecture._box(marker,Vector3(1.03,0.29,0.10),Vector3(0.15,1.60,0.03),Mats.wood())
	var way := Label3D.new()
	way.text = "WAY OUT"
	way.font_size = 48
	way.pixel_size = 0.0036
	way.outline_size = 7
	way.modulate = Color(1.0,0.87,0.58)
	way.position = Vector3(0.16,1.60,0.087)
	marker.add_child(way)
	_cave_mood(c)
	CHAMBER_LIGHTS.install(cave_chamber,c)
	CHAMBER_FLOOR.dress(cave_chamber,c)
	CHAMBER_TERRACES.dress(cave_chamber,c)
	CHAMBER_FORMS.dress(cave_chamber,c)
	CHAMBER_TEXTILES.dress(cave_chamber,c)
	preload("res://scripts/bee_chamber_rear.gd").dress(cave_chamber,c,QUEEN_COURT.REAR_FORK)
	var bell_anchors := PackedVector3Array()
	for mark: Vector2 in CHAMBER_BELLS.MARKS:
		bell_anchors.append(_roof_vertex(c,int(mark.x),int(mark.y),25,68))
	CHAMBER_BELLS.new().hang(cave_chamber,bell_anchors)
	CHAMBER_FEEDERS.dress(cave_chamber,c,lake)
	_mark_bee_cave_lighting(cave_chamber)
	var gate := preload("res://scripts/bee_latis_gate.gd").new()
	gate.name = "GrandBeeLatisGate"
	gate.position = ROYAL_PATH.ORIGIN
	gate.rotation.y = ROYAL_PATH.YAW
	cave_chamber.add_child(gate)


## The cave's own light, like the concept: no sun down here (the cave is on its own light layer, CAVE_LAYER,
## which the sun leaves alone), a warm golden fill, shafts of daylight falling from cracks in the roof with dust
## turning in them, and a low golden haze over the floor. The honey glows on its own.
const CAVE_LAYER := 2
const CHAMBER_BASIN := preload("res://scripts/bee_chamber_basin.gd")
const CHAMBER_FEEDERS := preload("res://scripts/bee_chamber_feeders.gd")
const CHAMBER_BELLS := preload("res://scripts/bee_chamber_bells.gd")
## The turtle's alive (just very relaxed): a slow breath, a gentle rock on its shell.
func _process(dt: float) -> void:
	_update_cave_honey_wakes(dt)
	if turtle == null:
		return
	_turtle_clock = fposmod(_turtle_clock + dt, 900.0)
	# The enormous sleeper breathes roughly every twenty seconds. Only the
	# artwork moves; the walkable belly, stairs and throne remain stable.
	var breathe := sin(_turtle_clock * 0.31)
	turtle.scale = Vector3(9.0 + breathe * 0.15, 7.50 + breathe * 0.16, 9.0 + breathe * 0.12)
	turtle.position.y = CAVE.y - 0.75 + breathe * 0.11
	turtle.rotation.z = sin(_turtle_clock * 0.18) * 0.038
	turtle.rotation.x = sin(_turtle_clock * 0.14) * 0.029
	if _turtle_ripple:
		_turtle_ripple.set_shader_parameter("turtle_time", _turtle_clock)


static func cave_honey(at: Vector3) -> float:
	return QUEEN_COURT.mud_factor(at,CAVE)


# Use the same sticky-volume checks as movement so the boards never make
# phantom wake rings. Refresh slowly; the material animates the rings itself.
func _update_cave_honey_wakes(dt: float) -> void:
	if _queen_pools.is_empty():
		return
	_honey_wake_timer -= dt
	if _honey_wake_timer > 0.0:
		return
	_honey_wake_timer = 0.11
	var game := get_tree().root.get_node_or_null("Main")
	if game == null or not game.is_playing():
		return
	var swimmers: Array[Vector4] = []
	for p: Pet in game.all_pets():
		if p.puppet or p.fainted or p.global_position.y > CAVE.y+0.73:
			continue
		var wet := cave_honey(p.global_position)
		if wet > 0.10:
			var speed := Vector2(p.velocity.x,p.velocity.z).length()
			var strength := wet*clampf(speed*0.29,0.08,1.0)
			swimmers.append(Vector4(p.global_position.x,p.global_position.z,strength,0.0))
	for pool: MeshInstance3D in _queen_pools:
		var best := Vector4.ZERO
		var best_distance := INF
		for w: Vector4 in swimmers:
			var d := Vector2(pool.position.x-w.x,pool.position.z-w.y).length_squared()
			if d < best_distance:
				best=w
				best_distance=d
		pool.set_instance_shader_parameter("wade",best if best_distance < 182.0 else Vector4.ZERO)



func _cave_mood(c: Vector3) -> void:
	# Leave the spaces between the practical pools dark. This fill is only
	# a tiny bounce off the lake, not a light illuminating the entire cavern.
	var fill := OmniLight3D.new()
	fill.name = "SoftBasinBounce"
	fill.light_color = Color(1.0, 0.69, 0.36)
	fill.light_energy = 0.16
	fill.omni_range = 19.0
	fill.omni_attenuation = 1.05
	fill.position = c + Vector3(0, 8.5, 0)
	cave_chamber.add_child(fill)
	var haze := CPUParticles3D.new()
	haze.name = "LowTransparentAmberHaze"
	haze.amount = 24
	haze.lifetime = 10.0
	haze.preprocess = 7.0
	haze.randomness = 0.38
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	haze.emission_ring_radius = 19.0
	haze.emission_ring_inner_radius = 6.0
	haze.emission_ring_height = 0.34
	haze.emission_ring_axis = Vector3.UP
	haze.direction = Vector3(0.86,0.06,-0.48)
	haze.spread = 21.0
	haze.gravity = Vector3(0.012,0.001,-0.006)
	haze.initial_velocity_min = 0.045
	haze.initial_velocity_max = 0.16
	haze.scale_amount_min = 1.7
	haze.scale_amount_max = 3.5
	var ramp := Gradient.new()
	ramp.set_color(0,Color(0.76,0.60,0.40,0.0))
	ramp.add_point(0.28,Color(0.81,0.64,0.44,0.105))
	ramp.add_point(0.67,Color(0.68,0.53,0.37,0.058))
	ramp.set_color(3,Color(0.68,0.53,0.37,0.0))
	haze.color_ramp = ramp
	var q := QuadMesh.new()
	q.size = Vector2(2.65,0.66)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = WaterFx._soft_dot()
	mat.vertex_color_use_as_albedo = true
	q.material = mat
	haze.mesh = q
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.position = c + Vector3(0, 0.77, 0)
	cave_chamber.add_child(haze)

## Put everything of the cave's (all of [node]'s pictures down at cave depth) on the cave's light layer.
static func cave_layers(node: Node) -> void:
	for v in node.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if vi.global_position.y < -150.0 and not (vi is Light3D):
			vi.layers = 1 << (CAVE_LAYER - 1)


static func _mark_bee_cave_lighting(node: Node) -> void:
	if node is Light3D:
		(node as Light3D).light_cull_mask = CAVE_LAYER | (1 if node.has_meta("lit_characters") else 0)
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
	const RINGS := 25
	const SIDES := 68
	for ring in RINGS:
		for side in SIDES:
			var p := _roof_vertex(center, ring, side, RINGS, SIDES)
			var q := _roof_vertex(center, ring, side + 1, RINGS, SIDES)
			var r := _roof_vertex(center, ring + 1, side, RINGS, SIDES)
			var t := _roof_vertex(center, ring + 1, side + 1, RINGS, SIDES)
			_emit_cavern_roof(st,p,q,r,center)
			_emit_cavern_roof(st,q,t,r,center)
	for side in SIDES:
		var a := (float(side) + 0.5) * TAU / SIDES
		var inside_notch := absf(a - PI * 0.5) < 0.17
		var q := _roof_vertex(center, RINGS, side, RINGS, SIDES)
		var r := _roof_vertex(center, RINGS, side + 1, RINGS, SIDES)
		# At the south notch the tunnel is above the chamber floor, not at
		# its base. Keep the below-tread backing, but no skirt across the tunnel.
		if inside_notch:
			q.y=minf(q.y,BeeCavePassage.floor_at_z(q.z)-.30)
			r.y=minf(r.y,BeeCavePassage.floor_at_z(r.z)-.30)
		var p := Vector3(q.x,center.y-.38,q.z)
		var t := Vector3(r.x,center.y-.38,r.z)
		for v: Vector3 in [p, q, t, q, r, t]:
			st.set_uv(Vector2(v.x + v.y * 0.36, v.z + v.y * 0.4) * 0.27)
			st.add_vertex(v)
	st.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "CarvedCavernShell"
	shell.mesh = st.commit()
	shell.material_override = CHAMBER_FORMS.material()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	cave_chamber.add_child(shell)


## The descending tunnel and chamber dome overlap at the south rim.
## The continuous tunnel already supplies the ceiling in this collar; avoid
## drawing the back of the independent chamber shell through its passage.
static func _emit_cavern_roof(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,center:Vector3)->void:
	if ROYAL_PATH.behind_arch((a+b+c)/3.0):
		return
	var bank_z:=center.z+CAVE_R
	var near:=minf(a.z,minf(b.z,c.z))
	var far:=maxf(a.z,maxf(b.z,c.z))
	var low_x:=minf(a.x,minf(b.x,c.x))
	var high_x:=maxf(a.x,maxf(b.x,c.x))
	if far>bank_z-6.0 and near<bank_z+2.7 and low_x<center.x+7.2 and high_x>center.x-4.1:
		var low_y:=minf(a.y,minf(b.y,c.y))
		var high_y:=maxf(a.y,maxf(b.y,c.y))
		if high_y>BeeCavePassage.floor_at_z(near)-.16 and low_y<BeeCavePassage.floor_at_z(far)+BeeCavePassage.ROOF_H+.22:
			return
	CHAMBER_LIGHTS.cut_roof_triangle(st,[a,b,c],center)


## Seal the unused shoulders of the former broad chamber notch. The actual
## tunnel is only 6.56 m wide; the headroom and physical center stay open.
func _chamber_threshold_rock(c: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "ChamberEntranceShoulders"
	body.position = c
	cave_chamber.add_child(body)
	var stone := BeeCaveFacade.stone_material()
	for side in [-1.0,1.0]:
		var at := Vector3(7.85*side,2.5,29.6)
		var cs := CollisionShape3D.new()
		var form := BoxShape3D.new(); form.size=Vector3(7.7,8.3,3.2)
		cs.shape=form; cs.position=at
		body.add_child(cs)
		for k in 4:
			var b := SphereMesh.new()
			b.radius=0.52; b.height=0.84; b.radial_segments=9; b.rings=5
			var rock := MeshInstance3D.new()
			rock.mesh=b; rock.material_override=stone
			rock.position=Vector3((6.6+0.79*k)*side,1.85+k*1.32,29.7+sin(k*1.34)*0.8)
			rock.scale=Vector3(5.2+k*0.42,5.8,4.4+k*0.53)
			rock.rotation=Vector3(0.13*sin(k+side),0.36*k,side*-0.14)
			body.add_child(rock)
	# The tunnel owns the arch above the lane. The two side shoulders
	# above remain, without a second decorative stone bridging the corridor.


static func _roof_vertex(c: Vector3, ring: int, side: int, rings: int, sides: int) -> Vector3:
	var t := float(ring) / rings
	var a := float(side % sides) * TAU / sides
	var rough := sin(a * 7.0 + t * 8.3) * 0.54 + cos(a * 13.0 - t * 4.0) * 0.31
	var r := (CAVE_R + 0.7 + rough * t) * t
	var h := 6.4 + sqrt(maxf(0.0, 1.0 - t * t)) * 14.6 + rough * (0.32 + t * 0.94)
	var flat := Vector2(cos(a)*r,sin(a)*r)
	return c+Vector3(flat.x,h+CHAMBER_FORMS.ceiling_delta(flat,t),flat.y)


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
	var strands := [[w*0.32,0.0,1.0,0.41]]
	var tails := rng.randi_range(1,4)
	for j in tails:
		var sgn := -1.0 if j%2==0 else 1.0
		strands.append([w*rng.randf_range(0.075,0.18),sgn*w*rng.randf_range(0.31,0.83),
			rng.randf_range(0.37,0.92),rng.randf_range(0.25,0.54)])
	for strand in strands:
		var tube := MeshInstance3D.new(); var cm := CylinderMesh.new()       # a round rope of honey
		var len: float = h * strand[2]
		cm.height = len; cm.top_radius = strand[0]; cm.bottom_radius = strand[0]
		cm.radial_segments = 14; cm.rings = 48; cm.cap_top = false
		tube.mesh = cm
		CHAMBER_HONEY.set_stream(tube,len,rng.randf()*12.0,strand[2] < 1.0)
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
static func honey_pool(radius: float, depth: float, seed_: int, chamber_main := false) -> MeshInstance3D:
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
			var edge := CHAMBER_BASIN.outline(a) if chamber_main else 0.91 + 0.07 * sin(3.0 * a + phase) + 0.035 * sin(7.0 * a - phase)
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
render_mode cull_back, depth_draw_always;
#include "res://shaders/world_honey_optics.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
instance uniform float shift = 0.0;
instance uniform float len = 0.0;
instance uniform float lands = 1.0;                 // 1: it reaches the floor and piles out; 0: it hangs, ending in a drop
instance uniform float is_pool = 0.0;
instance uniform float pool_depth = 0.0;
varying float glob;
varying float body;
varying float wet_edge;
varying vec2 pool_pos;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	glob = 0.0;
	body = COLOR.r;
	wet_edge = COLOR.g;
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
		VERTEX.y += (wob - 0.5) * 0.026 * smoothstep(0.0, 1.0, VERTEX.y + 0.5);
		glob = wob;
	}
}
void fragment() {
	float fres = pow(1.0-clamp(dot(NORMAL, VIEW),0.0,1.0),2.8);
	float drift = honey_fold(pool_pos*.82+vec2(shift),TIME*.52);
	float mound = smoothstep(.12,.85,body);
	float outer = smoothstep(.54,.98,wet_edge);
	float stream = len;
	float seam = pow(.5+.5*sin(pool_pos.x*18.0+pool_pos.y*14.0+drift*1.8),7.0);
	float optical = is_pool>.5 ? mix(.43+.79*mound,.14,outer)
		: (stream>.001 ? .32+.74*glob : .68+drift*.32);
	float clear = honey_transmission(optical,fres)*(is_pool>.5 ? .21+.40*outer : .52);
	float streak = pow(max(0.0,1.0-abs(NORMAL.x-.29)*1.72),8.0)*(.28+.72*drift);
	ALBEDO = honey_body(optical,outer*.63+fres*.44)*(1.0-clear);
	EMISSION = vec3(.85,.38,.059)*(.052+.07*seam+.09*fres)
		+honey_cream_light(streak*.155+seam*.063)
		+textureLod(honey_scene,SCREEN_UV,0.0).rgb*honey_filter(optical)*clear;
	ROUGHNESS = mix(.25,.09,streak*.70+fres*.21);
	SPECULAR = .59;
	CLEARCOAT = .42;
	CLEARCOAT_ROUGHNESS = .20;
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
