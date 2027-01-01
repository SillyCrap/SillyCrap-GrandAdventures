extends Node3D
## Real world owner for the physically surveyed individually surveyed hidden gates. No
## guessed extra sites, no new checkpoint or portal marker on the map.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const GATE_PATH:="res://assets/models/dungeons/hidden_paifang/hidden_paifang.gltf"
const COMPACT_GATE_PATH:="res://assets/models/dungeons/hidden_paifang/compact_paifang.gltf"
const GOLDEN_POCKET:=Vector3(264.,-216.,-174.)
const CAULDRON_RETURN:=Vector3(-7.15,7.11219120025635,-50.)
const CAULDRON_THRESHOLD_Y:=.38250494003295898
const DRAGON_SHELL:=preload("res://scripts/dungeons/dragon_highlake_recess.gd")
const WEAVER_SHELL:=preload("res://scripts/dungeons/weaver_summit_recess.gd")
const KNIVES_TRAIL:=[Vector3(-111.4,165.5,-920.5),Vector3(-112.0,165.6,-917.5),Vector3(-108.5,166.1,-914.5),Vector3(-102,167.6,-911.5),Vector3(-96,169.9,-910),Vector3(-88,172.9,-910),Vector3(-80,175.6,-910),Vector3(-72,179.2,-912)]      # (out of the hollow, up towards the saddle)
const GATE_STONE:=preload("res://scripts/dungeons/gate_stone.gd")
const SMOKE:=preload("res://scripts/dungeons/hidden_gate_smoke_trail.gd")
const PORTAL:=preload("res://scripts/dungeons/shadow_portal.gd")
# Dedicated chamber masks must not overlap existing world or per-seat
# lanes. Bee-lantis cliff lighting already owns logical layer 10 (bit9),
# so Knives uses the previously unassigned visual bit7 instead. No
# ordinary world's camera or directional light layer is changed here.
const ROOM_MASKS:={"hall_of_mirrors":1<<8,"mountain_of_knives":1<<7,"cauldron_of_reincarnation":1<<6,"weaver_maidens_loom":1<<5,"dragon_kings_vault":1<<4}
const HALL:="hall_of_mirrors"
const KNIVES:="mountain_of_knives"
const CAULDRON:="cauldron_of_reincarnation"
const WEAVER:="weaver_maidens_loom"
const DRAGON:="dragon_kings_vault"
var main:Node
var gates:Dictionary={}
var prior_sun_masks:Dictionary={}
var _mounting:=false
var _attempted_near:Dictionary={}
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

## Narrow independent source test only. This authorizes no package or
## guest. Native actual source/provider and per-site floor checks still
## have to pass before any real room may register.
static func _bound_home_host_review(host:Node)->bool:
	if OS.has_feature("template") or not OS.is_debug_build() or not "--qa-bound-world-main" in OS.get_cmdline_user_args():return false
	var native=host.world_stream_host
	if not is_instance_valid(native) or not native.admitted or is_instance_valid(native.verified_package) or native.runtimes.size()!=2 or not is_instance_valid(host.level):return false
	for rt in native.runtimes:
		if not is_instance_valid(rt) or not rt.get_parent().get_meta("source_qa_only",false) or rt.get_script().resource_path!="res://scripts/land/bound_baked_runtime.gd":return false
	var high=host.level.high
	var header:Resource=native.runtimes[1]._bound.header_bake()
	var prep=load("res://scripts/land/high_prepared_generation.gd")
	var proof:Dictionary=header.get_meta(prep.META,{})
	if high.rock!=header or proof.get("native_route_certificate")!=false or proof.get("admission_owner_verified")!=false:return false
	# First exact source check once per actual host/header. The old
	# source-only review repeated the 23 MiB raw hash every physics frame.
	var checked:Dictionary=native.get_meta("bound_source_qa_identity_check",{})
	if checked.get("header_id")==header.get_instance_id() and checked.get("identity")==proof.get("identity",{}):return true
	if proof.get("identity",{})!=prep.generation():return false
	native.set_meta("bound_source_qa_identity_check",{"header_id":header.get_instance_id(),"identity":proof.identity.duplicate(true)})
	return true

