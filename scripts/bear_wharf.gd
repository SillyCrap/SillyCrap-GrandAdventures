extends Node3D
class_name BearWharf
## The cold end of the Gloom crossing. The western end is a trestle, the eastern end
## bites into the north shoulder of Bear's Peak. Riders arrive here, not in the arena.
const HARBOR_ART := preload("res://scripts/dock_harbor_art.gd")
const WINDOW_ROOMS := preload("res://scripts/visual/window_rooms.gd")
# Re-seat only the landing and working wharf toward the gorge. The old inland
# trailhead is a stable anchor for both the existing summit path and save data.
const ROCK_LEDGE_SHIFT := Vector3(-8.5, 0.0, -2.0)
const SADDLE := Vector3(-41.0, 192.82, -950.05) + ROCK_LEDGE_SHIFT
const LAND := Vector3(-39.3, 192.67, -943.8) + ROCK_LEDGE_SHIFT
const EXIT := Vector3(-17.5, 192.06, -943.8)
const WATCH_TERRACE := Vector3(-32.75, 193.25, -938.28)
const DECK_Y := 192.67
const AISLE_Z := -943.8

var wood: Material
var beam: Material
var copper: Material
var snow: Material


func build(high: HighMountain) -> BearWharf:
	name = "BearWharf"
	wood = Mats.wood()
	beam = Mats.dark_wood()
	copper = Mats.lacquer()
	# The existing snow strips are visual only; use the photographed
	# powder already shipped with the world instead of a flat blue fill.
	var frost := Mats.world_powder_shell().duplicate() as StandardMaterial3D
	frost.albedo_color = Color("#d9e3ec")
	frost.uv1_scale = Vector3.ONE * 1.38
	frost.normal_scale = .57
	snow = frost
	var frame := StaticBody3D.new()
	frame.name = "BearLanding"
	frame.position = ROCK_LEDGE_SHIFT
	add_child(frame)
	var batch := HARBOR_ART.new()
	frame.add_child(batch)
	_slab(frame, Vector3(16.6, 0.34, 7.0), Vector3(-35.0, DECK_Y - 0.17, AISLE_Z))
	for i in 33:
		var x := -43.08 + i * 0.506
		batch.box(Vector3(x, DECK_Y-0.045, AISLE_Z),Vector3(0.482,0.09,7.04),wood if i%4!=2 else beam)
		if i % 7 == 3:
			for side in [-1, 1]:
				batch.box(Vector3(x,DECK_Y+0.013,AISLE_Z+side*2.94),Vector3(0.40,0.045,0.5),snow)
	batch.flush("SnowyApronPlanks")
	# Use the surveyed mountain itself for the outer bents. A half-buried
	# masonry shoe signals where the timber really enters the shelf.
	var under := HARBOR_ART.new()
	frame.add_child(under)
	for i in 4:
		var x := -41.6 + i * 3.75
		for side: float in [-1, 1]:
			var z := AISLE_Z + side * 2.83
			var head := Vector3(x,DECK_Y-0.25,z)
			var foot := _rock_seat(high,head,2.1 if side>0 else -0.54)
			under.strut(head,foot,Vector2(0.41,0.48),beam)
			_bear_socket(under,high,head,foot,0.43)
		if i < 3:
			var a := Vector3(x,DECK_Y-0.5,AISLE_Z-2.9)
			var b := _rock_seat(high,a,3.4)
			under.strut(a,b,Vector2(0.28,0.32),beam)
	under.flush("BearRockSeatedOriginalBents")
	var near_z := AISLE_Z + 3.3
	var berth_z := AISLE_Z - 3.3
	# The lee side is a real staging platform/covered shelter, with a clear
	# twelve-metre connection into the arrival deck, not a scenery-only block.
	_rail(frame, Vector3(-32.42, DECK_Y, near_z), Vector3(-27.0, DECK_Y, near_z))
	_lee_apron(frame, high)
	_rail(frame, Vector3(-43.12, DECK_Y, near_z), Vector3(-43.12, DECK_Y, berth_z))
	# Narrow cut in the north rails aligns with the saddle's open end as it arrives.
	_rail(frame, Vector3(-43.12, DECK_Y, berth_z), Vector3(-42.11, DECK_Y, berth_z))
	_rail(frame, Vector3(-38.57, DECK_Y, berth_z), Vector3(-27.0, DECK_Y, berth_z))
	_box(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30), beam)
	_slab(frame, Vector3(3.34, 0.20, 0.58), Vector3(-40.34, DECK_Y - 0.10, berth_z - 0.30))
	# The new path turns into the old snow trail at the same ground seam.
	_rebuild_summit_link(frame, high)
	_shelter(frame, Vector3(-37.0, DECK_Y, -937.85))
	add_child(preload("res://scripts/bear_approach.gd").new().build(high))
	return self


