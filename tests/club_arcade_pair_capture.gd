extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Real Godot meshes, imported textured rigs and exact surveyed terrain.
## Scoped render only: no replacement concept image or Main startup.
func run()->void:
	if DisplayServer.get_name()=="headless":
		printerr("A real graphical display is required for genuine captures.");quit(2);return
	if OS.get_cmdline_user_args().is_empty():
		printerr("Supply an output directory after --");quit(2);return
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
	var pet=club.get_node("SillyPadPetWorldArcade")
	var pin=club.get_node("StifflesLarryPinballArcade")
	pet.show_attract();pin.show_attract()
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var shots:Array=[
		[out+"/both-arcades-in-club.png",club.to_global(Vector3(29.9,2.18,3.6)),club.to_global(Vector3(29.9,1.4,-1.95)),65.],
		[out+"/pet-world-cabinet.png",club.to_global(Vector3(31.5,1.87,1.4)),club.to_global(Vector3(31.,1.43,-1.95)),56.],
		[out+"/pinball-cabinet.png",club.to_global(Vector3(28.4,1.87,1.4)),club.to_global(Vector3(28.8,1.43,-1.95)),56.],
		[out+"/arcade-aisle-context.png",club.to_global(Vector3(27.,2.5,3.2)),club.to_global(Vector3(29.9,1.6,-1.95)),68.]]
	for row in shots:
		cam.fov=row[3];cam.look_at_from_position(row[1],row[2])
		for i in 3:await process_frame;await RenderingServer.frame_post_draw
		var err:=root.get_texture().get_image().save_png(row[0])
		if err!=OK:printerr("capture failed ",row[0]);quit(2);return
	# Separate native game field captures at their original 960×540 size.
	for row in [[pet.field_script,"pet-world-active.png"],[pin.field_script,"pinball-active.png"]]:
		var vp:=SubViewport.new();vp.size=Vector2i(960,540);vp.disable_3d=true
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
		var field=row[0].new();vp.add_child(field)
		if field.has_method("drop_treat"):
			field.drop_treat(Vector2(410,440));field.throw_ball(Vector2(540,260))
		else:
			field.set_controls(Vector2.ZERO,{},{"interact":true},.016)
		await create_timer(.20).timeout
		await RenderingServer.frame_post_draw
		if vp.get_texture().get_image().save_png(out+"/"+row[1])!=OK:printerr("field capture failed ",row[1]);quit(2);return
		vp.queue_free();await process_frame
	print("Actual two cabinets and both playable field captures completed")
	quit()
