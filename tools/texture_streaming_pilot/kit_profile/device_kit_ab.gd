extends SceneTree
## Isolated graphical A/B only. Source/import fidelity is verified by verify.gd.
## Both viewports use one World3D, one material per image, same mesh and resource.
const SOURCES := ["bell_post", "stall_red", "stall_veg", "bridge_stone"]
const VIEW_SIZE := Vector2i(640, 360)
const NEAR := 4.7
const FAR := 24.0
var cameras:Array[Camera3D]=[]
var views:Array[SubViewport]=[]
var row:Array[Dictionary]=[]
var captures:Array[Dictionary]=[]
var is_streamed:=false
var out_dir:=""
var flush_done:=false

func _initialize()->void:
	call_deferred("_run")

func _arg(prefix:String, fallback:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback

func _on_flush()->void:
	flush_done=true

func _phase(label:String, depth_a:float, depth_b:float, seconds:float)->void:
	cameras[0].position.z=depth_a
	cameras[1].position.z=depth_b
	var begin:=Time.get_ticks_usec()
	var prior:=begin
	while Time.get_ticks_usec()-begin<int(seconds*1000000.):
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		row.push_back({"phase":label,"elapsed_us":now-begin,"frame_us":now-prior,
			"streamed_bytes":TextureStreaming.get_memory_budget_bytes_used(),
			"streamed_monitor_bytes":Performance.get_monitor(Performance.RENDER_STREAMING_TEXTURE_MEM_USED),
			"texture_bytes_all":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
			"video_bytes_all":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)})
		prior=now
	# Capture both independently rendered images, outside timed samples.
	for i in views.size():
		var image:=views[i].get_texture().get_image()
		var filename:="%s_%s_view%d.png"%["streamed" if is_streamed else "standard",label,i]
		var status:=image.save_png(out_dir.path_join(filename))
		captures.push_back({"phase":label,"view":i,"path":filename,"error":status})

func _flush(label:String)->bool:
	# Above camera phases submit actual rendered feedback before requesting native flush.
	flush_done=false
	var begin:=Time.get_ticks_usec()
	TextureStreaming.flush_texture_streaming()
	while not flush_done and Time.get_ticks_usec()-begin<8000000:
		await process_frame
	row.push_back({"phase":label,"flush_completed":flush_done,"flush_us":Time.get_ticks_usec()-begin})
	return flush_done

func _make_view(panel:HBoxContainer, world:World3D)->void:
	var container:=SubViewportContainer.new()
	container.custom_minimum_size=Vector2(VIEW_SIZE)
	container.stretch=true
	panel.add_child(container)
	var view:=SubViewport.new()
	view.size=VIEW_SIZE
	view.world_3d=world
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	container.add_child(view)
	var camera:=Camera3D.new()
	view.add_child(camera)
	camera.current=true
	camera.fov=60.0
	camera.position=Vector3(0,0,FAR)
	cameras.push_back(camera)
	views.push_back(view)