func _lee_apron(frame: StaticBody3D, high: HighMountain) -> void:
	var art := HARBOR_ART.new()
	art.position = Vector3(-37.88,DECK_Y,-937.68)
	frame.add_child(art)
	var size := Vector3(11.42,0.34,5.35)
	_slab(frame, size, art.position - Vector3.UP*0.17)
	for i in 24:
		var x := lerpf(-5.49,5.49,float(i)/23.0)
		art.box(Vector3(x,-0.048,0),Vector3(0.46,0.095,5.35), wood if i%5!=3 else beam)
		if i%5==0:
			art.box(Vector3(x,0.015,2.18),Vector3(0.36,0.027,0.70),snow)
	for x: float in [-5.38,-2.08,2.12,5.35]:
		var n := Vector3(art.position.x + x,DECK_Y-0.27,art.position.z+2.31)
		var z := n.z - 1.85
		var bed := _bed_y(high, Vector3(n.x + 0.60,0,z), DECK_Y-11.0)
		var foot := Vector3(n.x+0.60,minf(bed-1.1,DECK_Y-3.34),z)
		art.strut(n-art.position,foot-art.position,Vector2(0.42,0.46),beam)
		_bear_socket(art,high,n,foot,0.46)
		art.strut(n-art.position,Vector3(n.x,DECK_Y-1.27,art.position.z-2.43)-art.position,Vector2(0.27,0.33),beam)
	art.box(Vector3(0,-0.23,2.5),Vector3(11.46,0.32,0.28),beam)
	for z: float in [-2.49,2.51]:
		art.box(Vector3(0,-0.38,z),Vector3(11.43,0.21,0.24),beam)
	_rail(frame,Vector3(-43.28,DECK_Y,-940.33),Vector3(-43.28,DECK_Y,-935.19))
	_rail(frame,Vector3(-43.28,DECK_Y,-935.19),Vector3(-35.65,DECK_Y,-935.19))
	_rail(frame,Vector3(-32.94,DECK_Y,-935.19),Vector3(-32.32,DECK_Y,-935.19))
	_rail(frame,Vector3(-32.32,DECK_Y,-935.19),Vector3(-32.32,DECK_Y,-940.33))
	art.mast(Vector3(5.13,0,-1.78),Color(0.29,0.57,0.61),4.7)
	art.mooring(Vector3(-3.95,0,-2.17))
	art.crate(Vector3(2.36,0,-1.74),1.14,"honey")
	art.flush()
	_loading_derrick(frame)
	_storm_nook(frame,high)


# Turn off the original apron, follow a narrow waist around the old shelter,
# then step out into a lee space that fans over the stone instead of a new
# rectangular deck. All triangles are shared by props/board seams and physics.
const NOOK_EDGE := [Vector2(-35.65,-935.19),Vector2(-32.94,-935.19),
	Vector2(-32.05,-933.54),Vector2(-33.08,-931.82),Vector2(-35.52,-930.54),
	Vector2(-39.64,-930.31),Vector2(-41.24,-931.37),Vector2(-40.94,-932.79),
	Vector2(-39.08,-934.02),Vector2(-36.57,-934.82)]


static func _nook_level(z: float) -> float:
	return DECK_Y+1.46*clampf((z+935.19)/3.53,0.0,1.0)


