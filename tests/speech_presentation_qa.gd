extends SceneTree
## godot --headless --script tests/speech_presentation_qa.gd

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func run() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	current_scene = scene
	var source = load("res://scripts/speech.gd")
	var first = source.new().setup(1.1,null,1.0)
	var second = source.new().setup(1.1,null,1.0)
	scene.add_child(first)
	scene.add_child(second)
	var full := SubViewport.new()
	full.size = Vector2i(1280,720)
	full.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	scene.add_child(full)
	var cam := Camera3D.new()
	full.add_child(cam)
	cam.make_current()
	cam.add_to_group("player_cam")
	cam.position = Vector3(0,2,40)
	if not check(not first.reserve_ambient(), "Distant chatter should not use the shared budget"):
		return
	cam.position.z = 5
	var layers = load("res://scripts/props/lantern_air.gd")
	cam.cull_mask = 1 | layers.private_layer("p1_")
	var far_view := SubViewport.new()
	far_view.size=Vector2i(640,360)
	far_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	scene.add_child(far_view)
	var far_cam := Camera3D.new()
	far_view.add_child(far_cam)
	far_cam.make_current()
	far_cam.add_to_group("player_cam")
	far_cam.position = Vector3(0,2,38)
	far_cam.cull_mask = 1 | layers.private_layer("p2_")
	if not check(first.reserve_ambient() and not second.reserve_ambient(), "Ambient budget did not apply across speakers"):
		return
	first.say("Cold up here.", true)
	first._process(.35)
	if not check((first.bubble.layers & cam.cull_mask) != 0 and (first.bubble.layers & far_cam.cull_mask) == 0,
			"A Bog-side ambient bubble is visible to a distant camera"):
		return
	const QUEST := "Follow the lanterns to the dry bank. Bring the amber charm to the Queen before leaving."
	second.say(QUEST)
	second._process(.35)
	if not check(second.label.text == QUEST and second.label.visible and second.visible,
			"Explicit quest text was blocked by ambient cooldown"):
		return
	var before: Vector3 = first.bubble.scale
	if not check(is_equal_approx(before.x, second.bubble.scale.x) and second.bubble.scale.y > before.y,
			"Bubble width or wrapping does not stay consistent"):
		return
	var half := SubViewport.new()
	half.size = Vector2i(640,360)
	scene.add_child(half)
	cam.reparent(half)
	cam.make_current()
	cam.position.z = 16
	for i in 8:
		await process_frame
	if not check(first.scale == Vector3.ONE and first.bubble.scale == before,
			"Camera distance or split area changed bubble size"):
		return
	scene.set_meta(&"speech_ambient_until", 0)
	if not check(not second.reserve_ambient(), "Ambient can interrupt an active line"):
		return
	print("SPEECH PRESENTATION PASS: one shared nearby ambient budget, explicit quest text, fixed size across camera and viewport")
	scene.queue_free()
	await process_frame
	quit()
