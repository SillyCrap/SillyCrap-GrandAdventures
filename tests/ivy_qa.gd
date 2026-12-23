extends SceneTree
## Ivy across a gap in a rock: does it part for whoever walks through, swing back, and come to rest?
##   godot --headless --path . --fixed-fps 60 --script res://tests/ivy_qa.gd            (-- shots=DIR in a window: pictures as it goes)
var bad := 0; var shots := ""; var world: Node3D
func _initialize() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what]); bad += int(not ok)
func _box(at: Vector3, size: Vector3, colour: Color) -> void:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = size; c.shape = q; b.add_child(c); var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = size; var mat := StandardMaterial3D.new(); mat.albedo_color = colour; mat.roughness = 0.9; x.material = mat; m.mesh = x; b.add_child(m); world.add_child(b); b.position = at
func _far(life) -> float:
	var most := 0.0
	for k in life._knots: most = maxf(most, Vector3(k.x, k.y, k.z).length())
	return most
func _snap(n: int) -> void:
	if shots == "": return
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/ivy_%02d.png" % [shots, n])
func _go() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): shots = a.trim_prefix("shots=")
	world = Node3D.new(); root.add_child(world); load("res://tools/game_light.gd").on(world, "", Vector2(-1, -0.5))
	_box(Vector3(0, -0.5, 0), Vector3(40, 1, 30), Color("6d7a4a")); _box(Vector3(-2, 3.5, -5.5), Vector3(4, 7, 8), Color("7c7f86")); _box(Vector3(-2, 3.5, 5.5), Vector3(4, 7, 8), Color("7c7f86")); _box(Vector3(-2, 6.0, 0), Vector3(4, 2, 3.2), Color("74777e"))
	var tops := PackedVector3Array(); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 60: tops.append(Vector3(0.12, 5.1 + r.randf_range(-0.4, 1.4), -3.4 + 6.8 * i / 59.0))
	var face := func(p: Vector3) -> Vector3: return Vector3(0.0 if absf(p.z) > 1.5 or p.y > 5.0 else -9.0, p.y, p.z)
	var ivy: Node3D = load("res://scripts/props/ivy.gd").hang("test", tops, face, {"foot": func(_p): return 0.0, "gap": Vector2(0.0, 0.5), "leaf": 0.30, "far": 75.0}); world.add_child(ivy)
	if shots != "": var c := Camera3D.new(); world.add_child(c); c.global_position = Vector3(5.6, 2.3, 3.0); c.look_at(Vector3(0, 2.0, 0)); c.fov = 58; c.make_current()
	var p = load("res://scripts/pet.gd").new(); p.setup("stiffles", "p1_"); world.add_child(p); p.controlled = true; p.global_position = Vector3(-4.5, 0.1, 0); p.forced = {"move": Vector3.ZERO}
	for i in 30: await physics_frame
	var life = ivy.get_node("Life"); check(life.strands.size() >= 20, "%d strands hang free in the gap" % life.strands.size()); check(life._mats.size() > 0, "they've a shader of their own"); check(_far(life) == 0.0 and life._awake == 0, "nothing's worked out while nobody's near")
	p.forced = {"move": Vector3(1, 0, 0)}; var most := 0.0; var n := 0; var through := 0; var most_us := 0
	for i in 60 * 5:
		var t := Time.get_ticks_usec(); await physics_frame; most_us = maxi(most_us, Time.get_ticks_usec() - t); most = maxf(most, _far(life))
		if p.global_position.x > 3.2 and through == 0: through = i; p.forced = {"move": Vector3.ZERO}
		if shots != "" and p.global_position.x > -1.4 and i % 6 == 0 and n < 12: await _snap(n); n += 1
	check(through > 0, "Stiffles gets through (%.1f s)" % (through / 60.0)); check(life.touched >= 2, "it rustles as he goes (%d times)" % life.touched); check(most > 0.35 and most < 4.0, "it's pushed aside, but not off the rock (%.2f m)" % most)
	var took := 0
	while life._awake > 0 and took < 60 * 14: await physics_frame; took += 1
	check(life._awake == 0 and _far(life) == 0.0, "and hangs still again afterwards (%.1f s)" % (took / 60.0))
	life.shove(Vector3(0.1, 1.5, 0), Vector3(4, 0, 0)); for i in 12: await physics_frame
	check(_far(life) > 0.2, "a punch sets it swinging (%.2f m)" % _far(life))
	print("IVY ", "PASS" if bad == 0 else "FAIL"); quit(1 if bad else 0)
