extends SceneTree
const LOD=preload("res://scripts/two_spoons_texture_lod.gd")
const VISTA=preload("res://scripts/photo_vista_residency.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const MATERIAL_FIELDS=["albedo_color","roughness","metallic","normal_enabled","normal_scale","roughness_texture_channel","metallic_texture_channel","ao_enabled","uv1_scale","texture_filter","transparency","cull_mode","render_priority"]
class Ground extends Node3D:
	func ground_y(x:float,z:float)->float:return load("res://scripts/world/bog_land.gd").ground_y(x,z)
var checks:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func create(stream:bool):
	var level:=Node3D.new();root.add_child(level)
	var land:=Ground.new();level.add_child(land)
	var mgr=VISTA.for_level(level,true,true) if stream else null
	if mgr!=null:mgr.set_process(false)
	var station=load("res://scripts/two_spoons_station.gd").install(level,land)
	station.set_process(false)
	var shop:Node3D=station.get_node("SuppliedHoneyGasStation")
	var life:=shop.get_node_or_null("TwoSpoonsVisualLife")
	if life:life.set_process(false)
	return [level,station,shop,mgr]
func geometry(shop:Node3D)->String:
	var rows:Array=[]
	for node in shop.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=node
		var components:Array=[]
		for i in mesh.mesh.get_surface_count():
			var surface:Dictionary=RenderingServer.mesh_get_surface(mesh.mesh.get_rid(),i)
			components.append([mesh.mesh.surface_get_arrays(i),mesh.mesh.surface_get_format(i),mesh.mesh.surface_get_primitive_type(i),surface.get("lods",[])])
		rows.append([String(shop.get_path_to(mesh)),mesh.transform,mesh.mesh.get_aabb(),components])
	return PREP._hash(rows)
func stable_indices(station:Node3D,node:Node)->Array:
	var indices:Array=[]
	while node!=station:
		indices.push_front(node.get_index())
		node=node.get_parent()
	return indices
func solid_rows(station:Node3D)->Array:
	var rows:Array=[]
	for node in station.find_children("*","CollisionShape3D",true,false):
		var shape:CollisionShape3D=node
		var data:Variant=shape.shape.get("size") if shape.shape is BoxShape3D else (shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else {})
		rows.append([stable_indices(station,shape),shape.shape.get_class(),station.global_transform.affine_inverse()*shape.global_transform,data])
	return rows
func solids(station:Node3D)->String:return PREP._hash(solid_rows(station))
func material_signature(shop:Node3D)->Dictionary:
	var result:Dictionary={};var texture_hashes:Dictionary={}
	for node in shop.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var m=node.get_active_material(i)
			if not m is StandardMaterial3D:continue
			var row:Array=[]
			for key in MATERIAL_FIELDS:row.append(m.get(key))
			for channel in LOD.CHANNELS:
				var tex=m.get(channel) as Texture2D
				if tex==null:row.append(null);continue
				var id:=tex.get_instance_id()
				if not texture_hashes.has(id):
					var image:=tex.get_image()
					texture_hashes[id]=[tex.get_size(),PREP._hash(image.get_data()) if image!=null else tex.resource_path]
				row.append(texture_hashes[id])
			result[String(shop.get_path_to(node))+":"+str(i)]=PREP._hash(row)
	return result
func view(at:Vector3)->SubViewport:
	var v:=SubViewport.new();root.add_child(v);var cam:=Camera3D.new();v.add_child(cam);cam.position=at;cam.make_current();return v
func wait(manager,shop:Node3D)->bool:
	for i in 300:
		manager.poll(.15)
		var active:=0
		for job in manager._jobs.values():
			if job.state=="loading":active+=1
		if active>1:check(false,"at most one native station material read in flight");return false
		if manager.is_resident(shop):return true
		await create_timer(.015).timeout
	return false
func render_shop(station:Node3D,shot_name:String)->Image:
	var viewport:=SubViewport.new();viewport.size=Vector2i(640,480);viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(viewport)
	var env:=WorldEnvironment.new();var settings:=Environment.new();settings.background_mode=Environment.BG_COLOR;settings.background_color=Color("#71897e");settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;settings.ambient_light_color=Color("#a6bad2");settings.ambient_light_energy=.30;env.environment=settings;viewport.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-13,-58,0);sun.light_color=Color("#fff2da");sun.light_energy=1.40;viewport.add_child(sun)
	var cam:=Camera3D.new();cam.fov=62;cam.near=.05;viewport.add_child(cam);cam.global_position=station.to_global(Vector3(-.63,.54,4.9));cam.look_at(station.to_global(Vector3(-.63,.02,2.02)),Vector3.UP);cam.make_current()
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	var img:=viewport.get_texture().get_image();img.save_png("user://station-"+shot_name+".png");viewport.free();return img
func render_diff(a:Image,b:Image)->bool:
	if a==null or b==null or a.is_empty() or b.is_empty() or a.get_size()!=b.get_size():return false
	var x:=a.get_data();var y:=b.get_data();var total:=0;var maximum:=0;var count:=0
	for i in x.size():
		var d:=absi(int(x[i])-int(y[i]));total+=d;maximum=maxi(maximum,d);count+=int(d>1)
	print("STATION RENDER AB mean byte ",float(total)/x.size()," max ",maximum," pixels/channel diff>1 ",count,"/",x.size())
	return float(total)/x.size()<.15
