extends SceneTree
## Measure the result of the actual modifier stack before Godot restores
## the native pose. No game world, inventory or source edits required.
const Actor:=preload("res://scripts/dev_tarot_test_actor.gd")
const Replica:=preload("res://scripts/tarot_mansion_replica.gd")
var passed:=0
var failed:=0
var poses:Dictionary={}

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, reason:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(reason)

func _capture(sk:Skeleton3D) -> void:
	for i in sk.get_bone_count():
		poses[String(sk.get_bone_name(i))]=sk.get_bone_global_pose(i)

func sample(actor:Node, sk:Skeleton3D, at:float) -> Dictionary:
	var clock:AnimationPlayer=actor.anim
	clock.seek(at,true)
	clock.pause()
	sk.force_update_all_bone_transforms()
	poses.clear()
	await process_frame
	assert(poses.has("Root"))
	return poses.duplicate()

func pivot(actor:Node, sk:Skeleton3D, card:int, direction:float, fps:int) -> void:
	var config:Dictionary=Actor.BATTLE.ATTACKS[card][0]
	var attack:={"attack":config.id,"motion":config.motion,"windup":.72,"recovery":.75}
	actor.model.rotation.y=0.
	actor._begin_motion(attack)
	actor._face_bearing(direction)
	var clock:AnimationPlayer=actor.anim
	var rate:=clock.speed_scale
	var root_id:=sk.find_bone("Root")
	var largest:=0.
	var last:=0.
	var min_clearance:=INF
	var max_lift:=0.
	var chain_error:=0.
	var gesture:=0.
	var part:String=["","TailBase","Serpent3.R","Thorax"][card]
	var alignment:=0.
	for frame in ceili(.72*fps)+1:
		var seconds:=minf(.72,float(frame)/fps)
		var p:=await sample(actor,sk,seconds*rate)
		var source:=sk.get_bone_global_pose(root_id)
		var visual:Basis=actor.model.basis*p.Root.basis*source.basis.inverse()
		var heading:=visual.get_euler().y
		var change:=angle_difference(last,heading)
		largest=maxf(largest,absf(change))
		check(change*direction>=-.0001,"shortest arc stays on course")
		last=heading
		if frame==0:
			check(absf(heading)<.001,"no visible snap at commitment")
			check((actor.model.basis*p.Root.origin).distance_to(source.origin)<.001,"off-centre root has no jump")
		if seconds>.46:alignment=maxf(alignment,absf(angle_difference(heading,direction)))
		var control:=sk.find_bone(part)
		var local:Transform3D=p[String(sk.get_bone_name(sk.get_bone_parent(control)))].affine_inverse()*p[part]
		gesture=maxf(gesture,local.basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(control)))
		if card==1:
			max_lift=maxf(max_lift,p.Root.origin.y-source.origin.y)
			min_clearance=minf(min_clearance,minf(p["Foot.L"].origin.y,p["Foot.R"].origin.y))
		for j in sk.get_bone_count():
			var parent:=sk.get_bone_parent(j)
			if parent<0:continue
			var a:Vector3=p[String(sk.get_bone_name(j))].origin
			var b:Vector3=p[String(sk.get_bone_name(parent))].origin
			chain_error=maxf(chain_error,absf(a.distance_to(b)-sk.get_bone_pose_position(j).length()))
		check(sk.get_bone_global_pose(root_id).is_equal_approx(source),"native root restored after draw")
	check(largest<deg_to_rad(32.)*30./fps,"bounded angular speed")
	check(alignment<.001 and actor.stance.phase==1.,"original heading before earliest cue")
	check(chain_error<.0001,"preserve joint lengths across the turn")
	check(gesture>.10,"distinct counterbalance")
	if card==1:check(min_clearance>.09 and max_lift>.085,"both paws clear the turn")
	print("Card ",card," @ ",fps," max step ",rad_to_deg(largest)," degrees, gesture ",gesture,", limb error ",chain_error)

