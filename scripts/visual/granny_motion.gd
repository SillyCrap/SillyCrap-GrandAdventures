extends SkeletonModifier3D
## Additive acting on Granny's ordinary 25-joint rig. All clocks and impulses
## are per actor. Combat, ring events, sound and root motion belong to gameplay.
var actor: CharacterBody3D
var player: AnimationPlayer
var air: Node
var npc := false
var joints := {}
var last_ring := 0
var listen_age := 2.
var attention := 0.
var last_anchor := Vector3.INF
var last_velocity := Vector3.ZERO
var swing := Vector3.ZERO
var speed := Vector3.ZERO
var frames := Vector2.ZERO
var frames_speed := Vector2.ZERO
var last_head := Vector3.INF
var ferrule := PackedVector3Array()
var tip_center := Vector3.ZERO
var cane_inverse: Transform3D
const GUST := preload("res://scripts/visual/chime_gust.gd")
var gust_fx: GUST

static func attach(sk: Skeleton3D, who: CharacterBody3D) -> void:
	if sk.has_node("GrannyMotion") or not is_instance_valid(who.anim):return
	var mat := sk.get_node_or_null("CastMaterials")
	if not mat or mat.key!="ram" or not mat.body:return
	var cane := sk.get_node_or_null("GrannyRam_CompleteCane") as MeshInstance3D
	if not cane or not cane.mesh:return
	var ctl = load("res://scripts/visual/granny_motion.gd").new()
	ctl.name = "GrannyMotion"
	ctl.actor = who
	ctl.player = who.anim
	ctl.npc = "role" in who
	if ctl.npc:ctl.last_ring = who.extra.get("rang",0)
	for joint in [&"head",&"ear.L",&"ear.R",&"spectacles.prop",&"chime.hang",
			&"upperarm.L",&"forearm.L",&"forearm.R",&"cane.prop",&"upperarm.R",&"root",
			&"thigh.L",&"thigh.R",&"shin.L",&"shin.R",&"foot.R",&"hand_cane.R"]:
		var i := sk.find_bone(joint)
		if i<0:
			ctl.free()
			return
		ctl.joints[joint] = i
	ctl.cane_inverse = sk.get_bone_global_rest(ctl.joints[&"cane.prop"]).affine_inverse()
	for v: Vector3 in cane.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y<.02:
			ctl.ferrule.append(v)
			ctl.tip_center += v
	if ctl.ferrule.is_empty():
		ctl.free()
		return
	ctl.tip_center /= ctl.ferrule.size()
	sk.add_child(ctl)
	if not ctl.npc:
		ctl.gust_fx = GUST.new()
		sk.add_child(ctl.gust_fx)


func _ready() -> void:
	air = get_tree().root.get_node_or_null("Wind")


func _reset() -> void:
	last_anchor = Vector3.INF
	last_head = Vector3.INF
	last_velocity = Vector3.ZERO
	swing = Vector3.ZERO
	speed = Vector3.ZERO
	frames = Vector2.ZERO
	frames_speed = Vector2.ZERO
	attention = 0.
	listen_age = 2.
	if npc:last_ring = actor.extra.get("rang",0)


# Rotate around an existing joint in skeleton space without altering length,
# scale or the animation's local translation.
func _turn(sk: Skeleton3D, i: int, delta: Quaternion) -> void:
	var axes := sk.get_bone_global_pose(i).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*axes.inverse()*delta*axes).normalized())


func _support(sk: Skeleton3D) -> void:
	# The fidget used to tuck the hanging bell inside the hood. Unfold the
	# left arm as the hook crosses the chest, including blended transitions.
	var hook := sk.get_bone_global_pose(joints[&"chime.hang"]).origin
	var tuck := smoothstep(-.286,-.075,hook.x)*(1.-smoothstep(.21,.344,hook.z))
	if tuck>0.:
		for joint in [&"upperarm.L",&"forearm.L"]:
			var i: int = joints[joint]
			var rest := sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
			sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(rest,tuck))
		_turn(sk,joints[&"forearm.L"],Quaternion(Vector3.RIGHT,-.37*tuck))
	# The fidget and the right pivot can bury the ferrule by ~40 mm.
	# Test its actual rim against the nominal floor and lift at the elbow.
	# This keeps the grip rigid and preserves the authored walking arc.
	var to_pose := sk.get_bone_global_pose(joints[&"cane.prop"])*cane_inverse
	var tip := to_pose*tip_center
	if tip.y>.02:return
	var floor_y := INF
	for v in ferrule:floor_y = minf(floor_y,(to_pose*v).y)
	if floor_y>=.0015:return
	var arm: int = joints[&"forearm.R"]
	var pivot := sk.get_bone_global_pose(arm).origin
	var ray := tip-pivot
	var lift := .0015-floor_y
	var rise := ray.y+lift
	var reach := sqrt(maxf(0.,ray.length_squared()-rise*rise))
	# Retain the dodge direction. Only the tucked listening stance needs
	# extra forward reach to clear the front hoof.
	var outward := Vector3(ray.x,0.,ray.z).normalized()
	var tucked := (1.-smoothstep(.114,.203,ray.x))*smoothstep(0.,.014,lift)
	outward = outward.lerp(Vector3(.80,0.,.60),tucked).normalized()
	var target := outward*reach+Vector3.UP*rise
	_turn(sk,arm,Quaternion(ray.normalized(),target.normalized()))


