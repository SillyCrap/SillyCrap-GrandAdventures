extends SceneTree
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const DIR="res://assets/building_parts/yard/"
const PROPS=["g3d_coiled_rope","g3d_crab_trap","g3d_lobster_pot","ph_rocking_chair"]
const MAP_ROLES=[&"albedo_texture",&"normal_texture",&"roughness_texture",&"metallic_texture",&"ao_texture"]
const FLAGS=["albedo_color","normal_enabled","normal_scale","roughness","metallic","roughness_texture_channel","metallic_texture_channel","ao_enabled","ao_texture_channel","texture_filter","transparency","cull_mode","uv1_scale"]
const SNAP="user://yard-original-signature.json"
var checks:=0
var bad:=0
var maps:Dictionary={}
var vp:SubViewport
var cam:Camera3D
var n:Node3D
var nodes:Array[Node3D]=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func setup():
	vp=SubViewport.new();vp.size=Vector2i(640,480);vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	n=Node3D.new();vp.add_child(n)
	var env:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#525c70");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#d3e1ff");e.ambient_light_energy=.48;env.environment=e;n.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-58,0);sun.light_color=Color("#fff4dd");sun.light_energy=1.7;n.add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-25,135,0);fill.light_color=Color("#d4e4ff");fill.light_energy=.34;n.add_child(fill)
	cam=Camera3D.new();cam.fov=50;cam.near=.05;n.add_child(cam);cam.make_current()
func sample(prop:Node3D)->Dictionary:
	var rows:Array=[]
	for node in prop.find_children("*","MeshInstance3D",true,false):
		var mesh:MeshInstance3D=node
		var geometry:Array=[]
		for i in mesh.mesh.get_surface_count():
			var surface:=RenderingServer.mesh_get_surface(mesh.mesh.get_rid(),i)
			var mat:=mesh.get_active_material(i) as BaseMaterial3D;var fields:Array=[]
			if mat!=null:
				for field in FLAGS:fields.append(mat.get(field))
				for role in MAP_ROLES:
					var t:=mat.get(role) as Texture2D
					if t==null:fields.append(null);continue
					var p:=t.resource_path
					if not p.begins_with(DIR):fields.append(p);continue
					var key:=p+"|"+String(role)
					if not maps.has(key):
						var image:=t.get_image();var value=[p,t.get_width(),t.get_height(),t.has_mipmaps(),mat.transparency]
						if role!=&"albedo_texture":value.append(PREP._hash(image.get_data()) if image!=null else "missing")
						maps[key]=value
					fields.append(maps[key])
			geometry.append([mesh.mesh.surface_get_arrays(i),mesh.mesh.surface_get_format(i),surface.get("lods",{}),fields])
		rows.append([String(prop.get_path_to(mesh)),mesh.transform,mesh.mesh.get_aabb(),geometry])
	return {"mesh_hash":PREP._hash(rows)}
func shot(prop:Node3D)->Image:
	var bounds:=AABB();var first:=true
	for m:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
		var a:=m.global_transform*m.mesh.get_aabb();bounds=a if first else bounds.merge(a);first=false
	var target:=bounds.get_center();var size:=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	cam.global_position=target+Vector3(1.3,.9,1.7).normalized()*size*1.88;cam.look_at(target,Vector3.UP)
	for i in 4:await process_frame;await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()
func compare(a:Image,b:Image,label:String):
	if a==null or b==null or a.is_empty() or b.is_empty() or a.get_size()!=b.get_size():check(false,label+" image present");return
	a.convert(Image.FORMAT_RGB8);b.convert(Image.FORMAT_RGB8)
	var old:=a.get_data();var fresh:=b.get_data();var hist:Array[int]=[];hist.resize(256);hist.fill(0)
	var total:=0;var used:=0
	var bg:=Vector3i(old[0],old[1],old[2])
	for i in range(0,old.size(),3):
		if Vector3i(old[i],old[i+1],old[i+2])==bg and Vector3i(fresh[i],fresh[i+1],fresh[i+2])==bg:continue
		for c in 3:var d:=absi(int(old[i+c])-int(fresh[i+c]));hist[d]+=1;total+=d;used+=1
	var sum:=0;var p99:=255
	for i in 256:
		sum+=hist[i];if sum>=used*.99:p99=i;break
	var mean:=float(total)/maxi(1,used)
	print("YARD NEAR RENDER ",label," mean ",mean," P99 ",p99," foreground channels ",used)
	check(used>9000 and mean<1.5 and p99<=8,label+" near actual render quality (foreground)")
func run():
	var baseline:bool="--baseline" in OS.get_cmdline_user_args();var render:bool="--render" in OS.get_cmdline_user_args();var mobile:bool="--mobile-profile" in OS.get_cmdline_user_args()
	FINE.lite=mobile;load("res://scripts/mats.gd").set_handheld_materials(mobile)
	print("YARD SETUP");setup();await process_frame;print("YARD ENV READY")
	var before:=Performance.get_monitor(Performance.MEMORY_STATIC);var before_gpu:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	for i in PROPS.size():
		print("YARD BUILD ",PROPS[i]);var p:=MAKER.piece("yard",PROPS[i],Vector3.ONE,{"style":"dock","seed":i+1,"place":"marsh"},32.)
		n.add_child(p);p.position.x=i*4.;nodes.append(p)
	if render:
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
	var after:=Performance.get_monitor(Performance.MEMORY_STATIC);var after_gpu:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("YARD ACTUAL ALLOCATION ",{"mobile":mobile,"baseline":baseline,"render":render,"engine_delta":after-before,"texture_gpu_delta":after_gpu-before_gpu})
	var sig:Dictionary={}
	for i in nodes.size():sig[PROPS[i]]=sample(nodes[i])
	var albedos:Array=maps.keys().filter(func(k):return k.ends_with("|albedo_texture"))
	var normals:Array=maps.keys().filter(func(k):return k.ends_with("|normal_texture"))
	check(albedos.size()==6 and normals.size()==6 and albedos.all(func(k):return maps[k][1]==2048 and maps[k][2]==2048 and maps[k][3] and maps[k][4]==0),"actual six full-size opaque albedo inputs and separate normals")
	if baseline:
		var f:=FileAccess.open(SNAP,FileAccess.WRITE);f.store_string(JSON.stringify(sig));f.close()
	else:
		var original:Variant=JSON.parse_string(FileAccess.get_file_as_string(SNAP if FileAccess.file_exists(SNAP) else "res://tests/yard-original-native-signature.json"));check(original is Dictionary and original==sig,"native geometry/UV/LOD/material fields and all unchanged normal, rough, metal and AO image bytes")
	if render:
		for i in nodes.size():
			for j in nodes.size():nodes[j].visible=i==j
			var img:=await shot(nodes[i]);var path:String="user://yard-near-"+PROPS[i]+".png"
			if baseline:check(img!=null and img.save_png(path)==OK,"actual original near render "+PROPS[i])
			else:compare(Image.load_from_file(path),img,PROPS[i]);img.save_png("user://yard-compressed-"+PROPS[i]+".png")
	print("YARD OPAQUE ALBEDO QA ",checks-bad,"/",checks);vp.free();quit(int(bad>0))