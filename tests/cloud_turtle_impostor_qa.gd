extends SceneTree
## Runs without graphics for contract/motion, optionally draws the real
## cloud bank and sprite with the original Alf vista camera to an output dir.
const ORIGIN := Vector3(204.,119.,-624.)
const ORBIT := Vector3(355.45,55.6,-480.13)
const ALONG := Vector3(.690,0.,-.724)
const ATLAS := "res://assets/scenery/cloud_turtle_impostor/Cloud-Turtle-Angles.webp"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var actor:Node3D=load("res://scripts/props/cloud_turtle.gd").new().build(ORBIT,ALONG,ORIGIN,53.5,.47)
	root.add_child(actor)
	actor.set_process(false)
	assert(actor.scene_triangles==2 and actor.get_child_count()==1)
	assert(actor.find_children("*","CollisionObject3D",true,false).is_empty())
	var sprite:=actor.get_node("WeatheredTurtleSprite") as MeshInstance3D
	var mat:=sprite.material_override as ShaderMaterial
	assert(sprite.mesh is QuadMesh)
	var atlas: Texture2D=mat.get_shader_parameter(&"frame_atlas")
	assert(atlas and atlas.get_size()==Vector2(4096.,2048.))
	var image:=atlas.get_image()
	assert(image.has_mipmaps())
	if image.is_compressed():
		assert(image.decompress()==OK)
	var silhouette_centers:=PackedInt32Array()
	for frame in 8:
		var origin:=Vector2i((frame%4)*1024,(frame/4)*1024)
		assert(image.get_pixelv(origin+Vector2i(5,5)).a<.025)
		assert(image.get_pixelv(origin+Vector2i(512,512)).a>.95)
		var moment:=0
		for iy in range(310,790,32):
			for ix in range(128,897,32):
				var col:=image.get_pixelv(origin+Vector2i(ix,iy))
				if col.a>.75:
					moment+=roundi((col.r*2.+col.g+col.b*.25)*300.0)+ix
		silhouette_centers.append(moment)
	var footprints:={}
	for item in silhouette_centers:
		footprints[item]=true
	assert(footprints.size()==8,"Facing frames should be distinct renders, not duplicated cells")
	var start:=actor.position
	var start_yaw:=actor.rotation.y
	actor._clock=18.0
	actor._update()
	assert(start.distance_to(actor.position)>8.0 and absf(actor.rotation.y-start_yaw)>.02)
	assert(is_equal_approx(actor.position.y,start.y))
	assert(absf(sprite.position.y-actor.SKIRT_CLEARANCE)>.05)
	var sea:Node3D=load("res://scripts/eastern_vale_cloud_basin.gd").new().build(ORBIT,ALONG)
	root.add_child(sea)
	var support:MeshInstance3D=sea.get_node("ContinuousTurtleCloudSupport")
	assert(support.mesh is PlaneMesh and support.find_children("*","CollisionObject3D").is_empty())
	assert("depth_draw_never" in support.material_override.shader.code)
	assert(is_equal_approx(support.material_override.get_shader_parameter(&"core"),sea.TURTLE_SOLID))
	var checks:=0
	for orbit_tick in 144:
		actor._clock=float(orbit_tick)*TAU/(.023*144.)
		actor._update()
		# At all phases of the orbit, even the widest view of the shell
		# stays over the guaranteed opaque footprint, not the feather.
		for point_index in 36:
			var a:=float(point_index)*TAU/36.
			var body_edge:=actor.position+Vector3(sin(a)*26.,0.,cos(a)*26.)
			assert(sea.under_turtle_core(body_edge,ORBIT,ALONG))
			checks+=1
	var haze:=Color("#b78797")
	actor.weather(haze,Vector3(0.92,.055,-.38).normalized())
	assert(mat.get_shader_parameter(&"fog_air").is_equal_approx(haze))
	sea.weather(haze,Vector3(0.92,.055,-.38).normalized())
	assert(support.material_override.get_shader_parameter(&"air").is_equal_approx(haze.lightened(.14)))
	print("CLOUD TURTLE PASS: eight full-alpha 1024px views, original motion, live haze; ",checks,
		" opaque support samples across the complete orbit; no collision")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit()
		return
	root.size=Vector2i(1680,945)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.msaa_3d=Viewport.MSAA_4X
	var camera:=Camera3D.new()
	camera.fov=27.
	root.add_child(camera)
	camera.make_current()
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	root.add_child(environment)
	for frame in 8:
		actor._clock=5.0+frame*(TAU/(.023*8.))
		actor._update()
		var air:=Color("#8babc4") if frame%2==0 else Color("#ad7186")
		actor.weather(air,Vector3(.72,.62,-.31).normalized() if frame%2==0 else Vector3(.92,.055,-.38).normalized())
		sea.weather(air,Vector3(.77,.47,-.31))
		environment.environment.background_color=Color("#92b6d3") if frame%2==0 else Color("#754957")
		camera.look_at_from_position(ORIGIN,actor.position+Vector3.UP*3.)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var name_:="Turtle Orbit %02d - %s.jpg" % [frame,"Daylight" if frame%2==0 else "Dusk"]
		assert(root.get_texture().get_image().save_jpg(args[0].path_join(name_),.95)==OK)
	quit()
