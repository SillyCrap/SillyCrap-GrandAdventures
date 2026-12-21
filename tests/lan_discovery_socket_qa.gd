extends SceneTree

class GameHarness extends Node:
	var players := [1]
	var stiffles = null
	func has_mirror_assignments() -> bool: return false
	func _refresh_menu_pause() -> void: pass

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var script: Script=load("res://scripts/net_coop.gd")
	var main:=GameHarness.new()
	root.add_child(main)
	var first = script.new().setup(main)
	main.add_child(first)
	var second = script.new().setup(main)
	main.add_child(second)
	if not check(first.finder!=null and second.finder!=null and first.finder.get_local_port()!=second.finder.get_local_port(),"Two joiners must listen without taking the host port."): return
	if not check(first.host(),"An existing joiner prevented the host from opening ENet."): return
	if not check(first.finder.get_local_port()==first.FIND_PORT and second.finder.get_local_port()!=first.FIND_PORT,"Host and guest discovery ports not separated."): return
	paused=true
	second.look()
	var deadline:=Time.get_ticks_msec()+4800
	while second.found.is_empty() and Time.get_ticks_msec()<deadline:
		await process_frame
	if not check(second.found.size()==1 and second.found.values()[0].players==1,"No joinable lobby found while the game was paused."): return
	# Isolate passively advertised discovery: deliver a normal host beacon
	# to the listener port even if active host probes no longer arrive.
	
	# The first node originally held BEACON_PORT; becoming host freed it.
	# A fresh listening node can now receive unsolicited host notices.
	var waiting = script.new().setup(main)
	main.add_child(waiting)
	if not check(waiting.beacon!=null,"No passive listener after host released beacon port."): return
	waiting.ask_t=INF
	first._announce("127.0.0.1",first.BEACON_PORT)
	deadline=Time.get_ticks_msec()+2000
	while waiting.found.is_empty() and Time.get_ticks_msec()<deadline:
		await process_frame
	if not check(waiting.found.size()==1,"Passive host announcements did not reach a listening guest."): return
	print("LAN DISCOVERY PASS: ephemeral query/reply, passive beacon, host socket and paused network polling")
	main.free()
	quit()

func check(ok: bool, problem: String) -> bool:
	if not ok:
		push_error(problem)
		quit(1)
	return ok
