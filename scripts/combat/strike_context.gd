extends RefCounted
## Never use a local camera as combat authority. The host chooses context
## from real encounter membership or accepted incoming player contact.
static func admitted(p:Node3D)->bool:
	if not is_instance_valid(p) or not p.is_inside_tree():return false
	var main:=p.get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(main) or not Specials.authoritative_player(p,main) or main.get("in_cutscene")==true or p.menu_input_blocked or not p.can_return_to_checkpoint():return false
	var attacker:Node3D=p.combat_aggressor()
	if is_instance_valid(attacker) and Specials.authoritative_player(attacker,main) and _near(p,attacker,12.):return true
	for actor in p.get_tree().get_nodes_in_group("combat_camera_threat"):
		if actor.has_method("combat_camera_threat") and _near(p,actor,12.) and actor.combat_camera_threat(p,false):return true
	if "story" in main and is_instance_valid(main.story):
		var owner=main.story.get("checkpoint_bear")
		if owner!=null and owner.has_method("camera_threat_for") and is_instance_valid(owner.camera_threat_for(p)):return true
	return false
static func _near(p:Node3D,actor:Node3D,radius:float)->bool:
	if not is_instance_valid(actor) or actor==p or not actor.is_inside_tree() or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():return false
	var d:=actor.global_position-p.global_position
	return absf(d.y)<=2.8 and d.slide(Vector3.UP).length_squared()<radius*radius
