extends Node3D
## Real world owner for the physically surveyed first hidden gate. No
## guessed extra sites, no new checkpoint or portal marker on the map.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const GATE_PATH:="res://assets/models/dungeons/hidden_paifang/hidden_paifang.gltf"
const SMOKE:=preload("res://scripts/dungeons/hidden_gate_smoke_trail.gd")
const MASK:=1<<8
const HALL:="hall_of_mirrors"
var main:Node
var gates:Dictionary={}
var prior_sun_masks:Dictionary={}
var _mounting:=false
var _attempted_near:=false
var _watch:=0.0
const DISCOVERY_RADIUS:=105.0
const RELEASE_RADIUS:=160.0
const SOURCE_REVIEW_FLAG:="--experimental-hall-stream-review"

## Ordinary complete-world mode is the original verified production Hall.
## Streamed local source review is explicitly opt-in and must prove actual
## selected native providers; compiled Android/desktop packages stay closed
## until a site-specific signed profile and device proof are supplied.
static func _streamed(host:Node)->bool:
	return bool(host.world_stream_decision.get("stream",false)) or is_instance_valid(host.world_stream_host)

static func deployment_allowed(host:Node)->bool:
	if not is_instance_valid(host) or host.guest:return false
	if not _streamed(host):return true
	if OS.has_feature("template") or not SOURCE_REVIEW_FLAG in OS.get_cmdline_user_args() or not "--experimental-world-stream-select" in OS.get_cmdline_user_args():return false
	var native=host.world_stream_host
	return is_instance_valid(native) and native.admitted and not is_instance_valid(native.verified_package) and native.runtimes.size()==2 and host.world_stream_decision.get("stream",false) and native.selected_decision==host.world_stream_decision and native.selected_decision.get("mode","")=="offline_fresh" and native.selected_decision.get("seats",[])==[1,2] and native.selected_dispatch_ready()

## The exact originally surveyed portal apron must be resident before
## putting native gate meshes/steps above it. Merely having a requested
## cell is insufficient. Require actual source provider ray identity, not
## a generic world group, precomputed floor, or another independent prop.
func _stream_surface_ready(row:Dictionary)->bool:
	if not _streamed(main):return true
	if not deployment_allowed(main):return false
	var native=main.world_stream_host
	var pose:Transform3D=row.surface_world_transform
	# The complete actual stone gate/approach envelope, including the two
	# original authored stairs. Requests cold cells and waits on collision.
	if not native.sweep(pose.origin+Vector3.DOWN*.5,pose.origin+Vector3(0,0,0),5.0,7.0):return false
	var space:=get_world_3d().direct_space_state
	for local:Vector3 in [Vector3(0,0,2.5),Vector3(0,0,3.7),Vector3(-.9,0,2.5),Vector3(.9,0,2.5)]:
		var at:=pose*local
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.5,at-Vector3.UP*2.5,POLICY.FLOOR_MASK)
		var floor_hit:=space.intersect_ray(ray)
		if floor_hit.is_empty():return false
		var owned:=false
		for rt in native.runtimes:
			if rt.is_ancestor_of(floor_hit.collider) and rt.owns_ready_floor(floor_hit.collider,floor_hit.position):owned=true;break
		if not owned:return false
	return true

static func install(host:Node)->Node:
	var owner:Node3D=load("res://scripts/dungeons/dungeon_surface_owner.gd").new()
	owner.name="DungeonSurfaceOwner";owner.main=host
	host.add_child(owner)
	return owner

func _physics_process(dt:float)->void:
	if not POLICY.live_host(main) or _mounting or not deployment_allowed(main):return
	if is_instance_valid(main.net) and main.net.mode!=0:return
	_watch+=dt
	if _watch<.5:return
	_watch=0.
	var nearest:=INF
	var at:Vector3=CATALOG.approved_site(HALL).surface_world_transform.origin
	for actor in main.all_pets():
		if not is_instance_valid(actor) or not actor.controlled or actor.puppet or actor.roster_dormant:continue
		nearest=minf(nearest,actor.global_position.distance_to(at))
	if nearest>RELEASE_RADIUS:
		_attempted_near=false
		if is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(HALL) and not main.dungeon_campaign.has_visitors():main.dungeon_campaign.unmount(HALL)
		return
	if nearest<DISCOVERY_RADIUS and not gates.has(HALL) and not _attempted_near:
		if not _stream_surface_ready(CATALOG.approved_site(HALL)):return # real cold source retry
		_attempted_near=true;_mounting=true
		await mount_surveys()
		_mounting=false

func mount_surveys()->void:
	if not POLICY.live_host(main) or not deployment_allowed(main) or not is_instance_valid(main.level):return
	if is_instance_valid(main.net) and main.net.mode!=0:return
	var row:=CATALOG.approved_site(HALL)
	if row.is_empty() or not _stream_surface_ready(row):
		_attempted_near=false;return
	var surface:=Node3D.new();surface.name="HallOfMirrorsHiddenGate"
	add_child(surface);surface.global_transform=row.surface_world_transform
	var source:=load(GATE_PATH) as PackedScene
	if source==null:surface.queue_free();return
	var art:=source.instantiate() as Node3D;surface.add_child(art)
	for geo:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
		if geo.mesh!=null:geo.create_trimesh_collision()
	var gate:=Marker3D.new();gate.name="Threshold";surface.add_child(gate);gate.position=Vector3(0,.51000232,0)
	var ret:=Marker3D.new();ret.name="ReturnPad";surface.add_child(ret);ret.position=Vector3(0,89.48-row.surface_world_transform.origin.y,2.5)
	_stone_step(surface,Vector3(0,89.48-row.surface_world_transform.origin.y,2.5),Vector3(2.8,.55,1.55))
	_stone_step(surface,Vector3(0,89.32-row.surface_world_transform.origin.y,3.55),Vector3(2.8,.60,.65))
	gates[HALL]=surface
	# World native static terrain and architectural collision are resident.
	# Wait for actual physics queries before registering any entrance.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var landing:=POLICY.inspect_landing(ret)
	if not POLICY.face_clear(gate,landing,row.aperture):
		_fail(HALL,"native surface return or face blocked");return
	var approved:bool=await main.register_campaign_dungeon(HALL,surface,self,_prepare_room,_residency.bind(HALL),_view_data,true)
	if not approved:
		_fail(HALL,"native chamber registration denied");return
	var smoke:=SMOKE.new();surface.add_child(smoke)
	smoke.global_position=gate.global_position
	var anchors:=PackedVector3Array([Vector3.ZERO])
	for at:Vector3 in [Vector3(-66.5,90.81938,-533),Vector3(-74.5,92.12237,-534.5),Vector3(-80,99.85672,-545),Vector3(-87,101.16890,-552),Vector3(-91.5,98.08168,-556.5)]:
		anchors.append(smoke.to_local(at))
	smoke.configure(anchors,3821,true)

