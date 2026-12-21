extends SceneTree
## Assembled-world validation: same lawn, same walkable height, no water trigger.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1)
	for i in 12:
		await physics_frame
	var pond: Node3D = game.level.town_ext.pond
	assert(is_instance_valid(pond) and pond.name == "Pond")
	assert(pond.global_position.is_equal_approx(Vector3(6.0, 0.0, 50.5)))
	assert(pond.get_child_count() == 1 and pond.get_child(0) is MeshInstance3D)
	var finish: ShaderMaterial=pond.get_child(0).material_override
	assert(finish.shader.resource_path == "res://shaders/lantern_pond_ice.gdshader")
	assert(finish.get_shader_parameter("half_extent") == Vector2(2.1,2.8))
	var aabb: AABB=pond.get_child(0).mesh.get_aabb()
	assert(aabb.size.x > 4.08 and aabb.size.x < 4.65 and aabb.size.y < 0.18)
	assert(aabb.size.z > 5.40 and aabb.size.z < 6.25)
	for direction in [Vector3.ZERO, Vector3.LEFT*1.65, Vector3.FORWARD*1.90]:
		var at:=pond.global_position+Vector3(direction)
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*.5,1)
		var hit := pond.get_world_3d().direct_space_state.intersect_ray(ray)
		assert(not hit.is_empty() and not pond.is_ancestor_of(hit.collider))
		assert(absf(hit.position.y-pond.global_position.y) < .22)
	var water: Node=game.level.get_node("WorldWaterContact")
	assert(not water._surfaces.has(pond.get_child(0)))
	assert(water._water(pond.global_position,-.12,.30).is_empty())
	var initial_count: int=water.contact_count
	for seat in [1,2]:
		var hero=game.player(seat).pet
		var towards:=Vector3.BACK
		hero.global_position=pond.global_position-1.78*towards+Vector3.UP*.10
		hero.velocity=Vector3.ZERO
		hero.facing=towards
		hero.forced={"move":Vector3.ZERO}
		for i in 12: await physics_frame
		hero.forced={"move":towards}
		var reached:=false
		for i in 105:
			await physics_frame
			if (hero.global_position-pond.global_position).dot(towards)>1.56:
				reached=true
				break
		hero.forced={"move":Vector3.ZERO}
		print("POND CROSSING ",hero.char_name," ",hero.global_position," on_floor=",hero.is_on_floor())
		assert(reached and hero.is_on_floor())
		hero.global_position=Vector3(float(seat)*2.0,.20,5.0)
		hero.velocity=Vector3.ZERO
	assert(water.contact_count==initial_count)
	print("LANTERN POND PASS: authored position, thin closed ice, original ground collider, no open-water surface")
	game.queue_free()
	await process_frame
	quit()
