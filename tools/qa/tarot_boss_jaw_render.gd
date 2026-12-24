extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run()->void:
	var world:=Node3D.new();root.add_child(world)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.075,.085,.11)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color(.64,.70,.82);env.environment.ambient_light_energy=.85
	world.add_child(env)
	for info in [[Color(1,.87,.72),Vector3(-28,-27,0),2.0],[Color(.62,.76,1),Vector3(-12,145,0),1.0]]:
		var l:=DirectionalLight3D.new();l.light_color=info[0];l.rotation_degrees=info[1];l.light_energy=info[2];world.add_child(l)
	var packed:=load("res://assets/characters/tarot/tarot_02_venom_coil_serpent_queen.gltf") as PackedScene
	var node:=packed.instantiate() as Node3D;world.add_child(node)
	var ap: AnimationPlayer=node.find_children("*","AnimationPlayer",true,false)[0]
	var cam:=Camera3D.new();world.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=.94;cam.current=true
	var target:=Vector3(0,1.54,0)
	var motion: String="Snake_Jaw_Fan_Expression_Preview"
	for view in ["front","side"]:
		cam.position=target+(Vector3(0,0,3.3) if view=="front" else Vector3(2.2,0,1.8));cam.look_at(target)
		for frame in [1,17,23]:
			ap.play(motion);ap.seek(ap.get_animation(motion).length*float(frame-1)/41.0,true);ap.pause()
			await process_frame;await process_frame;await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://jaw-native-"+view+"-"+str(frame)+".png"))
	quit()
