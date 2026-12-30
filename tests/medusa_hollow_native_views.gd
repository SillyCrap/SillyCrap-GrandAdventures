extends SceneTree
## Medusa's cave by itself, in a window: its ground, the rock over it and what's in it, without the rest of the world.  -- <folder for the pictures>
func _initialize()->void:call_deferred("run")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	DirAccess.make_dir_recursive_absolute(args[0]);root.size=Vector2i(1140,760);var world:=Node3D.new();root.add_child(world)
	world.add_child(load("res://scripts/world/falls_land.gd").land().build())
	var place=load("res://scripts/world/falls_place.gd").new();world.add_child(place);place.build(world,false)
	world.add_child(load("res://scripts/medusa_hollow.gd").new().build())
	load("res://tools/game_light.gd").on(world,"",Vector2(0.5,-1.0),false)
	var cam:=Camera3D.new();cam.fov=60.0;cam.far=600.0;root.add_child(cam);cam.current=true
	for row in [["over the bridge",Vector3(53.4,25.8,-288.0),Vector3(48.0,26.4,-299.0)],["the counter",Vector3(49.9,25.5,-293.9),Vector3(47.5,25.4,-298.6)],["the house",Vector3(52.4,25.4,-294.4),Vector3(42.0,26.6,-295.3)],["by the fire",Vector3(56.2,25.3,-295.6),Vector3(62.6,24.6,-291.0)]]:
		cam.position=row[1];cam.look_at(row[2])
		for i in 8:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(row[0]+".png"));print("HOLLOW VIEW ",row[0])
	quit()
