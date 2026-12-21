extends SceneTree
## Real input through Input.parse_input_event: gameplay still polls this
## global action even when the menu consumed the original input event.
func _initialize() -> void:
	run.call_deferred()


func key(code: Key, down: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.echo = echo
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok


func run() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget = true
	root.add_child(g)
	current_scene = g
	while not is_instance_valid(g.pause) or not g.is_processing():
		await process_frame
	g.start(0, -1)
	await frames(3)
	key(KEY_ESCAPE,true)
	await frames(4)
	key(KEY_ESCAPE,false)
	await frames(3)
	if not check(paused and g.menu_for(1) != null,"A fresh tap did not pause solo"):
		return
	g.menu_for(1)._show("settings")
	key(KEY_ESCAPE,true)
	await frames(2)
	key(KEY_ESCAPE,true,true)
	await frames(2)
	if not check(g.menu_for(1) != null and g.menu_for(1).page=="main","Escape echo backed out of more than one page"):
		return
	key(KEY_ESCAPE,false)
	await frames(2)
	key(KEY_ESCAPE,true)
	await frames(85)
	if not check(not paused and g.menu_for(1)==null and not g.player(1).leaving,
			"Closing Escape leaked into gameplay hold-to-leave"):
		return
	key(KEY_ESCAPE,false)
	await frames(3)
	if not check(g.menu_for(1)==null,"Releasing closing Escape reopened solo pause"):
		return
	key(KEY_ESCAPE,true)
	await frames(4)
	key(KEY_ESCAPE,false)
	await frames(3)
	if not check(g.menu_for(1)!=null,"A separate Escape tap can no longer pause"):
		return
	g.menu_for(1).close()
	g.join(2,-1)
	g.open_menu(1)
	g.open_menu(2)
	key(KEY_BACKSPACE,true)
	await frames(7)
	key(KEY_BACKSPACE,false)
	await frames(4)
	if not check(g.menu_for(2)==null and g.menu_for(1)!=null and not g.player(2).leaving,
			"P2 Backspace reopened or changed the P1 menu"):
		return
	key(KEY_ESCAPE,true)
	await frames(8)
	key(KEY_ESCAPE,false)
	await frames(4)
	if not check(g.menu_for(1)==null and g.menu_for(2)==null,"Escape release reopened local split pause"):
		return
	print("ESCAPE PAUSE PASS: true tap, submenu, echo, held close/release, fresh tap and isolated second keyboard seat")
	g.queue_free()
	await process_frame
	quit()
