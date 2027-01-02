extends SceneTree
## Original imports and gameplay clips in the same instance. Check the
## rendered skeleton at the authored cues, including interrupted moves.
const Driver:=preload("res://scripts/dev_tarot_test_actor.gd")
var passed:=0
var failed:=0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, reason:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(reason)

func sample(clock:AnimationPlayer, sk:Skeleton3D, key:StringName, t:float) -> Dictionary:
	clock.play(key,0.)
	clock.seek(t,true)
	sk.force_update_all_bone_transforms()
	var result:={}
	for j in sk.get_bone_count():
		result[String(sk.get_bone_name(j))]=sk.get_bone_global_pose(j)
	return result

func gesture(move:String, rest:Dictionary, hit:Dictionary) -> void:
	match move:
		"toxic_brew":
			check(hit["Hand.R"].origin.y>rest["Hand.R"].origin.y+.28,"throw from the brewing hand")
			check(hit["Hand.L"].origin.x>rest["Hand.L"].origin.x+.12,"free hand counterbalances")
		"caustic_fumigation":
			check(hit.Head.origin.z>rest.Head.origin.z+.20,"muzzle drives into cone")
			check(hit.Head.origin.y<rest.Head.origin.y-.10,"compress at the waist")
		"venomous_gaze":
			check(absf(hit.Head.origin.x-rest.Head.origin.x)<.03,"central stare")
			check(hit["Serpent2.LHead"].origin.distance_to(rest["Serpent2.LHead"].origin)>.09,"outer crown fans out")
		"toxic_serpent_strike":
			check(hit.Head.origin.z>rest.Head.origin.z+.30,"strike clears the coil")
			check(hit["Serpent2.LHead"].origin.z>rest["Serpent2.LHead"].origin.z+.32,"travelling bite")
		"six_wing_razor_surge":
			for side in [".L",".R"]:
				var hand:String="UpperHand"+side
				check(hit[hand].origin.distance_to(rest[hand].origin)>.20,"upper arm sweep")
				for pair in range(1,4):
					var tip:String="Wing%dTip"%pair+side
					check(hit[tip].origin.distance_to(rest[tip].origin)>.065,"wing sweep "+tip)
		"venom_stinger_dive":
			check(hit.Stinger.origin.z>rest.Stinger.origin.z+.28,"stinger leads the dive")
			check(hit.Stinger.origin.z>hit.Head.origin.z+.10,"stinger reaches past the muzzle")

func rig(card:int) -> void:
	var actor:=Driver.new()
	actor.set_physics_process(false)
	root.add_child(actor)
	actor.card_id=card
	actor.model=load(Driver.CATALOG.source_for(card).path).instantiate()
	actor.add_child(actor.model)
	actor.anim=actor._find_anim(actor.model)
	var clock:AnimationPlayer=actor.anim
	var sk:Skeleton3D=actor.model.find_children("*","Skeleton3D",true,false)[0]
	var original:={}
	for key in clock.get_animation_list():
		original[key]=[clock.get_animation(key),clock.get_animation(key).get_track_count()]
	actor._install_motion(card)
	for key in original:
		check(clock.get_animation(key)==original[key][0] and clock.get_animation(key).get_track_count()==original[key][1],"retain "+str(key))
	for row in Driver.BATTLE.ATTACKS[card]:
		var key:=actor._clip(row.motion)
		var native:=clock.get_animation(row.motion)
		var clip:=clock.get_animation(key)
		var cue:float=Driver.MOTION_CUES[row.id]
		check(key==StringName("Duel/"+row.motion) and clip!=native and clip.length==native.length,"combat take retains native timing")
		var first:=sample(clock,sk,key,0.)
		var hit:=sample(clock,sk,key,cue)
		gesture(row.id,first,hit)
		var clasp_error:=0.
		var foot_error:=0.
		var fastest:=0.
		var previous:=first
		for frame in range(1,ceili(clip.length*60.)+1):
			var pose:=sample(clock,sk,key,minf(frame/60.,clip.length))
			for j in pose:
				var now:Transform3D=pose[j]
				if not now.is_finite():check(false,"nonfinite "+j)
				fastest=maxf(fastest,now.basis.get_rotation_quaternion().angle_to(previous[j].basis.get_rotation_quaternion()))
			if card==1:
				for foot in ["Foot.L","Foot.R"]:
					foot_error=maxf(foot_error,pose[foot].origin.distance_to(first[foot].origin))
			elif card==2:
				var width:float=pose["Hand.L"].origin.distance_to(pose["Hand.R"].origin)
				clasp_error=maxf(clasp_error,absf(width-first["Hand.L"].origin.distance_to(first["Hand.R"].origin)))
				check(pose.CoiledBody.is_equal_approx(first.CoiledBody),"planted coil")
			previous=pose
		print(row.id," max step ",rad_to_deg(fastest)," clasp ",clasp_error," feet ",foot_error)
		check(fastest<deg_to_rad(29.),"bounded pose step "+row.id)
		check(clasp_error<.075 and foot_error<.004,"support and clasp "+row.id)
		# Interrupt every other take at its peak and jump straight to the
		# next commitment. No old position or bend should leak through.
		for old in clock.get_animation_library("Duel").get_animation_list():
			var prior:=StringName("Duel/"+str(old))
			sample(clock,sk,prior,clock.get_animation(prior).length*.42)
			var actual:=sample(clock,sk,key,cue)
			var clean:=true
			for j in actual:
				if not actual[j].is_equal_approx(hit[j]):clean=false
			check(clean,"no carry-over from "+str(old)+" into "+row.id)
	actor.free()

func run() -> void:
	for card in [1,2,3]:rig(card)
	print("TAROT ATTACK POSES ",passed,"/",passed+failed)
	quit(1 if failed else 0)
