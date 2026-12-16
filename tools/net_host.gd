extends SceneTree
## Network test, the host side: opens a game and keeps it running for a while (see tests/net_test.sh).
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	print("HOST up: ", main.net.host())
	var t0 := Time.get_ticks_msec()                                # (real time: stay up while the guest plays)
	while Time.get_ticks_msec() - t0 < 30000:
		await physics_frame
	print("HOST guests=%d snapshots=%d players=%d" % [main.net.guests.size(), main.net.snapshots, main.players.size()])
	quit()
