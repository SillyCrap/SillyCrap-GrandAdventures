extends SceneTree
const COVER := preload("res://scripts/startup_progress.gd")


var sample_pixels := false


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Startup graphics QA needs a renderer.")
		quit(1)
		return
	var scene := Node3D.new()
	root.add_child(scene)
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.position = Vector3(0, 3, -7)
	camera.look_at(Vector3(0, 1, 3))
	camera.make_current()
	var sample_mesh := MeshInstance3D.new()
	sample_mesh.mesh = SphereMesh.new()
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = "shader_type spatial; render_mode unshaded; void fragment(){ ALBEDO = vec3(0.8, 0.1, 0.2); }"
	sample_mesh.material_override = material
	sample_mesh.position = Vector3(0, 1, 3)
	scene.add_child(sample_mesh)
	var cover := COVER.new()
	scene.add_child(cover)
	var captions := ["Building the mountain…", "Preparing the players…", "Setting up towns and trails…",
		"Reading your adventure…", "Preparing nearby graphics…"]
	for i in range(COVER.PHASES):
		await cover.show_phase(i, captions[i])
		if cover.bar.value != i or cover.status.text != captions[i]:
			push_error("Startup stage did not advance.")
			quit(1)
			return
	var goat = cover._goat
	if goat._pieces.size() != 6 or goat._pieces["bell"].get_parent() != goat._pieces["head"]:
		push_error("The original six Stiffles layers were not assembled.")
		quit(1)
		return
	if goat.tilt_target(Vector3.ZERO) != 0 or goat.tilt_target(Vector3(0.3, 9.6, 0)) != 0 \
			or goat.pose(0.1, Vector3(-6, 6, 0), true) <= 0.0 \
			or goat.pose(0.3, Vector3(6, 6, 0), true) >= 0.0:
		push_error("Tilt did not lean both ways or ignore neutral input.")
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--capture"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("STARTUP_CAPTURE"))
	var inspect := func():
		var vp := cover.get_node_or_null("StartupGraphicsSample") as SubViewport
		if not vp:
			return
		var image := vp.get_texture().get_image()
		if image and not image.is_empty():
			var pixel := image.get_pixelv(image.get_size() / 2)
			sample_pixels = pixel.r > pixel.g + 0.15
	RenderingServer.frame_post_draw.connect(inspect)
	var drew := await cover.draw_material_sample(root, [material])
	RenderingServer.frame_post_draw.disconnect(inspect)
	await process_frame
	if not sample_pixels or not drew or cover.get_node_or_null("StartupGraphicsSample"):
		push_error("The sample did not draw exactly once and clean up.")
		quit(1)
		return
	await cover.show_phase(COVER.PHASES, "Ready")
	if cover.bar.value != cover.bar.max_value or root.get_camera_3d() != camera:
		push_error("Startup progress or main camera did not survive the warm-up.")
		quit(1)
		return
	print("PASS startup progress, sample draw/cleanup and root camera: ", RenderingServer.get_current_rendering_method())
	scene.queue_free()
	await process_frame
	quit()
