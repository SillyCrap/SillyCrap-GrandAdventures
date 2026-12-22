extends SceneTree
## Sky docks (scripts/buildings/harbour.gd): does a dolphin fit at every gangway without touching a plank, flapping and all, and
## can the biggest animal that rides (Casey, in a hat) walk from the land to the saddle, and down to the lower wharf?
##   godot --headless --path . --script res://tests/buildings_docks_qa.gd -- seeds=0-5 berths=1
var opt := {"seeds": "0-5", "berths": "1"}
var bad := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opt[kv[0]] = kv[1]
	_go.call_deferred()


func _go() -> void:
	var DOCKS = load("res://scripts/buildings/harbour.gd"); var ab: PackedStringArray = opt.seeds.split("-"); var turn := Basis(Vector3.UP, 0.7); var n := 0
	for i in range(int(ab[0]), int(ab[-1]) + 1):
		var world := Node3D.new(); root.add_child(world); var at := Transform3D(turn, Vector3(40, 60, -25)); var back := at.affine_inverse()
		var made: Array = DOCKS.harbour(world, at, i, {"berths": int(opt.berths), "snow": 0.5 * (i % 3)}, func(x, z): return at.origin.y - 45.0 if (back * Vector3(x, at.origin.y, z)).z > 0.6 else at.origin.y)
		var berths: Array = DOCKS.berths(made); _say(berths.size() == int(opt.berths), "%d: a berth for each dolphin (%d)" % [i, berths.size()])
		for b in berths:
			var gap: Vector3 = b.land - b.saddle; _say(gap.length() < 14.0 and absf(gap.y) < 0.3, "%d: you're set down where the ferry can reach" % i)
			var frame := Transform3D(Basis(Vector3.UP, b.yaw), b.saddle).affine_inverse(); var hits := {}
			for m in world.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null: continue
				var to: Transform3D = frame * m.global_transform; var box: AABB = to * m.mesh.get_aabb()
				for q in DOCKS.DOLPHIN:
					var room := AABB(Vector3(-q[2], q[3], q[0]), Vector3(q[2] * 2.0, q[4] - q[3], q[1] - q[0]))
					if not room.intersects(box): continue
					var f: PackedVector3Array = m.mesh.get_faces()
					for k in range(0, f.size(), 3):
						var t := [to * f[k], to * f[k + 1], to * f[k + 2]]
						for e in 3:
							if room.intersects_segment(t[e], t[(e + 1) % 3]): hits["%s %s" % [m.get_parent().name, ((t[0] + t[1] + t[2]) / 3.0).snappedf(0.1)]] = true; break
			_say(hits.is_empty(), "%d: nothing in the dolphin's way %s" % [i, str(hits.keys().slice(0, 4)) if hits else ""])
		await physics_frame; await physics_frame
		var space := world.get_world_3d().direct_space_state; var who := BoxShape3D.new(); who.size = Vector3(1.2, 1.9, 1.2); var walk: Node3D = made[-1]
		for b in berths:                                                     # straight down the gangway from the middle of the wharf
			var from: Vector3 = b.land + turn * Vector3(0, 0, -9.0); _say(_path(space, who, from, b.land + turn * Vector3(0, 0, 3.0)), "%d: a clear way out to the saddle" % i)
		var long: float = 0.0
		for c in walk.find_children("*", "CollisionShape3D", true, false): long = maxf(long, (walk.global_transform.affine_inverse() * c.global_transform * c.shape.get_debug_mesh().get_aabb()).end.z)
		_say(_path(space, who, walk.global_transform * Vector3(0, 0, -1.6), walk.global_transform * Vector3(0, 0, 0)), "%d: a way onto the stairs" % i)
		if berths: await _signals(world, made, berths[0], turn, i)
		if berths and i % 3 > 0: await _wings(world, made, berths[0], turn, i)
		n += 1; world.free()
	print("BUILDINGS DOCKS %s: %d docks, %d problems" % ["FAIL" if bad else "PASS", n, bad]); quit(1 if bad else 0)


