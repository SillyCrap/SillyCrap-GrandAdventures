extends SceneTree
var failed:=0
var checked:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,title:String)->void:
	checked+=1; failed+=int(not ok)
	print(("PASS " if ok else "FAIL ")+title)
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty(): quit(2);return
	var document:=GLTFDocument.new()
	var state:=GLTFState.new()
	if document.append_from_file(args[0],state)!=OK:
		print("FAIL import");quit(1);return
	var scene:=document.generate_scene(state)
	if scene==null:quit(1);return
	root.add_child(scene)
	var sk:Skeleton3D
	var anim:AnimationPlayer
	var mesh:MeshInstance3D
	for node in scene.find_children("*","",true,false):
		if node is Skeleton3D:sk=node
		elif node is AnimationPlayer:anim=node
		elif node is MeshInstance3D:mesh=node
	check(sk!=null and sk.get_bone_count()==37,"37 authentic anatomy controls")
	check(anim!=null and anim.has_animation("idle") and anim.has_animation("walk"),"idle and walk import natively")
	check(mesh!=null and mesh.skin!=null and mesh.skin.get_bind_count()==37,"skin binds to every bone")
	if failed:quit(1);return
	for bone in ["root","pelvis","spine","neck","head","jaw","front_leg_l","front_leg_r","back_leg_l","back_leg_r","front_knee_l","front_knee_r","back_knee_l","back_knee_r","front_hoof_l","front_hoof_r","back_hoof_l","back_hoof_r","tail_01","tail_02"]:
		check(sk.find_bone(bone)>=0,"joint "+bone)
	for name in ["idle","walk"]:
		var a:=anim.get_animation(name)
		check(a.length>1.9 if name=="idle" else a.length>.9,name+" duration")
		anim.play(name);anim.seek(0,true)
		var pos:=sk.get_bone_pose_position(sk.find_bone("root"))
		var r0:=sk.get_bone_pose_rotation(sk.find_bone("front_leg_l"))
		anim.seek(a.length*.25,true)
		var r1:=sk.get_bone_pose_rotation(sk.find_bone("front_leg_l"))
		check(pos.distance_to(sk.get_bone_pose_position(sk.find_bone("root")))<.0001,name+" root stationary")
		if name=="walk":check(r0.angle_to(r1)>.05,"walk has independently moving foreleg")
		anim.seek(a.length,true)
		check(r0.angle_to(sk.get_bone_pose_rotation(sk.find_bone("front_leg_l")))<.001,name+" closed loop endpoints")
	scene.queue_free()
	await process_frame
	print("TAROT 05 GODOT IMPORT ",checked-failed,"/",checked)
	quit(int(failed>0))