func _storm_nook(frame: StaticBody3D, high: HighMountain) -> void:
	var nook := Node3D.new()
	nook.name = "StormNook"
	frame.add_child(nook)
	var floor := StaticBody3D.new()
	floor.name = "StormNookContinuousFloor"
	nook.add_child(floor)
	var art := HARBOR_ART.new()
	nook.add_child(art)
	var edge: Array[Vector3] = []
	for p: Vector2 in NOOK_EDGE:
		edge.append(Vector3(p.x,_nook_level(p.y),p.y))
	var centre := Vector3(-36.86,_nook_level(-932.35),-932.35)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seams := SurfaceTool.new()
	seams.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boards := SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_tris := PackedVector3Array()
	for k in edge.size():
		var a: Vector3 = edge[k]
		var b: Vector3 = edge[(k+1)%edge.size()]
		floor_tris.append_array([a,centre,b])
		_nook_triangle(seams,a,centre,b,0.012)
		# Fan boards sit flush on each triangle. Avoid holes at perimeter/connection.
		var span := maxi(1,ceili(a.distance_to(b)/0.36))
		for z in span:
			var l := a.lerp(b,(float(z)+0.025)/span)
			var r := a.lerp(b,(float(z)+0.975)/span)
			var c0 := centre.lerp(l,0.075)
			var c1 := centre.lerp(r,0.075)
			if (k+z)%7==4:
				_nook_triangle(boards,l,c0,r,0.019)
				_nook_triangle(boards,r,c0,c1,0.019)
			else:
				_nook_triangle(boards,l,c0,r,0.023)
				_nook_triangle(boards,r,c0,c1,0.023)
		if k==0:
			continue # Exactly full-width opening back to the boarding apron.
		_nook_triangle(rim,a-Vector3.UP*0.33,a,b-Vector3.UP*0.33,0)
		_nook_triangle(rim,b-Vector3.UP*0.33,a,b,0)
		art.strut(a-Vector3.UP*0.18,b-Vector3.UP*0.18,Vector2(0.21,0.31),beam)
		# Rail respects the contour and remains full height even on the angled join.
		_nook_rail(frame,art,a,b)
	for k in [2,4,6,7,8]:
		var a: Vector3=edge[k]
		var b: Vector3=edge[(k+1)%edge.size()]
		var h := a.lerp(b,0.37)-Vector3.UP*0.18
		var foot := _rock_seat(high,h,h.x*0.025+1.50)
		art.strut(h,foot,Vector2(0.34,0.40),beam)
		_bear_socket(art,high,h,foot,0.42)
		var inside := h.lerp(centre-Vector3.UP*0.39,0.70)
		art.strut(inside,foot,Vector2(0.22,0.27),beam)
	var hull := ConcavePolygonShape3D.new()
	hull.backface_collision = true
	hull.set_faces(floor_tris)
	var cs := CollisionShape3D.new()
	cs.shape = hull
	floor.add_child(cs)
	_nook_surface(nook,seams,beam,"ShelterFloorSeams")
	_nook_surface(nook,boards,wood,"ShelterFanPlanks")
	_nook_surface(nook,rim,beam,"ShelterEdgeBeams")
	art.flush("StormNookCliffSupports")
	_storm_hearth(frame,nook,Vector3(-37.49,_nook_level(-931.77),-931.77))
	# This tag is visible on the east support of the original canopy: go
	# around the side, rather than through the old refuge's paper window.
	var marker := HARBOR_ART.new()
	nook.add_child(marker)
	var marker_at := Vector3(-34.39,DECK_Y+1.72,-939.52)
	marker.box(marker_at,Vector3(0.89,0.23,0.084),beam)
	marker.flush("NookWaymarkerBacking")
	var legend := Label3D.new()
	legend.text = "NOOK →"
	legend.font_size = 42
	legend.pixel_size = 0.0042
	legend.outline_size = 4
	legend.modulate = Color("#e2c386")
	legend.position = marker_at + Vector3(0,0,-0.066)
	legend.rotation.y = PI
	nook.add_child(legend)



func _nook_rail(frame: StaticBody3D,art: Node3D,a: Vector3,b: Vector3) -> void:
	var span := a.distance_to(b)
	art.strut(a+Vector3.UP*0.96,b+Vector3.UP*0.96,Vector2(0.112,0.123),beam)
	art.strut(a+Vector3.UP*0.45,b+Vector3.UP*0.45,Vector2(0.085,0.097),wood)
	for i in maxi(1,ceili(span/1.51)):
		var t := float(i)/maxi(1,ceili(span/1.51))
		var at := a.lerp(b,t)
		art.box(at+Vector3.UP*0.53,Vector3(0.14,1.06,0.16),beam)
		art.box(at+Vector3.UP*1.06,Vector3(0.164,0.055,0.179),snow)
	var rail := _slab(frame,Vector3(0.16,1.10,span+0.026),(a+b)*0.5+Vector3.UP*0.53)
	var d := b-a
	rail.rotation.y = atan2(d.x,d.z)


