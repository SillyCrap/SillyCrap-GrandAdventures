extends Node3D
## Bog-side Honey Patrol counter, deliberately not the separate snowy outpost.
## The existing trail, Honey Bog boardwalk, and playable Brock/Moo Shu remain
## unchanged. The parked wagon and local attendant serve the counter's paid gag.
const ASSET := "res://assets/scenery/two_spoons/"
const TEXTURE_LOD := preload("res://scripts/two_spoons_texture_lod.gd")
const SITE := Vector3(-162.0,-31.15,-40.0)
const APPROACH := [
	Vector2(-152.0,-41.5),Vector2(-154.1,-41.85),Vector2(-156.5,-41.54),
	Vector2(-158.15,-41.30),Vector2(-159.03,-41.03),
]
const TIMBER := Color("#4d3525")
const BRASS := Color("#b9894b")
var terrain: Node
var _mats := {}
var _actor_leases:Array=[]
var _actor_survey:=0.0
var _actor_near:=false

# Exact stable assets needed by this existing station. The runtime keeps
# ordinary install/texture-LOD authenticity checks; speculative fetch is not
# permission to instantiate a different scene or request distant NPCs.
static func prefetch_paths(level:Node3D)->Array[String]:
	var path:=ASSET+"station_shell_rebuilt.gltf"
	if not ResourceLoader.exists(path):path=ASSET+"station_pumps_rebuilt.gltf"
	if not ResourceLoader.exists(path):path=ASSET+"station.glb"
	var manager:=level.get_node_or_null("PhotoVistaResidency")
	if path==TEXTURE_LOD.FULL_SCENE and is_instance_valid(manager) and manager.has_method("register_material_set") and ResourceLoader.exists(TEXTURE_LOD.FAR_SCENE,"PackedScene"):
		path=TEXTURE_LOD.FAR_SCENE
	return [path,ASSET+"2_spoons_poster.jpg",ASSET+"thief_cat_wanted.jpg",ASSET+"karlson_photo.jpg",ASSET+"pump_panel_1_relief_n.png",ASSET+"pump_panel_2_relief_n.png",ASSET+"pump_cast_brass_n.png","res://assets/models/kit/honey_wagon.glb"]

static func _station_profile(label:String,start:int)->void:
	if "--hitch-profile" in OS.get_cmdline_user_args():print("STATION PERF ",label," ms=",Time.get_ticks_msec()-start)

static func install(level: Node3D, ground: Node) -> Node3D:
	if level.has_node("TwoSpoonsIceCream"):
		return level.get_node("TwoSpoonsIceCream")
	var stage:=Time.get_ticks_msec()
	var asset_path := ASSET+"station_shell_rebuilt.gltf"
	if not ResourceLoader.exists(asset_path):
		asset_path = ASSET+"station_pumps_rebuilt.gltf"
	if not ResourceLoader.exists(asset_path):
		asset_path = ASSET+"station.glb"
	var manager:=level.get_node_or_null("PhotoVistaResidency")
	var stream_textures:=asset_path==TEXTURE_LOD.FULL_SCENE and TEXTURE_LOD.available(manager)
	_station_profile("source choice and texture identity",stage);stage=Time.get_ticks_msec()
	var scene := load(TEXTURE_LOD.FAR_SCENE if stream_textures else asset_path) as PackedScene
	if scene==null and stream_textures:
		stream_textures=false;scene=load(asset_path) as PackedScene
	var poster := load(ASSET+"2_spoons_poster.jpg") as Texture2D
	_station_profile("scene and poster load",stage)
	if scene == null or poster == null:
		return null
	var station = load("res://scripts/two_spoons_station.gd").new()
	station.name = "TwoSpoonsIceCream"
	station.position = SITE
	station.rotation.y = PI*.5
	station.terrain = ground
	level.add_child(station)
	station._assemble(scene,poster,stream_textures,manager)
	return station