static func _bound_certified_host(host:Node)->bool:
	if not OS.has_feature("template") or not is_instance_valid(host) or not is_instance_valid(host.world_stream_host):return false
	var native=host.world_stream_host;var permit:RefCounted=native.verified_package
	return permit!=null and permit==host._world_stream_package and permit.claims_bound_split() and permit.permits_native_route("actual_dungeon_campaign_native_surface") and native.admitted and native.runtimes.size()==2 and native.runtimes[1]._certified_permit==permit and native.runtimes[1].get_parent().get_meta("certified_header")==host.level.high.rock

static func deployment_allowed(host:Node)->bool:
	if not is_instance_valid(host) or host.guest:return false
	if not _streamed(host):return true
	if _bound_home_host_review(host) or _bound_certified_host(host):return true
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
	if _bound_home_host_review(main) or _bound_certified_host(main):
		# These sites were originally on specifically authenticated
		# independent owners, not a generic near-cell AABB.
		if row.site_id==CATALOG.approved_site(CAULDRON).site_id:return _cauldron_floor_ready(_cauldron_source(),row)
		if row.site_id==CATALOG.approved_site(WEAVER).site_id:return _weaver_floor_ready(_weaver_source(),row)
		if row.site_id==CATALOG.approved_site(DRAGON).site_id:
			var scatter=native.runtimes[1].scatter_stream
			if not scatter.request_batch_keys(PackedStringArray(scatter._tread_rows.keys())):return false
			return _dragon_floor_ready(_dragon_source(),row)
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
	if is_instance_valid(main.net) and main.net.mode!=0 and not main.net.dungeon_room_replication_ready():return
	_watch+=dt
	if _watch<.5:return
	_watch=0.
	# Streamed source review has evidence for Hall only.
	var eligible:Array[String]=[HALL]
	if not _streamed(main) or _bound_home_host_review(main):eligible.append_array([KNIVES,CAULDRON,WEAVER,DRAGON])
	for id in eligible:
		if is_instance_valid(main.net) and main.net.mode!=0 and not main.net.dungeon_lan_room_enabled(id):
			_attempted_near.erase(id);continue
		var nearest:=INF
		var at:Vector3=CATALOG.approved_site(id).surface_world_transform.origin
		for actor in main.all_pets():
			if not is_instance_valid(actor) or not actor.controlled or actor.puppet or actor.roster_dormant:continue
			nearest=minf(nearest,actor.global_position.distance_to(at))
		if nearest>RELEASE_RADIUS:
			_attempted_near.erase(id)
			if is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has(id):main.dungeon_campaign.unmount(id)
			continue
		if nearest<DISCOVERY_RADIUS and not gates.has(id) and not _attempted_near.get(id,false):
			if not _stream_surface_ready(CATALOG.approved_site(id)):continue
			_attempted_near[id]=true;_mounting=true
			await mount_surveys(id)
			_mounting=false
			return

# The Cauldron lives on the original narrow hidden-route cavern. Do not
# mount at an arbitrary naked coordinate or a fake remote/streamed floor.
func _cauldron_source()->Node3D:
	if not is_instance_valid(main.level):return null
	var route:=main.level.get_node_or_null("GoldenHoneyRoute") as Node3D
	if not is_instance_valid(route) or route.get_script()==null or route.get_script().resource_path!="res://scripts/golden_honey_route.gd":return null
	if not route.global_transform.is_equal_approx(Transform3D(Basis.IDENTITY,GOLDEN_POCKET)):return null
	var source=route.survey
	if not is_instance_valid(source) or source.get_parent()!=route or source.get_script()==null or source.get_script().resource_path!="res://scripts/golden_survey_room.gd":return null
	if not source.global_transform.is_equal_approx(Transform3D(Basis.IDENTITY,GOLDEN_POCKET)) or source.points.size()!=121:return null
	if route.secret_lines.size()!=2 or not is_instance_valid(route.secret_lines[0]) or route.secret_lines[0].name!="SurveySecretRail" or not route.secret_lines[0].has_meta("boarding_b"):return null
	return source

