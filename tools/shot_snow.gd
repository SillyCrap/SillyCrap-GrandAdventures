extends SceneTree
## The powder: paths worn into it, a scoot trench, charge spray.
var out := "shots"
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
	await _frames(10)
	main.start(0)
	var s = main.stiffles; var l = main.larry
	var cam = main.players[0].cam
	# Stiffles wanders a loop round the plaza; Larry scoots a trench across it
	var pts := [Vector3(-8, 0, 8), Vector3(8, 0, 8), Vector3(8, 0, -6), Vector3(-8, 0, -6), Vector3(-8, 0, 8)]
	s.global_position = pts[0] + Vector3(0, 0.1, 0)
	for k in range(1, pts.size()):
		var d: Vector3 = (pts[k] - s.global_position); d.y = 0
		s.forced = {"move": d.normalized()}
		while Vector2(pts[k].x - s.global_position.x, pts[k].z - s.global_position.z).length() > 0.8:
			await physics_frame
	s.forced = {}
	l.global_position = Vector3(-10, 0.1, 1); l.facing = Vector3(1, 0, 0)
	l.forced = {"move": Vector3(1, 0, 0), "action": true, "action_held": true}
	await _frames(100)
	l.forced = {}
	s.global_position = Vector3(0, 0.1, 11); s.facing = Vector3(0, 0, -1)
	cam.snap(); cam.yaw = 0.0; cam.pitch = -0.55; cam.distance = 9.0
	await _frames(40)
	await _snap("s1_paths")
	cam.yaw = 2.4; cam.pitch = -0.3; cam.distance = 5.0
	s.global_position = Vector3(-6, 0.1, -2); s.facing = Vector3(1, 0, 0)
	s.forced = {"move": Vector3(1, 0, 0), "action": true, "action_held": true}
	await _frames(30)
	s.forced = {"move": Vector3(1, 0, 0)}
	await _frames(18)
	await _snap("s2_charge_powder")
	s.forced = {}
	await _frames(30)
	cam.distance = 6.0; cam.pitch = -0.15; cam.yaw = 0.9
	await _frames(20)
	await _snap("s3_flags_trees")
	quit()
