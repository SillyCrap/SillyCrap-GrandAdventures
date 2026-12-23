extends SceneTree
## What a place costs to draw: triangles, draw calls and time a frame, from where a player would stand.
##   xvfb-run -a godot --rendering-method gl_compatibility --path . --script res://tools/how_heavy.gd -- file=order.gd street=1 lite=1 view=x,+1.6,z,x,+1.6,z view=...
## file= or order= is a land order (tools/land/sheet.gd), baked=res://assets/land/high_mountain.res is one out of a file, street=1 puts a street of buildings at 0,0 instead, lite=1 is what phones and handhelds get.
## what=1 says which things it goes on, before shadows (each shadow the sun casts draws them again).
## out=/tmp/a.png saves the pictures too. The time is only good for comparing: here it's drawn without a graphics card.

func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	var a := {"size": "1280x720", "order": "", "out": "", "lite": ""}; var views := []
	for q in OS.get_cmdline_user_args():
		var k := q.get_slice("=", 0); var v := q.substr(k.length() + 1)
		if k == "view": views.append(v)
		else: a[k] = v
	root.size = Vector2i(int(a.size.get_slice("x", 0)), int(a.size.get_slice("x", 1)))
	if a.lite != "": load("res://scripts/visual/how_fine.gd").lite = a.lite == "1"
	var world := Node3D.new(); root.add_child(world); load("res://tools/game_light.gd").on(world); load("res://scripts/game_graphics.gd").sun_settings(world.find_children("*", "DirectionalLight3D", true, false)[0], 1 if load("res://scripts/visual/how_fine.gd").lite else 2); var land = null; var t := Time.get_ticks_msec()
	if a.has("baked"): var baked: Resource = load(a.baked); land = baked.land(); world.add_child(baked.build())
	elif a.has("file") or a.order != "":
		land = load("res://scripts/land/land_maker.gd").plan(load(a.file).order() if a.has("file") else str_to_var(a.order)); world.add_child(land.build())
	if a.has("street"):
		load("res://scripts/buildings/building_maker.gd").lane(world, PackedVector3Array([Vector3(-26, 0, 0), Vector3(0, 0, -1.5), Vector3(26, 0, 0)]), 1, {"shop": 3, "house": 2, "teahouse": 1, "workshop": 1}, 8.0, {"place": "snowfield"})
	print("HEAVY built in %d ms" % (Time.get_ticks_msec() - t))
	var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 1500.0; world.add_child(cam); cam.make_current(); RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true); var sum := Vector3.ZERO; var n := 0
	for v in views:
		var q: PackedStringArray = v.split(","); var p := []
		for i in 6: p.append(land.height(float(q[i - i % 3]), float(q[i - i % 3 + 2])) + float(q[i].substr(1)) if q[i].begins_with("+") else float(q[i]))
		cam.position = Vector3(p[0], p[1], p[2]); cam.look_at(Vector3(p[3], p[4], p[5]))
		for l in get_nodes_in_group("land_lawn"): l.fill(cam.position)
		for k in 4: await process_frame
		var t0 := Time.get_ticks_usec(); for k in 3: await process_frame
		var got := Vector3(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), (Time.get_ticks_usec() - t0) / 3000.0); sum += got; n += 1
		print("HEAVY %-44s %8d triangles %6d draws %7.0f ms" % [v, got.x, got.y, got.z])
		if a.has("what"): _what(world, cam)
		if a.out != "": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a.out.replace(".png", "_%d.png" % (n - 1)))
	if n: print("HEAVY %-44s %8d triangles %6d draws %7.0f ms;  %d MB of pictures, %d MB of shapes" % ["on average", sum.x / n, sum.y / n, sum.z / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	quit()


## The heaviest things in sight.
func _what(world: Node3D, cam: Camera3D) -> void:
	var by := {}
	for m in world.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else null
		if mesh == null or not m.is_visible_in_tree(): continue
		var box: AABB = m.global_transform * m.get_aabb(); var d := box.get_center().distance_to(cam.position)
		if d < m.visibility_range_begin or (m.visibility_range_end > 0.0 and d >= m.visibility_range_end) or not _seen(cam, box): continue
		var n := 0
		for s in mesh.get_surface_count(): n += (mesh.surface_get_array_index_len(s) if mesh.surface_get_array_index_len(s) else mesh.surface_get_array_len(s)) / 3 if mesh is ArrayMesh else mesh.get_faces().size() / 3
		var name_: String = m.get_meta(&"kind") if m.has_meta(&"kind") else str(m.name).rstrip("0123456789"); if name_.begins_with("@"): name_ = m.get_class() + " in " + str(m.get_parent().name).rstrip("0123456789")
		name_ += " (far)" if m.visibility_range_begin > 0.0 else ""; var was: Vector3 = by.get(name_, Vector3.ZERO); n *= m.multimesh.instance_count if m is MultiMeshInstance3D else 1; var only: bool = m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		by[name_] = was + Vector3(0 if only else n, 0 if only else 1, 0.0 if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else n)
	var names := by.keys(); names.sort_custom(func(x, y): return by[x].x > by[y].x)
	for q in names.slice(0, 14): print("HEAVY      %-34s %8d triangles %5d draws, %8d in each shadow" % [q, by[q].x, by[q].y, by[q].z])


func _seen(cam: Camera3D, box: AABB) -> bool:
	for p in cam.get_frustum():
		if p.distance_to(box.get_support(-p.normal)) > 0.0: return false
	return true