func _cauldron_floor_ready(source:Node3D,row:Dictionary)->bool:
	if source==null:return false
	# Real source native visible/physics floor alignment independently
	# surveyed; recheck the original physical support before mounting.
	var space:=get_world_3d().direct_space_state
	for at:Vector3 in [row.surface_world_transform.origin+Vector3.UP*.31,GOLDEN_POCKET+CAULDRON_RETURN]:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at-Vector3.UP*.65,POLICY.FLOOR_MASK))
		if hit.is_empty() or hit.normal.y<.81 or absf(hit.position.y-at.y)>.20 or not source.is_ancestor_of(hit.collider):return false
		var true_floor:=false
		for col in hit.collider.get_children():
			if col is CollisionShape3D and col.shape is ConvexPolygonShape3D:true_floor=true
		if not true_floor:return false
	return true

# Exact complete source-only original HighMountain. The actual authored
# source treads must have passed all three original high/plain source
# record validations at immutable terrain publication. Do not mount
# against an incomplete streamed world, alternate source or unproved art.
func _weaver_source()->Node3D:
	if not is_instance_valid(main.level) or (_streamed(main) and not _bound_home_host_review(main)):return null
	var high=main.level.high
	if not is_instance_valid(high) or high.get_script()==null or high.get_script().resource_path!="res://scripts/high_mountain.gd" or not is_instance_valid(high.rock) or (high.rock.resource_path!="res://assets/land/high_mountain.res" and not _bound_home_host_review(main)):return null
	# Two Falls Camp took over the ground round this gate (falls_land.gd, DOOR):
	# the same heights as the mountain had there, kept clear, on its own piece.
	var falls=main.level.get("falls")
	if is_instance_valid(falls):return falls.get_node_or_null("FallsLand/Ground") as Node3D
	var land:=high.get_node_or_null("Land") as Node3D
	if land==null or not land.get_meta("weaver_summit_treads_exact",false):return null
	return land.get_node_or_null("Ground") as Node3D

func _weaver_floor_ready(ground:Node3D,row:Dictionary)->bool:
	if ground==null:return false
	var high=main.level.high;var space:=get_world_3d().direct_space_state;var pose:Transform3D=row.surface_world_transform
	var pad:=Vector3(.487499,.913019,2.024994)
	# Original source radius and local step. Reject any existing authored
	# architectural collision covering the genuine natural approach.
	var samples:Array[Vector3]=[Vector3.ZERO,pad,pad+Vector3(.62,0,.55),pad+Vector3(-.62,0,.55),pad+Vector3(.62,0,-.55),pad+Vector3(-.62,0,-.55)]
	for local:Vector3 in samples:
		var at:=pose*local;var y:float=high.land_face_y(at.x,at.z)
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.,at.z),Vector3(at.x,y-1.2,at.z),POLICY.FLOOR_MASK))
		if hit.is_empty() or hit.collider!=ground or hit.normal.y<.76 or absf(hit.position.y-y)>.15:return false
		if local!=Vector3.ZERO and (hit.position.y<20.95 or hit.position.y>21.71):return false
	return true

