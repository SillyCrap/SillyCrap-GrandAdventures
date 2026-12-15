extends SceneTree
## Frames of the ragdolls and the springs, for checking how they look.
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
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(false)
	var s = main.stiffles
	var l = main.larry
	l.global_position = Vector3(0, 0.1, -2.5); l.facing = Vector3(1, 0, 0)
	s.global_position = Vector3(0, 0.1, 1.0); s.facing = NORTH
	main.solo_cam.snap(); main.solo_cam.yaw = 1.2; main.solo_cam.pitch = -0.2
	await _frames(40)
	await _snap("r0_before")
	s.forced = {"move": NORTH}
	await _frames(8)
	s.forced = {"move": NORTH, "action": true}
	await _frames(10)
	await _snap("r1_hit")
	s.forced = {}
	await _frames(15)
	await _snap("r2_flying")
	await _frames(40)
	await _snap("r3_down")
	await _frames(90)
	await _snap("r4_getting_up")
	await _frames(60)
	await _snap("r5_up")
	quit()
