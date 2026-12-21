extends SceneTree
## Verify all eight apertures per floor share one interior mesh; preserve
## the existing collision envelope and render both sides of adjacent bays.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var architecture=load("res://scripts/architecture.gd")
	for cfg:Vector2 in [Vector2(4.6,5),Vector2(4.5,4),Vector2(4.65,6),Vector2(3.6,4),Vector2(6.,7)]:
		var host:Node3D=architecture.pagoda(cfg.x,int(cfg.y))
		var facade:=host.get_node("RecessedGalleryGlass") as MeshInstance3D
		var interior:=host.get_node("SharedGalleryInteriors") as MeshInstance3D
		var v:PackedVector3Array=facade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var norms:PackedVector3Array=facade.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		assert(v.size()==int(cfg.y)*8*6 and interior.mesh.get_surface_count()==1)
		var y:=.6
		for floor in int(cfg.y):
			var radius:=cfg.x*.5*(1.-floor*.086)
			var h:=2.4-.15*floor
			for side in 8:
				var j:=(floor*8+side)*6
				var direction:=Basis(Vector3.UP,side*TAU/8.).z
				assert(direction.dot(norms[j])>.9999)
				for k in 6:
					assert(absf(direction.dot(v[j+k])-radius-.067)<.001)
					assert(v[j+k].y>=y and v[j+k].y<=y+h)
			y+=h+.5
		var hull:=host.get_child(0).get_child(0) as CollisionShape3D
		assert((hull.shape as BoxShape3D).size.is_equal_approx(Vector3(cfg.x+.6,3.,cfg.x+.6)))
		host.free()
	print("PAGODA WINDOWS PASS: 208 recessed panes across five tower sizes, each tier shares its gallery and retains original collision")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit()
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(832,468)
	var host:Node3D=architecture.pagoda(4.6,5)
	root.add_child(host)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#899bac")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy=.68
	root.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32.,-37.,0.)
	sun.light_energy=1.08
	root.add_child(sun)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=51.
	for angle in 2:
		cam.look_at_from_position(Vector3(-.95,2.37,6.95).rotated(Vector3.UP,.65*angle),Vector3(0,1.92,1.95))
		for late in 2:
			RenderingServer.global_shader_parameter_set(&"window_dusk",float(late))
			var light_host:=load("res://scripts/visual/dusk_spill.gd")
			light_host.apply(self,float(late))
			sun.light_energy=.54 if late else 1.08
			for f in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[0].path_join("Pagoda gallery %d %d.png"%[angle,late]))==OK)
			print("PAGODA VIEW ",angle," ",late)
	quit()
