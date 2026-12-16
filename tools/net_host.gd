extends SceneTree
## Network test, the host side: opens a game and keeps it running for a while (see tests/net_test.sh).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	print("HOST up: ", main.net.host())
	for i in 60 * 30:
		await physics_frame
		if main.net.snapshots > 0 and i % 120 == 0:
			pass
	print("HOST guests=%d snapshots=%d players=%d" % [main.net.guests.size(), main.net.snapshots, main.players.size()])
	quit()
