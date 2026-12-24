extends SceneTree
## Isolated rendered probe, not a performance benchmark. Run with the chosen
## real display/renderer and a temporary XDG_DATA_HOME. Native API/property
## checks are supplemented by framebuffer differences for bloom, FSR1 and FSR2.
var failures := 0
var passed := 0
var graphics: Script
var saves: Script

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, why: String) -> void:
	if ok:
		passed += 1
		print("PASS ", why)
	else:
		failures += 1
		push_error(why)

func wait_image() -> Image:
	for i in 5:
		await process_frame
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func image_change(a: Image, b: Image) -> int:
	var changed := 0
	if a == null or b == null or a.get_size() != b.get_size():
		return 0
	for y in range(0,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var c := a.get_pixel(x,y); var d := b.get_pixel(x,y)
			if absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b) > .015:
				changed += 1
	return changed

func box(at: Vector3, size_: Vector3, color: Color, light := 0.0) -> void:
	var mesh := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_
	mesh.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .6
	if light > 0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = light
	mesh.material_override = mat
	root.add_child(mesh)
	mesh.position = at

func run() -> void:
	graphics = load("res://scripts/game_graphics.gd")
	saves = load("res://scripts/save_game.gd")
	var r := RenderingServer.get_current_rendering_method()
	print("RENDERER ", r)
	if DisplayServer.get_name() == "headless":
		push_error("Use a graphical renderer for this probe")
		quit(2)
		return
	root.size = Vector2i(480,320)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#15243A")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = .8
	env.glow_intensity = 1.5
	env.glow_bloom = .35
	env.glow_hdr_threshold = .6
	world.environment = env
	root.add_child(world)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(4.2,3.6,5.4)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	box(Vector3(0,-.2,0),Vector3(8,.4,8), Color("#626D7B"))
	box(Vector3(-1.0,.6,0),Vector3(1.2,1.2,1.2), Color("#375D57"))
	box(Vector3(0,.5,-1.5),Vector3(2.2,1, .2), Color("#CE8844"))
	box(Vector3(.9,.7,1.0),Vector3(.4,1.4,.4),Color("#FFB02E"),5.0)
	saves.set_setting("bloom",0)
	graphics.environment_settings(env,0)
	var no_glow := await wait_image()
	saves.set_setting("bloom",1)
	graphics.environment_settings(env,0)
	var glow := await wait_image()
	var delta := image_change(no_glow,glow)
	expect(env.glow_enabled and delta > 30,"live bloom toggles real framebuffer, changed samples=%d" % delta)
	saves.set_setting("ambient_occlusion",1)
	saves.set_setting("indirect_light",1)
	saves.set_setting("debanding",1)
	saves.set_setting("anisotropy",4)
	saves.set_setting("mesh_detail",0)
	saves.set_setting("scaling_filter",0)
	graphics.environment_settings(env,1)
	graphics.viewport_settings(root, 75, 2)
	var bilinear := await wait_image()
	expect(env.ssao_enabled == graphics.supports_effect("ambient_occlusion",r) and env.ssil_enabled == graphics.supports_effect("indirect_light",r) and env.ssr_enabled == graphics.supports_effect("reflections",r),"real environment has only supported screen-space effects")
	expect(root.anisotropic_filtering_level == 4 and root.use_debanding == graphics.supports_effect("debanding",r) and is_zero_approx(root.mesh_lod_threshold),"real view texture/LOD/deband settings")
	saves.set_setting("scaling_filter",1)
	graphics.viewport_settings(root,75,2)
	var fsr := await wait_image()
	if graphics.supports_effect("scaling_filter",r):
		delta = image_change(bilinear,fsr)
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR and delta > 10,"FSR1 actual upscaling changes rendered pixels, samples=%d" % delta)
	else:
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR,"unsupported FSR preference safely uses bilinear")
	saves.set_setting("scaling_filter",2)
	graphics.viewport_settings(root,75,2,false,graphics.AA.MSAA_4X)
	await wait_image()
	var fsr2 := await wait_image()
	if graphics.supports_effect("scaling_filter",r):
		delta = image_change(bilinear,fsr2)
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and delta > 10 and root.msaa_3d == Viewport.MSAA_DISABLED and not root.use_taa, "FSR2 actual temporal upscaling with no redundant AA, changed samples=%d" % delta)
		graphics.viewport_settings(root,100,2,false,graphics.AA.TAA)
		await wait_image()
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and is_equal_approx(root.scaling_3d_scale,1.0) and not root.use_taa, "FSR2 native-resolution AA")
	else:
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "unsupported FSR2 preference safely uses bilinear")
	graphics.viewport_settings(root,150,2)
	await wait_image()
	expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR and is_equal_approx(root.scaling_3d_scale,1.5),"supersampling uses true 150% 3D scale, not FSR")
	print("GRAPHICS RENDERER EFFECTS ", passed, " passed / ", failures, " failed")
	quit(0 if failures==0 else 1)
