extends Npc
## Named, nonblocking dimensional information guides. Scoped estate verification passed;
## assembled-world device and co-op regression still required.
const PLAN=preload("res://scripts/rider_waite_guide_plan.gd")
const MARTY=preload("res://scripts/story/marty_disturbance_state.gd")
const QUEST_SEATS=preload("res://scripts/quest_carrier_seats.gd")
const DOC_RUNTIME=preload("res://scripts/jui_conversion_runtime.gd")
var spec:Dictionary={}
var line_index:=0
var last_visitor_id:=0
var entry_work_next:=-1.0

static func install(folk_node:Node)->Array[Npc]:
	var installed:Array[Npc]=[]
	if folk_node==null or folk_node.main==null or folk_node.main.level==null:return installed
	var manor:Node3D=folk_node.main.level.get_node_or_null("ScaryMansion")
	if manor==null:return installed
	var actor_script:=load("res://scripts/rider_waite_guides_actor.gd")
	for row:Dictionary in PLAN.SPECS:
		if folk_node.by_name.has(row.name):continue
		var source_path:=PLAN.exact_model_path(row)
		if not ResourceLoader.exists(source_path):
			push_warning("Exact Rider–Waite guide model missing; no replacement: "+String(row.id));continue
		# Exact authored variant only. Stage no stock stand-in if asset is unavailable.
		var guide=actor_script.new()
		var at:=manor.to_global(row.local)
		guide.setup({"name":row.name,"role":PLAN.ROLE,"model":row.model,"model_ext":"gltf",
			"height":row.height,"at":at,"voice":"","speed":0.,"roam":0.,"face":0.,"vary":false},folk_node)
		# Verify setup really instantiated the exact scene/clip trio before registration.
		if not guide.stream_visual and (guide.model==null or guide.model.scene_file_path!=source_path or guide.anim==null 				or not guide.anim.has_animation("idle") or not guide.anim.has_animation("fidget") 				or not guide.anim.has_animation("mouth_gesture")):
			guide.free();push_warning("Rider–Waite exact guide scene or clips unavailable: "+String(row.id));continue
		guide.on_visual_ready(func(m):
			if m.scene_file_path!=source_path or not is_instance_valid(guide.anim) or not guide.anim.has_animation("idle") or not guide.anim.has_animation("fidget") or not guide.anim.has_animation("mouth_gesture"):
				guide.model_root.hide()
				guide.set_meta("guide_visual_invalid",true)
				push_warning("Exact dimensional guide clip validation failed: "+String(row.id))
			else:guide.remove_meta("guide_visual_invalid"))
		guide.spec=row.duplicate(true)
		guide.name=String(row.id)
		guide.set_meta("stable_character_id",row.id)
		guide.set_meta("character_alias",row.alias)
		guide.collision_layer=0 # preserve the path for all player characters, retain terrain contact
		folk_node.add_child(guide)
		folk_node.all.append(guide) # append only, preserving all existing co-op snapshot indices
		folk_node.by_name[row.name]=guide
		installed.append(guide)
	return installed

func _think(_dt:float)->Vector3:
	# Stationed dimensional information guides; no unverified sliding or generic walk.
	state="idle"
	if has_meta("guide_visual_invalid"):return Vector3.ZERO
	# Before the first real entrance scene, work at the actual instrument
	# station; when the director takes its second overhead shot, recognize
	# and turn toward the actual selected player. Existing dialogue and
	# conversion interactions resume afterward, unchanged.
	var entry=get_tree().get_first_node_in_group("mansion_entry_controller")
	if is_instance_valid(entry):
		var look:Vector3=entry.guide_look(self)
		if look.is_finite():
			var to:=look-global_position
			if to.length_squared()>.001:facing=atan2(to.x,to.z)
			if entry.guide_working() and is_instance_valid(anim) and anim.has_animation("fidget") and clock>=entry_work_next:
				hold("fidget",anim.get_animation("fidget").length)
				entry_work_next=clock+anim.get_animation("fidget").length+2.6
			return Vector3.ZERO
	var visitor:=_nearest_pet(PLAN.TALK_RANGE)
	if visitor==null:
		last_visitor_id=0;return Vector3.ZERO
	var to_visitor:=visitor.global_position-global_position
	facing=atan2(to_visitor.x,to_visitor.z)
	var already_greeted:bool=last_visitor_id==visitor.get_instance_id()
	if PLAN.offer(to_visitor.length(),already_greeted,speech.speaking(),clock,next_line):
		var before:int=speech.revision
		var text:=PLAN.line(spec,line_index)
		if spec.id==MARTY.MARTY_ID:
			var campaign=get_tree().root.get_node_or_null("Main")
			var owner:=QUEST_SEATS.owner(campaign,visitor) if is_instance_valid(campaign) and campaign.get("players") is Array else 0
			if owner>0:text=MARTY.dialogue_for(Game.marty_disturbance.row(owner).stage,line_index,Game.marty_disturbance.row(owner).stabilized_ids)
		elif spec.id==DOC_RUNTIME.DOC_ID:
			var campaign=get_tree().root.get_node_or_null("Main")
			var owner:=QUEST_SEATS.owner(campaign,visitor) if is_instance_valid(campaign) and campaign.get("players") is Array else 0
			if owner>0 and not Game.jui_conversions.installed_tools().is_empty():
				text=DOC_RUNTIME.DOC_ACCESS if Game.jui_conversions.personal_machine_access(owner) else DOC_RUNTIME.DOC_DENIED
		say(text,true)
		if speech.revision>before:
			line_index+=1
			last_visitor_id=visitor.get_instance_id()
			# Source-specific mouth gesture only; no lip-sync or synthetic voice assumption.
			hold("mouth_gesture",anim.get_animation("mouth_gesture").length)
	return Vector3.ZERO

func _animate(dt:float)->void:
	# Idle/fidget/mouth are real rig clips. Suppress generic root bob/squash for these guides.
	_drive_anim(0.,dt)
	model_root.rotation=Vector3(0.,lerp_angle(model_root.rotation.y,facing,minf(1.,dt*6.)),0.)
	model_root.position.y=0.
	model_root.scale=Vector3.ONE
