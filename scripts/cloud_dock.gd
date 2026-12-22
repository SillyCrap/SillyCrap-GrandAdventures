extends Node3D
class_name CloudDock
## Timber terminal at the end of Ridge. The central boarding path and the east shrine exit stay open.

const HARBOR_ART := preload("res://scripts/dock_harbor_art.gd")
const CLOSED_MONITOR := preload("res://scripts/visual/closed_room.gd")
const WINDOW_ROOMS := preload("res://scripts/visual/window_rooms.gd")
const STONE_FINISH := preload("res://scripts/visual/atlas_stone_material.gd")
const EAST_STONE_COLOR := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const EAST_STONE_NORMAL := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const MAIN_Y := 32.0
const LOWER_Y := 29.65
const LOOKOUT_Y := 34.62
const LOWER_START := Vector3(49.55, MAIN_Y, -70.0)
const LOWER_END := Vector3(49.55, LOWER_Y, -74.25)
const LOOKOUT_START := Vector3(47.7, MAIN_Y, -56.0)
const LOOKOUT_END := Vector3(47.7, LOOKOUT_Y + 0.006, -60.18)
var dock: StaticBody3D
var tower: StaticBody3D
var crane: StaticBody3D
var gangway_in: Vector3
var gangway_end: Vector3
const ROPE_DROP := 3.5
const HOIST_PERIOD := 16.0
var hoists: Array[Dictionary] = []
var _iron: StandardMaterial3D
var _rope: StandardMaterial3D
var _trim: StandardMaterial3D
var _rock_surface: Terrain
var _rock_mesh_vertices := PackedVector3Array()


func build(berth: Vector3, next_stop: Vector3, rock_surface: Terrain = null, circuit := false) -> CloudDock:
	name = "CloudDockTerminal"
	_rock_surface = rock_surface
	if rock_surface != null:
		_rock_mesh_vertices = rock_surface.visual_surface_vertices()
	# Existing material slots and batches: make the cargo fittings read
	# as worked metal and the safety ropes as fiber rather than swatches.
	_iron = _worn_fitting(Color("#687980"),0.59,0.60,0.74)
	_rope = Mats.fiber_finish(true).duplicate() as StandardMaterial3D
	_rope.uv1_triplanar = true
	_rope.uv1_scale = Vector3.ONE * 3.2
	_rope.normal_scale = .73
	_trim = _worn_fitting(Color("#eec77e"),0.52,0.56,0.43)
	dock = _deck("MainWharf", Vector3(58.15, MAIN_Y, -71.98), Vector2(12.1, 9.57))
	_supports(dock, 5.73, 4.45, 8.6)
	_rail(dock, Vector3(-5.83, 0, -4.68), Vector3(-5.83, 0, -1.45))
	_rail(dock, Vector3(5.83, 0, -4.68), Vector3(5.83, 0, -3.29))
	_rail(dock, Vector3(5.83, 0, 0.02), Vector3(5.83, 0, 2.49))
	_east_cargo_spur()
	preload("res://scripts/cloud_long_quay.gd").build(self,circuit)
	preload("res://scripts/cloud_quay_vapor.gd").attach(self,_rock_surface)
	# The three low scenic banks are baked and separately culled; existing
	# narrow wind ribbons remain, and no collider/weather effect is added.
	if _rock_surface != null:
		add_child(preload("res://assets/scenery/cloud_dock_cumulus.scn").instantiate())
	preload("res://scripts/cloud_rock_walk.gd").attach(self,_rock_surface)
	preload("res://scripts/cloud_ice_trees.gd").build(self,_rock_surface,_rock_mesh_vertices)
	preload("res://scripts/cloud_far_wharves.gd").attach(self,_rock_surface)
	preload("res://scripts/cloud_far_geology.gd").attach(self,_rock_surface)
	preload("res://scripts/cloud_far_pier_rows.gd").attach(self,_rock_surface,_rock_mesh_vertices)
	# Leave the narrow north-west opening for the gangway and the rest of the front protected.
	_rail(dock, Vector3(-5.83 if circuit else -1.30, 0, -4.69), Vector3(5.83, 0, -4.69))
	var lower := _deck("LowerLoadingApron", Vector3(49.65, LOWER_Y, -76.92), Vector2(8.8, 6.0))
	_supports(lower, 4.09, 2.64, 7.6)
	# Continue onto a full-width handling apron instead of ending at the crane.
	# The original stair, ferry opening and both motion envelopes remain unchanged.
	_rail(lower, Vector3(-4.17, 0, 2.86), Vector3(-4.17, 0, 1.57))
	_rail(lower, Vector3(-4.17, 0, -1.32), Vector3(-4.17, 0, -2.80))
	_west_freight_quay()
	_rail(lower, Vector3(-4.17, 0, -2.80), Vector3(4.17, 0, -2.80))
	_rail(lower, Vector3(4.17, 0, -2.80), Vector3(4.17, 0, 2.84))
	_rail(lower, Vector3(-4.17, 0, 2.84), Vector3(-1.60, 0, 2.84))
	_rail(lower, Vector3(1.35, 0, 2.84), Vector3(4.17, 0, 2.84))
	_stair("LowerApronStair", LOWER_START, LOWER_END, 2.45)
	_deck("LowerStairSill", Vector3(49.55, 32.04, -69.97), Vector2(2.46, 0.57))
	tower = _deck("LookoutPlatform", Vector3(47.05, LOOKOUT_Y, -65.02), Vector2(5.75, 8.2))
	_supports(tower, 2.55, 3.77, 3.3)
	_rail(tower, Vector3(-2.69, 0, -3.95), Vector3(-2.69, 0, 3.75))
	_rail(tower, Vector3(-2.69, 0, -3.95), Vector3(2.69, 0, -3.95))
	_rail(tower, Vector3(2.69, 0, -3.95), Vector3(2.69, 0, 3.75))
	_stair("LookoutStair", LOOKOUT_START, LOOKOUT_END, 2.35)
	_deck("LookoutStairLanding", Vector3(47.7, LOOKOUT_Y, -60.70), Vector2(2.35, 1.06))
	_pavilion(Vector3(46.95, LOOKOUT_Y, -65.8))
	_entry_gate(Vector3(52.52, MAIN_Y, -52.1))
	_ridge_arrival_lane()
	_freight_shelter(Vector3(61.55, MAIN_Y, -63.5))
	crane = _crane_at(Vector3(62.35, MAIN_Y, -72.0), 1.0, -0.68)
	_crane_at(Vector3(44.0, LOWER_Y, -78.03), 0.72, 0.60)
	_gangway(berth, next_stop, not circuit)
	_passenger_markers(circuit)
	for p in [Vector3(57.24, MAIN_Y, -73.65), Vector3(59.4, MAIN_Y, -72.5), Vector3(62.1, MAIN_Y, -74.65), Vector3(45.9, LOWER_Y, -74.9),
			Vector3(52.15, LOWER_Y, -78.4), Vector3(57.13, MAIN_Y, -65.55)]:
		_crate(p)
		_barrel(p + Vector3(0.71, 0, -0.4))
	for p in [Vector3(52.6, MAIN_Y, -75.2), Vector3(56.5, MAIN_Y, -75.1), Vector3(63.5, MAIN_Y, -68.15), Vector3(52.9, LOWER_Y, -77.6)]:
		_lantern_post(p)
	_update_hoists(0.0, 1.0)
	return self


