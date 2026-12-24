extends SceneTree
## The camera must never sit inside (or see through) the land. Stands the pet all over the mountain, turns the camera
## every way in every view, and looks for anything drawn between the pet and the lens.
##   godot --headless --path . --fixed-fps 60 --script tests/camera_clear_qa.gd
const SPOTS := 420
const LIMIT := 0.06                  # share of shots that may have something small across them (a rail, a post, an eave)
var main
var boxes := []                      # [mesh instance, world box]
var tri := {}

func _initialize() -> void:
	run.call_deferred()

func blockers(n: Node) -> void:
	if n is MeshInstance3D and n.mesh and n.is_visible_in_tree() and n.skin == null and n.transparency < 0.01 and n.visibility_range_begin < 15.0:      # (not what's only drawn from far off)
		var m: Material = n.material_override if n.material_override else n.get_active_material(0)
		var see: bool = m is StandardMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or m is ShaderMaterial and m.shader and ("ALPHA" in m.shader.code or "blend_" in m.shader.code)
		if not see:
			boxes.append([n, n.global_transform * n.get_aabb()])
	for c in n.get_children():
		blockers(c)

## The first drawn thing across the line, if any (its name).
func across(a: Vector3, b: Vector3, near: Array) -> Node:
	for it in near:
		if not it[1].intersects_segment(a, b):
			continue
		var n: MeshInstance3D = it[0]
		if not tri.has(n.mesh):
			tri[n.mesh] = n.mesh.generate_triangle_mesh()
		var inv := n.global_transform.affine_inverse()
		if tri[n.mesh] and not tri[n.mesh].intersect_segment(inv * a, inv * b).is_empty():
			return n
	return null

func run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.pause == null or not main.is_processing():
		await process_frame
	main.start(false)
	main.set_process(false)
	for n in main.folk.all:
		n.set_physics_process(false)
	var pet = main.players[0].pet
	pet.set_physics_process(false)
	var cam = main.players[0].cam
	cam.set_process(false)
	blockers(main.level); blockers(main.dressing)
	var spots := []
	var r := RandomNumberGenerator.new(); r.seed = 11
	var hm = load("res://scripts/high_mountain.gd").get_script_constant_map()
	for i in hm.TRAIL.size() - 1:                                    # along the high trail, and off to its sides
		for k in 6:
			var p: Vector3 = hm.TRAIL[i].lerp(hm.TRAIL[i + 1], r.randf())
			spots.append(Vector2(p.x + r.randf_range(-7, 7), p.y + r.randf_range(-7, 7)))
	var level_map: Dictionary = load("res://scripts/level.gd").get_script_constant_map()
	while spots.size() < SPOTS:                                      # and all over town, the climb, the ridge and the valley
		spots.append(Vector2(r.randf_range(-130, 110), r.randf_range(-180, 60)))
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var shots := 0; var inside := 0; var bad := {}; var size := {}; var worst := []; var under := 0
	for at: Vector2 in spots:
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 300, at.y), Vector3(at.x, -200, at.y))
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.normal.y < 0.75:
			continue
		pet.global_position = hit.position + Vector3.UP * 0.02
		var near := boxes.filter(func(it): return it[1].grow(9.0).has_point(hit.position))
		for view in 5:
			for turn in 4:
				cam.set_view(view)
				cam.snap()
				cam.yaw = turn * TAU / 4.0 + 0.3
				cam.pitch = [-0.5, -0.1, 0.2, -0.9][(turn + view) % 4]
				if cam.has_method("place_now"):
					cam.place_now()
				else:
					cam.global_position = cam._target_for_render() + Vector3.UP * cam.pivot_h
					cam._apply(); cam.arm.force_update_transform()
				var eye: Vector3 = cam.cam.global_position + cam.cam.global_basis.x * cam.cam.h_offset
				var chest: Vector3 = pet.global_position + Vector3.UP * clampf(pet.body_h * 0.55, 0.35, 1.1)
				shots += 1
				var land: float = main.level.drawn_ground_y(eye.x, eye.z)
				if eye.y < land - 0.02 and chest.y > main.level.drawn_ground_y(chest.x, chest.z):
					inside += 1
					printerr("CAMERA inside the land: pet %s view %d eye %s land %.2f" % [pet.global_position, view, eye, land])
				var what := across(chest, eye, near)
				if what:
					var k := String(what.name).rstrip("0123456789@") + " in " + String(main.level.get_path_to(what)).left(60)
					bad[k] = bad.get(k, 0) + 1
					if not size.has(k):
						size[k] = "%s  at %s" % [(what.global_transform * what.get_aabb()).size.round(), hit.position.round()]
					if what.material_override == load("res://scripts/terrain.gd").land_material():
						under += 1
						printerr("CAMERA land: pet %s  view %d  eye %s  ground drawn there %.2f, at the pet %.2f" % [pet.global_position, view, eye, main.level.drawn_ground_y(eye.x, eye.z), main.level.drawn_ground_y(hit.position.x, hit.position.z)])
	var total := 0
	for k in bad: total += bad[k]
	var ks := bad.keys(); ks.sort_custom(func(a, b): return bad[a] > bad[b])
	for k in ks.slice(0, 25):
		printerr("CAMERA %4d  %s  %s" % [bad[k], k, size[k]])
	printerr("CAMERA CLEAR: %d shots, %d inside the land, %d with some of it across them, %d with anything across them" % [shots, inside, under, total])
	quit(1 if inside > 0 or under > shots * 0.002 or total > shots * LIMIT else 0)