static func _nook_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,bias: float) -> void:
	for p: Vector3 in [a,b,c] if (b-a).cross(c-a).y<=0.0 else [a,c,b]:
		st.set_uv(Vector2(p.x,p.z)*0.57)
		st.add_vertex(p+Vector3.UP*bias)


static func _nook_surface(parent: Node3D, st: SurfaceTool, mat: Material, title: String) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = title
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _storm_hearth(frame: StaticBody3D,nook: Node3D,at: Vector3) -> void:
	var art := HARBOR_ART.new()
	art.name = "WayfarersHearth"
	art.position = at
	nook.add_child(art)
	var rock := Mats.snowy(Mats.stone_texture(),0.69,0.10,Color("#858080"),false,0.76,0.76)
	var torch_glow := Mats.paper(0.79)
	for x: float in [-1.54,1.54]:
		for z: float in [-0.57,1.15]:
			art.box(Vector3(x,1.10,z),Vector3(0.23,2.66,0.25),beam)
			art.box(Vector3(x,0.18,z),Vector3(0.37,0.35,0.39),rock)
			_slab(frame,Vector3(0.27,2.62,0.29),at+Vector3(x,1.11,z))
		art.strut(Vector3(x,1.71,-0.57),Vector3(x*0.75,2.19,-0.59),Vector2(0.14,0.16),beam)
	# The back is windward: stepped stone courses, a small latticed light,
	# and a recessed warming stove instead of another passenger waiting hall.
	art.box(Vector3(0,0.43,1.19),Vector3(3.24,0.86,0.32),rock)
	art.box(Vector3(0,0.91,1.20),Vector3(3.30,0.13,0.36),snow)
	art.box(Vector3(0,1.91,1.20),Vector3(3.24,0.56,0.20),beam)
	_slab(frame,Vector3(3.24,2.11,0.26),at+Vector3(0,1.08,1.20))
	for x: float in [-1.15,-0.77,0.0,0.77,1.15]:
		art.box(Vector3(x,1.38,1.08),Vector3(0.046,0.77,0.07),copper)
	art.box(Vector3(0,1.38,1.14),Vector3(2.38,0.72,0.04),torch_glow)
	art.box(Vector3(0,1.47,1.06),Vector3(2.47,0.05,0.075),beam)
	art.box(Vector3(-0.91,0.37,0.72),Vector3(0.60,0.73,0.49),rock)
	art.box(Vector3(-0.91,0.36,0.463),Vector3(0.45,0.35,0.036),beam)
	art.box(Vector3(-0.91,0.31,0.44),Vector3(0.24,0.11,0.027),torch_glow)
	art.box(Vector3(-0.91,0.83,0.71),Vector3(0.63,0.14,0.52),beam)
	art.round_piece(Vector3(-0.91,2.23,0.74),0.077,2.78,beam,0.96)
	# A low boot bench is under the paper, out of the approach so both
	# characters can stand under cover simultaneously.
	art.box(Vector3(0.57,0.44,0.83),Vector3(0.98,0.13,0.51),wood)
	for x: float in [0.18,0.96]:
		art.box(Vector3(x,0.20,0.84),Vector3(0.092,0.42,0.40),beam)
	_slab(frame,Vector3(1.00,0.51,0.51),at+Vector3(0.57,0.26,0.83))
	_slab(frame,Vector3(0.61,0.89,0.49),at+Vector3(-0.91,0.45,0.72))
	art.box(Vector3(0,2.17,-0.64),Vector3(3.40,0.19,0.25),copper)
	var ref := _roof_finish("red",0.48)
	var cap_shader := Shader.new()
	cap_shader.code=ref.shader.code.replace("render_mode diffuse_burley;", "render_mode diffuse_burley, cull_disabled;")
	var cap_tiles := ShaderMaterial.new()
	cap_tiles.shader=cap_shader
	for entry: Dictionary in ref.shader.get_shader_uniform_list():
		var parameter: Variant=ref.get_shader_parameter(entry.name)
		if parameter!=null:
			cap_tiles.set_shader_parameter(entry.name,parameter)
	var roof := HARBOR_ART.new()
	roof.position = Vector3(0,2.27,0.12)
	art.add_child(roof)
	roof.working_roof(Vector3.ZERO,
		[Vector2(-1.82,-0.17),Vector2(-1.28,0.06),Vector2(0.15,1.16),
		 Vector2(1.22,0.23),Vector2(1.82,0.02)],1.61,cap_tiles,beam,3)
	roof.flush("RustTileSnowSheddingRoof")
	for x in [-1.16,1.15]:
		art.cloth_panel(Vector3(x-0.23,2.09,-0.73),Vector3(x+0.23,2.09,-0.73),0.24,Color("#a36440"))
	nook.add_child(HangingLantern.new().build(at+Vector3(0.91,2.23,-0.63),0.205,false))
	var sign := Label3D.new()
	sign.text = "WAYFARERS’ HEARTH"
	sign.font_size = 43
	sign.pixel_size = 0.0045
	sign.outline_size = 6
	sign.modulate = Color(0.89,0.73,0.47)
	sign.position = at+Vector3(0,2.17,-0.79)
	sign.rotation.y = PI
	nook.add_child(sign)
	art.flush("WayfarersHearthFittings")


