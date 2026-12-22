extends Node3D
class_name MountGloomWharf
## An ore transfer station, not a second Cloud Dock: a narrow basalt crossing feeds a
## timber trestle with a tiered weighhouse and a side berth over the north edge.

const HARBOR_ART := preload("res://scripts/dock_harbor_art.gd")
const PLANK_BATCH := preload("res://scripts/gloom_wharf_plank_batch.gd")
const FINISH := preload("res://scripts/gloom_wharf_finishes.gd")
const VOLCANO_CENTER := Vector2(-205.0, -905.0)
const OUT := Vector2(205.0, -20.0)
const DECK_Y := 0.84

var _wood: Material
var _seared: Material
var _deck_wood: Material
var _deck_repaired: Material
var _iron: StandardMaterial3D
var _stone: StandardMaterial3D
var _gold: StandardMaterial3D
var _fireglass: StandardMaterial3D
var _rope: StandardMaterial3D
var _hoist_line: MeshInstance3D
var _ore: Node3D
var _handwheel: Node3D
var _survey: HighMountain


static func gorge_height(x: float, z: float, original: float) -> float:
	var rel := Vector2(x, z) - VOLCANO_CENTER
	var axis := OUT.normalized()
	var along := rel.dot(axis)
	if along < 24.0 or along > 72.0:
		return original
	var across := rel.dot(Vector2(axis.y, -axis.x))
	var width := 1.0 - smoothstep(14.0, 29.0, absf(across + 1.5))
	var lip := smoothstep(24.0, 36.0, along)
	var far_side := 1.0 - smoothstep(56.0, 72.0, along)
	var h := lerpf(original, minf(original, 134.0), width * lip * far_side)
	# Cut a bench into the freight wall behind the blast furnace. The same
	# grid drives draw and collision, with two metres buried under the deck.
	var shop := smoothstep(25.,30.,along)*(1.-smoothstep(45.,51.,along))
	shop *= smoothstep(-34.,-29.,across)*(1.-smoothstep(-20.,-14.,across))
	return lerpf(h,minf(h,169.7),shop)


## Preserve the actual 12.72m-wide workshop deck after later mountain
## backdrop grading. The 4m native mesh needs all four adjacent samples
## below the wooden floor; the outside feather keeps the high massif.
static func freight_clearance(x:float,z:float,base:float)->float:
	var axis:=OUT.normalized()
	var rel:=Vector2(x,z)-VOLCANO_CENTER
	var across:=rel.dot(Vector2(axis.y,-axis.x))
	var along:=rel.dot(axis)
	if across< -37.0 or across> -6.0 or along< 22.0 or along> 54.0:return base
	var flat:=Vector2(maxf(0.0,maxf(-30.5-across,across+12.0)),maxf(0.0,maxf(28.0-along,along-47.5)))
	var cut:=1.0-smoothstep(0.0,6.0,flat.length())
	return lerpf(base,minf(base,169.70),cut)


