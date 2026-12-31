extends SceneTree
## godot --headless --fixed-fps 60 --script tests/five_regions_qa.gd
## With a display, append -- /absolute/path.png to save the five-player layout.
# P2 stands on the native-verified east shoulder of JadeRoute.EXCHANGE_WALK,
# never inside the solid JadeExchangeHallFire kettle at (-40,-205,-116).
const FEET := [
	Vector3(-3.3,.15,4.1), Vector3(-38,-204.85,-118),
	Vector3(-181,-58.32,-192.5), Vector3(-83,70.45,-417.5),
	Vector3(-161.5,-31.12,-53.4)
]
const BEARINGS := [
	Vector3(.88,0,-.46),Vector3.FORWARD,Vector3.FORWARD,
	Vector3(-.62,0,-.78),Vector3(-.48,0,-.88)
]
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		push_error(reason)


func _run() -> void:
	var rendered := DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	seed(49)
	var main = load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget = true
	root.add_child(main)
	while not main.is_processing():
		await process_frame
	if rendered:
		RenderingServer.render_loop_enabled = false
	main.start(4)
	_check(main.players.size() == 5, "Expected five local seats")
	if rendered:
		# Let the opening instruction fade before photographing chart notifications.
		for frame in 146:
			await physics_frame
	var default_far := []
	for i in main.players.size():
		var pl = main.players[i]
		default_far.append(pl.cam.cam.far)
		pl.pet.global_position = FEET[i]
		pl.pet.velocity = Vector3.ZERO
		pl.pet.facing = BEARINGS[i].normalized()
		pl.cam.snap()
	for i in 65:
		await physics_frame
	for i in main.players.size():
		var pl = main.players[i]
		var cam = pl.cam
		var pet = pl.pet
		print("P",pl.slot," ",pet.char_name," at ",pet.global_position, " far=",cam.cam.far, " ", pl.vp.size)
		_check(pet.global_position.distance_to(FEET[i]) < 4.0, "Unexpected region transfer")
		_check(pl.vp.use_occlusion_culling, "Missing per-view occlusion setting")
		if i == 1:
			_check(pet.is_on_floor(), "Mine discovery fixture must settle on the actual signed walking lane")
		_check(pl.route_hint.visible == (i == 1), "Mine directions leaked or missing")
		if i == 1 or i == 2:
			_check(cam.cam.far <= 140, "Surface world still in range underground")
		else:
			_check(cam.cam.far == default_far[i], "Outdoor camera clipped")
		for other in main.players:
			for effect in [other.cam.flakes,other.cam.haze,other.cam.glints,
					other.cam.wind_fx.spindrift,other.cam.wind_fx.billows,other.cam.wind_fx.air_lines]:
				_check(((cam.cam.cull_mask & effect.layers) != 0) == (other == pl), "Cross-view weather")
	_check(main.last_flash != "New place marked on the World Map","Discovery leaked into shared banner")
	_check(main.exploration_map.snapshot(2).marker_id == "jade_mine","Missing Exchange pin")
	_check(main.exploration_map.snapshot(1).marker_id == "lantern_town","P2 moved P1's marker")
	_check(main.players[1].map_notice.visible,"Missing mine discovery notification")
	_check(main.exploration_map.snapshot(1).visited.has("jade_mine"),"Party didn't get the mine pin")
	for pl in main.players:
		_check(pl.map_notice.get_parent() == pl.tag,"Discovery belongs to the wrong view")
		var name_box: Rect2 = pl.tag.get_global_rect()
		var notice: Rect2 = pl.map_notice.get_global_rect()
		_check(pl.view.get_global_rect().grow(1).encloses(name_box),"Tag outside its view")
		_check(pl.view.get_global_rect().grow(1).encloses(notice),"Notice outside its view")
		_check(notice.position.y >= name_box.end.y+2.0,"Discovery overlaps player name")
	main.far_rest.tick(main, 0.0, true)
	for n in main.folk.all:                                          # (only those far from every player rest)
		if not n.is_physics_processing():
			for pl in main.players:
				_check(n.global_position.distance_to(pl.pet.global_position) > 78.0, "A neighbour of P%d is resting" % pl.slot)
	if rendered:
		RenderingServer.render_loop_enabled = true
		for frame in 3:
			await RenderingServer.frame_post_draw
		for pl in main.players:
			var calls: int = pl.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			_check(calls > 0, "Blank view for P%d" % pl.slot)
		if args.size() > 0:
			_check(root.get_texture().get_image().save_png(args[0]) == OK, "Screenshot failed")
		RenderingServer.render_loop_enabled = false
	for i in [1,2]:
		var pl = main.players[i]
		pl.pet.global_position = Vector3(2+i, .22, 8.0)
		pl.pet.velocity = Vector3.ZERO
		pl.cam.snap()
	for i in 100:
		await physics_frame
	_check(not main.players[1].map_notice.visible,"Stale map notice")
	for i in main.players.size():
		var pl = main.players[i]
		_check(pl.cam.cam.far == default_far[i] and not pl.route_hint.visible, "Outdoor camera failed to reset")
	# Validate quality changes and leaving locally, without writing settings.
	var save = load("res://scripts/save_game.gd")
	var original: int = save.get_setting("shadow_quality")
	for quality: int in [0,1,2]:
		save.settings["shadow_quality"] = quality
		main.apply_graphics_settings()
		for pl in main.players:
			var size: int = pl.vp.positional_shadow_atlas_size
			var full: int = [0,512,2048][quality]
			_check(size == (mini(1024,full) if pl.compact_shadows else full),"Wrong local shadow budget")
			if maxf(pl.view.size.x,pl.view.size.y) <= 1024 and quality == 2:
				_check(size == 1024,"Small view kept the full atlas")
	for slot in [5,4,3]:
		main._gone(main.player(slot))
	for pl in main.players:
		_check(pl.vp.positional_shadow_atlas_size == 2048,"Full-height shadow atlas not restored")
	save.settings["shadow_quality"] = original
	main.apply_graphics_settings()
	print("FIVE REGIONS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
