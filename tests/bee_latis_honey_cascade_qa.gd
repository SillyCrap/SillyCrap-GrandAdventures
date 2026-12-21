extends SceneTree

const HONEY := preload("res://scripts/bee_latis_honey_cascade.gd")
const ARRIVAL := "res://scripts/bee_latis_arrival.gd"
const MATERIAL := "res://shaders/bee_latis_honey_fluid.gdshader"
const CENTERS := [Vector2(-5.25,-34.7),Vector2(8.05,-35.75)]
const COLLISION_CATCH_Y := [-23.93,-24.02]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_rim_fit()
	var city := load(ARRIVAL).new() as Node3D
	city.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(city)
	var fluid := city.get_node("HoneyCascades") as MeshInstance3D
	assert((fluid.material_override as ShaderMaterial).shader.resource_path == MATERIAL)
	assert(fluid.get_child_count() == 0)
	var arrays := fluid.mesh.surface_get_arrays(0)
	var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var uv := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
	assert(vertices.size() == uv.size())
	var basin_vertices := 0
	var rounded_rows := [{},{}]
	var long_edge := [Vector2(INF,-INF),Vector2(INF,-INF)]
	var terminal := [0,0]
	var coiled := [0,0]
	var overflow_lips := [0,0]
	var overflow_faces := [0,0]
	var droplets := [0,0]
	var sheet_facets := [Vector2(INF,-INF),Vector2(INF,-INF)]
	var sheet_depth := [0.0,0.0]
	var uv2 := arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array
	assert(uv2.size() == uv.size())
	for i in vertices.size():
		if uv[i].y < 1.5:
			basin_vertices += 1
			var side := 0 if vertices[i].x < 0.0 else 1
			var candidate := vertices[i]
			if absf(candidate.y-COLLISION_CATCH_Y[side]) < 1.4 and Vector2(candidate.x,candidate.z).distance_to(CENTERS[side]) < 5.4:
				var row := roundi(uv[i].y/.060)
				rounded_rows[side][row] = rounded_rows[side].get(row,0)+1
				if row==7:
					var radius := ((Vector2(candidate.x,candidate.z)-Vector2(CENTERS[side]))/Vector2(3.408,3.117)).length()
					var span: Vector2 = long_edge[side]
					long_edge[side] = Vector2(minf(radius,span.x),maxf(radius,span.y))
			continue
		var p := vertices[i]
		if uv[i].y >= 13.0:
			continue
		if uv[i].y >= 7.0:
			var side := 0 if p.x < 0.0 else 1
			var radius := Vector2(p.x,p.z).distance_to(CENTERS[side])
			if uv[i].y >= 11.0:
				if p.y < COLLISION_CATCH_Y[side]-.45:
					var span: Vector2 = sheet_facets[side]
					sheet_facets[side] = Vector2(minf(span.x,p.x),maxf(span.y,p.x))
					sheet_depth[side] = maxf(sheet_depth[side],COLLISION_CATCH_Y[side]-p.y)
			elif uv[i].y >= 9.0 and p.y < COLLISION_CATCH_Y[side]-4.0:
				droplets[side] += 1
			elif absf(p.y-COLLISION_CATCH_Y[side]) < .15 and radius > 2.35:
				overflow_lips[side] += 1
			elif p.y < COLLISION_CATCH_Y[side]-2.0 and uv[i].y < 8.1:
				overflow_faces[side] += 1
			continue
		if uv[i].y > 5.09:
			for k in CENTERS.size():
				if Vector2(p.x,p.z).distance_to(CENTERS[k]) < 1.55 and p.y > COLLISION_CATCH_Y[k]:
					coiled[k] += 1
		if absf(uv[i].y-3.0) > .00001:
			continue
		for k in CENTERS.size():
			if Vector2(p.x,p.z).distance_to(CENTERS[k]) < .9 and absf(p.y-COLLISION_CATCH_Y[k]) < .025:
				terminal[k] += 1
	for k in CENTERS.size():
		assert(long_edge[k].y-long_edge[k].x > .28, "The pool must have an uneven outline")
		for row in range(4,12):
			assert(rounded_rows[k].get(row,0) >= 72)
		assert(sheet_facets[k].y-sheet_facets[k].x > 3.8 and sheet_depth[k] > 2.1)
		assert(overflow_lips[k] > 40 and overflow_faces[k] > 120 and droplets[k] > 40)
	print("HONEY ROCK WASH PASS: ", sheet_facets, " lateral coverage; depths ", sheet_depth)
	print("HONEY OVERFLOW GEOMETRY PASS: ", overflow_lips, " lip, ", overflow_faces,
		" rock face, ", droplets, " drip vertices")
	assert(coiled[0] >= 180 and coiled[1] >= 180)
	assert(basin_vertices >= 120 and terminal[0] >= 24 and terminal[1] >= 24)
	print("HONEY CASCADE GEOMETRY PASS: ",vertices.size()," visual vertices; ",basin_vertices," catch/feed pool vertices; both drops meet caps (",terminal,"); raised syrup coils (",coiled,")")
	if OS.get_cmdline_user_args().size() > 0 and DisplayServer.get_name() != "headless":
		await native(OS.get_cmdline_user_args()[0], fluid)
	quit()

