extends RefCounted
## Resident LAN presentation bridge. The existing native host controller,
## not this transport, owns physics, all interactions and every receipt.
## One current offer and one committed visit per admitted peer; surface IDs
## and interior scene paths come only from the fixed native catalog.
const CATALOG:=preload("res://scripts/dungeons/dungeon_catalog.gd")
const SURFACE:=preload("res://scripts/dungeons/dungeon_surface_owner.gd")
const PORTAL:=preload("res://scripts/dungeons/shadow_portal.gd")
const ENCOUNTER:=preload("res://scripts/dungeons/dungeon_enemy_encounter.gd")
const LIGHTING:=preload("res://scripts/dungeons/dungeon_camera_lighting.gd")
const VIEW_INDEX:=preload("res://scripts/dungeons/dungeon_view_registry.gd")
const CODECS:Dictionary={
	"hall_of_mirrors":preload("res://scripts/dungeons/hall_dungeon_replication.gd"),
	"mountain_of_knives":preload("res://scripts/dungeons/knives_dungeon_replication.gd"),
	"cauldron_of_reincarnation":preload("res://scripts/dungeons/cauldron_replication.gd"),
	"dragon_kings_vault":preload("res://scripts/dungeons/dragon_replication.gd"),
	"weaver_maidens_loom":preload("res://scripts/dungeons/dungeon_replication.gd")
}
# Incremental production activation. All codecs remain implemented, but a
# room is advertised/admitted only after its full native LAN proof.
const ENABLED_ROOMS:Array[String]=["hall_of_mirrors","mountain_of_knives","cauldron_of_reincarnation","dragon_kings_vault","weaver_maidens_loom"]
static func enabled(id:String)->bool:return id in ENABLED_ROOMS

const SURFACE_RADIUS:=120.
const PREPARE_RADIUS:=28.
const RELEASE_RADIUS:=38.
const BIND_TIMEOUT_MS:=10000
const STATE_STALE_MS:=3500
const MAX_SERIAL:=2147483647

var peers:Dictionary={}
var serial:=0
var hello_sent:=false
var wanted_surfaces:Array[String]=[]
var surface_revision:=0
var surface_owner:Node3D
var surface_busy:=false
var surface_retry:=0
var offered_id:=""
var offered_serial:=0
var prepared:=false
var room:Node3D
var encounter:Node3D
var codec:RefCounted
var token:=0
var active_id:=""
var view_index=VIEW_INDEX.new()
var lighting=LIGHTING.new()
var camera:Camera3D
var prior_camera_mask:=0
var sun_masks:Dictionary={}
var actors:Dictionary={}

## Full resident world only. A streamed provider has distinct authenticated
## residency/camera rules, so no claimed compatibility by toggling this flag.
static func resident(main:Node)->bool:
	return is_instance_valid(main) and "world_stream_decision" in main and "world_stream_host" in main and not main.world_stream_decision.get("stream",false) and not is_instance_valid(main.world_stream_host)

static func _valid_serial(n:int)->bool:return n>0 and n<=MAX_SERIAL

static func _valid_pos(p:Vector3)->bool:
	return p.is_finite() and absf(p.x)<10000. and absf(p.y)<10000. and absf(p.z)<10000.

static func _inside(id:String,p:Vector3)->bool:
	var site:=CATALOG.approved_site(id)
	return not site.is_empty() and _valid_pos(p) and site.interior_bounds_local.has_point(site.interior_world_transform.affine_inverse()*p)

static func _outdoor(p:Vector3)->bool:
	if not _valid_pos(p):return false
	for id:String in CATALOG.IDS:
		if _inside(id,p):return false
	return true

func _next()->int:
	if serial>=MAX_SERIAL:return 0
	serial+=1;return serial

func _peer(net:Node,slot:int)->int:
	for id:int in net.guests:
		if int(net.guests[id].slot)==slot:
			return id
	return 0

