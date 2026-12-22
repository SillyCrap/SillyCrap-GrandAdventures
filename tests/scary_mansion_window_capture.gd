extends "res://tests/scary_mansion_scope_qa.gd"
## Actual window meshes/materials, rendered from inside/outside the
## real mansion. Surrounding mountain is production sampled terrain;
## unrelated city buildings are intentionally not assembled in this view.
func run()->void:
	var scene:=Node3D.new();root.add_child(scene)
	var ground:=Mountain.new();scene.add_child(ground);ground.build()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=69;var rows:=159
	for j in rows:
		for i in cols:
			var x:float=-136.+4.*i;var z:float=-984.+4.*j
			st.set_color(Color(0.,0.,0.,0.));st.set_uv(Vector2(x*.1,z*.1))
			st.add_vertex(Vector3(x,ground.source.height_at(x,z),z))
	for y in rows-1:
		for x in cols-1:
			var a:=y*cols+x
			for i in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(i)
	st.generate_normals()
	var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=load("res://scripts/terrain.gd").land_material();scene.add_child(mi)
	var manor=load("res://scripts/scary_mansion.gd").install(scene,ground)
	RenderingServer.global_shader_parameter_set("window_dusk",.62)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#7589a0")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#acbcd7");env.ambient_light_energy=.48
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC;env.fog_enabled=true;env.fog_light_color=Color("#9faec0");env.fog_density=.0016
	var we:=WorldEnvironment.new();we.environment=env;scene.add_child(we)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-23,-40,0);sun.light_color=Color("#f0bb8e");sun.light_energy=.95;sun.shadow_enabled=true;scene.add_child(sun)
	var cam:=Camera3D.new();cam.far=500.;scene.add_child(cam);cam.make_current()
	var shots:Array=[
		["/tmp/mansion-window-south.png",Vector3(0.,25.9,14.0),Vector3(0.,26.4,45.),68.],
		["/tmp/mansion-window-north.png",Vector3(0.,25.9,-14.0),Vector3(0.,26.35,-45.),68.],
		["/tmp/mansion-window-parlor.png",Vector3(15.2,10.1,23.),Vector3(19.2,11.35,36.),67.],
		["/tmp/mansion-window-furnished.png",Vector3(-10.,20.1,26.8),Vector3(-10.,19.6,18.),48.],
		["/tmp/mansion-window-facade.png",Vector3(43.,35.,64.),Vector3(0.,17.,8.),62.]
	]
	for row in shots:
		cam.fov=row[3];cam.look_at_from_position(manor.to_global(row[1]),manor.to_global(row[2]))
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(row[0])
	print("MANSION actual transparent interior and furnished exterior window screenshots complete")
	quit()
