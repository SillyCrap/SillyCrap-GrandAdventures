extends SceneTree
## Run on a disposable XDG_DATA_HOME with actual HoneyPatrol and player nodes.
func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while g.pause == null or not g.is_processing():
		await process_frame
	var patrol = g.folk.patrol
	var radio: AudioStreamPlayer = patrol.patrol_radio
	if not check(radio != null and radio.get_parent() == patrol.wagon and radio.bus == &"Music"
			and radio.max_polyphony == 1,
			"The live wagon is not using one dedicated music source"):
		return
	patrol.board()
	await frames(30)
	if not check(not radio.playing and radio.stream == null,"The patrol song was audible at the title screen"):
		return
	g.start(0,-1)
	var lead: CharacterBody3D = g.player(1).pet
	lead.global_position = patrol.wagon.global_position + Vector3(3, .6, 0)
	lead.frozen = true
	await frames(48)
	if not check(radio.playing and radio.stream is AudioStreamOggVorbis
			and radio.stream.loop and radio.volume_db <= -20.,
			"The nearby moving wagon did not play the quiet original tune"):
		return
	g.join(2,1)
	var second: CharacterBody3D = g.player(2).pet
	second.global_position = patrol.wagon.global_position + Vector3(3,.6,0)
	second.frozen = true
	var close_gain := radio.volume_db
	await frames(48)
	if not check(radio.playing and absf(radio.volume_db-close_gain)<.5 and radio.max_polyphony==1,
			"Two nearby players stacked the music"):
		return
	lead.global_position=Vector3(0.,0.,-5.)
	await frames(48)
	if not check(radio.playing and radio.volume_db <= -20.,"A nearby second seat did not qualify on its own"):
		return
	g.player(2).remote = true
	await frames(48)
	if not check(not radio.playing and radio.stream == null,"A remote seat made local wagon music audible"):
		return
	g.player(2).remote = false
	second.global_position=Vector3(0.,0.,-5.)
	lead.global_position = patrol.wagon.global_position + Vector3(15,.6,0)
	await frames(60)
	if not check(radio.playing and radio.volume_db < close_gain-2.5,"Mid-distance gain did not fade the radio"):
		return
	lead.global_position=Vector3(0.,0.,-5.)
	await frames(48)
	if not check(not radio.playing and radio.stream == null,"Two distant seats kept the tune playing"):
		return
	lead.global_position = patrol.wagon.global_position + Vector3(3,.6,0)
	await frames(48)
	if not check(radio.playing,"Moving back toward the wagon failed to re-arm the radio"):
		return
	patrol.park()
	await frames(48)
	if not check(not radio.playing and radio.stream == null,"The radio stayed on after parking"):
		return
	print("PATROL THEME PASS: wagon-mounted, low gain, P2-only range, no stacking, remote exclusion, distance fade and parked silence")
	g.queue_free()
	await process_frame
	quit()