func build(center: Vector3, destination: Vector3, lava: ShaderMaterial, circuit := false) -> Vector3:
	name = "MountGloomWharf"
	position = center
	var axis := OUT.normalized()
	var forward := Vector3(axis.x, 0, axis.y)
	var side := Vector3(axis.y, 0, -axis.x)
	basis = Basis(side, Vector3.UP, forward)
	_wood = Mats.snowy(Mats.wood_texture(),0.87,0.0,Color(0.61,0.55,0.50),false,0.96,0.76)
	_seared = Mats.snowy(Mats.wood_texture(),0.90,0.0,Color(0.34,0.29,0.28),false,0.96,0.84)
	_deck_wood=FINISH.deck_board()
	_deck_repaired=FINISH.deck_board(true)
	_iron=FINISH.fittings("iron")
	_stone=FINISH.fittings("basalt")
	_gold = _finish(Color(0.61, 0.27, 0.09), 0.49, 0.52)
	_rope=FINISH.fittings("rope")
	_fireglass = _finish(Color(1.0, 0.47, 0.14), 0.75, 0.0)
	_fireglass.emission_enabled = true
	_fireglass.emission = Color(1.0, 0.29, 0.05)
	_fireglass.emission_energy_multiplier = 1.3
	var station := StaticBody3D.new()
	station.name = "OreTransferTrestle"
	add_child(station)
	# An actual walking surface above the existing hot river; no changes to lava damage.
	_deck(station, 0, 4.25, -7.93, 11.0)
	_span(station, Vector3(0, -0.08, -11.5), Vector3(0, DECK_Y + 0.16, -7.88), 4.25, false)
	_span(station, Vector3(0, DECK_Y - 0.03, 10.50), Vector3(0, -0.08, 14.3), 4.25, false)
	# Keep the original wharf guards except at the new Secret Chasm connector.
	_guard(station, Vector3(2.02, DECK_Y, -7.90), Vector3(2.02, DECK_Y, 9.8))
	_guard(station, Vector3(-2.02, DECK_Y, -7.90), Vector3(-2.02, DECK_Y, -7.44))
	_guard(station, Vector3(-2.02, DECK_Y, -3.40), Vector3(-2.02, DECK_Y, 9.8))
	_survey = HighMountain.new()
	# The entire approach is walkable; the freight operations only occupy the left apron.
	_span(station, Vector3(0, -0.08, 20.5), Vector3(0, DECK_Y + 0.17, 23.94), 4.8, false)
	_deck(station, 0, 4.8, 23.8, 31.15)
	_deck(station, -1.90, 13.1, 31.10, 43.5)
	_guard(station, Vector3(-2.32, DECK_Y, 24.0), Vector3(-2.32, DECK_Y, 31.1))
	_guard(station, Vector3(2.32, DECK_Y, 24.0), Vector3(2.32, DECK_Y, 25.1))
	_guard(station, Vector3(-8.35, DECK_Y, 31.2), Vector3(-2.32, DECK_Y, 31.2))
	_passenger_shelter(station)
	_guard(station, Vector3(-8.35, DECK_Y, 31.2), Vector3(-8.35, DECK_Y, 33.05))
	_guard(station, Vector3(-8.35, DECK_Y, 36.00), Vector3(-8.35, DECK_Y, 43.4))
	_ore_yard(station)
	preload("res://scripts/brassworks.gd").new().install(self,station)
	if circuit:
		# The old wharf is freight-only; elevated lightning passenger lift is separate.
		_guard(station, Vector3(-8.35, DECK_Y, 43.4), Vector3(4.55, DECK_Y, 43.4))
		_guard(station, Vector3(4.55, DECK_Y, 36.0), Vector3(4.55, DECK_Y, 43.4))
	else:
		_guard(station, Vector3(-8.35, DECK_Y, 43.4), Vector3(4.55, DECK_Y, 43.4))
		_guard(station, Vector3(4.55, DECK_Y, 40.1), Vector3(4.55, DECK_Y, 43.4))
	_trestle(station)
	_weighhouse(station)
	_crane(station)
	_lamps(station)
	_ash_approach(station)
	_lava_gorge(lava)
	_survey.free()
	_survey = null

	# Ferry yaw comes from the actual two stops. Walk through its open local -X side,
	# not into either of the local +/-Z saddle rails, even if the arrival point moves.
	var berth := center + basis * Vector3(10.9, DECK_Y + 0.15, 37.1)
	var flight := destination - berth
	var yaw := atan2(flight.x, flight.z)
	var open_side := Vector3(cos(yaw), 0, -sin(yaw))
	var tip := berth - open_side * 2.18
	tip.y = center.y + DECK_Y + 0.405
	# Start inside the apron and below its plank top. That overlap buries
	# the seam even when a different arrival point changes the saddle yaw.
	var top := berth - open_side * 7.43
	top.y = center.y + DECK_Y - 0.091
	if not circuit:
		_span(station, basis.inverse() * (top - center), basis.inverse() * (tip - center), 2.2, true)
	return berth


# Extra cargo floor feeds the existing weighhouse and freight hoist. Stay
# inland of the berth opening and use the original bents as the load path.
func _ore_yard(station: StaticBody3D) -> void:
	_deck(station,-11.00,5.55,32.84,42.61)
	for edge: Array in [
		[Vector3(-13.60,DECK_Y,33.02),Vector3(-8.36,DECK_Y,33.02)],
		[Vector3(-13.60,DECK_Y,42.42),Vector3(-8.36,DECK_Y,42.42)]]:
		_guard(station,edge[0],edge[1])
	var art := HARBOR_ART.new()
	art.position = Vector3(-11.15,DECK_Y,38.0)
	art.timber = _wood
	art.dark_timber = _seared
	station.add_child(art)
	for z: float in [-4.35,0,4.07]:
		var head := Vector3(-2.23,-0.28,z)
		var foot := _foot(art.position+head)
		art.strut(Vector3(-2.28,-0.45,z),Vector3(4.39,-0.47,z),Vector2(0.31,0.40),_seared)
		art.strut(head,foot-art.position,Vector2(0.46,0.53),_seared)
		art.strut(head.lerp(foot-art.position,0.65),Vector3(3.24,-0.52,z-1.58),Vector2(0.32,0.36),_wood)
		_wharf_socket(art,art.position+head,foot,0.49)

	for x: float in [-1.85,1.88]:
		for z: float in [-0.53,3.03]:
			art.box(Vector3(x,1.39,z),Vector3(0.22,2.80,0.25),_seared)
			art.box(Vector3(x,0.12,z),Vector3(0.42,0.24,0.42),_stone)
			art.strut(Vector3(x,2.29,z),Vector3(x*0.66,2.66,z),Vector2(0.13,0.18),_seared)
	for h: float in [0.49,1.14]:
		art.box(Vector3(0,h,2.61),Vector3(3.43,0.13,0.65),_wood)
		for x:float in [-0.97,0.85]:
			art.crate(Vector3(x,h+0.065,2.63),0.78,"jade")
	art.crate(Vector3(0.99,0,0.35),1.24,"jade")
	art.crate(Vector3(-1.17,0,0.65),1.29,"jade")
	art.mooring(Vector3(-1.14,0,-1.23))
	art.mast(Vector3(-1.90,0,-1.67),Color(0.54,0.25,0.14),0.5)
	# Low windward lean-to, with a long sheet-metal eave toward the carts.
	art.working_roof(Vector3(0,2.66,1.27),
		[Vector2(-2.46,0.05),Vector2(-2.07,0.24),Vector2(2.18,0.84),Vector2(2.45,0.84)],
		2.32,_ash_roof(),_seared,5,false)
	for x:float in [-1.77,1.77]:
		art.box(Vector3(x,2.85,1.26),Vector3(0.20,0.23,4.08),_iron)
	art.flush("OreYardBuildingFittings")
	station.add_child(HangingLantern.new().build(art.position+Vector3(1.40,2.58,-0.74),0.26,false))