func _mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _worn_fitting(tint: Color, rough: float, metal: float, relief: float) -> StandardMaterial3D:
	var m := _mat(tint,rough,metal)
	# Use the finer footing scan as a neutral pitting pattern, not the
	# headwall's packed normal/roughness image as a three-channel normal.
	m.albedo_texture = EAST_STONE_COLOR
	m.normal_texture = EAST_STONE_NORMAL
	m.normal_enabled = true
	m.normal_scale = relief
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.1
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _static(label: String, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	add_child(body)
	return body


func _deck(label: String, at: Vector3, size: Vector2) -> StaticBody3D:
	var body := _static(label, at)
	var batch := HARBOR_ART.new()
	body.add_child(batch)
	_collider(body, Vector3(size.x, 0.38, size.y), Vector3(0, -0.19, 0))
	var n := ceili(size.y / 0.34)
	var run := size.y / n
	for i in n:
		var z := float(i) * run - size.y * 0.5 + run * 0.5
		batch.box(Vector3(0, -0.055, z), Vector3(size.x, 0.11, run - 0.012), Mats.dark_wood() if i % 8 == 1 else Mats.wood())
	for z in [-1.0, 1.0]:
		batch.box(Vector3(0, -0.22, z * size.y * 0.5), Vector3(size.x + 0.12, 0.26, 0.23), Mats.dark_wood())
	for x in [-1.0, 1.0]:
		batch.box(Vector3(x * (size.x * 0.5 - 0.03), -0.21, 0), Vector3(0.20, 0.28, size.y), Mats.dark_wood())
	batch.flush("DeckPlankBatches")
	return body


## Each bent either lands straight on rock or leans back into the cliff, rather than
## ending at an arbitrary height. Footings and braces are visual: the route above is unchanged.
func _supports(body: Node3D, half_x: float, half_z: float, drop: float) -> void:
	var wood := Mats.dark_wood()
	var structure := HARBOR_ART.new()
	structure.name = "RockAnchoredTrestle"
	body.add_child(structure)
	var rows: Array[Array] = []
	for z: float in [-half_z, 0.0, half_z]:
		var bent: Array[Vector3] = []
		var heads: Array[Vector3] = []
		structure.strut(Vector3(-half_x, -0.47, z), Vector3(half_x, -0.47, z), Vector2(0.33, 0.46), wood)
		for px: float in [-half_x, -half_x * 0.32, half_x * 0.32, half_x]:
			var head := Vector3(px, -0.32, z)
			var foot := _find_rock_anchor(body.position + head, drop) - body.position
			var thickness := clampf(0.35 + (head.y - foot.y) * 0.014, 0.35, 0.61)
			structure.strut(head, foot, Vector2(thickness, thickness * 1.04), wood)
			structure.box(head - Vector3.UP * 0.22, Vector3(thickness + 0.13, 0.22, thickness + 0.12), _iron)
			if _rock_surface and head.distance_to(foot) > 1.60:
				var seat := _exposed_rock_contact(body.position + head, body.position + foot) - body.position
				if seat.y <= -1.35:
					structure.foot_socket(seat, (head-foot).normalized(), thickness)
			bent.append(foot)
			heads.append(head)
		_brace_bent(structure, heads, bent, wood)
		rows.append([heads, bent])
	# Longitudinal bracing gives the tall harbor posts a continuous load path.
	for j in rows.size() - 1:
		var ah: Array = rows[j][0]
		var af: Array = rows[j][1]
		var bh: Array = rows[j + 1][0]
		var bf: Array = rows[j + 1][1]
		for k in [0, 3]:
			var a: Vector3 = ah[k]
			var b: Vector3 = bh[k]
			structure.strut(a.lerp(af[k], 0.10), b.lerp(bf[k], 0.10), Vector2(0.27, 0.33), wood)
			for frac: float in [0.24, 0.57]:
				if (a.y - float((af[k] as Vector3).y)) * frac > 1.25 or (b.y - float((bf[k] as Vector3).y)) * frac > 1.25:
					structure.strut(a.lerp(af[k], frac), b.lerp(bf[k], frac + 0.23), Vector2(0.24, 0.28), wood)

	structure.flush("BatchedRockAnchoredTrestle")


func _brace_bent(root, heads: Array[Vector3], feet: Array[Vector3], wood: Material) -> void:
	for i in heads.size() - 1:
		var a := heads[i]
		var b := heads[i + 1]
		if maxf(a.y - feet[i].y, b.y - feet[i + 1].y) < 2.4:
			continue
		root.strut(a.lerp(feet[i], 0.31), b.lerp(feet[i + 1], 0.31), Vector2(0.27, 0.30), wood)
		root.strut(a.lerp(feet[i], 0.78), b.lerp(feet[i + 1], 0.16), Vector2(0.24, 0.26), wood)
		root.strut(b.lerp(feet[i + 1], 0.77), a.lerp(feet[i], 0.32), Vector2(0.22, 0.25), wood)


func _find_rock_anchor(head: Vector3, fallback_drop: float) -> Vector3:
	if _rock_surface == null:
		return head - Vector3.UP * fallback_drop
	var best := Vector3(head.x, minf(head.y - 0.85, _rock_height_for_pile(head.x, head.z) - 0.95), head.z)
	var cost := best.distance_to(head)
	# The ridge terrace rises to the south. Most piles remain near-vertical; only reach
	# inward when the outer footing would otherwise cling to a very low gorge floor.
	for reach: float in [1.8, 3.4, 5.1, 6.8, 8.4, 10.1, 12.0]:
		var z := head.z + reach
		var x := move_toward(head.x, 54.1, reach * 0.14)
		var stone := _rock_height_for_pile(x, z)
		var foot := Vector3(x, minf(head.y - maxf(1.1, reach * 0.90), stone - 1.10), z)
		var fit := foot.distance_to(head) + reach * 0.24
		if fit < cost:
			cost = fit
			best = foot
	return best


## Follow the timber's actual axis to its highest point touching rock; a
## vertical Y sample at the tip alone leaves awkward unconnected collars.
func _exposed_rock_contact(head: Vector3, foot: Vector3) -> Vector3:
	if _rock_surface == null:
		return foot
	var before := head
	for step in range(1,19):
		var at := head.lerp(foot,float(step)/18.0)
		# Use rendered rock for the visible seam; keep selecting feet from
		# min(collider, visible) so the timber still embeds in both surfaces.
		if at.y < _rock_surface.visual_surface_y(at.x, at.z, _rock_mesh_vertices):
			var low := at
			var high := before
			for i in 7:
				var m := (low+high)*0.5
				if m.y < _rock_surface.visual_surface_y(m.x,m.z,_rock_mesh_vertices):
					low = m
				else:
					high = m
			return high
		before = at
	return foot


## Weathered slate gives the pilgrim a clear reading from stair to gate to
## plank deck. Branch markings lead to the lookout and freight stairs.
## Tops sit flush with the packed-snow floor, no gameplay blocker or collider.
func _ridge_arrival_lane() -> void:
	var lane := HARBOR_ART.new()
	lane.name = "RidgeStoneArrivalLane"
	lane.position.y = MAIN_Y
	add_child(lane)
	var tones := []
	for tint: Color in [Color(0.82,0.85,0.89),Color(0.68,0.72,0.79),Color(0.74,0.76,0.77)]:
		tones.append(Mats.snowy(Mats.stone_texture(),1.48,0.23,tint,false,0.97,0.64))
	var shoulders := []
	for tint: Color in [Color(.88,.92,.96),Color(.79,.84,.91),Color(.89,.91,.95)]:
		shoulders.append(Mats.snowy(Mats.stone_texture(),1.48,.68,tint,false,.97,.52))
	var centers := [Vector2(52.52,-49.54),Vector2(52.52,-52.72),Vector2(53.05,-56.25),
		Vector2(53.69,-61.22),Vector2(54.6,-65.5),Vector2(55.54,-68.56)]
	_lane_stones(lane,centers,tones,2.36,7105,shoulders)
	_lane_stones(lane,[Vector2(52.22,-56.18),Vector2(50.70,-54.86),Vector2(47.82,-54.66),Vector2(47.70,-56.05)],tones,1.17,3928,shoulders)
	_lane_stones(lane,[Vector2(54.65,-65.76),Vector2(51.89,-67.55),Vector2(49.55,-69.58)],tones,1.29,9922,shoulders)
	_lane_stones(lane,[Vector2(65.26,-61.40),Vector2(65.39,-59.74),Vector2(64.60,-57.85),Vector2(62.63,-56.59)],tones,1.48,6094,shoulders)
	lane.flush("RidgeSlatePaths")


func _lane_stones(lane, points: Array, materials: Array, width: float, salt: int, shoulders: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var heading := (b-a).normalized()
		var side := Vector2(-heading.y,heading.x)
		var count := maxi(2,ceili(a.distance_to(b)*1.68))
		var step := a.distance_to(b)/count
		# Three loose courses, staggered joints with a worn uneven edge.
		for n in count:
			for row in 3:
				if row != 1 and rng.randf() < 0.15:
					continue
				var offset := rng.randf_range(-0.06,0.06)
				var drift := (float(row)-1.0)*width/3.0+offset
				var t := (float(n)+0.48 + (0.07 if row%2!=0 else -0.04))/count
				var spot := a.lerp(b,t)+side*drift
				var yaw := atan2(heading.x,heading.y)+rng.randf_range(-0.14,0.14)
				var h := rng.randf_range(0.058,0.087)
				var choose := rng.randi_range(0,materials.size()-1)
				# Outer courses catch the powder off the wind-scoured tread.
				# Brick transforms and the established travel lane stay intact.
				var finish: Material = shoulders[choose] if row!=1 and (n+i*3+row)%5!=0 else materials[choose]
				lane.box(Vector3(spot.x,0.052,spot.y),Vector3(width/3.0-offset-0.044,h,step-0.041),
					finish,Basis(Vector3.UP,yaw))


func _rock_height_for_pile(x: float, z: float) -> float:
	var collision_y := _rock_surface.ground_y(x, z)
	var visible_y := _rock_surface.visual_surface_y(x, z, _rock_mesh_vertices)
	return minf(collision_y, visible_y)


func _stair(label: String, a: Vector3, b: Vector3, width: float) -> void:
	_planked_link(label, a, b, width, true)


func _gangway(berth: Vector3, next_stop: Vector3, install_deck := true) -> void:
	var cruise := next_stop - berth
	var yaw := atan2(cruise.x, cruise.z)
	# The saddle has ropes on local +/-Z but is open across +/-X. Approach the plateau-facing X side.
	var out := Vector3(cos(yaw), 0, -sin(yaw))
	gangway_end = berth + out * 2.85
	# Rise gently above the saddle’s highest bob so the passenger does not hit its deck lip.
	gangway_end.y = MAIN_Y + 0.59
	gangway_in = gangway_end + out * 1.85
	gangway_in.y = MAIN_Y + 0.02
	if install_deck:_planked_link("FerryGangway", gangway_in, gangway_end, 2.42, true, 0.48)


func _planked_link(label: String, a: Vector3, b: Vector3, width: float, guarded: bool, rail_start := 0.0) -> void:
	var body := _static(label, a)
	var batch := HARBOR_ART.new()
	body.add_child(batch)
	var dv := b - a
	var walk := Vector3(dv.x, 0, dv.z).normalized()
	var cross := Vector3(walk.z, 0, -walk.x)
	var rot := Basis.looking_at(dv.normalized(), Vector3.UP)
	_collider(body, Vector3(width, 0.20, dv.length() + 0.05), dv * 0.5 - rot.y * 0.10, rot)
	var horizontal := Vector2(dv.x, dv.z).length()
	var n := ceili(horizontal / 0.28)
	for i in n:
		var mid := (float(i) + 0.5) / n
		batch.box(dv*mid-Vector3.UP*0.08,Vector3(width,0.16,horizontal/n-0.013),Mats.wood(),
			Basis.looking_at(walk,Vector3.UP))
	batch.flush("GangwayPlankBatch")
	for i in [-1.0, 1.0]:
		var offset: Vector3 = cross * (width * 0.5 - 0.055) * float(i)
		_beam(body, offset - Vector3.UP * 0.22, dv + offset - Vector3.UP * 0.22, Vector2(0.19, 0.3), Mats.dark_wood())
		if guarded:
			_rail(body, offset + dv * rail_start, dv + offset)


func _rail(root: Node3D, a: Vector3, b: Vector3) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 1.55))
	var batch := HARBOR_ART.new()
	root.add_child(batch)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		batch.round_piece(p+Vector3.UP*0.47,0.115,0.98,Mats.dark_wood())
		batch.round_piece(p+Vector3.UP*0.13,0.134,0.13,_iron)
		batch.round_piece(p+Vector3.UP*0.94,0.127,0.10,Mats.wood())
		if i == n:
			continue
		var q := a.lerp(b, float(i + 1) / n)
		for y in [0.46, 0.80]:
			var start := p + Vector3.UP * float(y)
			var end := q + Vector3.UP * float(y)
			batch.laid_rope(start,end,.0215,.07,HARBOR_ART.laid_rope_finish())
	batch.flush("RopeRailVisualBatch")
	var v := b - a
	var rot := Basis.looking_at(v.normalized(), Vector3.UP)
	_collider(root, Vector3(0.14, 0.80, v.length()), (a + b) * 0.5 + Vector3.UP * 0.42, rot)