func _run()->void:
	if "--texture-streaming-ab" not in OS.get_cmdline_user_args():
		print("SKIP explicit isolated A/B flag required");quit();return
	var method:=RenderingServer.get_current_rendering_method()
	if DisplayServer.get_name()=="headless" or method not in ["forward_plus","mobile"] or RenderingServer.get_current_rendering_driver_name()=="dummy" or RenderingServer.get_rendering_device()==null:
		print("SKIP actual graphical Forward+/Mobile rendering device required");quit();return
	is_streamed="--streamed" in OS.get_cmdline_user_args()
	var enabled:bool=ProjectSettings.get_setting("rendering/textures/streaming/enabled",false)
	if enabled!=is_streamed:
		push_error("Launch separate fixture with native streaming enabled for streamed run only")
		quit(2);return
	if is_streamed and int(ProjectSettings.get_setting("rendering/textures/streaming/min_lod",0))!=0:
		push_error("Full resolution minimum LOD 0 required for quality comparison")
		quit(2);return
	var budget:=int(_arg("--budget-mb=","0"))
	if budget<0 or (budget>0 and not is_streamed):
		push_error("Budget override is streamed-only and positive")
		quit(2);return
	if budget>0:TextureStreaming.set_memory_budget_mb_override(budget)
	out_dir="user://kit_texture_ab_"+("streamed" if is_streamed else "standard")+("_budget%d"%budget if budget>0 else "")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size=Vector2i(VIEW_SIZE.x*2+12,VIEW_SIZE.y)
	var shared_world:=World3D.new()
	# Put meshes in one viewport, share that World3D between both.
	var layout:=HBoxContainer.new()
	root.add_child(layout)
	_make_view(layout,shared_world)
	_make_view(layout,shared_world)
	# Model source and material are native imported, not a substitute quad.
	for i in SOURCES.size():
		var path:String="res://assets/models/kit/"+SOURCES[i]+".glb"
		var packed:=load(path) as PackedScene
		if not packed:
			push_error("Missing exact kit model "+path);quit(3);return
		var instance:=packed.instantiate() as Node3D
		var pieces:=instance.find_children("*","MeshInstance3D",true,false)
		if instance is MeshInstance3D:pieces.push_front(instance)
		if pieces.is_empty():
			instance.free();push_error("Missing native mesh "+path);quit(3);return
		var span:float=0.001
		for mesh:MeshInstance3D in pieces:
			span=maxf(span,mesh.mesh.get_aabb().get_longest_axis_size())
			for face in mesh.mesh.get_surface_count():
				var mat:=mesh.get_active_material(face) as StandardMaterial3D
				if mat==null or not mat.albedo_texture or (is_streamed and not mat.albedo_texture is StreamedTexture2D) or (not is_streamed and not mat.albedo_texture is CompressedTexture2D):
					instance.free();push_error("Unexpected material texture type "+path);quit(3);return
		instance.scale=Vector3.ONE*(1.7/span)
		instance.position=Vector3(float(i)*2.1-3.15,-.75,0)
		instance.rotation_degrees.y=18.
		views[0].add_child(instance)
	var key:=DirectionalLight3D.new()
	views[0].add_child(key)
	key.rotation_degrees=Vector3(-31,-35,0)
	key.light_energy=1.0
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#263849")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color.WHITE
	environment.ambient_light_energy=.65
	shared_world.environment=environment
	TextureStreaming.flush_completed.connect(_on_flush)
	await _phase("both_far",FAR,FAR,3.0)
	await _phase("mixed_before_flush",NEAR,FAR,4.0)
	var flushed:=true
	if is_streamed:flushed=await _flush("mixed_flush")
	await _phase("mixed_settled",NEAR,FAR,3.0)
	await _phase("mixed_swapped",FAR,NEAR,4.0)
	if is_streamed:flushed=(await _flush("swap_flush")) and flushed
	await _phase("swapped_settled",FAR,NEAR,3.0)
	await _phase("both_far_return",FAR,FAR,4.0)
	var report={"branch":"streamed" if is_streamed else "standard","adapter":RenderingServer.get_video_adapter_name(),"adapter_type":RenderingServer.get_video_adapter_type(),"api":RenderingServer.get_video_adapter_api_version(),"method":method,"driver":RenderingServer.get_current_rendering_driver_name(),"budget_override_mb":budget,"kit_cohort":SOURCES,"view_size":[VIEW_SIZE.x,VIEW_SIZE.y],"flushes_completed":flushed,"frames":row,"captures":captures}
	var file:=FileAccess.open(out_dir.path_join("report.json"),FileAccess.WRITE)
	if file==null:push_error("Report write unavailable");quit(4);return
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("Device reports exported under ",ProjectSettings.globalize_path(out_dir))
	quit(0 if flushed else 5)
