extends SceneTree
## Native source-rest fixture: no imported mesh, gameplay or network needed.
## Reconstruct the real glTF joint hierarchy/rest transforms, then exercise
## the production modifier and phase effect at multiple fixed update rates.
const PERFORMANCE=preload("res://scripts/visual/combat_performance.gd")
const FX=preload("res://scripts/dimension_anime_fx.gd")
const PATHS=["res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf","res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf"]
class Driver extends CharacterBody3D:
	var dimensional_fx:Node3D
	var burrow_left:=0.

var total:=0
var failed:=0
func check(ok:bool,label:String)->void:
	total+=1
	if not ok:failed+=1;printerr("FAIL ",label)
	else:print("PASS ",label)

func _initialize()->void:
	call_deferred("go")

func make_rig(path:String,actor:Node3D)->Skeleton3D:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	var nodes:Array=data.nodes
	var joint_ids:Array=data.skins[0].joints
	var sk:=Skeleton3D.new()
	actor.add_child(sk)
	var parents:Dictionary={}
	for i in nodes.size():
		for child in nodes[i].get("children",[]):parents[int(child)]=i
	for index in joint_ids:sk.add_bone(nodes[int(index)].name)
	for i in joint_ids.size():
		var index:=int(joint_ids[i]);var node:Dictionary=nodes[index]
		var parent:=joint_ids.find(parents.get(index,-1))
		if parent>=0:sk.set_bone_parent(i,parent)
		var p:Array=node.get("translation",[0.,0.,0.])
		var q:Array=node.get("rotation",[0.,0.,0.,1.])
		var sc:Array=node.get("scale",[1.,1.,1.])
		sk.set_bone_rest(i,Transform3D(Basis(Quaternion(q[0],q[1],q[2],q[3])).scaled(Vector3(sc[0],sc[1],sc[2])),Vector3(p[0],p[1],p[2])))
	sk.reset_bone_poses()
	sk.force_update_all_bone_transforms()
	return sk

func pose(sk:Skeleton3D,mod:SkeletonModifier3D,fx:Node3D,t:float,dt:float)->void:
	fx.phase_time=t
	sk.reset_bone_poses()
	sk.force_update_all_bone_transforms()
	mod._process_modification_with_delta(dt)
	sk.force_update_all_bone_transforms()

func trial(index:int,fps:int)->void:
	var actor:=Driver.new();root.add_child(actor)
	var model:=Node3D.new();actor.add_child(model)
	var sk:=make_rig(PATHS[index],model)
	var ap:=AnimationPlayer.new();model.add_child(ap)
	var fx:=FX.new();actor.add_child(fx);actor.dimensional_fx=fx
	var kind:="pom_eye" if index==0 else "general_pom_kai"
	PERFORMANCE.attach(model,actor,ap,kind)
	var mod:=sk.get_node_or_null("CombatPerformance") as SkeletonModifier3D
	var prefix:=kind+" @"+str(fps)+" "
	check(mod!=null and sk.get_bone_count()==(23 if index==0 else 67),prefix+"real source joint hierarchy bound")
	if mod==null:actor.free();return
	var dt:=1./fps
	var arm:=sk.find_bone("upper_paw.L" if index==0 else "forearm.L")
	var head:=sk.find_bone("head")
	var protected_names:=["root","foot.L","foot.R"] if index==0 else ["root","foot.L","foot.R","upper_arm.R","forearm.R","hand.R","staff"]
	var protected:Dictionary={}
	for k in protected_names:
		var b:=sk.find_bone(k);protected[b]=sk.get_bone_global_pose(b)
	var body_before:=actor.global_transform
	var vel_before:=actor.velocity
	var arm_rest:=sk.get_bone_pose_rotation(arm)
	var head_rest:=sk.get_bone_pose_rotation(head)
	fx.set_phase("guard")
	for i in ceili(.25*fps):pose(sk,mod,fx,i*dt,dt)
	var held:=sk.get_bone_pose_rotation(arm)
	check(held.angle_to(arm_rest)>.20,prefix+"visible raised guard")
	# At the same post-guard time and identical starting blend, the block
	# must produce a different pose than merely letting the guard expire.
	var held_weight:float=mod.get("guard")
	fx.set_phase("idle");pose(sk,mod,fx,.075,dt)
	var missed:=sk.get_bone_pose_rotation(arm)
	mod.set("guard",held_weight)
	fx.set_phase("guard_recoil")
	check(fx.phase=="guard_recoil" and is_equal_approx(fx.pulse_strength,.72),prefix+"confirmed block enters one new pulse phase")
	pose(sk,mod,fx,.075,dt)
	check(sk.get_bone_pose_rotation(arm).angle_to(missed)>.055,prefix+"contact recoil differs from expired guard")
	mod.set("guard",held_weight)
	fx.pulse_age=.06;fx.phase_time=.06
	check(fx._power("staff_top" if index==1 else "cheek_l",0)>.1,prefix+"block has a short actual ink pulse")
	var moved:=0.;var head_peak:=0.;var safe:=true;var bound:=true
	for i in ceili(.52*fps)+1:
		var t:=i*dt;pose(sk,mod,fx,t,dt)
		moved=maxf(moved,sk.get_bone_pose_rotation(arm).angle_to(held))
		if t<.17:head_peak=maxf(head_peak,sk.get_bone_pose_rotation(head).angle_to(head_rest))
		for b in protected:
			if not sk.get_bone_global_pose(b).is_equal_approx(protected[b]):safe=false
		if sk.get_bone_pose_rotation(arm).angle_to(arm_rest)>.80:bound=false
	check(moved>.20 and head_peak>.025,prefix+"actual shoulder/paw recoil and head reaction")
	check(safe and bound,prefix+"feet, root and staff chain unchanged; bounded rotation")
	check(sk.get_bone_pose_rotation(arm).angle_to(arm_rest)<.025,prefix+"settles inside original recovery window")
	check(actor.global_transform==body_before and actor.velocity==vel_before,prefix+"no body or velocity writes")
	fx.pulse_age=.16;fx.set_phase("guard_recoil")
	check(is_equal_approx(fx.pulse_age,.16),prefix+"duplicate phase does not restart pulse")
	fx.pulse_age=.35;fx.phase_time=.35
	check(is_zero_approx(fx._power("staff_top" if index==1 else "cheek_l",0)),prefix+"block ink fades before recovery ends")
	fx.set_phase("idle")
	for i in ceili(.25*fps):pose(sk,mod,fx,i*dt,dt)
	check(sk.get_bone_pose_rotation(arm).angle_to(arm_rest)<.001,prefix+"idle returns to exact source rest")
	fx.set_phase("guard");pose(sk,mod,fx,0.,dt)
	fx.set_phase("idle");pose(sk,mod,fx,0.,dt)
	check(fx.phase=="idle" and fx.pulse_age>.1,prefix+"unanswered guard does not emit block pulse")
	fx.set_phase("defeat");pose(sk,mod,fx,0.,dt)
	check(sk.get_bone_pose_rotation(arm).angle_to(arm_rest)<.001,prefix+"defeat cancels additive guard")
	actor.free()

func go()->void:
	for fps in [30,60,120]:
		for i in 2:trial(i,fps)
	print("ENEMY GUARD RECOIL: ",total-failed,"/",total)
	quit(1 if failed else 0)