func _valid_peer(net:Node,id:int)->bool:
	return net.mode==1 and id>1 and net.guests.has(id) and net._protocol_verified.has(id) and net.multiplayer.get_peers().has(id)

func host_hello(net:Node,id:int)->bool:
	if not resident(net.main) or not _valid_peer(net,id) or peers.has(id):return false
	peers[id]={"id":"","serial":0,"ready":false,"token":0,"key":"","bound":false,"deadline":0,"codec":null,"surfaces":[],"sent_rev":0,"ack_rev":0,"last_ack":0}
	return true

func host_drop(id:int)->void:peers.erase(id)

func host_ack(net:Node,sender:int,id:String,n:int,visit_token:int,revision:int)->bool:
	if not _valid_peer(net,sender) or not peers.has(sender) or not _valid_serial(n):return false
	var row:Dictionary=peers[sender]
	if row.id!=id or int(row.serial)!=n or not enabled(id):return false
	if visit_token==0 and int(row.token)==0 and revision==0:
		row.ready=true;return true
	if visit_token<=0 or int(row.token)!=visit_token or row.key.is_empty() or revision<=int(row.ack_rev) or revision>int(row.sent_rev):return false
	var runtime=net.main.dungeon_campaign;var pl=net.main.player(int(net.guests[sender].slot))
	if not is_instance_valid(runtime) or pl==null:return false
	var visit:Dictionary=runtime._actual_visit(pl.pet)
	if visit.get("dungeon","")!=id or int(visit.get("visit_token",0))!=visit_token or runtime.session.controller.shared_group_key_for(pl.slot,pl.pet)!=row.key:return false
	row.bound=true;row.ack_rev=revision;row.last_ack=Time.get_ticks_msec();return true

func entry_ready(net:Node,slot:int,id:String)->bool:
	var peer:=_peer(net,slot)
	var row:Dictionary=peers.get(peer,{})
	return _valid_peer(net,peer) and not row.is_empty() and row.id==id and row.ready and int(row.token)==0 and enabled(id)

func active_ready(net:Node,slot:int,actor:Node)->bool:
	var peer:=_peer(net,slot);var row:Dictionary=peers.get(peer,{})
	if not _valid_peer(net,peer) or row.is_empty() or not row.bound or Time.get_ticks_msec()-int(row.last_ack)>STATE_STALE_MS or not is_instance_valid(net.main.dungeon_campaign):return false
	var visit:Dictionary=net.main.dungeon_campaign._actual_visit(actor)
	return visit.get("dungeon","")==row.id and int(visit.get("visit_token",0))==int(row.token) and not row.key.is_empty()

func _offer(net:Node,peer:int,row:Dictionary,id:String)->void:
	var n:=_next()
	if not _valid_serial(n):return
	row.id=id;row.serial=n;row.ready=false;row.token=0;row.key="";row.bound=false;row.codec=null;row.deadline=0;row.sent_rev=0;row.ack_rev=0;row.last_ack=0
	net.rpc_id(peer,"_dungeon_offer",id,n)

