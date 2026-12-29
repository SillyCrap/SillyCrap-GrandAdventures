extends SceneTree
## New distinct grounded boar pose choreography on the actual original
## 39-joint weighted Fengxi rig. No duplicate/relabel of source Idle Snort
## or Stance Shift; no combat admission until full native strain/contact.
const SOURCE="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf"
const OUTPUT="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/motion_review/fengxi_grounded_motion_review.tres"
const READY="Tusker Boar Demon Fengxi — Idle Snort"
const ATTACK="Fengxi — Grounded Tusk-Sweep Study"
const RECOIL="Fengxi — Grounded Tusk Recoil Study"
const YIELD="Fengxi — Yielding Snout Bow Study"
const STABILIZE="Fengxi — Talisman Stabilization Breath Study"
var sk:Skeleton3D
var ap:AnimationPlayer
var source:Animation
func _initialize()->void:call_deferred("run")
func curve(at:float,keys:Array)->float:
	for i:int in range(1,keys.size()):
		if at<=float(keys[i][0]):
			var q:float=clampf((at-float(keys[i-1][0]))/(float(keys[i][0])-float(keys[i-1][0])),0.,1.)
			q=q*q*(3.-2.*q)
			return lerpf(float(keys[i-1][1]),float(keys[i][1]),q)
	return float(keys[-1][1])
func bend(name:String,axis:Vector3,amount:float)->void:
	if absf(amount)<.000001:return
	var bone:int=sk.find_bone(name)
	if bone<0:return
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(axis.normalized(),amount)).normalized())
	sk.force_update_all_bone_transforms()
func pose(role:String,t:float)->void:
	# Pure original measured grounded starting pose. Local boar axes were
	# checked against all 535,042 qualifying original skinned triangle
	# edges; combined new pose/trajectory still needs full independent QA.
	ap.play(READY);ap.seek(0.,true);ap.pause();sk.force_update_all_bone_transforms()
	var neck_x:=0.;var neck_z:=0.;var head_x:=0.;var chest_z:=0.
	match role:
		"attack":
			# Readable windup across opposite direction, abrupt subsequent
			# tusk sweep, grounded planted hooves, breathing recovery.
			neck_z=curve(t,[[0.,0.],[.15,-.02],[.60,-.05],[.72,-.05],[.88,.085],[1.02,.10],[1.18,.055],[1.64,0.]])
			chest_z=curve(t,[[0.,0.],[.50,.012],[.72,.02],[.88,.034],[1.02,.03],[1.64,0.]])
		"recoil":
			head_x=curve(t,[[0.,0.],[.13,-.075],[.27,-.045],[.59,-.012],[.90,0.]])
			neck_x=curve(t,[[0.,0.],[.13,.018],[.27,.012],[.90,0.]])
		"yield":
			neck_x=curve(t,[[0.,0.],[.22,.025],[.73,.065],[1.30,.10],[1.50,.10]])
			head_x=curve(t,[[0.,0.],[.30,-.012],[.75,-.025],[1.30,-.025],[1.50,-.025]])
		"stabilize":
			neck_x=curve(t,[[0.,.10],[.33,.074],[.66,.062],[.91,.082],[1.28,.10]])
			head_x=curve(t,[[0.,-.025],[.33,-.015],[.66,-.012],[.91,-.018],[1.28,-.025]])
	bend("chest",Vector3.BACK,chest_z);bend("neck",Vector3.RIGHT,neck_x);bend("neck",Vector3.BACK,neck_z);bend("head",Vector3.RIGHT,head_x)
func value(type:int,bone:int)->Variant:
	match type:
		Animation.TYPE_POSITION_3D:return sk.get_bone_pose_position(bone)
		Animation.TYPE_ROTATION_3D:return sk.get_bone_pose_rotation(bone)
		Animation.TYPE_SCALE_3D:return sk.get_bone_pose_scale(bone)
	return null
func equal(a:Variant,b:Variant)->bool:
	if a is Vector3 and b is Vector3:return a.distance_to(b)<.000001
	if a is Quaternion and b is Quaternion:return absf(a.dot(b))>.99999999
	return false
func create(role:String,length:float,beats:Array)->Animation:
	var result=Animation.new();result.length=length;result.loop_mode=Animation.LOOP_NONE
	var times:Array[float]=[]
	for i:int in range(ceili(length*30.)+1):times.append(minf(i/30.,length))
	for t:float in beats:
		var seen=false
		for at:float in times:
			if absf(at-t)<.000001:seen=true;break
		if not seen:times.append(t)
	times.sort()
	# Resolve exact native source target paths and bone identities once.
	var tracks:Array=[]
	for i:int in source.get_track_count():
		var type:int=source.track_get_type(i)
		if not type in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:continue
		var path:NodePath=source.track_get_path(i)
		var bone:int=sk.find_bone(path.get_subname(0))
		if bone<0:continue
		var n:int=result.add_track(type);result.track_set_path(n,path)
		tracks.append({"track":n,"type":type,"bone":bone,"values":[]})
	for at:float in times:
		pose(role,at)
		for row:Dictionary in tracks:row.values.append(value(row.type,row.bone))
	for row:Dictionary in tracks:
		var values:Array=row.values;var moving:bool=false
		for val:Variant in values:
			if not equal(values[0],val):moving=true;break
		if moving:
			for n:int in times.size():result.track_insert_key(row.track,times[n],values[n])
		else:result.track_insert_key(row.track,0.,values[0])
	return result
func run()->void:
	var model=(load(SOURCE) as PackedScene).instantiate() as Node3D;root.add_child(model)
	sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	ap=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	if sk==null or ap==null or not ap.has_animation(READY) or sk.get_bone_count()!=39:
		print("FENGXI AUTHORED SOURCE IDENTITY NOT READY");quit(1);return
	source=ap.get_animation(READY)
	var lib=AnimationLibrary.new()
	lib.add_animation(ATTACK,create("attack",1.64,[.15,.60,.72,.88,1.02,1.18]))
	lib.add_animation(RECOIL,create("recoil",.90,[.13,.27,.59]))
	lib.add_animation(YIELD,create("yield",1.50,[.22,.73,1.30]))
	lib.add_animation(STABILIZE,create("stabilize",1.28,[.33,.66,.91]))
	var err=ResourceSaver.save(lib,OUTPUT)
	print("NEW FENGXI AUTHORED REVIEW LIBRARY ",err," actual native clips ",lib.get_animation_list())
	for name in lib.get_animation_list():
		var a=lib.get_animation(name);print(name," duration ",a.length," tracks ",a.get_track_count())
	model.free();model=null;ap=null;sk=null;source=null;lib=null
	var fx=root.get_node_or_null("Sfx")
	if is_instance_valid(fx):
		for n in fx.get_children():
			if n is AudioStreamPlayer or n is AudioStreamPlayer3D:n.stop();n.stream=null
	for i in 12:await process_frame
	quit(err)
