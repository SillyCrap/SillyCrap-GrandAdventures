extends SceneTree
const ARRIVAL := "res://scripts/bee_latis_arrival.gd"
const NATIVE_VISTA := Vector3(13.2, .89, -44.15)
const AIM := Vector3(26.2, 1.16, -43.7)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await native(args[0])
	else:
		await live_path()
	quit()

func live_path() -> void:
	var game := load("res://scenes/main.tscn").instantiate() as Node3D
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1)
	var gate := game.level.find_child("GrandBeeLatisGate",true,false) as Node3D
	assert(gate and gate.get_node_or_null("RoyalAscent") == null)
	game.story.beaten = true
	for i in 15:
		if gate.has_node("RoyalAscent/GrandBeeLatis/HoneyDomeSquare"):
			break
		await process_frame
	var city := gate.get_node("RoyalAscent/GrandBeeLatis") as Node3D
	var dome := city.get_node("HoneyDomeSquare") as Node3D
	assert(dome.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(game.player(1) != null and game.player(2) != null)
	assert(dome.position == Vector3(26.,-2.22,-43.7))
	for label in ["Riveted brass lattice","Honeycomb stone carpet","Amber and cream cloud puffs"]:
		var mat: ShaderMaterial = dome.get_node(label).material_override
		assert(mat.get_shader_parameter(&"city_origin").is_equal_approx(city.global_position))
		assert(mat.get_shader_parameter(&"city_forward").is_equal_approx(-city.global_basis.z.normalized()))
	await physics_frame
	await physics_frame
	var space := city.get_world_3d().direct_space_state
	var deck_count := 0
	for i in 13:
		for j in 13:
			var p := dome.to_global(Vector3(-3.6+i*.6,.3,-3.6+j*.6))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.62))
			assert(not hit.is_empty() and hit.collider.get_parent()==city and absf(hit.position.y-(p.y-.3))<.09, "deck at %s: %s" % [p,hit])
			deck_count+=1
	var shape := CapsuleShape3D.new()
	shape.height=1.72
	shape.radius=.42
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape=shape
	sweep.transform.origin=dome.to_global(Vector3(-3.32,1.01,0.0))
	sweep.motion=dome.global_basis.x*6.64
	var travel := space.cast_motion(sweep)
	assert(travel[0]>.99, "dome deck capsule range %s" % [travel])
	# Simultaneous seats stay on their respective sides of the entrance.
	var outside := city.to_global(Vector3(0.,2.0,-.1))
	var inside := dome.to_global(Vector3(0.,2.0,0.))
	assert((outside-city.global_position).dot(-city.global_basis.z)<3.)
	assert((inside-city.global_position).dot(-city.global_basis.z)>3.)
	var threshold_clearance := INF
	for child in dome.get_children():
		if child is OmniLight3D:
			var inward: float = (child.global_position-city.global_position).dot(-city.global_basis.z)
			threshold_clearance = minf(threshold_clearance, inward-child.omni_range-3.0)
	assert(threshold_clearance > 32.0)
	print("HONEY DOME CAMPAIGN PASS: unlock builds city, both local seats, ",deck_count,
		" intact deck samples, clear capsule, zero new collision, ",threshold_clearance,
		" m from honey light reach to tunnel threshold")
	game.queue_free()
	await process_frame

func native(out: String) -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440,810)
	var city := load(ARRIVAL).new() as Node3D
	city.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(city)
	var dome := city.get_node("HoneyDomeSquare")
	var env_slot := WorldEnvironment.new()
	var env := Environment.new()
	env_slot.environment=env
	env.background_mode=Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("#798fb5")
	sky_mat.sky_horizon_color=Color("#edd7bc")
	sky_mat.ground_horizon_color=Color("#d3b3ac")
	sky.sky_material=sky_mat
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#fff0dc")
	env.ambient_light_energy=.49
	root.add_child(env_slot)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-44,-36,0)
	sun.light_color=Color("#f9e1c7")
	sun.light_energy=.98
	root.add_child(sun)
	var a := spawn_view(NATIVE_VISTA,AIM)
	var b := spawn_view(Vector3(0,1.66,1.4),AIM)
	await frames()
	var inside := a.get_texture().get_image()
	var outside := b.get_texture().get_image()
	var visuals: Array[Node] = dome.find_children("*","GeometryInstance3D",true,false)
	for art in visuals:
		art.hide()
	await frames()
	var no_dome_inside := a.get_texture().get_image()
	var no_dome_outside := b.get_texture().get_image()
	var different_in := changed(inside,no_dome_inside)
	var different_out := changed(outside,no_dome_outside)
	assert(different_in > 4500 and different_out <= 5)
	print("HONEY DOME SPLIT RENDER PASS: ",different_in," changed pixels inside; ",different_out," outside")
	for art in visuals:
		art.show()
	a.queue_free()
	b.queue_free()
	var cam := Camera3D.new()
	cam.fov=57.
	root.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(NATIVE_VISTA,AIM)
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Honey Dome Square.jpg"),.96)==OK)
	cam.look_at_from_position(Vector3(26.1,-.27,-44.5),Vector3(30.8,2.45,-43.0))
	await frames()
	assert(root.get_texture().get_image().save_jpg(out.path_join("Bee-latis - Under the Honey Clouds.jpg"),.96)==OK)

func spawn_view(eye: Vector3, aim: Vector3) -> SubViewport:
	var vp := SubViewport.new()
	vp.size=Vector2i(640,360)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var c := Camera3D.new()
	c.fov=44.
	vp.add_child(c)
	c.look_at_from_position(eye,aim)
	c.make_current()
	return vp

func frames() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw

func changed(a: Image, b: Image) -> int:
	var total := 0
	for y in a.get_height():
		for x in a.get_width():
			var c := a.get_pixel(x,y)
			var d := b.get_pixel(x,y)
			if absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b)>.11:
				total += 1
	return total
