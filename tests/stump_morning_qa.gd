extends SceneTree
## A new story starts at home (scripts/world/stump_morning.gd): the way the title screen starts it, with one player, with five at
## once, and with five of whom nobody's Stiffles or Larry. Does everybody get a place of their own, get up, and get out of the door?
##   godot --headless --path . --fixed-fps 60 --script res://tests/stump_morning_qa.gd -- cast=one|five|others
var main; var lv; var home; var bad := 0; var done := 0

func _initialize() -> void: _run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1; bad += int(not ok); print("%s %s" % ["ok  " if ok else "BAD ", what])
func frames(n: int) -> void: for i in n: await physics_frame

func _run() -> void:
	var cast := "five"
	for a in OS.get_cmdline_user_args(): if a.begins_with("cast="): cast = a.get_slice("=", 1)
	var game = root.get_node("Game"); main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	while main.pause == null or not main.is_processing(): await process_frame
	lv = main.level; home = lv.home; await frames(20)
	var C = load("res://scripts/characters.gd")
	if cast == "others": C.ALL = ["Casey", "Cheeks", "Walter", "Belton", "Granny Ram"].map(func(n): return C.named(n)) + C.ALL.filter(func(d): return d.name in ["Stiffles", "Larry"])
	var devices := [-1] if cast == "one" else [-1, 100, 101, 102, 103]
	await main._finish_title_adventure({"fresh": true, "devices": devices, "host": false}); await frames(3)
	print("  playing: ", main.players.map(func(pl): return pl.pet.char_name)); check(main.players.size() == devices.size(), "everybody's in (%d)" % main.players.size())
	check(home.fire(lv) != null and game.checkpoint.distance_to(home.fire(lv).checkpoint_position()) < 0.1, "if anything happens, they're back in the yard")
	check(main.exploration_map.to_save().is_empty(), "nothing on the map yet")
	var all: Array = main.all_pets().filter(func(p): return not p.roster_dormant)
	check(all.all(func(p): return home.indoors(p.global_position)), "all of them at home"); var near := INF
	for i in all.size(): for j in i: near = minf(near, all[i].global_position.distance_to(all[j].global_position))
	check(all.size() < 2 or near > 1.5, "and nobody on top of anybody (%.2f m)" % near)
	await frames(60); var heroes: Array = all.filter(func(p): return p in [main.stiffles, main.larry])
	check(heroes.all(func(p): return p.dozing and p.cur_anim == "sleep"), "Stiffles and Larry are asleep (%d)" % heroes.size()); check(all.all(func(p): return p in heroes or not p.visible), "and the rest aren't here yet")
	var was := {}; for p in all: was[p] = p.global_position
	await frames(60 * 11)
	check(all.all(func(p): return p.visible and not p.dozing and p.model_root.scale.distance_to(Vector3.ONE) < 0.2), "everybody's up"); check(main.get_node_or_null("StumpMorning") == null, "and that was the morning")
	for p in all: if p.controlled: check(home.indoors(p.global_position) and p.is_on_floor() and p.global_position.distance_to(was[p]) < 1.6, "%s is on the floor, near where they came in (%.1f m)" % [p.char_name, p.global_position.distance_to(was[p])])
	# Out of the door, everybody at once, the way players do it; and on to the fire.
	var door: Vector3 = home.doorway(); var out: Vector3 = door + home.house.global_basis.z * 3.4; var left: Array = main.players.map(func(pl): return pl.pet); var step := {}; var slow := 0.0
	for p in left: step[p] = 0
	for i in 60 * 40:
		for p in left:
			var to: Vector3 = [home.house.to_global(Vector3(0, 0, 2.4)), door, out, game.checkpoint_spawn_for(left.find(p) + 1)][mini(step[p], 3)] - p.global_position
			if step[p] < 4 and Vector2(to.x, to.z).length() < (1.0 if step[p] < 3 else 0.7): step[p] += 1
			p.forced = {"move": Vector3.ZERO if step[p] >= 4 else Vector3(to.x, 0, to.z).normalized() * 0.7}
		await physics_frame
		slow = i / 60.0
		if i % 120 == 119 and i > 300: print("  still at it: ", left.filter(func(p): return step[p] < 4).map(func(p): return [p.char_name, step[p], home.house.to_local(p.global_position).snappedf(0.1), p._past.size(), snappedf(p._jam, 0.01)]))
		if left.all(func(p): return step[p] >= 4): break
	for p in left: check(step[p] >= 4, "%s got out and over to the fire (%d, at %s)" % [p.char_name, step[p], home.house.to_local(p.global_position).snappedf(0.1)])
	print("  out in %.1f s" % slow)
	if cast == "one":
		await frames(240); check(main.larry.global_position.distance_to(main.stiffles.global_position) < 7.0, "Larry came along (%.1f m)" % main.larry.global_position.distance_to(main.stiffles.global_position))
		main.stiffles.global_position = home.bunk(-1); await frames(20); var pl = main.join(2, 100); var p3 = main.join(3, 101); await frames(150)
		check(p3 != null and p3.pet.visible and home.indoors(p3.pet.global_position) and p3.pet.is_on_floor(), "somebody who joins while you're in drops in on the floor %s" % str("nobody came" if p3 == null else [p3.pet.char_name, p3.pet.visible, p3.pet.is_on_floor(), home.house.to_local(p3.pet.global_position).snappedf(0.1)]))
		# Somebody changes character: plop, a drop of honey, and out of it pops the new one, in the same place.
		for n in ["Casey", "Larry", "Stiffles", "Ralph"]:
			var seat = main.player(1); var old = seat.pet; var at: Vector3 = old.global_position; var took: bool = main.play_as(seat, n); await frames(2); var p = seat.pet
			check(took and p.char_name == n and p.controlled and p.global_position.distance_to(at) < 1.3, "now %s, where the other one was (%.2f m)" % [n, p.global_position.distance_to(at)])
			check(not p.model_root.visible and root.find_children("HoneySwap*", "", true, false).size() >= 2, "  a drop of honey first")
			await frames(24); p.forced = {"move": Vector3(0, 0, 0.6)}; await frames(12); p.forced = {}; await frames(60)
			check(p.model_root.visible and p.model_root.scale.distance_to(Vector3.ONE) < 0.25 and p.is_on_floor(), "  then there they are"); check(root.find_children("HoneySwap*", "", true, false).is_empty(), "  and nothing's left over")
			if is_instance_valid(old) and not old.is_queued_for_deletion(): check(old.roster_dormant or old.visible and old.model_root.visible and old.model_root.scale.distance_to(Vector3.ONE) < 0.25, "  %s %s" % [old.char_name, "has gone home" if old.roster_dormant else "is still about"])
	else:
		var pads: Array = main.players.map(func(q): return game.checkpoint_spawn_for(q.slot)); var close := INF
		for i in pads.size(): for j in i: close = minf(close, pads[i].distance_to(pads[j]))
		check(close > 1.3, "five places round the fire (%.2f m)" % close)
	print("STUMP MORNING %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)