func _roof_finish(kind: String, snow_amount: float) -> ShaderMaterial:
	# Preserve the shared roof shader; only these dock eaves use wind-scoured tile caps.
	var material := Mats.roof(kind).duplicate() as ShaderMaterial
	material.set_shader_parameter("snow", snow_amount)
	# Oxidized tile has relief but should not read as glitter from the dock.
	material.set_shader_parameter("roughness", 0.73)
	material.set_shader_parameter("bump", 0.78)
	material.set_shader_parameter("parallax", 0.014)
	return material


func _pavilion(at: Vector3) -> void:
	var body := _static("GoldenLookout", at)
	for x in [-1.8, 1.8]:
		for z in [-1.56, 1.56]:
			_box(body, Vector3(0.42, 0.20, 0.42), Vector3(x, 0.10, z), Mats.stone())
			_box(body, Vector3(0.23, 3.2, 0.23), Vector3(x, 1.65, z), Mats.lacquer(), true)
			_hang(body, Vector3(x * 1.15, 2.95, z * 1.16), 0.22, false)
	for z in [-1.58, 1.58]:
		_box(body, Vector3(4.16, 0.26, 0.25), Vector3(0, 2.85, z), Mats.lacquer())
		_box(body, Vector3(4.22, 0.08, 0.28), Vector3(0, 3.04, z), _trim)
	var low := Architecture.roof(4.0, 3.6, 0.81, 0.68, 0.34, _roof_finish("red", 0.31))
	low.position.y = 3.16
	body.add_child(low)
	for x in [-1.0, 1.0]:
		_box(body, Vector3(0.28, 0.75, 0.28), Vector3(x, 4.05, 0), Mats.lacquer())
	var high := Architecture.roof(2.56, 2.15, 1.04, 0.49, 0.34, _roof_finish("gold", 0.22))
	high.position.y = 4.30
	body.add_child(high)
	_box(body, Vector3(2.17, 0.11, 0.20), Vector3(0, 5.46, 0), _trim)


