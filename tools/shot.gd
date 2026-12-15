extends SceneTree
## Screenshots of the game for checking how it looks: godot --path . --script tools/shot.gd -- out_dir
## Shots: the title, the town, the high shelf (a bounce), the ice wall, Larry's glide over the gap, the summit.

var out := "shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _snap(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _put(p, x: float, y: float, facing := 1.0) -> void:
	p.global_position = Vector3(x, y, 0)
	p.velocity = Vector3.ZERO
	p.facing = facing


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(40)
	await _snap("0_title")
	main.start(true)
	await _frames(60)
	await _snap("1_town")
	var s = main.stiffles
	var l = main.larry
	_put(l, 54.0, 2.6); _put(s, 54.0, 6.5)
	await _frames(30)
	await _snap("2_bounce")
	await _frames(14)
	await _snap("3_bounce_up")
	_put(s, 89.0, 8.6); _put(l, 86.5, 8.6)
	await _frames(40)
	s.forced = {"action": true}
	await _frames(6)
	await _snap("4_ice_smash")
	_put(l, 107.5, 8.6); _put(s, 105.0, 8.6)
	await _frames(30)
	l.forced = {"x": 1.0, "jump": true}
	await _frames(14)
	l.forced = {"x": 1.0, "action": true}
	await _frames(30)
	await _snap("5_glide")
	l.forced = {}
	_put(s, main.level.SUMMIT_X - 1.0, 13.3); _put(l, main.level.SUMMIT_X - 3.0, 13.3)
	await _frames(90)
	await _snap("6_summit")
	quit()

