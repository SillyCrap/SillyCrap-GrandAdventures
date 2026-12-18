extends Node3D
class_name CityTiers
## Jade Valley grows up the hill (docs/refs/world_map.jpg: the great city climbing the mountain's foot): three
## walled terraces stepping up the valley's east slope above the city, each a street of houses (red, green and
## gold roofs, two storeys) behind a stone retaining wall, stone stairs up the middle, lanterns strung along the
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

var houses: Array = []
var pagoda: Node3D
var _gallery_blocks: Dictionary = {}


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
	# Low slate shops, green guild halls, and dark red halls beneath a gold crown.
	const DISTRICTS := [["grey", "grey", "green", "grey"],
		["green", "green", "green", "grey"], ["red", "red", "grey", "red"]]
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
			var roof_kind: String = DISTRICTS[i][house_index]
			var h := Architecture.house(5.0, 4.6, stores, roof_kind)
			_remap_roofs(h, roof_kind, _district_tiles(roof_kind))
			if i == 2 and stores == 2 and house_index == 3:
				# Upper district hall rises above the standard shop roof tier.
				_tier_hall(h)
			h.position = Vector3(t[1] - 3.6, y, z)
			# Pull the nearest middle-tier shops back from the public steps.
			# The resulting frontage has a place to stop as well as pass through.
			if i == 1 and z == -65:
				h.position += Vector3(0.62, 0.0, 0.76)
			if i == 1 and z == -57:
				h.position += Vector3(0.30, 0.0, 0.32)
			h.rotation.y = -PI * 0.5
			if i == 2:
				var seat: Vector4 = CROWN_SHELVES[house_index]
				h.position = Vector3(seat.x, y + seat.y, seat.z)
				h.rotation.y = deg_to_rad(seat.w)
				crown_houses.append(h)
				_rock_plinth(h.position, y, h.rotation.y, Vector2(5.2,4.85), house_index, masonry, coping)
			add_child(h)
			houses.append(h)
			for storey in stores:
				var q := 1.0 - 0.22 * storey
				for off: float in [-1.7, -0.83, 0.83, 1.7]:
					var loc := h.position + h.basis * Vector3(off * q, 2.96 + 3.0 * storey, 2.3 * q + 0.22)
					var span := Vector3(0.21, 0.25 if storey == 0 else 0.19, 0.16)
					lamps.append(Transform3D(Basis.from_scale(span), loc))
			house_index += 1
			k += 1
		for z in range(int(Z0) + 2, int(Z1), 6):
			if absf(z - STAIR_Z) < STAIR_W + 1.0:
				continue
			add_child(HangingLantern.new().build(Vector3(t[0] + 0.6, y + 2.4, z), 0.35, z % 18 == 0))
			Architecture._box(self, Vector3(0.12, 2.6, 0.12), Vector3(t[0] + 0.25, y + 1.3, z), Mats.dark_wood())
		if i == 1:
			# The tea landing and its two sheltered middle-tier galleries stay put.
			_covered_gallery(Vector3(t[1] - 4.22, y, -85.0), "green", lamps)
			_covered_gallery(Vector3(t[1] - 4.64, y, -61.0), "grey", lamps)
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
	_covered_gallery(join, "red", lamps, atan2(-along.z,along.x))
	if _level != null and _level.terrain is Terrain:
		_north_cliff_annexes(_level.terrain,lamps)
		_middle_market_landing(_level.terrain, masonry, coping, lamps)
		_crown_path(_level.terrain, masonry, coping)
	_flush_gallery_blocks()
	_eave_lamps(lamps)
	return self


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
				stairs.add_vertex(profile[j])
	stairs.generate_normals()
	var facing := MeshInstance3D.new()
	facing.name = "MiddleClimbFlagstones"
	facing.mesh = stairs.commit()
	facing.material_override = masonry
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
				stone_nose.add_vertex(points[ix])
	stone_nose.generate_normals()
	var nose := MeshInstance3D.new()
	nose.name = "StoneTreadNoses"
	nose.mesh = stone_nose.commit()
	nose.material_override = trim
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
	var carpet := Architecture._box(terrace, Vector3(3.15,0.13,7.7),Vector3(-76.65,y+0.025,-67.0),masonry)
	carpet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 7:
		for j in 2:
			_gallery_box(terrace,Vector3(1.15,0.049,0.94),
				Vector3(-77.32+j*1.26,y+0.098,-70.12+i*1.02),trim if (i+j)%3==0 else masonry)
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
	plaque.position = Vector3(-0.52,1.92,0)
	plaque.rotation.y = -PI*0.5
	shelter.add_child(plaque)
	for iz in 5:
		var loc := shelter.position+Vector3(-0.62,1.84,(float(iz)-2)*0.39)
		lamps.append(Transform3D(Basis.from_scale(Vector3(0.14,0.22,0.14)),loc))
	for dx: float in [-0.53,0.53]:
		_gallery_box(terrace,Vector3(0.27,0.38,0.43),
			Vector3(-76.73+dx,y+0.19,-63.63),masonry)
	_gallery_box(terrace,Vector3(1.50,0.14,0.51),Vector3(-76.73,y+0.45,-63.63),cedar)
	_tea_prop_collision(terrace,Vector3(-76.73,y+0.25,-63.63),Vector3(1.52,0.50,0.53))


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
func _covered_gallery(at: Vector3, palette: String, lamps: Array[Transform3D], yaw := -PI*0.5) -> void:
	var link := Node3D.new()
	link.name = "LanternGallery_%d_%d" % [absi(roundi(at.x)), absi(roundi(at.z))]
	link.position = at
	link.rotation.y = yaw
	add_child(link)
	var beam := Mats.lacquer()
	var dark := Mats.dark_wood()
	var plaster := Mats.plaster()
	var paper := Mats.paper(1.20)
	_gallery_box(link, Vector3(3.95,0.25,1.79), Vector3(0,3.77,0), dark)
	_gallery_box(link, Vector3(3.86,0.22,1.85), Vector3(0,5.81,0), beam)
	_gallery_box(link, Vector3(3.78,0.62,1.64), Vector3(0,4.10,0), beam)
	_gallery_box(link, Vector3(3.70,1.03,0.12), Vector3(0,4.96,-0.76),plaster)
	_gallery_box(link, Vector3(3.54,0.055,0.11), Vector3(0,4.44,0.83), Mats.gold())
	for post: float in [-1.89,-0.94,0.0,0.94,1.89]:
		_gallery_box(link, Vector3(0.13,1.54,0.14), Vector3(post,5.12,0.83), beam)
		_gallery_box(link, Vector3(0.29,0.16,0.19), Vector3(post,5.75,0.84), dark)
	for window: float in [-1.42,-0.47,0.47,1.42]:
		_gallery_box(link, Vector3(0.76,0.91,0.07), Vector3(window,5.02,0.77),paper)
		_gallery_box(link, Vector3(0.044,0.91,0.10), Vector3(window,5.02,0.82),dark)
		_gallery_box(link, Vector3(0.77,0.050,0.10), Vector3(window,5.03,0.82),dark)
	var roof := Architecture.roof(3.96,1.90,0.74,0.41,0.45,_district_tiles(palette))
	roof.position.y = 5.92
	link.add_child(roof)
	for s: float in [-1.0,1.0]:
		var loc := at + link.basis * Vector3(s*1.55,5.45,1.14)
		lamps.append(Transform3D(Basis.from_scale(Vector3(0.27,0.33,0.24)),loc))
		_gallery_box(link, Vector3(0.05,0.43,0.05), Vector3(s*1.55,5.75,1.14),dark)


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
	var paper := Mats.paper(0.91)
	_cliff_bench(wing,w,d)
	_gallery_box(wing, Vector3(w+0.26,0.23,d+0.29),Vector3(0,0,0),beam)
	_gallery_box(wing, Vector3(w+0.14,0.12,d+0.91),Vector3(0,0.13,0.32),cedar)
	_gallery_box(wing, Vector3(w-0.16,1.71,d-0.15),Vector3(0,1.01,0),wall)
	_gallery_box(wing, Vector3(w+0.08,0.16,d+0.17),Vector3(0,1.91,0),beam)
	for side: float in [-1.0,1.0]:
		var sx := side*w*0.42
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
	for index in 3:
		var xp := (float(index)-1.0)*w*0.262
		_gallery_box(wing,Vector3(w*0.185,0.81,0.055),Vector3(xp,1.15,d*0.5-0.015),paper)
		_gallery_box(wing,Vector3(0.044,0.85,0.078),Vector3(xp,1.15,d*0.5+0.02),beam)
		_gallery_box(wing,Vector3(w*0.19,0.048,0.088),Vector3(xp,1.16,d*0.5+0.02),beam)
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
	var ceiling := Architecture.roof(w,d+0.23,0.78,0.48,0.35,_district_tiles(palette))
	ceiling.position.y = 1.99
	wing.add_child(ceiling)
	var glow_at := wing.position + basis_*Vector3(-w*0.34,1.55,d*0.54+0.17)
	lamps.append(Transform3D(Basis.from_scale(Vector3(0.20,0.25,0.16)),glow_at))
	return wing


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


static func _remap_roofs(house: Node3D, kind: String, new_finish: Material) -> void:
	var original := Mats.roof(kind)
	for n in house.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override == original:
			mi.material_override = new_finish


static func _tier_hall(house: Node3D) -> void:
	# A visible lantern hall over an existing building footprint, not a new ground obstacle.
	Architecture._box(house, Vector3(2.25, 1.44, 2.1), Vector3(0.0, 7.45, 0.0), Mats.lacquer())
	Architecture._window(house, Vector3(0.0, 7.43, 1.07), 0.86, 0.61, 1.13)
	var r := Architecture.roof(2.45, 2.34, 0.79, 0.72, 0.44, _district_tiles("gold"))
	r.position.y = 8.17
	house.add_child(r)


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