func host_sync(net:Node)->void:
	if not resident(net.main):return
	var runtime=net.main.dungeon_campaign
	for peer:int in peers.keys():
		if not _valid_peer(net,peer):
			peers.erase(peer);continue
		var row:Dictionary=peers[peer]
		var pl=net.main.player(int(net.guests[peer].slot))
		if pl==null or pl.leaving or not is_instance_valid(pl.pet):continue
		var visit:Dictionary=runtime._actual_visit(pl.pet) if is_instance_valid(runtime) else {}
		var id:String=str(visit.get("dungeon",""))
		var current_token:int=int(visit.get("visit_token",0))
		# Reliable end invalidates both the prior offer and token. Late room
		# snapshots cannot re-open it. Actual host return/KO already happened.
		if int(row.token)>0 and (id!=row.id or current_token!=int(row.token)):
			if not _outdoor(pl.pet.global_position) and not visit.is_empty():continue
			if not _outdoor(pl.pet.global_position):continue
			net.rpc_id(peer,"_dungeon_end",int(row.serial),int(row.token),pl.pet.global_position)
			row.id="";row.serial=0;row.ready=false;row.token=0;row.key="";row.bound=false;row.codec=null;row.deadline=0;row.sent_rev=0;row.ack_rev=0;row.last_ack=0
		var surfaces:Array[String]=[]
		var nearest:=""
		var distance:=INF
		if is_instance_valid(runtime):
			for name_:String in ENABLED_ROOMS:
				if not runtime.sites.has(name_):continue
				var at:Vector3=runtime.sites[name_].surface.global_position
				var d:float=at.distance_to(pl.pet.global_position)
				if d<=SURFACE_RADIUS or id==name_:surfaces.append(name_)
				if d<distance and (d<PREPARE_RADIUS or (name_==row.id and d<RELEASE_RADIUS)):
					distance=d;nearest=name_
		if surfaces!=row.surfaces:
			var n:=_next()
			if _valid_serial(n):
				row.surfaces=surfaces.duplicate()
				net.rpc_id(peer,"_dungeon_surfaces",n,surfaces)
		if id.is_empty():
			if nearest!=row.id:_offer(net,peer,row,nearest)
			continue
		# A remote seat can enter only after preflight ACK from this peer.
		# Never trust a client-supplied room, group, body, or wallet receipt.
		if row.id!=id or not row.ready or current_token<=0 or not enabled(id):
			runtime.request_departure(pl.slot);continue
		var host_room:Node3D=runtime.session.room_for(id)
		var native:Node3D=runtime.session._encounters.get(id)
		var group:String=runtime.session.controller.shared_group_key_for(pl.slot,pl.pet)
		if group.is_empty() or not is_instance_valid(host_room) or not is_instance_valid(native):
			runtime.request_departure(pl.slot);continue
		if row.token==0:
			row.token=current_token;row.key=group;row.bound=false
			row.codec=CODECS[id].new()
			if int(row.deadline)==0:row.deadline=Time.get_ticks_msec()+BIND_TIMEOUT_MS
			if Time.get_ticks_msec()>=int(row.deadline):
				runtime.request_departure(pl.slot);continue
			var first:Dictionary=row.codec.host_packet(host_room,native,group,pl.slot,pl.pet,current_token)
			if not first.is_empty():
				row.sent_rev=int(first.rev)
				net.rpc_id(peer,"_dungeon_begin",id,int(row.serial),group,current_token,pl.pet.global_position,first)
			else:row.token=0;row.codec=null
		elif row.key==group and row.token==current_token:
			if not row.bound:
				if Time.get_ticks_msec()>=int(row.deadline):runtime.request_departure(pl.slot)
				continue
			# If valid visual state has stopped arriving at the same admitted
			# guest, pause their inputs and guard targeting, then return only
			# that seat through its original ordinary native kettle recovery.
			if Time.get_ticks_msec()-int(row.last_ack)>=BIND_TIMEOUT_MS:
				runtime.request_departure(pl.slot);continue
			if net.snapshots%2==0:
				var packet:Dictionary=row.codec.host_packet(host_room,native,group,pl.slot,pl.pet,current_token)
				if not packet.is_empty():
					row.sent_rev=int(packet.rev)
					net.rpc_id(peer,"_dungeon_state",int(row.serial),packet)

## Private position/scope filtering on the existing actor snapshot. An
## outside or unsupported streamed guest never receives the hidden interior
## coordinates (the surface interest is an already verified ordinary pad).
func private_to_other(net:Node,slot:int,actual:Node)->bool:
	if not is_instance_valid(actual) or not "dungeon_campaign" in net.main:return false
	var runtime=net.main.dungeon_campaign
	if not is_instance_valid(runtime):return false
	var actor_visit:Dictionary=runtime._actual_visit(actual)
	if actor_visit.is_empty():
		# Failed or partial transactions must not leak a chamber coordinate
		# to the outdoor world-stream interest layer before native recovery.
		for id:String in CATALOG.IDS:
			if _inside(id,actual.global_position):return true
		return false
	var recipient=net.main.player(slot)
	var own_visit:Dictionary=runtime._actual_visit(recipient.pet) if recipient!=null else {}
	return actor_visit.get("dungeon","")!=own_visit.get("dungeon","")