func guard() -> void:
	var guest:=Replica.new()
	check(guest.setup_replica(),"native replica")
	root.add_child(guest)
	var sk:Skeleton3D=guest.model.find_children("*","Skeleton3D",true,false)[0]
	sk.skeleton_updated.connect(_capture.bind(sk))
	var row:=[8,1,Vector3.ZERO,0.,"Duel/Brace",.63,1.,false,Vector3.ONE,70.,-1,0.,.63,Vector3.BACK,false,[],"",0.]
	check(guest.apply_row(row,1),"hold guard")
	var idle:=await sample(guest,sk,.63)
	row[16]="BLOCKED"
	row[17]=.215
	check(guest.apply_row(row,2),"contact")
	guest.set_process(false)
	var hit:=await sample(guest,sk,.63)
	var glow:=guest.guard_mat.emission_energy_multiplier
	for side in [".L",".R"]:
		var hand:String="Hand"+side
		check(hit[hand].origin.z<idle[hand].origin.z-.025,"caught strike compresses "+hand)
		check(hit["Foot"+side].is_equal_approx(idle["Foot"+side]),"brace planted")
	row[16]="−10"
	check(guest.apply_row(row,3) and not guest.apply_row(row,2),"flank hit and reject stale block")
	var flank:=await sample(guest,sk,.63)
	check(flank["Hand.L"].is_equal_approx(idle["Hand.L"]) and glow>guest.guard_mat.emission_energy_multiplier+.8,"flank never deflects")
	row[16]=""
	row[17]=0.
	row[3]=2.65
	row[4]="Toxic_Brew_Preview"
	row[5]=.11
	row[6]=.5
	row[12]=-1.
	check(guest.apply_row(row,4),"join ongoing turn")
	var mid:=await sample(guest,sk,.11)
	var visible:Basis=guest.model.basis*mid.Root.basis
	check(visible.get_euler().y>.9 and visible.get_euler().y<2.2,"sparse row samples the ongoing turn")
	var end:=await sample(guest,sk,.4)
	check(end.Root.is_equal_approx(sk.get_bone_global_pose(sk.find_bone("Root"))),"settled before resolve")
	guest.free()

func rig(card:int) -> void:
	var actor:=Actor.new()
	actor.set_physics_process(false)
	root.add_child(actor)
	actor.card_id=card
	actor.model=load(Actor.CATALOG.source_for(card).path).instantiate()
	actor.add_child(actor.model)
	actor.anim=actor._find_anim(actor.model)
	var sk:Skeleton3D=actor.model.find_children("*","Skeleton3D",true,false)[0]
	actor._install_motion(card)
	actor._install_motion(card)
	check(sk.get_children().filter(func(c):return c.get_script()==Actor.STANCE).size()==1,"one transition layer")
	sk.skeleton_updated.connect(_capture.bind(sk))
	await process_frame
	if card==1:
		actor._play("Duel/Emerge")
		var opening:=await sample(actor,sk,.4)
		var release:=await sample(actor,sk,.80)
		check(release.Head.origin.y>opening.Head.origin.y+.12,"uncoil from the rift")
		for side in [".L",".R"]:
			check(release["Foot"+side].origin.distance_to(opening["Foot"+side].origin)<.004,"emergence plants both legs")
	if card==3:
		var native:Animation=actor.anim.get_animation("Flight_Advance_Preview")
		var advance:Animation=actor.anim.get_animation("Duel/Advance")
		check(native!=advance and native.loop_mode==Animation.LOOP_NONE and advance.loop_mode==Animation.LOOP_LINEAR,"private continuous flight")
		actor._play("Duel/Advance")
		var level:=await sample(actor,sk,.24)
		for k in 20:actor.stance.steer(.9,1./60.)
		var lean:=await sample(actor,sk,.24)
		check(lean["Wing2Tip.L"].origin.y<level["Wing2Tip.L"].origin.y-.015,"inside wing dips")
		check(lean["Wing2Tip.R"].origin.y>level["Wing2Tip.R"].origin.y+.015,"outside wing lifts")
		check(lean.Stinger.origin.distance_to(level.Stinger.origin)>.06,"abdomen trails")
		for k in 70:actor.stance.steer(0.,1./60.)
	for fps in [30,60,120]:
		await pivot(actor,sk,card,deg_to_rad(175. if fps!=60 else -175.),fps)
	actor.free()

func run() -> void:
	for card in [1,2,3]:await rig(card)
	await guard()
	print("TAROT STANCE ",passed,"/",passed+failed)
	quit(1 if failed else 0)