func _entry_gate(at: Vector3) -> void:
	# The painted paifang uses old cedar joined with corbels and iron shoes.
	# The unchanged post shapes retain the original clear opening.
	var body := _static("CloudDockPaifang", at)
	var fittings := HARBOR_ART.new()
	body.add_child(fittings)
	var worn := _cedar(true)
	var cedar := _cedar(false)
	var oxide := _mat(Color(0.59,0.16,0.074),0.89,0.0)
	for side: float in [-1.0, 1.0]:
		var x := side * 2.32
		_box(body, Vector3(0.46, 3.64, 0.50), Vector3(x, 1.82, 0), cedar, true)
		_box(body, Vector3(0.68, 0.30, 0.68), Vector3(x, 0.15, 0), Mats.stone(), true)
		fittings.box(Vector3(x,0.32,0),Vector3(0.59,0.21,0.59),_iron)
		fittings.box(Vector3(x,0.76,0.264),Vector3(0.24,0.65,0.032),worn)
		fittings.box(Vector3(x,2.80,0),Vector3(0.53,0.12,0.55),_iron)
		fittings.box(Vector3(x,3.32,0),Vector3(0.74,0.24,0.73),worn)
		fittings.box(Vector3(x,3.57,0),Vector3(1.13,0.15,0.90),cedar)
		fittings.box(Vector3(x,3.72,0),Vector3(1.44,0.12,0.63),worn)
		for z: float in [-0.21,0.21]:
			fittings.strut(Vector3(x,2.68,z),Vector3(x-side*0.63,3.43,z),Vector2(0.19,0.22),worn)
			fittings.strut(Vector3(x,3.23,z),Vector3(x+side*0.71,3.63,z),Vector2(0.14,0.18),cedar)
		fittings.strut(Vector3(x-side*0.31,2.91,0.32),Vector3(x+side*0.50,2.91,0.32),Vector2(0.1,0.11),worn)
		_dock_pennant(body,fittings,Vector3(x+side*0.36,2.88,0.35),oxide)
		_hang(body, Vector3(side*2.94, 3.69, 0.68), 0.34, false)
		for y: float in [0.33,2.8]:
			fittings.round_piece(Vector3(x+side*0.15,y,0.3),0.033,0.043,_trim,1.0,Basis(Vector3.RIGHT,PI*0.5))
	fittings.box(Vector3(0,3.43,0),Vector3(6.01,0.33,0.49),worn)
	fittings.box(Vector3(0,3.65,0.08),Vector3(6.21,0.12,0.57),cedar)
	var cap := Architecture.roof(5.82, 1.73, 1.15, 0.67, 0.48, _roof_finish("grey", 0.24))
	cap.position.y = 3.86
	body.add_child(cap)
	_eave_fittings(fittings,Vector3.UP*3.86,5.82,1.73,0.67,0.48,worn)
	fittings.box(Vector3(0,3.14,0.344),Vector3(2.92,0.58,0.16),_trim)
	fittings.box(Vector3(0,3.14,0.421),Vector3(2.81,0.50,0.058),worn)
	_route_text(body, "CLOUD DOCK", Vector3(0,3.16,0.46), 0.0049, Color(1.0,0.79,0.39))
	fittings.flush("CedarJoineryAndOxideHardware")


func _cedar(dark: bool) -> ShaderMaterial:
	var color := Color(0.39,0.26,0.16) if dark else Color(0.73,0.49,0.29)
	return Mats.snowy(Mats.wood_texture(),0.87,0.04,color,false,0.82,0.73)


func _route_text(parent: Node3D, message: String, at: Vector3, scale_: float, tint: Color) -> void:
	var title := Label3D.new()
	title.text = message
	title.font_size = 64
	title.pixel_size = scale_
	title.modulate = tint
	title.outline_size = 6
	title.position = at
	title.no_depth_test = false
	parent.add_child(title)


func _dock_pennant(parent: Node3D, fittings, at: Vector3, fabric: StandardMaterial3D) -> void:
	# Sculpt a short forked hanging work flag. Its top hem wraps the timber rod.
	var cloth := MeshInstance3D.new()
	cloth.position = at
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 6
	var columns := 6
	for j in rows:
		for i in columns:
			for uv: Vector2 in [Vector2(i,j),Vector2(i,j+1),Vector2(i+1,j+1),Vector2(i,j),Vector2(i+1,j+1),Vector2(i+1,j)]:
				var u := uv.x/columns
				var t := uv.y/rows
				var fork := (1.0-absf(u*2.0-1.0))*0.23*pow(t,6.0)
				surf.set_uv(Vector2(u,t))
				surf.add_vertex(Vector3((u-0.5)*0.41+0.095*t*t,-1.14*t+fork,0.025*cos(u*TAU*1.3)+0.09*t*t))
	surf.generate_normals()
	cloth.mesh = surf.commit()
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.material_override = fabric
	parent.add_child(cloth)
	fittings.strut(at+Vector3(-0.24,0.02,0.02),at+Vector3(0.25,0.02,0.02),Vector2(0.035,0.046),_trim)
	for x: float in [-0.14,0.14]:
		fittings.box(at+Vector3(x,0.013,0.015),Vector3(0.044,0.071,0.061),_trim)


func _eave_fittings(fittings, at: Vector3, w: float, d: float, over: float, lift: float, wood: Material) -> void:
	var long := (w+2.0*over)*0.5
	var short := (d+2.0*over)*0.5
	# Exactly the eave profile from Architecture.roof; cheeks in cedar and
	# small patinated caps on the outer tile ends, not a solid gold strip.
	for z: float in [-short,short]:
		var previous := Vector3.ZERO
		for i in 15:
			var t := float(i)/14.0*2.0-1.0
			var p := at+Vector3(t*long,lift*pow(absf(t),5.0)-0.051,z)
			if i>0:
				fittings.strut(previous,p,Vector2(0.095,0.10),wood)
			if i%2==1:
				fittings.box(p+Vector3(0,0.018,signf(z)*0.042),Vector3(0.072,0.081,0.044),_trim)
			previous = p


