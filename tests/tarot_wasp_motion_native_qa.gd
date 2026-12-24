extends SceneTree
const SRC="res://assets/characters/tarot/tarot_03_swarm_blight_queen.gltf"
var passed:=0
var failed:=0
func _initialize(): run.call_deferred()
func check(ok:bool, msg:String):
	if ok:
		passed+=1
		print("PASS ",msg)
	else:
		failed+=1
		push_error("FAIL "+msg)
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
	var scene=load(SRC) as PackedScene
	check(scene!=null,"native glTF scene")
	if scene==null:quit(1);return
	var model=scene.instantiate();root.add_child(model)
	var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var m=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	check(sk.get_bone_count()==69,"all fitted 69 native joints")
	check(m.mesh.get_surface_count()==1,"source mesh surface")
	var ar=m.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
	var joints:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	check(faces.size()==239996*3,"high quality exact 239996 triangle native derivative")
	var sz=m.mesh.get_aabb().size
	print("NATIVE SIZE ",sz)
	check(absf(sz.x-1.64275)<.015 and absf(sz.y-1.90362)<.015 and absf(sz.z-.69586)<.015,"source dimensions")
	check(weights.size()==verts.size()*8 and joints.size()==weights.size(),"8 skin slots")
	var invalid:=0
	for vi in range(verts.size()):
		var total:=0.
		for j in range(8):
			var idx:int=vi*8+j
			if joints[idx]<0 or joints[idx]>=sk.get_bone_count() or not is_finite(weights[idx]) or weights[idx]<0:invalid+=1
			total+=weights[idx]
		if absf(total-1.)>.005:invalid+=1
	check(invalid==0,"all "+str(verts.size())+" native vertex skin rows valid")
	var mat=m.mesh.surface_get_material(0) as StandardMaterial3D
	check(mat!=null and mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048,"original native albedo resolution")
	for side in ["L","R"]:
		for k in range(1,4):
			var a=sk.find_bone("Wing%dRoot.%s"%[k,side]);var b=sk.find_bone("Wing%dTip.%s"%[k,side])
			check(a>=0 and b>=0 and sk.get_bone_parent(b)==a,"true fitted wing "+str(k)+side)
		for prefix in ["Upper","Lower"]:
			var a=sk.find_bone(prefix+"Shoulder."+side);var b=sk.find_bone(prefix+"Arm."+side)
			var c=sk.find_bone(prefix+"Forearm."+side);var d=sk.find_bone(prefix+"Hand."+side);var e=sk.find_bone(prefix+"Claws."+side)
			check(a>=0 and b>=0 and c>=0 and d>=0 and e>=0 and sk.get_bone_parent(b)==a and sk.get_bone_parent(c)==b and sk.get_bone_parent(d)==c and sk.get_bone_parent(e)==d,"four independent anatomical claw chains "+prefix+side)
		var aa=sk.find_bone("AntennaBase."+side);var bb=sk.find_bone("AntennaMid."+side);var cc=sk.find_bone("AntennaTip."+side)
		check(aa>=0 and bb>=0 and cc>=0 and sk.get_bone_parent(bb)==aa and sk.get_bone_parent(cc)==bb,"antenna three tier "+side)
		var mandible=sk.find_bone("Mandible."+side)
		check(mandible>=0 and sk.get_bone_name(sk.get_bone_parent(mandible))=="Head","actual mandible articulation "+side)
	var clips=["Idle","Six_Wing_Razor_Surge_Preview","Venom_Stinger_Dive_Preview","Flight_Advance_Preview","Stagger_Preview","Defeat_Preview"]
	print("NATIVE CLIPS ",ap.get_animation_list())
	var out=OS.get_environment("WASP_QA")
	if out.is_empty(): out=ProjectSettings.globalize_path("user://wasp_motion_native_qa")
	DirAccess.make_dir_recursive_absolute(out)
	put(out+"/verts.bin",verts.to_byte_array());put(out+"/indices.bin",faces.to_byte_array());put(out+"/joints.bin",joints.to_byte_array());put(out+"/weights.bin",weights.to_byte_array())
	var data:Array=[]
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in clips:
		check(ap.has_animation(clip),"actual native clip "+clip)
		if not ap.has_animation(clip):continue
		ap.play(clip);ap.seek(0,true);ap.advance(0);sk.force_update_all_bone_transforms()
		var before:Array[Quaternion]=[]
		for bone in sk.get_bone_count():before.append(sk.get_bone_pose_rotation(bone))
		var moved:Dictionary={}
		var root_before=sk.get_bone_pose_position(sk.find_bone("Root"))
		var displacement:=0.
		var duration:float=ap.get_animation(clip).length
		var count:int=roundi(duration*24.0)+1
		for i in range(count):
			ap.seek(duration*float(i)/float(count-1),true);ap.advance(0);sk.force_update_all_bone_transforms()
			for bone in sk.get_bone_count():
				var name=sk.get_bone_name(bone)
				moved[name]=maxf(moved.get(name,0.),before[bone].angle_to(sk.get_bone_pose_rotation(bone)))
			displacement=maxf(displacement,root_before.distance_to(sk.get_bone_pose_position(sk.find_bone("Root"))))
			data.append({"clip":clip,"t":duration*float(i)/float(count-1),"matrices":matrices(sk,m.skin)})
		check(displacement>.015,"real native hovering/lunge root motion "+clip)
		if clip!="Defeat_Preview":
			var max_end:=0.
			for bone in sk.get_bone_count():max_end=maxf(max_end,before[bone].angle_to(sk.get_bone_pose_rotation(bone)))
			check(max_end<.003 and root_before.distance_to(sk.get_bone_pose_position(sk.find_bone("Root")))<.003,"returns smoothly to shared guard "+clip)
		for side in ["L","R"]:
			for k in range(1,4):check(moved.get("Wing%dRoot.%s"%[k,side],0.)>.04,"actual flight wing motion "+clip+str(k)+side)
			if clip in ["Six_Wing_Razor_Surge_Preview","Venom_Stinger_Dive_Preview"]:
				check(moved.get("Mandible."+side,0.)>.015,"actual mandible pose "+clip+side)
				check(moved.get("AntennaBase."+side,0.)>.015,"actual antenna pose "+clip+side)
				check(moved.get("UpperArm."+side,0.)>.02,"upper attack chain movement "+clip+side)
				if "Razor" in clip:check(moved.get("LowerForearm."+side,0.)>.02,"lower attack chain movement "+clip+side)
		if "Stinger" in clip:
			check(moved.get("Stinger",0.)>.12 and moved.get("Abdomen2",0.)>.15,"stinger and articulated abdomen dive")
		if clip=="Stagger_Preview":
			check(moved.get("Thorax",0.)>.03 and moved.get("UpperForearm.L",0.)>.025 and moved.get("LowerForearm.R",0.)>.02,"stagger torso and separate upper/lower claw reactions")
		if clip=="Flight_Advance_Preview":
			check(moved.get("Thigh.L",0.)>.025 and moved.get("Shin.R",0.)>.045,"flight tucks actual legs")
		if clip=="Defeat_Preview":
			check(moved.get("Root",0.)>.9,"defeat actual whole-body inertial roll")
			var end_rot:Quaternion=sk.get_bone_pose_rotation(sk.find_bone("Root"))
			ap.seek(duration-.20,true);ap.advance(0)
			check(end_rot.angle_to(sk.get_bone_pose_rotation(sk.find_bone("Root")))<.005,"defeat settles into held final pose")
		print("NATIVE_DURATION ",clip," ",duration)
		print("NATIVE PEAK ",clip," root=",displacement," wing1=",moved.get("Wing1Root.L")," mandible=",moved.get("Mandible.L")," lower forearm=",moved.get("LowerForearm.L")," stinger=",moved.get("Stinger"))
		ap.stop()
	var f=FileAccess.open(out+"/native.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows":data,"verts":verts.size(),"indices":faces.size(),"width":int(joints.size()/verts.size()),"bones":m.skin.get_bind_count()}))
	print("WASP_NATIVE ",passed,"/",passed+failed)
	quit(1 if failed else 0)
