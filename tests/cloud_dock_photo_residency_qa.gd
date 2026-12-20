extends SceneTree
## Native live game bootstrap and streamed Cloud Dock textures.

const DOCK := Vector3(58.4,43.8,-87.4)
const FAR_AWAY := Vector3(-700,64,600)

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, detail: String) -> bool:
	if not ok:
		push_error(detail)
		quit(1)
	return ok

func survey(view: SubViewport) -> Camera3D:
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.look_at_from_position(FAR_AWAY,FAR_AWAY+Vector3.FORWARD)
	cam.make_current()
	return cam

func until_ready(loader, cards: Node3D) -> bool:
	for i in 240:
		loader.poll(.02)
		if loader.is_resident(cards):
			return true
		await create_timer(.01).timeout
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1)
	await process_frame
	var loader = game.level.get_node_or_null("PhotoVistaResidency")
	var cards := game.level.find_child("CloudDockImageParallax",true,false) as Node3D
	var geom := game.level.find_child("CloudDockDistantRanges",true,false) as Node3D
	if not expect(loader != null and cards and cards.get_child_count() == 3 and geom and geom.get_child_count() == 3,"Main didn't install Cloud Dock streamer + fallback"):
		return
	loader.set_process(false)
	var p1: SubViewport = game.player(1).vp
	var p2: SubViewport = game.player(2).vp
	var cam1 := survey(p1)
	var cam2 := survey(p2)
	loader.poll(0.)
	var first := cards.get_child(0) as MeshInstance3D
	var fallback := (geom.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	if not expect(loader._views.has(p1.get_instance_id()) and loader._views.has(p2.get_instance_id()) and loader._jobs.is_empty() and not cards.visible
			and first.material_override.get_shader_parameter("ridge_image") == null
			and not fallback.get_shader_parameter("has_card"),"Startup loaded distant photos or disabled fallback"):
		return
	cam2.global_position = DOCK
	if not expect(await until_ready(loader,cards),"Second split camera did not load all three photos"):
		return
	if not expect(cards.visible and fallback.get_shader_parameter("has_card")
			and fallback.get_shader_parameter("photo_residency") == 0.,
			"Dock became visible without pair-safe fade"):
		return
	var reference: WeakRef = weakref(first.material_override.get_shader_parameter("ridge_image"))
	cam1.global_position=DOCK
	cam2.global_position=FAR_AWAY
	loader.poll(2.)
	if not expect(loader.is_resident(cards),"One camera leaving released photos still needed by another"):
		return
	cam1.global_position=FAR_AWAY
	loader.poll(2.)
	await process_frame
	if not expect(reference.get_ref()==null and not cards.visible and not fallback.get_shader_parameter("has_card"),"Photo release or fallback restoration failed"):
		return
	cam1.global_position=DOCK
	if not expect(await until_ready(loader,cards),"Revisiting Cloud Dock did not restore photos"):
		return
	print("CLOUD DOCK RESIDENCY LIVE PASS: real Main startup, two views, fetch, hold, release, reload")
	game.queue_free()
	await process_frame
	quit(0)
