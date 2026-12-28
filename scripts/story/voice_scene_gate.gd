extends RefCounted
const OPENING := preload("res://scripts/opening_chapter_state.gd")
## Queen completion is the actual authoritative transition to MAYOR.
## Legacy adventures have no new opening to complete. Dormant and unknown
## stages remain closed; never infer progress from geography or UI text.
static func quest_narration_stage_ready(chapter)->bool:
	return chapter!=null and chapter.stage() in [OPENING.LEGACY,OPENING.MAYOR,OPENING.JOURNEY,OPENING.REVEAL,OPENING.COMPLETE]

## A guest's local Game singleton does not own the host chapter.
## Unknown/unreceived and disconnected sessions remain closed.
static func quest_narration_ready(main:Node,chapter)->bool:
	if not is_instance_valid(main):return false
	if "guest" in main and main.get("guest")==true:
		var net=main.get("net") if "net" in main else null
		return is_instance_valid(net) and "guest_quest_narration_ready" in net and net.get("guest_quest_narration_ready")==true
	return quest_narration_stage_ready(chapter)

## All actual cinematic owners use global scene flag or a private active
## camera different from the player's normal camera. No gameplay mutation.
static func cinematic(main:Node)->bool:
	if not is_instance_valid(main):return true
	if "in_cutscene" in main and main.get("in_cutscene")==true:return true
	var opening=main.get_node_or_null("OpeningCinematics")
	if is_instance_valid(opening) and int(opening.get("token"))>0:return true
	var net=main.get("net") if "net" in main else null
	if is_instance_valid(net):
		if "_opening_stage_cover" in net and is_instance_valid(net.get("_opening_stage_cover")):return true
		var projection=net.get("_opening_view") if "_opening_view" in net else null
		if is_instance_valid(projection) and int(projection.get("token"))>0:return true
	if not "players" in main:return false
	for pl in main.players:
		if pl.remote or pl.leaving:continue
		var pet=pl.pet
		var control=pl.cam if "cam" in pl else null
		# Camera ownership is authoritative even if global cutscene false.
		if "vp" in pl and is_instance_valid(pl.vp) and is_instance_valid(control) and is_instance_valid(control.cam):
			var current=pl.vp.get_camera_3d()
			if is_instance_valid(current) and current!=control.cam:return true
		if is_instance_valid(pet):
			for key in ["dolphin_ride","jade_cart_ride","jade_incline_ride","opening_cinematic_token","opening_lan_view","opening_lan_hold","mansion_entry_cinematic","mansion_entry_view","ferry_fare_denial"]:
				if pet.has_meta(key):return true
		if is_instance_valid(control) and "_ride" in control and is_instance_valid(control._ride):return true
	return false
