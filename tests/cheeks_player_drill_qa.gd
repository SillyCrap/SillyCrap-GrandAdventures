extends SceneTree

func _initialize() -> void:
	call_deferred(&"run")

func ticks(frames: int) -> void:
	for i in frames:
		await physics_frame

func ensure(ok: bool, label: String) -> bool:
	if not ok:
		printerr("CHEEKS PLAYER DRILL FAIL: ",label)
		quit(1)
	return ok

func tap(action: StringName) -> void:
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)
	await ticks(2)

func place(actor, at: Vector3) -> void:
	actor.global_position = at
	actor.velocity = Vector3.ZERO

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 360:
		if game.pause != null and game.is_processing():
			break
		await process_frame
	if not ensure(game.pause != null and game.is_processing(),"Main did not start"): return
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,1)
	if not ensure(p2 != null and game.play_as(p2,"Cheeks"),"slot 2 could not play as Cheeks"): return
	var caller = p2.pet
	var face:=caller.model.find_children("Meshy_AI_Cheeks*","MeshInstance3D",true,false)[0] as MeshInstance3D
	if not ensure(face.find_blend_shape_by_name(&"CheeksShout")==0,"missing playable mouth shape"):return
	# Advance an actual imported animation, then interrupt it with a gait.
	caller.anim.play("chick_rally")
	caller.anim.seek(.22,true)
	if not ensure(face.get_blend_shape_value(0)>.85,"shout does not open the lower beak"):return
	caller.anim.play("walk",.1)
	for i in 20:caller.anim.advance(1./60.)
	if not ensure(absf(face.get_blend_shape_value(0))<.02,"interrupting the shout left the beak open"):return
	var boss = game.folk.by_name["Cheeks"]
	var origin: Vector3 = boss.extra.get("chick_drill_origin",Vector3.INF)
	if not ensure(origin.is_finite() and boss.hidden_for_player and not boss.visible,"real camp and hidden NPC required"): return
	var squad: Array = game.folk.all.filter(func(n): return n.role=="chick" and n.leader==boss)
	if not ensure(squad.size()==10,"original squad must be exactly ten"): return
	var cam: Camera3D
	var capture := OS.get_environment("CHEEKS_CAPTURE")
	if capture != "":
		cam = Camera3D.new()
		cam.fov=53.0
		cam.far=170.0
		p2.vp.add_child(cam)
		cam.make_current()
		cam.look_at_from_position(origin+Vector3(-3.32,3.60,-2.65),origin+Vector3(-3.30,.35,3.15))
		RenderingServer.render_loop_enabled = false
	place(caller,origin+Vector3(-4.4,.26,.25))
	place(p1.pet,origin+Vector3(-2.0,.26,-2.0))
	# Start the existing squad just before its parade marks, as on a normal visit.
	# Prevent stale random mischief from changing the fixture before the owned button presses.
	boss.victim=null
	for chick in squad:
		var slot: int = chick.extra["drill_slot"]
		place(chick,origin+Vector3(-5.15+.85*(slot%5),.26,1.28+floorf(slot*.2)*1.15))
	await ticks(18)
	if not ensure(caller.is_on_floor(),"Cheeks never touched the real yard floor"): return
	await tap(&"p1_action")
	if not ensure(squad.all(func(n):return not n.extra.has("player_drill")),"seat 1 triggered another player's rally"): return
	var original: Dictionary = {}
	for chick in squad: original[chick.get_instance_id()]=chick.global_position
	await tap(&"p2_action")
	if not ensure(squad.all(func(n): return n.extra.has("player_drill")) and not caller.winding and caller.charging<=0.0,
		"seat 2 did not command its squad, or used the old charge"): return
	if not ensure(caller.anim.has_animation("chick_rally") and caller.cur_anim=="chick_rally" and not p1.pet.has_meta("drill_pose_until"),
		"only the caller should play the new rally animation"):return
	await ticks(11)
	if not ensure(face.get_blend_shape_value(0)>.26,"actual action did not animate the beak"):return
	var ready: float = caller.get_meta("drill_ready_at")
	await tap(&"p2_action")
	if not ensure(ready==float(caller.get_meta("drill_ready_at")) and caller.charging<=0.0 and not caller.winding,
		"cooldown retriggered or fell back to charge"): return
	await ticks(145)
	if not ensure(caller.cur_anim!="chick_rally" and absf(face.get_blend_shape_value(0))<.02,"the short call pose did not release"):return
	var reached := 0
	for chick in squad:
		var cmd: Dictionary = chick.extra.get("player_drill",{})
		var at: Vector3 = original[chick.get_instance_id()]
		if cmd.get("saluted",false) and chick.global_position.distance_to(at)>0.6: reached+=1
	print("CHEEKS PLAYER DRILL MARKS: ",reached," of ",squad.size())
	if not ensure(reached>=8,"fewer than eight of the live original squad reached and saluted"): return
	if capture != "":
		p1.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		p2.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		RenderingServer.render_loop_enabled = true
		for frame in 2:
			await RenderingServer.frame_post_draw
		if not ensure(p2.vp.get_texture().get_image().save_png(capture)==OK,"could not store Godot screenshot"): return
		RenderingServer.render_loop_enabled = false
	await ticks(330)
	if not ensure(squad.all(func(n):return not n.extra.has("player_drill")),"drill did not naturally release"): return
	if not ensure(game.play_as(p2,"Larry") and boss.visible and squad.size()==10,"NPC or squad did not return after leaving Cheeks"): return
	print("CHEEKS PLAYER DRILL PASS: same ten, P2 Action, P1 isolation, cooldown, timed release, hidden leader and roster return")
	game.queue_free()
	await process_frame
	quit(0)
