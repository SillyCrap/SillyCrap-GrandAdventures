extends SceneTree
## Doors that swing and windows you can jump through, with somebody pet-sized. (tests/run_tests.gd does it with the real ones.)
##   godot --headless --path . --fixed-fps 60 --script res://tests/buildings_doors_qa.gd
class Somebody extends CharacterBody3D:
	var jump_v := 11.5
	var body_h := 1.05
	var swats := []
	func swatted(dir: Vector3, fast: float) -> void: swats.append(fast); velocity = dir * clampf(fast * 1.5, 4.0, 8.0) + Vector3.UP * 2.4

const DOOR := preload("res://scripts/buildings/swing_door.gd")
var bad := 0
var only := ""                       # doors, or a style
var world: Node3D


func _initialize() -> void:
	create_timer(1200.0).timeout.connect(quit.bind(2)); _go.call_deferred()


func ok(yes: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if yes else "FAIL", what]); bad += int(not yes)


func _go() -> void:
	world = Node3D.new(); root.add_child(world); var ground := StaticBody3D.new(); var g := CollisionShape3D.new(); g.shape = WorldBoundaryShape3D.new(); ground.add_child(g); world.add_child(ground)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.trim_prefix("only=")
	if only in ["", "doors"]: await _doors()
	if only in ["", "bells"]: await _bells()
	if not only in ["doors", "bells"]: await _windows()
	print("DOORS %s" % ["PASS" if bad == 0 else "FAIL"]); quit(1 if bad else 0)


func somebody(at: Vector3) -> Somebody:
	var w := Somebody.new(); w.add_to_group("pet"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.9, 0.95, 0.9); c.shape = b; c.position.y = 0.475; w.add_child(c); world.add_child(w); w.global_position = at
	return w


## Go at [v] for [t] seconds, and stop there for [then].
func go(w: Somebody, v: Vector3, t: float, then := 0.0) -> void:
	for i in int((t + then) * 60.0):
		if w.swats.is_empty():
			var want := v if i < t * 60.0 else Vector3.ZERO; w.velocity.x = want.x; w.velocity.z = want.z
		else: w.velocity.x = move_toward(w.velocity.x, 0.0, 9.0 / 60.0); w.velocity.z = move_toward(w.velocity.z, 0.0, 9.0 / 60.0)
		w.velocity.y -= 0.5; w.move_and_slide()
		await physics_frame


func _doors() -> void:
	for fast in [2.5, 5.0, 13.0]:                                         # straight through: walking, running, charging
		var d = DOOR.hang(world, BoxMesh.new(), Transform3D(Basis.IDENTITY, Vector3(-0.45, 0, 0)), Vector2(0.9, 2.1)); await physics_frame; await physics_frame
		var w := somebody(Vector3(0, 0.02, 2.4)); await physics_frame
		await go(w, Vector3(0, 0, -fast), 5.0 / fast)
		ok(w.position.z < -1.6 and w.swats.is_empty(), "at %.1f m/s they go through and it doesn't touch them: z %.2f, angle %.2f, swats %s" % [fast, w.position.z, d.angle, w.swats])
		var shut := 0.0
		w.position = Vector3(0, 0.02, -30)
		for i in 900:
			await physics_frame
			shut += 1.0 / 60.0
			if not d.is_physics_processing(): break
		ok(absf(d.angle) < 0.02 and shut < 14.0, "and it swings to by itself, in %.1f s" % shut)
		d.free(); w.free()
	# butt it and stand there: it comes back
	for q in [[9.0, true], [2.5, false]]:
		var d = DOOR.hang(world, BoxMesh.new(), Transform3D(Basis.IDENTITY, Vector3(-0.45, 0, 0)), Vector2(0.9, 2.1)); await physics_frame; await physics_frame
		var w := somebody(Vector3(0.1, 0.02, 1.0)); await physics_frame
		while w.position.z > 0.47: await go(w, Vector3(0, 0, -q[0]), 0.017)
		await go(w, Vector3(0, 0, 3.0), 0.05, 2.6)
		ok((w.swats.size() > 0) == q[1], "hit it at %.1f m/s and stand there: %s (banged %d times); they end up at z %.2f" % [q[0], "it gets them, at %.1f m/s" % w.swats[0] if w.swats else "nothing", d.bangs, w.position.z])
		d.free(); w.free()

	# out on to a balcony, and along it: the leaf stands square across it, and has to give
	for fast in [3.0, 6.0]:
		var d = DOOR.hang(world, BoxMesh.new(), Transform3D(Basis.IDENTITY, Vector3(-0.45, 0, 0)), Vector2(0.9, 2.1)); var rail := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(12, 1.0, 0.1); c.shape = b; rail.add_child(c); world.add_child(rail); rail.position = Vector3(0, 0.5, 1.75); await physics_frame; await physics_frame
		var w := somebody(Vector3(0.05, 0.02, -1.6)); await physics_frame
		while w.position.z < 1.05: await go(w, Vector3(0, 0, fast), 0.017)
		await go(w, Vector3(-fast, 0, 0), 5.0 / fast)
		ok(w.position.x < -2.0 and w.swats.is_empty(), "out of a door and past the leaf at %.1f m/s: x %.2f, angle %.2f, swats %s" % [fast, w.position.x, d.angle, w.swats])
		w.position = Vector3(0, 0.02, -30); for i in 900: await physics_frame; if not d.is_physics_processing(): break
		ok(absf(d.angle) < 0.02, "and it comes to again"); d.free(); w.free(); rail.free()

