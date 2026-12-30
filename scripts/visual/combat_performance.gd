extends SkeletonModifier3D
## Additive acting on the existing ordinary fighters. The simulation still owns
## every attack, its target, front foot, staff path, hit time and recovery.
const LANDMARKS := {
	"bear": [&"glove.L",&"glove.R",&"ear.L",&"jaw",&"toe_pad.L"],
	"pom_eye": [&"upper_paw.L",&"claw.R",&"whisker.L",&"body"],
	"general_pom_kai": [&"staff",&"hand.L",&"brow.R",&"jaw_lower",&"plume_mid"],
}
var actor: CharacterBody3D
var player: AnimationPlayer
var species: String
var joints := {}
var axes: Array[Basis] = []
var guard := 0.
var slip := 0.


static func attach(model: Node3D, source: CharacterBody3D, ap: AnimationPlayer, key: String) -> void:
	if not LANDMARKS.has(key) or not is_instance_valid(ap):return
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:return
	var sk := rigs[0] as Skeleton3D
	if sk.has_node("CombatPerformance"):return
	for name_ in LANDMARKS[key]:
		if sk.find_bone(name_)<0:return
	var pose = load("res://scripts/visual/combat_performance.gd").new()
	pose.name = "CombatPerformance"
	pose.actor = source
	pose.player = ap
	pose.species = key
	for i in sk.get_bone_count():
		pose.joints[sk.get_bone_name(i)] = i
		pose.axes.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	sk.add_child(pose)


func _turn(sk: Skeleton3D, bone: StringName, angles: Vector3) -> void:
	var i: int = joints[bone]
	var local := axes[i].transposed()*Basis.from_euler(angles)*axes[i]
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*local.get_rotation_quaternion()).normalized())


static func _beat(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))


