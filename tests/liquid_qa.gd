extends SceneTree
## Honey holds on to you and strings out; water rings and lets you through easier; both notice you've gone; drops leave rings when they land.
##   godot --headless --path . --script res://tests/liquid_qa.gd

class Walker extends CharacterBody3D:
	var body_h := 1.2
	var go := Vector3.ZERO
	func _physics_process(dt: float) -> void: velocity.x = go.x * get_meta(&"wading", 1.0); velocity.z = go.z * get_meta(&"wading", 1.0); velocity.y -= 20.0 * dt; move_and_slide()

var bad := 0

func check(what: String, good: bool, more := "") -> void:
	print("  ok   " if good else "  BAD  ", what, "" if more == "" else "  (%s)" % more); if not good: bad += 1

func _initialize() -> void: _go.call_deferred()

func _wait(n: int) -> void: for i in n: await physics_frame

func _go() -> void:
	var L = load("res://scripts/liquid/liquid.gd"); var Crown = load("res://scripts/liquid/honey_splash.gd"); var world := Node3D.new(); root.add_child(world); var floor_ := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); floor_.add_child(c); world.add_child(floor_)
	var honey: Node3D = L.pool({"kind": "honey", "radius": 2.5}); world.add_child(honey); world.add_child(L.pool({"kind": "water", "radius": 2.5, "at": Vector3(10, 0.4, 0)})); await _wait(2); var far := {}
	var faces := (honey.get_child(0) as MeshInstance3D).mesh.get_faces(); var down := 0
	for i in range(0, faces.size(), 3): if (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).y < -0.0001: down += 1
	check("every face of a pool looks up", down == 0, "%d of %d don't" % [down, faces.size() / 3])
	for kind in ["land", "honey", "water"]:
		var p := Walker.new(); var s := CollisionShape3D.new(); s.shape = CapsuleShape3D.new(); s.shape.radius = 0.25; s.shape.height = 1.2; s.position.y = 0.6; p.add_child(s); p.add_to_group("pet"); p.position = {"land": Vector3(0, 0.1, 12), "honey": Vector3(-1.4, 0.1, 0), "water": Vector3(8.6, 0.1, 0)}[kind]; world.add_child(p); await _wait(12); var from := p.position.x; p.go = Vector3(2.0, 0, 0); await _wait(45); far[kind] = p.position.x - from
		if kind == "honey": check("it pulls out in strings", L._me.strings.size() > 0, "%d" % L._me.strings.size()); p.velocity.y = 6.0; await _wait(3); check("and more when you jump", L._me.strings.size() > 2)
		if kind == "water": check("water rings round your feet", L._me._count > 3, "%d" % L._me._count); p.go = Vector3.ZERO; p.position = Vector3(8.6, 0.1, 8); await _wait(12); check("and it's forgotten once you're out", not p.has_meta(&"wading") and L._me.steps.size() <= 1)
		p.queue_free()
	check("honey's slower than water, and water than land", far.honey < far.water * 0.85 and far.water < far.land * 0.95, str(far)); await _wait(130); check("strings let go", L._me.strings.is_empty())
	var was: int = L._me._count; world.add_child(L.drips([Vector3(20, 1.0, 0), Vector3(20.5, 1.0, 0)], 0.0, "water")); await _wait(300); check("drops leave rings", L._me._count != was); L.splash(Vector3(10, 0.4, 0), 1.0, "water"); L.splash(Vector3.ZERO, 1.0, "honey"); world.add_child(L.pour(Vector3(0, 3, 0), 0.3)); await _wait(4); check("splashes throw some up", L._me._bursts.size() >= 1 and Crown._all.any(func(q): return q.till > 0.5 and q.crown.visible and q.flung.visible))
	# honey: whoever jumps in gets a crown round them, whoever climbs out drips, whatever falls in stays there
	await _wait(150); check("and it all comes down again", not Crown._all.any(func(q): return q.crown.visible or q.is_processing()), "%d made" % Crown._all.size())
	var j := Walker.new(); var js := CollisionShape3D.new(); js.shape = CapsuleShape3D.new(); js.shape.radius = 0.25; js.shape.height = 1.2; js.position.y = 0.6; j.add_child(js); j.add_to_group("pet"); j.position = Vector3(0, 2.5, 0); world.add_child(j); await _wait(50); var up: Array = Crown._all.filter(func(q): return q.crown.visible); check("jumping in throws up a crown, where they are", up.size() > 0 and up.any(func(q): return q.global_position.distance_to(Vector3(0, honey.get_meta("level"), 0)) < 0.2 and q._hard > 0.3), "%d" % up.size())
	j.go = Vector3(4.0, 0, 0); await _wait(110); check("out of it, it runs off them", j.position.x > 2.9 and L._me._runs.has(j) and L._me.strings.any(func(q): return q.size() > 7), str(j.position)); j.go = Vector3.ZERO; await _wait(330); check("till there's none left", not L._me._runs.has(j)); j.queue_free()
	check("under() knows honey from water from neither", L.under(Vector3(0, 0.05, 0))[0] == "honey" and L.under(Vector3(10, 0.1, 0))[0] == "water" and L.under(Vector3(0, 3, 0)).is_empty() and L.under(Vector3(0, 0, 12)).is_empty())
	var rock := RigidBody3D.new(); rock.add_to_group("falls_in"); rock.set_meta(&"size", 0.4); var rs := CollisionShape3D.new(); rs.shape = SphereShape3D.new(); rs.shape.radius = 0.1; rock.add_child(rs); rock.position = Vector3(0.5, 2.0, 0.5); world.add_child(rock); await _wait(48); check("a rock goes in with a splash, and is stuck", rock.has_meta(&"in_it") and rock.linear_damp > 5.0 and Crown._all.any(func(q): return q.crown.visible), "%s %s %s" % [rock.position, rock.linear_velocity, rock.sleeping]); rock.queue_free()
	var bits = load("res://scripts/effects/bits.gd").of(world); await _wait(2); bits.throw(Vector3(-0.5, 1.5, 0), Vector3.DOWN, Vector3(0.2, 0.2, 0.2), Color.BROWN, "wood"); await _wait(40); check("so do broken bits", bits.bits.size() == 1 and bits.bits[0].lying and absf(bits.bits[0].at.y - honey.get_meta("level")) < 0.12); await _wait(170); check("and they go under", bits.bits.is_empty())
	var ooze: Node3D = L.ooze(Vector3(-1, 2, -20), Vector3(1, 2, -20), 1.0, Vector3.BACK, 0.0, 4); world.add_child(ooze); var box := (ooze.get_child(0) as MeshInstance3D).get_aabb(); check("honey over an edge hangs down and stays against it", box.position.y < 1.3 and box.position.y > 0.9 and box.end.y < 2.15 and box.end.z < -19.8, str(box)); check("and drips", ooze.get_child_count() == 2)
	var spilt = L.puddle(world, Vector3(4, 1, 4), 0.6, 0.3); check("spilt honey lies where it fell", spilt != null and absf(spilt.global_position.y) < 0.02); await _wait(480); check("and soaks away", not is_instance_valid(spilt))
	print("LIQUID ", "PASS" if bad == 0 else "%d BAD" % bad); quit(bad)
