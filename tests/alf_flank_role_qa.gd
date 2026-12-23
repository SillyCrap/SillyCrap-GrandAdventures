extends SceneTree
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if ok:passed+=1;print("PASS ",label)
	else:failed+=1;push_error(label)
func make_alf(seat:String,x:float):
	var d:Dictionary={}
	for c:Dictionary in Characters.ALL:
		if c.model=="alf":d=c;break
	var p=load("res://scripts/pet.gd").new();p.setup(d,seat);p.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(p);p.position.x=x
	return p
func run()->void:
	var p=make_alf("p1_",-2.);var other=make_alf("p2_",2.)
	await process_frame
	var sk:Skeleton3D=p.model.find_children("*","Skeleton3D",true,false)[0]
	var sk2:Skeleton3D=other.model.find_children("*","Skeleton3D",true,false)[0]
	check(sk.get_bone_count()==22 and sk2.get_bone_count()==22,"real 22-joint Pet twins")
	for clip in ["idle","walk","run"]:
		check(p.anim.has_animation(clip),clip+" retained")
		p.anim.play(clip);p.anim.seek(p.anim.get_animation(clip).length*.6,true);sk.force_update_all_bone_transforms()
		check(sk.get_bone_global_pose(sk.find_bone("frontlower.L")).origin.is_finite(),clip+" live pose finite")
	var perf=load("res://scripts/props/alf_performance.gd").make_for(p,p.model)
	check(perf!=null,"actual guitar performance mounts")
	p.anim.play("idle")
	for i in 80:
		sk.reset_bone_poses();p.anim.seek(.2,true);perf.tick(true,1./60.);perf.pose._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms()
	check(perf.patched and perf.prop.visible and perf.pose.rear>.99 and perf.pose.amount>.99,"raised guitar stance and replacement body")
	check(perf.body.mesh==perf.repaired and perf.original!=perf.repaired,"actual no-guitar candidate swapped")
	var lt=sk.to_local(perf.prop.to_global(Vector3(.202+perf.fret_slide,-.009,.051)))
	var rt=sk.to_local(perf.prop.to_global(Vector3(-.034,.026*sin(perf.pose.clock*12.)+.037*sin(perf.pose.beat*PI),.064)))
	var lh=sk.get_bone_global_pose(sk.find_bone("frontlower.L"))*Vector3(.0378,.2144,-.0509)
	var rh=sk.get_bone_global_pose(sk.find_bone("frontlower.R"))*Vector3(-.0077,.2080,.0092)
	print("GUITAR_TARGET error left ",lh.distance_to(lt)," right ",rh.distance_to(rt))
	check(lh.distance_to(lt)<.12 and rh.distance_to(rt)<.12,"both fitted hoof targets")
	check(other.guitar_visual==null,"second seat independent")
	for i in 80:perf.tick(false,1./60.)
	check(not perf.patched and not perf.prop.visible and perf.body.mesh==perf.original,"authentic body restored")
	p.free();other.free();print("ALF ROLE: ",passed," / ",passed+failed);quit(1 if failed else 0)
