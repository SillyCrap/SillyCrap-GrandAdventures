extends SceneTree
## The sign at home: hit it and it wobbles and its snow comes down; the third time it smacks whoever it was flat, and stands up again.
##   godot --headless --fixed-fps 60 --path . --script res://tests/touchy_sign_qa.gd          (with a screen: -- out=/tmp/sign  for pictures)
var bad := 0; var looked := 0; var out := ""; var shots := 0


func _initialize() -> void: _run.call_deferred()
func check(ok: bool, what: String) -> void: looked += 1; bad += 0 if ok else 1; print("%s %s" % ["ok  " if ok else "BAD ", what])
func wait(secs: float) -> void: for i in int(secs * 60.0): await physics_frame


func shot() -> void:
	if out == "": return
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s_%d.png" % [out, shots]); shots += 1


func _run() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): out = a.substr(4)
	var world := Node3D.new(); root.add_child(world); current_scene = world
	var floor_ := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(60, 1, 60); c.shape = b; c.position.y = -0.5; floor_.add_child(c); world.add_child(floor_)
	if out != "":
		var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(60, 60); m.mesh = q; var paint := StandardMaterial3D.new(); paint.albedo_color = Color(0.72, 0.76, 0.82); m.material_override = paint; world.add_child(m)
		load("res://tools/game_light.gd").on(world, "", Vector2(-24, -35)); var eye := Camera3D.new(); eye.fov = 55; world.add_child(eye); eye.look_at_from_position(Vector3(5.2, 2.6, 4.4), Vector3(0.0, 1.2, 0.8)); eye.current = true
	var sign_ = load("res://scripts/world/stump_house.gd").sign_(); world.add_child(sign_); var p = load("res://scripts/pet.gd").new(); p.setup("stiffles", "p1_"); world.add_child(p); p.controlled = true; p.position = Vector3(0.4, 0.1, 3.0); p.forced = {"move": Vector3.ZERO}; p.facing = Vector3.FORWARD
	await wait(0.8); await shot(); var white: float = sign_._white; var got := []; sign_.smacked.connect(func(who): got.append_array(who))
	for n in 2:
		var t := 0.0
		while sign_.hits <= n and t < 5.0:                                    # runs up and butts it, the way a player would
			var d: Vector3 = (sign_.global_position + Vector3(0.2, 0, 0) - p.global_position) * Vector3(1, 0, 1); p.forced = {"move": d.normalized() * (1.0 if d.length() > 0.9 else 0.3), "action": d.length() < 1.7 and int(t * 60.0) % 40 == 0}; await physics_frame; t += 1.0 / 60.0
		p.forced = {"move": Vector3.ZERO}; check(sign_.hits == n + 1, "hit %d counts" % (n + 1)); await wait(0.10); await shot(); var most := 0.0
		for i in 30: await physics_frame; most = maxf(most, sign_.stem.basis.get_euler().length() + sign_.board.basis.get_euler().length())
		check(most > 0.05, "it wobbles (%.2f)" % most); check(sign_._white < white * 0.7, "and its snow comes down (%.2f left)" % sign_._white); white = sign_._white if n == 0 else 1.0; await wait(0.6)
	check(p.model_root.scale.y > 0.8 and sign_.state == "stands", "but that's all, so far")
	p.global_position = Vector3(-1.2, 0.1, 1.4); await wait(0.2); sign_.smash_at(false, Vector3(-0.5, 1.4, 0.1), Vector3(0, 0, 1)); check(sign_.hits == 3 and sign_.state == "looks", "the third time it leans back")
	await wait(0.6); await shot(); await wait(0.19); await shot(); await wait(0.15); await shot(); check(got.has(p), "and down it comes on whoever it was"); check(p.pancake and p.model_root.scale.y < 0.2, "flat as a pancake (%.2f)" % p.model_root.scale.y)
	p.forced = {"move": Vector3.RIGHT}; var was: Vector3 = p.global_position; await wait(0.4); check(p.global_position.distance_to(was) < 0.6, "and going nowhere"); p.forced = {"move": Vector3.ZERO}
	await wait(0.55); await shot(); await wait(0.45); await shot(); await wait(1.2); await shot(); check(not p.pancake and p.model_root.scale.y > 0.85 and p.model_root.scale.y < 1.15, "then they pop up again, the size they were (%.2f)" % p.model_root.scale.y)
	check(sign_.state == "stands" and sign_.hits == 0 and sign_.stem.basis.y.y > 0.97, "and the sign's standing there as if nothing had happened"); await wait(2.0); check(sign_.stem.basis.get_euler().length() < 0.05, "quite still (%.3f)" % sign_.stem.basis.get_euler().length())
	print("%d looked at, %d bad" % [looked, bad]); quit(1 if bad else 0)
