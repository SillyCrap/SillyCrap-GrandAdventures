extends SceneTree
## Close-up of the far-off flying Walter (the sky flocks' low-poly model).
func _initialize() -> void:
	var root3 := Node3D.new(); get_root().add_child(root3)
	var sl = load("res://scripts/sky_life.gd")
	for i in 3:
		var mi := MeshInstance3D.new(); mi.mesh = sl.penguin_mesh(); mi.material_override = sl.bird_material()
		mi.position = Vector3(i * 1.8 - 1.8, 0, 0); mi.rotation.y = [0.0, PI * 0.5, PI * 0.8][i]
		root3.add_child(mi)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.2, 4.0); root3.add_child(cam); cam.look_at(Vector3.ZERO)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.9); root3.add_child(env)
	for i in 8: await process_frame
	get_root().get_texture().get_image().save_png("shots/walter_low.png")
	quit()
