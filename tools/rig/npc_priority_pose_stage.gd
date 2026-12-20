extends SceneTree
## Native inspection only. Produces front/three-quarter views of three NPC
## priority rigs without changing their in-world stance, AI or quest scripts.
func _initialize() -> void: call_deferred(&"run")
func run() -> void:
	var out:=OS.get_environment("NPC_PRIORITY_OUT")
	if out.is_empty():quit(1);return
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#1d2d3d")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#d6e5f2")
	world.environment.ambient_light_energy=.65
	root.add_child(world)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-34,-24,-8)
	light.light_energy=1.1
	root.add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,145,0)
	fill.light_energy=.5
	root.add_child(fill)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.42
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0,1.11,14),Vector3(0,1.11,0))
	camera.make_current()
	var labels:=["BOXING BEAR","QUEEN BEE","OFFICER BROCK"]
	var names:=["bear","queenbee","badger"]
	var notes:=["ORIGINAL GUARD","ORIGINAL WING SPREAD","ORIGINAL PATROL REST"]
	var actors:Array[Node3D]=[]
	for i in 3:
		var p: Node3D=(load("res://assets/models/folk/"+names[i]+".glb") as PackedScene).instantiate()
		var x: float=(i-1)*2.42
		p.position=Vector3(x,0,0)
		p.scale=Vector3.ONE*1.56
		p.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(p)
		actors.append(p)
		var label:=Label3D.new()
		label.text=labels[i]+"\n"+notes[i]
		label.position=Vector3(x,-.39,.5)
		label.font_size=32
		label.pixel_size=.0049
		label.outline_size=6
		root.add_child(label)
	for angle: float in [0.,-36.]:
		for p in actors:p.rotation_degrees.y=angle
		for j in 4:await process_frame
		await RenderingServer.frame_post_draw
		var name_:="NPC rig baseline - "+("Front" if angle==0. else "Three-quarter")
		if root.get_texture().get_image().save_png(out+"/"+name_+".png")!=OK:
			quit(1);return
	quit()
