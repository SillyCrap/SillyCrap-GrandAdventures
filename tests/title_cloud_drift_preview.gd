extends SceneTree
## Fixed-view validation of the title sky; no camera orbit to fake motion.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var file := OS.get_environment("SKY_DRIFT_DIR")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(480,270)
	var dome := WorldEnvironment.new()
	dome.environment=Environment.new()
	dome.environment.background_mode=Environment.BG_SKY
	dome.environment.sky=Sky.new()
	dome.environment.sky.radiance_size=Sky.RADIANCE_SIZE_64
	var sky := ShaderMaterial.new()
	sky.shader=load("res://shaders/title_alpine_sky.gdshader")
	sky.set_shader_parameter("far_photo",load("res://assets/scenery/west_alpine_parallax/MountDeborah.webp"))
	sky.set_shader_parameter("near_photo",load("res://assets/scenery/glacier_parallax/FarTitlis.webp"))
	dome.environment.sky.sky_material=sky
	root.add_child(dome)
	var cam := Camera3D.new()
	cam.fov=40.0
	root.add_child(cam)
	cam.look_at(Vector3(0,.02,-1))
	cam.current=true
	for frame in 98:
		await process_frame
		if frame not in [4,46,96]:
			continue
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(file.path_join("sky-%03d.png" % frame))==OK)
	quit()
