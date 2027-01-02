extends "res://tests/roster_moves_qa.gd"
## TRAJECTORY_HZ=60 godot --headless --fixed-fps 60 -s tests/trajectory_response_qa.gd
## Real character input and sweeps. Capture the automatic modifier before
## and after processing, not the restored pose at the end of the frame.
var hz := 60

class Probe extends SkeletonModifier3D:
	var previous: Array[Transform3D] = []
	var unchanged := true
	var peak := 0.
	var calls := 0
	var actor: CharacterBody3D
	var at: Transform3D
	var motion: Vector3

	func watch(body, layer):
		actor = body
		var sk: Skeleton3D = body.rig.sk
		sk.add_child(self)
		sk.move_child(self, layer.get_index())
		layer.modification_processed.connect(after)

	func _process_modification_with_delta(_dt: float):
		var sk := get_skeleton()
		previous.clear()
		for i in sk.get_bone_count():previous.append(sk.get_bone_pose(i))
		at = actor.global_transform
		motion = actor.velocity

	func after():
		var sk := get_skeleton()
		if previous.is_empty():return
		calls += 1
		if actor.global_transform != at or actor.velocity != motion:unchanged = false
		for i in sk.get_bone_count():
			var pose := sk.get_bone_pose(i)
			if not pose.is_finite() or not pose.origin.is_equal_approx(previous[i].origin):
				unchanged = false
			if sk.get_bone_name(i) in [&"head",&"neck"]:
				if not pose.basis.get_scale().is_equal_approx(previous[i].basis.get_scale()):unchanged = false
				var q := previous[i].basis.get_rotation_quaternion()
				peak = maxf(peak,q.angle_to(pose.basis.get_rotation_quaternion()))
			elif not pose.is_equal_approx(previous[i]):
				unchanged = false


func run():
	if OS.has_environment("TRAJECTORY_HZ"):hz = int(OS.get_environment("TRAJECTORY_HZ"))
	Engine.physics_ticks_per_second = hz
	stage = Stage.new()
	root.add_child(stage)
	stage.add_to_group("stiffles_graphics_host")
	solid(StaticBody3D.new(),Vector3(0,49.5,0),Vector3(160,1,160))
	solid(StaticBody3D.new(),start+Vector3(0,2,4),Vector3(16,4,.16))
	for spec in Characters.STARTERS + [Characters.SLUG]:
		p = load("res://scripts/pet.gd").new()
		p.setup(spec,"p1_")
		p.position = start
		p.next_fidget = INF
		p.next_idle_fart = INF
		stage.add_child(p)
		stage.players = [{"pet":p,"leaving":false,"remote":false,"slot":1}]
		await reset()
		var layer = p._trajectory
		check(is_instance_valid(layer),"mounted on authentic skeleton")
		if layer:await _movement(layer)
		p.queue_free()
		stage.players.clear()
		await frames(4)
	stage.queue_free()
	await frames(3)
	print("TRAJECTORY ",hz," Hz ",checks-errors,"/",checks)
	quit(int(errors > 0))


func _movement(layer):
	var probe := Probe.new()
	probe.watch(p,layer)
	var casey: bool = p.who == "casey"
	# Approach, press against the physical wall, then reverse immediately.
	p.forced = {"move":Vector3.BACK}
	var preview := false
	var held := false
	var wall_pitch := 0.
	for i in roundi(2.1 * hz):
		await physics_frame
		var reaction: float = p._casey_overdrive.footing.brace if casey else -layer._angle.x
		if not p.is_on_wall() and not held and reaction > .002:preview = true
		if p.is_on_wall():
			held = true
			wall_pitch = maxf(wall_pitch, reaction)
	check(held and p.position.z < start.z + 4., "physical wall stops actor")
	check(preview and wall_pitch > .04, "anticipation and brace " + str([preview,wall_pitch]))
	p.forced = {"move":Vector3.FORWARD}
	var turn := 0.
	for i in roundi(.36*hz):
		await physics_frame
		var lead: float = p._casey_overdrive.footing.lead if casey else layer._angle.y
		turn = maxf(turn,absf(lead))
	check(not p.is_on_wall() and p.velocity.z < 0. and turn > .035,"release into a reversal " + str(turn))
	p.forced = {"move":Vector3.ZERO}
	var dip := 0.
	for i in roundi(.90*hz):
		await physics_frame
		dip = maxf(dip, layer._angle.x)
	if not casey:check(dip > .012,"braking dip " + str(dip))
	check(layer._angle.length() < .002, "settles without repeated input")
	# Both sides use the same accepted dodge. Change stick direction
	# while it owns travel and watch only the visible anticipation.
	var travel := []
	var glance := []
	for side in [-1.,1.]:
		await reset()
		p.forced = {"signature":true,"move":Vector3.RIGHT}
		await frames(1)
		p.forced = {"move":Vector3.RIGHT * side}
		await frames(roundi(hz*.18))
		check(p.moves.evading or p.cur_anim.begins_with("larry_dodge"),"actual dodge active")
		travel.append(p.position)
		glance.append(layer._angle.y)
		p.forced = {"move":Vector3.ZERO}
		await frames(roundi(1.25*hz))
	check(travel[0].distance_to(travel[1]) < .001,"identical displacement inside locked dodge")
	check(glance[0] < -.03 and glance[1] > .03,"changing look without steering " + str(glance))
	await _dodge_wall(layer,travel[1]-start)
	check(probe.calls > 2 and probe.peak > .01 and probe.peak < .37,"actual applied turn " + str(probe.peak))
	check(probe.unchanged,"no change to physical body, bone lengths, feet or other chains")
	p.forced = {"move":Vector3.LEFT}
	await frames(3)
	p.menu_input_blocked = true
	await frames(2)
	check(not layer.active and layer._angle.is_zero_approx(),"modal releases response")
	p.menu_input_blocked = false
	print("TURN ",p.who," ",[preview,wall_pitch,turn,dip,glance,probe.calls,probe.peak])


func _dodge_wall(layer, path: Vector3):
	# Put a wall across this character's actual evasion arc. Do not
	# assume the goat's backward skip follows the bull's side step.
	await reset()
	var normal := Vector3(path.x,0.,path.z).normalized()
	var radius: float = normal.abs().dot(p.col.shape.size) * .5
	var barrier := StaticBody3D.new()
	solid(barrier,start+normal*(radius+.12)+Vector3.UP*1.5,Vector3(8,3,.08))
	barrier.rotation.y = atan2(normal.x,normal.z)
	await frames(2)
	p.forced = {"signature":true,"move":Vector3.RIGHT}
	var impacted := false
	var reacted := false
	var crossed := false
	for i in roundi(hz*.6):
		await physics_frame
		var evading: bool = p.moves.evading or p.cur_anim.begins_with("larry_dodge")
		if evading and p.is_on_wall():impacted = true
		if evading and impacted and layer._angle.x < -.004:reacted = true
		if normal.dot(p.position-start) > .10:crossed = true
	check(impacted and reacted and not crossed,"blocked mid-dodge " + str([impacted,reacted,crossed]))
	p.forced = {"move":-normal}
	await frames(roundi(.45*hz))
	check(not p.is_on_wall() and normal.dot(p.position-start) < -.25,"separates from obstacle")
	barrier.queue_free()
