extends SceneTree
## WEST_LIVE=1 checks the production level and original switchback surface.

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> bool:
	if not ok:
		push_error(why)
		quit(1)
	return ok

func run() -> void:
	var vista=load("res://scripts/west_alpine_parallax.gd")
	var level:=Node3D.new()
	root.add_child(level)
	if not check(vista.install(level,false)==null,"Disabled/mobile path created cards"):
		return
	var pair:Node3D=vista.install(level)
	if not check(pair and pair.get_child_count()==2 and pair.find_children("*","CollisionObject3D",true,false).is_empty(),"Missing distinct layer pair or scenery has collision"):
		return
	for child in pair.get_children():
		var card:=child as MeshInstance3D
		var mat:=card.material_override as ShaderMaterial
		var texture:=mat.get_shader_parameter("ridge_image") as Texture2D
		var px:=texture.get_image()
		if px.is_compressed():
			px.decompress()
		if not check(px.has_mipmaps() and texture.get_size()==Vector2(1536,1024)
				and px.get_pixel(768,12).a<.02 and px.get_pixel(768,840).a>.98
				and card.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				and mat.shader.code.contains("far_grade") and mat.shader.code.contains("photo_residency"),"Mask, correct-grade, photo fade or texture invalid"):
			return
	var cam:=Camera3D.new()
	level.add_child(cam)
	cam.look_at_from_position(vista.ANCHOR,vista.ANCHOR+vista.FORWARD*120.0)
	var near_card:=pair.get_node("DenaliButtress") as MeshInstance3D
	var far_card:=pair.get_node("MountDeborah") as MeshInstance3D
	var a:=cam.unproject_position(near_card.global_position)
	var b:=cam.unproject_position(far_card.global_position)
	cam.global_position+=cam.global_basis.x*6.0
	var delta_n:=cam.unproject_position(near_card.global_position).distance_to(a)
	var delta_f:=cam.unproject_position(far_card.global_position).distance_to(b)
	if not check(delta_n>delta_f*1.15 and delta_f>0.,"Expected staggered depth"):
		return
	print("WEST ALPINE PHOTO PASS: alpha, fog grade, mips, 6m pan ",delta_n," / ",delta_f)
	level.queue_free()
	await process_frame
	if OS.get_environment("WEST_LIVE")=="1":
		var game=load("res://scenes/main.tscn").instantiate()
		game.force_mobile_budget=true
		root.add_child(game)
		current_scene=game
		while not game.is_processing() or game.pause==null:
			await process_frame
		var live:=game.find_child("WestAlpineSwitchbackParallax",true,false) as Node3D
		var manager=game.level.get_node_or_null("PhotoVistaResidency")
		var gloom=game.level.gloom
		if not check(live and manager and not manager.is_resident(live) and not live.visible and gloom,"Live level did not retain cold desktop pair and Gloom"):
			return
		game.start(0)
		await physics_frame
		var view:SubViewport=game.player(1).vp
		var test_view:=Camera3D.new()
		view.add_child(test_view)
		test_view.global_position=vista.ANCHOR
		test_view.make_current()
		var space:=root.get_world_3d().direct_space_state
		for p:Vector3 in [Vector3(-123,154,-781),Vector3(-139,157,-791),Vector3(-151,159,-800)]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*12.0,p-Vector3.UP*12.0,1))
			if not check(not hit.is_empty(),"No support on the original route at "+str(p)):
				return
		# The direct level children here include invisible perimeter colliders.
		# Exclude only non-mesh perimeter shapes from skyline sightline checks.
		var hidden: Array[RID] = []
		for n in game.level.get_children():
			if n is StaticBody3D and n.find_children("*","MeshInstance3D",true,false).is_empty():
				hidden.append(n.get_rid())
		for slot: Array in [["DenaliButtress",Vector2(.83,.115)],["MountDeborah",Vector2(.54,.20)]]:
			var card:= live.get_node(slot[0]) as MeshInstance3D
			var size: Vector2=card.mesh.size
			var uv:Vector2=slot[1]
			var peak:=card.global_position+card.global_basis.x*size.x*(uv.x-.5)+Vector3.UP*size.y*(.5-uv.y)
			var ray:=PhysicsRayQueryParameters3D.create(vista.ANCHOR,peak,1,hidden)
			var hit:=space.intersect_ray(ray)
			if not check(hit.is_empty(),"Foreground blocks "+str(slot[0])+" "+str(hit.get("position",""))):
				return
		for i in 240:
			manager.poll(.02)
			if manager.is_resident(live):
				break
			await create_timer(.01).timeout
		if not check(manager.is_resident(live),"Main camera at switchback did not load the pair"):
			return
		test_view.global_position=Vector3(-205,172,-905)
		manager.poll(2.)
		if not check(not manager.is_resident(live) and not live.visible,"Photo layers intrude into Gloom"):
			return
		print("WEST ALPINE LIVE PASS: real route is supported, both photo peaks clear, streaming only at vista, stock Gloom remains")
		game.queue_free()
		await process_frame
	quit(0)
