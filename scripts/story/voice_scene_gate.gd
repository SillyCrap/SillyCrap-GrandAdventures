extends RefCounted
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
			for key in ["dolphin_ride","jade_cart_ride","jade_incline_ride","opening_cinematic_token","opening_lan_view","opening_lan_hold","ferry_fare_denial"]:
				if pet.has_meta(key):return true
		if is_instance_valid(control) and "_ride" in control and is_instance_valid(control._ride):return true
	return false
