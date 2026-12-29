extends SkeletonModifier3D
## Ordinary Chef Whiskers. The printed paw is now free from the cheek.
## Solve the four original controls about the refitted bends of the new
## surface. Leave the source skeleton, contact tracks and action clocks alone.
const SHOULDER := Vector3(.193,.466,.034)
const ELBOW := Vector3(.286,.479,.106)
const WRIST := Vector3(.300,.488,.251)
const DIGITS := Vector3(.300,.489,.318)
const Ribbon := preload("res://scripts/visual/motion_ribbon.gd")
var swipe: Ribbon
var actor: CharacterBody3D
var player: AnimationPlayer
var npc := false
var joints := {}
var rest: Array[Transform3D] = []
var gait := 0.
var clock := 0.
var crown := Vector2.ZERO
var rate := Vector2.ZERO
var last_head := Vector3.INF
var last_velocity := Vector3.ZERO
var last_axis := Vector3.ZERO
var air: Node

static func attach(sk: Skeleton3D, source: CharacterBody3D) -> void:
	if sk.has_node("ChefMotion") or not is_instance_valid(source.anim):return
	var mat := sk.get_node_or_null("CastMaterials")
	if not mat or mat.key!="cat_frantic" or not mat.body:return
	var ctl = load("res://scripts/visual/chef_motion.gd").new()
	ctl.name = "ChefMotion"
	ctl.actor = source
	ctl.player = source.anim
	ctl.npc = "role" in source
	for i in sk.get_bone_count():
		ctl.joints[sk.get_bone_name(i)] = i
		ctl.rest.append(sk.get_bone_global_rest(i))
	sk.add_child(ctl)


func _ready() -> void:
	air = get_tree().root.get_node_or_null("Wind")


func _reset() -> void:
	if swipe:swipe.clear()
	last_head = Vector3.INF
	crown = Vector2.ZERO
	rate = Vector2.ZERO
	gait = 0.


func _accent(sk: Skeleton3D, joint: StringName, angles: Vector3) -> void:
	var i: int = joints[joint]
	var axes := rest[i].basis.orthonormalized()
	var delta := axes.transposed()*Basis.from_euler(angles)*axes
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*delta.get_rotation_quaternion()).normalized())


# Calculate the next segment relative to the previous segment's new pivot.
# A local write avoids a complete skeleton update at each elbow and digit.
func _segment(sk: Skeleton3D, joint: StringName, parent: Transform3D, frame: Transform3D) -> Transform3D:
	var i: int = joints[joint]
	var global := frame*rest[i]
	sk.set_bone_pose(i,parent.affine_inverse()*global)
	return global


func _arm(sk: Skeleton3D, clip: String, t: float, dt: float, first: bool) -> void:
	var running := clip=="run"
	var moving := running or clip=="walk"
	var effort := 1. if moving else 0.
	var striking := clip=="moves/honey_slap"
	var pouncing := clip in ["moves/cat_pounce_l","moves/cat_pounce_r"]
	if first:gait = effort
	gait = lerpf(gait,effort,1.-exp(-16.*dt))
	# When still he clutches at his temple. Drop the paw into a loose
	# counter-swing opposite the actual planted foot when he sets off.
	var stride := clampf((sk.get_bone_global_pose(joints[&"toe_pad.R"]).origin.z-.01)/.112,-1.,1.)
	var swing := stride*(1. if running else .70)
	var panic := sin(clock*18.)*(.025 if clip=="idle" else .057)
	var upper := Vector3(.018,.11,-.024+panic)
	var lower := Vector3(-1.045+panic,.115,.055)
	var wrist := Vector3(.018,-.081,panic)
	var flick := .035+panic
	upper = upper.lerp(Vector3(.79+.50*swing,.325,-.972),gait)
	lower = lower.lerp(Vector3(1.19+.77*swing,.064,-.047),gait)
	wrist = wrist.lerp(Vector3(-.125-.285*swing,-.11,.15*swing),gait)
	if striking:
		# Palm sweeps from right to left across the existing .17-.48
		# contact window. The wrist and fingertips arrive last.
		var windup := smoothstep(0.,.14,t)
		var hit := smoothstep(.155,.485,t)
		var release := smoothstep(.54,.98,t)
		var carry := windup*(1.-release)
		var bend := smoothstep(.21,.54,t)
		upper = upper.lerp(Vector3(-.08,.16-1.18*hit,.108),carry)
		lower = lower.lerp(Vector3(-.205+.27*hit,.555-1.285*hit,-.43+.84*hit),carry)
		wrist = wrist.lerp(Vector3(-.16,.44-.87*bend,.50),carry)
		flick += (.22-.81*bend)*carry
		_accent(sk,&"head",Vector3(-.08+.18*hit,.16-.29*hit,.14-.26*hit)*carry)
	elif pouncing:
		var side := -1. if clip.ends_with("_l") else 1.
		var leap := smoothstep(0.,.25,t)*(1.-smoothstep(.55,1.,t))
		upper = upper.lerp(Vector3(.04,.445,-.24*side),leap)
		lower = lower.lerp(Vector3(-.56,1.08,-.29*side),leap)
		wrist.z += .41*side*leap
		_accent(sk,&"head",Vector3(-.074,.104*side,-.162*side)*leap)
	elif clip in ["fidget","act","special"]:
		var alarm := smoothstep(.04,.25,t)*(1.-smoothstep(.59,1.,t))
		upper.y += .21*alarm
		lower.y += .44*alarm
		wrist.z -= .39*alarm
		_accent(sk,&"head",Vector3(-.12,.093,.11)*alarm)
	var chest: int = joints[&"chest"]
	var parent := sk.get_bone_global_pose(chest)
	var trunk := parent*rest[chest].affine_inverse()
	var shoulder := trunk*SHOULDER
	var arm := trunk.basis*Basis.from_euler(upper,EULER_ORDER_XZY)
	var elbow := shoulder+arm*(ELBOW-SHOULDER)
	var fore := trunk.basis*Basis.from_euler(lower)
	var hand := elbow+fore*(WRIST-ELBOW)
	var palm := fore*Basis.from_euler(wrist)
	var knuckle := hand+palm*(DIGITS-WRIST)
	var fingers := palm*Basis(Vector3.RIGHT,flick)
	# Only the contact stroke leaves honey in the air. Reuse the arc until
	# this ordinary kitchen cat unloads, including interrupted attacks.
	var contact := striking and t>=.17 and t<=.48
	if contact and not swipe:
		swipe = Ribbon.new(.12,.036)
		swipe.name = "HoneyFlick"
		sk.add_child(swipe)
	if swipe:
		swipe.follow(dt,contact,sk.to_global(knuckle+fingers*Vector3(0.,0.,.043)))
	parent = _segment(sk,&"upperarm.R",parent,Transform3D(arm,shoulder-arm*SHOULDER))
	parent = _segment(sk,&"forearm.R",parent,Transform3D(fore,elbow-fore*ELBOW))
	parent = _segment(sk,&"wrist.R",parent,Transform3D(palm,hand-palm*WRIST))
	_segment(sk,&"paw_digits.R",parent,Transform3D(fingers,knuckle-fingers*DIGITS))
	_accent(sk,&"ear.R",Vector3(.025*panic,0.,.068*sin(clock*11.)-.35*flick))
	_accent(sk,&"ear.L",Vector3(.04*stride*gait,0.,-.048*sin(clock*13.+.4)))