func _mount_weaver(row:Dictionary,replica:bool=false)->void:
	# The host already proved the true physical floor; the same resident
	# authored source identity is required here, but a guest's visual puppet
	# may overlap its pad and cannot veto the host's native collision result.
	var original:=_weaver_source()
	if original==null or (not replica and not _weaver_floor_ready(original,row)):
		_attempted_near.erase(WEAVER);return
	var surface=WEAVER_SHELL.new();add_child(surface)
	# Exact final native original source geometry, visible stone support,
	# actual compact gate + source lower courses, no invented step.
	if not surface.build(row.surface_world_transform.origin,Vector3(.487499,.913019,2.024994),PI,Vector2(1.55,1.45),.865312652587892,Vector3.ZERO,0.):surface.queue_free();return
	surface.name="WeaverSummitHiddenGate";gates[WEAVER]=surface;GATE_STONE.dress(surface)
	if replica:surface.hide()
	var gate:Marker3D=surface.threshold;var ret:Marker3D=surface.return_pad
	if not replica:
		await get_tree().physics_frame;await get_tree().physics_frame
	var landing:=POLICY.inspect_landing(ret) if not replica else {}
	if not replica and not POLICY.face_clear(gate,landing,row.aperture):_fail(WEAVER,"native source return or face blocked");return
	if replica:
		if not _finish_replica_surface(surface,gate,WEAVER,row.aperture):_fail(WEAVER,"guest surface visual invalid");return
	elif not await main.register_campaign_dungeon(WEAVER,surface,self,_prepare_room.bind(WEAVER),_residency.bind(WEAVER),_view_data.bind(WEAVER),true):_fail(WEAVER,"native chamber registration denied");return
	var smoke:=SMOKE.new();surface.add_child(smoke);smoke.global_position=gate.global_position;var anchors:=PackedVector3Array([Vector3.ZERO])
	# Exact native original route, not a made-up route/map marker.
	for at:Vector3 in [Vector3(25.,21.74018,-254.5),Vector3(28.,21.65323,-254.),Vector3(28.5,21.25162,-252.5),Vector3(28.,20.71912,-249.),Vector3(29.5,20.80745,-245.5),Vector3(32.5,21.01616,-242.)]:anchors.append(smoke.to_local(at))
	smoke.configure(anchors,3825,true)

# Original full HighMountain authored source and real HighLake scene.
# Preserve the hidden home, shoreline, bridges and all ordinary routes.
func _dragon_source()->Node3D:
	if not is_instance_valid(main.level):return null
	var high=main.level.high
	if not is_instance_valid(high) or not is_instance_valid(high.rock) or (high.rock.resource_path!="res://assets/land/high_mountain.res" and not _bound_home_host_review(main)):return null
	var lake:Node3D=high.get_node_or_null("HighLakeAdventure")
	if lake==null or lake.get_script()==null or lake.get_script().resource_path!="res://scripts/high_lake_adventure.gd":return null
	var land:Node3D=high.get_node_or_null("Land")
	if land==null or not land.get_meta("dragon_highlake_tread_exact",false):return null
	if _bound_home_host_review(main) or _bound_certified_host(main):
		var rt:Node3D=main.world_stream_host.runtimes[1]
		if not rt.scatter_stream.request_batch_keys(PackedStringArray(rt.scatter_stream._tread_rows.keys())):return null
		return rt
	return land.get_node_or_null("Ground") as Node3D

func _dragon_floor_ready(ground:Node3D,row:Dictionary)->bool:
	if ground==null:return false
	var high=main.level.high;var pose:Transform3D=row.surface_world_transform;var space:=get_world_3d().direct_space_state
	var samples:Array[Vector3]=[]
	for x:float in [-2.25,-1.125,0.,1.125,2.25]:
		for z:float in [-1.28,-.64,0.,.64,1.28]:samples.append(Vector3(x,0.,z))
	var pad:=Vector3(0.,.4913,2.4);var tread:=Vector3(-.30,.5413,3.4)
	for x:float in [-.80,0.,.80]:
		for z:float in [-.725,0.,.725]:samples.append(pad+Vector3(x,0.,z))
	for x:float in [-.80,0.,.80]:
		for z:float in [-.375,0.,.375]:samples.append(tread+Vector3(x,0.,z))
	var initial_min:=INF;var initial_max:=-INF
	for i in samples.size():
		var at:=pose*samples[i];var y:float=high.land_face_y(at.x,at.z)
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+1.8,at.z),Vector3(at.x,y-1.2,at.z),POLICY.FLOOR_MASK))
		if hit.is_empty() or (not ground.owns_ready_floor(hit.collider,hit.position) if _bound_home_host_review(main) else hit.collider!=ground) or hit.normal.y<.55 or absf(hit.position.y-y)>.15:return false
		if i<25:initial_min=minf(initial_min,hit.position.y);initial_max=maxf(initial_max,hit.position.y)
		elif i<34:
			if hit.position.y<167.45 or hit.position.y>168.36:return false
		elif hit.position.y<168.05 or hit.position.y>168.66:return false
	return initial_max-initial_min<1.2

