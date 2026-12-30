extends RefCounted
## Resident-only Jinx replication. All sources are host-side native actors.
## Acknowledgement admits presentation, never a guest command or hit.
const REPLICA_PATH := "res://scripts/world/jinx_lan_replica.gd"
const ENTER := 50.
const LEAVE := 65.
const RETRY_MS := 700
const PACKET_LIMIT := 1050
const MAX_ENTITIES := 16
var _host_known:Dictionary={}
var _guest_known:Dictionary={}
var _serial:=0
var _service_identity:=0
var _guest_control:=0
var _warning_seen:Dictionary={}
var _protections:Dictionary={}

static func resident(net)->bool:
 if not is_instance_valid(net) or not is_instance_valid(net.main):return false
 var m=net.main
 return not (m.has_method("streamed_lan_host") and m.streamed_lan_host()) and not (m.has_method("streamed_lan_guest") and m.streamed_lan_guest())

## Exact admitted actor plus authenticated connected peer. A replacement body
## or reused seat has a different lease, even with the same character name.
static func remote_peer(net,slot:int,pet:Node,require_input:=true)->int:
 if not resident(net) or int(net.mode)!=1 or not is_instance_valid(pet):return 0
 var pl=net.main.player(slot)
 if not is_instance_valid(pl) or not pl.remote or pl.leaving or pl.pet!=pet or pet.puppet:return 0
 for id in net.guests:
  if int(net.guests[id].slot)!=slot or not net._protocol_verified.has(id) or not net.multiplayer.get_peers().has(id):continue
  if require_input and not net.snow_remote_ready(slot):return 0
  return int(id)
 return 0

static func valid_key(key:String)->bool:
 if key.length()>40:return false
 var parts:=key.split(":")
 return parts.size()==2 and parts[0] in ["actor","drop","rat"] and parts[1].is_valid_int() and parts[1].to_int()>0

static func valid_envelope(key:String,row:Array)->bool:
 if not valid_key(key) or row.size()!=5 or not row[0] is String or row[0]!=key.get_slice(":",0):return false
 if not row[1] is Vector3 or not row[1].is_finite() or row[1].length()>20000.:return false
 if not row[2] is int or row[2]<0 or not row[3] is String or row[3].length()>24 or not row[4] is Array:return false
 return var_to_bytes(row).size()<=PACKET_LIMIT

func _next()->int:
 _serial+=1
 return _serial

func _lease(net,id:int)->int:
 if not net.guests.has(id):return 0
 var slot:=int(net.guests[id].slot)
 var pl=net.main.player(slot)
 if not is_instance_valid(pl) or remote_peer(net,slot,pl.pet,false)!=id:return 0
 return pl.pet.get_instance_id()

func ready_for(net,slot:int,pet:Node,key:String)->bool:
 var id:=remote_peer(net,slot,pet)
 if id<=0:return false
 var service=net.main.get_node_or_null("JinxEncounterService")
 if not is_instance_valid(service) or service.get_instance_id()!=_service_identity:return false
 var lease:Dictionary=_host_known.get(id,{})
 if int(lease.get("body",0))!=pet.get_instance_id():return false
 var known:Dictionary=lease.get("items",{})
 return bool(known.get(key,{}).get("ready",false))

## Require every remote observer in this radius to have the entity, not just
## its cursed owner. New arrivals must be excluded from native collisions
## until their current admission is acknowledged. No invisible hazard.
func clear_for_nearby(net,at:Vector3,key:String,radius:=45.)->bool:
 if int(net.mode)==0:return true
 if not resident(net) or int(net.mode)!=1:return false
 for id in net.guests:
  var pl=net.main.player(int(net.guests[id].slot))
  if not is_instance_valid(pl) or not is_instance_valid(pl.pet) or pl.leaving:continue
  if pl.pet.global_position.distance_to(at)<=radius and not ready_for(net,pl.slot,pl.pet,key):return false
 return true