func _pendulum(sk: Skeleton3D, dt: float, wind: Vector3, ring: bool) -> void:
	var bell: int = joints[&"chime.hang"]
	var pose := sk.get_bone_global_pose(bell)
	var anchor := sk.to_global(pose.origin)
	var basis := sk.global_basis.orthonormalized()
	# Gravity in world space. Derive inertia from the moving hook, including
	# turns, the lift of her wrist and braking. Give teleports no impulse.
	if last_anchor.is_finite():
		var velocity := ((anchor-last_anchor)/dt).limit_length(12.)
		var change := velocity-last_velocity
		change.y = 0.
		speed -= .52*change.limit_length(5.)
		last_velocity = velocity
	else:
		last_velocity = actor.velocity
	last_anchor = anchor
	if ring:speed += 1.38*basis.x*(-1. if last_ring%2 else 1.)
	var target := ((wind-last_velocity)*Vector3(1.,0.,1.)*.044).limit_length(.39)
	var steps := ceili(dt*90.)
	var h := dt/steps
	for k in steps:
		speed += ((target-swing)*39.-speed*4.3)*h
		swing += speed*h
		if swing.length_squared()>.36:
			swing = swing.limit_length(.60)
			speed = speed.slide(swing.normalized())
	_hang(sk)


func _hang(sk: Skeleton3D) -> void:
	var bell: int = joints[&"chime.hang"]
	var pose := sk.get_bone_global_pose(bell)
	var basis := sk.global_basis.orthonormalized()
	# Remove the wrist's tilt from the long hanging section. Keep its twist
	# and the short cord held by the fingers. Limit travel toward the robe.
	var down := basis.transposed()*(Vector3.DOWN+swing)
	down.x = minf(down.x,.21)
	down.z = maxf(down.z,-.16)
	var from := pose.basis*sk.get_bone_global_rest(bell).basis.inverse()*Vector3.DOWN
	_turn(sk,bell,Quaternion(from.normalized(),down.normalized()))


func _acting(sk: Skeleton3D, dt: float, gust: float) -> void:
	var clip := player.current_animation
	var t := clampf(player.current_animation_position/maxf(.001,player.current_animation_length),0.,1.)
	var windup := 0.
	var snap := 0.
	var wobble := 0.
	var pivot := 0.
	if clip=="moves/cane_sweep" or clip=="act":
		# A long windup, two-beat hold across contact and an uneven rebound.
		windup = smoothstep(.01,.27,t)*(1.-smoothstep(.32,.438,t))
		snap = smoothstep(.32,.448,t)*(1.-smoothstep(.59,.77,t))
		wobble = sin((t-.54)*29.)*smoothstep(.52,.62,t)*(1.-smoothstep(.65,.99,t))
	elif clip in ["moves/cane_pivot_l","moves/cane_pivot_r"]:
		var side := -1. if clip.ends_with("_l") else 1.
		pivot = side*smoothstep(0.,.25,t)*(1.-smoothstep(.46,.93,t))
	var listen := smoothstep(0.,.18,listen_age)*(1.-smoothstep(.68,1.42,listen_age))
	if clip=="fidget":listen = maxf(listen,smoothstep(.03,.32,t)*(1.-smoothstep(.71,1.,t)))
	if clip=="idle":listen = maxf(listen,.68*smoothstep(3.,7.,gust))
	if clip not in ["idle","fidget","walk"]:listen = 0.
	attention = lerpf(attention,listen,1.-exp(-10.*dt))
	var cock := attention
	var angles := Vector3(-.098*windup+.132*snap+.041*wobble+.030*cock,
		.128*windup-.174*snap+.065*wobble-.228*cock+.13*pivot,
		-.104*windup+.145*snap-.116*wobble+.171*cock-.20*pivot)
	_turn(sk,joints[&"head"],Basis.from_euler(angles).get_rotation_quaternion())
	_turn(sk,joints[&"ear.L"],Quaternion(Vector3.BACK,-.27*cock+.17*wobble))
	_turn(sk,joints[&"ear.R"],Quaternion(Vector3.BACK,-.10*cock+.19*windup-.20*snap))
	# Glasses lag the bridge, overshoot once, then settle on their own.
	var head := sk.get_bone_global_pose(joints[&"head"]).basis.orthonormalized()
	var tilt := Vector3(head.z.y,head.x.y,0.)
	if last_head.is_finite():
		frames_speed += Vector2(tilt.x-last_head.x,last_head.y-tilt.y).limit_length(.28)*5.
	last_head = tilt
	var steps := ceili(dt*90.)
	var h := dt/steps
	for k in steps:
		frames_speed -= (frames*350.+frames_speed*16.)*h
		frames = (frames+frames_speed*h).limit_length(.061)
	var offset := Basis.from_euler(Vector3(frames.x,0.,frames.y))
	_turn(sk,joints[&"spectacles.prop"],offset.get_rotation_quaternion())


