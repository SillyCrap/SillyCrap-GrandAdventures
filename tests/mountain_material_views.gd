extends SceneTree
## Matched native renders of the authored High Mountain surface and the
## procedural skyline meshes. No terrain geometry is changed by the toggles.
var camera:Camera3D
var output:String

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=args[0]
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,540)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#8caac2")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#b9cce3")
	env.ambient_light_energy=.48
	world.environment=env
	root.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.light_color=Color("#fff0d9")
	sun.light_energy=1.08
	root.add_child(sun)
	camera=Camera3D.new()
	camera.fov=52
	camera.far=1200
	root.add_child(camera)
	# Use the existing heightfield, wear masks and generated vertex normals.
	var field = load("res://scripts/high_mountain.gd").new()
	field.w=int((field.X1-field.X0)/field.STEP)+1
	field.d=int((field.Z1-field.Z0)/field.STEP)+1
	field.heights.resize(field.w*field.d)
	for z in field.d:
		for x in field.w:
			var px:float=field.X0+x*field.STEP
			var pz:float=field.Z0+z*field.STEP
			field.heights[z*field.w+x]=field.height_at(px,pz)
	var land:=MeshInstance3D.new()
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,field._mesh())
	land.mesh=mesh
	land.material_override=load("res://scripts/terrain.gd").land_material()
	root.add_child(land)
	var loc:=Vector2.ZERO
	var slope:=Vector2.ZERO
	var best:=-INF
	# Find readable exposed rock immediately beside the actual switchback.
	for iz in range(-600,-573,2):
		for ix in range(3,38,2):
			var p:=Vector2(float(ix),float(iz))
			var ink:float=field._trail_wear(p.x,p.y)
			if ink>.1:
				continue
			var g:=Vector2(field.land_face_y(p.x+1.,p.y)-field.land_face_y(p.x-1.,p.y),
				field.land_face_y(p.x,p.y+1.)-field.land_face_y(p.x,p.y-1.))*.5
			var score:=-absf(g.length()-2.4)*4.-p.distance_to(Vector2(21.,-584.))*.075
			if score>best:
				best=score
				loc=p
				slope=g
	var target:=Vector3(loc.x,field.land_face_y(loc.x,loc.y),loc.y)
	var across:=slope.normalized().orthogonal()
	var eye2:=loc-slope.normalized()*15.+across*3.
	var eye:=Vector3(eye2.x,minf(target.y+2.0,field.land_face_y(eye2.x,eye2.y)+9.2),eye2.y)
	camera.look_at_from_position(eye,target)
	sun.look_at_from_position(target+Vector3(-22.,18.,19.),target)
	await shots(land.material_override,"switchback")
	land.queue_free()
	field.free()
	await process_frame
	var range_scene:Node3D=load("res://scripts/mountains.gd").new().build(Vector3.ZERO,-22.)
	root.add_child(range_scene)
	var ridge:=range_scene.get_child(0) as MeshInstance3D
	var focus:=ridge.position+Vector3.UP*ridge.mesh.get_aabb().size.y*.54
	var approach:=Vector3(-ridge.position.x,0.,-ridge.position.z).normalized()
	camera.look_at_from_position(focus+approach*145.+Vector3.UP*5.,focus)
	sun.look_at_from_position(focus+approach*80.+Vector3(-62.,52.,0.),focus)
	await shots(ridge.material_override,"skyline")
	quit()

func shots(material:ShaderMaterial, label_:String)->void:
	for entry in [["before",0.,1.],["flat",1.,0.],["after",1.,1.]]:
		material.set_shader_parameter("mountain_detail",entry[1])
		material.set_shader_parameter("mountain_normal_gain",entry[2])
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path:=output.path_join(label_+"-"+str(entry[0])+".png")
		assert(root.get_texture().get_image().save_png(path)==OK)
		print("Saved ",label_," ",entry[0])