func _build_shop(scene:PackedScene,far_textures:=false)->Node3D:
	var shop := scene.instantiate() as Node3D
	shop.name = "SuppliedHoneyGasStation"
	shop.scale = Vector3.ONE*3.15
	shop.position.y = 1.37
	add_child(shop)
	preload("res://scripts/two_spoons_roof_finish.gd").apply(shop)
	preload("res://scripts/two_spoons_surface_detail.gd").apply(shop,far_textures)
	preload("res://scripts/two_spoons_station_life.gd").install(shop)
	return shop

func _assemble(scene: PackedScene, poster: Texture2D, stream_textures:=false,manager:Node=null) -> void:
	var stage:=Time.get_ticks_msec()
	var shop:=_build_shop(scene,stream_textures)
	if stream_textures and not TEXTURE_LOD.enroll(shop,manager,global_position):
		# Entire visual fallback occurs before original independent
		# collision/spur/counter/quest construction. No duplicate solids,
		# no permanent low texture if any exact channel is unrecognized.
		var original:=load(TEXTURE_LOD.FULL_SCENE) as PackedScene
		if original!=null:shop.free();_build_shop(original)
	_station_profile("shop and material setup",stage);stage=Time.get_ticks_msec()
	# The supplied shop includes a stone footing. A level box here would
	# sit above the actual Bog floor and cut across the open storefront.
	_solid(Vector3(0,.94,-.40),Vector3(5.03,2.15,2.82),"ShopWalls")
	_solid(Vector3(0,.32,1.74),Vector3(1.67,1.05,.59),"PumpFront")
	_install_spur()
	_station_profile("shop solids and approach",stage);stage=Time.get_ticks_msec()
	_billboard(poster)
	_notice()
	# Measured on the supplied scaled rear facade: the solid plaster
	# bays flank its middle window below the lower eave (y=1.30).
	# Centre near the walking hero's head, with a small physical paper
	# thickness and timber backing. Leave the roadside billboard alone.
	var thief_notice := preload("res://scripts/thief_cat_wanted_notice.gd").mount(
		self, Vector3(.57,.31,-1.900), PI, .70, .0
	)
	if thief_notice != null:
		thief_notice.scale = Vector3.ONE * .42
	_station_profile("all original posters",stage);stage=Time.get_ticks_msec()
	_wagon_and_attendant()
	_counter()
	_station_profile("wagon and original service counter",stage)

func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color, label := "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _finish(color)
	visual.position = at
	if not label.is_empty(): visual.name = label
	parent.add_child(visual)
	return visual

func _finish(color: Color) -> StandardMaterial3D:
	if not _mats.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = .92
		_mats[color] = m
	return _mats[color]

