extends SceneTree

const SOURCES=["footing_albedo.webp","wool_016_color.webp"]
const FRAMES=90
func _initialize()->void:
	call_deferred("_run")
func _sample(label:String)->void:
	var begin=Time.get_ticks_usec()
	for _i in FRAMES:
		await process_frame
		print("FRAME,",label,",",Engine.get_frames_per_second(),",",Performance.get_monitor(Performance.TIME_PROCESS),",",Performance.get_monitor(Performance.RENDER_STREAMING_TEXTURE_MEM_USED),",",TextureStreaming.get_memory_budget_bytes_used())
	print("WINDOW,",label,",",Time.get_ticks_usec()-begin)
func _run()->void:
	if not "--texture-streaming-pilot" in OS.get_cmdline_user_args():
		print("SKIP: explicit pilot flag required")
		quit(0)
		return
	var method=RenderingServer.get_current_rendering_method()
	if DisplayServer.get_name()=="headless" or method not in ["forward_plus","mobile"] or RenderingServer.get_current_rendering_driver_name()=="dummy":
		print("SKIP: actual graphical Forward+/Mobile renderer required; residency unavailable")
		quit(0)
		return
	var enabled:bool=ProjectSettings.get_setting("rendering/textures/streaming/enabled",false)
	var compare="streamed" if "--streamed" in OS.get_cmdline_user_args() else "standard"
	if compare=="streamed" and not enabled:
		push_error("Streamed comparison requires pre-launch enablement in disposable pilot only")
		quit(2)
		return
	print("RUN,",compare,",",method,",",RenderingServer.get_current_rendering_driver_name(),",",enabled)
	var world=Node3D.new()
	root.add_child(world)
	for i in SOURCES.size():
		var plane=MeshInstance3D.new()
		var quad=QuadMesh.new()
		quad.size=Vector2(2,2)
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture=load("res://"+compare+"/"+SOURCES[i])
		quad.material=mat
		plane.mesh=quad
		plane.position=Vector3(float(i)*2.03-1.015,0.,0.)
		world.add_child(plane)
	var camera=Camera3D.new()
	world.add_child(camera)
	camera.current=true
	camera.position=Vector3(0,0,14)
	await _sample("far")
	camera.position=Vector3(0,0,3.5)
	await _sample("near_pre_flush")
	if enabled and compare=="streamed":
		TextureStreaming.flush_texture_streaming()
		await _sample("near_post_flush")
	camera.position=Vector3(0,0,14)
	await _sample("far_return")
	quit(0)
