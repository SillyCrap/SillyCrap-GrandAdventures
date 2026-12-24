extends SceneTree
const SRC="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
const GIGGLE=preload("res://scripts/narrator_child_giggle.gd")
const EXPRESS=preload("res://scripts/narrator_daughter_expression.gd")
var son:=false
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
	var destination:="/tmp/narrator-giggle-metrics"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):destination=arg.trim_prefix("--out=")
		if arg=="--son":son=true
	DirAccess.make_dir_recursive_absolute(destination)
	var model=load("res://assets/models/characters/narrator_son/narrator_son_motion.gltf" if son else SRC).instantiate();root.add_child(model)
	var sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var body:MeshInstance3D
	for item in model.find_children("*","MeshInstance3D",true,false):
		if item.mesh.get_aabb().size.y>1.5:body=item
	check(sk.get_bone_count()==(52 if son else 67) and body!=null,"actual native source body and fitted skeleton")
	var mod=GIGGLE.new();mod.model=model;sk.add_child(mod);mod.active=false
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ap.play("idle");ap.seek(0.0,true);ap.advance(0.0)
	check(mod.begin(),"shared giggle resolves exact native fitted joint semantics")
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
	var peak:=0.0
	var pulses:=0
	var changed_foot:=0.0
	var previous:=0.0
	var peak_smile:=0.0
	var jaw_peak:=0.0
	var face=EXPRESS.new();face.setup(model,ap)
	var has_smile:=not face.shape_slot("smile").is_empty()
	mod.use_jaw=not has_smile
	mod.neck_amplitude=.008 if son else .022
	if has_smile:check(face.begin("smile",.62,GIGGLE.LENGTH),"actual native smile overlay present, no fake mouth geometry")
	else:check(sk.find_bone("jaw")>=0,"actual fitted mandible used when no smile morph exists")
	for i in range(66):
		var time:=float(i)/50.0
		ap.seek(time,true);ap.advance(0.0);sk.force_update_all_bone_transforms()
		var base=matrices(sk,body.skin)
		var footL=sk.get_bone_global_pose(sk.find_bone("foot.L"))
		var footR=sk.get_bone_global_pose(sk.find_bone("foot.R"))
		var head=sk.get_bone_pose_rotation(sk.find_bone("head"))
		mod._process_modification_with_delta(0.02)
		sk.force_update_all_bone_transforms()
		var modified=matrices(sk,body.skin)
		peak=maxf(peak,head.angle_to(sk.get_bone_pose_rotation(sk.find_bone("head"))))
		changed_foot=maxf(changed_foot,maxf(footL.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("foot.L")).origin),footR.origin.distance_to(sk.get_bone_global_pose(sk.find_bone("foot.R")).origin)))
		if previous<0.45 and mod.last_pulse>=0.45:pulses+=1
		previous=mod.last_pulse
		face.tick(0.02)
		var slot:Dictionary=face.shape_slot("smile")
		if not slot.is_empty():peak_smile=maxf(peak_smile,slot.mesh.get_blend_shape_value(slot.index))
		jaw_peak=maxf(jaw_peak,mod.last_jaw_angle)
		records.append({"t":time,"base":base,"giggle":modified})
	check(peak>.065 and peak<.11 and pulses==3,"three unequal real upper-body/head pulses, restrained head delta "+str(peak))
	check(changed_foot<.00001,"actual two source planted foot transforms unchanged "+str(changed_foot))
	if has_smile:check(peak_smile>.5 and peak_smile<=.80,"real smile visible and bounded "+str(peak_smile))
	else:check(jaw_peak>.03 and jaw_peak<.06,"small visible native jaw pulse "+str(jaw_peak))
	check(not mod.running and not face.active,"giggle and smile release to unmodified authored idle")
	var last:Dictionary=records.back()
	check(last.base==last.giggle,"final native matrices exactly restore baseline")
	var f=FileAccess.open(destination+"/native.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows":records,"verts":verts.size(),"indices":faces.size(),"width":int(joints.size()/verts.size()),"bones":body.skin.get_bind_count()}))
	print("GIGGLE_NATIVE ",pass_n,"/",pass_n+fail_n," poses=",records.size())
	model.queue_free();await process_frame
	quit(1 if fail_n else 0)
