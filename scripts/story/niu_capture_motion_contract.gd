extends RefCounted
## Review-only native motion readiness audit. No campaign entry, battle,
## damage, capture or saved ownership API. The manifest must be trusted
## authoring data supplied with an actual Niu Hu motion derivative, never
## a guest request. Current source locomotion is intentionally insufficient.
const PREFIX: String = "res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/"
const CURRENT_SOURCE: String = PREFIX+"locomotion/niu_hu_crushing_chasm_locomotion.gltf"
const ROLES: Array[String] = ["idle","ready","walk","attack","recoil","yield","stabilize"]
const EVENTS: Dictionary = {
	"attack":["telegraph","commit","contact_on","contact_off","recover"],
	"recoil":["recoil_peak","settle"],
	"yield":["yield_begin","yield_hold"],
	"stabilize":["device_contact","seal_complete"]
}

static func current_preview()->Dictionary:
	return {"clips":{"idle":"Niu Hu — Idle Breathing","ready":"Niu Hu — Grounded Ready Transition","walk":"Niu Hu — Contact Walk Preview"},"markers":{}}

static func _clip_key(player: AnimationPlayer, requested: String)->String:
	var matches: Array[String]=[]
	for key: String in player.get_animation_list():
		if key==requested or key.ends_with("/"+requested):matches.append(key)
	return matches[0] if matches.size()==1 else ""

static func _native_moving_bone_count(player: AnimationPlayer, skeleton: Skeleton3D, clip:Animation)->int:
	var anim_root: Node=player.get_node_or_null(player.root_node)
	if anim_root==null:return 0
	var moving:Dictionary={}
	for index:int in clip.get_track_count():
		if clip.track_get_type(index)!=Animation.TYPE_ROTATION_3D and clip.track_get_type(index)!=Animation.TYPE_POSITION_3D:continue
		var node_path:NodePath=clip.track_get_path(index)
		if node_path.get_subname_count()!=1:continue
		var target:Node=anim_root.get_node_or_null(NodePath(node_path.get_concatenated_names()))
		var bone:StringName=node_path.get_subname(0)
		if target!=skeleton or skeleton.find_bone(bone)<0 or clip.track_get_key_count(index)<2:continue
		var initial:Variant=clip.track_get_key_value(index,0)
		for k:int in range(1,clip.track_get_key_count(index)):
			var sample:Variant=clip.track_get_key_value(index,k)
			var changing:bool=false
			if initial is Vector3 and sample is Vector3:changing=initial.distance_to(sample)>.00001
			elif initial is Quaternion and sample is Quaternion:changing=initial.angle_to(sample)>.00001
			if changing:
				moving[bone]=true;break
	return moving.size()

static func inspect(model:Node3D, manifest:Dictionary)->Dictionary:
	var audit:Dictionary={"ready":false,"issues":[],"roles":{}}
	if not is_instance_valid(model) or not model.scene_file_path.begins_with(PREFIX) or not model.scene_file_path.ends_with(".gltf"):
		audit.issues.append("Missing authentic Niu Hu source scene");return audit
	var players:Array[Node]=model.find_children("*","AnimationPlayer",true,false)
	var skeletons:Array[Node]=model.find_children("*","Skeleton3D",true,false)
	if players.size()!=1 or skeletons.size()!=1:
		audit.issues.append("Expected one native AnimationPlayer and Skeleton3D");return audit
	var player:=players[0] as AnimationPlayer
	var skeleton:=skeletons[0] as Skeleton3D
	audit.available=Array(player.get_animation_list())
	audit.bone_count=skeleton.get_bone_count()
	var clips:Variant=manifest.get("clips",{})
	var markers:Variant=manifest.get("markers",{})
	if not clips is Dictionary or not markers is Dictionary:
		audit.issues.append("Malformed authoring manifest");return audit
	var used:Dictionary={}
	for role:String in ROLES:
		var requested:Variant=clips.get(role,"")
		if not requested is String or requested.is_empty():
			audit.issues.append("Missing explicit authored "+role+" clip");continue
		# No source preview may be silently renamed as a gameplay contact,
		# recoil, yield or stabilization animation. Native locomotion previews
		# are allowed ONLY for idle/ready/walk readiness inspection.
		if EVENTS.has(role) and requested.to_lower().contains("preview"):
			audit.issues.append("Preview is not combat motion: "+role);continue
		var key:String=_clip_key(player,requested)
		if key.is_empty() or used.has(key):
			audit.issues.append("Absent/ambiguous/reused native clip: "+role);continue
		var clip:Animation=player.get_animation(key)
		if clip==null or not is_finite(clip.length) or clip.length<=0.0:
			audit.issues.append("Invalid native duration: "+role);continue
		var moving:int=_native_moving_bone_count(player,skeleton,clip)
		if moving<1:
			audit.issues.append("No changing native skeleton channel: "+role);continue
		used[key]=true
		var item:Dictionary={"clip":key,"seconds":clip.length,"moving_bones":moving}
		if EVENTS.has(role):
			var expected:Array=EVENTS[role]
			var supplied:Variant=markers.get(role,[])
			if not supplied is Array or supplied.size()!=expected.size():
				audit.issues.append("Incomplete explicit animation marker timeline: "+role);continue
			var last:float=-1.0;var valid:bool=true
			for n:int in expected.size():
				var mark:Variant=supplied[n]
				if not mark is Array or mark.size()!=2 or mark[0]!=expected[n] or not (mark[1] is float or mark[1] is int):
					valid=false;break
				var seconds:float=float(mark[1])
				if not is_finite(seconds) or seconds<0.0 or seconds>clip.length or seconds<=last:
					valid=false;break
				last=seconds
			if not valid:
				audit.issues.append("Malformed/out-of-order animation event timeline: "+role);continue
			item.markers=supplied.duplicate(true)
		audit.roles[role]=item
	audit.ready=audit.issues.is_empty() and audit.roles.size()==ROLES.size()
	return audit