## Readable from the summit gate before the wharf drops into view.
## Both boards stay beyond the passenger centerline. Their base timbers
## run down through the powder and are pinned into surface stone.
func _passenger_markers(circuit := false) -> void:
	var way := HARBOR_ART.new()
	way.name = "CedarPassengerWayfinding"
	add_child(way)
	var cedar := _cedar(false)
	var dark := _cedar(true)
	var paint := _mat(Color(0.64,0.38,0.14),0.87,0.0)
	var rows := [
		[Vector3(56.58,MAIN_Y,-58.27),-0.23, "FERRY EAST →" if circuit else "FERRY   ↖"],
		[Vector3(56.94,MAIN_Y,-67.20),-0.08, "ISLANDS →" if circuit else "01 · FERRY   ↖"],
		[Vector3(64.40,MAIN_Y,-60.63),0.16, "ISLAND FERRY →" if circuit else "EAST FREIGHT   →"],
	]
	for row: Array in rows:
		var o: Vector3 = row[0]
		var base := Node3D.new()
		base.position = o
		base.rotation.y = row[1]
		way.add_child(base)
		var axes := Basis(Vector3.UP,base.rotation.y)
		way.box(o+Vector3.UP*0.02,Vector3(0.73,0.36,0.61),Mats.stone(),axes)
		for x: float in [-0.22,0.22]:
			way.box(o+axes*Vector3(x,0.90,0),Vector3(0.14,1.66,0.14),cedar,axes)
			way.box(o+axes*Vector3(x,0.31,0),Vector3(0.19,0.12,0.19),_iron,axes)
		way.box(o+Vector3.UP*1.51, Vector3(1.76,0.52,0.18),dark,axes)
		way.box(o+axes*Vector3(0,1.74,0.11), Vector3(1.86,0.06,0.06),paint,axes)
		way.box(o+axes*Vector3(0,1.27,0.11), Vector3(1.83,0.046,0.05),paint,axes)
		_route_text(base,row[2],Vector3(0,1.51,0.102),0.0036,Color(1.0,0.78,0.34))
	# Two small painted-inlaid boarding arrows at the only break in the north rail.
	# Keep them on the fixed wharf. Nothing is added to the moving gangway or dolphin.
	var direction:=Vector3.RIGHT if circuit else Vector3.FORWARD
	var cross:=direction.cross(Vector3.UP)
	for p: Vector3 in [Vector3(55.11,MAIN_Y+0.013,-70.47),Vector3(54.55,MAIN_Y+0.013,-73.20)]:
		way.strut(p-direction*.41,p+direction*.35,Vector2(0.091,0.015),paint)
		for side: float in [-1.0,1.0]:
			way.strut(p+cross*side*.19+direction*.08,p+direction*.36,Vector2(0.081,0.015),paint)
	way.flush("PostsNamedAndAnchored")


func _freight_shelter(at: Vector3) -> void:
	# Gold-roof dispatch hall and little watch lantern above it, the landmark
	# in the overview map. Open west face: existing porters and paths remain.
	at += Vector3(0.28, 0, 0.18)
	var body := _static("GoldRoofDispatchHall", at)
	var details := HARBOR_ART.new()
	var cedar := _cedar(false)
	var dark := _cedar(true)
	body.add_child(details)
	for x: float in [-2.35, 2.35]:
		for z: float in [-2.82, 0.0, 2.82]:
			_box(body, Vector3(0.31, 3.28, 0.31), Vector3(x, 1.65, z), cedar, true)
			details.box(Vector3(x, 0.12, z), Vector3(0.59,0.24,0.59), Mats.stone())
			details.box(Vector3(x, 2.96, z), Vector3(0.57,0.24,0.52), dark)
			details.strut(Vector3(x, 2.33, z), Vector3(x*0.80, 3.11, z), Vector2(0.16,0.18), dark)
	for z: float in [-2.82,0.0,2.82]:
		details.box(Vector3(0, 3.09, z), Vector3(5.31,0.23,0.28), dark)
		details.box(Vector3(0, 3.24, z), Vector3(5.48,0.045,0.31), _trim)
	for x: float in [-2.35,2.35]:
		details.box(Vector3(x, 3.09, 0), Vector3(0.29,0.22,6.03), cedar)
	# Latticed freight-office wall on the uphill side, with a low service
	# counter and two lit windows; no wall crosses the walking aisles.
	var office_panes := SurfaceTool.new()
	office_panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section: float in [-1.45,1.45]:
		details.box(Vector3(2.31,1.20,section),Vector3(0.14,2.35,2.45),dark)
		var opening := Basis(Vector3.UP,-PI*.5)
		var glass := Vector3(2.225,1.79,section)
		WINDOW_ROOMS.surround(details,glass,1.70,.875,opening,cedar)
		WINDOW_ROOMS.add_pane(office_panes,glass,1.70,.875,
			opening,false,.31,false,WINDOW_ROOMS.FREIGHT,section)
		for step in 5:
			details.box(Vector3(2.169,1.79,section+(float(step)-2.0)*0.35),Vector3(0.075,0.98,0.045),cedar)
		details.box(Vector3(2.171,1.79,section),Vector3(0.075,0.055,1.81),cedar)
	WINDOW_ROOMS.install(body,office_panes)
	details.box(Vector3(1.89,1.02,0), Vector3(0.70,0.13,5.47), Mats.wood())
	# Unequal gold freight slopes and a long lantern monitor. This is a
	# cargo transfer shed, not a pagoda with crates placed underneath.
	var panels := _roof_finish("gold",0.17)
	details.working_roof(Vector3.UP*3.34,
		[Vector2(-3.10,-0.04),Vector2(-0.85,1.08),Vector2(0.15,1.08),Vector2(3.07,0.02)],
		3.62,panels,dark,5,false)
	for z: float in [-2.66,2.66]:
		details.strut(Vector3(-2.34,3.11,z),Vector3(-0.85,4.42,z),Vector2(0.14,0.17),dark)
		details.strut(Vector3(2.34,3.11,z),Vector3(0.15,4.42,z),Vector2(0.14,0.17),dark)
	details.working_roof(Vector3(-0.35,4.94,0),
		[Vector2(-0.98,0),Vector2(0.11,0.52),Vector2(0.92,0.04)],
		2.41,panels,cedar,3,false)
	for z: float in [-2.06,-0.71,0.65,1.97]:
		details.cloth_panel(Vector3(-2.46,3.18,z-0.34),Vector3(-2.46,3.18,z+0.42),0.30,
			Color(0.65,0.19,0.12) if z<0.0 else Color(0.58,0.7,0.68))
	var roof_monitor:=CLOSED_MONITOR.new()
	for x: float in [-1.05,0.35]:
		var side:=signf(x+.35)
		roof_monitor.pane(Vector3(x-side*.041,4.61,0.),4.38,.48,false,Basis(Vector3.UP,side*PI*.5))
		for z: float in [-2.13,-1.42,-0.71,0,0.71,1.42,2.13]:
			details.box(Vector3(x,4.62,z),Vector3(0.17,0.60,0.11),dark)
		details.box(Vector3(x,4.87,0),Vector3(0.18,0.16,4.58),cedar)
	roof_monitor.furniture.box(Vector3(-.35,4.37,0.),Vector3(1.34,.075,4.40),Color("#927155"))
	roof_monitor.furniture.box(Vector3(-.35,4.86,0.),Vector3(1.37,.075,4.41),Color("#644934"))
	for z in [-1.90,-.69,.69,1.90]:
		roof_monitor.furniture.box(Vector3(-.35,4.65,z),Vector3(1.35,.096,.17),Color("#ac784e"))
	roof_monitor.install(body)
	# Visible freight authority reads from the covered, uphill loading aisle.
	var identity := Node3D.new()
	identity.position = Vector3(-2.56,2.78,0)
	identity.rotation.y = -PI*0.5
	body.add_child(identity)
	details.box(Vector3(-2.56,2.78,0),Vector3(0.161,0.46,2.37),dark)
	_route_text(identity,"FREIGHT DISPATCH",Vector3(0,0,0.092),0.0028,Color(0.97,0.77,0.42))
	for z: float in [-2.2,2.2]:
		_hang(body,Vector3(-2.58,3.16,z),0.33,false)
	for z: float in [-1.85,1.60]:
		details.crate(Vector3(1.57,0,z),1.15,"honey")
	details.flush("DispatchHallDetails")