# Separate passengers from the ore hoist; existing approach and berth stay open.
# Sheltered bench run wraps the uphill end, with a view over the ferry at the other.
func _passenger_shelter(station: StaticBody3D) -> void:
	# Butt the apron extension against the old planks: no stacked square surfaces.
	_deck(station,6.075,7.35,25.05,31.10)
	_deck(station,7.20,5.10,31.10,34.02)
	var art := HARBOR_ART.new()
	art.name = "BasaltPassengerShelter"
	art.position = Vector3(6.10,DECK_Y,29.36)
	station.add_child(art)
	# Capture the rock surface under each bent, including the three outer sockets.
	for z: float in [-3.62,0.1,3.89]:
		var cap := Vector3(3.39,-0.32,z)
		var base := _foot(art.position+cap)
		art.strut(Vector3(-4.27,-0.39,z),cap,Vector2(0.42,0.52),_seared)
		art.strut(cap,base-art.position,Vector2(0.54,0.65),_seared)
		art.strut(cap.lerp(base-art.position,0.56),Vector3(-2.7,-0.43,z),Vector2(0.30,0.40),_wood)
		_wharf_socket(art,art.position+cap,base,0.66)

	# Wall is a windbreak, not a solid box across the waiting area.
	for z: float in [-2.56,0,2.56]:
		var wall := Vector3(3.10,0.62,z)
		art.box(wall,Vector3(0.57,1.24,2.56),_stone)
		art.box(wall+Vector3.UP*0.66,Vector3(0.75,0.14,2.56),_iron)
		art.box(Vector3(3.10,2.02,z),Vector3(0.17,1.31,2.52),_seared)
		for slat: float in [-0.86,-0.29,0.29,0.86]:
			art.box(Vector3(2.99,2.05,z+slat),Vector3(0.13,1.19,0.055),_wood)
	_collision(station,art.position+Vector3(3.10,1.36,0),Vector3(0.57,2.72,7.68))
	for z: float in [-3.81,0,3.81]:
		for x: float in [-1.62,3.10]:
			var column := Vector3(x,1.63,z)
			art.box(column,Vector3(0.28,3.26,0.31),_seared)
			art.box(Vector3(x,0.15,z),Vector3(0.47,0.30,0.50),_stone)
			art.box(Vector3(x,2.78,z),Vector3(0.53,0.13,0.46),Mats.lacquer())
			art.strut(Vector3(x,2.78,z),Vector3(lerpf(x,0.6,0.3),3.11,z),Vector2(0.16,0.19),_wood)
			if x < 0.0:
				_collision(station,art.position+column,Vector3(0.30,3.27,0.33))
	art.working_roof(Vector3(0.66,3.0,0),
		[Vector2(-2.90,0.20),Vector2(-2.37,0.12),Vector2(-1.45,0.64),Vector2(0.38,1.03),Vector2(2.81,0.38),Vector2(3.05,0.35)],
		4.15,_ash_roof(),_iron,8,false)
	var ochre := Color(0.57,0.20,0.12)
	for z: float in [-2.48,2.48]:
		art.cloth_panel(Vector3(-1.98,3.03,z-1.28),Vector3(-1.98,3.03,z+1.27),0.48,ochre)
		art.box(Vector3(2.54,0.57,z),Vector3(0.62,0.17,2.18),_wood)
		for end: float in [-0.83,0.83]:
			art.box(Vector3(2.54,0.26,z+end),Vector3(0.41,0.52,0.18),_seared)
		_collision(station,art.position+Vector3(2.54,0.33,z),Vector3(0.62,0.66,2.18))
	# Sealed amber marker in the windbreak; no new real-time light.
	art.box(Vector3(3.01,2.17,0),Vector3(0.12,0.33,0.7),_fireglass)
	art.box(Vector3(2.90,2.17,0),Vector3(0.12,0.45,0.075),_iron)
	art.box(Vector3(-2.16,2.94,0),Vector3(0.15,0.45,2.14),_seared)
	art.flush("PassengerShelterFittings")
	_ash_label(station,"FERRY WAITING",art.position+Vector3(-2.246,2.96,0),0.0051,-PI*0.5)
	for edge: Array in [
		[Vector3(2.32,DECK_Y,25.1),Vector3(9.59,DECK_Y,25.1)],
		[Vector3(9.59,DECK_Y,25.1),Vector3(9.59,DECK_Y,34.0)],
		[Vector3(9.59,DECK_Y,33.87),Vector3(4.47,DECK_Y,33.87)]]:
		_guard(station,edge[0],edge[1])


