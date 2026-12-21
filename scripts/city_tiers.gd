extends Node3D
class_name CityTiers
const CLOSED_ROOM_WINDOWS := preload("res://scripts/visual/closed_room.gd")
## Jade Valley grows up the hill (docs/refs/world_map.jpg: the great city climbing the mountain's foot): three
## walled terraces stepping up the valley's east slope above the city, each a street of limewashed guild houses and stone arcades behind a stone retaining wall, stone stairs up the middle, lanterns strung along the
## fronts, and on the top terrace a tall pagoda you can see from all over the valley.

const TIERS := [[-92.0, -80.0, 4.5], [-80.0, -68.0, 9.0], [-68.0, -56.0, 13.5]]   # [x from, x to, height above the valley]
const Z0 := -94.0
const Z1 := -54.0
const STAIR_Z := -74.0                       # the stairs up, through the middle
const STAIR_W := 3.0
## Four separate shoulders around the pagoda court, rather than one line of
## identical house fronts. (World x, rise above the walk, world z, yaw degrees.)
const CROWN_SHELVES := [
	Vector4(-64.46,0.53,-91.02,-83.0), Vector4(-62.82,0.25,-80.72,-98.0),
	Vector4(-61.32,0.48,-65.42,-82.0), Vector4(-60.08,0.83,-56.72,-99.0),
]

# Each frontage responds to its lane rather than to a repeated footprint
# grid. Seats alternate shallow forecourts and narrow alley mouths.
const LOWER_SEATS := [
	Vector4(-83.65,.27,-90.20,-102.0),Vector4(-85.25,.09,-81.90,-84.0),
	Vector4(-83.76,.26,-65.39,-98.0),Vector4(-84.83,.18,-56.86,-80.0),
]
const MIDDLE_SEATS := [
	Vector4(-71.23,.32,-90.51,-103.0),Vector4(-71.62,.12,-82.27,-83.0),
	Vector4(-70.72,.23,-64.78,-94.0),Vector4(-72.02,.34,-56.51,-79.0),
]

var houses: Array = []
var pagoda: Node3D
var _gallery_blocks: Dictionary = {}
var _guild_surfaces: Dictionary = {}
var _guild_dyes: Dictionary = {}
static var _guild_limewash: Texture2D


## The land: each terrace flat, a sheer step (the retaining wall hides it) between them.
static func shape(x: float, z: float, h: float) -> float:
	h = _mountain_seat(x, z, h)
	if z < Z0 - 6.0 or z > Z1 + 6.0 or x < TIERS[0][0] - 6.0 or x > TIERS[-1][1] + 8.0:
		return h
	var ez := 1.0 - smoothstep(0.0, 6.0, maxf(Z0 - z, z - Z1))           # (easing back into the hill at the ends)
	for t in TIERS:
		if x >= t[0] and x < t[1]:
			var y: float = Valley.Y + t[2]
			if absf(z - STAIR_Z) < STAIR_W:                              # the stairs: a ramp up through the tier
				var k: float = (x - t[0]) / (t[1] - t[0])
				var lo: float = Valley.Y + (t[2] - 4.5)
				y = lerpf(lo, y, smoothstep(0.0, 0.6, k))
			return lerpf(h, y, ez)
	if x >= TIERS[-1][1]:                                                 # behind the top: back into the hill
		var top: float = Valley.Y + TIERS[-1][2]
		return lerpf(h, maxf(h, top), ez * (1.0 - smoothstep(0.0, 8.0, x - TIERS[-1][1])))
	return h



## Continuous rock above and around the town: a broken apron under a high
## headwall, not a straight curtain behind the roofline. Alter the heightfield
## rather than layering meshes (no extra surfaces or hidden colliders).
static func _mountain_seat(x: float, z: float, h: float) -> float:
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


static func clear(x: float, z: float) -> bool:
	return x > TIERS[0][0] - 1.0 and x < TIERS[-1][1] + 2.0 and z > Z0 - 1.0 and z < Z1 + 1.0


func build(_level) -> CityTiers:
	name = "CityTiers"
	var masonry := Mats.snowy(Mats.stone_texture(), 0.36, 0.24, Color(0.79, 0.77, 0.73), false, 0.93, 1.0)
	var coping := Mats.snowy(Mats.stone_texture(), 0.66, 0.36, Color(0.96, 0.90, 0.82), false, 0.92, 0.72)
	var k := 0
	var lamps: Array[Transform3D] = []
	var crown_houses: Array[Node3D] = []
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y: float = Valley.Y + t[2]
		var below: float = Valley.Y + (t[2] - 4.5)
		for seg in [[Z0, STAIR_Z - STAIR_W], [STAIR_Z + STAIR_W, Z1]]:
			_retaining(t[0], y, below, seg[0], seg[1], masonry, coping, i == 2)
		var house_index := 0
		for z in range(int(Z0) + 5, int(Z1) - 2, 8):
			if absf(z - STAIR_Z) < STAIR_W + 3.0:
				continue
			var stores := 2 if (k % 3) != 1 else 1
			var h := _guild_house(stores, i, house_index)
			var seats:Array=[LOWER_SEATS,MIDDLE_SEATS,CROWN_SHELVES][i]
			var seat:Vector4=seats[house_index]
			h.position=Vector3(seat.x,y+seat.y,seat.z)
			h.rotation.y=deg_to_rad(seat.w)
			if i==2:
				crown_houses.append(h)
				_rock_plinth(h.position,y,h.rotation.y,Vector2(5.2,4.85),house_index,masonry,coping)
			else:
				# The seat goes deep enough to stay bonded to the cut terrace.
				_gallery_box(h,Vector3(5.16,seat.y+.17,4.82),Vector3(0,-(seat.y+.02)*.5,0),
					masonry if house_index%2==0 else coping)
			add_child(h)
			houses.append(h)
			house_index += 1
			k += 1
		for z in range(int(Z0) + 2, int(Z1), 6):
			if absf(z - STAIR_Z) < STAIR_W + 1.0:
				continue
			add_child(HangingLantern.new().build(Vector3(t[0] + 0.6, y + 2.4, z), 0.35, z % 18 == 0))
			Architecture._box(self, Vector3(0.12, 2.6, 0.12), Vector3(t[0] + 0.25, y + 1.3, z), Mats.dark_wood())
		if i == 1:
			# The tea landing and its two sheltered middle-tier galleries stay put.
			_guild_walkway(Vector3(t[1] - 4.22, y, -85.0), lamps, -PI*0.5, 0.0)
			_guild_walkway(Vector3(t[1] - 4.64, y, -61.0), lamps, -PI*0.5, 0.18)
		var gate := Architecture.paifang(STAIR_W * 2.6, 4.8)
		gate.position = Vector3(t[0] + 2.0, y, STAIR_Z)
		gate.rotation.y = PI * 0.5
		add_child(gate)
	var top: Array = TIERS[-1]
	var upper_y: float = Valley.Y + top[2]
	# The pagoda sits on the deep, uphill shoulder. The north lane opens
	# between it and the smaller companion houses instead of overlapping.
	pagoda = _gold_crown()
	pagoda.position = Vector3(-57.94, upper_y + 0.82, -88.2)
	pagoda.rotation.y = deg_to_rad(-4.0)
	_rock_plinth(pagoda.position, upper_y, pagoda.rotation.y, Vector2(6.6,6.6), 4, masonry, coping)
	add_child(pagoda)
	var wing_a: Vector3 = crown_houses[2].position
	var wing_b: Vector3 = crown_houses[3].position
	var along := (wing_b-wing_a).slide(Vector3.UP).normalized()
	var cross := along.cross(Vector3.UP)
	var join := wing_a.lerp(wing_b,0.5)+cross*0.40
	join.y = minf(wing_a.y,wing_b.y)
	_guild_walkway(join, lamps, atan2(-along.z,along.x), 0.34)
	if _level != null and _level.terrain is Terrain:
		_north_cliff_annexes(_level.terrain,lamps)
		_middle_market_landing(_level.terrain, masonry, coping, lamps)
		_crown_path(_level.terrain, masonry, coping)
	_flush_guild_surfaces()
	_flush_gallery_blocks()
	_eave_lamps(lamps)
	return self


