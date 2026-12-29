extends SkeletonModifier3D
## Ordinary Alf. Only the added ear tips, tuft and fetlocks use absolute
## offsets. Head accents layer on top of the active clip and look target.
## The separate guitar modifier gets the final say on all four hoof targets.
var actor: CharacterBody3D
var player: AnimationPlayer
var npc := false
var clock := 0.
var joints := {}
var rest: Array[Basis] = []
var tilt := Vector3.ZERO
var pin := Vector2.ZERO
var rate := Vector2.ZERO
var last := Vector3.INF
var front := Vector3.ZERO
var speed := Vector3.ZERO


static func attach(sk: Skeleton3D, source: CharacterBody3D, offset: float) -> void:
	if sk.has_node("AlfMotion") or not is_instance_valid(source.anim):return
	var material := sk.get_node_or_null("CastMaterials")
	if not material or material.key!="alf" or not material.body:return
	var driver = load("res://scripts/visual/alf_motion.gd").new()
	driver.name = "AlfMotion"
	driver.actor = source
	driver.npc = "role" in source
	driver.player = source.anim
	driver.clock = offset
	for i in sk.get_bone_count():
		driver.joints[sk.get_bone_name(i)] = i
		driver.rest.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	sk.add_child(driver)


func _turn(sk: Skeleton3D, joint: StringName, angles: Vector3) -> void:
	var i: int = joints[joint]
	var delta := rest[i].transposed()*Basis.from_euler(angles)*rest[i]
	var initial := sk.get_bone_pose_rotation(i) if joint==&"head" else sk.get_bone_rest(i).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i,(initial*delta.get_rotation_quaternion()).normalized())


func _beat(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(actor) or not is_instance_valid(player):return
	var sk := get_skeleton()
	var paused := dt>.12 or not sk.is_visible_in_tree() or not player.is_playing()
	if npc:
		paused = paused or actor.state in ["down","flung","sleep"] or actor.anim!=player
	else:
		paused = paused or actor.fainted or actor.death_active or (actor.rig and actor.rig.ragdolling)
	if paused:
		last = Vector3.INF
		return
	var axes := sk.global_basis.orthonormalized()
	var here := sk.global_position
	var first := not last.is_finite() or last.distance_squared_to(here)>6.25
	var turn := 0.
	if first:
		pin = Vector2.ZERO
		rate = Vector2.ZERO
		tilt = Vector3.ZERO
	else:
		var kick := axes.transposed()*(actor.velocity-speed).limit_length(8.)
		turn = clampf(front.signed_angle_to(axes.z,axes.y)/dt,-8.,8.)
		rate += Vector2(-kick.z+.45*kick.y,kick.x)*.49
	last = here
	front = axes.z
	speed = actor.velocity
	clock += dt
	var t := clampf(player.current_animation_position/maxf(player.current_animation_length,.001),0.,1.)
	var clip := player.current_animation
	var gait := 1. if clip=="run" else .52 if clip=="walk" else 0.
	var wave := sin(t*TAU)
	var pose := Vector3(.041*gait*sin(2.*TAU*t-.56),.039*gait*wave,-.067*gait*wave)
	var ears := -.16*gait
	var flick := 0.
	var music = actor.guitar_visual
	if music and music.play_weight>0.:
		# One lazy nod per picked note. Let his left ear answer a little
		# late while the front hooves stay with the moving instrument.
		var beat := clampf(1.-music.beat_left/.28,0.,1.)
		var rear: float = music.pose.rear
		pose = rear*Vector3(.104*_beat(beat,0.,.35,1.),0.,.081*sin(music.time*4.4))
		flick = rear*_beat(beat,.17,.57,1.)
	elif clip=="idle" or clip=="fidget":
		# A dreamy double take, then the head catches up to the ears.
		var u := fposmod(clock,5.8)
		flick = _beat(u,.24,.33,.55)+.67*_beat(u,.59,.69,.95)
		pose = Vector3(.039*sin(2.1*clock),-.14*_beat(u,.57,1.27,2.46),.117*_beat(u,.44,1.,2.13))
	elif clip=="moves/parting_hoof":
		var load_up := _beat(t,0.,.19,.33)
		var strike := _beat(t,.21,.4,.64)
		pose = Vector3(.11*load_up-.18*strike,.13*strike,-.12*load_up+.088*strike)
		ears = .19*load_up-.34*strike
	elif clip.begins_with("moves/soft_retreat"):
		var side := -1. if clip.ends_with("_l") else 1.
		var duck := _beat(t,0.,.27,.59)
		var glance := _beat(t,.12,.49,.93)
		pose = Vector3(.12*duck-.074*glance,.24*side*glance,-.14*side*duck)
		ears = -.22*duck
		flick = _beat(t,.5,.68,.91)
	var goal := Vector2(ears+.043*gait*sin(2.*TAU*t-.95),-.024*turn)
	var steps := ceili(dt*120.)
	var h := dt/steps
	for i in steps:
		rate += ((goal-pin)*448.-rate*25.)*h
		pin = (pin+rate*h).limit_length(.43)
	tilt = tilt.lerp(pose,1.-exp(-24.*dt))
	_turn(sk,&"head",tilt)
	_turn(sk,&"alf_ear.L",Vector3(pin.x,0.,.26*flick+pin.y))
	_turn(sk,&"alf_ear.R",Vector3(.83*pin.x-.081*flick,0.,-.083*flick+.8*pin.y))
	_turn(sk,&"alf_tail_tuft",Vector3(.064*sin(clock*3.)-.52*pin.x,.12*sin(clock*4.-.4)+1.34*pin.y,0.))
	if gait>0.:
		# Curl the toes only during swing. Measure lift from each original
		# ankle rest height, with zero offset on a planted hoof.
		for name_: StringName in [&"frontfetlock.L",&"frontfetlock.R",&"backfetlock.L",&"backfetlock.R"]:
			var j: int = joints[name_]
			var lift := sk.get_bone_global_pose(j).origin.y-sk.get_bone_global_rest(j).origin.y
			_turn(sk,name_,Vector3(.13*gait*smoothstep(.013,.062,lift),0.,0.))