func _ash_roof(kind := "grey") -> Material:
	var base := Mats.roof(kind)
	var tex: Texture2D = base.get_shader_parameter("tex")
	var tint: Color = base.get_shader_parameter("tint")
	return Mats.snowy(tex,float(base.get_shader_parameter("scale")),0.0,tint.darkened(0.14),true,0.74,0.97)


func _finish(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _block(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	parent.add_child(mi)
	return mi


func _collision(parent: StaticBody3D, at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(axes, at)
	parent.add_child(cs)


func _strut(root: Node3D, a: Vector3, b: Vector3, size: Vector2, mat: Material) -> void:
	var d := b - a
	var up := Vector3.RIGHT if absf(d.normalized().y) > 0.985 else Vector3.UP
	_block(root, (a + b) * 0.5, Vector3(size.x, size.y, d.length()), mat).basis = Basis.looking_at(d, up)


func _deck(body: StaticBody3D, x: float, width: float, start: float, end: float) -> void:
	var length := end - start
	var batch := PLANK_BATCH.new()
	body.add_child(batch)
	_collision(body, Vector3(x, DECK_Y - 0.16, (start + end) * 0.5), Vector3(width, 0.32, length))
	var count := ceili(length / 0.43)
	var run := length / count
	for i in count:
		batch.box( Vector3(x, DECK_Y - 0.08, start + (float(i) + 0.5) * run),
			Vector3(width, 0.16, run - 0.013), _deck_repaired if i % 7 == 0 else _deck_wood)
	for s in [-1.0, 1.0]:
		batch.box( Vector3(x + float(s) * (width * 0.5 - 0.12), DECK_Y - 0.30, (start + end) * 0.5),
			Vector3(0.24, 0.37, length), _deck_repaired)
	batch.flush("StormDeckPlankBatch")



func _span(body: StaticBody3D, a: Vector3, b: Vector3, width: float, guard: bool) -> void:
	var d := b - a
	var axes := Basis.looking_at(d, Vector3.UP)
	var count := ceili(d.length() / 0.40)
	var run := d.length() / count
	var batch := PLANK_BATCH.new()
	body.add_child(batch)
	_collision(body, a.lerp(b, 0.5) - axes.y * 0.11, Vector3(width, 0.22, d.length() + 0.08), axes)
	for i in count:
		var mid := (float(i) + 0.5) / count
		batch.box(a.lerp(b,mid)-axes.y*0.10,Vector3(width,0.20,run-0.012),_deck_wood,axes)
	batch.flush("StormGangwayPlankBatch")
	for s in [-1.0, 1.0]:
		var side := axes.x * (width * 0.5 - 0.08) * float(s)
		_strut(body, a + side - axes.y * 0.19, b + side - axes.y * 0.19, Vector2(0.17, 0.24), _seared)
		if guard:
			# Leave the last reach aboard unobstructed.
			_guard(body, a + side, a.lerp(b, 0.69) + side)


func _guard(body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 1.8))
	var batch := HARBOR_ART.new()
	body.add_child(batch)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		batch.box( p + Vector3.UP * 0.53, Vector3(0.16, 1.06, 0.16), _seared)
	batch.strut( a + Vector3.UP * 0.91, b + Vector3.UP * 0.91, Vector2(0.15, 0.14), _seared)
	batch.strut( a + Vector3.UP * 0.51, b + Vector3.UP * 0.51, Vector2(0.056, 0.056), _rope)
	batch.flush("StormGuardVisualBatch")
	_collision(body, (a + b) * 0.5 + Vector3.UP * 0.49, Vector3(0.16, 1.0, a.distance_to(b)), Basis.looking_at(b - a, Vector3.UP))


func _trestle(body: StaticBody3D) -> void:
	# Make the great load-bearing triangles from the concept line up with
	# real basalt, not an arbitrary drop formula at the lip of the gorge.
	var art := HARBOR_ART.new()
	art.name = "SurveyedBasaltSeats"
	body.add_child(art)
	for ix in 4:
		var z := 28.0 + float(ix) * 4.28
		var w := 2.20 if ix == 0 else 4.18
		var x := 0.0 if ix == 0 else -1.7
		art.strut(Vector3(x - w - 0.6, 0.44, z), Vector3(x + w + 0.6, 0.44, z), Vector2(0.42, 0.57), _seared)
		for side: float in [-1.0, 1.0]:
			var p := Vector3(x + side*w, 0.22, z)
			var base := _foot(p)
			art.strut(p,base,Vector2(0.64,0.70),_seared)
			art.box(p-Vector3.UP*0.55,Vector3(0.78,0.25,0.84),_iron)
			art.strut(base.lerp(p,0.47),Vector3(x-side*w,0.19,z),Vector2(0.35,0.44),_wood)
			_wharf_socket(art,p,base,0.69)
			if ix > 0:
				var knee := _foot(p-Vector3(0,0,3.1))
				art.strut(p,knee,Vector2(0.39,0.45),_seared)
	art.flush("BasaltKeyedTrestle")


func _foot(head: Vector3) -> Vector3:
	var result := Vector3(head.x,minf(_gorge_rock(head)-1.23,head.y-1.30),head.z)
	var best := head.distance_to(result)
	for reach: float in [1.8,3.6,5.3,7.5,9.7,12.0,14.0]:
		for offset: float in [0.0,-0.9,0.9]:
			var p := head+Vector3(offset,0,-reach)
			p.y = minf(_gorge_rock(p)-1.13,head.y-maxf(1.44,reach*0.67))
			var cost := p.distance_to(head)+reach*0.17
			if cost < best:
				result = p
				best = cost
	return result


func _wharf_socket(art, head: Vector3, foot: Vector3, width: float) -> void:
	for j in range(1,29):
		var p := head.lerp(foot,float(j)/28.0)
		if p.y <= _gorge_rock(p):
			if p.y < -1.37:
				art.foot_socket(p-art.position,(head-foot).normalized(),width,_stone)
			return


## Same height samples/bilinear interpolation as HighMountain.ground_y.
## Mount Gloom is well above the town seam, so only the four nearby
## samples are needed. The values determine art; no terrain data changes.
func _gorge_rock(p: Vector3) -> float:
	var global := position+basis*p
	var step := HighMountain.STEP
	var x := floorf((global.x-HighMountain.X0)/step)*step+HighMountain.X0
	var z := floorf((global.z-HighMountain.Z0)/step)*step+HighMountain.Z0
	var u := (global.x-x)/step
	var v := (global.z-z)/step
	var low := lerpf(_survey.height_at(x,z),_survey.height_at(x+step,z),u)
	var high := lerpf(_survey.height_at(x,z+step),_survey.height_at(x+step,z+step),u)
	return lerpf(low,high,v)-position.y


func _weighhouse(body: StaticBody3D) -> void:
	# Stone-footed forge/warehouse, taller on the inland side. No blocking walls on the lane.
	var o := Vector3(-5.25, DECK_Y, 36.80)
	_block(body, o + Vector3(0, -0.25, 0), Vector3(5.25, 0.48, 4.55), _stone)
	for x in [-2.12, 2.12]:
		for z in [-1.86, 1.86]:
			_block(body, o + Vector3(x, 1.62, z), Vector3(0.28, 3.23, 0.28), Mats.lacquer())
			_collision(body, o + Vector3(x, 1.62, z), Vector3(0.34, 3.23, 0.34))
	for z in [-1.77, 1.77]:
		_block(body, o + Vector3(0, 1.16, z), Vector3(4.04, 2.32, 0.16), _seared)
		_collision(body, o + Vector3(0, 1.16, z), Vector3(4.04, 2.32, 0.16))
		for x in [-1.32, -0.4, 0.52, 1.44]:
			_block(body, o + Vector3(x, 1.55, z * 1.064), Vector3(0.48, 0.90, 0.10), _fireglass)
			_block(body, o + Vector3(x, 1.55, z * 1.10), Vector3(0.07, 0.90, 0.07), _seared)
	_block(body, o + Vector3(0, 3.04, 0), Vector3(4.8, 0.30, 3.92), Mats.lacquer())
	# Staggered metal storm roofs shelter a narrow ash vent. The downhill
	# wall stays inside the original office envelope; no railing is shifted.
	var art := HARBOR_ART.new()
	art.position=o
	body.add_child(art)
	var skin:=_ash_roof("grey")
	art.working_roof(Vector3.UP*3.12,
		[Vector2(-2.96,0),Vector2(-2.38,0.19),Vector2(-0.20,1.44)],
		2.58,skin,_iron,4)
	art.working_roof(Vector3.UP*3.12,
		[Vector2(-0.43,0.95),Vector2(2.45,0.35),Vector2(2.83,0.23)],
		2.44,skin,_seared,4)
	art.box(Vector3(-0.23,4.15,0),Vector3(0.12,0.54,4.49),_seared)
	for z:float in [-1.52,-0.48,0.55,1.57]:
		art.box(Vector3(-0.16,4.23,z),Vector3(0.07,0.23,0.79),_fireglass)
		art.box(Vector3(-0.116,4.24,z),Vector3(0.08,0.34,0.09),_iron)
	art.box(Vector3(-1.65,4.39,1.35),Vector3(0.58,2.31,0.63),_stone)
	art.box(Vector3(-1.65,5.49,1.35),Vector3(0.85,0.26,0.84),_iron)
	for x:float in [-1.84,1.84]:
		for z:float in [-1.84,1.84]:
			art.box(Vector3(x,0.63,z),Vector3(0.44,0.64,0.32),_stone)
	for x: float in [-1.33,0.0,1.33]:
		art.cloth_panel(Vector3(x-0.48,2.69,-1.90),Vector3(x+0.48,2.69,-1.90),0.41,Color(0.74,0.19,0.13))
	art.flush("AshWeighhouseStormSkin")


func _crane(body: StaticBody3D) -> void:
	# Jib reaches over the back lip, away from the dolphin's takeoff arc.
	var p := Vector3(-5.7, DECK_Y, 40.95)
	var tip := p + Vector3(-3.15, 5.25, 4.5)
	_block(body, p + Vector3.UP * 0.16, Vector3(1.98, 0.32, 1.7), _stone)
	_collision(body, p + Vector3.UP * 0.58, Vector3(1.25, 1.16, 1.10))
	_strut(body, p, p + Vector3.UP * 4.7, Vector2(0.39, 0.39), _seared)
	_strut(body, p + Vector3(0, 1.25, 0), tip, Vector2(0.28, 0.44), _wood)
	_strut(body, p + Vector3.UP * 4.7, tip, Vector2(0.051, 0.051), _rope)
	for side in [-1.0, 1.0]:
		_strut(body, p + Vector3(side * 0.77, 0.18, 0), p + Vector3.UP * 2.2, Vector2(0.23, 0.24), _seared)
	_handwheel = Node3D.new()
	_handwheel.position = p + Vector3(0.0, 1.36, -0.31)
	body.add_child(_handwheel)
	for i in 4:
		_block(_handwheel, Vector3.ZERO, Vector3(0.80, 0.10, 0.13), _gold).rotation.z = float(i) * PI * 0.25
	_hoist_line = _block(body, tip, Vector3(0.057, 1.0, 0.057), _rope)
	_ore = Node3D.new()
	_ore.position = tip
	body.add_child(_ore)
	_block(_ore, Vector3.ZERO, Vector3(0.79, 0.57, 0.68), _seared)
	for x in [-0.31, 0.31]:
		_block(_ore, Vector3(x, 0, 0), Vector3(0.078, 0.64, 0.75), _iron)
	for z in [-0.15, 0.17]:
		var ox := _block(_ore, Vector3(0.10, 0.30, z), Vector3(0.34, 0.18, 0.25), _gold)
		ox.rotation.y = z * 3.8
	# The sling actually lands on a lower loading stage, not in mid-air.
	var shelf := tip - Vector3.UP * 8.92
	for i in 6:
		_block(body, shelf + Vector3(0, -0.095, (float(i) - 2.5) * 0.42), Vector3(2.60, 0.19, 0.41), _wood)
	for x in [-1.14, 1.14]:
		var edge := shelf + Vector3(float(x), -0.22, 0.89)
		_strut(body, edge, Vector3(-7.2 + float(x) * 0.62, DECK_Y - 0.68, 41.5), Vector2(0.24, 0.30), _seared)
		_strut(body, edge, Vector3(-7.2 + float(x) * 0.62, DECK_Y - 6.3, 41.5), Vector2(0.23, 0.26), _seared)
	_ore.set_meta("cable_origin", tip)
	_update_hoist(0.0)
	for v in [Vector3(-2.9, DECK_Y + 0.32, 39.6), Vector3(-3.43, DECK_Y + 0.30, 41.6), Vector3(-7.82, DECK_Y + 0.25, 39.65)]:
		_block(body, v, Vector3(0.74, 0.60, 0.63), _wood)
		_block(body, v + Vector3.UP * 0.04, Vector3(0.80, 0.09, 0.69), _iron)


func _lamps(body: StaticBody3D) -> void:
	for p in [Vector3(-2.27, DECK_Y, 25.5), Vector3(2.27, DECK_Y, 29.6),
			Vector3(4.44, DECK_Y, 33.55), Vector3(4.44, DECK_Y, 40.62), Vector3(-2.58, DECK_Y, 33.15)]:
		_block(body, p + Vector3.UP * 1.03, Vector3(0.16, 2.08, 0.16), _seared)
		body.add_child(HangingLantern.new().build(p + Vector3(0, 2.25, 0.24), 0.23, false))
		_block(body, p + Vector3(0, 2.25, 0.13), Vector3(0.13, 0.13, 0.42), _seared)
	# Two compact pools of light mark the landward turn and saddle lane.
	# The harbor stays dark between them and this adds no shadow passes.
	for lamp: Vector3 in [Vector3(2.27,DECK_Y+2.10,29.78),Vector3(4.44,DECK_Y+2.12,40.27)]:
		var pool:=OmniLight3D.new()
		pool.name="HoneyGlassLandingGlow"
		pool.position=lamp
		pool.light_color=Color(1.0,0.585,0.268)
		pool.light_energy=2.1
		pool.omni_range=5.85
		pool.omni_attenuation=1.45
		pool.shadow_enabled=false
		body.add_child(pool)


## The warm amber route starts outside the green mine portal, crosses the
## lava at the existing rope rails, then runs to the existing saddle lane.
## Short land strips follow the surveyed basalt; signs, banners and reflector
## studs are outside the wheel/hoof lanes. None of these pieces adds collision.
func _ash_approach(station: StaticBody3D) -> void:
	var art := HARBOR_ART.new()
	art.name = "AshTrailWayfinding"
	station.add_child(art)
	var basalt := Mats.snowy(Mats.stone_texture(),0.73,0.0,Color(0.30,0.25,0.22),false,0.97,0.60)
	var lighter := Mats.snowy(Mats.stone_texture(),0.76,0.0,Color(0.49,0.36,0.27),false,0.94,0.49)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for run in [Vector2(-23.2,-11.88),Vector2(14.65,20.25)]:
		var rows := ceili((run.y-run.x)/0.51)
		for i in range(rows+1):
			var f := float(i)/float(rows)
			var z := lerpf(run.x,run.y,f)
			for side:float in [-1.0,0.0,1.0]:
				var spread := 1.10 + 0.15*sin(z*1.19 + side)
				var q := Vector3(sin(z*0.54)*0.18+side*spread,0,z)
				q.y = _gorge_rock(q)+0.042
				st.set_uv(Vector2(q.x,q.z)*0.54)
				st.add_vertex(q)
		# Author indices after each row to keep the river's decks separate.
		# The second strip starts after the first strip's final row.
		var base := 0 if run.x<0 else (ceili((-11.88+23.2)/0.51)+1)*3
		for i in rows:
			for j in 2:
				var a := base+i*3+j
				for k in [a,a+1,a+4,a,a+4,a+3]:
					st.add_index(k)
	st.generate_normals()
	var path_skin := MeshInstance3D.new()
	path_skin.name = "FittedCinderTread"
	path_skin.mesh = st.commit()
	path_skin.material_override = basalt
	path_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	station.add_child(path_skin)
	# Claim the usable route in strong repeated strokes rather than a
	# continuous row of luminaires: ore-green behind, amber toward the berth.
	for p in [Vector3(-2.14,0,-20.4),Vector3(2.44,0,-15.9),
			Vector3(2.46,0,15.26),Vector3(-2.67,0,19.1)]:
		var y := _gorge_rock(p)
		var pos := Vector3(p.x,y,p.z)
		art.round_piece(pos+Vector3.UP*0.20,0.33,0.57,lighter,0.78)
		art.box(pos+Vector3.UP*0.47,Vector3(0.43,0.09,0.40),_iron)
		for side:float in [-1.0,1.0]:
			art.box(pos+Vector3(0,0.37,side*0.25),Vector3(0.28,0.117,0.03),_fireglass)
	for z:float in [-7.33,-4.58,-1.78,1.03,3.91,6.85,9.35,24.72,27.15,29.86]:
		for x:float in [-1.58,1.58]:
			art.box(Vector3(x,DECK_Y+0.016,z),Vector3(0.34,0.03,0.108),_gold)
	# A steam-blackened ore gate frames the ferry ahead, leaving a 4.4 m
	# opening over the existing ramp. Its upper beam is above both players
	# and keeps the view to the volcano and the distant summit.
	var arch_z := 22.98
	for x:float in [-2.62,2.62]:
		var p := Vector3(x,0,arch_z)
		p.y = _gorge_rock(p)
		art.box(p+Vector3.UP*0.32,Vector3(0.61,0.66,0.63),lighter)
		art.box(Vector3(x,(4.05+p.y)*0.50,arch_z),Vector3(0.26,4.15-p.y,0.27),_seared)
		art.strut(Vector3(x,3.20,arch_z),Vector3(x*0.79,3.90,arch_z),Vector2(0.15,0.19),_wood)
	art.box(Vector3(0,4.09,arch_z),Vector3(5.68,0.24,0.31),_seared)
	art.working_roof(Vector3(0,4.21,arch_z),
		[Vector2(-3.03,0.26),Vector2(-2.42,0.0),Vector2(2.42,0.0),Vector2(3.03,0.26)],
		0.86,_ash_roof(),_seared,3,false)
	for side:float in [-1.0,1.0]:
		var x := side*2.18
		art.cloth_panel(Vector3(x-0.34,3.84,arch_z-0.20),
			Vector3(x+0.34,3.84,arch_z-0.20),0.78,Color(0.69,0.17,0.12))
	art.box(Vector3(0,3.62,arch_z-0.22),Vector3(2.67,0.53,0.18),_stone)
	_ash_label(art,"BEAR’S PEAK FERRY",Vector3(0,3.63,arch_z-0.32),0.0048,PI)
	_ash_label(art,"JADEITE MINE",Vector3(0,3.63,arch_z+0.23),0.0043,0.0)
	var sign := Vector3(-3.36,0,-16.6)
	sign.y=_gorge_rock(sign)
	art.box(sign+Vector3.UP*0.89,Vector3(0.16,1.81,0.16),_seared)
	art.box(sign+Vector3.UP*1.52,Vector3(1.91,0.42,0.18),_seared)
	_ash_label(art,"ASH CROSSING   ↑",sign+Vector3(0,1.53,-0.104),0.0036,PI)
	art.flush("AshApproachMaterialBatches")


func _ash_label(host:Node3D,caption:String,at:Vector3,pixel:float,yaw:float)->void:
	var label := Label3D.new()
	label.text = caption
	label.position = at
	label.rotation.y = yaw
	label.font_size = 55
	label.pixel_size = pixel
	label.outline_size = 6
	label.modulate = Color(1.0,0.76,0.38)
	host.add_child(label)


func _lava_gorge(lava: ShaderMaterial) -> void:
	# Deep, non-navigable flows: no extra particles or dynamic lights on Android.
	var basalt := _stone
	for p in [Vector3(-11.0, -23.5, 35.4), Vector3(12.2, -25.0, 40.1), Vector3(-14.4, -26.0, 43.9)]:
		var ribs := _block(self, p, Vector3(4.3, 24.0, 6.7), basalt)
		ribs.rotation.z = p.x * 0.02
	var start := Vector3(-13, -35.8, 41.5)
	for coord in [Vector3(-8.8, -36.1, 44.1), Vector3(-1.3, -36.3, 46.8),
			Vector3(5.0, -36.8, 49.3), Vector3(10.4, -37.0, 48.7), Vector3(15.1, -37.3, 51.0)]:
		var finish: Vector3 = coord
		var center := start.lerp(finish, 0.5)
		var d := finish - start
		_block(self, center, Vector3(2.2, 0.14, d.length() + 0.25), lava).basis = Basis.looking_at(d, Vector3.UP)
		start = finish


func _update_hoist(t: float) -> void:
	var at: Vector3 = _ore.get_meta("cable_origin")
	var loop := fposmod(t, 18.0)
	var lower := smoothstep(2.0, 6.5, loop) - smoothstep(9.2, 14.5, loop)
	var len := lerpf(1.53, 8.3, lower)
	_hoist_line.position = at - Vector3.UP * (len * 0.5)
	_hoist_line.scale.y = len
	_ore.position = at - Vector3.UP * (len + 0.26)
	_ore.rotation.y = sin(t * 1.12) * 0.13
	_handwheel.rotation.z = len * 2.0


var _scan := 0.
var _working := false

func _process(dt: float) -> void:
	# Check the load itself, not the crater center or a single viewport.
	_scan-=dt
	if _scan<=0.:
		_scan=.35
		_working=false
		var at := to_global(Vector3(-5.7,DECK_Y,40.95))
		for pet in get_tree().get_nodes_in_group("pet"):
			if pet.controlled and not pet.puppet and not pet.roster_dormant and pet.global_position.distance_squared_to(at)<110.*110.:
				_working=true
				break
	if _ore and _working:
		_update_hoist(Time.get_ticks_msec() * 0.001)
