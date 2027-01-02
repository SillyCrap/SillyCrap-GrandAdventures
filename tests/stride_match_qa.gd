extends "res://tests/cast_recovery_qa.gd"
## godot --headless --fixed-fps 60 -s tests/stride_match_qa.gd
## Compare actual skinned feet against an incoming loop restarted at zero.
## Cut times are synthetic. Only the gameplay controller can release a move.

func run():
	setup_stage()
	m.add_to_group("stiffles_graphics_host")
	for spec in Characters.STARTERS:
		await spawn(spec)
		p.next_idle_fart = INF
		p.land_t = 0.
		p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		setup_feet()
		_measure()
		p.queue_free()
		await frames(3)
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("Recovery sole RMS (m) ", sqrt(before_sq / feet_total), " -> ", sqrt(after_sq / feet_total), " samples ", feet_total)
	print("STRIDE MATCH ", checks - failures, "/", checks)
	quit(int(failures > 0))


# Express both soles in metres in the same facing, before the separate
# body yaw and tilt update. Never compare across different world headings.
func _in_place() -> PackedVector3Array:
	var inverse := sk.global_transform.affine_inverse()
	var points := _sole_positions()
	for i in points.size():
		points[i] = (inverse * points[i]) * sk.global_basis.get_scale().abs()
	return points


func _measure():
	var a: AnimationPlayer = p.anim
	var before := 0.
	var after := 0.
	var count := 0
	var phases := {}
	for gait in ["walk", "run"]:
		a.stop()
		a.play(gait, 0.)
		var targets := []
		for j in 32:
			a.seek(a.current_animation_length * j / 32., true, true)
			targets.append(_in_place())
		var matcher = p._stride_match
		matcher.entry(sk, p.who, a, gait)
		var path = matcher._paths[gait]
		var err := 0.
		for i in path.size():
			var point: Vector3 = path[i] * sk.global_basis.get_scale().abs()
			err = maxf(err, point.distance_to(targets[i / legs.size()][i % legs.size()]))
		verify(err < .001, gait + " weighted markers (metres) " + str(err))
		for source in a.get_animation_list():
			if not (source.begins_with("moves/") or source.begins_with("combat/") or source.begins_with("larry_")
					or source in ["idle", "fidget", "sit", "headbutt"]):
				continue
			for phase in [.14, .39, .50, .71, .92]:
				a.stop()
				a.play(source, 0.)
				a.seek(phase * a.current_animation_length, true, true)
				var live := _in_place()
				p.cur_anim = source
				p.velocity = Vector3.BACK * (p.speed if gait == "run" else 1.)
				var at: Vector3 = p.position
				var velocity: Vector3 = p.velocity
				p._animate(1. / 60.)
				var matched := roundi(a.current_animation_position / a.current_animation_length * 32.)
				verify(a.current_animation == gait and matched >= 0 and matched < 32, "new gait")
				verify(p.position == at and p.velocity == velocity, "visual phase only")
				if gait == "walk": phases[matched] = true
				for i in live.size():
					before += live[i].distance_squared_to(targets[0][i])
					after += live[i].distance_squared_to(targets[matched][i])
					count += 1
	print("ENTRY ",p.who,"  ",sqrt(before/count)," -> ",sqrt(after/count)," distinct walks ",phases.size())
	verify(after <= before * 1.001, "no increase in release error")
	verify(phases.size() >= 2, "responds to outgoing pose")
	before_sq += before
	after_sq += after
	feet_total += count
