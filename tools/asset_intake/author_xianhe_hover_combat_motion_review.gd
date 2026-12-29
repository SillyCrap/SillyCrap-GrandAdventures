extends SceneTree
## Independent original Xianhe suspended beak and wing attack studies.
## Exact source 45-joint rig; no source overwrite, location selection,
## grounded gait, combat admission, contact, reward or capture claim.
const SOURCE="res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf"
const OUTPUT="res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/motion_review/xianhe_hover_combat_motion_review.tres"
const READY="Xianhe — Idle Watchful Breath"
const BEAK="Xianhe — Suspended Beak Lunge Study"
const WING="Xianhe — Left Wing Rake Study"
const RECOIL="Xianhe — Suspended Recoil Study"
const YIELD="Xianhe — Yielding Long-Neck Bow Study"
const STABILIZE="Xianhe — Suspended Talisman Breath Study"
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
# The original crane's local wing and neck bone axes are asymmetric.
# Express intended native world-axis choreography in the actual posed
# bone frame. No replacement skeletal controls or generic walk clip.
func bend_world(name:String,axis:Vector3,amount:float)->void:
	if absf(amount)<.000001:return
	var bone=sk.find_bone(name)
	if bone<0:return
	var posed=sk.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
	var local:Vector3=posed.inverse()*axis.normalized()
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(local,amount)).normalized())
	sk.force_update_all_bone_transforms()
func heave(amount:float,forward:=0.)->void:
	var bone=sk.find_bone("root")
	# Actual native weighted beak axis measured +Z; suspended body may
	# briefly advance/recoil 1–2 cm without asserting a locomotion gait.
	sk.set_bone_pose_position(bone,sk.get_bone_pose_position(bone)+Vector3.UP*amount+Vector3.BACK*forward)
	sk.force_update_all_bone_transforms()
func wing(side:String,flare:float,sweep:float)->void:
	var sign=1. if side=="L" else -1.
	bend_world("scapula."+side,Vector3.BACK,sign*flare)
	bend_world("wing_upper."+side,Vector3.UP,sign*sweep)
	bend_world("wing_fore."+side,Vector3.UP,sign*sweep*.58)
	bend_world("wing_wrist."+side,Vector3.BACK,sign*flare*.42)
	bend_world("primary_feather_02."+side,Vector3.UP,sign*sweep*.20)
	bend_world("primary_feather_03."+side,Vector3.BACK,sign*flare*.24)
func neck(base:float,mid:float,upper:float,head:float)->void:
	bend_world("neck_base",Vector3.RIGHT,base)
	bend_world("neck_mid",Vector3.RIGHT,mid)
	bend_world("neck_upper",Vector3.RIGHT,upper)
	bend_world("head",Vector3.RIGHT,head)