## East headland wraps around the cliff instead of extending one rectangular
## pier. The upper walk rejoins the dispatch yard; the lower link is trucks/
## handcarts only by convention, not another gameplay gate. Ferry coordinates
## and the entire north-west ramp are deliberately untouched.
const EAST_WORK_PATH := [
	Vector3(63.84,32.01,-73.59), Vector3(66.38,32.24,-73.40),
	Vector3(69.42,32.58,-72.99), Vector3(72.66,32.99,-72.25),
	Vector3(74.91,33.31,-70.34), Vector3(75.27,33.41,-68.58),
	Vector3(74.14,33.43,-67.04), Vector3(72.10,33.32,-66.36),
	Vector3(70.34,33.12,-65.22), Vector3(68.51,32.77,-63.85),
	Vector3(66.75,32.34,-62.10), Vector3(65.24,32.01,-61.67)
]
const EAST_OUT := [1.63,1.56,1.68,2.06,2.15,2.21,1.91,1.71,1.63,1.33,1.24,1.21]
const EAST_IN := [1.59,1.52,1.58,1.86,1.68,1.51,1.46,1.53,1.61,1.36,1.21,1.19]


func _east_cargo_spur() -> void:
	var origin:Vector3=EAST_WORK_PATH[0]
	var work := _static("EasternFreightLoop",origin)
	var planks := SurfaceTool.new()
	planks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patched := SurfaceTool.new()
	patched.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var sides: Array[PackedVector3Array] = []
	var structure := HARBOR_ART.new()
	structure.name="PinnedEastFreightTrestles"
	work.add_child(structure)
	var footing_finish := STONE_FINISH.finish(Mats.stone(), EAST_STONE_COLOR, EAST_STONE_NORMAL, &"cloud-dock")
	footing_finish.resource_name = "East Freight dressed stone"
	var wood := Mats.dark_wood()
	var area := 0.0
	for i in EAST_WORK_PATH.size():
		var p:Vector3=EAST_WORK_PATH[i]-origin
		var around:Vector3=EAST_WORK_PATH[mini(i+1,EAST_WORK_PATH.size()-1)]-EAST_WORK_PATH[maxi(i-1,0)]
		var edge:=Vector3.UP.cross(around.slide(Vector3.UP).normalized())
		var out := p-edge*float(EAST_OUT[i])
		var inside := p+edge*float(EAST_IN[i])
		# A common grade across each leg keeps adjacent triangles coplanar.
		# Crossfall at the switchback made slow hoofsteps catch at the seam.
		out.y = _east_grade(out.x+origin.x)-origin.y
		inside.y = _east_grade(inside.x+origin.x)-origin.y
		sides.append(PackedVector3Array([out,inside]))
	var plank_id:=0
	for i in sides.size()-1:
		var a:=sides[i];var b:=sides[i+1]
		faces.append_array([a[0],a[1],b[0],a[1],b[1],b[0]])
		area+=absf((a[1]-a[0]).cross(b[0]-a[0]).y)*0.5+absf((b[1]-a[1]).cross(b[0]-a[1]).y)*0.5
		var count:=maxi(1,ceili((a[0]+a[1]).distance_to(b[0]+b[1])/0.72))
		for j in count:
			var u:=float(j)/count
			var v:=float(j+1)/count
			var gap:=minf((v-u)*0.09,0.013)
			# End joints stagger around the bend, while the collider remains a
			# smooth, unbroken timber ramp under two heroes and a handcart.
			var st := patched if plank_id%8==4 else planks
			_east_plank(st,a[0].lerp(b[0],u+gap),a[1].lerp(b[1],u+gap),
				a[0].lerp(b[0],v-gap),a[1].lerp(b[1],v-gap))
			plank_id+=1
		for side in 2:
			structure.strut(a[side]-Vector3.UP*0.17,b[side]-Vector3.UP*0.17,Vector2(.22,.28),wood)
			# On the final low threshold the rail gives way to a wheel curb,
			# so a broad character can turn onto the dispatch yard.
			if i==4 and side==1:
				# Landside seam into the long, guarded quay.
				continue
			if i<sides.size()-2:
				_east_rail(work,structure,a[side],b[side])
			else:
				structure.strut(a[side]+Vector3.UP*.043,b[side]+Vector3.UP*.043,Vector2(.11,.09),wood)
		if i in [1,3,4,6,8,10]:
			var left:=a[0].lerp(b[0],0.32)
			var right:=a[1].lerp(b[1],0.32)
			structure.strut(left-Vector3.UP*0.32,right-Vector3.UP*0.32,Vector2(.33,.43),wood)
			var inward:=(Vector3(68.9,0,-62.8)-(origin+(left+right)*0.5)).slide(Vector3.UP).normalized()
			for top:Vector3 in [left,right]:
				var head:=top-Vector3.UP*0.32
				var foot := _east_rock_seat(origin+head,inward)-origin
				structure.strut(head,foot,Vector2(.31,.39),wood)
				structure.box(head-Vector3.UP*.26,Vector3(.45,.19,.48),_iron)
				if _rock_surface:
					var seat:=_exposed_rock_contact(origin+head,origin+foot)-origin
					if head.distance_to(seat)>0.65:
						structure.foot_socket(seat,(head-foot).normalized(),.39,footing_finish)
				var other:=right if top.is_equal_approx(left) else left
				structure.strut(foot.lerp(head,.76),other-Vector3.UP*.36,Vector2(.22,.24),wood)
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=false
	shape.set_faces(faces)
	var collider:=CollisionShape3D.new()
	collider.name="ContinuousFreightTread"
	collider.shape=shape
	work.add_child(collider)
	_east_mesh(work,planks,Mats.wood(),"SweptFreightDeckPlanks")
	_east_mesh(work,patched,wood,"ReplacedEndGrain")
	structure.flush()
	work.set_meta("added_walkable_area",area)
	# A sheltered hand-cart handoff and wind vane go on the eastern lip.
	# Neither the two existing cranes nor the new carts cross the passenger gangway.
	_breakbulk_lip()