func _mount_dragon(row:Dictionary,replica:bool=false)->void:
	var original:=_dragon_source()
	if original==null or (not replica and not _dragon_floor_ready(original,row)):
		_attempted_near.erase(DRAGON);return
	var surface=DRAGON_SHELL.new();add_child(surface)
	if not surface.build(row.surface_world_transform.origin,Vector3(0.,.4913,2.4),PI,Vector2(1.60,1.45),.95057,Vector3.ZERO,0.):surface.queue_free();return
	surface.name="DragonHighLakeHiddenGate";gates[DRAGON]=surface;GATE_STONE.dress(surface)
	if replica:surface.hide()
	var gate:Marker3D=surface.threshold;var ret:Marker3D=surface.return_pad
	if not replica:
		await get_tree().physics_frame;await get_tree().physics_frame
	var landing:=POLICY.inspect_landing(ret) if not replica else {}
	if not replica and not POLICY.face_clear(gate,landing,row.aperture):_fail(DRAGON,"native source return or face blocked");return
	if replica:
		if not _finish_replica_surface(surface,gate,DRAGON,row.aperture):_fail(DRAGON,"guest surface visual invalid");return
	elif not await main.register_campaign_dungeon(DRAGON,surface,self,_prepare_room.bind(DRAGON),_residency.bind(DRAGON),_view_data.bind(DRAGON),true):_fail(DRAGON,"native chamber registration denied");return
	var smoke:=SMOKE.new();surface.add_child(smoke);smoke.global_position=gate.global_position;var anchors:=PackedVector3Array([Vector3.ZERO])
	# Genuine native source curve, subtle discovery trail, no map marker.
	for at:Vector3 in [Vector3(110.25,168.4254,-860.9),Vector3(110.9,168.4949,-862.2),Vector3(112.2,168.9915,-863.175),Vector3(113.5,169.4763,-863.5),Vector3(115.125,169.6081,-862.525),Vector3(116.425,170.2938,-863.825),Vector3(117.725,170.5311,-865.125)]:anchors.append(smoke.to_local(at))
	smoke.configure(anchors,3824,true)

## A trusted host packet may request the same authentic gate scenery on a
## resident guest. The replica never registers a campaign site nor owns
## a physical transit; its colliders are disabled before publication.
func mount_replica(id:String)->bool:
	if not main.guest or _streamed(main) or not ROOM_MASKS.has(id):return false
	if is_instance_valid(gates.get(id)):return true
	await mount_surveys(id,true)
	return is_instance_valid(gates.get(id)) and gates[id].has_meta("dungeon_lan_surface_replica")

func remove_replica(id:String)->void:
	var surface:Node3D=gates.get(id)
	if is_instance_valid(surface) and surface.has_meta("dungeon_lan_surface_replica"):
		gates.erase(id);surface.queue_free()

func _finish_replica_surface(surface:Node3D,gate:Node3D,id:String,opening:Vector2)->bool:
	if not main.guest or not is_instance_valid(surface) or not is_instance_valid(gate):return false
	var field:=PORTAL.new()
	if not field.configure(id,opening):field.free();return false
	gate.add_child(field)
	for collider:CollisionObject3D in surface.find_children("*","CollisionObject3D",true,false):
		collider.collision_layer=0;collider.collision_mask=0
	surface.set_meta("dungeon_lan_surface_replica",true)
	surface.show()
	return true

