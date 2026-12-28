extends SkeletonModifier3D
## Ordinary Ralph only. Preserve the paired foot plants, hand-authored bog
## activities and combat clips. Right wrist slips over the pocket lip before
## the elbow swings away. Left hand owns the rude gesture.
const REQUIRED := [&"root",&"upperarm.R",&"forearm.R",&"wrist.R",&"upperarm.L",
	&"forearm.L",&"wrist.L",&"gesture_finger.L",&"gesture_tip.L",&"head",
	&"jaw",&"spectacles.prop",&"rolled_honey_weed",&"shin.L",&"shin.R"]
var actor: CharacterBody3D
var player: AnimationPlayer
var joints := {}
var axes: Array[Basis] = []
var clock := 0.
var free_hand := 0.
var heckle := 0.
var inversion := 0.
var _walk := 0.
var _laugh := 0.


static func attach(sk: Skeleton3D, source: CharacterBody3D, offset: float) -> void:
	if sk.has_node("RalphMotion") or not sk.has_node("CastMaterials"): return
	for joint in REQUIRED:
		if sk.find_bone(joint)<0:return
	var motion = load("res://scripts/visual/ralph_motion.gd").new()
	motion.name = "RalphMotion"
	motion.actor = source
	motion.player = source.anim
	motion.clock = fposmod(offset,7.7)
	for i in sk.get_bone_count():
		motion.joints[sk.get_bone_name(i)] = i
		motion.axes.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	sk.add_child(motion)


func _pose(sk: Skeleton3D, joint: StringName, angles: Vector3, weight: float, add := false) -> void:
	var i: int = joints[joint]
	var delta := (axes[i].transposed()*Basis.from_euler(angles)*axes[i]).get_rotation_quaternion()
	var current := sk.get_bone_pose_rotation(i)
	var base := current if add else sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i,current.slerp((base*delta).normalized(),weight))


# Roll over his shoulders, keeping the rolled stem and face above the honey.
# The existing float, laugh and flip clips continue underneath. Toe rope and
# smoke sockets sample the final bones rather than the character capsule.
func _float(sk: Skeleton3D, dt: float) -> void:
	var u := fposmod(actor.clock,13.)
	var goal := smoothstep(.55,1.85,u)*(1.-smoothstep(9.6,11.25,u))
	inversion = move_toward(inversion,goal,dt*1.55)
	if inversion<.001:return
	var beat := sin(actor.clock*4.1)
	_pose(sk,&"shin.L",Vector3(.34+.26*beat,0,0),inversion,true)
	_pose(sk,&"shin.R",Vector3(.34-.26*beat,0,0),inversion,true)
	_pose(sk,&"head",Vector3(.23,.10*beat,-.04),inversion,true)
	var root_id: int = joints[&"root"]
	var origin := sk.get_bone_global_pose(root_id)
	var head: int = joints[&"head"]
	var face := sk.get_bone_global_pose(head)*sk.get_bone_global_rest(head).affine_inverse()
	var mouth := face*Vector3(.13,.79,.16)
	var rock := Basis(Vector3.RIGHT,(-1.28+.045*beat)*inversion)
	var pivot := Vector3(0.,mouth.y,mouth.z)
	origin.origin = pivot+rock*(origin.origin-pivot)
	origin.origin.y += (.107+.016*sin(actor.clock*2.3)-mouth.y)*inversion
	origin.basis = rock*origin.basis
	sk.set_bone_global_pose(root_id,origin)


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(actor) or not is_instance_valid(player) or not actor.is_visible_in_tree():return
	if actor is Pet and (actor.fainted or actor.death_active or (actor.rig and actor.rig.ragdolling)):return
	var sk := get_skeleton()
	clock += minf(dt,.08)
	var clip := String(player.assigned_animation)
	if clip.begins_with("float") and actor.has_meta("inverted_drifter"):
		_float(sk,dt)
		return
	inversion = 0.
	if clip not in ["idle","walk","run","act","laugh"]:
		_walk = 0.
		heckle = 0.
		_laugh = 0.
		return
	var moving := clip in ["walk","run"]
	var chase: bool = moving and actor is Npc and actor.role=="ralph" and is_instance_valid(actor.extra.get("mark"))
	var t := player.current_animation_position
	var phase := TAU*t/maxf(.01,player.current_animation_length)
	var bob := sin(phase-.64) if moving else .16*sin(clock*2.6)
	# His slower stroll alternates several full hops hands-in and hands-out.
	var stroll := fposmod(clock,7.7)
	var out := clip in ["run","laugh"] or (clip=="walk" and stroll>3.3)
	free_hand = move_toward(free_hand,float(out),dt*(3.8 if out else 2.35))
	var open := smoothstep(0.,1.,free_hand)
	var lift := sin(PI*free_hand)
	_walk = move_toward(_walk,float(clip in ["idle","walk","run"]),dt*7.)
	heckle = move_toward(heckle,float(chase),dt*6.)
	_laugh = move_toward(_laugh,float(clip=="laugh" or chase),dt*8.)
	var ha := sin(clock*29.)
	var release := -.12*open-.19*lift-.26*bob*open
	_pose(sk,&"upperarm.R",Vector3(release,-.05*open,.41*open+.085*lift),1.)
	_pose(sk,&"forearm.R",Vector3(-.20*open-.43*lift+.12*open*bob,.06*open,-.13*open),1.)
	_pose(sk,&"wrist.R",Vector3(.12*open*sin(phase-1.1),-.13*lift,.08*open),1.)
	if _walk>0.:
		var up := smoothstep(.0,1.,heckle)
		var hang := Vector3(.18+.07*bob,.45,.95+.078*bob)
		var jab := Vector3(-.15-.09*ha,.03,-.17-.09*bob)
		_pose(sk,&"upperarm.L",hang.lerp(jab,up),_walk)
		_pose(sk,&"forearm.L",Vector3(.22,-.16,.31)*(1.-up),_walk)
		_pose(sk,&"wrist.L",Vector3(.09*bob,.08*up,-.08*ha*up),_walk)
		# Fold at the painted knuckle, a little ahead of the original joint
		# centre. Otherwise the fingertip sticks up even with a closed hand.
		var curl := (1.-up)*_walk
		var wrist: int = joints[&"wrist.L"]
		var palm := sk.get_bone_global_pose(wrist)
		palm.basis = Basis(Vector3.RIGHT,.62*curl)*palm.basis
		sk.set_bone_global_pose(wrist,palm)
		var first: int = joints[&"gesture_finger.L"]
		var before := sk.get_bone_global_pose(first)
		_pose(sk,&"gesture_finger.L",Vector3(-1.53*(1.-up),.0,.07*ha*up),_walk)
		_pose(sk,&"gesture_tip.L",Vector3(-1.04*(1.-up),.0,.08*ha*up),_walk)
		var knuckle := axes[first].transposed()*Vector3(0.,-.013,.037)
		var after := sk.get_bone_global_pose(first)
		after.origin += (before.basis*knuckle-after.basis*knuckle)*curl
		sk.set_bone_global_pose(first,after)
	if _laugh>0.:
		_pose(sk,&"head",Vector3(-.10+.05*ha,.035*sin(clock*11.),.055*ha),_laugh,true)
		_pose(sk,&"jaw",Vector3(.17+.096*ha,0,0),_laugh)
		_pose(sk,&"spectacles.prop",Vector3(.037*sin(clock*29.-.8),0,0),_laugh,true)
		_pose(sk,&"rolled_honey_weed",Vector3(.092*sin(clock*29.-1.2),0,0),_laugh,true)
