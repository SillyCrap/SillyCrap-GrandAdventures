extends Node
## Real imported Pet/AnimationPlayer rigs on a native floor; fixed-rate
## authoritative samples delivered to the ordinary puppet path. The separate
## ENet fixture covers the production snapshot transport.
const MOTION := preload("res://scripts/visual/lan_loop_motion.gd")
var a: Pet
var b: Pet
var tick := 0
var passed := 0
var failed := 0
var walk_row: Array = []
var run_row: Array = []

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, line: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("LAN LOOP PET ", "PASS " if ok else "FAIL ", line)

func phase(p: Pet, clip: String) -> float:
	return fposmod(p.anim.current_animation_position / p.anim.get_animation(clip).length, 1.)

func sample() -> Array:
	var row := a.network_loop_motion_row()
	if not row.is_empty():
		if row[0] == "walk" and run_row.is_empty():
			walk_row = row.duplicate()
		elif row[0] == "run" and bool(row[4]) and run_row.is_empty():
			run_row = row.duplicate()
	b.net_anim = a.cur_anim
	b.net_yaw = a.model_root.rotation.y
	b.net_pos = a.global_position + Vector3(12.,0.,0.)
	b.apply_network_loop_motion(row, [], not b._lan_loop_motion.target_pos.is_finite())
	return row

func frames(count: int, transmit := true) -> void:
	for i in count:
		await get_tree().physics_frame
		tick += 1
		if transmit and tick % 3 == 0:
			sample()

