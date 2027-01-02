extends "res://tests/jui_contact_qa.gd"
## godot --headless --fixed-fps 60 -s tests/cast_recovery_qa.gd
## Actual Pet libraries, weighted bottom 15 mm of each foot and live movement
## selection. Interrupt actions at arbitrary phases before their neutral end.
const SAMPLES := 64
var pairs := 0
var drifted := 0
var feet_total := 0
var before_sq := 0.
var after_sq := 0.


func run():
	setup_stage()
	m.add_to_group("stiffles_graphics_host")
	for spec in Characters.STARTERS + [Characters.SLUG]:
		await spawn(spec)
		p.next_idle_fart = INF
		p.land_t = 0.
		if p.anim:
			p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			p.anim.speed_scale = 1.
			setup_feet()
			_recovery()
			_stride()
			_fidget()
		_guard()
		p.queue_free()
		await frames(3)
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("Residual poses ", drifted, "/", pairs, "   Sole handoff RMS (m) ",
			sqrt(before_sq / feet_total), " -> ", sqrt(after_sq / feet_total), "   samples ", feet_total)
	print("CAST RECOVERY ", checks - failures, "/", checks)
	quit(int(failures > 0))


func _recovery():
	var a: AnimationPlayer = p.anim
	var actions := []
	for name_ in a.get_animation_list():
		if name_.begins_with("moves/") or name_.begins_with("combat/"):
			actions.append(name_)
	verify(not actions.is_empty(), "installed strikes or dodges")
	var ordinary := ["idle", "walk", "run"]
	for to in actions + ordinary:
		var expected := []
		for source in [""] + (actions + ordinary if to in actions else actions):
			if source == to: continue
			var same := true
			for phase in ([0.] if source == "" else [.14, .39, .50, .71, .92]):
				a.stop()
				sk.reset_bone_poses()
				if source != "":
					a.play(source, 0.)
					a.seek(phase * a.current_animation_length, true, true)
				# Give both directions the longer of the two action fades.
				a.play(to, .085 if source != "" else 0.)
				for frame in 8: a.advance(1. / 60.)
				for i in sk.get_bone_count():
					var pose := sk.get_bone_pose(i)
					if source == "":
						expected.append(pose)
					elif not pose.is_finite() or not pose.is_equal_approx(expected[i]):
						same = false
			if source != "":
				pairs += 1
				if not same: drifted += 1
				verify(same, "%s left a pose on %s" % [source, to])


func _sole_positions() -> PackedVector3Array:
	var transforms: Array[Transform3D] = []
	for i in sk.get_bone_count():
		transforms.append(sk.global_transform * sk.get_bone_global_pose(i))
	var result := PackedVector3Array()
	for sole in soles:
		var center := Vector3.ZERO
		for vertex in sole:
			for link in vertex:
				center += (transforms[link[0]] * link[1]) * link[2]
		result.append(center / sole.size())
	return result


func _stride():
	var a: AnimationPlayer = p.anim
	verify(not soles.is_empty() and soles.all(func(v): return not v.is_empty()), "weighted foot patches")
	var path := {}
	for label in ["walk", "run"]:
		a.stop()
		a.play(label, 0.)
		path[label] = []
		for j in SAMPLES:
			a.seek(a.current_animation_length * j / SAMPLES, true, true)
			path[label].append(_sole_positions())
	var before := 0.
	var after := 0.
	var restarted: bool = p.who in ["alf", "gomez", "cat_frantic", "ram"]
	var count := 0
	for from in ["walk", "run"]:
		var to := "run" if from == "walk" else "walk"
		for j in SAMPLES:
			a.stop()
			a.play(from, 0.)
			a.seek(a.current_animation_length * j / SAMPLES, true, true)
			p.cur_anim = from
			p.velocity = Vector3.BACK * (p.speed if to == "run" else 1.)
			p._animate(1. / 60.)
			verify(a.current_animation == to, "live " + from + " -> " + to)
			var next := roundi(a.current_animation_position / a.current_animation_length * SAMPLES) % SAMPLES
			for leg in legs.size():
				var foot: Vector3 = path[from][j][leg]
				before += foot.distance_squared_to(path[to][0 if restarted else j][leg])
				after += foot.distance_squared_to(path[to][next][leg])
				count += 1
	before_sq += before
	after_sq += after
	feet_total += count
	print("SOLE ", p.who, " ", sqrt(before / count), " -> ", sqrt(after / count))
	var improved: bool = restarted or p.who in ["larry", "carl", "casey", "cheeks", "walter"]
	verify(after <= before * (.75 if improved else 1.001), "weighted feet at both gait handoffs")
	p.velocity = Vector3.ZERO
	p._animate(1. / 60.)


func _fidget():
	p.next_fidget = 0.
	p.idle_t = 1.
	p._animate(1. / 60.)
	verify(not p.fidget.is_empty() and p.cur_anim == p.fidget and p.anim.has_animation(p.fidget), "own idle gesture")
	verify(p.cur_anim not in ["act", "special", "idle"], "no idle attack or empty stand-in")
	p.velocity = Vector3.BACK
	p._animate(1. / 60.)
	verify(p.fidget.is_empty() and p.cur_anim == "walk", "prompt idle release")


func _guard():
	p.velocity = Vector3.BACK
	verify(p.moves.defense.begin(p.who, p.power_t, Vector3.BACK), "start guard")
	p.power_t += .12
	p._animate(1. / 60.)
	verify(p.fighter_pose().x > .9, "upper guard")
	if p.anim:
		verify(p.cur_anim == "walk" and p.anim.is_playing(), "feet keep moving under guard")
	else:
		verify(p.who == "super_slug" and p.model._stride > 0., "procedural guard stride")
	p.moves.defense.clear(true)