static func _limewash() -> Texture2D:
	# Mats.plaster_texture is the original game's timber board texture.
	# Generate one small seamless mineral-grain tile and cache it for the
	# complete guild neighborhood. No large texture import is needed.
	if _guild_limewash == null:
		var field := FastNoiseLite.new()
		field.seed = 9174
		field.frequency = 0.092
		field.fractal_octaves = 3
		var noise := field.get_seamless_image(64,64)
		var pixels := Image.create(64,64,false,Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var v := 0.79+0.19*noise.get_pixel(x,y).r
				pixels.set_pixel(x,y,Color(v,v,v))
		pixels.generate_mipmaps()
		_guild_limewash = ImageTexture.create_from_image(pixels)
	return _guild_limewash


## Jade's masonry guild houses use bearing walls, high gables and cut stone
## arches rather than the valley's generic exposed red frame and tiered eaves.
func _guild_house(storeys: int, tier: int, plot: int) -> Node3D:
	var house := Node3D.new()
	house.name = "JadeGuild_%d_%d" % [tier, plot]
	var body := StaticBody3D.new()
	var footing := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.4, 3.2 * storeys + 0.4, 5.0)
	footing.shape = shape
	footing.position.y = shape.size.y * 0.5
	body.add_child(footing)
	house.add_child(body)
	var plaster := Mats.snowy(_limewash(), 0.46, 0.07, Color("#dacaaf"), false, 0.89, 0.54)
	var plaster_pale := Mats.snowy(_limewash(), 0.52, 0.07, Color("#f0e5cb"), false, 0.86, 0.45)
	var basalt := Mats.snowy(Mats.stone_texture(), 0.37, 0.26, Color("#9b7c59"), false, 0.94, 0.83)
	var stone := Mats.snowy(Mats.stone_texture(), 0.47, 0.25, Color("#c3a16e"), false, 0.93, 0.73)
	var wood := Mats.dark_wood()
	var lit := Mats.paper(1.12)
	var roof_choices := [
		["grey","grey","red","grey"],
		["green","grey","red","grey"],
		["grey","green","grey","red"],
	]
	var tiles := _district_tiles(roof_choices[tier][plot%4])
	var w := 4.9
	var d := 4.6
	var hi := 3.20 if storeys == 1 else 5.89
	_guild_solid(house, Vector3(5.25, 0.58, 4.9), Vector3(0, 0.29, 0), basalt)
	var room:=CLOSED_ROOM_WINDOWS.new()
	var openings:Array[Rect2]=[]
	var finish:Material=plaster if plot%2==0 else plaster_pale
	# Taller guild halls add an off-centre upper bay against the cliff side.
	if storeys == 2:
		_guild_solid(house, Vector3(w+0.07, 0.18, d+0.02), Vector3(0, 3.0, -0.02), stone)
		for side: float in [-1.0,1.0]:
			_guild_arch(house, side * 1.02, 3.75, 0.41, 0.94, stone, lit, wood, 2.12, false, room, openings, finish)
	# Ground floor: low streets have one deep gate and sandstone jambs.
	# More public guilds have a two-bay arcade. The masonry backing and
	# slender piers all fit inside the old solid building footprint.
	var centers: Array = [0.0] if plot % 2 == 0 else [-1.15, 1.15]
	for x: float in centers:
		_guild_arch(house, x, 0.58, 0.91 if centers.size() == 1 else 0.79,
			2.19, basalt, lit, wood, 2.25, true)
	for x: float in [-2.19,2.19]:
		_gallery_box(house, Vector3(0.44, 2.68, 0.46), Vector3(x,1.88,2.02), basalt)
		for j in 4:
			_gallery_box(house, Vector3(0.50 - 0.06*(j%2),0.12,0.51), Vector3(x,0.88+0.54*j,2.035),stone)
	if centers.size() == 1:
		for side: float in [-1.0,1.0]:
			_guild_arch(house, side*1.66, 1.22, 0.40, 0.96, stone, lit, wood, 2.1, false, room, openings, finish)

	# Some two-door guilds only have a top row of glazing. Those without
	# any window stay solid rather than gaining false entry points.
	if not openings.is_empty():
		for part:AABB in CLOSED_ROOM_WINDOWS.shell(Vector3(0,(hi+.58)*.5,-.08),Vector3(w,hi-.58,4.39),openings):
			_gallery_box(house,part.size,part.get_center(),finish)
		if centers.size()==1:
			room.furnish(Vector3(0,1.79,-.08),Vector3(w,2.42,4.39),2)
		if storeys==2:
			room.furnish(Vector3(0,(3.09+hi)*.5,-.08),Vector3(w,hi-3.09,4.39),1)
			if centers.size()!=1:
				_gallery_box(house,Vector3(w-.12,.12,4.3),Vector3(0,3.06,-.08),wood)
		room.install(house)
	else:
		_guild_solid(house,Vector3(w,hi-.58,4.39),Vector3(0,(hi+.58)*.5,-.08),finish)
	# Huizhou-inspired horse-head firewalls alternate with side-ridged workshops,
	# not the repeated four-corner pagoda form. Roofs are two planar quads.
	var cross_gable := (plot + tier) % 3 == 1
	var pitch_by_plot := [[.99,1.71,1.34,2.03],[1.78,1.22,1.31,1.91],[1.38,1.68,2.08,1.07]]
	var rise:float=pitch_by_plot[tier][plot%4]
	if (tier==1 and plot==2) or (tier==2 and plot==1):
		# Public halls are read by their full hipped shoulders. Keep them
		# distinct from the narrow, firewall-capped houses around them.
		var hall:=Architecture.roof(w,d,rise,.58,.43,tiles)
		hall.name="CivicHippedRoof"
		hall.position.y=hi
		house.add_child(hall)
	else:
		_guild_gable(house,w,d,hi,rise,cross_gable,tiles,plaster_pale,stone)
	if plot != 2:
		_guild_fabric(house, tier, plot)
	_gallery_box(house, Vector3(0.43,1.12,0.56), Vector3(-1.43,hi+0.57,-1.07), basalt)
	return house


