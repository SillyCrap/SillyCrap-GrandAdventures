extends SceneTree
## Five real Pet instances. Test live quality switches, seat tints, the
## original attachment UVs and texture lifetime without requiring a GPU.
var passed := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error(label)


func inspect(model: Node3D, key: String, tint: Color, tier: int, shared: Dictionary) -> void:
	var registered := 0
	var neck := false
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not node.skin or not node.mesh:
			continue
		for slot in node.mesh.get_surface_count():
			var original := node.mesh.surface_get_material(slot) as BaseMaterial3D
			var active := node.get_active_material(slot) as BaseMaterial3D
			if not original or not active:
				continue
			if slot == 0 and node.mesh.surface_get_array_len(0) > 10000:
				var standard := "res://assets/models/%s_%s_0_character_normal.png" % [key, key]
				var fine := "res://assets/textures/quality/%s_directional_coat_normal.png" % key
				check(active.has_meta(&"texture_detail_channels"), key + " body registered")
				check(active != original and active.next_pass == original.next_pass, key + " no extra draw pass")
				check(original.normal_texture.resource_path == standard, key + " shared source unchanged")
				check(active.normal_texture.resource_path == (fine if tier == 2 else standard), key + " active map at tier %d" % tier)
				check(active.normal_texture.get_size() == Vector2(512, 512), key + " normal atlas dimensions")
				check(active.albedo_texture == original.albedo_texture and active.albedo_texture.get_size() == Vector2(2048, 2048), key + " native colour atlas")
				check(active.albedo_color.is_equal_approx(original.albedo_color * tint), key + " independent actor tint")
				check(is_equal_approx(node.lod_bias, .85 if key == "stiffles" else .19), key + " authored LOD")
				if shared.has(key):
					check(shared[key].normal_texture == active.normal_texture and shared[key] != active, key + " seats share texture only")
				shared[key] = active
				registered += 1
			else:
				check(not active.has_meta(&"texture_detail_channels") and active.normal_texture == original.normal_texture,
					"%s %s[%d] kept its normal" % [key, node.name, slot])
				if original.resource_name == "Larry neck fur repair":
					neck = true
					check(active.normal_texture.resource_path.ends_with("Larry repaired neck fur normal.png")
						and is_equal_approx(active.normal_scale, .17), "repaired neck UVs and authored strength")
	check(registered == 1 and neck == (key == "larry"), key + " one body and correct repair")


func run() -> void:
	var actors: Array[Node3D] = []
	var keys := ["Stiffles", "Larry", "Stiffles", "Larry", "Larry"]
	var tints := [Color.WHITE, Color.WHITE, Color(.85, 1, .8), Color(.7, .9, 1), Color(1, .76, .74)]
	var pet := load("res://scripts/pet.gd") as Script
	var graphics = load("res://scripts/game_graphics.gd")
	graphics.apply_texture_detail(0)
	var tracked: int = graphics._detail_materials.size()
	for seat in keys.size():
		var definition := Characters.named(keys[seat]).duplicate()
		definition.tint = tints[seat]
		var actor = pet.new()
		actor.setup(definition, "p%d_" % (seat + 1))
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(actor)
		actors.append(actor)
	check(graphics._detail_materials.size() == tracked + actors.size(), "one tracked coat per hero")
	for tier in [0, 1, 2, 0, 2]:
		graphics.apply_texture_detail(tier)
		var shared := {}
		for seat in actors.size():
			inspect(actors[seat].model, keys[seat].to_lower(), tints[seat], tier, shared)
		shared.clear()
	for actor in actors:
		actor.free()
	actors.clear()
	await process_frame
	graphics.apply_texture_detail(0)
	check(graphics._detail_materials.size() == tracked, "no coat registrations after leaving")
	print("HERO COATS QA • ", passed, " passed / ", failed, " failed")
	quit(1 if failed else 0)
