extends SceneTree
## Opt-in diagnostic only. Never pretends that stock FSR2 is FSR4.
## Does not load or distribute external DLLs itself, alter saves, or change game settings.
const REQUIRED_SINGLETON := &"FidelityFXManager"
const REQUIRED_ENUM := &"SCALING_3D_MODE_FSR3"
var report := {}
var views: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var shapes: Array[MeshInstance3D] = []
func _initialize() -> void:
	call_deferred("_run")

func _end(code: int, reason: String) -> void:
	report["reason"] = reason
	report["exit"] = code
	print(JSON.stringify(report))
	quit(code)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	report["engine"] = Engine.get_version_info()
	report["os"] = OS.get_name()
	report["renderer"] = RenderingServer.get_current_rendering_method()
	report["driver"] = RenderingServer.get_current_rendering_driver_name()
	var singleton_available := Engine.has_singleton(REQUIRED_SINGLETON)
	var enum_available := ClassDB.class_has_integer_constant(&"Viewport", REQUIRED_ENUM)
	report["native_manager"] = singleton_available
	report["native_enum"] = enum_available
	report["provider_supported"] = false
	report["dispatch_proven"] = false
	if "--stock-check" in args:
		_end(0 if not singleton_available and not enum_available else 1, "Stock engine has no FSR 4 provider; no scaling setting changed.")
		return
	if not "--expect-fsr4" in args:
		_end(2, "Specify --stock-check or --expect-fsr4; no vendor mode automatically activated.")
		return
	if DisplayServer.get_name() == "headless" or OS.get_name() != "Windows" or report.renderer != "forward_plus" or report.driver != "vulkan":
		_end(3, "Real Windows Forward+ Vulkan GPU required for this candidate.")
		return
	if not singleton_available or not enum_available:
		_end(4, "No native SDK bridge. Keep current FSR2 or native scaling.")
		return
	var manager := Engine.get_singleton(REQUIRED_SINGLETON)
	if not manager.has_method("is_fsr3_supported") or not manager.has_method("get_sdk_version"):
		_end(5, "Native bridge lacks the actual provider capability query.")
		return
	if not bool(manager.call("is_fsr3_supported")):
		_end(6, "Vendor signed SDK/provider unavailable; keep current scaling.")
		return
	var provider := str(manager.call("get_sdk_version"))
	report["provider_version_query"] = provider
	if not provider.begins_with("FSR 4."):
		_end(7, "Observed provider is not version 4; do not advertise FSR4.")
		return
	report["provider_supported"] = true
	var mode := ClassDB.class_get_integer_constant(&"Viewport", REQUIRED_ENUM)
	report["mode"] = mode
	# Independent viewports mirror the game's split-seat use; no frame-gen or
	# swapchain interception. Explicitly opt in only after provider query.
	for i in 2:
		_make_view(i, mode)
	for f in 150:
		for i in views.size():
			shapes[i].rotation.y = f * 0.026 * (1 if i == 0 else -1)
			cameras[i].position.x = sin(f * 0.025 + i) * 0.7
			cameras[i].look_at(Vector3.ZERO)
		if f == 75:
			views[1].size = Vector2i(352,198) # independent context recreation
		if f == 100:
			cameras[0].position.z += 8.0 # hard camera cut, test valid output
		await process_frame
		await RenderingServer.frame_post_draw
	var results := []
	var failed := false
	for i in views.size():
		var vp := views[i]
		var img := vp.get_texture().get_image()
		var valid := img != null and not img.is_empty() and img.get_size() == vp.size and vp.scaling_3d_mode == mode
		var varied := false
		if valid:
			var base := img.get_pixel(0,0)
			for y in range(0,img.get_height(),8):
				for x in range(0,img.get_width(),8):
					if img.get_pixel(x,y).r > base.r + 0.04 or img.get_pixel(x,y).g > base.g + 0.04 or img.get_pixel(x,y).b > base.b + 0.04:
						varied = true
			img.save_png("user://fsr4_probe_seat_%d.png" % (i+1))
		results.append({"seat":i+1,"valid_texture":valid,"varied_pixels":varied,"render_scale":vp.scaling_3d_scale,
			"last_gpu_ms":RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())})
		failed = failed or not valid or not varied
	report["seats"] = results
	if failed:
		_end(8, "One or more independent viewports produced invalid output.")
	else:
		# The audited bridge's SDK query is provider availability, and it
		# substitutes a plain blit when dispatch fails. Render output alone
		# cannot certify an FSR4 dispatch. A native measured counter is an
		# explicit next gate, not an imaginary scripted API.
		_end(9, "Provider query and view outputs passed; native per-context SDK dispatch evidence still required.")

func _make_view(index: int, mode: int) -> void:
	var vp := SubViewport.new()
	vp.name = "VendorProbeSeat%d" % (index + 1)
	vp.size = Vector2i(320,180)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.scaling_3d_scale = 0.67
	root.add_child(vp)
	vp.scaling_3d_mode = mode
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3(0,0,4)
	cam.current = true
	cam.look_at(Vector3.ZERO)
	var light := DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees = Vector3(-35,-35,0)
	var ball := MeshInstance3D.new()
	ball.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9,0.32,0.15)
	ball.material_override = mat
	vp.add_child(ball)
	var display := TextureRect.new()
	display.position = Vector2(index * 400,40)
	display.size = Vector2(400,225)
	display.texture = vp.get_texture()
	root.add_child(display)
	views.append(vp)
	cameras.append(cam)
	shapes.append(ball)
