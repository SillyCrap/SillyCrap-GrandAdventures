extends "res://tests/harbour_far_bake_qa.gd"
## Native actual owner parity with independent eager reference, not invented terrain.
func run()->void:
	await process_frame
	if not OS.get_user_data_dir().begins_with(OS.get_environment("XDG_DATA_HOME")) or OS.get_environment("XDG_DATA_HOME").is_empty():quit(3);return
	MAKER=load("res://scripts/buildings/building_maker.gd")
	FINE=load("res://scripts/visual/how_fine.gd");FINE.lite=true;FINE.handheld=1
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var policy=load("res://scripts/world/home_lowland_interest.gd")
	var home:Vector3=load("res://scripts/world/stump_home.gd").FIRE
	var bog_land=load("res://scripts/world/bog_land.gd")
	var jade_land=load("res://scripts/world/jade_land.gd")
	var jade_town=load("res://scripts/world/jade_town.gd")
	var bog_town=load("res://scripts/world/bog_town.gd")
	var cold:bool="--home-lowland-candidate" in OS.get_cmdline_user_args()
	check(policy.may_defer({"fresh_local":true,"points":[home]},{}),"actual Fresh home eligible")
	check(policy.may_defer({"ordinary_continue":true,"points":[home,home+Vector3(1,0,1)]},{}),"exact ordinary saved home eligible")
	check(not policy.may_defer({"ordinary_continue":true,"points":[home,home,home,home,bog_land.FIRE]},{}),"any fifth seat at Bog requires eager original")
	check(not policy.may_defer({"fresh_local":true,"points":[home,Vector3.INF]},{}),"invalid point fails closed")
	check(not policy.may_defer({"fresh_local":true,"points":[home]},{"runtime_admission":true}),"signed building scope unchanged")
	check(not policy.may_defer({},{}),"unknown/host/guest full original")
	check(not policy.inside(Vector3(-258,-28,-13)) and policy.inside(Vector3(-258,-28,-13),true),"actual early home track triggers before crack")
	check(not policy.inside(Vector3(-233,-31,-47),true),"exact original crack requires full geometry")
	var before:=OS.get_static_memory_usage()
	var jade:Node3D=load("res://scripts/world/jade_valley.gd").new().build(null,{},cold)
	root.add_child(jade)
	var bog=load("res://scripts/honey_bog.gd").new();bog.name="HoneyBog"
	bog.land=bog_land.land().build();bog.land.name="BogLand";bog.add_child(bog.land)
	bog.made=bog_town.build(bog,bog_land.ground_y,{},cold,bog._home_pending)
	root.add_child(bog)
	var cold_bytes:=OS.get_static_memory_usage()
	var ids:Array=[]
	for group in [[jade,jade_town.HOUSES],[bog,bog_town.HOUSES+bog_town.HUTS]]:
		for h in group[1]:ids.append(String(group[0].name)+":"+h[0])
	check(jade.made.has_all(["Walls","GateHouse","Bakery","FixAHoof","Bookstall","BootShop","Streets","GoldenHall"]) and jade.made.Streets.has_node("GateStreet"),"real preflight needed native Jade props present before hydration")
	check(bog.made.has_all(Array(bog_town.WALKS.keys())+bog_town.DOCKS.map(func(d):return d[0])+["RopeBridge","TeaStall"]),"actual Bog native support/boardwalk/dock/rope/tea stand resident")
	if cold:
		check(jade._home_pending.size()==jade.TOWN.HOME_DEFER_HOUSES.size() and bog._home_pending.size()==bog_town.HOUSES.size()+bog_town.HUTS.size(),"original deferred house builds not constructed at home")
		check(not jade.made.has("PeachPagoda") and not bog.made.has("HoneyPotExchange") and not bog.made.has("GoldenPagoda"),"no hidden full-size model or placeholder")
		var road_id:int=jade.made.Streets.get_instance_id()
		var dock_id:int=bog.made.PagodaDock.get_instance_id()
		while bog.home_detail_pending():bog.home_detail_step()
		while jade.home_detail_pending():jade.home_detail_step()
		check(road_id==jade.made.Streets.get_instance_id() and dock_id==bog.made.PagodaDock.get_instance_id(),"native original support objects preserved through detail publication")
	else:
		check(not jade.home_detail_pending() and not bog.home_detail_pending(),"ordinary full source builds without defer")
	var full_bytes:=OS.get_static_memory_usage()
	var records:Dictionary={}
	for group in [[jade,jade_town.HOUSES],[bog,bog_town.HOUSES+bog_town.HUTS]]:
		for h in group[1]:
			var n:Node3D=group[0].made[h[0]]
			records[String(group[0].name)+":"+h[0]]=stamp(n) if n.has_meta("order") else _special_stamp(n)
		records[String(group[0].name)+":order"]={"keys":group[0].made.keys(),"children":group[0].get_children().map(func(n):return String(n.name) if not String(n.name).begins_with("@") else "@")}
	if cold:
		var previous=JSON.parse_string(FileAccess.get_file_as_string("user://home_lowland_reference.json"))
		if not previous is Dictionary:quit(5);return
		for key in records:
			check(previous.has(key) and (JSON.stringify(records[key])==JSON.stringify(previous[key]) if key.ends_with(":order") else same_stamp(records[key],previous[key])),"exact original native geometry/shape/door/socket/order "+key)
		for i in 3:await physics_frame
		for group in [[jade,jade_town.HOUSES],[bog,bog_town.HOUSES+bog_town.HUTS]]:
			for h in group[1]:
				var n:Node3D=group[0].made[h[0]]
				var body:PhysicsBody3D=n.get_node_or_null("Body") as PhysicsBody3D
				if body:check(PhysicsServer3D.body_get_shape_count(body.get_rid())==int(records[String(group[0].name)+":"+h[0]].shape_count),"exact registered original body "+h[0])
	else:
		var f:=FileAccess.open("user://home_lowland_reference.json",FileAccess.WRITE);f.store_string(JSON.stringify(records));f.close()
	print("HOME_LOWLAND_METRICS ",JSON.stringify({"cold":cold,"before":before,"first":cold_bytes,"full":full_bytes,"model_count":ids.size()}))
	jade.queue_free();bog.queue_free();await process_frame;await process_frame
	print("HOME_LOWLAND_QA ",good,"/",good+bad);quit(1 if bad else 0)