func _bear(sk: Skeleton3D, clip: String, t: float) -> void:
	var power := 0.
	var tilt := 0.
	var bounce := 0.
	match clip:
		"bear_boxing_hook","bear_boxing_jab":
			# Both punches connect at .21 seconds of authored clip time.
			var hook := clip=="bear_boxing_hook"
			var side := -1. if hook else 1.
			var coil := _beat(t,.0,.104,.186)
			power = _beat(t,.118,.21,.345)
			bounce = _beat(t,.235,.328,.515)
			tilt = side*(.06*coil-.115*power+.053*bounce)
			_turn(sk,&"chest",Vector3(-.042*coil+.077*power,tilt,.44*tilt))
			# Native jab leads with R, hook with L. Drive from the shoulder,
			# recoil the lead glove and leave the other fist near the chin.
			_turn(sk,&"upperarm.L" if hook else &"upperarm.R",Vector3(-.055*power,.27*tilt,0.))
			_turn(sk,&"forearm.L" if hook else &"forearm.R",Vector3(-.09*power,0.,.07*side*power))
			_turn(sk,&"glove.L" if hook else &"glove.R",Vector3(.086*bounce,tilt,.0))
			# A short cartoon stretch split between the elbow and glove.
			var reach := (Vector3(.056,.018,.069) if hook else Vector3(-.034,.01,.098))*power
			for joint in (["forearm.L","glove.L"] if hook else ["forearm.R","glove.R"]):
				var i: int = joints[joint]
				var pose := sk.get_bone_global_pose(i)
				pose.origin += reach*.5
				sk.set_bone_global_pose(i,pose)
		"bear_boxing_guard","bear_boxing_block","bear_boxing_dodge":
			var protect := sin(PI*clampf(t/player.current_animation_length,0.,1.))
			_turn(sk,&"forearm.L",Vector3(-.09,.06,.032)*protect)
			_turn(sk,&"forearm.R",Vector3(-.11,-.054,-.04)*protect)
			tilt = .038*protect
		"bear_boxing_shuffle","bear_gorilla_run":
			var cycle := TAU*t/player.current_animation_length
			var low := clip=="bear_gorilla_run"
			tilt = (.063 if low else .034)*sin(cycle)
			bounce = (.88 if low else .42)*sin(2.*cycle-.64)
			_turn(sk,&"chest",Vector3(.024*bounce,.58*tilt,tilt))
		"bear_boxing_stagger","bear_landing","bear_escape_jump":
			bounce = _beat(t,.0,.108,.36)
			power = _beat(t,.052,.153,.31)
			tilt = -.114*bounce
		_:
			return
	_turn(sk,&"head",Vector3(-.09*power+.042*bounce,.65*tilt,-tilt))
	_turn(sk,&"jaw",Vector3(.093*power,0.,0.))
	_turn(sk,&"ear.L",Vector3(-.14*bounce,.0,.08*power))
	_turn(sk,&"ear.R",Vector3(-.103*bounce,.0,-.11*power))


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(actor) or not actor.is_visible_in_tree() or not is_instance_valid(player):return
	var sk := get_skeleton()
	if species=="bear":
		if player.is_playing():_bear(sk,player.current_animation,player.current_animation_position)
		return
	var fx: Node3D = actor.dimensional_fx
	if not is_instance_valid(fx): return
	var cue: String = fx.phase
	if cue in ["defeat","emerge","buried"] or actor.burrow_left>0.:
		guard = 0.
		slip = 0.
		return
	var t: float = fx.phase_time
	# Only a real accepted block triggers recoil, never an unchallenged guard.
	# Keep the existing .52s punishable window; only additive rotations change.
	var recoil := _beat(t,0.,.075,.32) if cue=="guard_recoil" else 0.
	var unwind := _beat(t,.075,.21,.48) if cue=="guard_recoil" else 0.
	var target_guard := float(cue in ["guard","slip"])
	if cue=="guard_recoil":target_guard=.88*(1.-smoothstep(.09,.48,t))
	guard = move_toward(guard,target_guard,dt*8.)
	slip = move_toward(slip, float(cue=="slip"), dt*10.)
	var large := species=="general_pom_kai"
	var hit := _beat(t,0.,.078,.32) if cue=="impact" else 0.
	var answering := cue=="counter"
	var blow := 0.
	var windup := 0.
	if cue in ["counter","attack"]:
		var contact := .68 if large else .48
		if player.assigned_animation!="attack":contact=.46
		windup = _beat(t,0.,contact*.42,contact*.94)
		blow = _beat(t,contact-.115,contact,contact+.18)*(1. if answering else .55)
	if large:
		# Present the open gauntlet, draw it back, snap the fingers closed.
		# The staff is carried by the opposite arm. Keep its entire chain intact.
		var brace := guard+.58*windup-.46*blow
		_turn(sk,&"upper_arm.L",Vector3(-.24*brace+.12*recoil-.06*unwind,-.29*brace,.15*guard))
		_turn(sk,&"forearm.L",Vector3(-.36*brace-.14*recoil+.075*unwind,-.22*brace,-.06*blow))
		_turn(sk,&"hand.L",Vector3(.19*brace-.17*recoil+.09*unwind,.15*slip,.13*blow))
		for finger in [&"finger_point.L",&"finger_middle.L",&"finger_outer.L"]:
			_turn(sk,finger,Vector3(.24*blow-.09*guard+.12*recoil,0.,0.))
		_turn(sk,&"head",Vector3(.108*guard-.097*hit-.12*recoil+.045*unwind,-.124*slip,.12*hit))
		_turn(sk,&"jaw_lower",Vector3(.135*blow+.063*hit+.095*recoil,0.,0.))
		_turn(sk,&"brow.L",Vector3(0.,0.,.105*brace))
		_turn(sk,&"brow.R",Vector3(0.,0.,-.105*brace))
	else:
		# Draw both claws over the eye, ears back, then fling paws outward.
		var tuck := guard+.52*windup-.41*blow
		_turn(sk,&"head",Vector3(.114*guard-.086*hit-.15*recoil+.06*unwind,.061*slip,.084*hit))
		for side in [1.,-1.]:
			var suffix := ".L" if side>0 else ".R"
			_turn(sk,"upper_paw"+suffix,Vector3(-.49*tuck+.16*recoil-.075*unwind,-.23*side*tuck,.08*slip+.06*side*recoil))
			_turn(sk,"claw"+suffix,Vector3(-.21*tuck-.17*recoil+.08*unwind,.11*side*blow,.15*side*guard))
			_turn(sk,"ear"+suffix,Vector3(.19*guard-.14*blow+.13*recoil-.06*unwind,0.,-.12*side*slip))
			_turn(sk,"whisker"+suffix,Vector3(.108*hit+.08*recoil,0.,side*(.113*blow-.18*guard+.09*unwind)))

