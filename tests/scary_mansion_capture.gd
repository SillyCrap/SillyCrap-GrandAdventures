extends "res://tests/scary_mansion_scope_qa.gd"
## Native scoped model and exact sampled landscape, dramatic dusk lighting.
func run()->void:
	var scene:=Node3D.new();root.add_child(scene)
	var ground:=Mountain.new();scene.add_child(ground);ground.build()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=49;var rows:=45
	for j in rows:
		for i in cols:
			var x:float=-112.+4.*i;var z:float=-788.+4.*j
			st.set_color(Color(0.,0.,0.,0.));st.set_uv(Vector2(x*.1,z*.1))
			st.add_vertex(Vector3(x,ground.source.height_at(x,z),z))
	for y in rows-1:
		for x in cols-1:
			var a:=y*cols+x
			for i in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(i)
	st.generate_normals()
	var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=load("res://scripts/terrain.gd").land_material();scene.add_child(mi)
	var manor=load("res://scripts/scary_mansion.gd").install(scene,ground)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#53677f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#94a9ca");env.ambient_light_energy=.39
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_light_color=Color("#8997ac");env.fog_density=.002
	var we:=WorldEnvironment.new();we.environment=env;scene.add_child(we)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-16,-40,0);sun.light_color=Color("#e4a78b");sun.light_energy=.83;sun.shadow_enabled=true;scene.add_child(sun)
	var c:=Camera3D.new();c.far=350.;scene.add_child(c);c.make_current()
	for row:Array in [
		["/tmp/mansion-overview.png",Vector3(48.,39.,75.),Vector3(0.,14.,8.),61.],
		["/tmp/mansion-grand-stair.png",Vector3(0.,-4.2,49.0),Vector3(0.,10.,14.),70.],
		["/tmp/mansion-court.png",Vector3(0.,2.1,15.0),Vector3(0.,13.,-5.),70.],
		["/tmp/mansion-interior-stair.png",Vector3(-19.5,2.1,15.0),Vector3(-19.5,5.8,-7.),68.],
		["/tmp/mansion-roof.png",Vector3(-9.,34.2,12.),Vector3(6.,34.4,-10.),65.]]:
		c.fov=row[3];c.look_at_from_position(manor.to_global(row[1]),manor.to_global(row[2]))
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(row[0])
	print("MANSION scoped exterior, grand staircase, court, stairwell and roof captures complete")
	quit()