func _bed_y(high: HighMountain, frame_point: Vector3, fallback: float) -> float:
	var world := frame_point + ROCK_LEDGE_SHIFT
	return high.ground_y(world.x,world.z) if high else fallback


func _rock_seat(high: HighMountain, head: Vector3, along_x: float) -> Vector3:
	var p := head + Vector3(along_x,0,0)
	var bed := _bed_y(high,p,DECK_Y-10.0)
	p.y = minf(bed-1.13, head.y-1.55)
	return p


func _bear_socket(art, high: HighMountain, head: Vector3, foot: Vector3, width: float) -> void:
	if not high:
		return
	for j in range(1,25):
		var p := head.lerp(foot,float(j)/24.0)
		if p.y <= _bed_y(high,p,DECK_Y-10.0):
			if p.y < DECK_Y-1.14:
				art.foot_socket(p-art.position,(head-foot).normalized(),width)
			return


func _loading_derrick(frame: StaticBody3D) -> void:
	var art := HARBOR_ART.new()
	art.position = Vector3(-42.0,DECK_Y,-937.76)
	frame.add_child(art)
	var rig := Vector3(-2.6,4.97,0.13)
	art.box(Vector3(0,0.11,0),Vector3(1.28,0.23,1.72),Mats.stone())
	_slab(frame,Vector3(1.08,1.65,1.42),art.position+Vector3.UP*0.83)
	for z:float in [-0.43,0.43]:
		var head := Vector3(0.16,4.24,z)
		art.strut(Vector3(0,0.20,z),head,Vector2(0.30,0.30),beam)
		art.strut(Vector3(0.75,0.23,z),head*0.53,Vector2(0.22,0.27),wood)
		art.strut(Vector3(0.13,1.88,z),rig+Vector3(0,0,z),Vector2(0.28,0.38),wood)
		art.strut(head,rig+Vector3(0,0,z),Vector2(0.05,0.046),Mats.dark_wood())
	art.box(rig,Vector3(0.32,0.27,1.14),Mats.dark_wood())
	# Gear sling is parked down near the loading ledge, safely off the ferry approach.
	art.strut(rig,Vector3(rig.x,1.30,rig.z),Vector2(0.062,0.058),beam)
	art.crate(Vector3(rig.x,0.76,rig.z),0.92,"")
	for x: float in [-0.33,0.33]:
		for z: float in [-0.32,0.32]:
			art.strut(Vector3(rig.x,1.32,rig.z),Vector3(rig.x+x,0.91,rig.z+z),Vector2(0.035,0.035),beam)
	art.flush("BearWharfDerrick")


