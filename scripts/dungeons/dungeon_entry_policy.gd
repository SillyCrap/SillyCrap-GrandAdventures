extends RefCounted
## Host-owned, reusable eligibility and native physical gate/pad inspection.
## No movement, checkpoint mutation, scene creation or network RPC here.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const BODY_MASK:=1|8|(1<<22) # follows existing gate rehearsal body policy
const FLOOR_MASK:=1
const MAX_FRONT:=1.9
const FLOOR_RADIUS:=.44
const CLEAR_RADIUS:=.59
const CLEAR_HEIGHT:=1.90
const MAX_FLOOR_STEP:=.18
const MIN_NORMAL_Y:=.78
const LANDING_SAMPLES: Array[Vector2] = [
	Vector2.ZERO,Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1),
	Vector2(.7071,.7071),Vector2(-.7071,.7071),Vector2(.7071,-.7071),Vector2(-.7071,-.7071)
]

static func live_host(main: Node)->bool:
	return is_instance_valid(main) and main.is_inside_tree() and not main.get_tree().paused and main.has_method("is_playing") and main.is_playing() and not main.guest and not main.in_cutscene

static func _eligible(main:Node,slot:int,remote:bool)->CharacterBody3D:
	if not live_host(main) or slot<1 or slot>5 or not main.has_method("player") or not main.has_method("menu_for"):return null
	var pl=main.player(slot)
	if pl==null or bool(pl.remote)!=remote or bool(pl.leaving) or main.menu_for(slot)!=null:return null
	var p=pl.pet as CharacterBody3D
	if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible or not p.global_position.is_finite():return null
	if not p.controlled or p.puppet or p.fainted or p.death_active or p.roster_dormant or p.dozing or p.bubble_visit or p.frozen or p.menu_input_blocked:return null
	if not p.can_return_to_checkpoint() or p._on_ride_surface(p):return null
	# No interaction during individual native ride/camera/cinematic leases.
	for meta_key in ["dolphin_ride","jade_cart_ride","jade_incline_ride","opening_cinematic_token","opening_lan_view","opening_lan_hold","ferry_fare_denial"]:
		if p.has_meta(meta_key):return null
	if "cam" in pl and "vp" in pl:
		var camera=pl.cam
		if is_instance_valid(camera) and is_instance_valid(pl.vp) and is_instance_valid(camera.cam):
			var current=pl.vp.get_camera_3d()
			if is_instance_valid(current) and current!=camera.cam:return null
	return p

static func local_actor(main:Node,slot:int)->CharacterBody3D:
	return _eligible(main,slot,false)

## This accepts ONLY an authenticated sender from the future host RPC or
## existing host input dispatcher. Never read a client-supplied seat index.
## There is no new RPC in this source slice; guest parity is still pending.
static func authenticated_remote_slot(main:Node,transport_sender:int)->int:
	if not live_host(main) or transport_sender<=1 or not "net" in main:return 0
	var net=main.net
	if not is_instance_valid(net) or net.mode!=1 or not net.guests.has(transport_sender):return 0
	var entry:Dictionary=net.guests[transport_sender]
	if bool(entry.get("blocked",true)):return 0
	var slot:=int(entry.get("slot",0))
	var p:=_eligible(main,slot,true)
	if p==null or not net.has_method("quest_remote_owner") or not net.quest_remote_owner(slot,p):return 0
	return slot

static func actor_for_admitted_remote(main:Node,transport_sender:int)->CharacterBody3D:
	var slot:=authenticated_remote_slot(main,transport_sender)
	if slot==0:return null
	return _eligible(main,slot,true)

## The face normal is local +Z. A fresh deliberate input is consumed by
## the future entry dispatcher, and range/line-of-sight is rechecked here.
## The aperture never receives collision and cannot scoop up an actor
## from behind a wall, across elevations, or through a camera.
static func in_front(gate:Node3D,p:CharacterBody3D,opening:Vector2)->bool:
	if not is_instance_valid(gate) or not gate.is_inside_tree() or not is_instance_valid(p) or not p.is_inside_tree() or not opening.is_finite():return false
	if p.get_world_3d()!=gate.get_world_3d() or not p.is_on_floor():return false
	var local:=gate.to_local(p.global_position)
	if absf(local.x)>opening.x*.50+.10 or local.z<.18 or local.z>MAX_FRONT or absf(local.y)>.85:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.68,gate.to_global(Vector3(0.,minf(.90,opening.y*.4),.03)),BODY_MASK,[p.get_rid()])
	return gate.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Validate a marker on the actual native floor, 9 support rays and an
## upright physical body envelope. Reject gaps, slopes, floating markers,
## rocks, rails, props and other bodies rather than inventing new ground.
## This is a conservative initial two-hero envelope, not a roster-wide
## fit proof. Survey/future dungeon authoring must also verify both heroes'
## actual colliders and safe traversal before enabling the site.
static func inspect_landing(marker:Node3D,exclude:Array[RID]=[])->Dictionary:
	if not is_instance_valid(marker) or not marker.is_inside_tree() or not marker.global_position.is_finite():return {}
	var space:=marker.get_world_3d().direct_space_state
	var at:=marker.global_position
	var center:=Vector3.INF
	for sample:Vector2 in LANDING_SAMPLES:
		var point:=at+Vector3(sample.x*FLOOR_RADIUS,0.,sample.y*FLOOR_RADIUS)
		var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.70,point-Vector3.UP*.65,FLOOR_MASK,exclude)
		var hit:=space.intersect_ray(query)
		if hit.is_empty() or hit.normal.y<MIN_NORMAL_Y or absf(hit.position.y-at.y)>.45:return {}
		if not center.is_finite():center=hit.position
		if absf(hit.position.y-center.y)>MAX_FLOOR_STEP:return {}
	if not center.is_finite():return {}
	var capsule:=CapsuleShape3D.new()
	capsule.radius=CLEAR_RADIUS;capsule.height=CLEAR_HEIGHT
	var shape_query:=PhysicsShapeQueryParameters3D.new()
	shape_query.shape=capsule
	shape_query.collision_mask=BODY_MASK
	shape_query.exclude=exclude
	# Narrow clearance above floor, not the pet's spawn transform.
	shape_query.transform=Transform3D(Basis.IDENTITY,center+Vector3.UP*(CLEAR_HEIGHT*.5+.04))
	if not space.intersect_shape(shape_query,1).is_empty():return {}
	return {"floor":center,"marker":at,"yaw":marker.global_rotation.y,"support_samples":LANDING_SAMPLES.size()}

static func face_clear(gate:Node3D,landing:Dictionary,opening:Vector2,exclude:Array[RID]=[])->bool:
	if not is_instance_valid(gate) or not gate.is_inside_tree() or landing.is_empty():return false
	var floor_point:Vector3=landing.get("floor",Vector3.INF)
	if not floor_point.is_finite():return false
	var local:=gate.to_local(floor_point)
	# The return sits on the original safe front side, not behind a tear.
	if local.z<.45 or local.z>3.8 or absf(local.x)>opening.x*.55 or absf(local.y)>.60:return false
	var query:=PhysicsRayQueryParameters3D.create(floor_point+Vector3.UP*.68,gate.to_global(Vector3(0.,minf(.90,opening.y*.4),.03)),BODY_MASK,exclude)
	return gate.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
