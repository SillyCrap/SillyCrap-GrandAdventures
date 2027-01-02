extends SkeletonModifier3D
## Acting on ordinary Gomez and Belton. Read the actual clip clock so hit
## holds, playback speed and interrupted actions stay with the controller.
var actor: CharacterBody3D
var player: AnimationPlayer
var dog: bool
var npc: bool
var body: MeshInstance3D
var joints := {}
var rest: Array[Transform3D] = []
var warmth := 0.
var clock := 0.


static func attach(sk: Skeleton3D, owner_actor: CharacterBody3D, key: String) -> void:
	if sk.has_node("TravellerMotion") or not is_instance_valid(owner_actor.anim):return
	var mat := sk.get_node_or_null("CastMaterials")
	if not mat or mat.key!=key or not mat.body or mat.body.find_blend_shape_by_name("Brow")!=2:return
	var ctl = load("res://scripts/visual/traveller_motion.gd").new()
	ctl.name = "TravellerMotion"
	ctl.actor = owner_actor
	ctl.player = owner_actor.anim
	ctl.body = mat.body
	ctl.dog = key=="gomez"
	ctl.npc = "role" in owner_actor
	for i in sk.get_bone_count():
		ctl.joints[sk.get_bone_name(i)] = i
		ctl.rest.append(sk.get_bone_global_rest(i))
	sk.add_child(ctl)


static func beat(t:float, start:float, peak:float, end:float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))


func _turn(sk:Skeleton3D, joint:StringName, angles:Vector3) -> void:
	var i:int = joints[joint]
	var axes := rest[i].basis.orthonormalized()
	var delta := axes.transposed()*Basis.from_euler(angles)*axes
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*delta.get_rotation_quaternion()).normalized())


# Set a segment direction relative to the moving rib cage, preserving its
# length. In particular the left cuff cannot fold backwards through the belt.
func _aim(sk:Skeleton3D, joint:StringName, end:StringName, direction:Vector3, amount:float) -> void:
	var i:int = joints[joint]
	var chest:int = joints[&"chest"]
	var from := (rest[joints[end]].origin-rest[i].origin).normalized()
	var align := Basis(Quaternion(from,direction.normalized()))
	var facing := sk.get_bone_global_pose(chest).basis*rest[chest].basis.inverse()
	var target := facing*align*rest[i].basis
	var local := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.inverse()*target
	var rot := sk.get_bone_pose_rotation(i).slerp(local.orthonormalized().get_rotation_quaternion(),amount)
	sk.set_bone_pose_rotation(i,rot.normalized())


func _reach(sk:Skeleton3D, joint:StringName, by:Vector3) -> void:
	var i:int = joints[joint]
	var local := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.inverse()
	sk.set_bone_pose_position(i,sk.get_bone_pose_position(i)+local*by)


