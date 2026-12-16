extends SceneTree
## Network test, the guest side: finds the host on the network (or goes straight to localhost), joins,
## walks forward, and checks the host's world comes back: our pet moved by the host, the townsfolk too.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(false)
	main.net.look()
	var found := false
	for i in 60 * 4:
		await physics_frame
		if not main.net.found.is_empty():
			found = true
			break
	print("GUEST found host by broadcast: ", found, " ", main.net.found.keys())
	main.net.join("127.0.0.1")
	for i in 60 * 8:
		await physics_frame
		if main.net.is_guest() and main.net.snapshots > 10:
			break
	var ok: bool = main.net.is_guest() and main.guest
	var me = main.players[0].pet
	var start: Vector3 = me.global_position
	var n0 = main.folk.all[0]
	var npc0: Vector3 = n0.global_position
	main.players[0].cam.yaw = PI                                   # (facing down the street: nothing in the way)
	Input.action_press("p1_up")
	for i in 60 * 4:
		await physics_frame
	Input.action_release("p1_up")
	var walked: float = me.global_position.distance_to(start)
	print("GUEST guest=%s slot=%d pet=%s snapshots=%d walked=%.1f puppet=%s npc_puppet=%s" % [ok, main.net.my_slot, me.char_name, main.net.snapshots, walked, me.puppet, n0.puppet])
	var pass_: bool = ok and main.net.my_slot == 2 and main.net.snapshots > 40 and walked > 2.0 and me.puppet and n0.puppet
	print("NET TEST ", "PASS" if pass_ else "FAIL")
	quit()