func mount_surveys(id:String=HALL,replica:bool=false)->void:
	if not is_instance_valid(main.level):return
	if replica:
		if not main.guest or not main.is_playing() or _streamed(main):return
	else:
		if not POLICY.live_host(main) or not deployment_allowed(main):return
		if is_instance_valid(main.net) and main.net.mode!=0 and not main.net.dungeon_room_replication_ready():return
	if is_instance_valid(main.net) and main.net.mode!=0 and not main.net.dungeon_lan_room_enabled(id):return
	if not ROOM_MASKS.has(id) or (_streamed(main) and id!=HALL and not _bound_home_host_review(main)):return
	var row:=CATALOG.approved_site(id)
	if row.is_empty() or not _stream_surface_ready(row):
		_attempted_near.erase(id);return
	if id==WEAVER:
		await _mount_weaver(row,replica);return
	if id==DRAGON:
		await _mount_dragon(row,replica);return
	var cauldron_source:Node3D=null
	if id==CAULDRON:
		cauldron_source=_cauldron_source()
		if cauldron_source==null or (not replica and not _cauldron_floor_ready(cauldron_source,row)):
			_attempted_near.erase(id);return
	var surface:=Node3D.new()
	surface.name="HallOfMirrorsHiddenGate" if id==HALL else ("MountainOfKnivesHiddenGate" if id==KNIVES else "CauldronReincarnationHiddenGate")
	add_child(surface);surface.global_transform=row.surface_world_transform
	var source:=load(COMPACT_GATE_PATH if id==CAULDRON else GATE_PATH) as PackedScene
	if source==null:surface.queue_free();return
	var art:=source.instantiate() as Node3D;surface.add_child(art)
	if id==CAULDRON:art.scale=Vector3.ONE*.75
	for geo:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
		if geo.mesh!=null:geo.create_trimesh_collision()
	GATE_STONE.dress(art)
	var gate:=Marker3D.new();gate.name="Threshold";surface.add_child(gate);gate.position=Vector3(0,CAULDRON_THRESHOLD_Y if id==CAULDRON else .51000232,0)
	var ret:=Marker3D.new();ret.name="ReturnPad";surface.add_child(ret)
	var first_height:float=89.48-row.surface_world_transform.origin.y if id==HALL else .20
	var second_height:float=89.32-row.surface_world_transform.origin.y if id==HALL else .04
	if id==CAULDRON:
		# Real source planar grade (12.5m/87.9m) passes the generic pad
		# but the larger actual Larry box clips the uphill corner at the
		# unchanged .065m transport clearance. A native textured stone
		# footing supports the true original compact-gate landing flat;
		# actual Stiffles/Larry source traversal and both body fits proved.
		ret.global_position=GOLDEN_POCKET+CAULDRON_RETURN+Vector3.UP*.155
		_stone_step(surface,ret.position,Vector3(1.80,.43,1.60))
	else:
		ret.position=Vector3(0,first_height,2.5)
		_stone_step(surface,ret.position,Vector3(2.8,.55,1.55))
		_stone_step(surface,Vector3(0,second_height,3.55),Vector3(2.8,.60,.65))
		if id==KNIVES:_stone_step(surface,Vector3(0,-.12,4.17),Vector3(2.8,.55,.65))
	gates[id]=surface
	if replica:surface.hide()
	# World native static terrain and architectural collision are resident.
	# Wait for actual physics queries before registering any entrance.
	if not replica:
		await get_tree().physics_frame
		await get_tree().physics_frame
	var landing:=POLICY.inspect_landing(ret) if not replica else {}
	if not replica and not POLICY.face_clear(gate,landing,row.aperture):
		_fail(id,"native surface return or face blocked");return
	if replica:
		if not _finish_replica_surface(surface,gate,id,row.aperture):_fail(id,"guest surface visual invalid");return
	else:
		var approved:bool=await main.register_campaign_dungeon(id,surface,self,_prepare_room.bind(id),_residency.bind(id),_view_data.bind(id),true)
		if not approved:
			_fail(id,"native chamber registration denied");return
	var smoke:=SMOKE.new();surface.add_child(smoke)
	smoke.global_position=gate.global_position
	var anchors:=PackedVector3Array([Vector3.ZERO])
	var trail:Array=[Vector3(-66.5,90.81938,-533),Vector3(-74.5,92.168,-534.5),Vector3(-76.4,94.211,-537.4),Vector3(-78.6,97.911,-543),Vector3(-80.2,99.908,-547.6),Vector3(-82.4,99.043,-552.8)] if id==HALL else KNIVES_TRAIL
	if id==CAULDRON:
		# Native corridor points (not guessed terrain or a shortcut). A
		# little faint smoke just inside the actual naturally hidden cavern.
		trail=[GOLDEN_POCKET+CAULDRON_RETURN]
		for z:float in [-50.,-46.,-42.,-38.,-35.]:
			var best:=INF;var matched:=Vector3.INF
			for q:Vector4 in cauldron_source.points:
				if absf(q.z-z)<best:
					best=absf(q.z-z);matched=cauldron_source.to_global(Vector3(q.x,q.y,q.z))
			if matched.is_finite() and matched.distance_to(trail[-1])>=1.:trail.append(matched)
	for at:Vector3 in trail:
		anchors.append(smoke.to_local(at))
	smoke.configure(anchors,3821 if id==HALL else (3822 if id==KNIVES else 3823),true)