func pose(role:String,t:float)->void:
	# Source model is a native suspended crane with bent/hanging feet.
	# Start from its exact original idle and preserve this identity.
	ap.play(READY);ap.seek(0.,true);ap.pause();sk.force_update_all_bone_transforms()
	match role:
		"beak":
			# Compress the S-neck, then genuine forward weighted beak thrust.
			var a=curve(t,[[0.,0.],[.14,-.015],[.48,-.033],[.56,-.033],[.70,.13],[.82,.09],[1.04,.022],[1.36,0.]])
			neck(a,a*.72,a*.52,-a*.21)
			var brace=curve(t,[[0.,0.],[.48,.035],[.70,-.025],[.94,.017],[1.36,0.]])
			wing("L",brace,.015*minf(1.,absf(a)/.06));wing("R",brace,.015*minf(1.,absf(a)/.06))
			heave(curve(t,[[0.,0.],[.48,.016],[.70,-.016],[.94,.006],[1.36,0.]]),curve(t,[[0.,0.],[.48,-.006],[.56,-.007],[.70,.015],[.82,.010],[.94,.003],[1.36,0.]]))
		"wing":
			# Left primary feathers visibly coil and rake across a source
			# wing sweep; right side counterbalances, no mirrored fake hitbox.
			var r=curve(t,[[0.,0.],[.17,-.018],[.49,-.075],[.60,-.075],[.77,.095],[.91,.11],[1.12,.045],[1.55,0.]])
			var f=curve(t,[[0.,0.],[.49,.06],[.60,.075],[.77,-.06],[.91,-.045],[1.12,.024],[1.55,0.]])
			wing("L",f,r);wing("R",-f*.28,-r*.18)
			bend_world("chest",Vector3.UP,r*.22)
			neck(-r*.18,r*.12,0.,r*.10)
			heave(curve(t,[[0.,0.],[.49,.02],[.77,-.014],[1.12,.008],[1.55,0.]]))
		"recoil":
			# Avoid the original rig's measured unsafe sharp backwards S-neck
			# fold. A struck suspended bird rocks back and twists visibly.
			var a=curve(t,[[0.,0.],[.13,-.034],[.29,-.022],[.55,-.009],[.90,0.]])
			var yaw=curve(t,[[0.,0.],[.13,.055],[.29,.039],[.55,.012],[.90,0.]])
			neck(a,a*.59,a*.42,a*.25)
			bend_world("neck_upper",Vector3.UP,yaw*.32);bend_world("head",Vector3.UP,yaw)
			wing("L",-a*.52,a*.13);wing("R",-a*.47,a*.11)
			heave(curve(t,[[0.,0.],[.13,.012],[.29,.009],[.55,.003],[.90,0.]]),curve(t,[[0.,0.],[.13,-.013],[.29,-.009],[.55,-.003],[.90,0.]]))
		"yield":
			var a=curve(t,[[0.,0.],[.22,.025],[.72,.075],[1.30,.11],[1.50,.11]])
			neck(a,a*.62,a*.42,-a*.12)
			wing("L",-a*.43,a*.12);wing("R",-a*.40,a*.10)
			heave(-a*.18)
		"stabilize":
			var a=curve(t,[[0.,.11],[.33,.091],[.66,.074],[1.02,.092],[1.40,.11]])
			neck(a,a*.62,a*.42,-a*.12)
			wing("L",-a*.43,a*.12);wing("R",-a*.40,a*.10)
			heave(-a*.18)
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
	if sk==null or ap==null or not ap.has_animation(READY) or sk.get_bone_count()!=45 or ap.get_animation_list().size()!=4:
		print("XIANHE AUTHORED SOURCE IDENTITY NOT READY");quit(1);return
	source=ap.get_animation(READY)
	var lib=AnimationLibrary.new()
	lib.add_animation(BEAK,create("beak",1.36,[.14,.48,.56,.70,.82,1.04]))
	lib.add_animation(WING,create("wing",1.55,[.17,.49,.60,.77,.91,1.12]))
	lib.add_animation(RECOIL,create("recoil",.90,[.13,.29,.55]))
	lib.add_animation(YIELD,create("yield",1.50,[.22,.72,1.30]))
	lib.add_animation(STABILIZE,create("stabilize",1.40,[.33,.66,1.02]))
	var err=ResourceSaver.save(lib,OUTPUT)
	print("XIANHE NEW AUTHORED MOTION ",err," actual native clips ",lib.get_animation_list())
	for name in lib.get_animation_list():
		var a=lib.get_animation(name);print(name," duration ",a.length," tracks ",a.get_track_count());a=null
	ap.stop();source=null;lib=null
	model.queue_free();model=null;ap=null;sk=null
	# Leave this stack before exiting so source/imported Animation
	# resource and temporary local references release in the normal frame.
	call_deferred("_finish_exit",err)
func _finish_exit(status:int)->void:
	var fx=root.get_node_or_null("Sfx")
	if is_instance_valid(fx):
		for n in fx.get_children():
			if n is AudioStreamPlayer or n is AudioStreamPlayer3D:n.stop();n.stream=null
	for i in 20:await process_frame
	quit(status)