func wire_actor(net:Node,slot:int,actual:Node,wire:Array)->bool:
	wire.resize(16);wire[15]=[]
	if not is_instance_valid(actual) or not "dungeon_campaign" in net.main:return false
	var runtime=net.main.dungeon_campaign
	if not is_instance_valid(runtime):return false
	var actor_visit:Dictionary=runtime._actual_visit(actual)
	var recipient=net.main.player(slot)
	if private_to_other(net,slot,actual):
		var owner:int=runtime.game.wallet_owner(actual)
		var at:Vector3=runtime.surface_interest(owner) if owner>0 else Vector3.INF
		wire[1]=at if _outdoor(at) else runtime.game.checkpoint_spawn_for(maxi(1,owner))
		wire[4]=false;wire[5]="";wire[9]=[0,false];wire[10]=null;wire[14]=[0,0,0.]
		return true
	if not actor_visit.is_empty() and recipient!=null:
		wire[15]=[actor_visit.dungeon,int(actor_visit.visit_token) if recipient.pet==actual else 0]
	return false

func guest_tick(net:Node)->void:
	if not net.is_guest() or not resident(net.main) or not net.main.guest:return
	if not hello_sent:
		hello_sent=true;net.rpc_id(1,"_dungeon_hello")
	if surface_busy or Time.get_ticks_msec()<surface_retry:return
	surface_retry=Time.get_ticks_msec()+300
	surface_busy=true
	_guest_prepare(net)

func receive_surfaces(net:Node,n:int,ids:Array)->bool:
	if not net.is_guest() or not resident(net.main) or not _valid_serial(n) or n<=surface_revision or ids.size()>CATALOG.IDS.size():return false
	var clean:Array[String]=[]
	for id:Variant in ids:
		if not id is String or not enabled(id) or id in clean:return false
		clean.append(id)
	surface_revision=n;wanted_surfaces=clean
	return true

func receive_offer(net:Node,id:String,n:int)->bool:
	if not net.is_guest() or not resident(net.main) or not _valid_serial(n) or n<=offered_serial or token>0 or (id!="" and not enabled(id)):return false
	_clear_room()
	offered_id=id;offered_serial=n;prepared=false
	return true

func _owner(net:Node)->Node3D:
	if is_instance_valid(surface_owner):return surface_owner
	surface_owner=SURFACE.install(net.main)
	surface_owner.name="DungeonGuestSurfaceOwner"
	surface_owner.set_physics_process(false)
	return surface_owner

func _guest_prepare(net:Node)->void:
	# At most one asynchronous construction; recheck current generation
	# after each actual readiness frame. Disconnect/reset cannot revive it.
	if not net.is_guest() or not resident(net.main):
		surface_busy=false;return
	var owner:=_owner(net)
	for id:String in owner.gates.keys():
		if id not in wanted_surfaces:owner.remove_replica(id)
	for id:String in wanted_surfaces.duplicate():
		if not is_instance_valid(owner.gates.get(id)):
			await owner.mount_replica(id)
			if not net.is_guest() or not is_instance_valid(owner):
				surface_busy=false;return
			if id not in wanted_surfaces:owner.remove_replica(id)
	if offered_id!="" and not prepared and offered_id in wanted_surfaces and is_instance_valid(owner.gates.get(offered_id)):
		var id:=offered_id
		var n:=offered_serial
		var site:=CATALOG.approved_site(id)
		var scene:=load(str(site.interior_scene)) as PackedScene
		if scene!=null:
			var next:=scene.instantiate() as Node3D
			if is_instance_valid(next):
				next.transform=net.main.global_transform.affine_inverse()*site.interior_world_transform
				next.hide();net.main.add_child(next)
				var exit:=next.get_node_or_null(NodePath(str(site.interior_exit_path))) as Node3D
				var field:=PORTAL.new()
				if exit!=null and next.has_method("get_dungeon_camera_environment") and is_instance_valid(next.get_dungeon_camera_environment()) and not next.find_children("*","GeometryInstance3D",true,false).is_empty() and field.configure(id,site.aperture):
					exit.add_child(field)
					next.set_physics_process(false)
					for collider:CollisionObject3D in next.find_children("*","CollisionObject3D",true,false):
						collider.collision_layer=0;collider.collision_mask=0
						if collider is AnimatableBody3D:collider.sync_to_physics=false
					if net.is_guest() and n==offered_serial and id==offered_id:
						room=next;prepared=true
						net.rpc_id(1,"_dungeon_ack",id,n,0,0)
					else:next.queue_free()
				else:
					field.free();next.queue_free()
	surface_busy=false

