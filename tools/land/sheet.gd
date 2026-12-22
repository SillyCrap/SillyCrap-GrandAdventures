extends SceneTree
## Pictures of the land maker's work.
##   godot --path . --script res://tools/land/sheet.gd -- 'order={"form":"peaks","seed":5}' eye=0,60,150 look=0,10,0 out=/tmp/a.png size=900x560
##   more views of the same land: view=x,y,z,x,y,z (as often as you like: a_1.png ...); an eye height of "+3" is 3 m over the ground there
##   walk=x,z,x,z  footprints from there to there        file=res://my_order.gd  (a script with `static func order(): return {...}`)      sun=-35,40      time=evening      only=map (from straight above)

func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	var a := {}; var views := []
	for q in OS.get_cmdline_user_args():
		var k := q.get_slice("=", 0); var v := q.substr(k.length() + 1)
		if k == "view": views.append(v)
		else: a[k] = v
	var order: Dictionary = load(a.file).order() if a.has("file") else str_to_var(a.get("order", "{}")); var size := Vector2i(int(a.get("size", "900x560").get_slice("x", 0)), int(a.get("size", "900x560").get_slice("x", 1))); root.size = size
	if a.has("eye"): views.push_front(a.eye + "," + a.get("look", "0,0,0"))
	var world := Node3D.new(); root.add_child(world); var t := Time.get_ticks_msec(); var maker = load("res://scripts/land/land_maker.gd"); var land = maker.plan(order); var t1 := Time.get_ticks_msec(); var made: Node3D = land.build(); var t2 := Time.get_ticks_msec(); world.add_child(made)
	var tris := 0
	for m in made.find_children("*", "MeshInstance3D", true, false):
		if m.visibility_range_begin == 0.0 and m.mesh is ArrayMesh:
			for s in m.mesh.get_surface_count(): tris += maxi(m.mesh.surface_get_array_index_len(s), 0 if m.mesh.surface_get_array_index_len(s) else m.mesh.surface_get_array_len(s)) / 3
	print("LAND planned in %d ms, built in %d ms, %d triangles close up; rivers %d, roads %d, bridges %d, mouths %d" % [t1 - t, t2 - t1, tris, land.rivers.size(), land.roads.size(), land.bridges.size(), land.mouths.size()])
	var env := WorldEnvironment.new(); env.environment = Environment.new(); var e := env.environment; var night: bool = a.get("time", "") == "night"
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("10182c") if night else Color("b4cbde"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("5a6a9a") if night else Color("aebfd6"); e.ambient_light_energy = 0.5 if night else 0.55
	var sky := ProceduralSkyMaterial.new(); sky.sky_top_color = e.background_color.darkened(0.25); sky.sky_horizon_color = e.background_color; sky.ground_horizon_color = e.background_color; sky.ground_bottom_color = e.background_color.darkened(0.4); e.sky = Sky.new(); e.sky.sky_material = sky; e.background_mode = Environment.BG_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY      # (water needs a sky to mirror)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.0; e.fog_enabled = true; e.fog_light_color = e.background_color; e.fog_density = 0.0011; world.add_child(env)
	var sun := DirectionalLight3D.new(); var way: String = a.get("sun", "-36,-48"); sun.rotation_degrees = Vector3(float(way.get_slice(",", 0)), float(way.get_slice(",", 1)), 0); sun.light_color = Color("8fa8e0") if night else Color("ffe3bf"); sun.light_energy = 0.25 if night else 0.75; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 220.0; world.add_child(sun)
	var cam := Camera3D.new(); cam.fov = float(a.get("fov", "55")); cam.far = 1500.0; world.add_child(cam); cam.make_current(); var n := 0
	if views.is_empty(): views = ["0,%s,%s,0,%s,0" % [float(order.get("high", 60.0)) * 1.25, order.get("size", Vector2(200, 200)).y * 0.72, float(order.get("high", 60.0)) * 0.25]]
	if a.has("walk"):                                                            # walk=x,z,x,z: somebody's been that way
		var q: PackedStringArray = a.walk.split(","); var from := Vector2(float(q[0]), float(q[1])); var to := Vector2(float(q[2]), float(q[3])); var go := (to - from).normalized(); var tread = load("res://scripts/land/tread.gd").one(); var foot := 1.0; var d := 0.0
		while d < from.distance_to(to): var p := from + go * d + go.orthogonal() * 0.2 * foot; tread.press(Vector3(from.x + go.x * d, 0, from.y + go.y * d), 0.30, 0.34, go); tread.press(Vector3(p.x, 0, p.y), 0.13, 1.0, go, 1.35); d += 0.5; foot = -foot
		tread.turn(0.01)
	for v in views:
		var q: PackedStringArray = v.split(","); var p := []
		for i in 6: p.append(land.height(float(q[i - i % 3]), float(q[i - i % 3 + 2])) + float(q[i].substr(1)) if q[i].begins_with("+") else float(q[i]))
		cam.position = Vector3(p[0], p[1], p[2]); cam.look_at(Vector3(p[3], p[4], p[5]))
		for l in get_nodes_in_group("land_lawn"): l.fill(cam.position)
		for k in 4 + int(a.get("wait", "0")): await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a.get("out", "/tmp/land.png") if n == 0 else a.get("out", "/tmp/land.png").replace(".png", "_%d.png" % n)); n += 1
	quit()