## Physical bodies are excluded in both directions only until this peer's
## current offer is acknowledged. Track our own exceptions, never undo
## unrelated collision rules. This also covers newly fractured debris.
func protect_body(net,body:PhysicsBody3D,key:String)->void:
 if not is_instance_valid(body):return
 var id:=body.get_instance_id()
 var memo:Dictionary=_protections.get(id,{"body":weakref(body),"peers":{}})
 var existing:Dictionary=memo.peers
 var blocked:Dictionary={}
 if resident(net) and int(net.mode)==1:
  for peer_id in net.guests:
   var pl=net.main.player(int(net.guests[peer_id].slot))
   if not is_instance_valid(pl) or not is_instance_valid(pl.pet) or not pl.pet is PhysicsBody3D or pl.leaving:continue
   var p:PhysicsBody3D=pl.pet
   if not ready_for(net,pl.slot,p,key):blocked[p.get_instance_id()]=p
 for oid in existing.keys():
  if blocked.has(oid):continue
  var r:Dictionary=existing[oid]
  var p=r.pet.get_ref()
  if is_instance_valid(p):
   if r.body_added:body.remove_collision_exception_with(p)
   if r.pet_added:p.remove_collision_exception_with(body)
  existing.erase(oid)
 for oid in blocked:
  if existing.has(oid):continue
  var p:PhysicsBody3D=blocked[oid]
  var body_add:bool=not body.get_collision_exceptions().has(p)
  var pet_add:bool=not p.get_collision_exceptions().has(body)
  if body_add:body.add_collision_exception_with(p)
  if pet_add:p.add_collision_exception_with(body)
  existing[oid]={"pet":weakref(p),"body_added":body_add,"pet_added":pet_add}
 if existing.is_empty():_protections.erase(id)
 else:_protections[id]=memo

func host_sync(net)->void:
 if not resident(net) or int(net.mode)!=1:return
 for oid in _protections.keys():
  if not is_instance_valid(_protections[oid].body.get_ref()):_protections.erase(oid)
 var service=net.main.get_node_or_null("JinxEncounterService")
 var sid:int=service.get_instance_id() if is_instance_valid(service) else 0
 if sid!=_service_identity:
  for peer_id in _host_known:
   if _lease(net,int(peer_id))<=0:continue
   for key in _host_known[peer_id].items:
    net.rpc_id(peer_id,"_jinx_revoke",key,int(_host_known[peer_id].items[key].generation),_next())
  _host_known.clear();_service_identity=sid
 var entities:Dictionary=service.network_entities() if sid>0 and service.has_method("network_entities") else {}
 for id in _host_known.keys():
  if _lease(net,int(id))<=0:_host_known.erase(id)
 for id in net.guests:
  var body:=_lease(net,int(id))
  if body<=0:continue
  var old:Dictionary=_host_known.get(id,{})
  if int(old.get("body",0))!=body:
   # Explicitly revoke old body offers on a character change, then issue new.
   for key in old.get("items",{}):
    net.rpc_id(id,"_jinx_revoke",key,int(old.items[key].generation),_next())
   old={"body":body,"items":{}}
   _host_known[id]=old
  var known:Dictionary=old.items
  var pl=net.main.player(int(net.guests[id].slot))
  var nearby:Dictionary={}
  for key in entities:
   if nearby.size()>=MAX_ENTITIES:break
   var row:Array=entities[key]
   if not valid_envelope(key,row):continue
   if row[1].distance_to(pl.pet.global_position)<=(LEAVE if known.has(key) else ENTER):nearby[key]=row
  for key in known.keys():
   if nearby.has(key):continue
   net.rpc_id(id,"_jinx_revoke",key,int(known[key].generation),_next())
   known.erase(key)
  for key in nearby:
   var row:Array=nearby[key]
   if not known.has(key):
    var generation:=_next()
    known[key]={"generation":generation,"ready":false,"sent":Time.get_ticks_msec(),"tag":row[3],"event":row[2]}
    net.rpc_id(id,"_jinx_offer",key,generation,generation,row)
    continue
   var item:Dictionary=known[key]
   if not item.ready:
    if Time.get_ticks_msec()-int(item.sent)>=RETRY_MS:
     item.sent=Time.get_ticks_msec()
     net.rpc_id(id,"_jinx_offer",key,int(item.generation),_next(),row)
    continue
   var urgent:bool=item.tag!=row[3] or int(item.event)!=int(row[2])
   item.tag=row[3];item.event=row[2]
   if urgent:net.rpc_id(id,"_jinx_event",key,int(item.generation),_next(),row)
   else:net.rpc_id(id,"_jinx_pose",key,int(item.generation),_next(),row)

func host_ack(net,id:int,key:String,generation:int)->bool:
 if not valid_key(key) or generation<=0:return false
 var service=net.main.get_node_or_null("JinxEncounterService")
 if not is_instance_valid(service) or service.get_instance_id()!=_service_identity:return false
 var body:=_lease(net,id)
 var lease:Dictionary=_host_known.get(id,{})
 if body<=0 or int(lease.get("body",0))!=body:return false
 var known:Dictionary=lease.get("items",{})
 if not known.has(key) or int(known[key].generation)!=generation:return false
 known[key].ready=true
 return true

