extends SceneTree
## Screenshots for checking how it looks:  godot --path . --script tools/shot.gd -- out_dir
## (Untyped: compiles before the Game autoload exists.)

var out := "shots"
const NORTH := Vector3(0, 0, -1)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _snap(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _put(p, at: Vector3, face := NORTH) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.facing = face


func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	await _snap("0_title")
	var lv = main.level
	var s = main.stiffles
	var l = main.larry
	# two players, split screen, in the town
	main.start(true)
	s.forced = {"move": NORTH}; l.forced = {"move": Vector3(-0.3, 0, -1).normalized()}
	await _frames(40)
	s.forced = {}; l.forced = {}
	await _frames(10)
	await _snap("1_split_town")
	# solo from here: one camera, full screen
	main.queue_free()
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(false)
	lv = main.level; s = main.stiffles; l = main.larry
	_put(l, Vector3(0, 2.8, lv.CLIFF_Z + 0.8)); _put(s, Vector3(0.3, 2.8, lv.CLIFF_Z + 6.0))
	main.solo_cam.snap()
	await _frames(30)
	await _snap("2_the_cliff")
	_put(s, Vector3(0, 6.5, lv.CLIFF_Z + 0.8))
	await _frames(40)
	await _snap("3_bounce")
	_put(s, Vector3(0, 8.8, lv.ICE_Z + 5.0)); _put(l, Vector3(1.5, 8.8, lv.ICE_Z + 7.0))
	main.solo_cam.snap()
	await _frames(30)
	await _snap("4_ice_canyon")
	main._drive(l)
	_put(l, Vector3(0, 8.8, lv.CHASM_Z0 + 5.0)); _put(s, Vector3(3, 8.8, lv.CHASM_Z0 + 7.0))
	main.solo_cam.snap()
	await _frames(20)
	l.forced = {"move": NORTH}
	await _frames(30)
	l.forced = {"move": NORTH, "jump": true, "hold": true}
	await _frames(14)
	l.forced = {"move": NORTH, "action": true, "hold": true}
	await _frames(30)
	await _snap("5_glide")
	l.forced = {}
	_put(s, lv.SUMMIT + Vector3(1, 0.5, 2)); _put(l, lv.SUMMIT + Vector3(-1.5, 0.5, 2))
	main.solo_cam.snap()
	await _frames(60)
	await _snap("6_summit")
	quit()