func _east_rail(root:Node3D,batch,a:Vector3,b:Vector3)->void:
	# Same guard bracket and rope silhouette as the main wharf; batch
	# every east platform edge with its supports, not per 2m of railing.
	var count:=maxi(1,ceili(a.distance_to(b)/1.55))
	for i in range(count+1):
		var p:=a.lerp(b,float(i)/count)
		batch.round_piece(p+Vector3.UP*.47,.115,.98,Mats.dark_wood())
		batch.round_piece(p+Vector3.UP*.13,.134,.13,_iron)
		batch.round_piece(p+Vector3.UP*.94,.127,.10,Mats.wood())
		if i==count:continue
		var q:=a.lerp(b,float(i+1)/count)
		for h:float in [.46,.80]:
			var start:=p+Vector3.UP*h
			var end:=q+Vector3.UP*h
			batch.laid_rope(start,end,.0215,.07,HARBOR_ART.laid_rope_finish())
	var v:=b-a
	_collider(root,Vector3(.14,.80,v.length()),(a+b)*.50+Vector3.UP*.42,
		Basis.looking_at(v.normalized(),Vector3.UP))


func _east_grade(x:float)->float:
	return 32.013+clampf((x-65.19)*0.20,0.0,1.32)


func _east_rock_seat(world_head:Vector3, inward:Vector3)->Vector3:
	if _rock_surface==null:
		return world_head+inward*2.4-Vector3.UP*6.6
	var best:=world_head-Vector3.UP*21.0
	var best_cost:=INF
	for reach:float in [0.0,1.45,2.65,4.1,5.65,7.2,9.15]:
		var probe:=world_head+inward*reach
		var rock_y:=_rock_height_for_pile(probe.x,probe.z)
		probe.y=minf(rock_y-.60,world_head.y-maxf(.61,reach*.46))
		var cost:=world_head.distance_to(probe)+reach*.13
		if cost<best_cost:
			best=probe
			best_cost=cost
	return best


