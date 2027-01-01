extends Node3D
class_name Valley
## The other side of the mountain. A road leaves the town plaza westward and winds through a pass in the hills down to
## Jade Valley (scripts/world/jade_valley.gd: the walled town, its river and its hill), beyond it the honey bog
## (scripts/honey_bog.gd), and at the foot of the far mountainside the mouth of the bee cave. Inside (a cavern of its own):
## honey running down the walls into a golden lake, glowing mushrooms, and the great upside-down turtle with the Queen
## Bee's nest on its belly.

# The way down isn't built, it's the land: a trail winding down the pass from the plaza, and the valley
# floor, both shaped into the terrain (see shape()). Trail points: (x, z, height).
const STUMP_WOOD := preload("res://scripts/world/stump_wood.gd")
const CANYON := preload("res://scripts/world/canyon_land.gd")
const FALLS := preload("res://scripts/world/falls_land.gd")
const OLD_HOLLOW := preload("res://scripts/world/old_hollow.gd")
const JADE := preload("res://scripts/world/jade_valley.gd")        # the walled town on the valley's floor

const Y := -32.0                     # well down below the town: you look out over it from the pass
const TRAIL := [Vector3(-17.0, -5.0, 0.0), Vector3(-30.0, -1.8, -3.0), Vector3(-42.0, -3.5, -7.0), Vector3(-53.0, -8.0, -12.0),
	Vector3(-61.0, -18.0, -17.6), Vector3(-66.2, -30.4, -23.6), Vector3(-69.2, -37.6, -26.9), Vector3(-74.0, -43.7, -29.2), Vector3(-78.6, -45.8, -30.7), Vector3(-86.0, -49.0, -32.0)]
# Out of the square by the west gate, on Lantern Town's own road (lantern_land.gd), and round to the hillside.
const WEST_ENTRY := [Vector3(-9.5,.95,0.), Vector3(-13.,1.1,-.11), Vector3(-17.3,1.5,-.44), Vector3(-21.7,2.0,-.61),
	Vector3(-25.,.6,-1.3), Vector3(-27.5,-.6,-2.15)]
static var _public_trail:Array=[]
static func public_trail()->Array:
	if _public_trail.is_empty():
		# down the pass, then over the stone bridge to the East Gate (jade_land.gd's own road from x = -80 on; wide round the bridge's corner post)
		_public_trail=pass_trail()+[Vector3(-83.6,-48.2,-31.9),Vector3(-83.8,-52.,-31.9),Vector3(-83.2,-55.8,-31.4),Vector3(-84.2,-57.4,-31.2),Vector3(-94.,-57.5,-31.4),Vector3(-100.6,-57.5,-31.55)]
	return _public_trail

## The part of it that's on the old land: from the plaza to where Jade Valley's own ground begins.
static func pass_trail()->Array: return WEST_ENTRY+TRAIL.slice(1,TRAIL.size()-1)+[Vector3(-81.4,-46.6,-31.6)]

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
const BOG := Rect2(-213.0, -136.0, 64.0, 96.0)      # (x, z, w, d) the honey bog, round the foot of the cave's cliff
const MOUTH := BeeCavePassage.MOUTH        # western headwall, beyond the honey pools
const CAVE := BeeCavePassage.CHAMBER      # physically beneath the same ridge as the entrance
const CAVE_R := BeeCavePassage.CHAMBER_R