func _shelter(frame: StaticBody3D, at: Vector3) -> void:
	var art := HARBOR_ART.new()
	art.position = at
	frame.add_child(art)
	var col := Vector3(0.26,2.84,0.26)
	for x: float in [-2.41,0.0,2.41]:
		for z: float in [-1.64,1.64]:
			if x == 0.0 and z < 0.0:
				continue
			art.box(Vector3(x,1.42,z),col,copper)
			art.box(Vector3(x,0.10,z),Vector3(0.41,0.20,0.42),Mats.stone())
			_slab(frame,col,at+Vector3(x,1.42,z))
	for z: float in [-1.64,1.64]:
		art.box(Vector3(0,2.64,z),Vector3(5.17,0.24,0.28),beam)
		art.box(Vector3(0,2.80,z),Vector3(5.26,0.09,0.30),copper)
	var refuge_panes := SurfaceTool.new()
	refuge_panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.68,1.68]:
		art.box(Vector3(x,1.16,1.58),Vector3(1.49,2.18,0.11),beam)
		var opening := Basis(Vector3.UP,PI)
		var glass := Vector3(x,1.72,1.512)
		WINDOW_ROOMS.surround(art,glass,1.20,.80,opening,beam)
		WINDOW_ROOMS.add_pane(refuge_panes,glass,1.20,.80,
			opening,false,.68,false,WINDOW_ROOMS.REFUGE,-x)
		for i in 4:
			art.box(Vector3(x+0.36-float(i)*0.24,1.72,1.465),Vector3(0.037,0.9,0.055),copper)
	WINDOW_ROOMS.install(art,refuge_panes)
	for x: float in [-1.62,1.62]:
		art.box(Vector3(x,0.42,1.08),Vector3(1.28,0.10,0.64),wood)
		for z: float in [-0.84,0.84]:
			frame.add_child(HangingLantern.new().build(at+Vector3(x,2.78,z*1.9),0.29,false))
	# Cold-weather ridge refuge: one steep wind-shedding roof over a stone
	# windbreak. The low overhang protects the old passenger entrance.
	var roof_art := HARBOR_ART.new()
	roof_art.position=Vector3(0,2.82,0)
	roof_art.rotation.y=PI*0.5
	art.add_child(roof_art)
	roof_art.working_roof(Vector3.ZERO,
		[Vector2(-2.19,-0.11),Vector2(-1.53,0.25),Vector2(0.12,2.11),
			Vector2(1.59,0.27),Vector2(2.15,-0.12)],
		2.84,_roof_finish("green",0.55),beam,4)
	roof_art.flush("FrostShelterRoof")
	for i in 5:
		var x := -2.18+float(i)*1.04
		art.box(Vector3(x,0.26,1.66),Vector3(1.02,0.52,0.24),Mats.stone())
		art.box(Vector3(x+0.08,0.57,1.65),Vector3(0.98,0.14,0.21),snow)
	for x: float in [-2.43,2.43]:
		art.strut(Vector3(x,2.45,-1.66),Vector3(x*0.79,2.87,-1.66),Vector2(0.18,0.22),beam)
	art.box(Vector3(1.65,3.82,0.37),Vector3(0.44,1.42,0.44),Mats.stone())
	art.box(Vector3(1.65,4.51,0.37),Vector3(0.54,0.11,0.56),beam)
	var screen := Kit.place(frame,"wall_red_window",at+Vector3(0,0.50,1.54),PI,1.49,"",1.16)
	if screen:
		screen.name = "RefugeReusedLatticeScreen"
	art.cloth_panel(Vector3(-2.26,2.68,-1.72),Vector3(-1.05,2.68,-1.72),0.28,Color(0.74,0.19,0.13))
	art.cloth_panel(Vector3(1.05,2.68,-1.72),Vector3(2.26,2.68,-1.72),0.28,Color(0.74,0.19,0.13))
	art.box(Vector3(0,2.20,-1.80),Vector3(3.73,0.43,0.18),beam)
	art.flush("BearRefugeDetails")
	var sign := Label3D.new()
	sign.text = "BEAR'S PEAK  ›"
	sign.font_size = 52
	sign.pixel_size = 0.0065
	sign.outline_size = 7
	sign.modulate = Color(1.0,0.81,0.54)
	sign.position = at + Vector3(0,2.20,-1.91)
	sign.rotation.y = PI
	frame.add_child(sign)


func _roof_finish(kind: String, snow_coverage: float) -> ShaderMaterial:
	var source := Mats.roof(kind)
	var tex: Texture2D = source.get_shader_parameter("tex")
	var tint: Color = source.get_shader_parameter("tint")
	return Mats.snowy(tex,float(source.get_shader_parameter("scale")),snow_coverage,tint,true,0.65,1.02)


