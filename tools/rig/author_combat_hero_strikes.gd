extends SceneTree
## Offline Godot native AnimationLibrary authoring using the exact imported
## hero skeletons, neutral pose and analytic planted-leg IK. No new bones,
## foreleg/hindleg bending stays on the original knee pole. Re-run to regenerate
## both derivative clips; original assets and Astra's libraries are untouched.
const LEGS := ["FL","FR","BL","BR"]
var sk: Skeleton3D
var pose_rot: Array[Quaternion] = []
var pose_pos: Array[Vector3] = []
var pose_glob: Array[Transform3D] = []
func _initialize():run.call_deferred()
func arc(t:float,a:float,b:float,c:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))
func reset_pose()->void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_position(i,pose_pos[i])
		sk.set_bone_pose_rotation(i,pose_rot[i])
func absolute(i:int,q:Quaternion)->void:
	var par:=sk.get_bone_parent(i)
	var parent:=sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par>=0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i,(parent.inverse()*q).normalized())
func rotate_model(bone:String,angles:Vector3)->void:
	var i:=sk.find_bone(bone)
	if i>=0:absolute(i,(Quaternion.from_euler(angles*PI/180.)*pose_glob[i].basis.orthonormalized().get_rotation_quaternion()).normalized())
func plant(leg:String,offset:Vector3,toe:float)->void:
	var top:=sk.find_bone(leg+"_upper");var mid:=sk.find_bone(leg+"_lower");var hoof:=sk.find_bone(leg+"_hoof")
	var first:=pose_glob[mid].origin-pose_glob[top].origin
	var second:=pose_glob[hoof].origin-pose_glob[mid].origin
	var initial:=pose_glob[hoof].origin-pose_glob[top].origin
	var line:=pose_glob[hoof].origin+offset-sk.get_bone_global_pose(top).origin
	var a:=first.length();var b:=second.length()
	var axis:=line.normalized()
	var pole:=first.slide(initial.normalized()).slide(axis)
	if pole.length_squared()<.000001:
		pole=(Vector3.BACK if leg.begins_with("F") else Vector3.FORWARD).slide(axis)
	pole=pole.normalized()
	var reach:=clampf(line.length(),absf(a-b)+.001,a+b-.001)
	var along:float=(a*a-b*b+reach*reach)/(2.*reach)
	var knee:=axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	var second_desired:=axis*reach-knee
	var q1:=Quaternion(first.normalized(),knee.normalized())
	var q2:=Quaternion(second.normalized(),second_desired.normalized())
	absolute(top,(q1*pose_glob[top].basis.orthonormalized().get_rotation_quaternion()).normalized())
	absolute(mid,(q2*pose_glob[mid].basis.orthonormalized().get_rotation_quaternion()).normalized())
	rotate_model(leg+"_hoof",Vector3(toe,0,0))

func sample(who:String,t:float)->void:
	reset_pose()
	if t <= .00001 or t>=.99999:return
	var load_:=arc(t,0.,.20,.44)
	var hit:=arc(t,.16,.39,.78)
	var recover:=arc(t,.49,.76,1.)
	var root_id:=sk.find_bone("root")
	var kick_leg:="FR" if who=="stiffles" else "BR"
	var push:=1. if who=="stiffles" else -1.
	# Weight over the three support hooves; the visual root has no
	# locomotion translation track, only a small suspension/load shift.
	sk.set_bone_pose_position(root_id,pose_pos[root_id]+Vector3(.022*hit,-.045*load_-.024*hit,.045*hit*push))
	rotate_model("hips",Vector3(5.*load_*push-7.*hit*push,0.,-4.*hit))
	rotate_model("chest",Vector3(-6.*load_*push+8.*hit*push,5.*hit*push,3.*hit))
	rotate_model("neck",Vector3(9.*load_-12.*hit,8.*hit*push,0.))
	rotate_model("head",Vector3(-4.*hit+5.*recover,-6.*hit*push,0.))
	rotate_model("tail",Vector3(12.*hit-5.*recover,7.*hit,0.))
	for leg in LEGS:
		if leg==kick_leg:
			# The toe retracts first, then extends in its own natural
			# direction; height is limited by measured limb reach.
			var offset:=Vector3(-.018*hit,.13*load_+.12*hit,.30*hit*push-.09*load_*push)
			plant(leg,offset,-18.*hit*push)
		else:plant(leg,Vector3.ZERO,0.)

