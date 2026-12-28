extends SceneTree
func _initialize():call_deferred("run")
func screenshot(folder:String,name_:String,moon:float)->void:
	RenderingServer.global_shader_parameter_set("liquid_now",moon)
	for i in range(5):await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+"/"+name_+".png")
func run():
	var d=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate();root.add_child(d)
	var camera=Camera3D.new();root.add_child(camera);camera.current=true;camera.fov=78;camera.environment=d.get_dungeon_camera_environment()
	var folder=OS.get_cmdline_user_args()[0]
	d.set_dungeon_breath(.7,0.)
	camera.position=Vector3(0,1.85,2.2);camera.look_at(Vector3(0,2.55,14))
	await screenshot(folder,"cauldron-glow-final-player",4.75)
	for h in d._source_halos:h.hide()
	await screenshot(folder,"cauldron-glow-final-halos-off",4.75)
	for h in d._source_halos:h.show()
	for c in d._channels:c.show()
	d._gate.position.y=4.5
	d.set_dungeon_breath(1.,0.)
	camera.position=Vector3(0,7.0,-1.5);camera.look_at(Vector3(0,3.6,14))
	await screenshot(folder,"cauldron-glow-final-overview",8.95)
	d.set_dungeon_breath(.5,1.)
	camera.position=Vector3(-9.,3.0,8.5);camera.look_at(Vector3(0.,2.5,14.0));camera.fov=70
	await screenshot(folder,"cauldron-glow-final-side",14.95)
	print("Final native source glow capture complete. Native global bloom disabled by actual Compatibility A/B; no receipt.")
	for p in d.find_children("*","AudioStreamPlayer3D",true,false):p.stop();p.stream=null
	d.queue_free();camera.queue_free()
	for i in range(8):await process_frame
	quit()
