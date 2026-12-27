extends SceneTree
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1
	print("MAYOR CONVERSATION ","PASS " if ok else "FAIL ",label)
func run():
	var actor=load("res://assets/models/folk/mayor_chuanshan.glb").instantiate()
	root.add_child(actor)
	var sk:Skeleton3D=actor.find_child("Skeleton3D",true,false)
	var anim:AnimationPlayer=actor.find_child("AnimationPlayer",true,false)
	anim.play("idle")
	await process_frame
	var modifier=load("res://scripts/story/opening_mayor_gesture.gd").new()
	sk.add_child(modifier)
	modifier.active=false # deterministic native modifier stepping in fixture only
	var base:Array[Quaternion]=[]
	for i in sk.get_bone_count():base.append(sk.get_bone_pose_rotation(i))
	var protected=["staff","hand_r","forearm_r","upper_arm_r","foot_l","foot_r","tail_01","shell"]
	for style in ["mayor_nod","mayor_direction"]:
		modifier.cue(style,1.8)
		var max_delta:=0.;var protected_delta:=0.;var arm_delta:=0.
		for f in 120:
			for i in sk.get_bone_count():sk.set_bone_pose_rotation(i,base[i])
			modifier._process_modification_with_delta(1./60.)
			var delta:float=base[sk.find_bone("head")].angle_to(sk.get_bone_pose_rotation(sk.find_bone("head")))
			max_delta=maxf(max_delta,delta)
			arm_delta=maxf(arm_delta,base[sk.find_bone("upper_arm_l")].angle_to(sk.get_bone_pose_rotation(sk.find_bone("upper_arm_l"))))
			for name_ in protected:
				var idx:=sk.find_bone(name_)
				protected_delta=maxf(protected_delta,base[idx].angle_to(sk.get_bone_pose_rotation(idx)))
		print("ACTUAL SILENT ACTING ",style," head=",max_delta," free arm=",arm_delta," protected=",protected_delta)
		check(max_delta>.08 and max_delta<.17,style+" bounded genuine head gesture")
		check(protected_delta<.001,style+" staff grip, right arm, feet, shell and tail untouched")
		check(arm_delta>.07 and arm_delta<.145 if style=="mayor_direction" else arm_delta<.001,style+" appropriate free arm")
		check(base[sk.find_bone("head")].angle_to(sk.get_bone_pose_rotation(sk.find_bone("head")))<.001,style+" returns to base")
	var director=load("res://scripts/story/opening_cinematics.gd")
	for beat in director.BEATS.values():
		for row in beat:
			if row[2] in ["Queen Bee","Mayor Chuanshan"]:
				check(String(row[3]).begins_with("[") and String(row[3]).ends_with("]"),"animals have stage direction only, no English voice line")
	print("MAYOR NONVERBAL QA ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
