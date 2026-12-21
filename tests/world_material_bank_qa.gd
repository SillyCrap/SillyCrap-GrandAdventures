extends SceneTree
## Exercises real shared surfaces without constructing the playable mountain.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var mats = load("res://scripts/mats.gd")
	var arch = load("res://scripts/architecture.gd")
	var decor = load("res://scripts/decor.gd")
	var snow := mats.world_powder_shell() as StandardMaterial3D
	assert(snow==mats.world_powder_shell() and snow.albedo_texture!=null and snow.normal_enabled and snow.roughness_texture!=null)
	assert(snow.albedo_texture.resource_path.ends_with("snow_02_color.webp"))
	var footing := mats.town_footing() as ShaderMaterial
	assert(footing.get_shader_parameter("has_normal_map") and footing.get_shader_parameter("masonry_surface"))
	assert(footing.get_shader_parameter("worn_footing"))
	var house := arch.house(4.0,3.2,1,"grey",false,false,false,0,false) as Node3D
	world.add_child(house)
	var footings := 0
	for node in house.find_children("*","MeshInstance3D",true,false):
		var m := node as MeshInstance3D
		if m.material_override==footing or m.mesh.surface_get_material(0)==footing:
			footings+=1
	assert(footings>=1 and house.find_children("*","CollisionShape3D",true,false).size()==1)
	decor.flags(world,Vector3(-3.,2.26,3.2),Vector3(3.,2.26,3.2))
	var flags := world.find_child("PrayerFlags",true,false) as MultiMeshInstance3D
	assert(flags!=null and flags.multimesh.instance_count==8)
	var woven := flags.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	for parameter in ["cloth_color","cloth_normal","cloth_roughness"]:
		assert((woven.get_shader_parameter(parameter) as Texture2D).resource_path.contains("wool_016"))
	decor.drift(world,Vector3(1.,0.,2.1),2.7,snow)
	var drift := world.get_child(world.get_child_count()-1) as MeshInstance3D
	assert((drift.material_override as StandardMaterial3D).albedo_texture==snow.albedo_texture)
	print("WORLD MATERIAL PASS: photographed snow on real drifts, fitted stone house footing, wool color, normals and roughness on gridded wind-woven flags")
	if DisplayServer.get_name()!="headless":
		var cam := Camera3D.new()
		world.add_child(cam)
		cam.fov=47.0
		cam.look_at_from_position(Vector3(4.8,2.15,7.3),Vector3(0,1.05,1.95))
		cam.make_current()
		var daylight := DirectionalLight3D.new()
		daylight.rotation_degrees=Vector3(-41,-28,0)
		daylight.light_color=Color("#fff0db")
		world.add_child(daylight)
		var ambient := WorldEnvironment.new()
		ambient.environment=Environment.new()
		ambient.environment.background_mode=Environment.BG_COLOR
		ambient.environment.background_color=Color("#7798b6")
		ambient.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		ambient.environment.ambient_light_color=Color("#cce3fc")
		ambient.environment.ambient_light_energy=.70
		world.add_child(ambient)
		var pad := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size=Vector3(14,.4,12)
		slab.material=snow
		pad.position.y=-.2
		pad.mesh=slab
		world.add_child(pad)
		root.size=Vector2i(960,540)
		for i in 6:await process_frame
		await RenderingServer.frame_post_draw
		var file := OS.get_environment("WORLD_MATERIAL_SHOT")
		if not file.is_empty():
			assert(root.get_texture().get_image().save_png(file)==OK)
	world.queue_free()
	await process_frame
	quit()
