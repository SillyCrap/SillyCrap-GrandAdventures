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

static func reply_target(p:Node3D,actor:Node3D)->bool:
	if not _near(p,actor,3.8):return false
	if actor.is_in_group("pet"):return sparring(p,actor,3.8)
	if not actor.has_method("combat_camera_threat"):return false
	return actor.combat_camera_threat(p,false) and admitted(p) and clear_aim(p,actor)

## Requested footwork and partner assists use eligible actors in this
## player's own fight. Never promote the local camera or a bystander.
static func nearest(p:Node3D)->Node3D:
	var best:Node3D
	var best_sq := 7.5*7.5
	for actor in p.get_tree().get_nodes_in_group("combat_camera_threat"):
		if not actor is Node3D or not _near(p,actor,7.5):continue
		var gap := p.global_position.distance_squared_to(actor.global_position)
		if gap >= best_sq or not actor.has_method("combat_camera_threat") or not actor.combat_camera_threat(p,false):continue
		if not clear_aim(p,actor):continue
		best = actor
		best_sq = gap
	return best

static func guest_hint(p:Node3D)->bool:
	if not p.puppet or not p.is_inside_tree():return false
	var main := p.get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(main) or not main.guest:return false
	for actor in p.get_tree().get_nodes_in_group("combat_camera_threat"):
		if actor.has_method("combat_camera_threat") and _near(p,actor,12.) and actor.combat_camera_threat(p,true):return true
	return is_instance_valid(p.combat_aggressor()) and _near(p,p.combat_aggressor(),12.)

## An explicit strike or guard may start a friendly exchange before the
## first hit. This never joins an encounter, suppresses an offer or aims a
## camera. Only an actual contact can set combat_aggressor.
static func _seat_ok(p:Node3D,main:Node)->bool:
	if not is_instance_valid(p) or not p.is_visible_in_tree() or not Specials.authoritative_player(p,main):return false
	if p.menu_input_blocked or not p.can_return_to_checkpoint() or p.dozing or p.celebrating or p._on_ride_surface(p) or (p.rig and p.rig.ragdolling):return false
	for seat in main.players:
		if seat.pet!=p:continue
		if main.has_method("menu_for") and main.menu_for(seat.slot)!=null:return false
		if main.has_method("dungeon_has_visit") and main.dungeon_has_visit(seat.slot):return false
		if seat.remote and (not is_instance_valid(main.net) or not main.net.snow_remote_ready(seat.slot)):return false
		return true
	return false

static func sparring(p:Node3D,other:Node3D=null,reach:=4.5)->bool:
	if not is_instance_valid(p) or not p.is_inside_tree():return false
	var main := p.get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(main) or main.get("in_cutscene")==true or main.players.size()<2 or not _seat_ok(p,main):return false
	for seat in main.players:
		var peer:Node3D = seat.pet
		if other!=null and peer!=other:continue
		if _near(p,peer,reach) and _seat_ok(peer,main) and preload("res://scripts/combat/soft_focus.gd")._sight(p,peer):return true
	return false

static func can_request(p:Node3D)->bool:
	return admitted(p) or sparring(p)

## An assisting fighter can line up across a teammate. The separate physical
## sweep still collides with that teammate and cannot hit through a wall.
static func clear_aim(p:Node3D,actor:Node3D)->bool:
	var main:=p.get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(main):return false
	var omit:Array[RID]=[]
	for seat in main.players:
		if is_instance_valid(seat.pet) and seat.pet is CollisionObject3D:omit.append(seat.pet.get_rid())
	if actor is CollisionObject3D:omit.append(actor.get_rid())
	var h:=Vector3.UP*.65
	var q:=PhysicsRayQueryParameters3D.create(p.global_position+h,actor.global_position+h,1,omit)
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
