extends SceneTree
## Test real gate and guild-house builders, then sample the mine-hall finish.
## With a display, capture the same gate and house geometry, material A/B only.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var heritage=load("res://scripts/jade_heritage.gd")
	var gate:Node3D=heritage.gateway(7.2,4.3,"JADE VALLEY")
	root.add_child(gate)
	var house:Node3D=load("res://scripts/jade_quay_joinery.gd").house(6.0,5.2,2,0,.55)
	root.add_child(house)
	house.position=Vector3(10.,0.,-2.5)
	var hub=load("res://scripts/jade_mine_hub.gd").new()
	var finish=load("res://scripts/jade_worked_finishes.gd")
	var gate_mesh:=gate.find_child("JoinedColumnsAndEavePurlins",true,false) as MeshInstance3D
	var fire_mesh:=house.find_child("TwoCappedFireGableWalls",true,false) as MeshInstance3D
	assert(gate_mesh!=null and fire_mesh!=null)
	var seen:Dictionary={}
	for n in [gate_mesh,fire_mesh]:
		for i in n.mesh.get_surface_count():
			var m:=n.mesh.surface_get_material(i) as StandardMaterial3D
			if m!=null and m.resource_name.begins_with("Jade finish: "):
				assert(m.albedo_texture!=null and m.normal_enabled and m.normal_texture!=null)
				assert(m.uv1_triplanar)
				seen[m.resource_name.trim_prefix("Jade finish: ")]=true
	for kind in ["lintel","pillar","rubbed","plaque","cap","mortar"]:
		assert(seen.has(kind))
	assert(finish.get_finish("mortar").roughness_texture!=null)
	assert(hub._tread()==finish.get_finish("sleepers") and hub._tread().normal_enabled and hub._tread().vertex_color_use_as_albedo)
	assert(hub._rails_mat()==finish.get_finish("rail") and hub._rails_mat().normal_enabled)
	assert(gate.find_children("*","CollisionShape3D",true,false).size()==4)
	for col in gate.find_children("*","CollisionShape3D",true,false):
		assert(col.shape is CylinderShape3D and is_equal_approx(col.shape.radius,.30))
	assert(house.find_children("*","CollisionShape3D",true,false).size()==1)
	hub.free()
	print("JADE WORKED FINISH PASS: six visible gate or gable slots, two mine slots, original gate and house colliders")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit()
		return
	var floor:=MeshInstance3D.new()
	var slab:=BoxMesh.new()
	slab.size=Vector3(42.,.2,28.)
	slab.material=load("res://scripts/mats.gd").jade_slated_wall()
	floor.mesh=slab
	floor.position.y=-.13
	root.add_child(floor)
	var sky:=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("#a2b6bc")
	sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_sky_contribution=0.0
	sky.environment.ambient_light_color=Color("#d1dfec")
	sky.environment.ambient_light_energy=.60
	root.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,-38,0)
	sun.light_color=Color("#fff2dc")
	sun.light_energy=1.14
	root.add_child(sun)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=57.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,540)
	for state:String in ["after","before"]:
		cam.look_at_from_position(Vector3(0.60,2.92,4.93),Vector3(.38,3.00,0.))
		await shot(args[0],"jade-gate-"+state)
		cam.look_at_from_position(Vector3(16.85,6.95,3.8),Vector3(10.2,5.8,-2.1))
		await shot(args[0],"jade-gables-"+state)
		if state=="after":
			var colors:Dictionary={"lintel":"#523733","pillar":"#6b3f38","rubbed":"#9d7355","plaque":"#2c443b",
				"cap":"#3d484c","mortar":"#a49d87"}
			for n in [gate_mesh,fire_mesh]:
				for i in n.mesh.get_surface_count():
					var m:Material=n.mesh.surface_get_material(i)
					var key:=m.resource_name.trim_prefix("Jade finish: ")
					if colors.has(key):
						var old:=StandardMaterial3D.new()
						old.albedo_color=Color(colors[key])
						old.roughness=(m as StandardMaterial3D).roughness
						n.set_surface_override_material(i,old)
	quit()

func shot(path:String,id:String)->void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path.path_join(id+".png"))==OK)
	print("JADE FINISH VIEW ",id)
