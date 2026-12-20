extends SceneTree
func _initialize()->void: run.call_deferred()

func check(ok:bool,why:String)->bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing():
		await process_frame
	var stream=g.level.get_node_or_null("PhotoVistaResidency")
	var cards=g.level.get_node_or_null("AlfEastSkylineParallax")
	var vista=g.level.get_node_or_null("EasternValeVista")
	if not check(stream and cards and vista and not cards.visible and cards.get_child_count()==2,
		"Alf horizons did not install offline at startup beside the actual valley"):
		return
	var turtle:Node3D=vista.get("_cloud_turtle")
	var sea:Node3D=vista.get("_cloud_sea")
	g.start(0,0)
	for i in 3: await physics_frame
	var seat=g.player(1)
	var cam:=Camera3D.new()
	seat.vp.add_child(cam)
	var origin:=Vector3(204,119,-624)
	var forward:=Vector3(.724,0.,.690).normalized()
	cam.look_at_from_position(origin,origin+forward)
	cam.make_current()
	for i in 230:
		if stream.is_resident(cards): break
		await process_frame
	if not check(stream.is_resident(cards) and turtle and sea,
		"Alf photos did not load together or the original cloud turtle/sea went missing"):
		return
	var turtle_forward:float=(turtle.global_position-origin).dot(forward)
	var depth:Array[float]=[]
	var projected:Array[Vector2]=[]
	for layer:Node3D in cards.get_children():
		var material:ShaderMaterial=layer.material_override
		var tex:Texture2D=material.get_shader_parameter("ridge_image")
		var d:float=(layer.global_position-origin).dot(forward)
		if not check(tex and tex.get_size()==Vector2(1536,1024) and tex.get_image().has_mipmaps()
				and d>turtle_forward+25. and layer.find_children("*","CollisionObject3D").is_empty(),
				"Alf texture is incomplete, intrudes on the turtle's depth, or creates collision"):
			return
		var join: PackedFloat32Array = material.get_shader_parameter("ridge_join")
		var crest_sample_min := .85
		var crest_sample_max := .18
		for sample in join:
			crest_sample_min = minf(crest_sample_min,sample)
			crest_sample_max = maxf(crest_sample_max,sample)
		if not check(join.size() == 33 and crest_sample_max - crest_sample_min > .045
				and not material.shader.code.contains("cloud_a"),
				"Photo foot uses a uniform line or baked translucent cloud instead of terrain occlusion"):
			return
		depth.append(d)
		projected.append(cam.unproject_position(layer.global_position))
	cam.global_position+=cam.global_basis.x*8.0
	var near:float=cam.unproject_position(cards.get_child(1).global_position).distance_to(projected[1])
	var far:float=cam.unproject_position(cards.get_child(0).global_position).distance_to(projected[0])
	if not check(near>far and depth[0]>depth[1],"Near range did not pan faster than the far range"):
		return
	var floor_query:=PhysicsRayQueryParameters3D.create(Vector3(197.,119.4,-633.5),Vector3(197.,112.,-633.5),1)
	if not check(not root.get_world_3d().direct_space_state.intersect_ray(floor_query).is_empty(),
		"Existing farm rim lacked its original solid floor"):
		return
	# At dusk/mist the photos take the same scene light and fog palette as
	# the existing valley; never leave either layer in baked daylight.
	var test_fog := Color(.66,.49,.52)
	var test_sun := Color(.97,.68,.49)
	g.env.fog_light_color=test_fog
	g.sun.light_color=test_sun
	vista._process(.4)
	for layer:Node3D in cards.get_children():
		var mat:ShaderMaterial=layer.material_override
		if not check(mat.get_shader_parameter("valley_fog").is_equal_approx(test_fog)
				and mat.get_shader_parameter("valley_sun").is_equal_approx(test_sun),
				"An Alf photo stopped matching the valley's live fog or sun"):
			return
	for frame in 38:
		await process_frame
	vista._process(.4)
	var join_strength:float = vista._materials[0].get_shader_parameter("photo_join")
	if not check(join_strength>.95 and depth[1]>415.0 and depth[0]>500.0,
			"Unexpected synchronized haze or photo depth: %.2f, near %.2f, far %.2f" % [join_strength,depth[1],depth[0]]):
		return
	# The supporting terrain is part of the original distant mesh, not a
	# second picture. Check its span and desktop gate without touching play.
	var raised := 0
	for u in range(-220,221,20):
		for v in range(440,620,20):
			vista._photo_country = true
			var desktop:float = vista._elevation(u,v)
			vista._photo_country = false
			var original:float = vista._elevation(u,v)
			if desktop-original > 15.0:
				raised += 1
	vista._photo_country = true
	var shelf:float = vista._elevation(-32.0,246.0)
	vista._photo_country = false
	var before_shelf:float = vista._elevation(-32.0,246.0)
	vista._photo_country = true
	if not check(raised>=12 and is_equal_approx(shelf,before_shelf),
		"Photo foothills did not form a continuous base or touched the inhabited valley shelf"):
		return
	print("ALF FOOTHILLS PASS: ",raised," original terrain samples support the distant joins; settlement shelf unchanged")
	print("ALF TERRAIN JOIN PASS: real valley palette and synchronized midground haze at the far depths")
	print("ALF LIVE GRADE PASS: both photo layers follow the same valley fog and sunlight")
	print("ALF EAST PHOTO PASS: original farm floor, turtle and cloud sea retained; complete desktop pair behind turtle; near/far parallax")
	g.queue_free()
	await process_frame
	quit()
