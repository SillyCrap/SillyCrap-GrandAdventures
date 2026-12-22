extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Real Godot meshes, imported textured rigs and exact surveyed terrain.
## Scoped render only: no replacement concept image or Main startup.
func run()->void:
	var scene:=Node3D.new();root.add_child(scene)
	var ground:=LocalMountain.new();scene.add_child(ground);ground.build()
	# Same sampled upper terrain used by the native local heightfield.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=37;var rows:=38
	for j in rows:
		for i in cols:
			var x:=100.+4.*i;var z:=-664.+4.*j
			st.set_color(Color(0.,0.,0.,0.))
			st.set_uv(Vector2(x*.1,z*.1))
			st.add_vertex(Vector3(x,ground.source.height_at(x,z),z))
	for y in rows-1:
		for x in cols-1:
			var a:=y*cols+x
			for i in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(i)
	st.generate_normals()
	var visible:=MeshInstance3D.new();visible.mesh=st.commit();visible.material_override=load("res://scripts/terrain.gd").land_material();scene.add_child(visible)
	var club=load("res://scripts/boots_pants_club.gd").install(scene,ground)
	var party=club.get_node("DeckReel");party.set_process(false);party._wake();party._clock=4.5;party._pose()
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#a5b9ca")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#f6dfc2");env.ambient_light_energy=.35
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true;env.fog_light_color=Color("#b6c5d1");env.fog_density=.0017
	var world:=WorldEnvironment.new();world.environment=env;scene.add_child(world)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-39,-29,0);sun.light_color=Color("#ffe4bf");sun.light_energy=1.05;sun.shadow_enabled=true;sun.directional_shadow_max_distance=140.;scene.add_child(sun)
	var cam:=Camera3D.new();cam.fov=59.;cam.far=400.;scene.add_child(cam);cam.make_current()
	var shots:Array=[
		["/tmp/boots-pants-massive-overview.png",Vector3(235.,166.,-531.),Vector3(175.,108.,-585.),58.],
		["/tmp/boots-pants-massive-interior.png",club.to_global(Vector3(5.5,1.85,8.5)),club.to_global(Vector3(18.,2.8,-2.)),72.],
		["/tmp/boots-pants-massive-sky.png",club.to_global(Vector3(27.3,10.65,-7.7)),club.to_global(Vector3(30.8,10.4,0.)),63.],
		["/tmp/boots-pants-massive-front.png",club.to_global(Vector3(22.,8.,40.)),club.to_global(Vector3(18.,5.2,7.4)),62.],
		["/tmp/boots-pants-massive-backstage.png",club.to_global(Vector3(9.4,1.93,-8.9)),club.to_global(Vector3(10.55,2.0,-13.63)),73.]]
	for row in shots:
		cam.fov=row[3];cam.look_at_from_position(row[1],row[2])
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(row[0])
	print("CLUB actual scoped overview/interior/sky captures complete")
	quit()