func check_rim_fit() -> void:
	var crown := PackedVector3Array()
	for i in 13:
		var a := .31 + TAU*float(i)/13.0
		crown.append(Vector3(cos(a)*(3.8+.36*sin(i)),.30*sin(i*1.7),sin(a)*3.4))
	for i in 13:
		var a := .31 + TAU*(float(i)+.4)/13.0
		var stone := crown[i].lerp(crown[(i+1)%13],.4)
		var honey := HONEY._rim_point(Vector3.ZERO,crown,a,1.0,.315)
		assert(Vector2(honey.x,honey.z).distance_to(Vector2(stone.x,stone.z)) < .63)
		assert(honey.y-stone.y > .04 and honey.y-stone.y < .11)
	assert(HONEY._rim_point(Vector3.ZERO,crown,0.0,0.0,.39).is_equal_approx(Vector3.UP*.39))
	print("HONEY RIM FIT PASS: ledge footprint and height, stable landing center")

func native(out: String, fluid: MeshInstance3D) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(640,360)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	we.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a48374")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff0d7")
	env.ambient_light_energy=.54
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,-28,0)
	sun.light_color=Color("#ffedc6")
	sun.light_energy=.96
	root.add_child(sun)
	var v := SubViewport.new()
	v.size = Vector2i(1280,720)
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var c := Camera3D.new()
	c.fov = 52.
	v.add_child(c)
	c.make_current()
	c.look_at_from_position(Vector3(-12.1,-11.9,-21.6),Vector3(0.1,-14.2,-35.0))
	await frames(4)
	var a := v.get_texture().get_image()
	await frames(16)
	var b := v.get_texture().get_image()
	fluid.hide()
	await frames(3)
	var hidden := v.get_texture().get_image()
	fluid.show()
	var affected := 0
	var animated := 0
	for y in range(0,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var base := a.get_pixel(x,y)
			if delta(base,hidden.get_pixel(x,y)) > .09:
				affected += 1
				if delta(base,b.get_pixel(x,y)) > .045:
					animated += 1
	assert(affected > 900 and animated > 140)
	assert(a.save_jpg(out.path_join("Bee-latis - Viscous Honey Cascades.jpg"),.96)==OK)
	print("HONEY CASCADE RENDER PASS: ",affected," material samples, ",animated," visibly moving")
	await check_transmission(v, c, fluid)
	c.look_at_from_position(Vector3(-10.7,-20.9,-27.7),Vector3(-5.20,-23.37,-34.7))
	await frames(5)
	assert(v.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Honey Catch Basin.jpg"),.96)==OK)
	c.fov=35.
	c.look_at_from_position(Vector3(-8.25,-21.63,-31.63),Vector3(-5.20,-23.40,-34.65))
	await frames(5)
	assert(v.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Syrup Coil Close-up.jpg"),.96)==OK)
	c.fov=46.0
	c.look_at_from_position(Vector3(-12.6,-23.8,-23.9),Vector3(-2.4,-25.7,-34.35))
	await frames(5)
	assert(v.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Rock-Fitted Honey.jpg"),.96)==OK)

# A bright/dark opaque board behind the middle of a fall: neither the
# opaque baseline nor any lighting changes can carry this color change into the syrup.
func check_transmission(v: SubViewport, c: Camera3D, fluid: MeshInstance3D) -> void:
	var old_transform := c.global_transform
	var target := Vector3(-5.25,-15.05,-34.7)
	c.look_at_from_position(target + Vector3(0,0,4.0), target)
	var board := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(4.0,4.0)
	board.mesh = plane
	var sample := StandardMaterial3D.new()
	sample.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	board.material_override = sample
	root.add_child(board)
	board.global_position = target - Vector3(0,0,1.9)
	var material := fluid.material_override as ShaderMaterial
	var samples := []
	for setting in [0.0,1.0]:
		material.set_shader_parameter("clarity", setting)
		for value in [.02,.98]:
			sample.albedo_color = Color(value,value,value)
			await frames(4)
			samples.append(v.get_texture().get_image())
	var passed := 0
	for x in range(530,750,3):
		for y in range(280,440,3):
			var p0: Color = samples[0].get_pixel(x,y)
			var p1: Color = samples[1].get_pixel(x,y)
			var p2: Color = samples[2].get_pixel(x,y)
			var p3: Color = samples[3].get_pixel(x,y)
			if delta(p0,p1) < .08 and p3.r-p2.r > .09 and p3.g-p2.g > .056:
				passed += 1
	assert(passed > 55, "Honey should pick up opaque detail from behind: %d" % passed)
	print("HONEY TRANSMISSION PASS: ", passed, " covered samples let part of the background through")
	board.free()
	c.global_transform = old_transform

func frames(count: int) -> void:
	for i in count:
		await process_frame
	await RenderingServer.frame_post_draw

func delta(a: Color, b: Color) -> float:
	return absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
