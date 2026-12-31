extends SceneTree
const PATHS:=["res://assets/textures/land/plants.webp","res://assets/textures/land/old_leaves.webp"]
func _initialize()->void:run.call_deferred()
func memory()->Dictionary:return {"gpu_texture":int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),"engine":OS.get_static_memory_usage(),"render_video":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))}
func specimen(mesh:Mesh,where:Node3D,at:Vector3,scale_:float,mat:Material)->void:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat;n.position=at;n.scale=Vector3.ONE*scale_;where.add_child(n)
func picture(mode:String,folder:String)->bool:
	var vp:=SubViewport.new();vp.size=Vector2i(960,540);vp.own_world_3d=true;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	var world:=Node3D.new();vp.add_child(world)
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.41,.56,.72);env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.8,.88,.98);env.environment.ambient_light_energy=.85;world.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,-50,0);sun.light_energy=1.0;world.add_child(sun)
	var cam:=Camera3D.new();cam.position=Vector3(9,5,14);world.add_child(cam);cam.current=true
	if mode=="plants":
		var plants=load("res://scripts/land/plants.gd");var mat:ShaderMaterial=plants.paint().duplicate();mat.set_shader_parameter("usual",Vector4(.3,.45,.05,.86))
		specimen(plants.pine(3),world,Vector3(-3,0,0),1.,mat)
		specimen(plants.pine(5,true,false),world,Vector3(2,0,-3),.85,mat)
		for i in 5:specimen(plants.bush(12+i,plants.BLOSSOM if i%2==0 else plants.MAPLE),world,Vector3(-4+2*i,0,3),1.3,mat)
		for i in 4:specimen(plants.fern(7+i),world,Vector3(-2.5+1.6*i,0,4.8),1.4,mat)
		if "--foliage-close" in OS.get_cmdline_user_args():
			cam.position=Vector3(4,2.8,8);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=7.0;cam.look_at(Vector3(0,2.3,1.2))
		else:cam.look_at(Vector3(0,4,0))
	else:
		var old=load("res://scripts/land/old_trees.gd")
		old.put(world,"elder",Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.40),Vector3(-4,0,0)),"gold",0.,false)
		old.put(world,"gate",Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.35),Vector3(4,0,-2)),"green",0.,false)
		if "--foliage-close" in OS.get_cmdline_user_args():
			cam.position=Vector3(-2,3,8);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=4.0;cam.look_at(Vector3(-2,1.6,0))
		else:cam.position=Vector3(11,8,17);cam.look_at(Vector3(0,6,0))
	await process_frame;RenderingServer.force_draw(false,0.);await process_frame;RenderingServer.force_draw(false,0.)
	var img:=vp.get_texture().get_image();var ok:=img!=null and not img.is_empty()
	if ok:img.save_png(folder.path_join(mode+"-view.png"));print("FOLIAGE_VIEW ",mode," ",img.get_size()," memory=",memory())
	vp.queue_free();await process_frame
	return ok
func run()->void:
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA" or DisplayServer.get_name()=="headless":quit(3);return
	root.mode=Window.MODE_MINIMIZED;var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;fine.handheld=1
	RenderingServer.global_shader_parameter_set("asset_physics_enabled",false)
	RenderingServer.global_shader_parameter_set("wind",Vector3.ZERO)
	var folder:=OS.get_environment("DOT_FOLIAGE_QA_OUT");if folder.is_empty():quit(3);return
	var before:=memory();var refs:Array[Texture2D]=[]
	for path in PATHS:
		var tex:Texture2D
		if "--foliage-original-ctex" in OS.get_cmdline_user_args():
			var cfg:=ConfigFile.new();cfg.load(path+".import");var legacy_path:String=str(cfg.get_value("remap","path.bptc","")).replace(".bptc.ctex",".ctex");var raw:=CompressedTexture2D.new();if raw.load(legacy_path)==OK:tex=raw
		else:tex=ResourceLoader.load(path,"Texture2D") as Texture2D
		refs.append(tex)
		if tex==null:quit(4);return
		var img:=tex.get_image();if img==null:quit(4);return
		print("FOLIAGE_TEXTURE ",path," size=",img.get_size()," format=",img.get_format()," mips=",img.get_mipmap_count()," bytes=",img.get_data().size()," compressed=",img.is_compressed()," mem=",memory())
		if img.is_compressed() and img.decompress()!=OK:quit(5);return
		img.convert(Image.FORMAT_RGBA8);img.save_png(folder.path_join(path.get_file().get_basename()+"-data.png"))
	print("FOLIAGE_BASE_MEMORY ",before," -> ",memory())
	if "--foliage-original-ctex" in OS.get_cmdline_user_args():
		load("res://scripts/land/plants.gd").paint().set_shader_parameter("leaves",refs[0])
		for tint in ["green","gold","red"]:load("res://scripts/land/old_trees.gd").leaves(tint).set_shader_parameter("leaves",refs[1])
	var p:=await picture("plants",folder);var q:=await picture("old",folder)
	await process_frame;await process_frame
	quit(0 if p and q else 1)