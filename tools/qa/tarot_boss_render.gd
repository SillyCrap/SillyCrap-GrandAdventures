extends SceneTree
const CATALOG := preload("res://scripts/tarot_boss_catalog.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var world:=Node3D.new(); root.add_child(world)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(.075,.085,.11)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color(.64,.70,.82)
	env.environment.ambient_light_energy=.85
	world.add_child(env)
	var light:=DirectionalLight3D.new()
	light.light_color=Color(1.0,.87,.72)
	light.light_energy=2.0
	light.rotation_degrees=Vector3(-28,-27,0)
	world.add_child(light)
	var side:=DirectionalLight3D.new()
	side.light_color=Color(.62,.76,1.0)
	side.light_energy=1.0
	side.rotation_degrees=Vector3(-12,145,0)
	world.add_child(side)
	var cam:=Camera3D.new();world.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.25;cam.position=Vector3(.3,1.05,3.3);cam.look_at(Vector3(0,.91,0));cam.current=true
	for card in [1,2]:
		var item:=CATALOG.source_for(card)
		var packed:=load(item.path) as PackedScene
		var node:=packed.instantiate() as Node3D
		world.add_child(node)
		var ap: AnimationPlayer=node.find_children("*","AnimationPlayer",true,false)[0]
		for motion in ["Idle", "Toxic_Brew_Preview" if card==1 else "Toxic_Serpent_Strike_Preview"]:
			ap.play(motion);ap.seek(ap.get_animation(motion).length*.32,true);ap.pause()
			await process_frame;await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path("res://"+item.asset_id+"-"+motion+".png"))
		node.free()
	quit()
