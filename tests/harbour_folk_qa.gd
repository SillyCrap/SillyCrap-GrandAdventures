extends SceneTree
## Cloud Dock's floating harbour in the whole game (docs/cloud-dock.md): a real player jumps off the end of the flying club's ramp and the wind puts them back; knocks the bag that snores
## and it moves out of the way; leaves prints in the snow while the island's on its way up; and everybody who's about has their feet on something.
var main; var h; var folk; var LIFE; var bad := 0; var done := 0; var space: PhysicsDirectSpaceState3D

func _initialize() -> void: create_timer(500.0).timeout.connect(quit.bind(2)); run.call_deferred()
func check(ok: bool, what: String) -> void:
	done += 1; if not ok: bad += 1
	print(("ok   " if ok else "BAD  ") + what)
func up(p: Vector3) -> Vector3: return h.island.to_global(p)
func place(who, at: Vector3) -> void: who.global_position = up(at) + Vector3.UP * 0.4; who.velocity = Vector3.ZERO; who.controlled = true; who.forced = {"move": Vector3.ZERO}


func run() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4000:
		await process_frame
		if main.get("level") != null and main.level and main.level.is_inside_tree() and main.level.campfires.size() > 20 and main.get("stiffles") != null: break
	main.start(0); for i in 30: await physics_frame
	h = main.level.passenger_network.island_harbor; folk = h.island.get_node("HarbourFolk"); space = main.level.get_world_3d().direct_space_state; LIFE = load("res://scripts/land/life.gd"); var pet = main.stiffles
	if main.get("larry"): main.larry.global_position = Vector3(1, 1, 5)
	place(pet, Vector3(214.0, 34.7, -57.5)); for i in 240: await physics_frame
	check(folk.hands.size() == folk._who().size(), "%d residents, all of them made" % folk.hands.size()); check(folk.awake, "and awake, with somebody here")
	# feet on something
	for n in folk.hands:
		var worst := 0.0; var where := Vector3.ZERO; var spots: Array = [n.position] if n.day.is_empty() else n.day.filter(func(s): return s[0] in ["stand", "work", "walk"]).map(func(s): return s[2])
		for p: Vector3 in spots:
			var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(up(p + Vector3.UP * 0.9), up(p + Vector3.DOWN * 1.5), 1)); var off: float = absf(r.position.y - up(p).y) if not r.is_empty() else 9.0
			if off > worst: worst = off; where = p
		check(worst < 0.16, "%s has their feet on the ground (%.2f off at %s)" % [n.char_name, worst, where.snappedf(0.1)])
	# the queue goes round
	var one = folk.hands.filter(func(n): return n.ring == 0)[0]; place(pet, one.position + Vector3(-9.0, 0.6, 0.0)); for i in 120: await physics_frame      # (nobody moves up while there's nobody near enough to see them)
	var from: Vector3 = one.position; for i in 360: await physics_frame
	check(from.distance_to(one.position) > 0.8, "the queue moves up (%.1f m)" % from.distance_to(one.position))
	# prints, going up
	var before := 0; var on := 0
	for p: Vector2 in [Vector2(192.0, -52.6), Vector2(275.6, -58.0), Vector2(199.0, -55.0), Vector2(222.0, -47.0)]: var q: Vector3 = up(Vector3(p.x, h.top(p.x, p.y), p.y)); before += 1; if LIFE.under(self, q) != null: on += 1
	check(on == before, "the ground feels a foot on it, wherever the island is (%d of %d)" % [on, before])
	# off the end of the ramp
	place(pet, h.place.RUNWAY[0] + Vector3(4.0, 0.7, -1.0)); for i in 20: await physics_frame
	var d: Vector3 = h.place.RUNWAY[1] - h.place.RUNWAY[0]; d.y = 0.0; d = d.normalized(); var low := INF; var landed := -1
	for i in 900:
		pet.forced = {"move": d if folk.caught == 0 else Vector3.ZERO, "jump": folk.caught == 0 and h.island.to_local(pet.global_position).x > 235.2}; await physics_frame; low = minf(low, h.island.to_local(pet.global_position).y)
		if folk.caught > 0 and landed < 0 and not pet.frozen and pet.is_on_floor(): landed = i; break
	var at: Vector3 = h.island.to_local(pet.global_position); check(folk.caught == 1 and landed > 0, "jumps off the ramp, and the wind has them (down to %.1f)" % low); check(Vector2(at.x - 224.4, at.z + 51.2).length() < 5.0 and absf(at.y - 34.6) < 0.8, "and puts them back on the yard, at %s" % at.snappedf(0.1)); check(not pet.fainted and not pet.has_meta("dolphin_ride"), "in one piece")
	# the bag
	var bag = folk.bag; var was: Vector3 = bag.position; place(pet, bag.position + Vector3(2.4, 0.3, 0.2)); for i in 15: await physics_frame
	for i in 240:
		var to: Vector3 = bag.global_position - pet.global_position; to.y = 0.0; pet.forced = {"move": to.normalized(), "action": i % 40 == 5}; await physics_frame
		if bag.woken > 0: break
	check(bag.woken == 1, "hit the bag, and it wakes up"); pet.forced = {"move": Vector3.ZERO}; for i in 150: await physics_frame
	var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(bag.global_position + Vector3.UP * 1.5, bag.global_position + Vector3.DOWN, 1, [bag.get_rid()])); check(bag.position.distance_to(was) > 1.5 and not g.is_empty() and absf(g.position.y - bag.global_position.y) < 0.12, "hops off and sits down somewhere else (%.1f m)" % bag.position.distance_to(was))
	print("HARBOUR FOLK %s: %d looked at, %d bad" % ["PASS" if bad == 0 else "FAIL", done, bad]); quit(1 if bad else 0)