var turtle: Node3D
var bog: HoneyBog
var jade: Node3D                      # world/jade_valley.gd: made["GoldenHall"], land
var nest := Vector3.ZERO             # where the Queen Bee sits, on the turtle
var queen_prompt: Label3D
const ROYAL_PATH := preload("res://scripts/bee_latis_path.gd")
const QUEEN_CAVE := preload("res://scripts/world/queen_cave.gd")
var cave_entry := Vector3.ZERO
var mouth_area: Area3D
var cave_chamber: Node3D
var cave_shelter: CaveShelter
var _cave_seen_slots := {}
const HOME_INTEREST:=preload("res://scripts/world/home_lowland_interest.gd")
const HOME_EYES:=preload("res://scripts/world/sky_point_interest.gd")
var _home_loading:=false
var cold_bog_qa:Node
var cold_jade_qa:Node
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
	h = HoneyBog.shape(x, z, GoatShrine.shape(x, z, OLD_HOLLOW.shape(x, z, _sculpt_jade_headwall(x, z, h))))
	# Keep the portal bore dry and below its own floor. Rock wraps the north face,
	# but the game still uses the same cave interior and the same dark passage.
	var across := absf(x - MOUTH.x)
	var bore := (1.0 - smoothstep(2.39, 3.30, across)) * smoothstep(MOUTH.z - 12.7, MOUTH.z - 11.1, z) * (1.0 - smoothstep(MOUTH.z - 0.65, MOUTH.z + 0.12, z))
	h = _pass_camp_seam(x, z, h)
	return STUMP_WOOD.notch(x,z,lerpf(h, minf(h, MOUTH.y - 0.30), bore))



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


## The rock above Jade Valley, east of where its own land ends (jade_land.gd): a broken apron under a high headwall, with two
## clefts that run down into it.
static func _sculpt_jade_headwall(x: float, z: float, h: float) -> float:
	h = _headwall(x, z, h)
	if x >= -86.0 and x < -56.0 and z > -100.0 and z < -48.0:                        # (the same steps as Jade's hill, where its land stops)
		return lerpf(h, JADE.LAND._steps(Vector2(x, z)), (1.0 - smoothstep(0.0, 6.0, maxf(-94.0 - z, z + 54.0))) * smoothstep(-86.0, -81.0, x))
	if x < -56.0 or x > -48.0 or z < -100.0 or z > -48.0: return h
	return lerpf(h, maxf(h, Y + 13.5), (1.0 - smoothstep(0.0, 6.0, maxf(-94.0 - z, z + 54.0))) * (1.0 - smoothstep(0.0, 8.0, x + 56.0)))