# Visible PBR stone steps extend the existing apron down the bank.
# Same physical box as the mesh: no levitation or invisible assistance.
func _stone_step(surface:Node3D,top:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new();body.collision_layer=1;surface.add_child(body)
	body.position=top-Vector3.UP*size.y*.5
	# What's seen is rough hewn blocks with worn tops; what's stood on is the plain box, exactly as it was.
	GATE_STONE.steps(body,size)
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
		surface.queue_free();gates.erase(id);_attempted_near.erase(id);return true
	if id==CAULDRON and _cauldron_source()==null:return false
	if id==WEAVER and _weaver_source()==null:return false
	if id==DRAGON and _dragon_source()==null:return false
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

func _prepare_room(room:Node3D,id:String)->bool:
	# A genuinely authored local camera contract must exist before making
	# the hidden entrance available. Do not admit then recover just because
	# a detached preview was missing its production lighting interface.
	if not room.has_method("get_dungeon_camera_environment"):return false
	var source:Variant=room.get_dungeon_camera_environment()
	if not source is Environment:return false
	return _room_layers(room,id)

func _room_layers(room:Node3D,id:String)->bool:
	if not ROOM_MASKS.has(id):return false
	var mask:int=ROOM_MASKS[id]
	if not is_instance_valid(main.dungeon_campaign) or not main.dungeon_campaign.session.view_index.watch_room(room):return false
	var index=main.dungeon_campaign.session.view_index
	for geo:GeometryInstance3D in index.room_nodes(room,"geometry"):
		geo.layers=mask
	for light:Light3D in index.room_nodes(room,"lights"):
		light.light_cull_mask=mask
	return true

func _view_data(slot:int,room:Node3D,id:String)->Dictionary:
	if not ROOM_MASKS.has(id):return {}
	var mask:int=ROOM_MASKS[id]
	if not is_instance_valid(room):return {}
	# Newly spawned original guardian and effect nodes inherit the same
	# chamber layer before this viewport is shown.
	if not _room_layers(room,id):return {}
	var index=main.dungeon_campaign.session.view_index
	var pl=main.player(slot)
	if pl==null or not is_instance_valid(pl.cam):return {}
	var lights:Array[DirectionalLight3D]=[]
	for light:DirectionalLight3D in index.directionals():
		if light.get_world_3d()!=pl.cam.cam.get_world_3d() or room.is_ancestor_of(light):continue
		if not prior_sun_masks.has(light):prior_sun_masks[light]=light.light_cull_mask
		light.light_cull_mask &= ~mask
		lights.append(light)
	var boxes:Array[AABB]=[]
	var poses:Array=[]
	if is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.session!=null:
		for candidate in main.all_pets():
			if not is_instance_valid(candidate):continue
			var visit:Dictionary=main.dungeon_campaign._actual_visit(candidate)
			if not visit.is_empty() and visit.get("dungeon","")==id:poses.append(candidate)
		for actor in index.room_nodes(room,"actors"):
			if is_instance_valid(actor) and actor.visible:poses.append(actor)
	for actor in poses:
		# Generous root envelope includes ragdoll, limbs, and cosmetic
		# silhouette; a near-plane straddle suppresses screen distortion.
		var box:=AABB(actor.global_position-Vector3(3,1,3),Vector3(6,5,6))
		boxes.append(box)
	return {"complete":not lights.is_empty(),"exterior_lights":lights,"actor_bounds":boxes,"world_layer":0,"hud_layer":1,"interior_mask":mask}

func _exit_tree()->void:
	for light in prior_sun_masks:
		if is_instance_valid(light):light.light_cull_mask=int(prior_sun_masks[light])
