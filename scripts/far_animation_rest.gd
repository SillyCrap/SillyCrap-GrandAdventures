extends RefCounted
## Only visual rig processing of an already physically resting NPC, and only
## outside its actual draw envelope. No body/shape/material/visibility changes.
const VISUAL_MODIFIER_SCRIPTS := {
	"res://scripts/face_pose.gd":true,
	"res://scripts/visual/belton_secondary_spring.gd":true,
	"res://scripts/visual/traveller_motion.gd":true,
	"res://scripts/visual/granny_motion.gd":true,
	"res://scripts/visual/alf_motion.gd":true,
	"res://scripts/visual/chef_motion.gd":true,
	"res://scripts/visual/cast_material_motion.gd":true,
	"res://scripts/visual/walter_beak_motion.gd":true,
	"res://scripts/visual/hero_ear_motion.gd":true,
}
const VISUAL_PROCESS_SCRIPTS := {"res://scripts/visual/larry_blink.gd":true}
var _resting:Dictionary={}
var _track_cache:Dictionary={} # animation resource ID -> [weak ref, visual-only, unique target names]

func _target_summary(animation:Animation)->Array:
	var id:=animation.get_instance_id()
	if _track_cache.has(id):
		var item:Array=_track_cache[id]
		if item[0].get_ref()==animation:return item
	var targets:Dictionary={}
	var safe:=true
	for i in animation.get_track_count():
		# Imported bone/morph transforms are visual. Never suspend an
		# AnimationPlayer that could fire methods, audio, animation events,
		# arbitrary value tracks, or other unclassified track kinds.
		if animation.track_get_type(i) not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D,Animation.TYPE_BLEND_SHAPE]:
			safe=false;break
		targets[String(animation.track_get_path(i).get_concatenated_names())]=true
	var row:Array=[weakref(animation),safe,targets.keys()]
	_track_cache[id]=row
	var changed:=_invalidate_track_cache.bind(id)
	if not animation.changed.is_connected(changed):animation.changed.connect(changed,CONNECT_ONE_SHOT)
	return row

func _invalidate_track_cache(id:int)->void:
	_track_cache.erase(id)
	# Any live source edit can change event eligibility; never leave a
	# stale cached classification holding a now-gameplay animation.
	resume_all()

func _inside(root:Node,target:Node)->bool:
	return is_instance_valid(target) and (target==root or root.is_ancestor_of(target))

func _safe_player(player:AnimationPlayer,visual_root:Node3D)->bool:
	if player.get_script()!=null:return false
	for sig in ["animation_started","animation_finished","animation_changed","mixer_applied","mixer_updated"]:
		if player.has_signal(sig) and not player.get_signal_connection_list(sig).is_empty():return false
	var base:=player.get_node_or_null(player.root_node)
	if not _inside(visual_root,base):return false
	for name_ in player.get_animation_list():
		var clip:=player.get_animation(name_)
		var summary:=_target_summary(clip)
		if not summary[1]:return false
		for target_path:String in summary[2]:
			var target:=base if target_path.is_empty() or target_path=="." else base.get_node_or_null(NodePath(target_path))
			if not _inside(visual_root,target) or target is CollisionObject3D or target is CollisionShape3D or target is CollisionPolygon3D or not target is Node3D:
				return false
	return true

func _safe_modifier(m:SkeletonModifier3D)->bool:
	if m.has_signal("modification_processed") and not m.get_signal_connection_list("modification_processed").is_empty():return false
	var script:Script=m.get_script()
	# Only plain modifier nodes and inspected cosmetic scripts; never a
	# physical-bone simulator, IK solver, or unclassified subclass.
	return m.get_class()=="SkeletonModifier3D" and (script==null or VISUAL_MODIFIER_SCRIPTS.has(script.resource_path))

func sleeping(owner:Node)->bool:return _resting.has(owner)

func suspend(owner:Node,visual_root:Node3D)->void:
	if _resting.has(owner) or not is_instance_valid(visual_root):return
	var rows:Array=[]
	for player:AnimationPlayer in visual_root.find_children("*","AnimationPlayer",true,false):
		if player.active and _safe_player(player,visual_root):
			rows.append([player,"active"])
			player.active=false
	for modifier:SkeletonModifier3D in visual_root.find_children("*","SkeletonModifier3D",true,false):
		if modifier.active and _safe_modifier(modifier):
			rows.append([modifier,"active"])
			modifier.active=false
	for n:Node in visual_root.find_children("*","Node",true,false):
		var script:Script=n.get_script()
		if script!=null and VISUAL_PROCESS_SCRIPTS.has(script.resource_path) and n.is_processing():
			rows.append([n,"process"])
			n.set_process(false)
	# Keep even an empty result: unknown/gameplay rigs are not rescanned every tick.
	_resting[owner]=rows
	# Weak cache entries are cleaned only when registering a new rest.
	if _track_cache.size()>512:
		for id in _track_cache.keys():
			if _track_cache[id][0].get_ref()==null:_track_cache.erase(id)

func resume(owner)->void:
	if not _resting.has(owner):return
	for row:Array in _resting[owner]:
		var n=row[0]
		if not is_instance_valid(n):continue
		if row[1]=="active":n.set("active",true)
		else:n.set_process(true)
	_resting.erase(owner)

func resume_all()->void:
	for owner in _resting.keys():resume(owner)

func prune()->void:
	for owner in _resting.keys():
		if not is_instance_valid(owner):_resting.erase(owner)

func sleeping_nodes()->int:
	var total:=0
	for row in _resting.values():total+=row.size()
	return total