static func _headwall(x: float, z: float, h: float) -> float:
	if x < -86.0 or x >= -23.0 or z <= -147.0 or z >= -44.0 or h < -16.5:
		return h
	# High, steep rock beyond the north annexes takes a separate slanting
	# break. Keep the cliff foot and the pockets supporting the annexes.
	var north_wall := smoothstep(-147.0, -131.0, z) * (1.0 - smoothstep(-103.5, -96.0, z))
	north_wall *= smoothstep(-86.0, -78.4, x) * (1.0 - smoothstep(-65.7, -59.5, x))
	north_wall *= smoothstep(0.0, 15.0, h) * (1.0 - smoothstep(51.0, 64.0, h))
	var hood := z + h * 0.33
	var drape := 1.0 - smoothstep(1.3, 10.2, absf(hood + 109.0 + sin(x * 0.55) * 1.2))
	var split := 1.0 - smoothstep(0.85, 7.5, absf(hood + 88.0))
	var seam := x + h * 0.15 + sin(z * 0.32) * 1.8
	var lip := 1.0 - smoothstep(1.0, 4.4, absf(seam + 73.0))
	h -= north_wall * (22.0 * drape + 16.0 * split) * (1.0 - 0.70 * lip)
	var flank := smoothstep(-139.0, -118.0, z) * (1.0 - smoothstep(-60.0, -44.0, z))
	# The northern buildings, their stairs, and the z-aligned town terraces
	# stay outside the footprint. Higher rock wraps their shoulders.
	var north := 1.0 - smoothstep(-115.5, -109.0, z)
	var edge := lerpf(-56.25, -81.0, north)
	if x <= edge:
		return h
	var uphill := x - edge
	var fade := flank * (1.0 - smoothstep(-36.0, -23.0, x))
	fade *= lerpf(1.0, smoothstep(1.0, 9.0, uphill), north)
	# Angular lobes vary the width and height of two dipping stone benches.
	# Two diagonal drainage clefts key into the rock without reaching the
	# upper stair, dividing the benches into unequal parts.
	var f := z + 87.0
	var spur_a := maxf(0.0, 1.0 - absf(f + 13.0 + 0.28 * uphill) / 12.0)
	var spur_b := maxf(0.0, 1.0 - absf(f - 15.5 - 0.22 * uphill) / 11.0)
	var gully_a := 1.0 - smoothstep(0.45, 5.75, absf(f + 2.0 - 0.29 * uphill))
	var gully_b := 1.0 - smoothstep(0.70, 5.40, absf(f + 22.5 + 0.23 * uphill))
	var crooked := 1.45 * sin(z * 0.24) + 0.64 * sin(z * 0.56)
	var slope := uphill + 3.5 * spur_a + 2.9 * spur_b - 2.25 * gully_a + crooked
	var stone := -16.8 + 13.5 * smoothstep(0.6, 5.1, slope)
	stone += 15.0 * smoothstep(7.0, 10.9, slope + crooked * 0.55)
	stone += 27.0 * smoothstep(12.4, 19.0, slope - 1.5 + f * 0.058)
	stone += 35.0 * smoothstep(18.4, 30.5, slope)
	var in_wall := smoothstep(2.0, 8.0, uphill) * (1.0 - smoothstep(21.0, 31.0, uphill))
	stone -= (8.9 * gully_a + 7.1 * gully_b) * in_wall
	stone += (6.1 * spur_a + 5.6 * spur_b) * in_wall
	return lerpf(h, minf(h, maxf(-16.8, stone)), fade)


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
	if OLD_HOLLOW.clear(x, z) or GoatShrine.clear(x, z) or JADE.LAND.covers(x, z):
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
	# The deep mine is an independent vertical world layer. The surface
	# chasm and waterfall lost() tests intentionally describe horizontal
	# footprints, so classify underground actors before using those tests.
	# The original underground lethal plane stays at -230.
	if at.y < -150.0:
		return -230.0
	if CANYON.lost(at): return CANYON.fall_limit(at)                       # (a long way down, the chasm: it isn't over till you're near the bottom)
	if FALLS.lost(at): return FALLS.fall_limit(at)                         # (and the gorge at Two Falls Camp, the same)
	if ROYAL_PATH.inside(at, 3.0):
		return ROYAL_PATH.ORIGIN.y - 8.0
	if BeeCavePassage.protects_fall(at):
		return CAVE.y - 10.0
	if at.y<0.0 and preload("res://scripts/jade_bores.gd").contains(at):                                                   # independent underground spaces, e.g. Jadeite Mine
		return -230.0
	if at.x < -20.0 and at.z > -150.0 and at.z < 10.0 or STUMP_WOOD.has(at.x, at.z):
		return Y - 12.0
	# The forest meets the low northern foothills before they rise to the ridge.
	# The old z=-150 cutoff cuts through solid ground; keep real falls below the basin.
	if NORTH_FOOTHILLS.has_point(Vector2(at.x, at.z)):
		return Y - 12.0
	return -14.0


