extends SceneTree
const SRC="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
const GESTURE=preload("res://scripts/story/opening_daughter_gesture.gd")
var pass_n:=0
var fail_n:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	if ok:pass_n+=1;print("PASS ",msg)
	else:fail_n+=1;push_error(msg)
func put(path:String,bytes:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(bytes)
func matrices(sk:Skeleton3D,skin:Skin)->Array:
	var out:Array=[]
	for i in skin.get_bind_count():
		var bone:=sk.find_bone(skin.get_bind_name(i))
		if bone<0:bone=skin.get_bind_bone(i)
		var t:=sk.get_bone_global_pose(bone)*skin.get_bind_pose(i)
		out.append([t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z])
	return out
func run():
	var destination:="/tmp/story-gesture-metrics"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):destination=arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(destination)
	var model=load(SRC).instantiate();root.add_child(model)
	var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var body:MeshInstance3D
	for item in model.find_children("*","MeshInstance3D",true,false):
		if item.mesh.get_aabb().size.y>1.5:body=item
	check(sk.get_bone_count()==67 and body!=null,"actual native daughter rig, 67 source controls")
	var mod=GESTURE.new();mod.model=model;sk.add_child(mod);mod.active=false
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play("idle");ap.seek(0.0,true);ap.advance(0.0)
	var ar=body.mesh.surface_get_arrays(0)
	var verts=ar[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var faces=ar[Mesh.ARRAY_INDEX] as PackedInt32Array
	var joints=ar[Mesh.ARRAY_BONES] as PackedInt32Array
	var weights=ar[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
	put(destination+"/verts.bin",verts.to_byte_array())
	put(destination+"/indices.bin",faces.to_byte_array())
	put(destination+"/joints.bin",joints.to_byte_array())
	put(destination+"/weights.bin",weights.to_byte_array())
	var records:Array=[]
	for style in ["translate","encourage","cave"]:
		check(mod.cue(style,2.4),"actual source joint semantics for "+style)
		var wrist_peak:=0.
		var foot_delta:=0.
		var staff_delta:=0.
		var left_delta:=0.
		for i in range(34):
			var time:=float(i)*.075
			ap.seek(time,true);ap.advance(0.0);sk.force_update_all_bone_transforms()
			var base=matrices(sk,body.skin)
			var wrist=sk.get_bone_global_pose(sk.find_bone("hand.R"))
			var left=sk.get_bone_global_pose(sk.find_bone("hand.L"))
			var foot=sk.get_bone_global_pose(sk.find_bone("foot.L"))
			var staff=sk.get_bone_global_pose(sk.find_bone("staff"))
			mod._process_modification_with_delta(.075)
			sk.force_update_all_bone_transforms()
			var modified=matrices(sk,body.skin)
			wrist_peak=maxf(wrist_peak,wrist.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("hand.R")).origin))
			foot_delta=maxf(foot_delta,foot.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("foot.L")).origin))
			staff_delta=maxf(staff_delta,staff.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("staff")).origin))
			left_delta=maxf(left_delta,left.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("hand.L")).origin))
			records.append({"style":style,"t":time,"base":base,"giggle":modified})
		check(wrist_peak>(.10 if style=="cave" else .12) and wrist_peak<.5,"real visible right wrist movement "+style+" "+str(wrist_peak))
		check(foot_delta<0.00001 and staff_delta<0.00001 and left_delta<.00001,"planted feet, left hand and staff retain source authority "+style)
		var last:Dictionary=records.back()
		check(mod.style.is_empty() and last.base==last.giggle,"gesture releases exactly back to source idle "+style)
	var f=FileAccess.open(destination+"/native.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows":records,"verts":verts.size(),"indices":faces.size(),"width":int(joints.size()/verts.size()),"bones":body.skin.get_bind_count()}))
	print("DAUGHTER_GESTURE_NATIVE ",pass_n,"/",pass_n+fail_n," poses=",records.size())
	model.queue_free();await process_frame
	quit(1 if fail_n else 0)
