extends SceneTree
## Exercise the production guild and link builders without the full mountain.
## Checks shared interior meshes, all arch panes, and original solid footprints.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var district:=load("res://scripts/city_tiers.gd").new() as Node3D
	root.add_child(district)
	var guild:Node3D=district._guild_house(2,0,0)
	district.add_child(guild)
	var variant:Node3D=district._guild_house(1,1,1)
	assert(not variant.has_node("RecessedClosedGlass"),"A two-door facade without windows remains solid.")
	var hull:=guild.get_child(0).get_child(0) as CollisionShape3D
	assert((hull.shape as BoxShape3D).size.is_equal_approx(Vector3(5.4,6.8,5.0)))
	var lamps:Array[Transform3D]=[]
	district._guild_walkway(Vector3(3.3,0.,-1.4),lamps,0.,0.)
	var passage:=district.get_child(district.get_child_count()-1)
	district._flush_gallery_blocks()
	district._flush_guild_surfaces()
	variant.free()
	for row:Array in [[guild,4],[passage,3]]:
		var building:Node3D=row[0]
		var glass:=building.get_node("RecessedClosedGlass") as MeshInstance3D
		var room:=building.get_node("SharedClosedInterior") as MeshInstance3D
		assert(glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==row[1]*27)
		assert(room.mesh.get_surface_count()==1)
		assert(glass.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	print("CLOSED CITY WINDOWS PASS: four guild casements, three linked gallery casements, one interior batch per building and unchanged collision")
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit()
		return
	district.free()
	var terrain=load("res://scripts/terrain.gd").new()
	terrain.noise=FastNoiseLite.new()
	terrain.noise.seed=9
	terrain.noise.frequency=.018
	terrain.floors=[[-196.,-140.,-92.,-36.,-32.]]
	var town:Node3D=load("res://scripts/city_tiers.gd").new().build(null)
	root.add_child(town)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=80
	for j in N:
		for i in N:
			var x:float=-117.+i
			var z:float=-111.+j
			surface.set_color(Color(0.,0.,0.,0.))
			surface.add_vertex(Vector3(x,terrain.height_at(x,z),z))
	for j in N-1:
		for i in N-1:
			var v:=j*N+i
			for n in [v,v+1,v+N,v+1,v+N+1,v+N]:
				surface.add_index(n)
	surface.generate_normals()
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.mesh=surface.commit()
	floor_mesh.material_override=load("res://scripts/terrain.gd").land_material()
	root.add_child(floor_mesh)
	terrain.free()
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(864,486)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#a2b8cd")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy=.59
	root.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35.,-27.,0)
	sun.light_energy=1.01
	root.add_child(sun)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=53.
	cam.look_at_from_position(Vector3(-101.,-14.4,-98.5),Vector3(-76.8,-19.5,-82.2))
	for phase in 2:
		RenderingServer.global_shader_parameter_set(&"window_dusk",float(phase))
		if phase:
			sun.light_color=Color("#ffaa79")
			sun.light_energy=.58
			env.environment.background_color=Color("#ae7790")
			env.environment.ambient_light_energy=.34
		for n in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0].path_join("Jade Guild District - "+("Day" if phase==0 else "Dusk")+".png"))==OK)
		print("CLOSED CITY VIEW ",phase)
	quit()