func _guild_solid(host: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = pos
	host.add_child(node)


func _guild_gable(host: Node3D, width: float, depth: float, floor_y: float, rise: float,
		cross_gable: bool, tile: Material, plaster: Material, stone: Material) -> void:
	var half_span := (depth if cross_gable else width) * 0.5
	var half_ridge := (width if cross_gable else depth) * 0.5
	var pitch := atan2(rise, half_span)
	var rot := PI * 0.5 if cross_gable else 0.0
	var roof := Node3D.new()
	host.add_child(roof)
	roof.position.y = floor_y
	roof.rotation.y = rot
	for side: float in [-1.0,1.0]:
		var slab := Node3D.new()
		slab.position = Vector3(side * half_span * 0.5, rise * 0.50,0)
		slab.rotation.z = -side * pitch
		roof.add_child(slab)
		_guild_solid(slab, Vector3(Vector2(half_span,rise).length()+0.38,0.15,2.0*half_ridge+0.09),Vector3.ZERO,tile)
		_gallery_box(roof,Vector3(0.13,0.17,half_ridge*2.0+0.10),Vector3(side*(half_span+0.15),-0.08,0),stone)
	# Stair-stepped end walls project above the roof profile. Stone brackets
	# and a row of slate caps give each step the short kicked ends of the
	# Chinese horse-head firewalls, without individual tile meshes.
	for side: float in [-1.0,1.0]:
		var z := side * (half_ridge+0.16)
		for step in 5:
			var tall := rise*(1.0-float(absi(step-2))*0.31)+0.32
			var span := half_span*0.40
			var x := (step-2)*span
			_gallery_box(roof,Vector3(span+0.02,tall,0.28),Vector3(x,tall*0.5,z),plaster)
			_gallery_box(roof,Vector3(span+0.16,0.15,0.44),Vector3(x,tall+0.045,z),tile)
			for lip: float in [-1.0,1.0]:
				_gallery_box(roof,Vector3(0.09,0.13,0.49),Vector3(x+lip*(span*0.5+0.06),tall+0.14,z),tile)
				_gallery_box(roof,Vector3(0.15,0.17,0.17),Vector3(x+lip*span*0.29,tall-0.14,z+side*0.20),stone)
	_gallery_box(roof,Vector3(0.19,0.18,half_ridge*2.0+0.22),Vector3(0,rise+0.07,0),stone)


func _guild_fabric(host: Node3D, tier: int, plot: int) -> void:
	var dyes: Array[Color] = [Color("#8f442f"),Color("#ba7345"),Color("#305b68"),Color("#55745a")]
	# Reuse material palette by reference: two fabric bolts per stall and
	# two open folds per bolt, no extra lights, shadow mesh, or simulator.
	for j in 2:
		var x := (-1.0 if plot%2==0 else 1.0)*(1.21+float(j)*0.48)
		var top := 2.84+0.08*j
		var drop := 0.72+0.22*float((tier+plot+j)%3)
		var z := 2.50+0.016*j
		var dye := dyes[(tier+plot+j)%dyes.size()]
		if not _guild_dyes.has(dye):
			var material := StandardMaterial3D.new()
			material.albedo_color = dye
			material.roughness = 0.92
			_guild_dyes[dye] = material
		var finish: Material = _guild_dyes[dye]
		_gallery_box(host,Vector3(0.51,0.05,0.10),Vector3(x,top,z),Mats.dark_wood())
		var panel := SurfaceTool.new()
		panel.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a:=Vector3(x-0.225,top,z)
		var b:=Vector3(x+0.025,top,z+0.045)
		var c:=Vector3(x+0.225,top,z-0.01)
		var ae:=a+Vector3(-0.02,-drop+0.07,0.06)
		var be:=b+Vector3(0.06,-drop,0.14)
		var ce:=c+Vector3(0.05,-drop+0.09,0.10)
		_guild_quad(panel,a,b,be,ae)
		_guild_quad(panel,b,c,ce,be)
		_guild_quad(panel,ae,be,b,a)
		_guild_quad(panel,be,ce,c,b)
		_guild_shell(host,panel,finish)


func _guild_arch(host: Node3D, x: float, y: float, radius: float, tall: float,
		mat: Material, lit: Material, dark: Material, z: float, entry: bool, room=null, openings:=[], fill:Material=null) -> void:
	var shaft := tall-radius
	var thickness := 0.23 if entry else 0.12
	for side: float in [-1.0,1.0]:
		_gallery_box(host,Vector3(thickness,shaft,0.35),Vector3(x+side*(radius+thickness*0.5),y+shaft*0.5,z-0.04),mat)
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inside := SurfaceTool.new()
	inside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pivot := Vector3(x,y+shaft,z+0.16)
	var pane := Vector3(x,y+shaft,z+0.01)
	for j in 7:
		var a := TAU*0.5*float(j)/7.0
		var b := TAU*0.5*float(j+1)/7.0
		var v := Vector3(cos(a),sin(a),0)
		var u := Vector3(cos(b),sin(b),0)
		var k := thickness*1.25 if j == 3 else thickness
		var inner_a := pivot+v*radius
		var inner_b := pivot+u*radius
		var outer_a := pivot+v*(radius+k)
		var outer_b := pivot+u*(radius+k)
		_guild_quad(ring,inner_a,inner_b,outer_b,outer_a)
		_guild_quad(ring,inner_b,inner_a,inner_a-Vector3(0,0,0.17),inner_b-Vector3(0,0,0.17))
		if room==null:
			_guild_triangle(inside,pane,pane+u*radius,pane+v*radius)
		elif fill:
			var cap:=Vector3(x,y+shaft,2.115)
			var va:=cap+v*radius
			var vb:=cap+u*radius
			_guild_quad(inside,va,vb,Vector3(vb.x,y+tall,cap.z),Vector3(va.x,y+tall,cap.z))
	if entry:
		_gallery_box(host,Vector3(2.0*radius,shaft,0.095),Vector3(x,y+shaft*0.5,z-0.03),dark)
		_gallery_box(host,Vector3(0.065,shaft,0.10),Vector3(x,y+shaft*0.5,z+0.04),mat)
	else:
		if room==null:
			_gallery_box(host,Vector3(2.0*radius,shaft,0.075),Vector3(x,y+shaft*0.5,z-0.02),lit)
		else:
			if fill:
				openings.append(Rect2(x-radius,y,radius*2.,tall))
			room.arch(Vector3(x,y,2.082 if fill else z-.045),radius,tall)
		_gallery_box(host,Vector3(0.045,tall,0.06),Vector3(x,y+tall*0.5,z+0.06),dark)
		for row: float in [0.26,0.52,0.71]:
			_gallery_box(host,Vector3(radius*1.6,0.038,0.057),Vector3(x,y+tall*row,z+0.066),dark)
	_guild_shell(host,ring,mat)
	if room==null:
		_guild_shell(host,inside,dark if entry else lit)
	elif fill:
		_guild_shell(host,inside,fill)


func _guild_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for pt in [a,b,c]:
		surface.set_uv(Vector2(pt.x+0.15*pt.z,pt.y)*0.41)
		surface.add_vertex(pt)


func _guild_quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_guild_triangle(surface,a,b,c)
	_guild_triangle(surface,a,c,d)


func _guild_shell(host: Node3D, shape: SurfaceTool, material: Material) -> void:
	shape.generate_normals()
	var mesh := shape.commit()
	if not _guild_surfaces.has(host):
		_guild_surfaces[host] = {}
	var mats: Dictionary = _guild_surfaces[host]
	if not mats.has(material):
		var joined := SurfaceTool.new()
		joined.begin(Mesh.PRIMITIVE_TRIANGLES)
		mats[material] = joined
	var dest: SurfaceTool = mats[material]
	dest.append_from(mesh,0,Transform3D.IDENTITY)


func _flush_guild_surfaces() -> void:
	for host: Node3D in _guild_surfaces:
		var mats: Dictionary = _guild_surfaces[host]
		for material: Material in mats:
			var fused: SurfaceTool = mats[material]
			var visual := MeshInstance3D.new()
			visual.mesh = fused.commit()
			visual.material_override = material
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(visual)
	_guild_surfaces.clear()


## A visibly fractured stone seat around a compact solid plinth. The skirt
## tapers into the local rock instead of reading as a floating masonry box.
func _rock_plinth(at: Vector3, below: float, yaw: float, width: Vector2, band: int,
		masonry: Material, trim: Material) -> void:
	var shell := Node3D.new()
	shell.name = "UpperTownRockSeat%d" % band
	shell.position = at
	shell.rotation.y = yaw
	add_child(shell)
	var rise := maxf(0.16,at.y-below)
	var hit := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width.x,rise+0.10,width.y)
	col.shape = box
	col.position.y = -(rise+0.10)*0.5
	hit.add_child(col)
	shell.add_child(hit)
	var slab := Architecture._box(shell,Vector3(width.x+0.08,0.09,width.y+0.08),Vector3(0,-0.045,0),trim)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var points := PackedVector2Array([Vector2(-0.51,-0.42),Vector2(-0.27,-0.52),Vector2(0.49,-0.50), Vector2(0.53,0.16),
		Vector2(0.43,0.53),Vector2(-0.09,0.51),Vector2(-0.47,0.55),Vector2(-0.55,0.12)])
	var top := PackedVector3Array()
	var mid := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in points.size():
		var p := points[i]*width
		var chip := sin(i*1.94+band*0.72)*0.11
		top.append(Vector3(p.x, -0.045, p.y))
		mid.append(Vector3(p.x*(1.02+chip),-rise*0.44-0.24,p.y*(1.0-chip*0.85)))
		bottom.append(Vector3(p.x*(0.83-chip),-rise-0.23-absf(chip)*2.0,p.y*0.89))
	_rock_rings(shell,top,mid,bottom,masonry)


