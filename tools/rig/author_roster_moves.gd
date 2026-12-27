extends SceneTree
## Bake on the actual playable rigs, one at a time. Input rotations below
## are in model-space degrees relative to the native neutral stance.
## godot --headless --path . -s tools/rig/author_roster_moves.gd [-- carl]
var Moves
const OUT := "res://animations/moves/"
var turn := {}
var lift := 0.0
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	Moves = load("res://scripts/roster_moves.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args := OS.get_cmdline_user_args()
	var count := 0
	for spec in Characters.STARTERS:
		var id: String = spec.model
		if not Moves.EVADE.has(id) or (not args.is_empty() and id not in args):
			continue
		var pet = load("res://scripts/pet.gd").new()
		pet.setup(spec,"p1_")
		root.add_child(pet)
		pet.set_physics_process(false)
		pet.anim.play("idle")
		pet.anim.advance(0.)
		var sk: Skeleton3D = pet.rig.sk
		var lib := AnimationLibrary.new()
		if Moves.ATTACK.has(id):
			var atk: Array = Moves.ATTACK[id]
			lib.add_animation(atk[0],bake(sk,pet.anim,atk[0],atk[1],0.))
		if id == "casey":
			var stomp: Array = Moves.STOMP
			lib.add_animation(stomp[0],bake(sk,pet.anim,stomp[0],stomp[1],0.))
		var dodge: Array = Moves.EVADE[id]
		for s in [-1.,1.]:
			var key: String = dodge[0]+("_l" if s<0 else "_r")
			lib.add_animation(key,bake(sk,pet.anim,dodge[0],dodge[1],s))
		if not failed:
			var err := ResourceSaver.save(lib,OUT+id+".res",ResourceSaver.FLAG_COMPRESS)
			if err != OK:
				push_error(error_string(err))
				failed = true
			else:
				count += 1
				print("Baked ",id," ",lib.get_animation_list())
		pet.free()
	quit(1 if failed or count == 0 else 0)

func bake(sk: Skeleton3D, player: AnimationPlayer, id: String, seconds: float, side: float) -> Animation:
	var clip := Animation.new()
	clip.length = seconds
	var prefix := str(player.get_node(player.root_node).get_path_to(sk))+":"
	var n := maxi(14,ceili(seconds*36.))
	var neutral := {}
	var axes := {}
	var samples := {}
	var feet := {}
	var root_id := sk.find_bone("root")
	var start := sk.get_bone_pose_position(root_id)
	for i in sk.get_bone_count():
		var bone := str(sk.get_bone_name(i))
		var pose := sk.get_bone_global_pose(i)
		neutral[bone] = sk.get_bone_pose_rotation(i)
		axes[bone] = pose.basis.orthonormalized().inverse()
		if bone.begins_with("foot.") or "fetlock." in bone or "coffin." in bone or bone.ends_with("_hoof"):
			feet[i] = pose.origin.y
	var offsets := PackedVector3Array()
	for k in n+1:
		var t := float(k)/n
		turn.clear()
		lift = 0.0
		pose_at(id,t,side)
		for bone in turn:
			if not neutral.has(bone):
				push_error(id+" missing "+bone)
				failed = true
				continue
			var a: Basis = axes[bone]
			var q := (a*Basis.from_euler(turn[bone]*(PI/180.0))*a.inverse()).get_rotation_quaternion()
			var out: Quaternion = (neutral[bone]*q).normalized()
			if not samples.has(bone): samples[bone] = []
			samples[bone].append(out)
			sk.set_bone_pose_rotation(sk.find_bone(bone),out)
		var rise := -INF
		for i in feet:
			rise = maxf(rise,feet[i]-sk.get_bone_global_pose(i).origin.y)
		if id == "belly_skid":
			rise = maxf(rise,-.105)
		elif not is_finite(rise):
			rise = 0.
		offsets.append(start+Vector3.UP*(rise+lift))
	for bone in samples:
		var tr := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tr,NodePath(prefix+bone))
		assert(samples[bone].size()==n+1)
		for k in n+1:
			clip.rotation_track_insert_key(tr,seconds*k/n,samples[bone][k])
		sk.set_bone_pose_rotation(sk.find_bone(bone),neutral[bone])
	# Cheeks' megaphone shares weights with the face. Close the mouth
	# explicitly on a cut away from rally, even during a blend.
	if player.has_animation("chick_rally"):
		var quiet := player.get_animation("idle")
		for j in quiet.get_track_count():
			if quiet.track_get_type(j)==Animation.TYPE_BLEND_SHAPE:
				var face := clip.add_track(Animation.TYPE_BLEND_SHAPE)
				clip.track_set_path(face,quiet.track_get_path(j))
				clip.blend_shape_track_insert_key(face,0.,0.)
	var pos := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(pos,NodePath(prefix+"root"))
	for k in n+1:
		clip.position_track_insert_key(pos,seconds*k/n,offsets[k])
	# Hold unanimated support limbs in the rig's own neutral pose even
	# when interrupted in mid-run. Do not drive face or prop tracks.
	for bone in neutral:
		if samples.has(bone) or not bone.get_slice(".",0) in ["hips","spine","chest","neck","head","thigh","shin","foot","frontupper","frontlower","backupper","backlower","forearm","upperarm"]:
			continue
		var tr := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tr,NodePath(prefix+bone))
		clip.rotation_track_insert_key(tr,0.,neutral[bone])
	return clip

