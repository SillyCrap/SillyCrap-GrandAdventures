extends SceneTree
const REST := preload("res://scripts/far_rest.gd")
const PARTICLE := preload("res://scripts/visual/decorative_particle_rest.gd")
const FALL := preload("res://scripts/land/long_fall.gd")

class Seat extends RefCounted:
	var pet: Node3D
	var cam: Camera3D
	var vp: SubViewport

class WorldFixture extends Node3D:
	var players: Array = []
	var pets: Array = []
	var folk: Node = null
	func all_pets() -> Array: return pets

var checks := 0
func _initialize() -> void: call_deferred("run")
func check(condition: bool, label: String) -> void:
	if not condition:
		printerr("FAIL ", label)
		quit(1)
		assert(condition, label)
	checks += 1
	print("PASS ",label)
func spin(count: int) -> void:
	for k in count: await process_frame

func seat(main: WorldFixture, at: Vector3) -> Seat:
	var p := Seat.new()
	p.pet = Node3D.new()
	main.add_child(p.pet)
	p.pet.global_position = at
	main.pets.append(p.pet)
	p.cam = Camera3D.new()
	main.add_child(p.cam)
	p.cam.global_position = at
	p.cam.current = false
	p.vp = SubViewport.new()
	p.vp.size = Vector2i(320, 180)
	p.vp.world_3d = main.get_world_3d()
	main.add_child(p.vp)
	var actual := Camera3D.new()
	p.vp.add_child(actual)
	actual.global_position = at
	actual.current = true
	main.players.append(p)
	return p

func duplicate_emitter(base: CPUParticles3D, parent: Node, tagged := true) -> CPUParticles3D:
	var p := base.duplicate(0) as CPUParticles3D
	p.remove_from_group(PARTICLE.GROUP)
	if tagged: PARTICLE.mark(p)
	parent.add_child(p)
	return p

func all_awake(nodes: Array) -> bool:
	for p: CPUParticles3D in nodes:
		if p.process_mode == Node.PROCESS_MODE_DISABLED: return false
	return true