func receive_begin(net:Node,id:String,n:int,key:String,t:int,at:Vector3,packet:Dictionary)->bool:
	if not net.is_guest() or not resident(net.main) or not prepared or n!=offered_serial or id!=offered_id or token!=0 or not _valid_serial(t) or not _inside(id,at) or not is_instance_valid(room):return false
	var pl=net.main.player(1)
	if pl==null or not is_instance_valid(pl.pet) or not pl.pet.puppet or key.is_empty() or key.length()>128:return false
	var next:=ENCOUNTER.new()
	room.add_child(next)
	if not next.begin_visit(key,id,false,room,{net.my_slot:pl.pet},next.reviewed_arenas(id)):
		next.queue_free();return false
	var adapter:RefCounted=CODECS[id].new()
	if not adapter.bind_guest(room,next,key,net.my_slot,t) or not adapter.receive_host(packet,1):
		adapter.clear_guest();next.queue_free();return false
	encounter=next;codec=adapter;active_id=id;token=t
	if not _activate_view(net,pl):
		_clear_room();return false
	# Hall/Knives codecs show internally; the other three only apply mesh
	# state. Common lifecycle publishes all five *after* the first fully
	# authenticated snapshot and actual camera-layer contract.
	room.show()
	_snap(pl.pet,at)
	net.rpc_id(1,"_dungeon_ack",id,n,t,int(packet.rev))
	return true

func receive_state(net:Node,n:int,packet:Dictionary)->bool:
	if not net.is_guest() or n!=offered_serial or token<=0 or not is_instance_valid(codec):return false
	if not codec.receive_host(packet,1):return false
	_update_room_layers()
	net.rpc_id(1,"_dungeon_ack",active_id,n,token,int(packet.rev))
	return true

func receive_end(net:Node,n:int,t:int,at:Vector3)->bool:
	if not net.is_guest() or n!=offered_serial or t!=token or token<=0 or not _outdoor(at):return false
	var pl=net.main.player(1)
	_clear_room();offered_id="";prepared=false
	if pl!=null and is_instance_valid(pl.pet):_snap(pl.pet,at)
	return true

func _snap(pet:Node3D,at:Vector3)->void:
	pet.global_position=at;pet.net_pos=at
	pet.reset_physics_interpolation()
	pet.camera_rebase.emit()

## Ignore own actor rows until their reliable visual lease is bound (or
## released). Other visible remote actors use exactly current private mask.
func own_row_allowed(scope:Variant)->bool:
	if not scope is Array:return false
	if scope.is_empty():return token==0
	return scope.size()==2 and scope[0]==active_id and scope[1] is int and int(scope[1])==token and token>0