func _special_stamp(n:Node3D)->Dictionary:
	# Original frog-specific huts are Maker.own() nodes without rolled order.
	# Compare exact native authored mesh arrays, LOD, transform and shapes.
	var meshes:Array=[]
	var shapes:Array=[]
	for m in n.find_children("*","MeshInstance3D",true,false):
		if not m.mesh is ArrayMesh:continue
		var arrays:Array=[]
		for i in m.mesh.get_surface_count():
			var mat:Material=m.get_active_material(i)
			arrays.append([m.mesh.surface_get_arrays(i),m.mesh.surface_get_format(i),mat.get_class() if mat else "",mat.resource_path if mat else "",mat.shader.resource_path if mat is ShaderMaterial and mat.shader else ""])
		meshes.append([m.transform,m.visibility_range_begin,m.visibility_range_end,m.custom_aabb,m.cast_shadow,arrays])
	for c in n.find_children("*","CollisionShape3D",true,false):
		var shape:Shape3D=c.shape
		var data:Variant=shape.size if shape is BoxShape3D else shape.points if shape is ConvexPolygonShape3D else shape.get_faces() if shape is ConcavePolygonShape3D else shape.get_class()
		shapes.append([c.transform,data,c.disabled])
	var body:PhysicsBody3D=n.get_node_or_null("Body") as PhysicsBody3D
	return {"near":hash_data(meshes),"collision":hash_data(shapes),"placement":hash_data(n.transform),"root":hash_data(n.get_meta("sockets",{})),"shape_count":body.get_child_count() if body else 0,"node_count":n.find_children("*","",true,false).size()}
