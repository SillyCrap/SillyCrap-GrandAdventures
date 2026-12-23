extends SceneTree

func _initialize() -> void:
	call_deferred(&"run")

func check(ok: bool, detail: String) -> bool:
	if not ok:
		printerr("QUEEN LIVE WINGS FAIL: ",detail)
		quit(1)
	return ok

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 420:
		if game.pause!=null and game.is_processing():break
		await process_frame
	if not check(game.pause!=null and game.folk!=null,"Main initialize"):return
	game.start(0,0)
	var ep = game.player(1).pet
	var queen = game.folk.by_name.get("Queen Bee")
	if not check(queen!=null and queen.anim!=null and queen.anim.has_animation("idle") and queen.gait=="hover",
		"asset did not get its actual Player in the live Queen"):return
	var rest_home: Vector3=queen.home
	# Prevent unrelated randomized dialogue from interrupting the timed seat check.
	queen.next_line=INF
	var drips=queen.model.get_node_or_null("QueenHoneyDrip")
	if not check(drips!=null and drips._belly!=null and drips._sag_index>=0 and drips._spread_index>=0,
		"honey or actual lower-body blend shapes missing on the live Queen model"):return
	var eyelids=queen._queen_body_motion
	if not check(eyelids!=null and is_instance_valid(eyelids.blink_mesh) and eyelids.blink_index>=0,"actual Queen blink target and motion controller"):return
	var blink_max:=0.
	var blink_min:=1.
	var drop_seen:=false
	ep.global_position=rest_home+Vector3(3.0,.25,.5)
	ep.velocity=Vector3.ZERO
	if not check(queen.queen_wing_lines!=null,"wing material missing from actual Queen"):return
	var lowest:=INF
	var highest:=-INF
	var sample: Array[float]=[]
	var wraps:=0
	var previous:=-1.0
	for i in 100:
		await physics_frame
		var blink:float=eyelids.blink_mesh.get_blend_shape_value(eyelids.blink_index)
		blink_max=maxf(blink_max,blink)
		blink_min=minf(blink_min,blink)
		lowest=minf(lowest,queen.global_position.y)
		highest=maxf(highest,queen.global_position.y)
		for p in drips._drops:
			drop_seen=drop_seen or p.bead.visible
		if i>=40:
			var pos: float=queen.anim.current_animation_position
			sample.append(pos)
			if previous>=0.0 and pos<previous: wraps+=1
			previous=pos
	if not check(queen.anim.current_animation=="idle" and queen.anim.is_playing() and wraps>=13 and wraps<=14 and absf(queen.anim.current_animation_length-1.0/14.0)<.001,
		"wings did not flap on actual NPC animation clock"):return
	if not check(highest-lowest>.12 and queen.home==rest_home and drop_seen,"normal cave hover or close honey drip changed"):return
	if not check(drips._belly.get_blend_shape_value(drips._sag_index)>.65 and
		drips._belly_anchor(Vector3(0,.058,.084)).y < -.075,
		"airborne lower belly did not sag"):return
	if not check(float(queen.queen_wing_lines.get_shader_parameter(&"flight_blur"))>.9,
		"wing trail weight did not reach flight strength"):return
	if not check(drips._pot_smoke!=null and drips._pot_smoke._cursor>0 and drips._pot_smoke.pot_position().distance_to(queen.global_position)<.48,
		"live honey smoke not emitting from the moving jar"):return
	var sat:=false
	var stretched:=false
	var left_floor:=false
	var peak_spread:=0.0
	var twitch_frames:=0
	var quiet_frames:=0
	queen._queen_wing_clock.rng.seed=42761
	queen.clock=7.98
	for i in 415:
		await physics_frame
		var blink:float=eyelids.blink_mesh.get_blend_shape_value(eyelids.blink_index)
		blink_max=maxf(blink_max,blink)
		blink_min=minf(blink_min,blink)
		# Keep the live actor over the same verified floor patch while
		# letting the production controller handle height and all visuals.
		queen.global_position=Vector3(rest_home.x,queen.global_position.y,rest_home.z)
		queen.velocity.x=0.0
		queen.velocity.z=0.0
		ep.global_position=rest_home+Vector3(2.4,.25,.5)
		ep.velocity=Vector3.ZERO
		peak_spread=maxf(peak_spread,drips._spread)
		if drips._puddle.visible and drips._spread>.92 and is_finite(drips._floor_y):
			sat=true
			if queen.anim.current_animation_position>.0001: twitch_frames+=1
			else: quiet_frames+=1
			if not check(queen.anim.speed_scale==0.0,"settled wing animation must not loop"):return
			if not check(float(queen.queen_wing_lines.get_shader_parameter(&"flight_blur"))<.05,
				"wing streaks did not relax with the seated spread"):return
			if not check(drips._belly.get_blend_shape_value(drips._spread_index)>.65 and drips._belly.get_blend_shape_value(drips._sag_index)<.20,
				"seated lower belly did not settle and spread"):return
			if not check(absf(drips._puddle.global_position.y-drips._floor_y-.003)<.002,
				"seated puddle did not stay on the floor"):return
		if sat and drips._thread.visible: stretched=true
		if sat and not drips._puddle.visible and queen.global_position.y>rest_home.y+.35:
			left_floor=float(queen.queen_wing_lines.get_shader_parameter(&"flight_blur"))>.9 and queen.anim.speed_scale==1.0
	if not check(quiet_frames>90 and twitch_frames>3 and twitch_frames<45,
		"seated wings should be still with only short flicks (%d still, %d moving)"%[quiet_frames,twitch_frames]):return
	if not check(sat and stretched and left_floor,
		"seat/stretch/lift did not run: %s %s %s (spread %.2f, ground %s)"%[sat,stretched,left_floor,peak_spread,queen._queen_rest_y]):return
	if not check(drips._spoon_index>=0 and drips._jar_index>=0 and drips._leg_rig!=null,
		"gripped spoon, jar, or leg skin missing from the live character"):return
	var spoon_max:=0.0
	var jar_max:=0.0
	var relaxed:=false
	var loose_in_flight:=false
	drips._t=4.15
	for i in 205:
		await physics_frame
		var blink:float=eyelids.blink_mesh.get_blend_shape_value(eyelids.blink_index)
		blink_max=maxf(blink_max,blink)
		blink_min=minf(blink_min,blink)
		ep.global_position=rest_home+Vector3(2.4,.25,.5)
		ep.velocity=Vector3.ZERO
		var spoon: float=drips._belly.get_blend_shape_value(drips._spoon_index)
		var jar: float=drips._belly.get_blend_shape_value(drips._jar_index)
		var left: Quaternion=drips._leg_rig.get_bone_pose_rotation(drips._leg_left)
		var right: Quaternion=drips._leg_rig.get_bone_pose_rotation(drips._leg_right)
		loose_in_flight=loose_in_flight or (left.angle_to(right)>.04 and maxf(left.get_angle(),right.get_angle())>.12)
		spoon_max=maxf(spoon_max,spoon)
		jar_max=maxf(jar_max,jar)
		relaxed=relaxed or (spoon_max>.40 and jar_max>.40 and spoon<.12 and jar<.12)
	if not check(spoon_max>.60 and jar_max>.60 and relaxed and loose_in_flight,
		"hand props should follow the lift and return on their own cycle, got %.3f %.3f"%[spoon_max,jar_max]):return
	if not check(blink_max>.95 and blink_min<.01,"actual Queen blink closes and reopens through normal scene cadence"):return
	print("QUEEN LIVE BLINK ",blink_min,"..",blink_max)
	var story=game.story
	if not check(story!=null and story.bear!=null,"bear story fixture missing"):return
	var account=root.get_node("Game")
	account.honey=5
	story.found=3
	if not check(story.at_summit(),"actual map-gated bear flow didn't start"):return
	for i in 5:
		story.fed_t=0.
		if not check(story.bonk(ep),"honey transfer %d was rejected"%i):return
	if not check(story.beaten and story.feeds==5 and account.honey==0 and queen.home!=rest_home and queen.speech.speaking(),
		"bear completed but Queen relocation/thanks no longer triggered"):return
	print("QUEEN LIVE WINGS PASS: lower-body sag and seated spread, anchored takeoff stretch, airborne drips and jar wisps, hand prop gesture, independent live leg motion, flight-only wing trails, quiet seated twitch and native idle wing cycle and %.3f m original hover span; 5 honey payments, Queen moved home and thanked the player; %d cycle wraps over 60 frames"%[highest-lowest,wraps])
	game.queue_free()
	await process_frame
	quit()