func actor_scope(pet:Node3D,scope:Variant)->void:
	var id:=pet.get_instance_id()
	if token<=0 or not scope is Array or scope.size()!=2 or scope[0]!=active_id:
		_release_actor(id);return
	var mask:int=SURFACE.ROOM_MASKS[active_id]
	var entry:Dictionary=actors.get(id,{"geometry":{}})
	pet.set_meta("dungeon_visual_lease",true)
	var records:Dictionary=entry.geometry
	for old:int in records.keys():
		if not is_instance_id_valid(old):records.erase(old)
	for geo:GeometryInstance3D in pet.find_children("*","GeometryInstance3D",true,false):
		var instance:=geo.get_instance_id()
		if not records.has(instance):records[instance]=geo.layers
		geo.layers=mask
	actors[id]=entry

func _release_actor(id:int)->void:
	if not actors.has(id):return
	if is_instance_id_valid(id):
		var body=instance_from_id(id)
		if is_instance_valid(body):body.remove_meta("dungeon_visual_lease")
	var entry:Dictionary=actors.get(id,{})
	for geo_id:int in entry.get("geometry",{}):
		if is_instance_id_valid(geo_id):
			var geo=instance_from_id(geo_id)
			if is_instance_valid(geo) and geo is GeometryInstance3D:geo.layers=int(entry.geometry[geo_id])
	actors.erase(id)

func _update_room_layers()->void:
	if not is_instance_valid(room) or not CODECS.has(active_id):return
	var mask:int=SURFACE.ROOM_MASKS[active_id]
	for geo:GeometryInstance3D in view_index.room_nodes(room,"geometry"):geo.layers=mask
	for light:Light3D in view_index.room_nodes(room,"lights"):light.light_cull_mask=mask

func _exterior()->Array[DirectionalLight3D]:
	var lights:Array[DirectionalLight3D]=[]
	if not is_instance_valid(camera) or not is_instance_valid(room):return lights
	var mask:int=SURFACE.ROOM_MASKS[active_id]
	for light:DirectionalLight3D in view_index.directionals():
		if light.get_world_3d()!=camera.get_world_3d() or room.is_ancestor_of(light):continue
		var id:=light.get_instance_id()
		if not sun_masks.has(id):sun_masks[id]=light.light_cull_mask
		light.light_cull_mask&=~mask;lights.append(light)
	return lights

func _activate_view(net:Node,pl)->bool:
	camera=pl.cam.cam
	if not is_instance_valid(camera) or not view_index.begin(net.get_tree()) or not view_index.watch_room(room):return false
	prior_camera_mask=camera.cull_mask
	camera.cull_mask=int(SURFACE.ROOM_MASKS[active_id])
	_update_room_layers()
	var lights:=_exterior()
	if lights.is_empty() or not lighting.acquire(camera,room.get_dungeon_camera_environment(),camera.cull_mask,lights):return false
	actor_scope(pl.pet,[active_id,token])
	return true

func guest_visual_tick(delta:float)->void:
	if token<=0 or not is_instance_valid(codec):return
	if codec.has_method("tick_guest_visual"):codec.tick_guest_visual(delta)
	_exterior()
	_update_room_layers()

func _clear_room()->void:
	if is_instance_valid(codec):codec.clear_guest()
	codec=null
	if is_instance_valid(encounter):encounter.queue_free()
	encounter=null
	if is_instance_valid(room):room.queue_free()
	room=null
	if is_instance_valid(camera):
		lighting.release(camera)
		if prior_camera_mask>0:camera.cull_mask=prior_camera_mask
	camera=null;prior_camera_mask=0
	for id:int in sun_masks:
		if is_instance_id_valid(id):
			var light=instance_from_id(id)
			if is_instance_valid(light):light.light_cull_mask=int(sun_masks[id])
	sun_masks.clear()
	for id:int in actors.keys():_release_actor(id)
	view_index.stop()
	token=0;active_id="";prepared=false

func reset()->void:
	_clear_room()
	if is_instance_valid(surface_owner):surface_owner.queue_free()
	surface_owner=null;wanted_surfaces.clear();surface_revision=0;surface_retry=0
	offered_id="";offered_serial=0;hello_sent=false;surface_busy=false
	peers.clear();serial=0