func bake(pet:Node3D,who:String,duration:float)->Animation:
	sk=pet.rig.sk
	pet.anim.play("idle");pet.anim.advance(0.)
	pose_rot.clear();pose_pos.clear();pose_glob.clear()
	for i in sk.get_bone_count():
		pose_rot.append(sk.get_bone_pose_rotation(i));pose_pos.append(sk.get_bone_pose_position(i));pose_glob.append(sk.get_bone_global_pose(i))
	for leg in LEGS:
		for suffix in ["_upper","_lower","_hoof"]:assert(sk.find_bone(leg+suffix)>=0)
	var clip:=Animation.new();clip.length=duration
	var prefix:=str(pet.anim.get_node(pet.anim.root_node).get_path_to(sk))+":"
	var ids:Array[int]=[]
	for name_ in ["root","hips","chest","neck","head","tail"]:
		var id:=sk.find_bone(name_)
		if id>=0:ids.append(id)
	for leg in LEGS:
		for suffix in ["_upper","_lower","_hoof"]:ids.append(sk.find_bone(leg+suffix))
	var tracks:Dictionary={}
	for id in ids:
		var tr:=clip.add_track(Animation.TYPE_ROTATION_3D);clip.track_set_path(tr,NodePath(prefix+str(sk.get_bone_name(id))));tracks[id]=tr
	var root_track:=clip.add_track(Animation.TYPE_POSITION_3D);clip.track_set_path(root_track,NodePath(prefix+"root"))
	var n:=maxi(24,ceili(duration*60.))
	var strike:=sk.find_bone("FR_hoof" if who=="stiffles" else "BR_hoof")
	var peak:=0.
	var support_error:=0.
	for i in n+1:
		var t:=float(i)/n
		sample(who,t)
		var at:=duration*t
		for id in ids:clip.rotation_track_insert_key(tracks[id],at,sk.get_bone_pose_rotation(id).normalized())
		clip.position_track_insert_key(root_track,at,sk.get_bone_pose_position(sk.find_bone("root")))
		var delta:=sk.get_bone_global_pose(strike).origin-pose_glob[strike].origin
		peak=maxf(peak,delta.z*(1. if who=="stiffles" else -1.))
		for leg in LEGS:
			var idx:=sk.find_bone(leg+"_hoof")
			if idx!=strike:support_error=maxf(support_error,sk.get_bone_global_pose(idx).origin.distance_to(pose_glob[idx].origin))
	reset_pose()
	print("COMBAT HERO ",who," native strike travel=",peak," support error=",support_error," tracks=",clip.get_track_count())
	assert(peak>.12 and support_error<.11)
	return clip

func run()->void:
	var PetScript=load("res://scripts/pet.gd")
	for spec in Characters.STARTERS:
		var who:String=spec.model
		if who not in ["stiffles","larry"]:continue
		var pet=PetScript.new();pet.setup(spec,"p1_");root.add_child(pet);pet.set_physics_process(false)
		var lib:=AnimationLibrary.new()
		lib.add_animation("hoof_jab" if who=="stiffles" else "mule_kick",bake(pet,who,.52 if who=="stiffles" else .66))
		var err:=ResourceSaver.save(lib,"res://animations/combat/"+who+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:push_error(str(err));quit(1);return
		pet.free()
	print("COMBAT HERO STRIKE AUTHORING COMPLETE")
	quit(0)
