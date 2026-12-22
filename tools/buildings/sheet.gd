extends SceneTree
## A picture of what the building maker makes, to look at before you use it. Needs a display (on a server: xvfb-run -a).
##
##   godot --path . --script res://tools/buildings/sheet.gd -- style=teahouse seeds=1-6 out=/tmp/teahouses.png
##   godot --path . --script res://tools/buildings/sheet.gd -- style=all out=/tmp/all.png
##   ... order='{"roof": "hip", "tiles": "gold", "pieces": {"door": "moon"}}'      the same choices for every one
##   ... street=60 lane=7      both sides of a street 7 m wide, with bridges and strings of lanterns across it
##   ... eye=0,1.7,20,0,3,0      stand at 0,1.7,20 and look at 0,3,0
##   ... street=60      a row of them, 60 m long, instead            size=1600x900   snow=0   night=1   turn=30 (from which side)   pitch=20 (from how high)   zoom=1   rows=24 (metres between rows)

var MAKER                       # (loaded once the game's own singletons are up)
var opt := {"style": "all", "seeds": "1-6", "out": "/tmp/buildings.png", "order": "{}", "size": "1600x900", "turn": "28", "snow": "", "street": "", "night": "0", "zoom": "1", "far": "0", "rows": "24", "pitch": "", "light": "1", "lane": "", "eye": ""}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	create_timer(240.0).timeout.connect(quit.bind(1))
	_go.call_deferred()


func _go() -> void:
	MAKER = load("res://scripts/buildings/building_maker.gd")
	var px: PackedStringArray = opt.size.split("x")
	var view := SubViewport.new(); view.size = Vector2i(int(px[0]), int(px[1])); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X; view.own_world_3d = true
	root.add_child(view)
	var world := Node3D.new(); view.add_child(world)
	var env := WorldEnvironment.new(); var e := Environment.new(); var night: bool = opt.night == "1"
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("10182c") if night else Color("b9cfe0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("5a6a9a") if night else Color("aebfd6"); e.ambient_light_energy = 0.5 if night else 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.0; e.tonemap_exposure = 1.0
	env.environment = e; world.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, -38, 0); sun.light_color = Color("8fa8e0") if night else Color("ffe3bf"); sun.light_energy = (0.25 if night else 0.7) * float(opt.light)
	sun.shadow_enabled = true; sun.directional_shadow_max_distance = 160.0; world.add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("8f9aa8") if opt.snow != "0" else Color("8d8a6c"); gm.roughness = 1.0; ground.material_override = gm; world.add_child(ground)
	var order: Dictionary = JSON.parse_string(opt.order) if opt.order != "{}" else {}
	if opt.snow != "":
		order["snow"] = float(opt.snow)
	var cam := Camera3D.new(); cam.fov = 32.0; world.add_child(cam)
	var made := []; var wide := 0.0; var tall := 0.0; var deep := 0.0; var rows := 1
	if opt.street != "":
		var styles: Variant = opt.style.split(",") if opt.style != "all" else {"shop": 3, "house": 2, "teahouse": 1, "workshop": 1}
		var far := float(opt.street)
		made = MAKER.street(world, PackedVector3Array([Vector3(-far * 0.5, 0, 0), Vector3(0, 0, -2), Vector3(far * 0.5, 0, 0)]), int(opt.seeds.split("-")[0]), styles, 0.5, order)
		if opt.lane != "":                              # both sides of the street, joined up overhead
			for n in made: n.free()
			made = MAKER.lane(world, PackedVector3Array([Vector3(-far * 0.5, 0, 0), Vector3(0, 0, -1.5), Vector3(far * 0.5, 0, 0)]), int(opt.seeds.split("-")[0]), styles, float(opt.lane), order)
			made = made.filter(func(n): return n.has_meta("triangles") and not n.is_queued_for_deletion())
			await process_frame
			made = world.get_children().filter(func(n): return n.has_meta("triangles"))
		wide = far; tall = 11.0; deep = 8.0
	else:
		var list := []
		var ab: PackedStringArray = opt.seeds.split("-")
		for style in (MAKER.STYLES.keys() if opt.style == "all" else Array(opt.style.split(","))):
			for s in range(int(ab[0]), (int(ab[-1]) if opt.style != "all" else int(ab[0])) + 1):
				list.append([style, s])
		rows = 1 if list.size() < 4 else (2 if list.size() < 11 else 3)
		var per := ceili(float(list.size()) / rows); var x := 0.0; var row := 0; var row_z := 0.0; var line := []
		for i in list.size():
			var o: Dictionary = order.duplicate(true); o.merge({"style": list[i][0], "seed": list[i][1]})
			var n: Node3D = MAKER.make(o); var z: Vector3 = n.get_meta("size")
			var g: Rect2 = MAKER.plot(n.get_meta("order"))
			n.position = Vector3(x + z.x * 0.5 + 1.4 - g.get_center().x, 0, -row * float(opt.rows)); x += z.x + 2.8; tall = maxf(tall, z.y); deep = maxf(deep, z.z)
			world.add_child(n); made.append(n); line.append(n)
			if (i + 1) % per == 0 or i == list.size() - 1:
				for q in line: q.position.x -= x * 0.5
				wide = maxf(wide, x); x = 0.0; row += 1; line = []
	for n: Node3D in made:
		var t: Vector2i = n.get_meta("triangles"); var p: Dictionary = n.get_meta("order")
		print("%-10s seed %-3d %d bays, %d storeys, %s roof: %d triangles near, %d far, %d draws" % [p.style, p.seed, p.bays, p.storeys, p.roof, t.x, t.y, n.get_node("Near").mesh.get_surface_count()])
		if opt.far == "1":                                     # what they look like from a long way off
			n.get_node("Near").visible = false; n.get_node("Far").visibility_range_begin = 0.0
		n.get_node("Near").visibility_range_end = 0.0; n.get_node("Far").visible = opt.far == "1"
	var aspect := float(view.size.x) / view.size.y; var half := tan(deg_to_rad(16.0))
	var away := maxf(wide * 0.5 / (half * aspect), (tall + (rows - 1) * 15.0) * 0.62 / half) * 1.04 / float(opt.zoom)
	var pitch := deg_to_rad(float(opt.pitch) if opt.pitch != "" else 12.0 if rows == 1 else 24.0); var turn := deg_to_rad(float(opt.turn)); var mid := Vector3(0, tall * (0.42 if rows == 1 else 0.3), -(rows - 1) * float(opt.rows) * 0.46)
	cam.position = mid + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * (away + deep * 0.5); cam.far = 900.0
	cam.look_at(mid)
	if opt.eye != "":                                     # eye=x,y,z,tox,toy,toz to stand somewhere yourself
		var q: PackedFloat64Array = opt.eye.split_floats(","); cam.position = Vector3(q[0], q[1], q[2]); cam.fov = 60.0; cam.look_at(Vector3(q[3], q[4], q[5]))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(opt.out)
	print("Saved ", opt.out)
	quit()