func _rebuild_summit_link(frame: StaticBody3D, high: HighMountain) -> void:
	# A single continuous road surface prevents the nearly invisible step a
	# pair of tilted collision boxes can create for players walking uphill.
	const WIDTH := 1.68
	var a := Vector3(-28.38,DECK_Y,AISLE_Z)
	var first := Vector3(-26.19,DECK_Y,AISLE_Z)
	var bend := Vector3(-21.45,DECK_Y-0.21,AISLE_Z+1.72)
	var last := EXIT - ROCK_LEDGE_SHIFT + Vector3(0.53,-0.20,0.0)
	var points: Array[Vector3] = [a,first,bend,last]
	var rims: Array[Vector3] = []
	for i in points.size():
		var before := points[maxi(0,i-1)]
		var after := points[mini(points.size()-1,i+1)]
		var normal := Vector3.UP.cross((after-before).slide(Vector3.UP).normalized())
		rims.append(normal * WIDTH)
	var link := HARBOR_ART.new()
	link.name = "RockFootedSummitApproach"
	frame.add_child(link)
	var face := PackedVector3Array()
	for i in points.size()-1:
		var start := points[i]
		var end := points[i+1]
		var left := rims[i]
		var next_left := rims[i+1]
		var start_l := start + left
		var start_r := start - left
		var end_l := end + next_left
		var end_r := end - next_left
		face.append_array(PackedVector3Array([start_l,start_r,end_r,start_l,end_r,end_l]))
		for side: float in [-1.0,1.0]:
			var edge_a := start + left*side
			var edge_b := end + next_left*side
			link.strut(edge_a-Vector3.UP*0.12,edge_b-Vector3.UP*0.12,Vector2(0.18,0.20),beam)
			if i>0:
				_rail(frame,edge_a,edge_b.lerp(edge_a,0.055 if i==points.size()-2 else 0.0))
		var count := ceili(start.distance_to(end)/0.38)
		for k in count:
			var t := (k+0.5)/float(count)
			var mid := start.lerp(end,t)-Vector3.UP*0.052
			# Cross planks and the two continuous outer beams make the jog readable.
			if i>0 or mid.x>-26.72:
				var cross := left.lerp(next_left,t)*0.988
				link.strut(mid-cross,mid+cross,Vector2(0.342,0.098),wood if k%6!=3 else beam)
		if i==0:
			continue
		for t: float in [0.33,0.73]:
			var center := start.lerp(end,t)
			var right := left.lerp(next_left,t)*0.87
			for side: float in [-1.0,1.0]:
				var head := center + right*side - Vector3.UP*0.18
				var foot := _rock_seat(high,head,side*0.32)
				link.strut(head,foot,Vector2(0.31,0.36),beam)
				_bear_socket(link,high,head,foot,0.33)
			link.strut(center+right-Vector3.UP*0.26,center-right-Vector3.UP*0.26,Vector2(0.26,0.38),beam)
	link.flush()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(face)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	frame.add_child(collision)


func _rail(frame: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var span := a.distance_to(b)
	_timber(frame, a + Vector3.UP * 1.0, b + Vector3.UP * 1.0, 0.127, beam)
	_timber(frame, a + Vector3.UP * 0.46, b + Vector3.UP * 0.46, 0.081, wood)
	var posts := maxi(1, int(ceilf(span / 2.1)))
	for i in posts + 1:
		var at := a.lerp(b, float(i) / float(posts))
		_box(frame, Vector3(0.18, 1.11, 0.18), at + Vector3.UP * 0.55, beam)
	var slab := _slab(frame, Vector3(0.15, 1.13, span), (a + b) * 0.5 + Vector3.UP * 0.565)
	var d := b - a
	slab.rotation.y = atan2(d.x, d.z)


func _timber(parent: Node3D, a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var d := b - a
	var m := _box(parent, Vector3(width, d.length(), width), (a + b) * 0.5, mat)
	m.basis = Basis(Quaternion(Vector3.UP, d.normalized()))


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	parent.add_child(n)
	return n


func _slab(parent: StaticBody3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var n := CollisionShape3D.new()
	n.shape = shape
	n.position = at
	parent.add_child(n)
	return n