func _rock_rings(owner: Node3D, top: PackedVector3Array, middle: PackedVector3Array,
		bottom: PackedVector3Array, rock: Material) -> void:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	surf.set_smooth_group(-1)
	for i in top.size():
		var j := (i+1)%top.size()
		for a: Vector3 in [top[i],middle[i],top[j],top[j],middle[i],middle[j],
			middle[i],bottom[i],middle[j],middle[j],bottom[i],bottom[j]]:
			surf.add_vertex(a)
	surf.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surf.commit()
	mesh.material_override = rock
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(mesh)


## Mark the crooked bluff walk around the gate's outside pillar; keep both
## the main arch and the contour route open without another terrain cut.
func _crown_path(terrain: Terrain, masonry: Material, trim: Material) -> void:
	var walk := Node3D.new()
	walk.name = "CrownCliffPromenade"
	add_child(walk)
	var land := terrain.visual_surface_vertices()
	var plan := PackedVector2Array([Vector2(-61.65,-73.6),Vector2(-62.0,-71.75),Vector2(-63.15,-70.65),
		Vector2(-64.75,-69.75),Vector2(-65.46,-67.35),Vector2(-65.44,-63.55)])
	for k in plan.size()-1:
		var a:=plan[k]; var b:=plan[k+1]
		var vec:=b-a
		var bearing:=vec.normalized()
		var span:=ceili(vec.length()/0.76)
		for i in span:
			var t: float = (i + 0.5) / span
			var at := a.lerp(b,t)
			var y := terrain.visual_surface_y(at.x,at.y,land)
			var tile:=Architecture._box(walk,Vector3(0.84+0.05*sin(i*1.76),0.072,vec.length()/span-0.05),
				Vector3(at.x,y+0.02,at.y),trim if (i+k)%3==0 else masonry)
			tile.rotation.y=atan2(bearing.x,bearing.y) + sin(i*1.36+k)*0.055
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Turn the east approach into a recognizable stair street, then let its
## landing open south onto the middle-tier tea terrace. No river, floor or
## main circulation geometry is changed; the broad stone facing follows
## the existing terrain and its uphill junction.
func _middle_market_landing(terrain: Terrain, masonry: Material, trim: Material,
		lamps: Array[Transform3D]) -> void:
	var surface := terrain.visual_surface_vertices()
	if surface.is_empty():
		return
	var terrace := Node3D.new()
	terrace.name = "JadeTeaLanding"
	add_child(terrace)
	var stairs := SurfaceTool.new()
	stairs.begin(Mesh.PRIMITIVE_TRIANGLES)
	const X0 := -80.3
	const X1 := -71.9
	const CENTER := STAIR_Z
	var profile := PackedVector3Array()
	for i in 29:
		var x := lerpf(X0, X1, float(i) / 28.0)
		for z in [CENTER-1.83, CENTER-0.915, CENTER, CENTER+0.915, CENTER+1.83]:
			profile.append(Vector3(x,terrain.visual_surface_y(x,z,surface)+0.075,z))
	for i in 28:
		for k in 4:
			var a := i*5+k
			for j in [a,a+5,a+1,a+1,a+5,a+6]:
				var edge:float = [1.0,.18,.02,.15,1.0][j%5]
				stairs.set_color(Color(edge,0,0,1))
				stairs.add_vertex(profile[j])
	stairs.generate_normals()
	var facing := MeshInstance3D.new()
	facing.name = "MiddleClimbFlagstones"
	facing.mesh = stairs.commit()
	facing.material_override = Mats.snow_feathered(masonry)
	facing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(facing)
	var stone_nose := SurfaceTool.new()
	stone_nose.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,28,2):
		var a := i*5
		var points := PackedVector3Array()
		for j in 5:
			points.append(profile[a+j] + Vector3(0.045,0.044,0))
		for j in 5:
			points.append(profile[a+j] + Vector3(-0.050,0.044,0))
		for j in 4:
			for ix in [j,j+1,j+5,j+1,j+6,j+5]:
				var edge:float = [1.0,.21,.06,.19,1.0][ix%5]
				stone_nose.set_color(Color(edge,0,0,1))
				stone_nose.add_vertex(points[ix])
	stone_nose.generate_normals()
	var nose := MeshInstance3D.new()
	nose.name = "StoneTreadNoses"
	nose.mesh = stone_nose.commit()
	nose.material_override = Mats.snow_feathered(trim)
	nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(nose)
	# The ramp must crest before turning south. Carry the flags around this
	# existing level corner instead of marking a turn across the steep bank.
	var corner := SurfaceTool.new()
	corner.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(10):
		var x0 := lerpf(-76.9,-71.9,float(r)/10.0)
		var x1 := lerpf(-76.9,-71.9,float(r+1)/10.0)
		for v: Vector2 in [Vector2(x0,-70.8),Vector2(x1,-70.8),Vector2(x0,-69.35),
			Vector2(x0,-69.35),Vector2(x1,-70.8),Vector2(x1,-69.35)]:
			corner.add_vertex(Vector3(v.x,terrain.visual_surface_y(v.x,v.y,surface)+0.083,v.y))
	corner.generate_normals()
	var upper_link := MeshInstance3D.new()
	upper_link.name = "FlagstoneTurnToTeaLanding"
	upper_link.mesh = corner.commit()
	upper_link.material_override = masonry
	upper_link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(upper_link)

	var y := Valley.Y + 9.0
	# Long, flat paving was reading as a rectangle laid on snow. A narrow
	# crooked alley now opens into the wider outdoor serving court.
	var tea_outline:=PackedVector2Array([
		Vector2(-73.12,-70.33),Vector2(-74.60,-70.52),Vector2(-76.23,-70.24),
		Vector2(-77.36,-69.92),Vector2(-78.72,-68.75),Vector2(-79.06,-66.91),
		Vector2(-78.99,-65.17),Vector2(-77.95,-64.35),Vector2(-76.24,-64.47),
		Vector2(-75.14,-65.24),Vector2(-75.38,-66.37),Vector2(-75.81,-68.02),
		Vector2(-75.02,-69.09),Vector2(-73.45,-69.31)])
	var slate:=Mats.painted("rock")
	var court_finish:Material=Mats.snowy(slate,.58,.17,Color("#bdb5a4"),false,.94,.27) if slate else masonry
	_contour_court(terrace,terrain,surface,tea_outline,Vector2(-77.06,-67.82),court_finish,"TeaCourtFlagstones")
	_tea_flag_ends(terrace,terrain,surface,court_finish)
	# Sheltered side for local trade: an inlaid drain aims toward the
	# downhill terrace; its lip stays flush and never interrupts movement.
	_drain_court(terrace,terrain,surface,trim)
	# A low serving counter beneath green tile and a sheltered stone bench.
	# Keep the street through the eaves unobstructed.
	var shelter := Node3D.new()
	shelter.name = "JasmineTeaShelter"
	shelter.position = Vector3(-75.05,y,-67.9)
	terrace.add_child(shelter)
	var cedar := Mats.dark_wood()
	var lacquer := Mats.lacquer()
	for side: float in [-1.0,1.0]:
		_gallery_box(shelter,Vector3(0.13,2.13,0.13),Vector3(-0.45,1.06,side*1.06),lacquer)
		_gallery_box(shelter,Vector3(0.14,2.17,0.14),Vector3(0.47,1.06,side*1.06),cedar)
		_gallery_box(shelter,Vector3(1.15,0.14,0.14),Vector3(0,2.0,side*1.09),cedar)
	var eave := Architecture.roof(2.36,0.92,0.58,0.38,0.38,_district_tiles("green"))
	eave.position.y = 2.15
	eave.rotation.y = PI*0.5
	shelter.add_child(eave)
	_gallery_box(shelter,Vector3(0.62,0.16,1.62),Vector3(0.18,0.79,0),cedar)
	_gallery_box(shelter,Vector3(0.54,0.79,1.49),Vector3(0.18,0.4,0),lacquer)
	_tea_prop_collision(shelter, Vector3(0.18,0.40,0), Vector3(0.60,0.80,1.56))
	var plaque := Label3D.new()
	plaque.text = "JASMINE TEA"
	plaque.font_size = 32
	plaque.pixel_size = 0.0043
	plaque.outline_size = 3
	plaque.modulate = Color("#ffdfa2")
	_gallery_box(shelter,Vector3(.125,.27,1.49),Vector3(-.52,1.97,0),cedar)
	plaque.position = Vector3(-0.594,1.97,0)
	plaque.rotation.y = -PI*0.5
	shelter.add_child(plaque)
	for iz in 5:
		var loc := shelter.position+Vector3(-0.62,1.63,(float(iz)-2)*0.39)
		lamps.append(Transform3D(Basis.from_scale(Vector3(0.14,0.22,0.14)),loc))
	for dx: float in [-0.53,0.53]:
		_gallery_box(terrace,Vector3(0.27,0.38,0.43),
			Vector3(-76.73+dx,y+0.19,-63.63),masonry)
	_gallery_box(terrace,Vector3(1.50,0.14,0.51),Vector3(-76.73,y+0.45,-63.63),cedar)
	_tea_prop_collision(terrace,Vector3(-76.73,y+0.25,-63.63),Vector3(1.52,0.50,0.53))