func build(level, cave_artifact: Resource = null, cave_host_verified := false, stream_options:Dictionary={}, spawn_interest:Dictionary={},cold_bog_sites:Dictionary={},cold_jade_site:Dictionary={},certified_permit:RefCounted=null,source_native_review_context:RefCounted=null) -> Node3D:
	name = "Valley"
	# Distinct source-only review context never becomes a package permit.
	var regional_context:RefCounted=certified_permit if source_native_review_context==null else source_native_review_context
	var ambiguous_context:=certified_permit!=null and source_native_review_context!=null
	if ambiguous_context:
		for region in ["bog","jade"]:
			load("res://scripts/world/cold_region_query_qa.gd").remove_certified(region,certified_permit)
			load("res://scripts/world/cold_region_query_qa.gd").remove_review(region,source_native_review_context)
	_trail_dressing(level.terrain)
	preload("res://scripts/jade_survey_perch.gd").attach(self, level.terrain)
	var defer_detail:bool=HOME_INTEREST.may_defer(spawn_interest,stream_options)
	if not ambiguous_context and not cold_jade_site.is_empty() and (regional_context!=null or OS.is_debug_build() and not OS.has_feature("template")):
		cold_jade_qa=load("res://scripts/world/bound_jade_owner_qa.gd").new()
		if not cold_jade_qa.configure(level,self,cold_jade_site,regional_context):
			if certified_permit!=null:load("res://scripts/world/cold_region_query_qa.gd").remove_certified("jade",certified_permit)
			if source_native_review_context!=null:load("res://scripts/world/cold_region_query_qa.gd").remove_review("jade",source_native_review_context)
			cold_jade_qa.free();cold_jade_qa=null
		else:
			cold_jade_qa.name="OriginalJadeColdCertified" if certified_permit!=null else ("OriginalJadeColdNativeReview" if source_native_review_context!=null else "OriginalJadeColdSourceQA");add_child(cold_jade_qa)
	if not is_instance_valid(cold_jade_qa):
		jade = JADE.new().build(level,stream_options,defer_detail)
		add_child(jade)
	_cavern(cave_artifact,cave_host_verified,spawn_interest,defer_detail or is_instance_valid(cold_jade_qa))
	if not ambiguous_context and not cold_bog_sites.is_empty() and (regional_context!=null or OS.is_debug_build() and not OS.has_feature("template")):
		cold_bog_qa=load("res://scripts/world/bound_bog_owner_qa.gd").new()
		if not cold_bog_qa.configure(level,self,cold_bog_sites,regional_context):
			if certified_permit!=null:load("res://scripts/world/cold_region_query_qa.gd").remove_certified("bog",certified_permit)
			if source_native_review_context!=null:load("res://scripts/world/cold_region_query_qa.gd").remove_review("bog",source_native_review_context)
			cold_bog_qa.free();cold_bog_qa=null
		else:
			cold_bog_qa.name="OriginalBogColdCertified" if certified_permit!=null else ("OriginalBogColdNativeReview" if source_native_review_context!=null else "OriginalBogColdSourceQA");add_child(cold_bog_qa)
	if not is_instance_valid(cold_bog_qa):
		bog = HoneyBog.new().build(level,stream_options,defer_detail)
		add_child(bog)
	set_process(home_detail_pending())
	return self


func home_detail_pending()->bool:
	return (is_instance_valid(bog) and bog.home_detail_pending()) or (is_instance_valid(jade) and jade.home_detail_pending())

func _home_detail_step()->void:
	# The hidden path first enters the Bog. Publish its original town first,
	# then Jade's screened hill district; only one original house per frame.
	if is_instance_valid(bog) and bog.home_detail_pending():bog.home_detail_step()
	elif is_instance_valid(jade) and jade.home_detail_pending():jade.home_detail_step()
	if not home_detail_pending():set_process(false)

func ensure_home_lowland_arrival(at:Vector3)->void:
	if is_instance_valid(cold_bog_qa) and (not at.is_finite() or cold_bog_qa.requires_arrival(at)):cold_bog_qa.request()
	if is_instance_valid(cold_jade_qa) and (not at.is_finite() or cold_jade_qa.requires_arrival(at)):cold_jade_qa.request()
	# Unexpected explicit arrival outside the home envelope: native complete
	# detail before transport applies its existing destination. Ground and
	# checkpoint support were never removed.
	if is_instance_valid(cave_chamber):cave_chamber.ensure_room_arrival(at)
	if is_instance_valid(bog) and is_instance_valid(bog.cave):bog.cave.ensure_picture_arrival(at)
	if HOME_INTEREST.inside(at):return
	while home_detail_pending():_home_detail_step()

