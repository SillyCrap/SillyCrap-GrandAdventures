extends "res://tests/scary_mansion_scope_qa.gd"
## Same native house, local supernatural field and sampled real terrain.
func run()->void:
	var scene:=Node3D.new();root.add_child(scene)
	var ground:=Mountain.new();scene.add_child(ground);ground.build()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=57;var rows:=60
	for j in rows:
		for i in cols:
			var x:float=-128.+4.*i;var z:float=-796.+4.*j
			st.set_color(Color(0.,0.,0.,0.));st.set_uv(Vector2(x*.1,z*.1));st.add_vertex(Vector3(x,ground.source.height_at(x,z),z))
	for y in rows-1:
		for x in cols-1:
			var a:=y*cols+x
			for i in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(i)
	st.generate_normals()
	var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=load("res://scripts/terrain.gd").land_material();scene.add_child(mi)
	var manor=load("res://scripts/scary_mansion.gd").install(scene,ground)
	RenderingServer.global_shader_parameter_set("window_dusk",.9)
	var field=manor.get_node("RiderWaiteAnomalyField")
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#354056")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#819bc2");env.ambient_light_energy=.36
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_light_color=Color("#566b84");env.fog_density=.0019
	var we:=WorldEnvironment.new();we.environment=env;scene.add_child(we)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-9,-40,0);sun.light_color=Color("#b99cbf");sun.light_energy=.62;sun.shadow_enabled=true;scene.add_child(sun)
	var cam:=Camera3D.new();cam.far=450.;scene.add_child(cam);cam.make_current()
	var dest:=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(dest)
	var p:Vector3=field.anchors[0]
	var close:=Vector3(p.x-7.,0.,p.z+9.)
	close.y=ground.land_face_y(close.x+manor.position.x,close.z+manor.position.z)-manor.position.y+5.7
	for row:Array in [
		[dest.path_join("Rider - external bubble.png"),Vector3(48.,30.,75.),Vector3(0.,13.,4.),62.],
		[dest.path_join("Rider - cracked earth.png"),close,p+Vector3(0.,1.15,0.),67.],
		[dest.path_join("Rider - approach.png"),Vector3(0.,-2.,53.),Vector3(0.,8.,25.),73.],
		[dest.path_join("Rider - rooftop inside.png"),Vector3(0.,34.,14.),Vector3(0.,35.,70.),64.]]:
		cam.fov=row[3];cam.look_at_from_position(manor.to_global(row[1]),manor.to_global(row[2]))
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(row[0])
	print("RIDER WAITE BOUNDARY VIEW PASS")
	quit()