func _contour_court(host:Node3D,terrain:Terrain,surface:PackedVector3Array,outline:PackedVector2Array,
		center:Vector2,stone:Material,label:String)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices:=Geometry2D.triangulate_polygon(outline)
	# Use an inner feathered boundary conforming to the original ground.
	var inside:=PackedVector2Array()
	for p:Vector2 in outline:
		inside.append(p.move_toward(center,.32))
	for at in range(0,indices.size(),3):
		var a:int=indices[at];var b:int=indices[at+1];var c:int=indices[at+2]
		_court_triangle(st,terrain,surface,inside[a],inside[b],inside[c],Vector3.ZERO)
	for a in outline.size():
		var b:=(a+1)%outline.size()
		_court_triangle(st,terrain,surface,inside[a],outline[a],outline[b],Vector3(0,1,1))
		_court_triangle(st,terrain,surface,inside[a],outline[b],inside[b],Vector3(0,1,0))
	st.generate_normals()
	var mesh:=MeshInstance3D.new();mesh.name=label;mesh.mesh=st.commit()
	mesh.material_override=Mats.snow_feathered(stone)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mesh)

func _court_triangle(st:SurfaceTool,terrain:Terrain,surface:PackedVector3Array,a:Vector2,b:Vector2,c:Vector2,fade:Vector3)->void:
	var poly:=[a,b,c]
	var order:=[0,1,2] if (b-a).cross(c-a)>0.0 else [0,2,1]
	for k:int in order:
		var at:Vector2=poly[k]
		st.set_color(Color(fade[k],0,0,1))
		st.add_vertex(Vector3(at.x,terrain.visual_surface_y(at.x,at.y,surface)+.053-fade[k]*.036,at.y))

