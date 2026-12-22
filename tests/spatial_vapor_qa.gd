extends SceneTree
## Native-render visual acceptance, not a headless shader test.
const SOURCE := preload("res://scripts/props/smoke.gd")

func _initialize() -> void:
	call_deferred(&"run")

func run() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(.09,.10,.12)
	root.add_child(world)
	var emitter := SOURCE.new().build(Vector3.ZERO, "chimney")
	root.add_child(emitter)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(2.0, 2.4, 7.5),Vector3(0,1.4,0))
	var screen := MeshInstance3D.new()
	screen.mesh = BoxMesh.new()
	screen.scale = Vector3(4,4,.12)
	screen.position = Vector3(.5,1.6,2.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(.1,.25,.4)
	screen.material_override = material
	root.add_child(screen)
	for projection in [Camera3D.PROJECTION_PERSPECTIVE,Camera3D.PROJECTION_ORTHOGONAL]:
		cam.projection = projection
		cam.size = 5.0
		screen.hide()
		emitter.hide()
		var empty := await _frame()
		emitter.show()
		var smoke := await _frame()
		assert(_changes(empty,smoke)>100,"No spatial plume rendered")
		screen.show()
		emitter.hide()
		var empty_wall := await _frame()
		emitter.show()
		var smoke_wall := await _frame()
		assert(_changes(empty_wall,smoke_wall,Rect2i(Vector2i(smoke_wall.get_size()/2)-Vector2i(20,20),Vector2i(40,40)))==0,
			"Smoke leaked through opaque wall in projection %d"%projection)
	screen.hide()
	var incense := SOURCE.new().build(Vector3(-2.0,.3,0), "incense")
	root.add_child(incense)
	assert(incense.mesh == null and incense.plume != null and not incense.emitting)      # (what it does: smoke_qa.gd)
	var site = load("res://scripts/props/campfire.gd").new()
	site.use_summit_wisp = true
	root.add_child(site.build(Vector3(2,0,0)))
	var roll := (site.brazier as Node3D).get_node("RolledHornyWeed")
	var imported := roll.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var cold := imported.material_override as ShaderMaterial
	assert(cold != null and float(cold.get_shader_parameter("honey_ignited"))==0.0,"Unlit station already glowing")
	site.light_up()
	assert(site.lit and site.brazier._vapor.visible and site.brazier._vapor.mesh is BoxMesh)
	assert(site.brazier.find_children("*","CollisionShape3D",true,false).is_empty(),"Cosmetic brazier added collision")
	var slate := (site.brazier as Node3D).get_node("GroundSetSlatePlinth") as MeshInstance3D
	var bounds := slate.mesh.get_aabb()
	assert(bounds.position.y<-.10 and bounds.size.x<1.0 and bounds.size.z<.77,
		"The seated slate should fit the old footprint and extend into the ground")
	var finish := imported.material_override as ShaderMaterial
	assert(finish != null and finish.get_shader_parameter("original_albedo") is Texture2D,
		"Horny Weed should preserve its authored texture under the checkpoint finish")
	assert(float(finish.get_shader_parameter("honey_ignited"))==1.0,"Lit honey lost its glow")
	assert(float(cold.get_shader_parameter("honey_ignited"))==0.0,"Igniting one brazier must not light other rolls")
	var volume_m := site.brazier._vapor.material_override as ShaderMaterial
	assert(volume_m.get_shader_parameter("checkpoint_steam"), "Checkpoint should use round steam puffs")
	assert(not site.brazier.has_node("HoneySmokeWhips"))
	var glints := (site.brazier as Node3D).get_node("SteamGlints") as MultiMeshInstance3D
	assert(glints.visible and glints.multimesh.instance_count == 5)
	var glint_light := (site.brazier as Node3D).get_node("SteamGlintLight") as OmniLight3D
	var glint_fill := site.brazier.get_node("SteamGlintFill") as OmniLight3D
	assert(not glint_light.visible and not glint_light.shadow_enabled and not glint_fill.shadow_enabled)
	site.brazier._spark_light_near = true
	var saw_real_light := false
	var saw_glint := false
	for _i in 23:
		site.brazier._follow_wind(Vector3.ZERO,.033333)
		if glint_light.visible and glint_light.light_energy > .05:
			saw_real_light = true
			var index: int = site.brazier._spark_light_index
			assert(glint_light.position.is_equal_approx(glints.position + glints.multimesh.get_instance_transform(index).origin))
		for i in glints.multimesh.instance_count:
			saw_glint = saw_glint or glints.multimesh.get_instance_transform(i).basis.x.length() > .026
	assert(saw_glint and saw_real_light, "The bright glint should briefly cast a real point light")
	site.brazier._spark_light_near = false
	site.brazier._update_spark_light()
	assert(not glint_light.visible and not glint_fill.visible and is_zero_approx(glint_light.light_energy), "No spark light when all cameras are far away")
	site.brazier._spark_light_near = true
	var calm := (volume_m.get_shader_parameter("steam_puffs") as PackedVector4Array).duplicate()
	var w0 := (volume_m.get_shader_parameter("steam_weights") as PackedFloat32Array).duplicate()
	assert(w0[1] > .5 and calm[1].w > .10)
	for _i in 10:
		site.brazier._follow_wind(Vector3(3.5,0,0),.033333)
	var caught: PackedVector4Array = volume_m.get_shader_parameter("steam_puffs")
	var w1: PackedFloat32Array = volume_m.get_shader_parameter("steam_weights")
	assert(caught[1].x > calm[1].x + .38 and w1[1]<w0[1] * .65, "Wind must carry and disperse existing steam")
	for _i in 27:
		site.brazier._follow_wind(Vector3(3.5,0,0),.033333)
	for w: float in volume_m.get_shader_parameter("steam_weights"):
		assert(w < .06, "A sustained strong gust must clear the plume")
	for _i in 38:
		site.brazier._follow_wind(Vector3.ZERO,.033333)
	var recovered: PackedFloat32Array = volume_m.get_shader_parameter("steam_weights")
	assert(recovered.has(0.0) and recovered.count(0.0) < 4, "Steam should build again in calm air")
	site.brazier.set_ignited(false)
	assert(not glint_light.visible and not glints.visible and not site.brazier._vapor.visible and not site.brazier.is_processing(),
		"Unlit checkpoint must not draw or update smoke")
	site.brazier.set_ignited(true)
	var exhale := SOURCE.new().build(Vector3(0.0,1.0,0.0), "exhale")
	root.add_child(exhale)
	var breath: Node3D = exhale.plume
	for _i in 20: await physics_frame
	assert(breath._alive > 3, "A breath should show")
	for _i in 200: await physics_frame
	assert(not is_instance_valid(exhale),"Mouth vapor did not clean up")
	var route := OS.get_environment("SPATIAL_VAPOR_PROOF")
	if not route.is_empty():
		cam.look_at_from_position(Vector3(-.3, 2.4, 7.5),Vector3(0,1.6,0))
		cam.size = 5.
		for i in 150:
			var t := float(i) / 149.0
			cam.look_at_from_position(Vector3(5.0*sin(t*1.15-.42), 2.6, 7.4*cos(t*1.15-.42)),Vector3(0,1.6,0))
			var pic := await _frame(1)
			pic.save_png(route + "/world-%03d.png" % i)
	print("SPATIAL VAPOR PASS: perspective and orthographic visibility, opaque depth clipping, incense and Summit brazier without sprite smoke or extra collision")
	quit()

func _frame(ticks: int = 3) -> Image:
	for i in ticks:
		await process_frame
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _changes(left: Image, right: Image, region := Rect2i()) -> int:
	var rect := region if region.has_area() else Rect2i(Vector2i.ZERO,left.get_size())
	var count := 0
	for y in range(rect.position.y,rect.end.y,2):
		for x in range(rect.position.x,rect.end.x,2):
			var a := left.get_pixel(x,y)
			var b := right.get_pixel(x,y)
			if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.025:
				count += 1
	return count