func run() -> void:
	var main := WorldFixture.new()
	root.add_child(main)
	var level := Node3D.new()
	main.add_child(level)
	var top := Node3D.new()
	level.add_child(top)
	top.position = Vector3(500, 0, 0)
	# Real production LongFall factory's exact decorative effect emitters.
	FALL._mist(top, Vector3(0, -30, 0), 30.0, 5.0)
	var mist := top.get_children()
	check(mist.size() == 3, "exact production long-fall spray, billows and veil")
	var actual_capacity := 0
	var visual_state: Array = []
	mist[1].process_mode = Node.PROCESS_MODE_ALWAYS
	for p: CPUParticles3D in mist:
		actual_capacity += p.amount
		visual_state.append([p.amount,p.lifetime,p.preprocess,p.mesh,p.seed,p.visible,p.emitting,p.position,p.visibility_range_end,p.cast_shadow,p.process_mode])
		check(p.is_in_group(PARTICLE.GROUP), "factory marks " + str(p.name))
		check(p.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not p.one_shot and p.visibility_range_end > 0.0, "factory decorative eligibility " + str(p.name))
	# Independent gameplay/cues and externally controlled emitters stay alive.
	var plain := duplicate_emitter(mist[0],top,false)
	var oneshot := duplicate_emitter(mist[0],top); oneshot.one_shot = true
	var endless := duplicate_emitter(mist[0],top); endless.visibility_range_end = 0.0
	var shadow := duplicate_emitter(mist[0],top); shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var signal_emitter := duplicate_emitter(mist[0],top); signal_emitter.finished.connect(func(): pass)
	var disabled := duplicate_emitter(mist[0],top); disabled.process_mode = Node.PROCESS_MODE_DISABLED
	var stopped := duplicate_emitter(mist[0],top); stopped.emitting = false
	var outside := Node3D.new(); main.add_child(outside)
	var other := duplicate_emitter(mist[0],outside)
	other.position = Vector3(500,0,0)
	var collision := StaticBody3D.new()
	top.add_child(collision)
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); collision.add_child(shape)
	var a := seat(main,Vector3.ZERO)
	var b := seat(main,Vector3.ZERO)
	var root_cam := Camera3D.new()
	main.add_child(root_cam)
	root_cam.current = true
	root_cam.global_position = Vector3.ZERO
	var rest := REST.new()
	await spin(4)
	check(not rest.decorative_particles.enabled, "opt-in default off")
	rest.gather(level)
	rest.tick(main,0.016,true)
	check(all_awake(mist) and rest.decorative_particles.resting_count() == 0, "default-off leaves all effects untouched")
	rest.decorative_particles.enabled = true
	rest.tick(main,0.016,true)
	check(rest.decorative_particles.resting_count() == 3 and rest.decorative_particles.resting_particle_capacity() == actual_capacity, "only 3 real waterfall emitters + exact allocated CPU capacity rest")
	for p:CPUParticles3D in mist:
		check(p.is_processing_internal() and not p.can_process() and p.emitting and p.visible, "engine internal simulation suppressed without changing emission or visibility " + str(p.name))
	check(all_awake([plain,oneshot,endless,shadow,signal_emitter,stopped,other]), "untagged, one-shot, no-range, shadow, connected signal, stopped, outside level untouched")
	check(disabled.process_mode == Node.PROCESS_MODE_DISABLED and not shape.disabled and collision.collision_layer == 1, "pre-disabled input and physical collider unchanged")
	await spin(3)
	b.vp.get_camera_3d().global_position = top.global_position
	rest.tick(main,0.016)
	check(all_awake(mist) and rest.decorative_particles.resting_count() == 0, "P2 actual leased SubViewport camera wakes before range while pet/controller far")
	for p: CPUParticles3D in mist:
		check(p.can_process() and p.is_processing_internal(), "engine native internal simulation resumes " + str(p.name))
	for i in mist.size():
		var p: CPUParticles3D = mist[i]
		check([p.amount,p.lifetime,p.preprocess,p.mesh,p.seed,p.visible,p.emitting,p.position,p.visibility_range_end,p.cast_shadow,p.process_mode] == visual_state[i], "quality, phase seed, node state exactly preserved " + str(p.name))
	b.vp.get_camera_3d().global_position = Vector3.ZERO
	root_cam.global_position = top.global_position
	rest.tick(main,0.016)
	check(all_awake(mist), "root/title camera keeps all emitters awake")
	root_cam.global_position = Vector3.ZERO
	a.pet.global_position = top.global_position
	rest.tick(main,0.016)
	check(all_awake(mist), "near player protects emitter even with remote camera")
	a.pet.global_position = Vector3.ZERO
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 3, "departed all seats, rest again")
	var spray: CPUParticles3D = mist[0]
	var range_limit := PARTICLE._reach(spray)
	b.vp.get_camera_3d().global_position = spray.global_position + Vector3(range_limit + 42.0,0,0)
	rest.tick(main,0.016)
	check(spray.process_mode == Node.PROCESS_MODE_DISABLED, "hysteresis band does not prematurely wake sleeping spray")
	b.vp.get_camera_3d().global_position = spray.global_position + Vector3(range_limit + 34.0,0,0)
	rest.tick(main,0.016)
	check(spray.can_process(), "35m prewake before conservative cull envelope")
	b.vp.get_camera_3d().global_position = spray.global_position + Vector3(range_limit + 42.0,0,0)
	rest.tick(main,0.016)
	check(spray.can_process(), "hysteresis band does not chatter while awake")
	b.vp.get_camera_3d().global_position = Vector3.ZERO
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 3, "wake margin stays conservative on departure")
	spray.visibility_range_end = 0.0
	rest.tick(main,0.016)
	check(spray.can_process(), "live infinite-range edit fails open")
	spray.visibility_range_end = visual_state[0][8]
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 3, "rest resumes only after finite draw range restored")
	rest.decorative_particles.tick(PackedVector3Array())
	check(all_awake(mist), "missing eyes fails open")
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 3, "rest again after valid eyes")
	rest.on = false
	check(all_awake(mist) and disabled.process_mode == Node.PROCESS_MODE_DISABLED, "global FarRest off restores only owned modes")
	rest.on = true
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 3, "FarRest re-enabled")
	rest.decorative_particles.enabled = false
	check(all_awake(mist) and rest.decorative_particles.resting_count() == 0, "experimental enable reversible")
	rest.decorative_particles.enabled = true
	rest.tick(main,0.016)
	rest.gather(level)
	check(all_awake(mist), "re-gather wakes old owned entries before rescanning")
	rest.tick(main,0.016)
	mist[0].queue_free()
	await spin(2)
	rest.tick(main,0.016)
	check(rest.decorative_particles.resting_count() == 2, "freed streamed emitter pruned without stale access")
	rest.wake_all()
	check(mist[1].can_process() and mist[2].can_process(), "remaining live emitter modes restored")
	print("DECORATIVE WATERFALL REST ",checks," checks passed / CPU capacity ",actual_capacity," / NO GPU OR FPS CLAIM")
	quit(0)