func _run():
	var mobile:bool="--mobile-profile" in OS.get_cmdline_user_args()
	load("res://scripts/visual/how_fine.gd").lite=mobile;load("res://scripts/mats.gd").set_handheld_materials(mobile)
	var only_eager:bool="--eager-baseline" in OS.get_cmdline_user_args()
	var only_cold:bool="--cold-baseline" in OS.get_cmdline_user_args()
	# Land's exact original grid is a constant cost in both memory samples.
	var warm:float=load("res://scripts/world/bog_land.gd").ground_y(-162.,-40.)
	var before:float=Performance.get_monitor(Performance.MEMORY_STATIC)
	var fixture=create(only_cold)
	await process_frame
	var memory_after:float=Performance.get_monitor(Performance.MEMORY_STATIC)
	print("STATION REAL STATIC ",{"mobile":mobile,"cold":only_cold,"delta":memory_after-before})
	var level:Node3D=fixture[0];var station:Node3D=fixture[1];var shop:Node3D=fixture[2]
	if only_cold or only_eager:
		check(is_instance_valid(shop) and (not only_cold or fixture[3]._zones.has(shop.get_instance_id())),"actual station baseline built")
		level.free();quit(int(bad>0));return
	var frame:Image=null
	if "--render-parity" in OS.get_cmdline_user_args():frame=await render_shop(station,"original")
	var expected_geometry:=geometry(shop);var expected_solids:=solids(station);var expected_materials:=material_signature(shop)
	var expected_service:Vector3=station.get_node("LocalHoneyCounterService").counter_point()
	var original_paths:Array=[]
	for full in LOD.MAP.values():original_paths.append(LOD.DIR+full)
	check(not expected_geometry.is_empty() and not expected_solids.is_empty() and not expected_materials.is_empty(),"authentic original native ground and visual snapshot")
	level.free();await process_frame
	check(original_paths.all(func(p):return not ResourceLoader.has_cached(p)),"original full source textures release after original scene")
	fixture=create(true);level=fixture[0];station=fixture[1];shop=fixture[2];var mgr=fixture[3]
	var id:=shop.get_instance_id();var service_id:int=station.get_node("LocalHoneyCounterService").get_instance_id()
	var wall_id:int=station.get_node("ShopWalls").get_instance_id()
	check(mgr._zones.has(id) and mgr._jobs.is_empty() and original_paths.all(func(p):return not ResourceLoader.has_cached(p)) and not ResourceLoader.has_cached(LOD.FULL_SCENE),"actual cold station owns no original high image or duplicate full geometry")
	check(geometry(shop)==expected_geometry,"exact imported native geometry, transforms, UV, indices, and LOD arrays")
	check(solids(station)==expected_solids and station.get_node("LocalHoneyCounterService").counter_point()==expected_service and LOD.available(mgr),"exact collision, spur and original service marker")
	var z:Dictionary=mgr._zones[id]
	check(z.fallbacks.all(func(tex):return tex.get_size()==Vector2(1024,1024)),"actual active PBR channel set uses authored half-size maps")
	var seats:Array[SubViewport]=[]
	for i in 5:
		var v:=view(station.global_position+Vector3(140,0,0));seats.append(v);mgr.watch(v)
	mgr.poll(.15)
	check(mgr._jobs.is_empty(),"five distant active views never start high loads")
	seats[4].get_camera_3d().global_position=station.global_position+Vector3(85,1,0)
	var start:=Time.get_ticks_msec()
	mgr.poll(.15)
	check(not mgr.is_resident(shop) and mgr._jobs.size()==1,"prefetch starts one native high map, no partial publication")
	var arrived:=await wait(mgr,shop)
	print("STATION ATOMIC FULL PREFETCH elapsed ms ",Time.get_ticks_msec()-start)
	check(arrived,"native exact whole PBR set finishes ahead of near approach")
	if not arrived:quit(1);return
	seats[4].get_camera_3d().global_position=station.global_position+Vector3(4,2,4)
	mgr.poll(.15)
	check(material_signature(shop)==expected_materials,"near original texture pixels, original material flags and all active channel bindings")
	if frame!=null:check(render_diff(frame,await render_shop(station,"streamed")),"actual rendered near station parity")
	check(shop.get_instance_id()==id and station.get_node("LocalHoneyCounterService").get_instance_id()==service_id and station.get_node("ShopWalls").get_instance_id()==wall_id and not ResourceLoader.has_cached(LOD.FULL_SCENE),"same visual native geometry, service and collision owner with no full GLTF duplicate")
	var full_refs:Array[WeakRef]=[]
	var maps:Dictionary={}
	for i in z.materials.size():
		var tex:Texture2D=z.materials[i].get(z.channels[i])
		if not maps.has(z.paths[i]):maps[z.paths[i]]=tex.get_instance_id();full_refs.append(weakref(tex))
		else:check(maps[z.paths[i]]==tex.get_instance_id(),"roughness/metal duplicate channel shares exact same full texture")
	seats[0].get_camera_3d().global_position=station.global_position
	seats[4].get_camera_3d().global_position=station.global_position+Vector3(180,0,0)
	mgr.poll(2.)
	check(mgr.is_resident(shop),"second current view retains entire high channel set")
	seats[0].get_camera_3d().global_position=station.global_position+Vector3(180,0,0)
	mgr.poll(2.);await process_frame
	check(not mgr.is_resident(shop) and full_refs.all(func(ref):return ref.get_ref()==null) and mgr._jobs.is_empty(),"all original high textures released on last view departure")
	check(z.materials.size()==z.fallbacks.size() and shop.get_instance_id()==id and solids(station)==expected_solids and station.get_node("LocalHoneyCounterService").get_instance_id()==service_id,"fallback restored without changing active native geometry, collision or service")
	seats[2].get_camera_3d().global_position=station.global_position
	arrived=await wait(mgr,shop)
	check(arrived and material_signature(shop)==expected_materials,"visible-area revisit restores exact same original PBR")
	print("STATION TEXTURE LOD ",checks-bad,"/",checks)
	level.free();quit(int(bad>0))