func _hat(sk: Skeleton3D, dt: float) -> void:
	var hat: int = joints[&"chef_hat_crown"]
	var anchor := sk.to_global(sk.get_bone_global_pose(hat).origin)
	var axes := sk.global_basis.orthonormalized()
	var head: int = joints[&"head"]
	var up := axes*sk.get_bone_global_pose(head).basis*rest[head].basis.inverse()*Vector3.UP
	var wind: Vector3 = air.at(anchor) if is_instance_valid(air) else Vector3.ZERO
	if last_head.is_finite() and anchor.distance_squared_to(last_head)<6.25:
		var velocity := ((anchor-last_head)/dt).limit_length(15.)
		var change := axes.transposed()*(velocity-last_velocity).limit_length(8.)
		var turn := axes.transposed()*(up-last_axis)
		rate += Vector2(-change.z-.31*change.y,change.x-.25*change.y)*.40
		rate += Vector2(-turn.z,turn.x)*5.
		last_velocity = velocity
	else:
		crown = Vector2.ZERO
		rate = Vector2.ZERO
		last_velocity = actor.velocity
	last_head = anchor
	last_axis = up
	var flow := axes.transposed()*(wind-last_velocity)
	var goal := Vector2(flow.z,-flow.x).limit_length(8.)*.011
	var steps := ceili(100.*dt)
	var h := dt/steps
	for i in steps:
		rate += ((goal-crown)*198.-rate*13.)*h
		crown += rate*h
		if crown.length_squared()>.0225:
			crown = crown.limit_length(.15)
			rate = rate.slide(crown.normalized())
	_accent(sk,&"chef_hat_crown",Vector3(crown.x,0.,crown.y))
	_accent(sk,&"tongue",Vector3(.09*sin(clock*12.)-.43*crown.x,.13*sin(clock*7.)+.57*crown.y,0.))
	_accent(sk,&"tail.mid",Vector3(-.6*crown.x,.165*sin(clock*5.),0.))
	_accent(sk,&"tail.tip",Vector3(.078*sin(clock*7.),.21*sin(clock*5.-.84),.52*crown.y))


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(actor) or not is_instance_valid(player):return
	var sk := get_skeleton()
	var paused := dt>.12 or not sk.is_visible_in_tree() or not player.is_playing()
	if npc:
		paused = paused or actor.state in ["down","flung","sleep"] or actor.anim!=player
	else:
		paused = paused or actor.fainted or actor.death_active or (actor.rig!=null and actor.rig.ragdolling)
	if paused:
		if last_head.is_finite():_reset()
		return
	clock = fposmod(clock+dt,TAU)
	var t := clampf(player.current_animation_position/maxf(.001,player.current_animation_length),0.,1.)
	_arm(sk,player.current_animation,t,dt,not last_head.is_finite())
	_hat(sk,dt)