## A dolphin comes in, waits, sets off, goes by, and stays well away. Does the snow know?
func _wings(world: Node3D, made: Array, berth: Dictionary, turn: Basis, i: int) -> void:
	var fly := Node3D.new(); fly.add_to_group("dolphin"); fly.set_meta("wingspan", 32.0); world.add_child(fly); var pet := Node3D.new(); pet.add_to_group("pet"); world.add_child(pet); pet.global_position = berth.land
	var airs := made.filter(func(m): return m.has_node("Downdraft")).map(func(m): return m.get_node("Downdraft")); var way: Node = airs[1]; var main: Node = airs[0]; var out := turn * Vector3(0, 0, 1); var side := turn * Vector3(1, 0, 0); var top := [0.0]; var s: Vector3 = berth.saddle
	var go := func(a: Vector3, b: Vector3, secs: float) -> void:
		top[0] = 0.0; var steps := int(secs * 60.0)
		for k in steps + 1: fly.global_position = a.lerp(b, float(k) / steps); await physics_frame; top[0] = maxf(top[0], way.blow)
	await go.call(s + out * 140.0, s + out * 135.0, 0.3); _say(top[0] < 0.02, "%d: far off, it lies still (%.2f)" % [i, top[0]])
	await go.call(s + out * 90.0 + Vector3(0, 20, 0), s, 3.0); _say(top[0] > 0.6, "%d: coming in blows it about (%.2f)" % [i, top[0]]); _say(way.left < 0.9, "%d: and there's less of it after (%.2f)" % [i, way.left])
	var drifts: Array = main.body.loose.filter(func(q): return q.get("drift", false)); _say(drifts.is_empty() or drifts.any(func(q): return main.body.state[q.id] > 0.2), "%d: the drifts thin out" % i)
	await go.call(s, s + Vector3(0, 0.02, 0), 2.6); _say(way.blow < 0.02, "%d: it settles while the dolphin waits (%.2f)" % [i, way.blow])
	await go.call(s, s + out * 90.0 + Vector3(0, 20, 0), 3.0); _say(top[0] > 0.5, "%d: setting off blows it about (%.2f)" % [i, top[0]])
	await go.call(s + out * 24.0 - side * 120.0, s + out * 24.0 + side * 120.0, 5.0); _say(top[0] > 0.3, "%d: so does going by (%.2f)" % [i, top[0]])
	pet.global_position += Vector3(500, 0, 0); await go.call(s + out * 90.0, s, 1.5); _say(top[0] < 0.35 and way.blow < 0.02, "%d: nobody there to see it: nothing happens" % i)


## Red smoke with nobody there, green when she's in and boarding, red again once she's off.
func _signals(world: Node3D, made: Array, berth: Dictionary, turn: Basis, i: int) -> void:
	var pet := Node3D.new(); pet.add_to_group("pet"); world.add_child(pet); pet.global_position = berth.land; var post: Node = null
	for m in made:
		if m.has_node("BerthSignal") and m.has_meta("berth") and m.get_meta("berth") == berth: post = m.get_node("BerthSignal")
	_say(post != null, "%d: a signal at the gangway" % i)
	if post == null: return
	var script := GDScript.new(); script.source_code = "extends Node3D\nvar ready_ := false\nvar secs := 9.0\nfunc boards(at): return ready_ and global_position.distance_to(at) < 3.0\nfunc goes_in(): return secs\n"; script.reload()
	var fly := Node3D.new(); fly.set_script(script); fly.add_to_group("dolphin"); world.add_child(fly); fly.global_position = berth.saddle + turn * Vector3(0, 10, 60)
	var wait := func() -> void: for k in 30: await physics_frame; await process_frame
	await wait.call(); _say(not post.open and post.smoke._alive > 10 and post.smoke.tint == post.TINT[false], "%d: red with nobody there" % i)
	fly.global_position = berth.saddle; await wait.call(); _say(not post.open, "%d: red while she's not taking anybody" % i)
	fly.ready_ = true; await wait.call(); _say(post.open and post.smoke.tint == post.TINT[true] and post.changes == 1, "%d: green when she is" % i)
	fly.ready_ = false; await wait.call(); _say(not post.open and post.changes == 2, "%d: and red again" % i)
	pet.global_position += Vector3(900, 0, 0); await wait.call(); var were: int = post.smoke.steps; await wait.call(); _say(post.smoke.steps == were, "%d: nobody there to see it: no smoke" % i); fly.free(); pet.free()


## Room for them all the way along, and boards underfoot.
func _path(space: PhysicsDirectSpaceState3D, who: Shape3D, a: Vector3, b: Vector3) -> bool:
	var n := ceili(a.distance_to(b) / 0.5)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n); var q := PhysicsShapeQueryParameters3D.new(); q.shape = who; q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.25, 0))
		var hit := space.intersect_shape(q, 1); var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0)))
		if hit or under.is_empty(): print("     at %.1f m: %s" % [a.distance_to(p), "nothing to stand on" if under.is_empty() else hit[0].collider.get_path()]); return false
	return true


func _say(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("  NO  ", what)
