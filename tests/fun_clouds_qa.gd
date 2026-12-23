extends SceneTree
## Up the clouds of Bee-lantis (scripts/world/fun_clouds.gd): a goat and a llama go from the west balcony to the big soft one, every hop's a note higher, there's honey at the top,
## and whoever falls off gets fetched: in one go, without a jump, back to where they last stood.
##   godot --headless --path . --fixed-fps 60 --script res://tests/fun_clouds_qa.gd [-- who=stiffles|larry]
var bad := 0; var city: Node3D; var clouds


func check(ok: bool, what: String) -> void: print("CLOUDS ", "ok   " if ok else "BAD  ", what); bad += 0 if ok else 1


func _initialize() -> void: run.call_deferred()


func run() -> void:
	var who := ["stiffles", "larry"]
	for a in OS.get_cmdline_user_args(): if a.begins_with("who="): who = [a.substr(4)]
	var world := Node3D.new(); root.add_child(world); current_scene = world; city = load("res://scripts/bee_latis_arrival.gd").new(); world.add_child(city); clouds = city.get_node("FunClouds")
	for i in 5: await physics_frame
	for name: String in who: await up(world, name)
	print("CLOUDS PASS" if bad == 0 else "CLOUDS %d BAD" % bad); quit(mini(bad, 1))


func up(world: Node3D, name: String) -> void:
	var p = load("res://scripts/pet.gd").new(); p.setup(name, "p1_"); world.add_child(p); p.controlled = true; p.forced = {"move": Vector3.ZERO}; p.global_position = Vector3(-26, -3.6, -42.6)
	for i in 50: await physics_frame
	check(p.is_on_floor(), name + " stands on the west balcony"); clouds.fed = false; clouds.step = -1; clouds._last = null; clouds._when = -99.0
	# out through the gap, and from one to the next
	var next := 0; var t := 0; var high := -99.0; var notes := []; var first := Vector3(-30.9, -3.8, -43.7); var there := false; var lost := false
	while t < 60 * 30 and next < clouds.pads.size():
		t += 1; var c = clouds.pads[next]; var to: Vector3 = first if not there else c.global_position; var d: Vector3 = (to - p.global_position) * Vector3(1, 0, 1); if not there and d.length() < 0.6: there = true
		var edge: bool = there and p.is_on_floor(); p.forced = {"move": d.normalized() * clampf(d.length() / 1.2, 0.0, 1.0), "jump": edge, "hold": there}; await physics_frame
		high = maxf(high, p.global_position.y - c.home.y); if clouds.lifts.has(p): lost = true; break
		if clouds._last == c: notes.append(clouds.step); next += 1
	check(next == clouds.pads.size() and not lost, "%s gets all the way up (%d of %d clouds, %.1f s)" % [name, next, clouds.pads.size(), t / 60.0]); check(notes == range(clouds.pads.size()), "%s: every one's a note higher %s" % [name, notes]); check(clouds.fed, name + " finds the honey"); check(clouds.show_.calls.has(name), "and the cloud that looks like %s has jumped" % name)
	# on the big one: hold it, and up you go; let go, and it settles
	p.forced = {"move": Vector3.ZERO, "hold": true, "jump": true}; high = -99.0
	for i in 200: await physics_frame; high = maxf(high, p.global_position.y); p.forced = {"move": (clouds.pads[-1].global_position - p.global_position) * Vector3(0.5, 0, 0.5), "hold": true, "jump": p.is_on_floor()}
	check(high - clouds.NINE[0].y > 2.6 and high - clouds.NINE[0].y < 7.0, "%s bounces %.1f m high on it" % [name, high - clouds.NINE[0].y]); p.forced = {"move": Vector3.ZERO}
	for i in 200: await physics_frame
	check(p.is_on_floor() and absf(p.velocity.y) < 1.5, "%s comes to rest (%.2f m/s)" % [name, p.velocity.y]); var stood: Vector3 = p.global_position; check(stood.y > clouds.NINE[0].y - 0.9 and stood.y < clouds.NINE[0].y + 0.5, "%s stands on it, not in it (%.2f)" % [name, stood.y - clouds.NINE[0].y])
	# over the edge
	for way in [Vector3(-1, 0, 0.3), Vector3(0.2, 0, 1)]:
		var caught := false; var most := 0.0; var was: Vector3 = p.global_position; var low := 99.0; t = 0
		while t < 60 * 20:
			t += 1; p.forced = {"move": Vector3.ZERO if caught else way.normalized()}; await physics_frame; most = maxf(most, was.distance_to(p.global_position)); was = p.global_position; low = minf(low, was.y); if clouds.lifts.has(p): caught = true
			elif caught: break
		check(caught and t < 60 * 14, "%s falls off, and gets fetched (%.1f s, down to %.1f)" % [name, t / 60.0, low]); check(most < 0.6, "%s: no jump on the way (%.2f m at most from one moment to the next)" % [name, most])
		for i in 90: await physics_frame
		check(p.is_on_floor() and p.global_position.distance_to(stood) < 4.5 and not p.frozen, "%s stands where it was, near enough (%.1f m)" % [name, p.global_position.distance_to(stood)])
	p.queue_free(); for i in 3: await physics_frame
