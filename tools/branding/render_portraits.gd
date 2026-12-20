extends SceneTree

func _initialize() -> void: call_deferred(&"run")

func box(model: Node3D) -> AABB:
	var a := AABB()
	var has := false
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if m.mesh == null: continue
		var b: AABB = m.global_transform*m.get_aabb()
		a = a.merge(b) if has else b
		has=true
	return a

func light(stage: Node3D, rot: Vector3, color: Color, energy: float) -> void:
	var l:=DirectionalLight3D.new()
	l.rotation_degrees=rot
	l.light_color=color
	l.light_energy=energy
	stage.add_child(l)

func run() -> void:
	var view:=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(900,900)
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var stage:=Node3D.new()
	view.add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(0,0,0,0)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#bed4f3")
	env.environment.ambient_light_energy=.68
	stage.add_child(env)
	light(stage,Vector3(-24,-32,0),Color("#fff1df"),1.28)
	light(stage,Vector3(-18,45,0),Color("#b9d8ff"),.47)
	light(stage,Vector3(-30,163,0),Color("#ffc965"),1.25)
	var c:=Camera3D.new()
	c.projection=Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(c)
	c.make_current()
	for entry: Dictionary in [
		{"name":"stiffles","yaw":.25,"focus":.69,"size":.90},
		{"name":"larry","yaw":-.25,"focus":.72,"size":.86},
	]:
		var scene:=load("res://assets/models/"+str(entry.name)+".glb") as PackedScene
		if scene==null:
			printerr("ICON ASSET unavailable ",entry.name);quit(1);return
		var node:=scene.instantiate() as Node3D
		stage.add_child(node)
		node.rotation.y=entry.yaw
		var b:=box(node)
		print(entry.name," bounds ",b)
		var mid:=b.get_center()
		var aim:=Vector3(mid.x*.45,b.position.y+b.size.y*float(entry.focus),mid.z)
		c.size=b.size.y*float(entry.size)
		c.look_at_from_position(aim+Vector3(0,.095,2.7),aim)
		for i in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var out:=OS.get_environment("GRAND_ICON_PORTRAITS").path_join(str(entry.name)+".png")
		if view.get_texture().get_image().save_png(out)!=OK:
			printerr("ICON ASSET couldn't save ",out);quit(1);return
		node.queue_free()
		await process_frame
	quit()
