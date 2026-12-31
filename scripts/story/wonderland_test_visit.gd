extends Node
## Temporary opt-in local access to Claude's real authored Wonderland.
## Replace this adapter when the physical hollow tree/root/teapot is ready.
## No ordinary world insertion, terrain edit, checkpoint, reward or network.
const WORLD_PATH := "res://scripts/world/wonderland.gd"
const ASSETS := "res://assets/models/wonderland/"
const META := &"wonderland_preview_owner"
var main: Node
var session: Node
var realm: Node3D
var actor: Pet
var seat
var return_at := Vector3.INF
var return_facing := Vector3.FORWARD
var landing := Vector3.INF
var old_environment: Environment
var old_mask: int
var old_layers := {}
var slot := 0
var lit := 0

func active() -> bool:
	return is_instance_valid(realm) and slot>0

func owns(p: Node) -> bool:
	return active() and is_instance_valid(actor) and p==actor and is_instance_valid(main) and main.player(slot)==seat and seat.pet==p and not seat.leaving

func _solid_surface(p: Pet) -> bool:
	var q:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.6,p.global_position-Vector3.UP*.8,1,[p.get_rid()])
	var hit:=p.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.normal.y>=.60 and hit.collider is StaticBody3D and not hit.collider is AnimatableBody3D

func _slab_landing(world: Script) -> Vector3:
	if not ResourceLoader.exists(ASSETS+"slab_solid.res"):return Vector3.INF
	var shape = load(ASSETS+"slab_solid.res")
	if not shape is ConcavePolygonShape3D:return Vector3.INF
	var f:PackedVector3Array=shape.get_faces()
	var mesh:=TriangleMesh.new()
	mesh.create_from_faces(f)
	# The exact slab's geometric centre happens to be a sharp triangle.
	# Survey a wide, level patch on its authentic top for both body types.
	for center in [Vector3(-4,31,2),Vector3(-6,31,-4),Vector3(0,31,-4)]:
		var hit:=mesh.intersect_segment(center+Vector3.UP*9,center-Vector3.UP*8)
		if hit.is_empty() or hit.normal.y<.70:continue
		var good:=true
		for dx in [-.55,0.,.55]:
			for dz in [-.55,0.,.55]:
				var at:Vector3=center+Vector3(dx,0,dz)
				var edge:=mesh.intersect_segment(at+Vector3.UP*9,at-Vector3.UP*8)
				if edge.is_empty() or absf(edge.position.y-hit.position.y)>.28 or edge.normal.y<.55:good=false
		if good:return world.HERE+hit.position+Vector3.UP*.36
	return Vector3.INF

func enter(owner:Node, dev:Node, who:int) -> String:
	if active():return "Another local player is already testing Wonderland."
	main=owner;session=dev
	if not is_instance_valid(main) or main.guest or not main.is_playing() or main.in_cutscene or main.world_stream_decision.get("stream",false) or is_instance_valid(main.world_stream_host):
		return "Wonderland preview requires an ordinary offline adventure."
	var pl=main.player(who)
	if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not is_instance_valid(pl.cam) or not is_instance_valid(pl.cam.cam):
		return "No available local player."
	var p:Pet=pl.pet
	if not p.can_return_to_checkpoint() or not p.is_on_floor() or Pet._on_ride_surface(p) or not _solid_surface(p) or main.ferry_input_blocked(who):
		return "Stand still on solid ground before visiting Wonderland."
	if main.dungeon_has_visit(who) or p.has_meta("dev_encounter_practice") or p.has_meta("niu_mirror_review") or p.has_meta("fengxi_mirror_review") or p.has_meta("xianhe_mirror_review"):
		return "Return from the current encounter first."
	if main.get_node("/root/Game").tarot_progression.active_encounter_card(who)>0:return "Finish the active Tarot encounter first."
	if not ResourceLoader.exists(WORLD_PATH):return "Wonderland's authored scene is not present."
	var world:Script=load(WORLD_PATH)
	if world==null or not world.can_instantiate():return "Wonderland failed to prepare."
	landing=_slab_landing(world)
	if not landing.is_finite():return "The authentic slab has no safe arrival. No movement made."
	# Mount the authored scene at its exact original HERE, beneath the
	# measured terrain. Never generate a stand-in room or alter the mountain.
	realm=world.new()
	add_child(realm)
	realm.build()
	if not is_instance_valid(realm.doors) or not realm.doors.has_room("red") or not realm.doors.has_room("chess") or not realm.doors.has_room("gate"):
		realm.free();realm=null;return "The authored rooms failed to prepare. No movement made."
	actor=p;seat=pl;slot=who
	return_at=p.global_position;return_facing=p.facing
	old_environment=pl.cam.cam.environment;old_mask=pl.cam.cam.cull_mask
	# Only the visiting pet/camera sees the realm + room lamps. Preserve
	# untouched ranks and all other actors' visual layers.
	for v in p.find_children("*","VisualInstance3D",true,false):
		if v is GeometryInstance3D:
			old_layers[v.get_instance_id()]=v.layers
			v.layers=world.LAYER
	p.set_meta(META,get_instance_id())
	p.set_meta("dev_encounter_practice",true)
	pl.cam.cam.cull_mask=world.LAYER | (1<<3)
	pl.cam.cam.environment=world.air()
	session._move(seat,landing,Vector3.FORWARD)
	p.reset_physics_interpolation()
	return ""

func environment_for(p:Pet) -> Environment:
	if not owns(p):return null
	var id:String=realm.doors.where(p.global_position)
	if not id.is_empty() and realm.doors.rooms.has(id):return realm.doors.rooms[id].breath()
	return realm.air()

# The ravine's lamps and the rooms' don't shine into each other, so the visitor
# belongs to whichever they're in. Anything put on since is remembered too.
func _light(by: int) -> void:
	if by==lit:return
	lit=by
	for v in actor.find_children("*","GeometryInstance3D",true,false):
		if not old_layers.has(v.get_instance_id()):old_layers[v.get_instance_id()]=v.layers
		v.layers=by

func return_now() -> void:
	if not active():return
	var p:=actor
	if is_instance_valid(seat) and is_instance_valid(seat.cam):
		seat.cam.cam.cull_mask=old_mask
		seat.cam.cam.environment=old_environment
	if is_instance_valid(p):
		if is_instance_valid(seat) and seat.pet==p and is_instance_valid(seat.cam):session._move(seat,return_at,return_facing)
		else:p.global_position=return_at;p.velocity=Vector3.ZERO
		p.reset_physics_interpolation()
	for id in old_layers:
		var v=instance_from_id(id)
		if is_instance_valid(v):v.layers=old_layers[id]
	old_layers.clear()
	if is_instance_valid(p):
		if p.has_meta(META):p.remove_meta(META)
		if p.has_meta("dev_encounter_practice"):p.remove_meta("dev_encounter_practice")
	actor=null;seat=null;slot=0;lit=0
	if is_instance_valid(realm):
		realm.queue_free()
		remove_child(realm)
	realm=null

func _physics_process(_dt:float)->void:
	if not active():return
	if not owns(actor):
		return_now();return
	_light(realm.lit_by(actor.global_position))
	# Realm fall recovery is deliberately nonlethal, no checkpoint or save.
	# The realm knows its own bounds: the court lies below the ravine's floor,
	# and so does the well the cage goes down.
	if realm.lost(actor.global_position):
		session._move(seat,landing,Vector3.FORWARD)
		actor.reset_physics_interpolation()