func run() -> void:
	var hero := OS.get_environment("HERO")
	var name_ := "Larry" if hero == "larry" else "Stiffles"
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.,.2,100.)
	shape.shape = box
	shape.position.y = -.1
	floor_.add_child(shape)
	get_tree().root.add_child(floor_)
	a = Pet.new()
	b = Pet.new()
	a.setup(Characters.named(name_), "p1_")
	b.setup(Characters.named(name_), "p2_")
	get_tree().root.add_child(a)
	get_tree().root.add_child(b)
	a.global_position = Vector3(0.,.2,-3.)
	b.global_position = Vector3(12.,.2,-3.)
	a.controlled = true
	b.puppet = true
	for p in [a,b]:
		p.next_fidget = 10000.
		p.next_idle_fart = 10000.
	a.forced = {"move":Vector3.ZERO}
	check(a.anim != b.anim and a.anim != null and b.anim != null, "two independent actual native animation players")
	var ra := a.model.find_children("*","Skeleton3D",true,false)
	var rb := b.model.find_children("*","Skeleton3D",true,false)
	check(not ra.is_empty() and not rb.is_empty() and ra[0] != rb[0], "independent imported actor skeletons")
	check(MOTION.loop_clip(a.anim,"walk") and MOTION.loop_clip(a.anim,"run") and MOTION.loop_clip(b.anim,"walk") and MOTION.loop_clip(b.anim,"run"), "actual authored linear gait loops")
	if a.anim == null or b.anim == null:
		get_tree().quit(1)
		return
	await frames(45)
	check(a.is_on_floor() and a.cur_anim == "idle" and b.cur_anim == "idle", "grounded authoritative host and actual puppet idle")
	a.forced = {"move":Vector3.BACK*.40}
	await frames(65)
	var walked := a.cur_anim == "walk" and b.cur_anim == "walk" and not walk_row.is_empty()
	check(walked, "real mapped walk produces admitted source phase/rate")
	if walked:
		check(absf(MOTION.phase_error(phase(a,"walk"),phase(b,"walk"))) < .35, "ordinary walk guest phase remains near host")
	a.forced = {"move":Vector3.BACK*.9,"sprint":true}
	await frames(65)
	var ran := a.cur_anim == "run" and b.cur_anim == "run" and not run_row.is_empty()
	check(ran, "actual walk-to-run emits exact carried phase decision")
	if ran:
		check(absf(MOTION.phase_error(phase(a,"run"),phase(b,"run"))) < .35, "ordinary sprint guest phase remains near host")
		check(absf(b.anim.speed_scale - a.anim.get_playing_speed()) < .55 and absf(b.anim.speed_scale-1.) > .08, "guest follows actual sprint rate, not fixed one")
	a.forced = {"move":Vector3.FORWARD*.85,"sprint":true}
	await frames(65)
	check(a.facing.z < -.5 and absf(wrapf(a.model_root.rotation.y-b.model_root.rotation.y,-PI,PI)) < .35 and b.cur_anim == a.cur_anim, "actual reversal preserves host-directed yaw and gait")
	var gap_serial := b._lan_loop_motion.target_serial
	await frames(9,false)
	check(gap_serial > 0 and b._lan_loop_motion.target_serial == gap_serial and b._lan_loop_motion.target_age < MOTION.STALE and b._lan_loop_motion._speed_owner == b.anim, "short dropped snapshot gap preserves native rate lease")
	await frames(25,false)
	check(b._lan_loop_motion._speed_owner == null and b._lan_loop_motion.target_age > MOTION.STALE, "long gap expires correction without replay")
	await frames(22)
	check(b._lan_loop_motion._speed_owner == b.anim and not b._lan_loop_motion.seed_pending, "fresh normal sample resumes without repeated seek")
	a.forced = {"move":Vector3.ZERO}
	await frames(45)
	check(a.cur_anim == "idle" and b.cur_anim == "idle", "ordinary dynamic stop blends to actual idle")
	a.chew(true)
	await frames(5)
	check(a.network_loop_motion_row().is_empty() and b._lan_loop_motion._speed_owner == null, "real chew clears ordinary visual timing owner")
	await frames(100)
	a.forced = {"move":Vector3.ZERO,"action":true,"action_held":true}
	await frames(5)
	check((a.winding if hero != "larry" else a.scooting) and a.network_loop_motion_row().is_empty() and b._lan_loop_motion._speed_owner == null, "real charge or scoot retains original nonloop/special owner")
	a.forced = {"move":Vector3.ZERO}
	await frames(150)
	# Deterministic boundary checks using real rows captured from mapped
	# input and the very same production puppet presentation method.
	if walk_row.is_empty() or run_row.is_empty():
		check(false,"actual walk/run wire samples required for boundary proof")
	else:
		b.set_physics_process(false)
		b.clear_network_loop_motion()
		b.net_pos = b.global_position
		b.net_anim = "walk"; b.cur_anim = "walk"
		b.anim.speed_scale = 1.
		b.anim.play("walk",0.)
		check(b.apply_network_loop_motion(walk_row,[],true),"real walk sample accepted for first actor phase")
		b._puppet_step_ordinary(0.)
		b.anim.seek(.63 * b.anim.get_animation("walk").length,true)
		b.net_anim = "run"
		check(b.apply_network_loop_motion(run_row,[],false),"same actor actual stride-transition sample accepted")
		var original_velocity := b.velocity
		var original_mask := b.collision_mask
		b._puppet_step_ordinary(0.)
		var expected_phase := .63 - (6. / 64. if hero == "larry" else 0.)
		check(b.cur_anim == "run" and absf(MOTION.phase_error(expected_phase,phase(b,"run"))) < .015, "walk-to-run carries the guest’s measured hoof cycle through one native seek")
		check(b.velocity == original_velocity and b.collision_mask == original_mask, "presentation leaves velocity and collision mask unchanged")
		var before := phase(b,"run")
		check(b.apply_network_loop_motion(run_row,[],false),"same ordered host clip sample accepted")
		b._puppet_step_ordinary(0.)
		check(absf(MOTION.phase_error(before,phase(b,"run"))) < .015, "ordinary repeat snapshot adjusts speed without hard seeking")
		var older := run_row.duplicate()
		older[5] = int(run_row[5])-1
		check(not b.apply_network_loop_motion(older,[],false) and b._lan_loop_motion.target_serial == int(run_row[5]), "stale same-source transition serial cannot overwrite")
		var invalid := run_row.duplicate()
		invalid[1] = NAN
		check(not b.apply_network_loop_motion(invalid,[],false) and b._lan_loop_motion.target_serial == 0 and is_equal_approx(b.anim.speed_scale,1.), "nonfinite phase fails closed and restores old rate")
		invalid = run_row.duplicate(); invalid[2] = 4000.
		check(not b.apply_network_loop_motion(invalid,[],false),"unbounded host rate refused")
		invalid = run_row.duplicate(); invalid[6] = 0
		check(not b.apply_network_loop_motion(invalid,[],false),"invalid source identity refused")
		check(b.apply_network_loop_motion(run_row,[],false),"valid actor phase reacquired")
		b._puppet_step_ordinary(0.)
		var swapped := run_row.duplicate()
		swapped[6] = int(run_row[6])+1
		swapped[1] = .12
		check(b.apply_network_loop_motion(swapped,[],false) and b._lan_loop_motion.seed_pending, "same-name replacement identity invalidates old timing")
		b._puppet_step_ordinary(0.)
		check(absf(MOTION.phase_error(.12,phase(b,"run"))) < .015 and not b._lan_loop_motion.seed_pending,"replacement seeks exactly once to fresh host phase")
		check(b.apply_network_loop_motion(swapped,["weaver_maidens_loom",1],false) and b._lan_loop_motion.seed_pending,"private visual room lease rebase invalidates prior phase")
		b._puppet_step_ordinary(0.)
		b.net_pos += Vector3(20.,0.,0.)
		b._puppet_step_ordinary(.016)
		check(b.global_position == b.net_pos and b._lan_loop_motion.target_serial == 0, "out-of-band actual position snap cannot reuse old authority sample")
		b.visible = false
		check(not b.apply_network_loop_motion(run_row,[],true), "hidden actor does not admit ordinary phase")
		b.visible = true
		b.death_active = true
		check(not b.apply_network_loop_motion(run_row,[],true), "death presentation rejects ordinary phase")
		b.death_active = false
		b.net_anim = "moves/invalid"
		check(not b.apply_network_loop_motion(run_row,[],true), "unknown or nonordinary clip cannot gain rate ownership")
		var source:int=a.get_instance_id()
		var drops:int=b._water_shake_motion.droplet_events
		check(b.apply_network_water_visual([source,1,0,0.],[],true),"water visual baseline consumes old serial")
		check(b.apply_network_water_visual([source,2,2,.01],[],false) and b._water_shake_motion.droplet_events==drops+1,"ordinary water event accepted once")
		check(b.apply_network_water_visual([source,2,2,.03],[],false) and b._water_shake_motion.droplet_events==drops+1,"same water event does not replay")
		b.clear_network_water_visual()
		check(not b.apply_network_water_visual([source,2,2,.05],[],false) and b._water_shake_motion.droplet_events==drops+1,"closed serial cannot resurrect")
		check(b.apply_network_water_visual([source,3,2,.01],[],false) and b._water_shake_motion.droplet_events==drops+2,"fresh water event admitted")
		check(b.apply_network_water_visual([source+1,1,2,.01],[],false) and b._water_shake_motion.droplet_events==drops+2,"new source suppresses old active baseline")
		check(not b.apply_network_water_visual([source+1,2,2,.01],["weaver_maidens_loom",1],false),"private room excludes water visual")
		check(not b.apply_network_water_visual([source,7,2,.01],[],false),"retired source cannot replay old water visual")
		b.reset_network_death()
		check(b.apply_network_water_visual([source,1,0,0.],[],true),"new authenticated host session may reset water identity")

	a.queue_free()
	b.queue_free()
	floor_.queue_free()
	await get_tree().process_frame
	print("LAN LOOP PET ", name_, " ",passed,"/",passed+failed)
	get_tree().quit(1 if failed else 0)