## They ring by themselves, more in a wind, only if there's somebody to hear; and when they're bumped.
func _bells() -> void:
	var maker = load("res://scripts/buildings/building_maker.gd"); var n: Node3D = maker.make({"style": "house", "seed": 4, "has": {"chime": true}, "pieces": {"hanging": "bell"}}); world.add_child(n); await physics_frame
	var body = n.get_node("Body"); var kinds := {}
	for q in body.bells: kinds[q.rings] = true
	ok(kinds.has("chime"), "a building with bells and chimes: %d of them, %s" % [body.bells.size(), ", ".join(kinds.keys())])
	var wind = root.get_node("Wind"); wind.set_process(false); var w := somebody(Vector3(0, 0.1, 9)); var rung := []
	for blow in [0.5, 2.5, 9.0]:
		wind.current = Vector3(blow, 0, 0); body.rung = 0
		for i in 60 * 30: wind.t += 1.0 / 60.0; await physics_frame           # (lulls and gusts go by)
		rung.append(body.rung)
	ok(rung[0] <= 1 and rung[1] in range(2, 16) and rung[2] > rung[1] * 3, "in half a minute: %d in still air, %d in a breeze, %d in a gale" % rung)
	w.position = Vector3(0, 0.1, 90)
	for i in 60 * 3: await physics_frame                                  # (they swing on for a bit)
	body.rung = 0
	for i in 60 * 10: await physics_frame
	ok(body.rung == 0, "and nobody about: %d" % body.rung)
	var q: Dictionary = body.bells[0]; body.smash_at(true, n.to_global(q.box.get_center()), Vector3.BACK); ok(body.rung == 1 and body.state[q.id] < 0.9, "a butt rings it, and doesn't break it")
	n.free(); w.free()


func _windows() -> void:
	var maker = load("res://scripts/buildings/building_maker.gd")
	for q in [["dock", 5], ["house", 1], ["temple", 2], ["workshop", 1], ["stilt", 1]]:
		if only != "" and only != q[0]: continue
		var n: Node3D = maker.make({"style": q[0], "seed": q[1], "walk_in": true, "porch_rail": false, "has": {"plant": false, "street": false, "yard": false, "guard": false, "vine": false}, "green": 0.0}); world.add_child(n); await physics_frame
		var body = n.get_node("Body"); var hole: CollisionShape3D; var id := 0
		for k in body.panes:
			var c: CollisionShape3D = body.panes[k]
			if c.global_basis.z.z > 0.8 and (hole == null or c.global_position.y < hole.global_position.y): hole = c; id = k
		if hole == null:
			ok(false, "%s %d has a window at the front you can get through" % q); n.free()
			continue
		var at := hole.global_position; var floor_y: float = at.y - hole.shape.size.y * 0.5 - 0.75; print("  %s %d: the hole's %.2f x %.2f" % [q[0], q[1], hole.shape.size.x, hole.shape.size.y])
		for way in [["shut", 3.0], ["shut", 8.0], ["out", 3.5], ["out", 8.0]]:
			body._own()
			for z in body.loose: body.state[z.id] = 0.0
			body._mends.clear(); hole.disabled = false
			if way[0] == "out": body._own(); body.smash_at(true, at, Vector3.BACK)
			await physics_frame; await physics_frame
			var through := 0; var tries := 0
			for off in [-0.4, 0.0, 0.4]:
				for early in [0.9, 1.2, 1.6]:                                     # how far from it they jump, at a walk; further at a run
					var ledge := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(6, 0.2, 5); c.shape = b; ledge.add_child(c); world.add_child(ledge); ledge.position = Vector3(at.x, floor_y - 0.1, at.z + 2.62)
					if way[0] == "shut": hole.disabled = false; body.state[id] = 0.0; body.state[body.loose[id - 1].pane] = 0.0
					var w := somebody(Vector3(at.x + off, floor_y + 0.02, at.z + 4.5)); await physics_frame
					var jumped := false; tries += 1
					for i in 200:
						if not jumped and w.position.z - at.z < early * maxf(1.0, way[1] / 4.0): jumped = true; w.velocity.y = 11.5 if w.is_on_floor() else w.velocity.y
						w.velocity.x = move_toward(w.velocity.x, 0.0, 0.5); w.velocity.z = -way[1]; w.velocity.y -= 0.5; var before := w.velocity; var was := w.is_on_floor(); w.move_and_slide()
						for k in w.get_slide_collision_count():
							var hit := w.get_slide_collision(k); var o := hit.get_collider()
							if not was and hit.get_normal().z > 0.5 and way[1] > 6.0 and o.has_method("dive_at") and o.dive_at(hit.get_position(), hit.get_normal()): w.velocity.z = before.z * 0.9
						if w.position.z < at.z - 0.9:
							through += 1
							break
						await physics_frame
					if w.position.z > at.z - 0.9 and not (way[0] == "shut" and way[1] < 6.0): print("      stuck: off %.1f, jumped %.1f away: at %s, the hole's bottom is at %.2f, %s, against %s" % [off, early, w.position.snappedf(0.01), at.y - hole.shape.size.y * 0.5, at.snappedf(0.01), _against(w)])
					w.free(); ledge.free()
			if way[0] == "shut" and way[1] < 6.0: ok(through == 0, "  whole, at a walk: %d of %d get through" % [through, tries])
			else: ok(through >= tries - 1, "  %s, at %.1f m/s: %d of %d get through" % ["broken" if way[0] == "out" else "whole", way[1], through, tries])
		n.free()


func _against(w: CharacterBody3D) -> String:
	var out := []
	for k in w.get_slide_collision_count():
		var hit := w.get_slide_collision(k); var o := hit.get_collider(); var c = o.shape_owner_get_owner(o.shape_find_owner(hit.get_collider_shape_index())); out.append("%s at %s size %s" % [hit.get_normal().snappedf(0.1), c.global_position.snappedf(0.01), c.shape.size.snappedf(0.01) if c.shape is BoxShape3D else "?"])
	return ", ".join(out)