func _process(_dt:float)->void:
	if not home_detail_pending():set_process(false);return
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	# Ordinary LAN starts complete (host/guest excluded by spawn interest).
	# If a local game later becomes a network session, hydrate before continuing.
	if (is_instance_valid(host.net) and host.net.mode!=0) or not HOME_INTEREST.FINE.lite or not HOME_INTEREST.FINE.plain_materials() or HOME_INTEREST.FINE.handheld!=1:
		ensure_home_lowland_arrival(Vector3.INF);return
	var points:Array[Vector3]=[]
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant:points.append(pet.global_position)
	for cam in HOME_EYES.cameras(host):points.append(cam.global_position)
	for at in points:
		if not HOME_INTEREST.inside(at,true):ensure_home_lowland_arrival(at);return
		if not HOME_INTEREST.inside(at):_home_loading=true
	if _home_loading:_home_detail_step()


## The pass (world/pass_land.gd is its ground, docs/west-pass.md), and along the way down lantern posts at the bends.
func _trail_dressing(terrain) -> void:
	add_child(load("res://scripts/world/pass_place.gd").new().build(null))
	add_child(load("res://scripts/west_pass_guides.gd").new().build(terrain,pass_trail(),Vector2(CAMP.x,CAMP.z),TRAIL))


# ------------------------------------------------------------------ the bee cave

## The Queen's cave, all of it (world/queen_cave.gd), what covers you in it, who notices you've come, and the sealed gate at the back.
const CAVE_LAYER := 2
func _cavern(cave_artifact: Resource = null, cave_host_verified := false, spawn_interest:Dictionary={},cold_room:=false) -> void:
	cave_chamber = QUEEN_CAVE.build(cave_artifact,cave_host_verified,spawn_interest,cold_room); add_child(cave_chamber); turtle = cave_chamber.turtle; nest = CAVE + QUEEN_CAVE.nest(); queen_prompt = cave_chamber.prompt
	var points := BeeCavePassage.centerline(); points.append(CAVE)            # (the shelter's last point is the middle of the hall)
	cave_shelter = CaveShelter.new().setup(points, 4.7, 27.0, CAVE_R + 6.0); add_to_group(CaveShelter.OWNER_GROUP)
	cave_entry = BeeCavePassage.ROUTE[-2]; mouth_area = Area3D.new(); mouth_area.name = "BeeCaveDiscovery"; var cs := CollisionShape3D.new(); var bounds := BoxShape3D.new(); bounds.size = Vector3(11.0, 5.0, 4.5); cs.shape = bounds; mouth_area.add_child(cs)
	mouth_area.position = cave_entry + Vector3(0, 2.2, -1.5); mouth_area.body_entered.connect(_on_bee_cave_discovered); add_child(mouth_area)
	var gate := preload("res://scripts/bee_latis_gate.gd").new(); gate.name = "GrandBeeLatisGate"; gate.position = ROYAL_PATH.ORIGIN - CAVE; gate.rotation.y = ROYAL_PATH.YAW; cave_chamber.add_child(gate)


func cave_room_published(cave:Node3D)->void:
	if cave==cave_chamber:turtle=cave.turtle;queen_prompt=cave.prompt


## How deep in honey somebody down there is, 0..1 (specials.gd: it slows you).
static func cave_honey(at: Vector3) -> float:
	return clampf(QUEEN_CAVE.deep(at) * 1.8, 0.0, 1.0) if at.y < CAVE.y + 0.35 and at.y > CAVE.y - 4.0 else 0.0


func _on_bee_cave_discovered(body: Node3D) -> void:
	if not body is Pet or body.puppet or not body.controlled or _cave_seen_slots.has(body.get_instance_id()):
		return
	_cave_seen_slots[body.get_instance_id()] = true
	visits += 1
	Narrator.tell(self, "bee_cave", body)


## Put everything of the cave's (all of [node]'s pictures down at cave depth) on the cave's light layer.
static func cave_layers(node: Node) -> void:
	for v in node.find_children("*", "VisualInstance3D", true, false):
		var vi := v as VisualInstance3D
		if vi.global_position.y < -150.0 and not (vi is Light3D):
			vi.layers = 1 << (CAVE_LAYER - 1)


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
