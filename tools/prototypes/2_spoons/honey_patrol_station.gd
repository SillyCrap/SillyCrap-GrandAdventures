extends Node3D
## Station art blockout. Isolated from gameplay until the trail walk and interaction pass.
var mats := {}
var wagon: Node3D
var snowman: Node3D
var uses_authored_wagon := false
@export var patrol_loop_preview := false
@export var mount_snow_skit := true
@export var imported_station_path: String = ""
func _ready() -> void:
	_make_material("wood", Color("#69402b"))
	_make_material("beam", Color("#3b271f"))
	_make_material("dark", Color("#252522"))
	_make_material("plaster", Color("#b3a293"))
	_make_material("tile", Color("#4b5657"))
	_make_material("tile2", Color("#626b64"))
	_make_material("stone", Color("#6e7470"))
	_make_material("stone2", Color("#535b54"))
	_make_material("brass", Color("#ba8744"))
	_make_material("red", Color("#9f372d"))
	_make_material("blue", Color("#416b9d"))
	_make_material("red_glow", Color("#ee6c48"), 0.45)
	_make_material("blue_glow", Color("#60aef1"), 0.30)
	_make_material("amber", Color("#e9a336"), 0.32)
	_make_material("cream", Color("#edd8a3"))
	_make_material("paper", Color("#d2b68b"))
	_make_material("snow", Color("#e0e9ef"))
	_make_material("pink",Color("#da8c9a"))
	if imported_station_path.is_empty() or not _build_from_asset():
		_build()

