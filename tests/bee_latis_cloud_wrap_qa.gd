extends SceneTree
const ARRIVAL := "res://scripts/bee_latis_arrival.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	Engine.time_scale = 0.00001
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(480,270)
	assert(not args.is_empty() and DisplayServer.get_name() != "headless")
	var city := load(ARRIVAL).new() as Node3D
	city.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(city)
	print("Cloud wrap fixture ready")
	var wrap := city.get_node_or_null("HoneyCloudWrap") as MeshInstance3D
	assert(wrap != null)
	wrap.get_node("HoneyHaze").hide()      # (it's there to tint what's behind it: the sky mustn't)
	for part in ["InsideTheBowl","CliffHoney"]: city.get_node(part).hide()      # (the sky by itself: the peaks round the city cover most of it)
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
	city.get_node("BeeCity/BeeFolk").hide(); city.get_node("FunClouds/CloudShow").hide()                             # (they'd have flown on between one picture and the next)
	var a := spawn_view(Vector3(1.8,2,-12.0),Vector3(2.0,-1,-57.0))
	var b := spawn_view(Vector3(9.0,1.66,1.4),Vector3(2.0,-1,-57.0))      # (beside the way out: the way itself has the sky already)
	var c := spawn_view(Vector3(12,1.1,-34.0),Vector3(12,1.5,41.0))
	var side := spawn_view(Vector3(-96.0,12,-42),Vector3(0,1,-43.0))
	var above := spawn_view(Vector3(0,45.0,-42),Vector3(0,-2,-43.0))
	# A near rear-mountain surface must win even when that shell is enabled.
	var rear := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(4,4,1)
	rear.mesh = block
	var stone := StandardMaterial3D.new()
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.albedo_color = Color("#204667")
	rear.material_override = stone
	root.add_child(rear)
	var depth_camera := c.get_camera_3d()
	var sample := Vector2i(410, 22)                                       # (on the other side one of the little islands is in the way)
	var ray := depth_camera.project_ray_normal(Vector2(sample))
	rear.look_at_from_position(depth_camera.global_position + ray * 104.0, depth_camera.global_position)
	await frames()
	print("Cloud wrap rendered first views")
	var inside := a.get_texture().get_image()
	var outside := b.get_texture().get_image()
	var back := c.get_texture().get_image()
	var exterior_side := side.get_texture().get_image()
	var exterior_above := above.get_texture().get_image()
	wrap.hide()
	await frames()
	var changed_in := changed(inside,a.get_texture().get_image())
	var changed_out := changed(outside,b.get_texture().get_image())
	var changed_back := changed(back,c.get_texture().get_image())
	print("Cloud wrap pixel delta: ",changed_in," / ",changed_out," / ",changed_back," / ",changed(exterior_side,side.get_texture().get_image())," / ",changed(exterior_above,above.get_texture().get_image()))
	assert(changed_in > 10000 and changed_out < 40 and changed_back > 10000)
	assert(changed(exterior_side,side.get_texture().get_image()) < 40)      # (the clouds breathe: a leak is thousands)
	assert(changed(exterior_above,above.get_texture().get_image()) < 40)      # (the clouds breathe: a leak is thousands)
	var rear_pixel := back.get_pixelv(sample)
	assert(rear_pixel.b > rear_pixel.g and rear_pixel.g > rear_pixel.r)
	assert(rear_pixel.is_equal_approx(c.get_texture().get_image().get_pixelv(sample)))
	print("HONEY CLOUD WRAP PASS: ",changed_in," inside / ",changed_out," outside / ",changed_back," rear changed pixels; rear geometry retained; side/above exterior unchanged")
	rear.queue_free()
	wrap.get_node("HoneyHaze").show()
	for vp: SubViewport in [a,b,side,above]:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	wrap.show()
	await frames()
	assert(c.get_texture().get_image().save_jpg(args[0].path_join("Bee-latis - Clouded Approach.jpg"),.96)==OK)
	c.render_target_update_mode = SubViewport.UPDATE_DISABLED
	assert(inside.save_jpg(args[0].path_join("Bee-latis - Golden Cloud Horizon.jpg"),.96)==OK)
	var beauty := spawn_view(Vector3(34.2,1.7,-45.2),Vector3(16.5,-1.6,-51.5))
	beauty.size = Vector2i(1440,810)
	var cam := beauty.get_camera_3d()
	cam.fov = 69.0
	await frames()
	assert(beauty.get_texture().get_image().save_jpg(args[0].path_join("Bee-latis - Teal Sky and Honey Air.jpg"),.96)==OK)
	# Check the two-color separation on the same production shader without
	# the foreground town or cloud geometry contributing to the histogram.
	for n: MeshInstance3D in city.find_children("*","MeshInstance3D",true,false):
		if n!=wrap:
			n.hide()
	city.get_node("CloudSea").hide()
	cam.look_at_from_position(Vector3(0,1.8,-21),Vector3(24,20,-64))
	await frames()
	var palette := beauty.get_texture().get_image()
	var teal := 0
	var honey := 0
	for y in range(0,palette.get_height(),3):
		for x in range(0,palette.get_width(),3):
			var color := palette.get_pixel(x,y)
			if color.b>color.r+.06 and color.g>color.r+.06:
				teal+=1
			if color.r>.80 and color.r>color.b+.10 and color.g>color.b+.05:
				honey+=1
	assert(teal > 1400 and honey > 1400, "Teal up high, honey low down")
	print("TEAL AND HONEY PALETTE PASS: ",teal," teal sky and ",honey," honey air samples")
	quit()

func spawn_view(eye: Vector3, aim: Vector3) -> SubViewport:
	var vp := SubViewport.new()
	vp.size=Vector2i(448,252)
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
