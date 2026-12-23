extends SceneTree
const SKY:=preload("res://scripts/sky_life.gd")
class Witness extends Node3D:
	var players:Array=[]
	var folk=null
	func feel(_at:Vector3,_strength:float,_reach:float)->void:pass
	func all_pets()->Array:return []
class Seat extends Node3D:
	var controlled:=true
var checks:=0
var failed:=false

func _initialize()->void:run.call_deferred()
func check(ok:bool,detail:String)->void:
	if ok:
		checks+=1
		print("SCENIC_WALTER_PASS ",detail)
	else:
		failed=true
		push_error(detail)

func _rig(node:Node3D)->Skeleton3D:
	var rigs:=node.find_children("*","Skeleton3D",true,false)
	return rigs[0] if not rigs.is_empty() else null

func _motion(sk:Skeleton3D,bone:String,previous:Quaternion)->float:
	return previous.angle_to(sk.get_bone_pose_rotation(sk.find_bone(bone)))

func run()->void:
	var world:=Witness.new()
	root.add_child(world)
	var viewer:=Seat.new()
	world.add_child(viewer)
	viewer.add_to_group("pet")
	viewer.position=Vector3(0,1,0)
	world.players=[{"pet":viewer}]
	var sky:=SKY.new()
	world.add_child(sky)
	sky.build()
	sky.set_process(false)
	var distant:=sky.penguins.multimesh.instance_count
	check(sky.straggle(Vector3(23,.4,1),true),"existing sky dive created")
	await physics_frame
	var e:Dictionary=sky.straggler
	var n:Node3D=e.node
	n.position=Vector3(23,.4,0)
	e.tumble=0.
	sky._straggler(1./60.)
	var sk:=_rig(e.full)
	check(e.stage=="slide" and e.full.visible and not e.low.visible and not e.wing_cycle.active and sk.get_bone_count()==24,"actual 24-joint close penguin, original flight clip relinquishes slide")
	var tip:=sk.find_bone("walter_flipper_tip.L")
	var toe:=sk.find_bone("walter_web_toes.L")
	var head:=sk.find_bone("head")
	var before_tip:=sk.get_bone_pose_rotation(tip)
	var before_foot:=sk.get_bone_pose_rotation(sk.find_bone("foot.L"))
	var start:=n.position
	for frame in 25:sky._sliding(e,n,1./60.)
	check(n.position.distance_to(start)>1.0 and _motion(sk,"walter_flipper_tip.L",before_tip)>.02,"existing slide translates with independently moving weighted flipper tip")
	check(_motion(sk,"foot.L",before_foot)>.025,"slide independently moves actual foot")
	e.vel=Vector3(1,0,0)
	sky._sliding(e,n,1./60.)
	check(e.stage=="dazed","original slow-slide transitions to dizzy recovery")
	var head_start:=sk.get_bone_pose_rotation(head)
	var delta_head:=0.
	for frame in 40:
		sky._sliding(e,n,1./60.)
		delta_head=maxf(delta_head,_motion(sk,"head",head_start))
	check(delta_head>.04,"dazed head is independently shaking, not frozen")
	for frame in 65:sky._sliding(e,n,1./60.)
	check(e.stage=="up" and e.wing_cycle.active and e.wing_cycle.current_animation=="flap","original flap resumes on takeoff")
	check(sky.penguins.multimesh.instance_count==distant,"far MultiMesh slots unchanged")

	var tarn=load("res://scripts/tarn_shore_life.gd").new()
	world.add_child(tarn)
	tarn.set_process(false)
	tarn.shelf=Vector3(0,.35,0)
	tarn.entry=Vector3(1,0,0)
	tarn.into=Vector3.RIGHT
	for i in 21:tarn.flats.append(lerpf(.35,-.22,i/20.))
	tarn._make()
	tarn._process(.26)
	check(tarn.active and tarn.visible and tarn.mode=="shore","actual Tarn role wakes only near player")
	var ts:=_rig(tarn.bird)
	check(ts.get_bone_count()==24 and tarn.find_children("*","CollisionObject3D",true,false).is_empty(),"native detailed weighted rig, still nonblocking")
	tarn.time=5.1
	var prior_foot:=ts.get_bone_pose_rotation(ts.find_bone("foot.L"))
	var gait_span:=0.
	for frame in 40:
		tarn._process(1./60.)
		gait_span=maxf(gait_span,_motion(ts,"foot.L",prior_foot))
	check(tarn.mode=="waddle" and gait_span>.04,"actual shore walk cycles articulated foot")
	tarn.time=8.2
	var initial:Vector3=tarn.bird.position
	var prior_tip:=ts.get_bone_pose_rotation(ts.find_bone("walter_flipper_tip.L"))
	var prior_web:=ts.get_bone_pose_rotation(ts.find_bone("walter_web_toes.L"))
	var swim_tip:=0.
	var swim_web:=0.
	for frame in 48:
		tarn._process(1./60.)
		swim_tip=maxf(swim_tip,_motion(ts,"walter_flipper_tip.L",prior_tip))
		swim_web=maxf(swim_web,_motion(ts,"walter_web_toes.L",prior_web))
	check(tarn.mode=="paddle" and tarn.ring.visible and tarn.bird.position.distance_to(initial)>.15,"original pool path and wake intact")
	check(swim_tip>.05 and swim_web>.05,"actual swim flexes weighted distal flipper and web toes")
	tarn.time=20.2
	for frame in 45:tarn._process(1./60.)
	check(tarn.mode=="shore" and not tarn.ring.visible and tarn.shelf.distance_to(tarn.bird.position)<.05,"original return to same dry shelf")
	viewer.position=Vector3(100,1,0)
	tarn._process(.3)
	var stopped:float=tarn.time
	var stopped_head:=ts.get_bone_pose_rotation(ts.find_bone("head"))
	print("TARN SLEEP FIRST ",tarn.active," ",tarn.visible," ",stopped," player ",viewer.global_position)
	tarn._process(.3)
	print("TARN SLEEP SECOND ",tarn.active," ",tarn.visible," ",tarn.time," pose ",_motion(ts,"head",stopped_head))
	check(not tarn.active and not tarn.visible and tarn.time==stopped and _motion(ts,"head",stopped_head)<.003,"far mobile sleeper freezes clock and bone updates")
	print("WALTER_SCENIC_ROLES_QA ", "FAIL" if failed else "PASS", " ",checks," gait ",gait_span," swim ",swim_tip," / ",swim_web)
	world.queue_free()
	await process_frame
	quit(1 if failed else 0)