func _make_material(key: String, color: Color, glow: float = 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.86 if glow == 0.0 else 0.34
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	mats[key] = m

func _mesh(m: Mesh, p: Vector3, mat: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = mats[mat]
	node.position = p
	add_child(node)
	return node

func _box(p: Vector3, size: Vector3, mat: String) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(m, p, mat)

func _round(p: Vector3, rad: float, height: float, mat: String, point := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rad if point < 0.0 else point
	m.bottom_radius = rad
	m.height = height
	m.radial_segments = 12
	return _mesh(m,p,mat)

func _orb(p: Vector3, rad: float, mat: String, squish := Vector3.ONE) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radial_segments = 12
	m.rings = 6
	m.radius = rad
	m.height = rad * 2.0
	var node := _mesh(m,p,mat)
	node.scale = squish
	return node

func _strut(a: Vector3, b: Vector3, width: float, mat: String) -> void:
	var d := b-a
	var m := _box((a+b)*0.5,Vector3(width,d.length(),width),mat)
	m.basis = Basis(Quaternion(Vector3.UP,d.normalized()))

func _letter(value: String, p: Vector3, scale_px: float, color: Color, back := false) -> void:
	var l := Label3D.new()
	l.text = value
	l.position = p
	l.pixel_size = scale_px
	l.font_size = 36
	l.outline_size = 3
	l.modulate = color
	if back: l.rotation.y = PI
	add_child(l)

func _profile(x: float, t: float, h: float, w: float, rise: float) -> float:
	return h + rise * pow(1.0 - absf(t), 1.62) + 0.30 * pow(absf(x) / w, 5.0) * (0.45 + 0.55 * absf(t))

func _roof(h: float, w: float, depth: float, rise: float, dz := 0.0) -> void:
	# Continuous roof, with tiled channels and corner lift built into its silhouette.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 24
	var rows := 12
	for i in cols:
		for j in rows:
			var x0 := lerpf(-w,w,float(i)/cols)
			var x1 := lerpf(-w,w,float(i+1)/cols)
			var t0 := lerpf(-1.0,1.0,float(j)/rows)
			var t1 := lerpf(-1.0,1.0,float(j+1)/rows)
			var a := Vector3(x0,_profile(x0,t0,h,w,rise),t0*depth+dz)
			var b := Vector3(x1,_profile(x1,t0,h,w,rise),t0*depth+dz)
			var c := Vector3(x1,_profile(x1,t1,h,w,rise),t1*depth+dz)
			var d := Vector3(x0,_profile(x0,t1,h,w,rise),t1*depth+dz)
			for v in [a,b,c,a,c,d]: st.add_vertex(v)
	st.generate_normals()
	_mesh(st.commit(),Vector3.ZERO,"tile")
	for i in cols+1:
		var x := lerpf(-w,w,float(i)/cols)
		for side in [-1.0,1.0]:
			var z := float(side) * depth + dz
			var edge := _round(Vector3(x,_profile(x,float(side),h,w,rise),z),0.075,0.29,"tile2")
			edge.rotation.x = PI * 0.5
	_strut(Vector3(-w,h+rise+0.13,dz),Vector3(w,h+rise+0.13,dz),0.18,"tile2")
	for side in [-1.0,1.0]:
		for xsign in [-1.0,1.0]:
			for j in 6:
				var a := float(j)/6.0
				var b := float(j+1)/6.0
				var x := float(xsign)*w
				var t := a * float(side)
				var u := b * float(side)
				_strut(Vector3(x,_profile(x,t,h,w,rise),t*depth+dz),Vector3(x,_profile(x,u,h,w,rise),u*depth+dz),0.14,"tile2")

func _lamp(x: float, y: float, z: float, red: bool) -> void:
	var p := Vector3(x,y,z)
	_round(p,0.20,0.11,"dark")
	_round(p+Vector3.UP*0.16,0.155,0.26,"red_glow" if red else "blue_glow",0.12)

func _pump(x: float, z: float) -> void:
	var p := Vector3(x,0,z)
	_box(p+Vector3.UP*0.12,Vector3(0.66,0.24,0.62),"stone")
	_box(p+Vector3.UP*0.53,Vector3(0.54,0.65,0.48),"brass")
	_box(p+Vector3(0,0.55,0.251),Vector3(0.31,0.25,0.03),"dark")
	_letter("MILK",p+Vector3(0,0.55,0.276),0.002,Color("#f6dfa4"))
	_round(p+Vector3.UP*0.89,0.225,0.13,"brass")
	_round(p+Vector3.UP*1.12,0.19,0.40,"amber")
	_orb(p+Vector3.UP*1.36,0.22,"brass",Vector3(1.0,0.36,1.0))
	_orb(p+Vector3.UP*1.48,0.06,"brass")
	_strut(p+Vector3(0.27,0.70,0.05),p+Vector3(0.43,0.18,0.20),0.055,"dark")
	_strut(p+Vector3(0.43,0.18,0.20),p+Vector3(0.32,0.61,0.29),0.055,"dark")

func _wagon() -> void:
	var p := Vector3(2.95,-0.87,1.60)
	if ResourceLoader.exists("res://assets/models/kit/honey_wagon.glb"):
		var kit = load("res://scripts/kit.gd")
		if kit:
			wagon=Node3D.new()
			wagon.name="PatrolWagon"
			wagon.position=p
			add_child(wagon)
			var visual: Node3D=kit.place(wagon,"honey_wagon",Vector3.ZERO,PI*0.5,4.0)
			if visual:
				visual.name="AuthoredHoneyPatrolWagon"
				uses_authored_wagon=true
				print("WAGON_MODEL res://assets/models/kit/honey_wagon.glb")
				return
			remove_child(wagon)
			wagon.queue_free()
	var first := get_child_count()
	_box(p+Vector3.UP*0.82,Vector3(1.01,0.98,1.56),"red")
	_box(p+Vector3.UP*0.33,Vector3(1.12,0.14,1.63),"beam")
	for x in [-0.57,0.57]:
		for z in [-0.48,0.50]:
			var hub := p+Vector3(x,0.41,z)
			var wheel := _round(hub,0.39,0.10,"beam")
			wheel.rotation.z = PI*0.5
			var disk := _round(hub+Vector3(signf(x)*0.056,0,0),0.26,0.026,"wood")
			disk.rotation.z = PI*0.5
			var cap := _round(hub+Vector3(signf(x)*0.08,0,0),0.09,0.05,"brass")
			cap.rotation.z = PI*0.5
	for k in 8:
		var x: float = (k-3.5)*0.15
		var panel := _box(p+Vector3(x,1.40-0.43*x*x,0),Vector3(0.17,0.07,1.76),"tile" if k%2==0 else "tile2")
		panel.rotation.z = -0.79*x
	_letter("HONEY\nPATROL",p+Vector3(0,0.93,0.794),0.0031,Color("#eed29b"))
	for x in [-0.38,0.38]:
		_strut(p+Vector3(x,0.53,0.60),p+Vector3(x,0.50,1.25),0.08,"wood")

	wagon = _group_since(first, "PatrolWagon", p)

func _group_since(first: int, item_name: String, anchor: Vector3) -> Node3D:
	var parts := get_children().slice(first)
	var assembly := Node3D.new()
	assembly.name = item_name
	assembly.position = anchor
	add_child(assembly)
	for child in parts:
		child.reparent(assembly, true)
	return assembly

func _build() -> void:
	# Stacked stone faces are stepped into the side slope, without editing terrain.
	for row in 3:
		for step in 10:
			var x := -2.68+float(step)*0.59
			var y := -0.24-float(row)*0.29
			_box(Vector3(x+(0.09 if row%2 else 0.0),y,0.04),Vector3(0.57,0.273,3.92),"stone" if (row+step)%3 else "stone2")
	_box(Vector3(0,-0.05,0.13),Vector3(5.88,0.16,3.98),"stone")
	_box(Vector3(0,1.17,-1.46),Vector3(5.35,2.30,0.15),"plaster")
	for x in [-2.60,2.60]:
		_box(Vector3(x,1.16,-0.18),Vector3(0.13,2.26,2.70),"plaster")
	for x in [-2.65,-0.90,0.92,2.65]:
		for z in [-1.55,1.15]:
			_box(Vector3(x,1.20,z),Vector3(0.20,2.44,0.20),"wood")
			_box(Vector3(x,0.18,z),Vector3(0.31,0.30,0.29),"stone2")
		_strut(Vector3(x,1.97,1.15),Vector3(x+(-0.34 if x>0 else 0.34),2.27,1.15),0.11,"wood")
	_box(Vector3(0,2.30,1.13),Vector3(5.50,0.22,0.21),"beam")
	_box(Vector3(0,0.64,0.95),Vector3(3.31,1.22,0.39),"wood")
	_box(Vector3(0,1.26,1.02),Vector3(3.47,0.13,0.58),"beam")
	for i in 10:
		_box(Vector3(-1.50+i*0.33,0.67,1.17),Vector3(0.020,0.99,0.025),"beam")
	for i in 7:
		_round(Vector3(-1.20+i*0.30,1.47,1.01),0.092,0.29,"amber" if i%3 else "cream",0.08)
	for i in 3:
		_round(Vector3(0.91+i*0.23,1.44,1.23),0.039,0.26,"cream",0.10)
		_orb(Vector3(0.91+i*0.23,1.63,1.23),0.093,"pink" if i==1 else "snow")
	for i in 17:
		var e := _box(Vector3(-2.06+i*0.255,2.13,1.90),Vector3(0.246,0.09,1.52),"wood" if i%4 else "beam")
		e.rotation.x = 0.17
	_roof(2.49,3.16,1.86,0.70,-0.10)
	_box(Vector3(0,3.04,-0.12),Vector3(4.02,1.47,1.80),"wood")
	for x in [-1.51,-0.62,0.62,1.51]:
		_box(Vector3(x,3.32,0.80),Vector3(0.68,0.34,0.07),"dark")
		for dx in [-0.21,0.0,0.21]:
			_box(Vector3(x+dx,3.32,0.85),Vector3(0.029,0.36,0.03),"brass")
		_box(Vector3(x,3.32,0.85),Vector3(0.69,0.028,0.03),"brass")
	_roof(3.82,2.40,1.29,0.89,-0.14)
	_box(Vector3(0,2.98,1.02),Vector3(2.76,0.56,0.12),"beam")
	_letter("2 SPOONS ICE CREAM\nHONEY PATROL",Vector3(0,2.98,1.09),0.0045,Color("#ffe4ab"))
	_lamp(-2.76,2.67,1.37,false)
	_lamp(2.76,2.67,1.37,true)
	_lamp(-1.74,4.71,-0.13,true)
	_lamp(1.49,4.69,-0.13,false)
	for x in [-2.55,2.55]:
		var p := Vector3(x,1.94,1.45)
		_orb(p,0.19,"red_glow" if x>0 else "blue_glow",Vector3(0.80,1.24,0.8))
		_round(p+Vector3.UP*0.22,0.075,0.09,"brass")
	_pump(-0.36,2.52)
	_pump(0.52,2.52)
	# Low undercroft and short steps descend to the parked wagon.
	for i in 3:
		var t := float(i)
		var h := 0.66 - t * 0.21
		_box(Vector3(1.77,-0.85+h*0.5,2.12+t*0.26),Vector3(0.95,h,0.28),"stone" if i%2 else "stone2")
	_wagon()
	_karlson_notice()
	_snow_corner()
	_ice_cream_poster()
	if patrol_loop_preview:
		var cast := preload("./station_patrol_loop.gd").new()
		cast.name = "SnowPatrolLoop"
		add_child(cast)
		cast.stage(self)
		_box(Vector3(4.46,-0.71,7.25),Vector3(0.88,0.24,0.48),"wood")
		_box(Vector3(4.46,-0.57,7.25),Vector3(0.75,0.035,0.36),"amber")

func _snow_corner() -> void:
	# Powder under the shaded eave. The uneven stack and spare ball leave room for kids' animation.
	for k in 7:
		var x := -2.85 + float(k%3)*0.26
		var z := 1.73 + float(k/3)*0.32
		_orb(Vector3(x,-0.11,z),0.37,"snow",Vector3(1.12,0.27,0.90))
	var first := get_child_count()
	var base := Vector3(-2.62,-0.14,2.72)
	_orb(base+Vector3.UP*0.31,0.33,"snow")
	_orb(base+Vector3(0.035,0.75,0),0.25,"snow")
	_orb(base+Vector3(-0.015,1.05,0.02),0.18,"snow")
	_round(base+Vector3(0,1.25,0.01),0.22,0.05,"blue")
	_round(base+Vector3(0,1.31,0.01),0.145,0.122,"blue")
	for x in [-0.059,0.056]:
		_orb(base+Vector3(x,1.08,0.174),0.025,"dark")
	var nose := _round(base+Vector3(-0.003,1.03,0.204),0.036,0.143,"amber",0.003)
	nose.rotation.x = PI*0.5
	snowman = _group_since(first, "Snowman", base)
	_orb(base+Vector3(-0.69,0.15,-0.15),0.20,"snow")
	if patrol_loop_preview:
		for i in 11:
			var x := 3.43+float(i%4)*0.77
			var z := 2.82+floorf(float(i)/4.0)*0.95
			_orb(Vector3(x,-0.83,z),0.56,"snow",Vector3(1.01,0.13+float(i%3)*0.04,0.75))
		for i in 10:
			var x := (float(i)-4.5)*0.56
			var z := -1.13+0.23*sin(float(i)*1.57)
			var y := _profile(x,z/1.86,2.49,3.16,0.70)+0.025
			var cap := _orb(Vector3(x,y,z-0.10),0.34,"snow",Vector3(1.24,0.19,0.50))
			cap.rotation.x = -0.42

func _ice_cream_poster() -> void:
	# Large approach sign, separate from the hidden Karlson notice.
	var print_ := _art("2_spoons_poster.jpg")
	if print_ == null: return
	var sign := Node3D.new()
	sign.name = "TwoSpoonsPosterBoard"
	sign.position = Vector3(-3.67,1.18,1.96)
	sign.rotation.y = -0.17
	add_child(sign)
	var face := QuadMesh.new()
	face.size = Vector2(1.88,1.88*float(print_.get_height())/print_.get_width())
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = print_
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # Printed colors stay readable; lamps wash the frame and ground.
	paper.roughness = 0.94
	var front := MeshInstance3D.new()
	front.name = "OriginalArtwork"
	front.mesh = face
	front.material_override = paper
	front.position.z = 0.096
	sign.add_child(front)
	_poster_box(sign,Vector3.ZERO,Vector3(face.size.x+0.18,face.size.y+0.18,0.16),"beam")
	for i in [-1.0,1.0]:
		_poster_box(sign,Vector3(i*0.84,-1.18,-0.10),Vector3(0.17,3.15,0.18),"wood")
		_poster_box(sign,Vector3(i*0.63,face.size.y*0.5+0.13,0.27),Vector3(0.22,0.12,0.36),"brass")
		_poster_box(sign,Vector3(i*0.63,face.size.y*0.5+0.037,0.33),Vector3(0.13,0.075,0.20),"amber")
		var wash := SpotLight3D.new()
		wash.name = "WarmPosterWash"
		wash.position = Vector3(i*0.63,face.size.y*0.5+0.03,0.62)
		wash.light_color = Color("#ffe1ba")
		wash.light_energy = 0.8
		wash.spot_range = 3.3
		wash.spot_angle = 45.0
		sign.add_child(wash)
		wash.look_at(sign.to_global(Vector3(i*0.40,-0.15,0.10)))

func _poster_box(sign: Node3D, p: Vector3, size: Vector3, mat: String) -> void:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size=size
	n.mesh=m
	n.material_override=mats[mat]
	n.position=p
	sign.add_child(n)

func _art(filename: String) -> Texture2D:
	var path: String = get_script().resource_path.get_base_dir().path_join(filename)
	if ResourceLoader.exists(path):
		var imported := load(path) as Texture2D
		if imported != null: return imported
	# Also support an editor sandbox before its first import.
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(path)) != OK: return null
	return ImageTexture.create_from_image(img)

func _karlson_notice(depth := -1.56) -> void:
	var notice := Node3D.new()
	notice.name = "KarlsonWantedNotice"
	notice.position = Vector3(-1.38,1.36,depth)
	notice.rotation.y = PI
	add_child(notice)
	var ripped := PackedVector2Array([
		Vector2(-0.31,0.43),Vector2(0.31,0.43),Vector2(0.31,-0.39),
		Vector2(0.14,-0.41),Vector2(-0.06,-0.39),Vector2(-0.125,-0.31),
		Vector2(-0.109,-0.25),Vector2(-0.185,-0.21),Vector2(-0.175,-0.163),
		Vector2(-0.26,-0.138),Vector2(-0.25,-0.075),Vector2(-0.31,-0.06)])
	var paper: StandardMaterial3D = mats["paper"].duplicate()
	paper.cull_mode=BaseMaterial3D.CULL_DISABLED
	_torn_panel(notice,"TornPaper",ripped,Rect2(-0.31,-0.43,0.62,0.86),paper,0.013)
	var p := _art("karlson_photo.jpg")
	if p != null:
		var ink:=StandardMaterial3D.new()
		ink.albedo_texture=p
		ink.albedo_color=Color("#c3a382")
		ink.cull_mode=BaseMaterial3D.CULL_DISABLED
		ink.roughness=0.98
		var torn_photo:=PackedVector2Array([
			Vector2(-0.246,0.205),Vector2(0.245,0.205),Vector2(0.245,-0.33),
			Vector2(-0.095,-0.33),Vector2(-0.077,-0.26),Vector2(-0.153,-0.222),
			Vector2(-0.140,-0.162),Vector2(-0.221,-0.130),Vector2(-0.209,-0.08),
			Vector2(-0.246,-0.061)])
		_torn_panel(notice,"KarlsonPhotoTornCorner",torn_photo,Rect2(-0.246,-0.33,0.491,0.535),ink,0.018)
	var l := Label3D.new()
	l.text="WANTED
Where is Karlson"
	l.font_size=28
	l.outline_size=0
	l.pixel_size=0.0023
	l.modulate=Color("#3b2920")
	l.position=Vector3(0,0.313,0.020)
	notice.add_child(l)
	_poster_box(notice,Vector3(-0.258,0.392,0.020),Vector3(0.016,0.016,0.018),"dark")
	_poster_box(notice,Vector3(0.253,0.390,0.020),Vector3(0.016,0.016,0.018),"dark")

func _torn_panel(parent: Node3D, label: String, silhouette: PackedVector2Array, area: Rect2, mat: Material, depth: float) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(silhouette):
		var q:=silhouette[i]
		st.set_uv(Vector2((q.x-area.position.x)/area.size.x,1.0-(q.y-area.position.y)/area.size.y))
		st.add_vertex(Vector3(q.x,q.y,depth))
	st.generate_normals()
	var panel:=MeshInstance3D.new()
	panel.name=label
	panel.mesh=st.commit()
	panel.material_override=mat
	parent.add_child(panel)

func _build_from_asset() -> bool:
	var model: Node3D
	if ResourceLoader.exists(imported_station_path):
		var scene := load(imported_station_path) as PackedScene
		if scene != null: model = scene.instantiate() as Node3D
	if model == null:
		var loader := GLTFDocument.new()
		var state := GLTFState.new()
		if loader.append_from_file(ProjectSettings.globalize_path(imported_station_path),state) != OK: return false
		model = loader.generate_scene(state) as Node3D
	if model == null: return false
	model.name="SuppliedHoneyGasStation"
	model.scale=Vector3.ONE*3.15
	model.position=Vector3(0,1.37,0)
	add_child(model)
	_ice_cream_poster()
	_karlson_notice(-1.87)
	_wagon()
	if mount_snow_skit: _snow_corner()
	if patrol_loop_preview and mount_snow_skit:
		var cast := preload("./station_patrol_loop.gd").new()
		cast.name="SnowPatrolLoop"
		add_child(cast)
		cast.stage(self)
		_box(Vector3(4.46,-0.71,7.25),Vector3(0.88,0.24,0.48),"wood")
		_box(Vector3(4.46,-0.57,7.25),Vector3(0.75,0.035,0.36),"amber")
	_dress_imported_snow.call_deferred(model)
	print("SWAPPED_IMPORTED_STATION=1")
	return true

func _dress_imported_snow(model: Node3D) -> void:
	var probe := StaticBody3D.new()
	probe.collision_layer=256
	probe.collision_mask=0
	add_child(probe)
	for hit_mesh in model.find_children("*","MeshInstance3D",true,false):
		var collider:=CollisionShape3D.new()
		collider.shape=hit_mesh.mesh.create_trimesh_shape()
		probe.add_child(collider)
		collider.global_transform=hit_mesh.global_transform
	for t in 2: await get_tree().physics_frame
	var space:=get_world_3d().direct_space_state
	var notice:=get_node_or_null("KarlsonWantedNotice") as Node3D
	if notice:
		var back_x: float=notice.position.x
		var poster_y: float=notice.position.y
		var rear:=PhysicsRayQueryParameters3D.create(to_global(Vector3(back_x,poster_y,-3.5)),to_global(Vector3(back_x,poster_y,-0.5)),256)
		var wall:=space.intersect_ray(rear)
		if not wall.is_empty():
			notice.position.z=to_local(wall.position).z-0.036
			print("IMPORTED_REAR_NOTICE fastened at ",notice.position.z)
	if not mount_snow_skit:
		probe.queue_free()
		return
	var found:=0
	for point in [Vector2(-1.84,-0.65),Vector2(-1.61,-0.60),Vector2(-1.38,-0.55),Vector2(-1.24,-0.48),Vector2(-1.02,-0.43),Vector2(-0.77,-0.45),Vector2(1.40,0.61),Vector2(1.69,0.74),Vector2(1.91,0.86),Vector2(1.95,1.10),Vector2(2.22,1.13),Vector2(2.41,1.24),Vector2(-2.07,1.00),Vector2(-2.26,1.03),Vector2(-2.57,1.00),Vector2(1.57,-1.13),Vector2(1.88,-1.22),Vector2(2.14,-1.37),Vector2(-0.39,0.81),Vector2(-0.22,0.89)]:
		var a:=to_global(Vector3(point.x,7,point.y))
		var b:=to_global(Vector3(point.x,1.0,point.y))
		var ray:=PhysicsRayQueryParameters3D.create(a,b,256)
		var hit:=space.intersect_ray(ray)
		if hit.is_empty(): continue
		var normal:Vector3=hit.normal
		if normal.y < 0.59: continue
		var snow:=_orb(to_local(hit.position+normal*0.014),0.31,"snow",Vector3(1.14,0.16,0.84))
		snow.quaternion=Quaternion(Vector3.UP,global_basis.inverse()*normal)
		found+=1
	probe.queue_free()
	print("ACTUAL_ROOF_POWDER_PATCHES=",found)