func arc(t: float, a: float, peak: float, end: float) -> float:
	return smoothstep(a,peak,t)*(1.-smoothstep(peak,end,t))

func rot(bone: String, x: float, y:=0.0, z:=0.0) -> void:
	turn[bone] = Vector3(x,y,z)

func pose_at(id: String,t: float,s: float) -> void:
	var w := arc(t,0.,.21,.43)
	var f := arc(t,.13,.45,.89)
	var r := arc(t,.50,.75,1.)
	var a := sin(PI*t)
	var cross := sin(TAU*t)
	var lead := ".R" if s>0 else ".L"
	var trail := ".L" if s>0 else ".R"
	match id:
		"lazy_skip":
			lift = .084*arc(t,.19,.5,.83)
			rot("chest",-7*f+6*r,4*s*a)
			rot("neck",11*w-18*f+7*r,-8*s*a)
			rot("head",9*r,4*s*a,-9*s*f)
			rot("tail",17*a)
			for b in ["FL","FR"]:
				rot(b+"_upper",-29*f+9*r)
				rot(b+"_lower",48*f-12*r)
				rot(b+"_hoof",-23*f)
			for b in ["BL","BR"]:
				rot(b+"_upper",13*f-14*w)
				rot(b+"_lower",-26*f+25*w)
		"double_buck":
			var kick := arc(t,.19,.39,.76)
			rot("neck",19*kick-12*w-8*r)
			rot("head",-8*kick+7*r, -11*w)
			rot("tail",-35*kick,23*cross)
			rot("carl_tail_mid",-18*f,21*r)
			for limb in [".L",".R"]:
				var hit := kick if limb==".L" else arc(t,.24,.49,.80)
				rot("backupper"+limb,77*hit-26*w)
				rot("backlower"+limb,-22*hit+37*w)
				rot("backhock"+limb,27*hit-14*r)
				rot("backfetlock"+limb,-17*hit)
				rot("frontupper"+limb,-5*w-6*r)
				rot("frontlower"+limb,10*w+12*r)
		"haunch_swerve":
			rot("neck",6*a,18*s*cross,-8*s*a)
			rot("head",-4*r,-9*s*a)
			rot("tail",-17*f,-26*s*cross)
			rot("carl_tail_mid",0,-31*s*r)
			rot("frontupper"+lead,-15*w,0,19*s*f)
			rot("frontlower"+lead,26*w)
			rot("frontupper"+trail,13*r,0,-9*s*a)
			rot("backupper"+lead,18*f,0,30*s*f)
			rot("backlower"+lead,-19*f)
			rot("backupper"+trail,-16*r,0,14*s*r)
		"rising_cross":
			var hit := arc(t,.13,.39,.75)
			rot("spine",10*w-4*hit,15*w-15*hit,-8*w+3*hit)
			rot("chest",3*hit,9*w-10*hit)
			rot("head",5*hit,12*hit-16*w)
			rot("upperarm.R",21*w-33*hit,-13*hit,12*w)
			rot("forearm.R",16*w-12*hit,6*hit)
			rot("front_hoof.R",17*hit,0,-15*hit)
			rot("upperarm.L",-10*a,-15*a)
			rot("forearm.L",-6*a)
			rot("jaw",14*hit)
		"rope_slip":
			rot("spine",19*a,15*s*a,-19*s*f+6*s*r)
			rot("chest",9*w,6*s*cross)
			rot("head",-16*a,-12*s*cross,10*s*f)
			rot("upperarm"+lead,-18*a,11*s*f)
			rot("upperarm"+trail,-11*r)
			rot("forearm"+lead,-17*a)
			rot("forearm"+trail,-27*f)
			rot("thigh"+lead,-17*f,0,20*s*f)
			rot("shin"+lead,24*f)
		"parting_hoof":
			rot("neck",-17*w+12*f,9*w-10*f)
			rot("head",8*w,8*f)
			rot("frontupper.R",14*w-59*f,0,16*cross)
			rot("frontlower.R",21*w-16*f+28*r)
			rot("frontfetlock.R",33*f)
			rot("tail",-21*r)
		"soft_retreat":
			rot("neck",-12*f+8*r,12*s*r,7*s*cross)
			rot("head",9*f,-8*s*r)
			rot("alf_ear.L",-12*f,0,-15*a)
			rot("alf_ear.R",-18*r,0,17*a)
			rot("frontupper"+lead,23*cross,0,12*s*w)
			rot("frontlower"+lead,18*w)
			rot("frontupper"+trail,-22*cross)
			rot("backupper"+trail,25*cross)
			rot("backupper"+lead,-20*cross)
			rot("alf_tail_tuft",16*cross,17*s*a)
		"saddle_cast":
			# Load the near shoulder and turn after the real swept bottle.
			rot("casey_lumbar",0,5*cross)
			rot("neck",-12*w+11*f,-18*w+16*r)
			rot("casey_upper_neck",5*r,-10*cross,-7*f)
			rot("head",-6*cross,6*r)
			rot("casey_mane",-13*f,14*r)
			rot("casey_hat",5*r,0,4*cross)
			rot("foreelbow.L",11*w)
			rot("tail",-15*a,-20*cross)
		"farrier_stomp":
			var lift_hoof := arc(t,.04,.36,.57)
			var impact := arc(t,.47,.60,.96)
			rot("casey_lumbar",-6*lift_hoof+5*impact)
			rot("neck",-16*lift_hoof+13*impact)
			rot("head",13*lift_hoof-7*impact)
			rot("casey_mane",-28*impact)
			rot("casey_hat",4*lift_hoof-7*r)
			rot("tail",-20*impact,18*cross)
			for limb in [".L",".R"]:
				rot("frontupper"+limb,-44*lift_hoof-7*impact)
				rot("foreelbow"+limb,53*lift_hoof+12*impact)
				rot("forefetlock"+limb,21*lift_hoof)
		"tipsy_weave":
			rot("neck",13*r-10*w,19*s*cross,-15*s*f)
			rot("casey_upper_neck",6*w,-14*s*f,9*s*r)
			rot("head",-13*r,6*s*cross)
			rot("casey_hat",6*f,0,-6*s*cross)
			rot("casey_mane_back",14*r,12*s*cross)
			rot("frontupper"+lead,-16*f,0,20*s*w)
			rot("foreelbow"+lead,26*f)
			rot("frontupper"+trail,12*r,0,13*s*f)
			rot("backupper"+trail,-21*r,0,-10*s*r)
			rot("tail",-15*f,-28*s*cross)
		"wing_clap":
			var clap := arc(t,.18,.42,.80)
			rot("chest",-6*w+9*clap-3*r)
			rot("upperarm.L",-12*clap,62*clap-18*w,-20*w)
			rot("upperarm.R",-12*clap,-62*clap+18*w,20*w)
			rot("forearm.L",4*r,30*clap)
			rot("forearm.R",4*r,-30*clap)
			rot("tail",-22*r)
		"wing_skip":
			lift = .12*arc(t,.12,.52,.87)
			rot("chest",5*r,8*s*cross,-8*s*f)
			rot("upperarm"+lead,0,11*s*a,43*s*w-25*s*r)
			rot("upperarm"+trail,0,-12*s*f,-31*s*f+12*s*r)
			rot("thigh"+lead,-31*f,0,24*s*f)
			rot("shin"+lead,39*f)
			rot("thigh"+trail,14*f)
			rot("toe_fan"+trail,-12*f)
		"belly_skid":
			var slide := smoothstep(.04,.29,t)*(1.-smoothstep(.73,1.,t))
			var beat := sin(TAU*3.*t)*slide
			rot("hips",77*slide)
			rot("head",-49*slide)
			rot("spine",-6*slide)
			rot("upperarm.L",-51*slide+13*beat,34*slide)
			rot("upperarm.R",-51*slide-13*beat,-34*slide)
			rot("forearm.L",-22*slide-9*beat)
			rot("forearm.R",-22*slide+9*beat)
			rot("thigh.L",13*slide+16*beat)
			rot("thigh.R",13*slide-16*beat)
			rot("foot.L",-29*slide)
			rot("foot.R",-29*slide)
			rot("walter_scarf_tail",25*slide,13*beat)
		"paddle_turn":
			rot("spine",18*a,23*s*cross,-14*s*f)
			rot("head",-12*a,-17*s*cross)
			rot("upperarm"+lead,42*cross,9*s*f,27*s*w)
			rot("forearm"+lead,-17*f,0,21*s*r)
			rot("upperarm"+trail,-41*cross,0,-19*s*f)
			rot("walter_flipper_tip"+trail,0,-22*s*r)
			rot("thigh"+lead,-21*w,0,18*s*f)
			rot("shin"+lead,26*w)
			rot("thigh"+trail,-19*r)
			rot("shin"+trail,27*r)
		"cane_sweep":
			var sweep := arc(t,.24,.52,.94)
			var swing := 23*arc(t,.04,.32,.51)-28*arc(t,.41,.66,.95)
			rot("chest",11*sweep,swing)
			rot("head",-7*sweep,-.64*swing)
			rot("upperarm.R",-38*sweep,swing,21*w)
			rot("forearm.R",-28*sweep,.43*swing)
			rot("hand_cane.R",12*r,.6*swing)
			rot("cane.prop",19*sweep,-.32*swing)
			rot("chime.hang",-13*r,0,18*cross)
			rot("ear.L",11*r)
		"cane_pivot":
			rot("spine",12*w,21*s*f,-8*s*r)
			rot("head",-6*w,-15*s*r)
			rot("upperarm.R",-12*w,-16*s*f,8*a)
			rot("hand_cane.R",13*w,8*s*f)
			rot("chime.hang",14*cross,0,16*s*r)
			rot("thigh"+lead,-16*f,0,16*s*r)
			rot("shin"+lead,23*f)
			rot("foot"+lead,-8*f)
		"web_spring":
			lift = .105*arc(t,.23,.48,.79)
			rot("spine",24*w-13*f+17*r)
			rot("head",-14*w+18*f,8*cross)
			rot("jaw",17*f)
			rot("upperarm.L",-68*f,13*f,-9*w)
			rot("forearm.L",-29*f)
			rot("gesture_finger.L",-19*f)
			rot("upperarm.R",-63*f,-14*f)
			rot("forearm.R",-20*f)
			for limb in [".L",".R"]:
				rot("thigh"+limb,-33*w+19*f-28*r)
				rot("shin"+limb,59*w+43*r)
				rot("webbed_toes"+limb,-24*f)
		"bank_hop":
			lift = .205*arc(t,.14,.48,.87)
			rot("spine",16*w,21*s*f,-23*s*f)
			rot("head",-11*w,-12*s*f)
			rot("thigh"+lead,-59*f,0,35*s*f)
			rot("shin"+lead,78*f)
			rot("thigh"+trail,-35*f,0,-18*s*f)
			rot("shin"+trail,59*f)
			rot("upperarm"+lead,-28*f,0,23*s*f)
			rot("upperarm"+trail,34*f)
			rot("webbed_toes"+lead,17*r)
		"sled_spin":
			var spin := smoothstep(0.,1.,t)
			rot("hips",0,360*spin)
			rot("spine",14*a,29*cross)
			rot("head",-10*f,24*cross)
			rot("forearm.L",-30*f,20*a)
			rot("upperarm.R",14*w,-31*a,37*a)
			rot("forearm.R",16*a,-16*f)
			rot("tail",-19*a,-37*f)
			rot("tail.mid",13*f,-27*r)
			rot("tail.tip",0,21*cross)
			rot("thigh.L",-20*f)
			rot("shin.L",37*f)
		"switchback":
			rot("spine",20*a,25*s*cross,-18*s*cross)
			rot("head",-13*a,13*s*cross)
			rot("ear.L",-23*w)
			rot("ear.R",-21*r)
			rot("tail",4*a,-34*s*cross)
			rot("tail.mid",0,-27*s*f)
			rot("thigh"+lead,-29*w,0,19*s*w)
			rot("shin"+lead,39*w)
			rot("thigh"+trail,-23*r,0,-13*s*r)
			rot("shin"+trail,34*r)
		"honey_slap":
			var cut := 37*arc(t,0.,.16,.33)-46*arc(t,.24,.46,.82)
			rot("spine",15*f,cut*.54)
			rot("head",-7*r,-cut*.35)
			rot("upperarm.R",-35*f,cut,16*w)
			rot("forearm.R",-13*f,.47*cut)
			rot("wrist.R",8*f,.46*cut)
			rot("paw_digits.R",-24*f)
			rot("chef_hat_crown",5*cross,0,7*cross)
			rot("tail",-11*r,-.60*cut)
		"cat_pounce":
			lift = .115*arc(t,.08,.43,.80)
			rot("spine",24*f,20*s*w,-13*s*a)
			rot("head",-17*f,-13*s*r)
			rot("upperarm"+lead,-46*f,0,28*s*f)
			rot("forearm"+lead,21*r)
			rot("upperarm"+trail,-23*r)
			rot("thigh"+trail,-38*f)
			rot("shin"+trail,57*f)
			rot("thigh"+lead,-22*a,0,27*s*f)
			rot("tail",13*a,-34*s*f)
			rot("tail.tip",0,17*s*r)
			rot("chef_hat_crown",7*r,0,-8*s*cross)
		_:
			push_error("Missing pose for "+id)
			failed = true
