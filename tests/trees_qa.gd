extends SceneTree
## Hit a pine: it swings, its snow comes down in goes and lies in a heap, a twig or two fall off, and whoever walks into a twig kicks it along.
##   godot --headless --fixed-fps 60 --path . --script res://tests/trees_qa.gd
##   (with a screen)  … -- out=/tmp/hit      pictures of it happening: hit_0.png …
var bad := 0; var looked := 0; var out := ""


func _initialize() -> void: _run.call_deferred()
func check(ok: bool, what: String) -> void: looked += 1; bad += 0 if ok else 1; print("%s %s" % ["ok  " if ok else "BAD ", what])
func wait(secs: float) -> void: for i in int(secs * 60.0): await physics_frame      # (with --fixed-fps 60, whatever the machine can draw)


func shot(n: int) -> void:
	if out == "": return
	if n > 6: quit()
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s_%d.png" % [out, n])


func _run() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	var world := Node3D.new(); root.add_child(world); current_scene = world
	if out != "": load("res://tools/game_light.gd").on(world, "", Vector2(-24, -35)); var eye := Camera3D.new(); eye.fov = 60; world.add_child(eye); eye.look_at_from_position(Vector3(3.4, 2.4, 9.5), Vector3(0, 3.6, 0)); eye.current = true
	var land: Node3D = load("res://scripts/land/land_maker.gd").make({"size": Vector2(50, 50), "form": func(_p, _h, _n): return 0.0, "high": 1.0, "snow": 0.9, "seed": 3, "scatter": {"pine": {"per": 0.03, "size": [0.9, 1.1]}, "boulder": false, "snag": false, "log": false, "stump": false}}); world.add_child(land); await wait(0.3)
	var things = get_nodes_in_group("land_things")[0]; var i := -1; var least := 99.0
	for k in things.list.size(): var t: Array = things.list[k]; if t[0].name == "pine" and t[5] > 0.4 and Vector2(t[4].origin.x, t[4].origin.z).length() < least: least = Vector2(t[4].origin.x, t[4].origin.z).length(); i = k
	check(i >= 0, "there's a pine with snow on it"); if i < 0: quit(1); return
	var t: Array = things.list[i]; var at: Vector3 = things.to_global(t[4].origin); var most: float = t[5]
	if out != "": var eye := root.get_camera_3d(); eye.look_at_from_position(at + Vector3(2.6, 2.6, 9.0), at + Vector3(0, 3.8, 0))
	await wait(0.4); await shot(0)
	check(things.smash_at(false, at + Vector3(0.4, 1.0, 0.3), Vector3(0.8, 0, 0.6)), "a hit's a hit"); await wait(0.25); await shot(1); await wait(0.25); await shot(2); await wait(1.0); await shot(3)
	check(t[8] < most * 0.6 and t[8] > 0.1, "some of its snow's come down (%.2f of %.2f left)" % [t[8], most]); check(get_nodes_in_group("fallen_snow").size() >= 1, "and lies in a heap")
	things.smash_at(true, at + Vector3(0.4, 1.0, 0.3), Vector3(0.8, 0, 0.6)); await wait(0.4); await shot(4); await wait(0.8); await shot(5); check(t[8] < 0.05, "hit it hard and the rest does (%.2f left)" % t[8])
	var twigs := get_nodes_in_group("twig"); check(not twigs.is_empty(), "%d twig(s) came off" % twigs.size()); await wait(3.0); await shot(6)
	for n in 30: things.smash_at(true, at + Vector3(0.4, 1.0, 0.3), Vector3(0.8, 0, 0.6))
	await wait(3.0); twigs = get_nodes_in_group("twig"); check(twigs.size() <= 12, "but never a woodpile (%d)" % twigs.size()); var low := 0
	for w in twigs: low += 1 if w.linear_velocity.length() < 0.3 and (absf(w.global_position.y - at.y) < 0.9 or absf(w.global_position.y - at.y - 3.75) < 0.6) else 0      # (or it's caught in a tree)
	check(low == twigs.size(), "they come to rest on the ground, or caught in a tree (%d of %d) %s" % [low, twigs.size(), twigs.map(func(w): return snappedf(w.global_position.y - at.y, 0.1))])
	var w: RigidBody3D = null
	for q in twigs: if absf(q.global_position.y - at.y) < 0.4 and Vector2(q.global_position.x - at.x, q.global_position.z - at.z).length() > 1.2: w = q
	if w:
		var o := (w.global_position - at) * Vector3(1, 0, 1); var p = load("res://scripts/pet.gd").new(); p.setup("stiffles", "p1_"); world.add_child(p); p.controlled = true; p.global_position = w.global_position + o.normalized() * 2.4 + Vector3.UP * 0.3; p.forced = {"move": Vector3.ZERO}; await wait(0.5)
		var was := w.global_position; p.forced = {"move": -o.normalized().rotated(Vector3.UP, 0.12)}; await wait(1.6); check(is_instance_valid(w) and w.global_position.distance_to(was) > 0.25, "walk into one and it's kicked along (%.1f m)" % (w.global_position.distance_to(was) if is_instance_valid(w) else -1.0)); p.forced = {"move": Vector3.ZERO}
	var one = load("res://scripts/props/tree.gd").new().build(Vector3(-30, 0, 0), 5.0, StandardMaterial3D.new(), StandardMaterial3D.new()); world.add_child(one); await wait(0.2); one.smash_at(false, Vector3(-29.5, 1, 0), Vector3.RIGHT); await wait(1.0)
	check(one.white < one.FULL * 0.6 and one.white > 0.1, "a tree on its own drops some too (%.2f)" % one.white); one.smash_at(true, Vector3(-29.5, 1, 0), Vector3.RIGHT); await wait(1.0); check(one.white < 0.05, "and then the rest (%.2f)" % one.white)
	t[6] = 0.6; await wait(1.2); check(t[8] > most * 0.85, "and it snows again (%.2f)" % t[8])
	print("%d looked at, %d bad" % [looked, bad]); quit(1 if bad else 0)
