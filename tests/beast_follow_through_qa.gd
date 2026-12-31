extends SceneTree
## Check the engine's final visual pose during a frozen weapon sweep and
## confirm that Skeleton3D restores the underlying pose after the modifier.
const LAYER:=preload("res://scripts/visual/beast_follow_through.gd")
const NIU:=preload("res://scripts/story/niu_capture_motion_contract.gd")
const BASE:="res://assets/models/dimension_capture/beasts/"
const CASES:=[
	{"id":"niu_hu_crushing_chasm","source":"locomotion/niu_hu_crushing_chasm_locomotion.gltf","library":"motion_review/niu_combat_motion_review.tres",
		"manifest":"motion_review/niu_review_motion_manifest.json","libname":"NiuhuReview",
		"joint":"ear.L","fixed":["fore_paw.L","fore_paw.R","jaw"]},
	{"id":"tusker_boar_demon_fengxi","source":"rig/tusker_boar_demon_fengxi_rig.gltf","library":"motion_review/fengxi_grounded_motion_review.tres",
		"manifest":"motion_review/fengxi_review_motion_manifest.json","libname":"FengxiReview",
		"joint":"harness_chain.L","fixed":["tusk.L","tusk.R","fore_hoof.L"]},
	{"id":"shadow_wing_crane_xianhe","source":"rig/shadow_wing_crane_xianhe_motion.gltf","library":"motion_review/xianhe_hover_combat_motion_review.tres",
		"manifest":"motion_review/xianhe_hover_motion_manifest.json","libname":"XianheReview",
		"joint":"crest_tip","fixed":["upper_beak","lower_beak","primary_feather_01.L","primary_feather_02.R"]},
	{"id":"phantom_blizzard_fox","source":"rig/phantom_blizzard_fox_rig.gltf","library":"motion_review/huli_jing_phantom_combat_motion_review.tres",
		"manifest":"motion_review/huli_jing_phantom_motion_manifest.json","libname":"HuliReview",
		"joint":"tail_outer_high_03","fixed":["jaw","tail_right_high_04"]},
	{"id":"thunderhorn_bellwraith","source":"rig/thunderhorn_bellwraith_motion.gltf","library":"motion_review/yang_yanguai_talisman_motion_review.tres",
		"manifest":"motion_review/yang_yanguai_motion_manifest.json","libname":"YangReview",
		"joint":"tail_base","fixed":["head","fore_near_hoof","fore_far_hoof"]}
]
var passed:=0
var failed:=0
var captured:Dictionary={}

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,what:String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(what)

func record(sk:Skeleton3D, indices:Array) -> void:
	for index in indices:captured[index]=sk.get_bone_global_pose(index)

func sample(anim:AnimationPlayer, sk:Skeleton3D, key:String, t:float, joint:int, fixed:Array) -> float:
	anim.play(key)
	anim.seek(t,true)
	anim.pause()
	sk.force_update_all_bone_transforms()
	var original:=sk.get_bone_global_pose(joint)
	var before:Dictionary={}
	for i in fixed:before[i]=sk.get_bone_global_pose(i)
	captured.clear()
	sk.advance(1./60.)
	await process_frame
	if not captured.has(joint):
		check(false,"missing rendered pose "+key)
		return -1.
	var preserved:=true
	for i in fixed:
		if not before[i].is_equal_approx(captured[i]):preserved=false
	check(preserved,key+" retains contact bones")
	check(sk.get_bone_global_pose(joint).is_equal_approx(original),key+" restores authored source pose")
	var a:=original.basis.get_rotation_quaternion()
	var b:Quaternion=captured[joint].basis.get_rotation_quaternion()
	return a.angle_to(b)

func beast(spec:Dictionary) -> void:
	var base:=BASE+str(spec.id)+"/"
	var source:Node3D=load(base+spec.source).instantiate()
	root.add_child(source)
	var sk:Skeleton3D=source.find_children("*","Skeleton3D",true,false)[0]
	var anim:AnimationPlayer=source.find_children("*","AnimationPlayer",true,false)[0]
	var lib:AnimationLibrary=load(base+spec.library)
	anim.add_animation_library(spec.libname,lib)
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(base+spec.manifest))
	var roles:Dictionary=NIU.inspect(source,manifest).roles if spec.libname=="NiuhuReview" else manifest.roles
	var layer=LAYER.attach(sk,anim,spec.id,roles)
	check(layer!=null and layer==LAYER.attach(sk,anim,spec.id,roles),"one modifier per "+spec.id)
	check(layer.cues.size()>=4,"attack, recoil, yield and breath for "+spec.id)
	var joint:=sk.find_bone(spec.joint)
	var fixed:=[]
	for key in spec.fixed:fixed.append(sk.find_bone(key))
	check(joint>=0 and -1 not in fixed,"source joints present")
	sk.modifier_callback_mode_process=Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.skeleton_updated.connect(record.bind(sk,[joint]+fixed))
	await process_frame
	var peak:=0.
	for key in layer.cues:
		var cue:Vector2=layer.cues[key]
		var length:=anim.get_animation(key).length
		var still:=await sample(anim,sk,key,cue.x-.01,joint,fixed)
		var first:=await sample(anim,sk,key,cue.x+.06,joint,fixed)
		var response:=await sample(anim,sk,key,cue.x+.12,joint,fixed)
		var settled:=await sample(anim,sk,key,length,joint,fixed)
		var replay:=await sample(anim,sk,key,cue.x+.12,joint,fixed)
		peak=maxf(peak,maxf(first,response))
		check(still>=0. and still<.002 and settled>=0. and settled<.002,key+" clean lead and finish")
		check(maxf(response,first)>.006 and maxf(response,first)<.65,key+" visible bounded response")
		check(absf(response-replay)<.002,key+" stable repeated seek")
	print(spec.id," ",layer.cues.size()," cues, max sampled swing ",rad_to_deg(peak)," degrees")
	source.free()

func run() -> void:
	for spec in CASES:await beast(spec)
	print("BEAST FOLLOW THROUGH ",passed,"/",passed+failed)
	quit(1 if failed else 0)
