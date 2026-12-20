extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func check(ok:bool, message:String)->bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok
func await_ready(manager, node:Node3D, want:bool, frames:int)->bool:
	for i in frames:
		if manager.is_resident(node)==want:
			return true
		await process_frame
	return false
func aim(seat, at:Vector3)->Camera3D:
	var cam:=Camera3D.new()
	seat.vp.add_child(cam)
	cam.look_at_from_position(at,at + Vector3.RIGHT)
	cam.make_current()
	return cam
func run()->void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing():
		await process_frame
	var manager=g.level.get_node_or_null("PhotoVistaResidency")
	var glacier:=g.level.get_node_or_null("GlacierOverlookParallax") as Node3D
	var spires:=g.level.get_node_or_null("SpiresSkylineParallax") as Node3D
	if not check(manager and glacier and spires and not glacier.visible and not spires.visible,
		"Title unexpectedly made photographic layers resident"):
		return
	g.start(1,0)
	await process_frame
	var p1=g.player(1)
	var p2=g.player(2)
	var right:=aim(p2,Vector3(29,121,-564))
	var left:=aim(p1,Vector3(75.6,25.1,-2.7))
	if not check(await await_ready(manager,glacier,true,260),"Glacier images did not arrive near P1"):
		return
	if not check(await await_ready(manager,spires,true,260),"Spires images did not arrive near P2"):
		return
	for group in [glacier,spires]:
		for child in group.get_children():
			var tex = child.material_override.get_shader_parameter("ridge_image")
			if not check(tex is Texture2D, "A participating vista published an incomplete card group"):
				return
	left.global_position=Vector3(-280,260,200)
	if not check(await await_ready(manager,glacier,false,260) and manager.is_resident(spires),
		"Leaving the glacier unloaded another seat's skyline or retained the glacier"):
		return
	right.global_position=Vector3(-260,220,240)
	if not check(await await_ready(manager,spires,false,260),"Leaving the Spires did not unload its skyline"):
		return
	left.global_position=Vector3(75.6,25.1,-2.7)
	if not check(await await_ready(manager,glacier,true,260),"Going back did not reload the glacier"):
		return
	print("LIVE PHOTO RESIDENCY PASS: no startup cards; separate split-screen vistas; complete groups, release and reload")
	g.queue_free()
	await process_frame
	quit()