func _solid(at: Vector3, size: Vector3, label: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	return body

func _install_spur() -> void:
	# Thin stone verge blended into terrain; no alteration to the main trail.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.
	for i in APPROACH.size()-1: length += APPROACH[i].distance_to(APPROACH[i+1])
	var ay: float = terrain.ground_y(APPROACH[0].x,APPROACH[0].y)
	var by: float = terrain.ground_y(APPROACH[-1].x,APPROACH[-1].y)
	var covered := 0.
	var last := PackedVector3Array()
	for i in APPROACH.size()-1:
		var a: Vector2 = APPROACH[i]
		var b: Vector2 = APPROACH[i+1]
		var span: float = a.distance_to(b)
		var count := ceili(span/.25)
		for j in count+1:
			if i>0 and j==0: continue
			var s := float(j)/count
			var p := a.lerp(b,s)
			var t := (covered+span*s)/length
			var rise: float = lerpf(ay,by,t)
			var edge := lerpf(1.12,1.42,smoothstep(0.,.55,t))
			var next := PackedVector3Array()
			for sign_: float in [-1.,1.]:
				var z := p.y+sign_*edge
				var floor: float = terrain.ground_y(p.x,z)
				var y := maxf(floor,rise)+.035
				next.append(to_local(Vector3(p.x,y,z)))
			if not last.is_empty():
				for v in [last[0],last[1],next[1],last[0],next[1],next[0]]:
					st.add_vertex(v)
			last = next
		covered += span
	st.generate_normals()
	var mesh := st.commit()
	var verge := MeshInstance3D.new()
	verge.name = "WalkableSideSpur"
	verge.mesh = mesh
	verge.material_override = _finish(Color("#777265"))
	add_child(verge)
	var host := StaticBody3D.new()
	host.collision_layer = 1
	host.collision_mask = 0
	var col := CollisionShape3D.new()
	var surface := mesh.create_trimesh_shape()
	surface.backface_collision = true
	col.shape = surface
	host.add_child(col)
	verge.add_child(host)

func _billboard(art: Texture2D) -> void:
	var board := Node3D.new()
	board.name = "TwoSpoonsPosterBoard"
	board.position = Vector3(-3.67,1.18,1.96)
	board.rotation.y = -.17
	add_child(board)
	var dims := Vector2(1.88,1.88*float(art.get_height())/art.get_width())
	_box(board,Vector3.ZERO,Vector3(dims.x+.18,dims.y+.18,.16),TIMBER)
	var face := QuadMesh.new()
	face.size = dims
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = art
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var front := MeshInstance3D.new()
	front.name = "OriginalPosterArt"
	front.mesh = face
	front.material_override = paper
	front.position.z = .096
	board.add_child(front)
	for x: float in [-1.,1.]:
		_box(board,Vector3(x*.84,-1.30,-.10),Vector3(.17,3.4,.18),TIMBER)
		_box(board,Vector3(x*.63,dims.y*.5+.13,.27),Vector3(.22,.12,.36),BRASS)
		_box(board,Vector3(x*.63,dims.y*.5+.037,.33),Vector3(.13,.075,.20),Color("#ffe3b2"))
	var key := OmniLight3D.new()
	key.name = "WarmPosterWash"
	key.light_color = Color("#ffe1ba")
	key.light_energy = .68
	key.omni_range = 3.8
	key.position = Vector3(0,dims.y*.5+.02,.63)
	board.add_child(key)
	# A separate wanted notice on the back of the existing roadside billboard.
	# No overlap with the supplied ice cream advertising face or the walking spur.
	var wanted_width := minf(.70, minf(dims.x * .72, dims.y * .60))
	preload("res://scripts/thief_cat_wanted_notice.gd").mount(board, Vector3(0,.0,-.086), PI, wanted_width, 2.3, false)

func _notice() -> void:
	var art := load(ASSET+"karlson_photo.jpg") as Texture2D
	if art == null: return
	var poster := Node3D.new()
	poster.name = "TornWhereIsKarlson"
	# Opposite the middle window on the second plaster bay; the
	# 0.48 scale keeps the original torn silhouette and lettering.
	poster.position = Vector3(-.59,.31,-1.900)
	poster.scale = Vector3.ONE * .48
	poster.rotation.y = PI
	add_child(poster)
	_box(poster,Vector3(0,0,-.03),Vector3(.64,.86,.06),TIMBER,"RearNoticeBoard")
	var silhouette := PackedVector2Array([
		Vector2(-.30,.42),Vector2(.30,.42),Vector2(.30,-.40),Vector2(.10,-.37),
		Vector2(-.06,-.41),Vector2(-.12,-.29),Vector2(-.18,-.24),
		Vector2(-.22,-.13),Vector2(-.30,-.075),
	])
	var sheet := _finish(Color("#d2b68b"))
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paper(poster,silhouette,Rect2(-.3,-.42,.60,.84),sheet,.002)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = art
	ink.albedo_color = Color("#d7b58d")
	ink.roughness = .95
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var photo := PackedVector2Array([
		Vector2(-.24,.20),Vector2(.24,.20),Vector2(.24,-.33),Vector2(-.06,-.33),
		Vector2(-.11,-.24),Vector2(-.17,-.19),Vector2(-.20,-.10),Vector2(-.24,-.07),
	])
	_paper(poster,photo,Rect2(-.24,-.33,.48,.53),ink,.004)
	_label(poster,"WANTED\nWhere is Karlson",Vector3(0,.313,.012),.0027,Color("#3b2920"))

func _paper(parent: Node3D, border: PackedVector2Array, rect: Rect2, mat: Material, z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(border):
		var p := border[i]
		st.set_uv(Vector2((p.x-rect.position.x)/rect.size.x,1.-(p.y-rect.position.y)/rect.size.y))
		st.add_vertex(Vector3(p.x,p.y,z))
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	parent.add_child(m)

func _wagon_and_attendant() -> void:
	var wagon := Node3D.new()
	wagon.name = "PatrolWagon"
	wagon.position = Vector3(3.79,-.85,1.16)
	wagon.rotation.y = .70
	add_child(wagon)
	_ground(wagon)
	var model = Kit.place(wagon,"honey_wagon",Vector3.ZERO,PI*.5,4.)
	if model:
		model.name = "AuthoredHoneyPatrolWagon"
	var attendant := _actor("badger_patrol",self,Vector3(2.51,-.72,3.05),.52,1.12,"StationAttendant")
	if attendant:
		_ground(attendant,.004)

	var draft := _actor("yak",wagon,Vector3(0,0,3.45),0.,1.52,"WagonDraft")
	if model:
		preload("res://scripts/visual/patrol_step.gd").install(model,draft)

func _actor(asset: String, parent: Node3D, at: Vector3, yaw: float, size: float, label: String) -> Node3D:
	var path:="res://assets/models/folk/%s.glb"%asset
	if not ResourceLoader.exists(path):return null
	var node:=Node3D.new()
	_actor_leases.append([node,path])
	node.name = label
	node.scale = Vector3.ONE * size
	node.rotation.y = yaw
	node.position = at
	parent.add_child(node)
	_ground(node)
	return node


## The wagon, custody and shop are always logical. Their two actor visuals
## are a local lease, independent of the wagon's persistent art/collision.
func _process(dt:float)->void:
	_actor_survey-=dt
	if _actor_survey>0.0:return
	_actor_survey=.4
	var close:=false
	var radius:=110.0 if _actor_near else 90.0
	var customer: Node3D
	var nearest := 4.*4.
	var post := get_node_or_null("StationAttendant") as Node3D
	for p in get_tree().get_nodes_in_group("pet"):
		if not p.visible or p.global_position.distance_squared_to(global_position)>=radius*radius:continue
		close=true
		if not post:continue
		var dist := post.global_position.distance_squared_to(p.global_position)
		if dist<nearest:
			nearest=dist
			customer=p
	_actor_near=close
	for row:Array in _actor_leases:
		var node:Node3D=row[0]
		if not is_instance_valid(node):continue
		if close and node.get_child_count()==0:
			var packed:=load(row[1]) as PackedScene
			if packed==null:continue
			node.add_child(packed.instantiate())
			preload("res://scripts/visual/station_shift.gd").start(node,get_node_or_null("LocalHoneyCounterService"))
		elif not close:
			for child:Node in node.get_children():child.free()
	if close and post:
		var shift := post.find_child("StationShift",true,false)
		if shift:shift.visitor=customer

func _ground(node: Node3D, clearance := .035) -> void:
	var at := node.global_position
	at.y = terrain.ground_y(at.x,at.z)+clearance
	node.global_position = at

func _label(parent: Node3D, message: String, at: Vector3, size: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = message
	label.position = at
	label.font_size = 32
	label.pixel_size = size
	label.outline_size = 4
	label.modulate = color
	parent.add_child(label)
	return label

func _counter() -> void:
	# The supplied storefront already carries its brand in the real asset.
	# Do not float a second title in front of it.
	var service=preload("res://scripts/police_counter_service.gd").install(self)
	preload("res://scripts/after_build.gd").do(_register_chart.bind(service.counter_point()))

func _register_chart(world: Vector3) -> void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main!=null and main.get("exploration_map")!=null:
		main.exploration_map.register_atlas_site("two_spoons",world,"jade_valley")
