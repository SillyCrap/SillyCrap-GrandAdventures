extends SceneTree
## godot --headless --fixed-fps 60 --script tests/local_storm_feedback_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func sees(seat, geometry: GeometryInstance3D) -> bool:
	return (seat.cam.cam.cull_mask & geometry.layers) != 0

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var seats := [game.player(1),game.join(2,101),game.join(3,102)]
	var storm := get_first_node_in_group("gloom_ashen_ceiling")
	if not check(storm != null, "Mount Gloom lightning not installed"):
		return
	var near: Vector3 = storm._center
	seats[0].pet.global_position = near+Vector3.RIGHT*130.0
	seats[1].pet.global_position = near+Vector3.RIGHT*12.0
	seats[2].pet.global_position = near+Vector3.UP*116.0
	storm._next = 0.0
	storm._process(.01)
	var bolt: MeshInstance3D = storm._bolts[storm._active_bolt]
	if not check(bolt.visible and not sees(seats[0],bolt) and sees(seats[1],bolt)
			and not sees(seats[2],bolt) and not storm._bounce.visible, "Jade bolt or bounce escaped its local view"):
		return
	var sparks := storm.get_node_or_null("JadeImpactSparks") as GeometryInstance3D
	if not check(sparks != null and sparks.layers == bolt.layers, "Impact sparks not isolated"):
		return
	var audience = load("res://scripts/storm_audience.gd")
	var close_gain: float = audience.thump_strength(near,near+Vector3.RIGHT*10.0)
	var mid_gain: float = audience.thump_strength(near,near+Vector3.RIGHT*35.0)
	if not check(close_gain > mid_gain and mid_gain > 0.0
			and audience.thump_strength(near,near+Vector3.UP*59.0) == 0.0, "Thump proximity is not monotonic in 3D"):
		return
	var pop = load("res://scripts/gloom_penguin_pop.gd")
	pop.spawn(storm,near,bolt.layers)
	var pop_fx := storm.get_node("JadePenguinCartoonPop")
	var audio := pop_fx.get_node("CartoonBassThump") as AudioStreamPlayer3D
	if not check(audio.max_distance == audience.THUMP_REACH and (pop_fx.get_node("LightningInkBurst") as GeometryInstance3D).layers == bolt.layers,
			"Cartoon pop audio/ink escaped the configured reach/layers"):
		return
	var dolphin := MeshInstance3D.new()
	dolphin.mesh = BoxMesh.new()
	storm.add_child(dolphin)
	dolphin.global_position = near + Vector3.UP*20.0
	var strike = load("res://scripts/gloom_dolphin_strike.gd")
	strike.play(storm,dolphin,dolphin.global_position,bolt.layers)
	var glow := dolphin.get_node_or_null("LocalLightningCoat") as GeometryInstance3D
	if not check(glow != null and glow.layers == bolt.layers and dolphin.material_overlay == null,
			"Dolphin glow still changes the shared dolphin material"):
		return
	for i in 32:
		await process_frame
	var halo := storm.get_node_or_null("DolphinGoldToWhiteStrike/WhiteHaloBurst") as GeometryInstance3D
	if not check(halo != null and halo.layers == bolt.layers,"Dolphin afterglow halo not isolated"):
		return
	print("LOCAL STORM PASS: Jade bolt, sparks, pop and dolphin halo stay on P2; ranged 3D thump")
	game.queue_free()
	await process_frame
	quit()