func _wolf(sk:Skeleton3D, clip:String, t:float, dt:float) -> float:
	var home:bool = npc and actor.state=="sit" and clip=="idle" and actor.velocity.length_squared()<.03
	warmth = move_toward(warmth,1. if home else 0.,dt*(3.8 if home else 6.))
	var worry := 0.
	var flick := 0.
	var lean := 0.
	if clip=="idle":
		# Two little shivers, hold the paws to the fire, sniff and thaw.
		var phase := fposmod(clock/3.8,1.)
		var cold := beat(phase,.01,.092,.209)+.72*beat(phase,.21,.258,.39)
		var shake := sin(phase*TAU*19.)*cold
		var reach := smoothstep(.32,.48,phase)*(1.-smoothstep(.77,.96,phase))*warmth
		var rub := sin(phase*TAU*8.)*warmth*(1.-reach)
		worry = .18+.73*cold+.22*reach
		flick = .27*shake-.31*cold+.14*beat(phase,.76,.83,.94)
		_turn(sk,&"chest",Vector3(.085*reach+.054*cold,.043*shake,.054*shake))
		_turn(sk,&"head",Vector3(.105*cold-.136*reach,.07*rub,-.118*shake-.092*reach))
		if warmth>0.:
			_aim(sk,&"forearm.L",&"wrist.L",Vector3(.143-.070*reach,-.065+.026*rub,.176+.052*reach),warmth)
			_aim(sk,&"forearm.R",&"wrist.R",Vector3(-.05+.095*reach,-.086-.029*rub,.155+.05*reach),warmth)
			_aim(sk,&"wrist.L",&"paw_digits.L",Vector3(.065-.045*reach,.036-.07*reach,.061),warmth)
			_aim(sk,&"wrist.R",&"paw_digits.R",Vector3(-.046+.052*reach,.033-.093*reach,.096),warmth)
			_turn(sk,&"paw_digits.L",Vector3(.19*rub,0.,-.21*reach))
			_turn(sk,&"paw_digits.R",Vector3(-.19*rub,0.,.23*reach))
	elif clip in ["sky/coat_glide","air"] and not npc and actor.air_move and actor.air_move.spread()>0.:
		var sail: float = actor.air_move.spread()
		var bank: float = actor.air_move.bank
		var flutter := sin(actor.air_move.age*13.)
		# The coat is held between the paws. Open from the shoulders,
		# straighten the elbows and let the hind legs stream back.
		_turn(sk,&"chest",Vector3(.34,-.09*bank,-.25*bank)*sail)
		_turn(sk,&"head",Vector3(-.44,.17*bank,.12*bank)*sail)
		for side in [-1.,1.]:
			var suffix := ".L" if side<0. else ".R"
			_aim(sk,"upperarm"+suffix,"forearm"+suffix,Vector3(side,.35,-.28),sail)
			_aim(sk,"forearm"+suffix,"wrist"+suffix,Vector3(side,.10+.05*side*flutter,.14),sail)
			_aim(sk,"wrist"+suffix,"paw_digits"+suffix,Vector3(side,-.08,.37),sail)
			_aim(sk,"thigh"+suffix,"shin"+suffix,Vector3(.23*side,-.98,-.37+.1*side),sail)
			_aim(sk,"shin"+suffix,"foot"+suffix,Vector3(.11*side,-.61,-.94),sail)
		flick = sail*(-.37+.11*flutter)
		worry = .65*sail
		lean = bank*sail
	elif clip in ["walk","run"]:
		var fast := 1. if clip=="run" else .44
		var step := sin(t*TAU)
		flick = fast*(.24*sin(t*TAU*2.-.92)-.22)
		lean = fast*step
		_turn(sk,&"head",Vector3(fast*.064*sin(t*TAU*2.-.46),-.074*lean,-.082*lean))
		_turn(sk,&"wrist.R",Vector3(-.22*lean,.085*lean,.11*lean))
		_turn(sk,&"wrist.L",Vector3(.18*lean,.063*lean,.12*lean))
	elif clip=="moves/sled_spin" or clip.begins_with("moves/switchback_"):
		var spin := clip=="moves/sled_spin"
		var side := -1. if clip.ends_with("_l") else 1.
		var tuck := beat(t,0.,.149,.33)
		var burst := smoothstep(.163,.32,t)*(1.-smoothstep(.617,.795,t))
		var rebound := beat(t,.68,.824,1.)
		lean = side*(burst-.49*rebound)
		worry = .97*tuck+.49*burst+.88*rebound
		flick = .42*tuck-.47*burst+.32*rebound
		_turn(sk,&"chest",Vector3(.13*tuck-.044*burst,.084*lean,.09*lean))
		_turn(sk,&"head",Vector3(.14*tuck-.113*burst,.29*side*(tuck-rebound),-.24*lean))
		if spin:
			_aim(sk,&"forearm.L",&"wrist.L",Vector3(-.056,-.029,.22),burst*.78)
			_aim(sk,&"forearm.R",&"wrist.R",Vector3(.111,-.034,.175),burst*.84)
			_turn(sk,&"paw_digits.R",Vector3(.29*burst,0.,0.))
	elif clip in ["act","fidget"]:
		worry = beat(t,0.,.24,.61)
		flick = -.36*worry+.24*beat(t,.38,.51,.70)
		_turn(sk,&"head",Vector3(.05*worry,.12*worry,-.136*worry))
	_turn(sk,&"ear.L",Vector3(flick,0.,-.45*flick))
	_turn(sk,&"ear.R",Vector3(.75*flick,0.,.73*flick))
	_turn(sk,&"tail.mid",Vector3(.14*flick,-.17*lean,.061*flick))
	_turn(sk,&"tail.tip",Vector3(.19*flick,-.23*lean,.09*lean))
	return worry