func _east_plank(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	var pts:=[a,b,c,b,d,c] if (b-a).cross(c-a).y<0.0 else [a,c,b,b,c,d]
	for v:Vector3 in pts:
		st.set_uv(Vector2(v.x*.28,v.z*.59));st.add_vertex(v)


func _east_mesh(parent:Node3D,st:SurfaceTool,material:Material,label:String)->void:
	st.generate_normals()
	var m:=MeshInstance3D.new()
	m.name=label
	m.mesh=st.commit()
	m.material_override=material
	parent.add_child(m)


func _breakbulk_lip()->void:
	# The gangway to the long quay needs the old shelter footprint.
	# Shift the handcart stop to the wider bayside shoulder.
	var at:=Vector3(92.0,33.332,-70.56)
	var body:=_static("CliffsideTransferShelter",at)
	body.rotation.y=-PI*.5
	var beam:=_cedar(true)
	var art:=HARBOR_ART.new();body.add_child(art)
	for z:float in [-1.52,1.52]:
		var post:=Vector3(.73,0,z)
		_box(body,Vector3(.25,2.67,.24),post+Vector3.UP*1.34,beam,true)
		art.box(post+Vector3.UP*.095,Vector3(.39,.19,.39),Mats.stone())
		art.strut(post+Vector3.UP*1.79,post+Vector3(-.70,2.48,0),Vector2(.14,.17),beam)
		art.strut(post+Vector3.UP*1.91,post+Vector3(0,2.49,-signf(z)*.61),Vector2(.12,.15),beam)
	preload("res://scripts/cloud_quay_roofcraft.gd").transfer_canopy(body,art,beam)
	art.strut(Vector3(.73,2.53,-1.69),Vector3(.73,2.53,1.69),Vector2(.21,.20),beam)
	art.cloth_panel(Vector3(-.72,2.44,-1.14),Vector3(-.72,2.44,-.16),.45,Color("#a54b34"))
	art.cloth_panel(Vector3(-.72,2.44,.08),Vector3(-.72,2.44,1.12),.38,Color("#b88d4d"))
	art.crate(Vector3(.42,.02,-.70),.96,"honey")
	art.crate(Vector3(.45,.02,.63),1.04,"honey")
	art.mooring(Vector3(.64,.01,1.78))
	art.flush("CoveredHandcartTransfer")
	var placard:=Node3D.new()
	placard.position=Vector3(-.79,2.15,0)
	placard.rotation.y=-PI*.5
	body.add_child(placard)
	_box(placard,Vector3(1.85,.38,.09),Vector3.ZERO,beam)
	_route_text(placard,"EAST FREIGHT",Vector3(0,0,.055),.0030,Color("#ebc47e"))
	# Cargo cart parked on the widened shoulder, not the new tread.
	Kit.place(self,"hand_cart",Vector3(90.82,33.335,-70.0),1.42,1.44,"")


func _west_freight_quay() -> void:
	var extra := _deck("WestFreightQuay", Vector3(42.65, LOWER_Y, -76.92), Vector2(5.36, 6.0))
	_supports(extra, 2.30, 2.65, 8.8)
	_rail(extra, Vector3(-2.52, 0, 2.82), Vector3(-2.52, 0, -2.82))
	_rail(extra, Vector3(-2.52, 0, -2.82), Vector3(2.51, 0, -2.82))
	_rail(extra, Vector3(-2.52, 0, 2.82), Vector3(2.51, 0, 2.82))
	var art := HARBOR_ART.new()
	art.position = extra.position
	add_child(art)
	art.mast(Vector3(-1.75,0,-1.95),Color(0.68,0.22,0.13),2.4)
	art.mooring(Vector3(-1.84,0,1.74))
	art.mooring(Vector3(1.82,0,-2.24))
	art.crate(Vector3(-0.15,0,-1.94),1.23,"honey")
	art.crate(Vector3(-0.93,0,2.02),1.16,"honey")
	art.flush()


func _crane_at(at: Vector3, s: float, yaw: float) -> StaticBody3D:
	var body := _static("TimberCargoCrane", at)
	body.rotation.y = yaw
	var w := Mats.dark_wood()
	_box(body, Vector3(1.75, 0.18, 1.22) * s, Vector3(0, 0.09, 0) * s, Mats.stone(), true)
	var mounting := HARBOR_ART.new()
	mounting.name = "PinnedWinchCraneBed"
	body.add_child(mounting)
	for x: float in [-0.65,0.65]:
		mounting.box(Vector3(x,0.18,0.0)*s,Vector3(0.29,0.15,1.19)*s,_iron)
		for z: float in [-0.47,0.47]:
			mounting.round_piece(Vector3(x,0.30,z)*s,0.067*s,0.086*s,_trim)
	for x: float in [-0.38,0.38]:
		mounting.box(Vector3(x,0.42,0)*s,Vector3(0.39,0.34,0.40)*s,_iron)
		for z: float in [-0.51,0.51]:
			mounting.strut(Vector3(x,0.24,z)*s,Vector3(x,0.84,0.06*signf(z))*s,Vector2(0.12,0.12)*s,_iron)
	mounting.flush("CraneBedTieIrons")
	for x in [-0.38, 0.38]:
		_beam(body, Vector3(x, 0.18, 0) * s, Vector3(x, 4.58, 0) * s, Vector2(0.29, 0.32) * s, w)
		_beam(body, Vector3(x * 1.8, 0.19, 0.52) * s, Vector3(x, 1.72, 0) * s, Vector2(0.24, 0.25) * s, w)
		_beam(body, Vector3(x, 1.55, 0.30) * s, Vector3(x, 5.68, -5.45) * s, Vector2(0.23, 0.46) * s, Mats.wood())
		for n in range(1, 5):
			var u := float(n) / 5.0
			var q := Vector3(x, 1.55, 0.30).lerp(Vector3(x, 5.68, -5.45), u) * s
			_box(body, Vector3(0.74, 0.12, 0.22) * s, q, _iron)
		_beam(body, Vector3(x, 4.36, 0.13) * s, Vector3(x, 5.68, -5.45) * s, Vector2(0.045, 0.054) * s, _rope)
	for y in [1.24, 3.72, 4.44]:
		_box(body, Vector3(1.06, 0.22, 0.51) * s, Vector3(0, y, 0) * s, _iron)
	var winch := Node3D.new()
	winch.position = Vector3(0.63, 1.63, 0.27) * s
	body.add_child(winch)
	_wheel(winch, Vector3.ZERO, 0.43 * s)
	_box(winch, Vector3(0.24, 0.11, 0.13) * s, Vector3(0.12, 0.31, 0) * s, _iron)
	_round(winch, Vector3(0.24, 0.31, 0) * s, 0.075 * s, 0.20 * s, w, 8).rotation.z = PI * 0.5
	_wheel(body, Vector3(0.0, 5.73, -5.44) * s, 0.23 * s)
	var trolley := Node3D.new()
	trolley.name = "RunningBlock"
	body.add_child(trolley)
	_box(trolley, Vector3(0.61, 0.24, 0.42) * s, Vector3.ZERO, _iron)
	var sling := Node3D.new()
	sling.name = "CargoSling"
	trolley.add_child(sling)
	# Scale the rope mesh, never the load: two barrels on a rigid freight pallet.
	var line := _box(sling, Vector3(0.051, ROPE_DROP, 0.051) * s, Vector3(0, -ROPE_DROP * 0.5, 0) * s, _rope)
	var freight := Node3D.new()
	sling.add_child(freight)
	_box(freight, Vector3(1.08, 0.11, 0.68) * s, Vector3(0, 0.055, 0) * s, w)
	for side in [-1.0, 1.0]:
		var x := float(side) * 0.26
		_round(freight, Vector3(x, 0.36, 0) * s, 0.225 * s, 0.52 * s, Mats.wood(), 10)
		for y in [0.2, 0.52]:
			_round(freight, Vector3(x, y, 0) * s, 0.237 * s, 0.061 * s, _iron, 10)
		for z in [-0.32, 0.32]:
			_beam(freight, Vector3(0, 0.83, 0) * s, Vector3(x * 1.9, 0.09, float(z)) * s, Vector2(0.032, 0.032) * s, _rope)
	hoists.append({"trolley": trolley, "sling": sling, "line": line, "load": freight, "winch": winch, "size": s})
	return body


func _wheel(parent: Node3D, at: Vector3, r: float) -> void:
	var wheel := _round(parent, at, r, 0.16, _trim, 14)
	wheel.rotation.z = PI * 0.5
	var hub := _round(parent, at + Vector3.RIGHT * 0.1, r * 0.46, 0.20, _iron, 10)
	hub.rotation.z = PI * 0.5


func _crate(at: Vector3) -> void:
	var body := _static("FreightCrate", at)
	_box(body, Vector3(0.84, 0.76, 0.80), Vector3(0, 0.38, 0), Mats.wood(), true)
	for x in [-0.36, 0.36]:
		_box(body, Vector3(0.092, 0.84, 0.86), Vector3(x, 0.39, 0), Mats.dark_wood())
	for side in [-1.0, 1.0]:
		_beam(body, Vector3(-0.32, 0.12, side * 0.411), Vector3(0.32, 0.68, side * 0.411), Vector2(0.085, 0.07), Mats.dark_wood())


func _barrel(at: Vector3) -> void:
	var b := Node3D.new()
	b.position = at
	add_child(b)
	_round(b, Vector3(0, 0.31, 0), 0.28, 0.62, Mats.wood(), 12)
	for y in [0.12, 0.52]:
		_round(b, Vector3(0, y, 0), 0.295, 0.071, _iron, 12)


func _lantern_post(at: Vector3) -> void:
	var p := Node3D.new()
	p.position = at
	add_child(p)
	_round(p, Vector3(0, 1.32, 0), 0.105, 2.64, Mats.dark_wood(), 9)
	_beam(p, Vector3(0, 2.48, 0), Vector3(0.57, 2.48, 0), Vector2(0.11, 0.13), Mats.dark_wood())
	_hang(p, Vector3(0.53, 2.43, 0), 0.22, false)


func _hang(parent: Node3D, at: Vector3, cord: float, light: bool) -> void:
	parent.add_child(HangingLantern.new().build(at, cord, light))


func _round(parent: Node3D, at: Vector3, radius: float, height: float, mat: Material, sides: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.material = mat
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	if solid:
		_collider(parent, size, at)
	return node


func _beam(parent: Node3D, a: Vector3, b: Vector3, size: Vector2, mat: Material) -> void:
	var d := b - a
	var beam := _box(parent, Vector3(size.x, size.y, d.length()), (a + b) * 0.5, mat)
	var f := d.normalized()
	beam.basis = Basis.looking_at(f, Vector3.RIGHT if absf(f.y) > 0.99 else Vector3.UP)


func _collider(parent: Node3D, size: Vector3, at: Vector3, basis := Basis.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = Transform3D(basis, at)
	parent.add_child(cs)


func _process(dt: float) -> void:
	# Update only local scenery, not physics. No extra bodies, lights or particles on the wharf.
	var camera := get_viewport().get_camera_3d()
	var distance_to_dock_sq := camera.global_position.distance_squared_to(dock.global_position) if camera and is_instance_valid(dock) else 0.0
	if distance_to_dock_sq > 95.0 * 95.0:
		return
	_update_hoists(Time.get_ticks_msec() * 0.001, dt)


func _update_hoists(seconds: float, dt: float) -> void:
	for i in hoists.size():
		var rig := hoists[i]
		var size: float = rig.size
		var trolley: Node3D = rig.trolley
		var sling: Node3D = rig.sling
		var line: MeshInstance3D = rig.line
		var freight: Node3D = rig.load
		var winch: Node3D = rig.winch
		var t := fposmod(seconds + float(i) * 7.5, HOIST_PERIOD)
		# Lower onto the dock apron, lift clear of the rail, then roll out over the loading edge.
		var travel := smoothstep(3.6, 6.6, t) - smoothstep(11.1, 14.1, t)
		var reach := lerpf(1.35, 5.42, travel)
		var trolley_height := lerpf(1.55, 5.68, (reach + 0.30) / 5.75) - 0.19
		trolley.position = Vector3(0, trolley_height, -reach) * size
		var lift := smoothstep(1.4, 3.5, t) - smoothstep(14.1, 15.9, t)
		var far_lower := smoothstep(6.6, 8.3, t) - smoothstep(9.3, 11.1, t)
		var floor_height := lerpf(0.025, 1.53, lift) - far_lower * 1.83
		var cable := maxf(trolley_height - floor_height - 0.83, 0.15)
		line.position.y = -cable * size * 0.5
		line.scale.y = cable / ROPE_DROP
		freight.position.y = -(cable + 0.83) * size
		var sway := (1.0 - (1.0 - lift) * (1.0 - far_lower))
		sling.rotation.x = sin(seconds * 2.1 + i) * 0.022 * sway
		sling.rotation.z = cos(seconds * 1.81 + i) * 0.025 * sway
		winch.rotation.x = lerp_angle(winch.rotation.x, cable * 2.65, minf(1.0, dt * 6.0))
