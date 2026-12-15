extends SceneTree
## The world detail, the snow and the new moves.
var out := "shots"
const NORTH := Vector3(0, 0, -1)
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()
func _snap(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)
func _frames(n: int) -> void:
	for i in n:
		await physics_frame
func _put(p, at: Vector3, face := NORTH) -> void:
	p.global_position = at; p.velocity = Vector3.ZERO; p.facing = face
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	main.start(0)
	var s = main.stiffles; var l = main.larry; var lv = main.level
	var cam = main.players[0].cam
	# the town, walking: footprints
	_put(s, Vector3(-4, 0.1, 9), Vector3(0.5, 0, -1).normalized())
	cam.snap(); cam.yaw = 2.6; cam.pitch = -0.35
	s.forced = {"move": Vector3(0.5, 0, -1).normalized()}
	await _frames(70)
	s.forced = {}
	cam.yaw = 2.9
	await _frames(20)
	await _snap("w1_town_prints")
	# the plateau and the pockets
	_put(s, Vector3(0, lv.SHELF_TOP + 0.2, -56)); _put(l, Vector3(-3, lv.SHELF_TOP + 0.2, -55))
	cam.snap(); cam.yaw = 0.0; cam.pitch = -0.25
	await _frames(40)
	await _snap("w2_plateau")
	# Stiffles winds up...
	_put(s, Vector3(11.1, lv.SHELF_TOP + 0.2, -61))
	cam.snap(); cam.yaw = -0.9; cam.pitch = -0.2
	s.forced = {"move": NORTH, "action": true, "action_held": true}
	await _frames(28)
	await _snap("w3_windup")
	s.forced = {"move": NORTH}
	await _frames(22)
	await _snap("w4_charge")
	await _frames(14)
	await _snap("w5_smash")
	s.forced = {}
	# Larry scoots under the log
	main._drive(l)
	cam = main.players[0].cam
	_put(l, Vector3(-11.1, lv.SHELF_TOP + 0.2, -60))
	cam.snap(); cam.yaw = 0.7; cam.pitch = -0.2
	l.forced = {"move": NORTH, "action": true, "action_held": true}
	await _frames(44)
	await _snap("w6_scoot")
	l.forced = {"move": NORTH, "action_held": true}
	await _frames(30)
	await _snap("w7_under_log")
	quit()