# One full turn around the body's vertical axis. Lift the chime hand,
# counterbalance with the cane, draw one knee up and point the other hoof.
# Only the skin turns. Steering, camera and collision keep their heading.
func _pirouette(sk: Skeleton3D, t: float) -> void:
	var reach := smoothstep(.0,.19,t)*(1.-smoothstep(.72,.98,t))
	var spot := sin(TAU*t)*reach
	var spin := smoothstep(.035,.92,t)
	for joint in [&"upperarm.R",&"forearm.R",&"hand_cane.R",&"thigh.R",&"shin.R",&"foot.R"]:
		var i: int = joints[joint]
		var rest := sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
		sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(rest,reach))
	_turn(sk,joints[&"upperarm.L"],Quaternion(Vector3.BACK,-.79*reach))
	_turn(sk,joints[&"forearm.L"],Quaternion(Vector3.RIGHT,-.58*reach))
	_turn(sk,joints[&"upperarm.R"],Quaternion(Vector3.BACK,1.12*reach))
	_turn(sk,joints[&"forearm.R"],Quaternion(Vector3.RIGHT,-.44*reach))
	_turn(sk,joints[&"hand_cane.R"],Quaternion(Vector3.BACK,-.60*reach))
	_turn(sk,joints[&"thigh.L"],Quaternion(Vector3.BACK,-.49*reach))
	_turn(sk,joints[&"shin.L"],Quaternion(Vector3.RIGHT,.45*reach))
	_turn(sk,joints[&"thigh.R"],Quaternion(Vector3.BACK,-.22*reach))
	_turn(sk,joints[&"foot.R"],Quaternion(Vector3.RIGHT,.44*reach))
	_turn(sk,joints[&"head"],Quaternion(Vector3.UP,-.5*spot)*Quaternion(Vector3.RIGHT,-.19*reach))
	_turn(sk,joints[&"root"],Quaternion(Vector3.UP,TAU*spin-.19*sin(PI*minf(1.,t/.19))))


func _process_modification_with_delta(dt: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(player):return
	if dt<=0.:
		# A velocity-sampled air pose can be evaluated with a zero delta.
		# Reapply gravity at the new wrist without advancing the spring.
		if not npc and player.current_animation=="air" and not actor.death_active and not (actor.rig and actor.rig.ragdolling):
			_hang(get_skeleton())
		return
	var paused := dt>.12 or not actor.is_visible_in_tree() or not player.is_playing()
	if npc:
		paused = paused or actor.state in ["down","flung","sleep"]
	else:
		paused = paused or actor.fainted or actor.death_active or (actor.rig!=null and actor.rig.ragdolling)
	var twirl: bool = not paused and not npc and player.current_animation=="sky/chime_turn" and actor.air_move and actor.air_move.age>=0.
	if gust_fx and not twirl:gust_fx.clear()
	if paused:
		if last_anchor.is_finite():_reset()
		return
	var sk := get_skeleton()
	if twirl:
		_pirouette(sk,clampf(actor.air_move.age/actor.air_move.TURN_TIME,0.,1.))
	else:
		_support(sk)
	var hook := sk.get_bone_global_pose(joints[&"chime.hang"]).origin
	if twirl:gust_fx.draw_wind(actor.air_move.age/actor.air_move.TURN_TIME,hook)
	var anchor := sk.to_global(hook)
	if last_anchor.is_finite() and anchor.distance_squared_to(last_anchor)>6.25:_reset()
	var count: int = actor.extra.get("rang",0) if npc else 0
	var ring := count>last_ring
	last_ring = count
	listen_age = 0. if ring else minf(2.,listen_age+dt)
	var wind: Vector3 = air.at(anchor) if is_instance_valid(air) else Vector3.ZERO
	_pendulum(sk,dt,wind,ring)
	_acting(sk,dt,wind.length())