func host_drop(id:int)->void:
 _host_known.erase(id)

func host_warn(net,slot:int,pet:Node,key:String,incident:int)->bool:
 if not ready_for(net,slot,pet,key):return false
 var id:=remote_peer(net,slot,pet)
 var generation:int=_host_known[id].items[key].generation
 net.rpc_id(id,"_jinx_warning",key,generation,incident)
 return true

static func _guest_valid(net)->bool:
 return resident(net) and net.is_guest() and net._protocol_verified.has(1) and net.main.is_playing()

func _remove(key:String)->void:
 var old:Dictionary=_guest_known.get(key,{})
 var n=old.get("replica")
 if is_instance_valid(n):
  n.hide();n.queue_free()
 _guest_known.erase(key)

func guest_offer(net,key:String,generation:int,serial:int,row:Array)->bool:
 if not _guest_valid(net) or generation<=0 or serial<generation or not valid_envelope(key,row):return false
 if not _guest_known.has(key) and serial<=_guest_control:return false
 _guest_control=maxi(_guest_control,serial)
 var old:Dictionary=_guest_known.get(key,{})
 if int(old.get("generation",0))==generation and is_instance_valid(old.get("replica")):
  net.rpc_id(1,"_jinx_ack",key,generation)
  return true
 if generation<int(old.get("generation",0)) or _guest_known.size()>=MAX_ENTITIES and old.is_empty():return false
 _remove(key)
 var script=load(REPLICA_PATH)
 if script==null:return false
 var n=script.new()
 if not n.configure(key,row):
  n.free();return false
 net.main.add_child(n)
 if not n.apply_row(row,true,false):
  n.queue_free();return false
 _guest_known[key]={"generation":generation,"serial":serial,"event":row[2],"replica":n}
 # Assets were certified and all visual children actually entered the scene.
 # Wait one frame so a title/load handoff cannot accidentally ACK a dead node.
 _ack_after_frame(net,key,generation,n)
 return true

func _ack_after_frame(net,key:String,generation:int,n:Node)->void:
 await net.get_tree().process_frame
 if not _guest_valid(net) or not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():return
 var item:Dictionary=_guest_known.get(key,{})
 if int(item.get("generation",0))==generation and item.get("replica")==n:net.rpc_id(1,"_jinx_ack",key,generation)

func guest_pose(net,key:String,generation:int,serial:int,row:Array,reliable_event:bool)->bool:
 if not _guest_valid(net) or not valid_envelope(key,row):return false
 var item:Dictionary=_guest_known.get(key,{})
 if int(item.get("generation",0))!=generation or not is_instance_valid(item.get("replica")):return false
 var fresh_event:bool=reliable_event and int(row[2])>int(item.event)
 if serial<=int(item.serial):
  if fresh_event:item.replica.apply_event(row);item.event=row[2]
  return false
 if not item.replica.apply_row(row,false,fresh_event):return false
 item.serial=serial
 if fresh_event:item.event=row[2]
 return true

func guest_revoke(net,key:String,generation:int,serial:int)->void:
 if not _guest_valid(net) or not valid_key(key) or serial<=_guest_control or generation<=0:return
 _guest_control=serial
 if int(_guest_known.get(key,{}).get("generation",0))==generation:_remove(key)

func guest_warning(net,key:String,generation:int,incident:int)->bool:
 if not _guest_valid(net) or incident<=0 or key!="actor:%d"%incident or int(_guest_known.get(key,{}).get("generation",0))!=generation or _warning_seen.has("%s:%d"%[key,generation]):return false
 var n=net.main.narrator
 var pl=net.main.player(1)
 if not is_instance_valid(n) or not is_instance_valid(pl) or not is_instance_valid(pl.pet) or not n.can_warn_jinx():return false
 _warning_seen["%s:%d"%[key,generation]]=true
 if _warning_seen.size()>64:_warning_seen.erase(_warning_seen.keys()[0])
 return n.warn_jinx(pl.pet)

func reset()->void:
 for key in _guest_known.keys():_remove(key)
 _host_known.clear();_guest_known.clear();_warning_seen.clear()
 # The remaining native local actors may outlive stopping LAN; their own
 # next protect_body call releases our exceptions. Preserve ownership here.
 _serial=0;_guest_control=0;_service_identity=0
