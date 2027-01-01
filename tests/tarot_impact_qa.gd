extends SceneTree
## Exercise the real post-animation poses on the three separate imports.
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

func _capture(sk:Skeleton3D, ids:Array) -> void:
	for id in ids:poses[id]=sk.get_bone_global_pose(id)

func sample(actor:Node, sk:Skeleton3D, key:StringName, t:float, hit:float, ids:Array) -> float:
	var anim:AnimationPlayer=actor.anim
	anim.play(key)
	anim.seek(t,true)
	anim.pause()
	actor.hit_time=hit
	sk.force_update_all_bone_transforms()
	var source:Dictionary={}
	for id in ids:source[id]=sk.get_bone_global_pose(id)
	poses.clear()
	await process_frame
	if not poses.has(ids[0]):
		check(false,"missing native modifier update")
		return 0.
	for id in ids:
		if id!=ids[0]:check(poses[id].is_equal_approx(source[id]),"strike and support preserved")
		check(sk.get_bone_global_pose(id).is_equal_approx(source[id]),"source restored")
	var rest:Quaternion=source[ids[0]].basis.get_rotation_quaternion()
	return rest.angle_to(poses[ids[0]].basis.get_rotation_quaternion())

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
	var layer=sk.get_node("TarotImpact")
	check(layer.markers.size()==2 and sk.get_children().filter(func(child):return child.get_script()==layer.get_script()).size()==1,"one layer, two native strikes")
	var ids:=[]
	var keys:=[[],["SporePack","Foot.L","Hand.R","Head"],["CrownCurl.L","CoiledBody","Serpent2.LHead","Head"],["AntennaMid.L","Stinger","Wing2Tip.R","UpperHand.R"]]
	for bone in keys[card]:ids.append(sk.find_bone(bone))
	check(-1 not in ids,"actual fitted parts")
	sk.skeleton_updated.connect(_capture.bind(sk,ids))
	await process_frame
	var signatures:Array[Vector3]=[]
	for key in layer.markers:
		var t:float=layer.markers[key]
		var a:=await sample(actor,sk,key,t*.32,0.,ids)
		var b:=await sample(actor,sk,key,t*.46,0.,ids)
		var c:=await sample(actor,sk,key,t*.60,0.,ids)
		var pose:=Vector3(a,b,c)
		signatures.append(pose)
		check(pose.length()>.095 and maxf(a,maxf(b,c))<.45,"readable, bounded warning")
		check(absf(b-await sample(actor,sk,key,t*.46,0.,ids))<.002,"warning can be rewound")
		actor.defeated=true
		check(await sample(actor,sk,key,t*.46,0.,ids)<.002,"death interrupts warning")
		actor.defeated=false
		var lead:=await sample(actor,sk,key,t-.1,0.,ids)
		var counter:=await sample(actor,sk,key,t-.1,.19,ids)
		var snap:=await sample(actor,sk,key,t+.11,0.,ids)
		var end:=await sample(actor,sk,key,actor.anim.current_animation_length,0.,ids)
		var again:=await sample(actor,sk,key,t+.11,0.,ids)
		check(lead<.002 and end<.002,"clean anticipation and release")
		check(counter>.05 and counter<.45,"bounded response to a hit during windup")
		check(snap>.035 and snap<.45 and absf(snap-again)<.002,"follow-through and deterministic seek")
		actor.defeated=true
		check(await sample(actor,sk,key,t+.11,.19,ids)<.002,"let the ragdoll take over")
		actor.defeated=false
		print(key," incoming ",rad_to_deg(counter)," / outgoing ",rad_to_deg(snap)," degrees")
	check(signatures[0].distance_to(signatures[1])>.045,"distinct gesture for each attack")
	if card==1:
		check(await sample(actor,sk,&"Duel/Brace",.6,.19,ids)>.05,"guard catches the blow")
	actor.free()

func run() -> void:
	for card in [1,2,3]:await rig(card)
	var actor:=Replica.new()
	check(actor.setup_replica(),"replica rig")
	root.add_child(actor)
	var row:=[8,1,Vector3.ZERO,0.,"Duel/Brace",.65,1.,true,Vector3.ONE,70.,-1,0.,.65,Vector3.BACK,false,[],"BLOCKED",.19]
	check(actor.apply_row(row,11) and is_equal_approx(actor.hit_time,.19),"remote impact from actual visual row")
	actor._process(.24)
	check(actor.hit_time==0. and not actor.hit_popup.visible and not actor.apply_row(row,10),"no lingering flash or stale replay")
	actor.free()
	print("TAROT IMPACT ",passed,"/",passed+failed)
	quit(1 if failed else 0)
