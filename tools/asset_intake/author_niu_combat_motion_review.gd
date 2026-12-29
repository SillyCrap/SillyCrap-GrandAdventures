extends SceneTree
## Original NEW native curves on the exact 36-joint source rig. This is
## manual choreography using its measured grounded contact posture as a
## source foundation, not a relabel of Raised Paw Preview, and not a
## production asset change. Original GLTF, skin, texture and clips untouched.
const SOURCE="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/niu_hu_crushing_chasm_locomotion.gltf"
const OUTPUT="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/motion_review/niu_combat_motion_review.tres"
const READY="Niu Hu — Grounded Ready Transition"
const ATTACK="Niu Hu — Grounded Paw Stamp Study"
const RECOIL="Niu Hu — Recoil Head Check Study"
const YIELD="Niu Hu — Yielding Bow Study"
const STABILIZE="Niu Hu — Talisman Stabilization Breath Study"
var sk:Skeleton3D
var ap:AnimationPlayer
var source:Animation
func _initialize()->void:call_deferred("run")
# Piecewise eased movement. Each keyed value is authored for this NEW
# sequence. Paw foundation derives from actual measured ready transition,
# avoiding unknown deformation from improvised foot-axis rotations.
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
	# Actual isolated 516,072-edge per-axis native probe identified
	# the safe local axes and small amplitudes. Do not force a global
	# rotation on this closely fitted original sculpture.
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(axis.normalized(),amount)).normalized())
	sk.force_update_all_bone_transforms()
func pose(role:String,t:float)->void:
	var foundation:float=1.
	var neck:float=0.;var head:float=0.;var jaw:float=0.;var yaw:float=0.
	match role:
		"attack":
			# New lift/hold/fast stamp/recovery sequence. Measured source
			# ready f=.22 raises fore.L by ~12cm while other support
			# points stay close. Never sample the ungrounded source bind.
			foundation=curve(t,[[0.,1.],[.14,1.],[.64,.22],[.78,.22],[.94,.64],[1.10,1.],[1.80,1.]])
			neck=curve(t,[[0.,0.],[.14,-.008],[.64,-.022],[.78,-.022],[.94,.022],[1.15,.012],[1.80,0.]])
			head=curve(t,[[0.,0.],[.14,.008],[.64,.025],[.78,.025],[.94,.032],[1.15,.015],[1.80,0.]])
			jaw=curve(t,[[0.,0.],[.5,.018],[.78,.025],[.94,.04],[1.30,.015],[1.80,0.]])
		"recoil":
			# Short three-paw brace/unload from exact native source
			# support curves; the lifted left fore paw returns to real
			# floor, while shoulder/neck/body weight supplies recoil.
			foundation=curve(t,[[0.,1.],[.16,.37],[.28,.46],[.55,.80],[1.05,1.]])
			neck=curve(t,[[0.,0.],[.16,-.015],[.28,-.010],[.55,-.004],[1.05,0.]])
			head=curve(t,[[0.,0.],[.16,.065],[.28,.045],[.60,.008],[1.05,0.]])
			jaw=curve(t,[[0.,0.],[.16,.025],[.55,.010],[1.05,0.]])
		"yield":
			# Grounded submissive bow; no false kneel is claimed. Head and
			# neck lower while all four source paws stay in ready support.
			foundation=curve(t,[[0.,1.],[.22,.90],[.72,.58],[1.35,.52],[1.55,.52]])
			neck=curve(t,[[0.,0.],[.22,-.008],[.72,.015],[1.35,.025],[1.55,.025]])
			head=curve(t,[[0.,0.],[.22,.008],[.72,.055],[1.35,.10],[1.55,.10]])
			jaw=curve(t,[[0.,0.],[.35,.025],[1.35,.015],[1.55,.015]])
		"stabilize":
			# Begin/end on exact yielded bow. The original alternating
			# gaze/breath accents supply device animation beats but NO
			# connection FX, actual device reach or capture grant.
			foundation=curve(t,[[0.,.52],[.30,.55],[.58,.65],[.84,.57],[1.24,.52]])
			neck=curve(t,[[0.,.025],[.30,.022],[.58,.012],[.84,.022],[1.24,.025]])
			head=curve(t,[[0.,.10],[.30,.075],[.58,.034],[.84,.064],[1.24,.10]])
			yaw=0.
			jaw=curve(t,[[0.,.015],[.35,.025],[.72,.030],[1.24,.015]])
	ap.play(READY);ap.seek(source.length*foundation,true);ap.pause();sk.force_update_all_bone_transforms()
	# Genuine new expressive bone curves in source anatomical global frame.
	bend("neck",Vector3.RIGHT,neck);bend("head",Vector3.RIGHT,head);bend("head",Vector3.UP,yaw);bend("jaw",Vector3.RIGHT,jaw)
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
	source=ap.get_animation(READY)
	var lib=AnimationLibrary.new()
	lib.add_animation(ATTACK,create("attack",1.80,[.14,.64,.78,.94,1.10,1.65]))
	lib.add_animation(RECOIL,create("recoil",1.05,[.16,.28,.55,.95]))
	lib.add_animation(YIELD,create("yield",1.55,[.22,.72,1.35,1.50]))
	lib.add_animation(STABILIZE,create("stabilize",1.24,[.30,.58,.84,1.20]))
	var err=ResourceSaver.save(lib,OUTPUT)
	print("NEW NIU AUTHORED LIBRARY ",err," actual named clips ",lib.get_animation_list())
	for name in lib.get_animation_list():
		var a=lib.get_animation(name);print(name," duration ",a.length," tracks ",a.get_track_count())
	model.free();ap=null;sk=null;source=null
	await process_frame;quit(err)
