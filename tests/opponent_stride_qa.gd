extends "res://tests/cast_performance_qa.gd"
## godot --headless --fixed-fps 60 -s tests/opponent_stride_qa.gd
## Native opponents, without requesting any changes to their directors.
const MATCHER := preload("res://scripts/visual/stride_match.gd")

func run() -> void:
	root.add_child(stage)
	_measure(npc("The Bear"), "bear", MATCHER.BEAR_GAITS, ["idle","bear_boxing_guard","bear_boxing_jab","bear_boxing_hook","bear_boxing_dodge"])
	_measure(fighter(false), "pom_eye", ["walk","run"], ["idle","attack","hit"])
	_measure(fighter(true), "general_pom_kai", ["walk","run"], ["idle","attack","hit"])
	stage.queue_free()
	await process_frame
	print("OPPONENT STRIDE ",checks-failures,"/",checks)
	quit(int(failures > 0))


func _markers(sk: Skeleton3D, ids: Array[int]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for id in ids:out.append(sk.get_bone_global_pose(id).origin)
	return out


func _measure(actor, key: String, gaits: Array, exits: Array) -> void:
	var a: AnimationPlayer = actor.anim
	a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk := rig(actor)
	var ids: Array[int] = []
	for marker in MATCHER.OTHER[key]:ids.append(sk.find_bone(marker))
	check(not ids.has(-1),key + " actual support joints")
	if ids.has(-1):return
	for gait in gaits:
		var path := []
		a.stop()
		a.play(gait,0.)
		for i in 32:
			a.seek(i * a.current_animation_length / 32., true, true)
			path.append(_markers(sk, ids))
		var before := Vector2.ZERO
		var after := Vector2.ZERO
		var phases := {}
		for source in exits + gaits:
			if source == gait:continue
			for i in 32:
				a.stop()
				a.play(source,0.)
				a.seek(i * a.current_animation_length / 32., true, true)
				var pose := _markers(sk, ids)
				if key == "bear":actor._play_cycle(gait)
				else:actor._play(gait)
				var frame := roundi(32.*a.current_animation_position / a.current_animation_length)
				check(a.current_animation == gait and frame >= 0 and frame < 32,key + " live entry")
				phases[frame] = true
				for j in pose.size():
					before[j/2] += pose[j].distance_squared_to(path[0][j])
					after[j/2] += pose[j].distance_squared_to(path[frame][j])
		print("OPPONENT ",key," ",gait," feet / gloves ",before," -> ",after," phases ",phases.size())
		check(after.x < before.x and phases.size() > 1,key + " smaller foot gap")
		if key == "bear":check(after.y < before.y,"smaller glove gap")
	if key == "bear":actor._play_cycle("bear_boxing_hook")
	else:actor._play("attack")
	check(a.current_animation_position == 0.,key + " no skipped windup")
