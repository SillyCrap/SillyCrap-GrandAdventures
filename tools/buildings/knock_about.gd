extends SceneTree
## Pictures of a building being knocked about: somebody lands on the roof, the windows get it, the snow comes off.
##   xvfb-run -a godot --path . --script res://tools/buildings/knock_about.gd -- style=shop seed=4 out=/tmp/knock
## Saves out_0.png (before), then one every [every] seconds; wait=200 adds four more as it snows for that long. do=roof,windows      heavy=1      eye=x,y,z,tox,toy,toz
var opt := {"style": "house", "seed": "4", "out": "/tmp/knock", "do": "roof,windows", "heavy": "1", "fast": "9", "every": "0.4", "shots": "5", "wait": "0", "order": "{}", "eye": "", "size": "1000x700"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opt[kv[0]] = kv[1]
	create_timer(110.0).timeout.connect(quit.bind(1))
	_go.call_deferred()


func _go() -> void:
	var maker = load("res://scripts/buildings/building_maker.gd"); var px: PackedStringArray = opt.size.split("x")
	var view := SubViewport.new(); view.size = Vector2i(int(px[0]), int(px[1])); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_4X; view.own_world_3d = true; root.add_child(view)
	var world := Node3D.new(); view.add_child(world)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("a9c2d8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8bcd6"); e.ambient_light_energy = 0.42; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.0; env.environment = e; world.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -50, 0); sun.light_color = Color("ffe3bf"); sun.light_energy = 0.55; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60.0; world.add_child(sun)
	var ground := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); ground.add_child(cs); var gm := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); gm.mesh = pm; var mat := StandardMaterial3D.new(); mat.albedo_color = Color("b9c4d2"); gm.material_override = mat; ground.add_child(gm); world.add_child(ground)
	var order: Dictionary = JSON.parse_string(opt.order); order.merge({"style": opt.style, "seed": int(opt.seed)}); var n: Node3D = maker.make(order); world.add_child(n)
	var size: Vector3 = n.get_meta("size"); var cam := Camera3D.new(); cam.fov = 40.0; world.add_child(cam); cam.position = Vector3(size.x * 0.42, size.y * 0.95, size.z * 0.5 + 11.0); cam.look_at(Vector3(0, size.y * 0.42, 0))
	if opt.eye != "":
		var q: PackedFloat64Array = opt.eye.split_floats(","); cam.position = Vector3(q[0], q[1], q[2]); cam.look_at(Vector3(q[3], q[4], q[5]))
	for i in 8: await physics_frame
	await _shot(view, 0)
	var body = n.get_node("Body"); var did: PackedStringArray = opt.do.split(",")
	print("loose: ", body.loose.size(), " of ", ", ".join(_count(body.loose)))
	if did.has("roof"):
		var best := {}
		for q in body.loose:                                    # the deepest patch at the front
			if q.kind == "snow" and q.row == 1 and q.down.z > 0.4 and (best.is_empty() or q.deep > best.deep): best = q
		if not best.is_empty(): body.landed(n.to_global(best.at), float(opt.fast), float(opt.heavy))
	if did.has("windows"):
		var k := 0
		for q in body.loose:
			if q.kind == "glass" and q.out.z > 0.8:
				var at: Vector3 = n.to_global(q.box.get_center()) - Vector3.UP * 0.5
				if k % 2 == 0: body.smash_at(false, at, Vector3.BACK)
				else: body.smash_at(true, at, Vector3.BACK)
				k += 1
	if did.has("panes"):                                        # side by side: left alone, tapped, tapped twice, smashed, and again. The camera goes to them
		var row := []
		for q in body.loose:
			if q.kind == "glass" and q.out.z > 0.8 and (row.is_empty() or absf(q.box.position.y - row[0].box.position.y) < 0.2 and absf(q.box.position.z - row[0].box.position.z) < 0.5): row.append(q)
		row.sort_custom(func(a, b): return a.box.position.x < b.box.position.x)
		var mid := Vector3.ZERO
		for i in row.size():
			var q: Dictionary = row[i]; mid += q.box.get_center() / row.size(); var at: Vector3 = n.to_global(q.box.position + q.box.size * Vector3([0.5, 0.3, 0.6, 0.55][i % 4], [0.5, 0.45, 0.6, 0.4][i % 4], 1.0))
			for k in [0, 1, 2, 1][i % 4]: body.smash_at(i % 4 == 3, at, Vector3.BACK)
		print("panes ", row.size())
		if opt.eye == "" and not row.is_empty():
			var wide: float = row[-1].box.end.x - row[0].box.position.x; cam.position = mid + Vector3(wide * 0.10, 0.1, maxf(2.6, wide * 0.80)); cam.look_at(mid)
	for s in range(1, int(opt.shots) + 1):
		var till := Time.get_ticks_msec() + 60000; var t := 0.0
		while t < float(opt.every) and Time.get_ticks_msec() < till:
			await physics_frame
			t += 1.0 / 60.0
		await _shot(view, s)
	if float(opt.wait) > 0.0:                                   # (then this many seconds of snow, all at once, a picture every quarter of it)
		for k in 4:
			for i in int(float(opt.wait) / 4.0 / 0.2): body._settle(0.2)
			body._changed = true; body.set_process(true)
			for i in 3: await process_frame
			await _shot(view, int(opt.shots) + 1 + k)
	print("broken %d, slid %d, bits %d" % [body.broken, body.slides, Bits.of(n).bits.size()])
	quit()


func _count(loose: Array) -> Array:
	var c := {}
	for q in loose: c[q.kind] = c.get(q.kind, 0) + 1
	return c.keys().map(func(k): return "%d %s" % [c[k], k])


func _shot(view: SubViewport, k: int) -> void:
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("%s_%d.png" % [opt.out, k])