func _bull(sk:Skeleton3D, clip:String, t:float) -> float:
	var grit := 0.
	var cock := 0.
	var recoil := 0.
	if clip=="moves/rising_cross" or clip=="act":
		# Right hoof leads. Keep the off hoof up. His rescue already
		# connects immediately, so it skips the playable move's windup.
		var cross := clip=="moves/rising_cross"
		var coil := beat(t,0.,.16,.31) if cross else 0.
		var hit := smoothstep(.20,.33,t)*(1.-smoothstep(.51,.693,t)) if cross else beat(t,0.,.135,.444)
		recoil = beat(t,.55,.713,.94) if cross else beat(t,.27,.45,.72)
		grit = .79*coil+hit+.38*recoil
		cock = coil*.12-hit*.15+recoil*.06
		_turn(sk,&"chest",Vector3(.085*coil+.053*hit,.088*coil-.094*hit,.071*hit))
		_turn(sk,&"head",Vector3(-.038*coil+.074*hit,.225*hit-.115*coil,-.136*hit))
		var guard := smoothstep(0.,.082,t)*(1.-smoothstep(.744,.977,t))
		# The nose projects far in front of the shoulder. Lead with the
		# outside elbow and let the cuff clear the muzzle before it rises.
		var arc := smoothstep(.18,.30,t)*(1.-smoothstep(.57,.73,t)) if cross else beat(t,0.,.157,.51)
		var thrust := Vector3(.102,-.077,.158) if cross else Vector3(.071,-.077,.219)
		_reach(sk,&"upperarm.R",thrust*.38*arc)
		_reach(sk,&"forearm.R",thrust*.38*arc)
		_reach(sk,&"front_hoof.R",thrust*.24*arc)
		_aim(sk,&"forearm.L",&"front_hoof.L",Vector3(.112,-.030+.028*hit,.262),guard)
		_aim(sk,&"forearm.R",&"front_hoof.R",Vector3(.089+.052*hit,-.124*coil+.072*hit-.09*recoil-.038,.202),guard)
		_turn(sk,&"front_hoof.R",Vector3(-.51*hit+.18*recoil,0.,.10*hit))
	elif clip=="fidget":
		# A pair of quick shoulder feints, then the gruff look over the
		# other cuff. Replace the old elbow flip through his own chest.
		var left := beat(t,.077,.192,.320)
		var right := beat(t,.235,.353,.54)
		var look := beat(t,.42,.663,.938)
		var guard := smoothstep(0.,.092,t)*(1.-smoothstep(.939,1.,t))
		grit = left+right+.5*look
		cock = .157*(left-right)-.086*look
		_turn(sk,&"chest",Vector3(.075*grit,cock,.053*(right-left)))
		_turn(sk,&"head",Vector3(.095*grit,-cock+.37*look,-.17*look))
		_aim(sk,&"upperarm.L",&"forearm.L",Vector3(-.025,-.067+.055*left,.096),guard)
		_aim(sk,&"upperarm.R",&"forearm.R",Vector3(.062,-.061+.031*right,.091),guard)
		_aim(sk,&"forearm.L",&"front_hoof.L",Vector3(.094-.077*left,-.022+.066*left,.229),guard)
		_aim(sk,&"forearm.R",&"front_hoof.R",Vector3(.098,-.031+.079*right,.20),guard)
	elif clip.begins_with("moves/rope_slip_"):
		var side := -1. if clip.ends_with("_l") else 1.
		var duck := beat(t,.03,.39,.79)
		recoil = beat(t,.54,.736,.967)
		cock = side*(.24*duck-.127*recoil)
		grit = duck
		_turn(sk,&"head",Vector3(.128*duck,-cock,-.68*cock))
		_turn(sk,&"forearm.R",Vector3(-.32*duck,0.,-.11*cock))
		_turn(sk,&"forearm.L",Vector3(-.30*duck,0.,.12*cock))
	elif clip in ["idle","walk","run"]:
		var drive := .24 if clip=="idle" else .57 if clip=="walk" else 1.
		var weight := sin(t*TAU)
		var bounce := sin(t*TAU*2.-.55)
		cock = weight*.111*drive
		grit = (.28+.21*bounce)*drive
		_turn(sk,&"head",Vector3(-.065*drive*bounce,-cock,.65*cock))
		_turn(sk,&"forearm.L",Vector3(-.126-.122*drive*weight,0.,0.))
		_turn(sk,&"forearm.R",Vector3(-.136+.16*drive*weight,0.,0.))
	_turn(sk,&"ear.L",Vector3(.28*grit,0.,.24*grit+cock-.224*recoil))
	_turn(sk,&"ear.R",Vector3(.31*grit,0.,-.21*grit+cock+.26*recoil))
	return grit


func _process_modification_with_delta(dt:float) -> void:
	if dt<=0. or not is_instance_valid(actor) or not is_instance_valid(player) or not is_instance_valid(body):return
	var pause := dt>.12 or not actor.is_visible_in_tree() or not player.is_playing()
	if npc:
		pause = pause or actor.state in ["down","flung","sleep"]
	else:
		pause = pause or actor.fainted or actor.death_active or (actor.rig!=null and actor.rig.ragdolling)
	if pause:
		body.set_blend_shape_value(2,0.)
		warmth = 0.
		return
	clock = fposmod(clock+dt,3.8)
	var clip := String(player.current_animation)
	var t := clampf(player.current_animation_position/maxf(.001,player.current_animation_length),0.,1.)
	var brow := _wolf(get_skeleton(),clip,t,dt) if dog else _bull(get_skeleton(),clip,t)
	body.set_blend_shape_value(2,clampf(brow,0.,1.))