# Actual worn flag fragments on the core. They disappear under the
# shoulder rather than drawing a thick polygonal cobble print everywhere.
func _tea_flag_ends(host:Node3D,terrain:Terrain,surface:PackedVector3Array,stone:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 6:
		for col in 3:
			if (col==2 and row in [0,4]) or (col==0 and row==5):continue
			var p:=Vector2(-78.06+float(col)*.61+.11*sin(row*2.6+col),-69.1+row*.61+.11*cos(col*2.1))
			var x:=.275+.055*sin(row*1.8+col*2.1)
			var z:=.26+.058*cos(row*2.4-col)
			var poly:=PackedVector2Array([Vector2(-x+.083,-z),Vector2(x-.079,-z),
				Vector2(x,-z+.079),Vector2(x-.012,z-.034),Vector2(-x+.102,z),Vector2(-x,z-.088)])
			var center:=Vector3(p.x,terrain.visual_surface_y(p.x,p.y,surface)+.091,p.y)
			for k in poly.size():
				var a:=p+poly[k].rotated(.11*sin(row*1.21+col))
				var b:=p+poly[(k+1)%poly.size()].rotated(.11*sin(row*1.21+col))
				st.add_vertex(center)
				for u:Vector2 in [a,b]:
					st.add_vertex(Vector3(u.x,terrain.visual_surface_y(u.x,u.y,surface)+.072,u.y))
	st.generate_normals()
	var m:=MeshInstance3D.new();m.name="IndividualTeaCourtFlags";m.mesh=st.commit();m.material_override=stone
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(m)

func _drain_court(host:Node3D,terrain:Terrain,surface:PackedVector3Array,stone:Material)->void:
	var a:=Vector2(-75.52,-68.38)
	var b:=Vector2(-78.97,-67.10)
	var turn:=atan2((b-a).x,(b-a).y)
	var finish:=Mats.jade_slated_wall(true)
	for k in 11:
		var p:=a.lerp(b,float(k)/10.0)
		var y:=terrain.visual_surface_y(p.x,p.y,surface)
		for side:float in [-1.,1.]:
			var mark:=p+Vector2(.344,.938)*side*.103
			var part:=Architecture._box(host,Vector3(.085,.041,.33),Vector3(mark.x,y+.042,mark.y),stone if k%3==0 else finish)
			part.rotation.y=turn+.07*sin(float(k)*1.76)
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _tea_prop_collision(host: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	body.add_child(hit)
	host.add_child(body)


## High enclosed gallery across a narrow side alley. It joins the sides
## of neighboring existing roofs, so its open underside needs no pillars.
## The public approach, shops and original physics are deliberately unchanged.
## Guild passage bridges serve two stepped living floors, with low
## parapets and deep sandstone arches instead of tiled lantern galleries.
func _guild_walkway(at: Vector3, lamps: Array[Transform3D], yaw: float, rise: float) -> void:
	var link := Node3D.new()
	link.name = "GuildPassage_%d_%d" % [absi(roundi(at.x)), absi(roundi(at.z))]
	link.position = at
	link.rotation.y = yaw
	add_child(link)
	var stone := Mats.snowy(Mats.stone_texture(),0.42,0.29,Color("#bd9b6d"),false,0.94,0.75)
	var beams := Mats.dark_wood()
	var glow := Mats.paper(0.93)
	var connector_room:=CLOSED_ROOM_WINDOWS.new()
	_guild_solid(link,Vector3(3.80,0.28,1.74),Vector3(0,3.75+rise,0),stone)
	_guild_solid(link,Vector3(3.80,0.25,1.71),Vector3(0,5.69+rise,0),stone)
	_gallery_box(link,Vector3(3.87,0.30,0.12),Vector3(0,5.91+rise,0.82),stone)
	_gallery_box(link,Vector3(3.80,0.32,0.13),Vector3(0,3.99+rise,0.82),stone)
	_gallery_box(link,Vector3(3.68,1.49,0.16),Vector3(0,4.74+rise,-0.71),beams)
	for px: float in [-1.19,0.0,1.19]:
		_guild_arch(link,px,4.13+rise,0.44,1.41,stone,glow,beams,0.70,false,connector_room)
	for e: float in [-1.50,1.50]:
		_gallery_box(link,Vector3(0.25,1.98,0.30),Vector3(e,4.77+rise,-0.48),stone)
	# One enclosed passage behind all three windows. It is not a shop:
	# only a handrail and shared timber floor are visible through the glass.
	for y:float in [4.51+rise,5.27+rise]:
		connector_room.furniture.box(Vector3(0,y,-.48),Vector3(3.35,.084,.14),Color("#957252"))
	connector_room.furniture.box(Vector3(0,3.96+rise,-.08),Vector3(3.50,.07,1.31),Color("#8d755e"))
	connector_room.install(link)
	var light_pos := at + link.basis * Vector3(0,5.46+rise,1.11)
	lamps.append(Transform3D(Basis.from_scale(Vector3(0.21,0.29,0.21)),light_pos))


func _gallery_box(link: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> void:
	# Batch all vertical joinery by material per link: mobile does not
	# need a draw for each window mullion, post, or trim strip.
	if not _gallery_blocks.has(link):
		_gallery_blocks[link] = {}
	var group: Dictionary = _gallery_blocks[link]
	if not group.has(material):
		group[material] = [] as Array[Transform3D]
	var stream: Array[Transform3D] = group[material]
	stream.append(Transform3D(Basis.from_scale(dimensions),at))


func _flush_gallery_blocks() -> void:
	for link: Node3D in _gallery_blocks:
		var group: Dictionary = _gallery_blocks[link]
		for material: Material in group:
			var mesh := BoxMesh.new()
			mesh.size = Vector3.ONE
			mesh.material = material
			var batch := MultiMesh.new()
			batch.mesh = mesh
			batch.transform_format = MultiMesh.TRANSFORM_3D
			var stream: Array[Transform3D] = group[material]
			batch.instance_count = stream.size()
			for i in stream.size():
				batch.set_instance_transform(i,stream[i])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = batch
			# Shadow-casting roof retained; thin vertical trim doesn't need its own shadow pass.
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			link.add_child(instance)
	_gallery_blocks.clear()

## Two small, non-walkable cedar annexes on the north face. The braced feet
## descend individually to the *rendered* rock; there is no retaining slab.
func _north_cliff_annexes(terrain: Terrain, lamps: Array[Transform3D]) -> void:
	var surface := terrain.visual_surface_vertices()
	if surface.is_empty():
		return
	var district := Node3D.new()
	district.name = "NorthCedarAnnexes"
	add_child(district)
	var low := _cliff_annex(district, terrain, surface, Vector2(-83.80,-100.15), 4.95, 2.10, -0.052, "green", lamps)
	var high := _cliff_annex(district, terrain, surface, Vector2(-81.65,-106.55), 4.53, 2.17, 0.071, "red", lamps)
	_cliff_service_access(district, terrain, surface, low, high)


func _cliff_annex(parent: Node3D, terrain: Terrain, surface: PackedVector3Array, mark: Vector2,
		w: float, d: float, skew: float, palette: String, lamps: Array[Transform3D]) -> Node3D:
	var wing := Node3D.new()
	wing.name = "TrestledCedarHall_%d" % absi(roundi(mark.y))
	wing.rotation.y = -PI*0.5+skew
	var basis_ := wing.basis
	var datum := -INF
	# The rear edge is the high edge. Float none of the visible posts and
	# make the beam deck clear the crest across the entire width.
	for sample: float in [-0.51, -0.25, 0.0, 0.25, 0.51]:
		var q := basis_ * Vector3(w*sample,0.0,-d*0.53-0.12)
		datum = maxf(datum, terrain.visual_surface_y(mark.x+q.x,mark.y+q.z,surface))
	wing.position = Vector3(mark.x,datum-0.71,mark.y)
	parent.add_child(wing)
	var beam := Mats.dark_wood()
	var cedar := Mats.wood()
	var wall := Mats.snowy(Mats.plaster_texture(),0.52,0.05,Color(0.84,0.70,0.56),false,0.92,0.67)
	var footing := Mats.snowy(Mats.stone_texture(),0.56,0.07,Color(0.62,0.57,0.51),false,0.94,0.59)
	var open_lookout:=palette=="green"
	_cliff_bench(wing,w,d)
	_gallery_box(wing, Vector3(w+0.26,0.23,d+0.29),Vector3(0,0,0),beam)
	_gallery_box(wing, Vector3(w+0.14,0.12,d+0.91),Vector3(0,0.13,0.32),cedar)
	if not open_lookout:
		_gallery_box(wing, Vector3(w+0.08,0.16,d+0.17),Vector3(0,1.91,0),beam)
	for side: float in [-1.0,1.0]:
		var sx := side*w*0.42
		if not open_lookout:
			for wall_side: float in [-1.0,1.0]:
				_gallery_box(wing,Vector3(0.26,1.72,0.23),Vector3(sx,0.95,wall_side*d*0.5),beam)
		# Find a load-bearing foot UP the cliff. Pull the support back and
		# inward rather than running outlandishly tall vertical stilts down
		# the face. The measured toe is buried just under rendered stone.
		var socket := Vector3(sx,-2.25,-d*0.48)
		for probe in 18:
			var z := d*0.14-float(probe)*0.19
			var candidate := Vector3(sx+side*0.12,0,z)
			var spot := wing.position+basis_*candidate
			var dy := terrain.visual_surface_y(spot.x,spot.z,surface)-wing.position.y
			if dy >= -2.55:
				socket = candidate
				socket.y = dy - 0.22
				break
		if socket.y > -0.30:
			socket.y = -0.41
		var rim := Vector3(sx,-0.12,d*0.5+0.42)
		_cliff_brace(wing,socket,rim,0.32,beam)
		_cliff_brace(wing,socket.lerp(rim,0.45),Vector3(sx*0.88,-0.12,-d*0.21),0.19,cedar)
		_gallery_box(wing,Vector3(0.66,0.48,0.72),socket+Vector3.UP*0.08,footing)
		_cliff_brace(wing,Vector3(sx,-0.16,-d*0.60),rim,0.24,beam)
	var sill := d*0.5+0.42
	_gallery_box(wing,Vector3(w+0.16,0.27,0.24),Vector3(0,-0.16,sill),beam)
	if not open_lookout:
		var room:=CLOSED_ROOM_WINDOWS.new()
		var apertures:Array[Rect2]=[]
		var mid:=Vector3(0,1.01,0)
		var size:=Vector3(w-.16,1.71,d-.15)
		for index in 3:
			var xp := (float(index)-1.0)*w*0.262
			var p:=Vector3(xp,1.15,size.z*.5-.037)
			apertures.append(CLOSED_ROOM_WINDOWS.aperture(p,w*.185,.81))
			room.pane(p,w*.185,.81)
			_gallery_box(wing,Vector3(0.044,0.85,0.078),Vector3(xp,1.15,d*0.5+0.02),beam)
			_gallery_box(wing,Vector3(w*0.19,0.048,0.088),Vector3(xp,1.16,d*0.5+0.02),beam)
		for part:AABB in CLOSED_ROOM_WINDOWS.shell(mid,size,apertures):
			_gallery_box(wing,part.size,part.get_center(),wall)
		room.furnish(mid,size,2)
		room.install(wing)
	for i in 5:
		var xp := (float(i)-2.0)*w*0.223
		_gallery_box(wing,Vector3(0.085,0.62,0.083),Vector3(xp,0.45,d*0.5+0.56),beam)
	_gallery_box(wing,Vector3(w+0.09,0.07,0.09),Vector3(0,0.76,d*0.5+0.56),cedar)
	# A short side landing gives the annex an address without adding an
	# unreachable collision stair or drawing one onto the playable lane.
	var stair_side := -1.0 if palette == "green" else 1.0
	for step in 4:
		_gallery_box(wing,Vector3(0.22,0.13,0.72),
			Vector3(stair_side*(w*0.48+step*0.20),0.11-step*0.15,d*0.49+0.29),beam)
	if open_lookout:
		# Use the existing generated pavilion, not a recolor of the high
		# hall. It sits on the surveyed brace deck like a smaller open belvedere.
		_cliff_kit(wing,"pavilion",Vector3(-.20,.19,.29),3.25,.88,-.08)
	else:
		var ceiling := Architecture.roof(w,d+0.32,1.02,0.50,0.43,_district_tiles(palette))
		ceiling.position.y=1.99
		wing.add_child(ceiling)
		_cliff_kit(wing,"bell_post",Vector3(w*.31,.18,d*.5+.13),.58,.95,PI*.19)
	var glow_at := wing.position + basis_*Vector3(-w*0.34,1.55,d*0.54+0.17)
	lamps.append(Transform3D(Basis.from_scale(Vector3(0.20,0.25,0.16)),glow_at))
	return wing


# Decorative on these pre-existing terraces. Use the imported mesh's LODs
# without the per-prop outline pass; no colliders or new textures.
func _cliff_kit(host:Node3D,key:String,at:Vector3,width:float,squash:float,yaw:float)->void:
	var scene:=load("res://assets/models/kit/%s.glb"%key) as PackedScene
	if scene==null:return
	var object:=scene.instantiate() as Node3D
	var bounds:=Kit._bounds(object)
	var scale_:=width/maxf(.001,maxf(bounds.size.x,bounds.size.z))
	object.name="GeneratedMountainPavilion" if key=="pavilion" else "GeneratedRockLedgeBellPost"
	object.scale=Vector3(scale_,scale_*squash,scale_)
	object.rotation.y=yaw
	object.position=at
	for mesh:MeshInstance3D in object.find_children("*","MeshInstance3D",true,false):
		mesh.lod_bias=.72
	host.add_child(object)

func _cliff_bench(wing: Node3D, w: float, d: float) -> void:
	# A compact natural ledge pocket, with a chipped nose that tapers away
	# to the uphill rock. It doesn't build a masonry platform across the face.
	var edge := PackedVector2Array([
		Vector2(-0.55,-1.04),Vector2(0.61,-1.0),Vector2(0.56,0.19),
		Vector2(0.43,0.52),Vector2(0.04,0.65),Vector2(-0.32,0.56),Vector2(-0.61,0.28),
	])
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in edge.size():
		var uv := edge[i]
		var top := -0.17+sin(float(i)*1.61)*0.14
		a.append(Vector3(uv.x*w,top,uv.y*d))
		b.append(Vector3(uv.x*w*0.81,-1.52+cos(float(i)*1.87)*0.35,(uv.y*0.45-0.44)*d))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in edge.size():
		var j := (i+1)%edge.size()
		for q: Vector3 in [Vector3(0,-0.13,-d*0.32),a[i],a[j],
			a[i],b[i],a[j],a[j],b[i],b[j]]:
			st.add_vertex(q)
	st.generate_normals()
	var shell := MeshInstance3D.new()
	shell.name = "BrokenCliffFooting"
	shell.mesh=st.commit()
	shell.material_override=Terrain.material()
	wing.add_child(shell)


func _cliff_service_access(owner: Node3D, terrain: Terrain, surface: PackedVector3Array,
		low: Node3D, high: Node3D) -> void:
	# A short landing and the steep, narrow upper worker's ladder explain
	# the access in silhouette. Everything stays outside the district paths.
	var timber := Mats.dark_wood()
	var landing := low.position+Vector3(-0.65,0.13,-3.06)
	var rung_top := high.position+Vector3(-1.06,-0.04,2.22)
	_gallery_box(owner,Vector3(1.12,0.18,1.32),landing,timber)
	var p := Vector3(landing.x,landing.y-0.08,landing.z+0.05)
	var delta := rung_top-p
	var side := Vector3(delta.z,0.0,-delta.x).normalized()*0.38
	for off: float in [-1.0,1.0]:
		_cliff_brace(owner,p+side*off,rung_top+side*off,0.11,timber)
	var steps:=clampi(ceili(delta.length()/0.42),1,26)
	for j in steps+1:
		var at:=p.lerp(rung_top,float(j)/float(steps))
		_cliff_brace(owner,at-side,at+side,0.095,timber)
	for t: float in [0.32,0.70]:
		var a:=p.lerp(rung_top,t)
		var b:=a+Vector3(1.38,0.0,0.0)
		b.y=minf(a.y,terrain.visual_surface_y(b.x,b.z,surface)-0.16)
		_cliff_brace(owner,a,b,0.15,timber)


func _cliff_brace(wing: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var slope := b-a
	if slope.length() < 0.16:
		return
	var work := Architecture._box(wing,Vector3(width,slope.length(),width),(a+b)*0.5,material)
	work.basis = Basis(Quaternion(Vector3.UP,slope.normalized()))
	work.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _retaining(x: float, y: float, below: float, z0: float, z1: float, masonry: Material, trim: Material, rock_seat := false) -> void:
	var span := z1 - z0
	var mid := (z0 + z1) * 0.5
	# Preserve each original wall collider and the original stair opening exactly.
	var w := StaticBody3D.new()
	w.position = Vector3(x - 0.4, (y + below) * 0.5 + 0.3, mid)
	var size := Vector3(0.9, y - below + 1.4, span)
	if not rock_seat:
		Architecture._box(w, size, Vector3.ZERO, masonry)
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	w.add_child(hit)
	add_child(w)
	if rock_seat:
		_rough_retaining(x, y, below, z0, z1, masonry, trim)
		return
	# Visual wall cap and base courses bind the district together from the valley lookout.
	var face := x - 0.87
	Architecture._box(self, Vector3(0.32, 0.30, span), Vector3(face, y + 0.72, mid), trim)
	Architecture._box(self, Vector3(0.42, 0.44, span), Vector3(face, below + 0.47, mid), trim)
	for j in 3:
		var z := lerpf(z0, z1, (j + 0.5) / 3.0)
		var foot := Architecture._box(self, Vector3(0.52, 2.71, 0.96), Vector3(face - 0.12, below + 1.43, z), masonry)
		foot.rotation.z = 0.075
		Architecture._box(self, Vector3(0.28, 1.48, 0.66), Vector3(face, y - 0.81, z), masonry)
		Architecture._box(self, Vector3(0.38, 0.19, 0.87), Vector3(face, y - 0.01, z), trim)


## Keep the physical railing line but stagger the ledge's face, breaks and
## upper coping. From below the town reads as short walls seated on rock.
func _rough_retaining(x: float, y: float, below: float, z0: float, z1: float,
		masonry: Material, trim: Material) -> void:
	var ledge := Node3D.new()
	ledge.name = "UpperTierBrokenRetaining_%d" % absi(roundi(z0))
	add_child(ledge)
	var length := z1-z0
	var count := ceili(length/2.25)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows := PackedVector3Array()
	for i in count+1:
		var end := i == 0 or i == count
		var z := lerpf(z0,z1,float(i)/count)
		if not end:
			z += sin(i*3.51+z0)*0.33
		var swell := 0.13+0.18*pow(absf(sin(i*1.58+z0*0.11)),2.0)
		var jump := 0.0 if end else 0.15*sin(i*1.91)+0.12*cos(i*2.23)
		rows.append(Vector3(x-0.94, y+0.83+jump, z))
		rows.append(Vector3(x-0.88-swell*0.30, y-1.05+jump*0.45, z+0.05))
		rows.append(Vector3(x-0.71-swell, below+1.38+jump, z-0.06))
		rows.append(Vector3(x-0.93-swell, below-0.16, z))
		if i<count:
			var next_z := lerpf(z0,z1,float(i+1)/count)
			var lip := Architecture._box(ledge,Vector3(0.31,0.22,maxf(0.34,next_z-z-0.10)),
				Vector3(x-0.89, y+0.86+jump,(z+next_z)*0.5),trim)
			lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in count:
		for j in 3:
			var at:=i*4+j
			for k in [at,at+4,at+1,at+1,at+4,at+5]:
				st.add_vertex(rows[k])
	st.generate_normals()
	var face := MeshInstance3D.new()
	face.mesh=st.commit()
	face.material_override=masonry
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ledge.add_child(face)


static func _district_tiles(kind: String) -> ShaderMaterial:
	var base: Color = {
		"grey": Color(0.28, 0.35, 0.43),
		"green": Color(0.19, 0.44, 0.35),
		"red": Color(0.61, 0.225, 0.115),
		"gold": Color(0.86, 0.57, 0.20),
	}[kind]
	var snow := 0.49 if kind in ["gold", "red"] else 0.565
	var painted := Mats.painted("tiles")
	if painted != null:
		return Mats.snowy(painted, 0.68, snow, Color(base.r / 0.55, base.g / 0.55, base.b / 0.55), true, 0.56, 0.95)
	return Mats.snowy(Mats.tile_texture(base), 1.40, snow, Color.WHITE, true, 0.58, 0.87)


func _gold_crown() -> Node3D:
	var crown := Architecture.pagoda(6.0, 7)
	var glazed := _district_tiles("gold")
	# Stretch only visual storeys, not the footing collider. The deep eaves and finial remain.
	var roof_index := 0
	for child in crown.get_children():
		if child is StaticBody3D:
			continue
		var visual := child as Node3D
		visual.position.y *= 1.20
		visual.scale.y *= 1.20
		if visual.get_child_count() < 1:
			continue
		var roof_mesh := visual.get_child(0) as MeshInstance3D
		if roof_mesh == null or roof_mesh.material_override == null:
			continue
		if roof_mesh.material_override == Mats.roof("grey") or roof_mesh.material_override == Mats.roof("green"):
			roof_mesh.material_override = _district_tiles("red") if roof_index in [2, 4] else glazed
			roof_index += 1
	return crown


func _eave_lamps(transforms: Array[Transform3D]) -> void:
	# Single unshadowed instance batch. No extra local lights across the skyline.
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.81, 0.29, 0.11)
	m.emission_enabled = true
	m.emission = Color(0.86, 0.25, 0.07)
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.82
	var shade := SphereMesh.new()
	shade.radius = 0.5
	shade.height = 1.0
	shade.radial_segments = 6
	shade.rings = 3
	shade.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shade
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var lights := MultiMeshInstance3D.new()
	lights.name = "DistrictEaves"
	lights.multimesh = mm
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lights)