# Visible PBR stone steps extend the existing apron down the bank.
# Same physical box as the mesh: no levitation or invisible assistance.
func _stone_step(surface:Node3D,top:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new();body.collision_layer=1;surface.add_child(body)
	body.position=top-Vector3.UP*size.y*.5
	var mesh:=BoxMesh.new();mesh.size=size
	var material:=StandardMaterial3D.new()
	material.albedo_texture=load("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
	material.normal_enabled=true;material.normal_texture=load("res://assets/textures/cloud_dock_stone/footing_normal.webp")
	material.roughness=.93;material.uv1_triplanar=true;material.uv1_scale=Vector3.ONE
	mesh.material=material
	var geo:=MeshInstance3D.new();geo.mesh=mesh;body.add_child(geo)
	var shape:=BoxShape3D.new();shape.size=size
	var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider)

func _fail(id:String,reason:String)->void:
	push_warning("Dungeon site "+id+" unavailable: "+reason)
	if is_instance_valid(gates.get(id)):gates[id].queue_free()
	gates.erase(id)

func _residency(phase:String,actor:Variant,point:Vector3,id:String)->bool:
	if not is_instance_valid(main.level) or not point.is_finite():return false
	var surface:Node3D=gates.get(id)
	if not is_instance_valid(surface) or not surface.is_inside_tree():return false
	if phase=="unmount":
		# Caller proved no pending or active visitor.
		surface.queue_free();gates.erase(id);return true
	var ret:=surface.get_node_or_null("ReturnPad") as Node3D
	if ret==null:return false
	if _streamed(main):
		var native=main.world_stream_host
		if not is_instance_valid(native) or not native.admitted:return false
		# Session's immutable committed source point drives SEATS.collect and
		# the runtime additionally performs the actual seat-specific sweep.
		# No room/camera creates remote mountain interest.
		if phase=="hold":return true
		if not deployment_allowed(main) or not native.sweep(ret.global_position,ret.global_position-Vector3.UP*.7,.75,2.2,actor as CharacterBody3D):return false
	elif phase=="hold":return true # ordinary full resident world
	var exclude:Array[RID]=[]
	if is_instance_valid(actor):exclude.append(actor.get_rid())
	return not POLICY.inspect_landing(ret,exclude).is_empty()

func _prepare_room(room:Node3D)->bool:
	return _room_layers(room)

func _room_layers(room:Node3D)->bool:
	if not is_instance_valid(main.dungeon_campaign) or not main.dungeon_campaign.session.view_index.watch_room(room):return false
	var index=main.dungeon_campaign.session.view_index
	for geo:GeometryInstance3D in index.room_nodes(room,"geometry"):
		geo.layers=MASK
	for light:Light3D in index.room_nodes(room,"lights"):
		light.light_cull_mask=MASK
	return true

func _view_data(slot:int,room:Node3D)->Dictionary:
	if not is_instance_valid(room):return {}
	# Newly spawned original guardian and effect nodes inherit the same
	# chamber layer before this viewport is shown.
	if not _room_layers(room):return {}
	var index=main.dungeon_campaign.session.view_index
	var pl=main.player(slot)
	if pl==null or not is_instance_valid(pl.cam):return {}
	var lights:Array[DirectionalLight3D]=[]
	for light:DirectionalLight3D in index.directionals():
		if light.get_world_3d()!=pl.cam.cam.get_world_3d() or room.is_ancestor_of(light):continue
		if not prior_sun_masks.has(light):prior_sun_masks[light]=light.light_cull_mask
		light.light_cull_mask &= ~MASK
		lights.append(light)
	var boxes:Array[AABB]=[]
	var poses:Array=[]
	if is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.session!=null:
		for candidate in main.all_pets():
			if is_instance_valid(candidate) and main.dungeon_campaign.interior_active(candidate):poses.append(candidate)
		for actor in index.room_nodes(room,"actors"):
			if is_instance_valid(actor) and actor.visible:poses.append(actor)
	for actor in poses:
		# Generous root envelope includes ragdoll, limbs, and cosmetic
		# silhouette; a near-plane straddle suppresses screen distortion.
		var box:=AABB(actor.global_position-Vector3(3,1,3),Vector3(6,5,6))
		boxes.append(box)
	return {"complete":not lights.is_empty(),"exterior_lights":lights,"actor_bounds":boxes,"world_layer":0,"hud_layer":1,"interior_mask":MASK}

func _exit_tree()->void:
	for light in prior_sun_masks:
		if is_instance_valid(light):light.light_cull_mask=int(prior_sun_masks[light])
