extends RefCounted
## Detached reliable host/guest lifecycle, independent from production NetCoop.
## Trusted resolver and guest factory are supplied by future transport owner.
## No general site activation, client damage, wallet, checkpoint or roster writes.
const VERSION:=1
const MAX_EPOCH:=2147483647
const REGISTRY:Dictionary={
 "hall_of_mirrors":["res://dungeons/hall_of_mirrors.tscn","res://scripts/dungeons/hall_dungeon_replication.gd"],
 "mountain_of_knives":["res://dungeons/mountain_of_knives.tscn","res://scripts/dungeons/knives_dungeon_replication.gd"],
 "cauldron_of_reincarnation":["res://dungeons/cauldron_of_reincarnation.tscn","res://scripts/dungeons/cauldron_replication.gd"],
 "dragon_kings_vault":["res://dungeons/dragon_kings_vault.tscn","res://scripts/dungeons/dragon_replication.gd"],
 "weaver_maidens_loom":["res://dungeons/weaver_maidens_loom.tscn","res://scripts/dungeons/dungeon_replication.gd"]
}
const GUARD_SCRIPT:="res://scripts/dungeons/dungeon_enemy_encounter.gd"
var _host:=false
var _guest:=false
var _closed:=false
var _resolve:Callable
var _verify_site:Callable
var _factory:Callable
var _forbidden_world:World3D
var _peer:=0
var _seat:=0
var _epoch:=0
var _last_token:=0
var _host_last_token:Dictionary={}
var _active:Dictionary={}
var _host_rows:Dictionary={}
var _view:SubViewport
var _room:Node3D
var _encounter:Node3D
var _codec:RefCounted

## Resolve callback(peer:int)->Dictionary must derive actual current
## admitted seat, group, token, site, room, encounter and actor from trusted
## canonical host state. Never forward a client-supplied identity into it.
func configure_host(resolve:Callable)->bool:
 if _host or _guest or not resolve.is_valid():return false
 _host=true;_resolve=resolve
 return true

## A fresh guest adapter is allocated per authenticated ENet connection.
## Site verifier(room_id,site,transform)->bool must independently check the
## trusted mount registry. Factory returns {"view":SubViewport,"room":Node3D,
## "encounter":Node3D}; it owns construction of the isolated visual world.
## Forbidden world is the actual local gameplay/authoritative world.
func configure_guest(peer:int,seat:int,forbidden_world:World3D,verify_site:Callable,factory:Callable)->bool:
 if _host or _guest or peer<=1 or seat<2 or seat>5 or not is_instance_valid(forbidden_world) or not verify_site.is_valid() or not factory.is_valid():return false
 _guest=true;_peer=peer;_seat=seat;_forbidden_world=forbidden_world;_verify_site=verify_site;_factory=factory
 return true

static func _bounded_text(v:Variant)->bool:return v is String and not v.is_empty() and v.length()<=128
static func _int(v:Variant,lo:int,hi:int)->bool:return v is int and v>=lo and v<=hi
static func _transform(v:Variant)->bool:
 if not v is Transform3D or not v.is_finite():return false
 return v.origin.length()<173205. and absf(v.basis.determinant())>.001 and v.basis.x.length()<=6. and v.basis.y.length()<=6. and v.basis.z.length()<=6.
static func _codec_for(id:String)->RefCounted:
 if not REGISTRY.has(id):return null
 var script:=load(REGISTRY[id][1]) as GDScript
 return script.new() if script!=null else null
static func _room_matches(id:String,room:Node3D,guard:Node3D)->bool:
 return REGISTRY.has(id) and is_instance_valid(room) and room.is_inside_tree() and room.scene_file_path==REGISTRY[id][0] and is_instance_valid(guard) and guard.is_inside_tree() and guard.get_script()!=null and guard.get_script().resource_path==GUARD_SCRIPT and guard.room==room and guard.profile_id==id and guard.get_world_3d()==room.get_world_3d()

func _scope(peer:int)->Dictionary:
 if not _host or peer<=1:return {}
 var s:Variant=_resolve.call(peer)
 if not s is Dictionary or not _bounded_text(s.get("id")) or not REGISTRY.has(s.id) or not _bounded_text(s.get("site")) or not _bounded_text(s.get("group")) or not _int(s.get("seat"),2,5) or not _int(s.get("token"),1,MAX_EPOCH):return {}
 if not s.get("room") is Node3D or not s.get("encounter") is Node3D or not s.get("actor") is CharacterBody3D or not _room_matches(s.id,s.room,s.encounter):return {}
 if not s.room.shared_member_valid(s.group,s.seat,s.actor,s.token) or not s.encounter.authority or not s.encounter.active or s.encounter.visit_key!=s.group or s.encounter.seats.get(s.seat)!=s.actor or not _transform(s.room.global_transform):return {}
 return s

func _header(kind:String,peer:int,row:Dictionary)->Dictionary:
 return {"v":VERSION,"kind":kind,"peer":peer,"epoch":row.epoch,"room":row.id,"site":row.site,"group":row.group,"seat":row.seat,"token":row.token}

## Emit reliable open only on already trusted, committed native admission.
## If another lifecycle is still open for peer, caller must close it first.
func host_open(peer:int)->Dictionary:
 if not _host or _host_rows.has(peer) or _epoch>=MAX_EPOCH:return {}
 var s:=_scope(peer)
 if s.is_empty() or s.token<=int(_host_last_token.get(s.seat,0)):return {}
 for id in _host_rows:
  if _host_rows[id].seat==s.seat:return {}
 var codec:=_codec_for(s.id)
 if codec==null:return {}
 _epoch+=1
 var row:Dictionary={"epoch":_epoch,"id":s.id,"site":s.site,"group":s.group,"seat":s.seat,"token":s.token,"room_instance":s.room.get_instance_id(),"guard_instance":s.encounter.get_instance_id(),"transform":s.room.global_transform,"codec":codec}
 _host_rows[peer]=row;_host_last_token[s.seat]=s.token
 var msg:=_header("open",peer,row)
 msg["transform"]=row.transform
 return msg

## Send only recipient's current exact host snapshot. Same-seat body
## handoff may replace actor but group/token and native room/guard persist.
func host_snapshot(peer:int)->Dictionary:
 if not _host or not _host_rows.has(peer):return {}
 var s:=_scope(peer);var row:Dictionary=_host_rows[peer]
 if s.is_empty() or s.id!=row.id or s.site!=row.site or s.group!=row.group or s.seat!=row.seat or s.token!=row.token or s.room.get_instance_id()!=row.room_instance or s.encounter.get_instance_id()!=row.guard_instance or not s.room.global_transform.is_equal_approx(row.transform):return {}
 var packet:Dictionary=row.codec.host_packet(s.room,s.encounter,s.group,s.seat,s.actor,s.token)
 if packet.is_empty():return {}
 var msg:=_header("snapshot",peer,row);msg["packet"]=packet
 return msg

## Call after host-authenticated departure, recovery/KO, unload or before
## trusted new visit. The existing host visit need not still be active.
func host_close(peer:int)->Dictionary:
 if not _host or not _host_rows.has(peer):return {}
 var row:Dictionary=_host_rows[peer]
 _host_rows.erase(peer)
 return _header("close",peer,row)

func host_disconnect(peer:int)->void:
 if _host:_host_rows.erase(peer)

func _valid_header(m:Dictionary,kind:String,size:int)->bool:
 return m.size()==size and _int(m.get("v"),VERSION,VERSION) and m.get("kind")==kind and _int(m.get("peer"),2,MAX_EPOCH) and m.peer==_peer and _int(m.get("epoch"),1,MAX_EPOCH) and _bounded_text(m.get("room")) and REGISTRY.has(m.room) and _bounded_text(m.get("site")) and _bounded_text(m.get("group")) and _int(m.get("seat"),2,5) and m.seat==_seat and _int(m.get("token"),1,MAX_EPOCH)

func _matches(m:Dictionary)->bool:
 return not _active.is_empty() and m.epoch==_active.epoch and m.room==_active.room and m.site==_active.site and m.group==_active.group and m.seat==_active.seat and m.token==_active.token

## Reliable host open; malformed/stale/foreign messages never mutate current
## visual lease. New admitted generation must have exact trusted site.
func guest_open(m:Dictionary,sender:int)->bool:
 if not _guest or _closed or sender!=1 or not _valid_header(m,"open",10) or m.epoch<=_epoch or m.token<=_last_token or not _transform(m.get("transform")) or not bool(_verify_site.call(m.room,m.site,m.transform)):return false
 var codec:=_codec_for(m.room)
 if codec==null:return false
 var made:Variant=_factory.call(m.room,m.site,m.transform,m.group,m.seat,m.token)
 if not made is Dictionary:return false
 var view:Variant=made.get("view");var room:Variant=made.get("room");var guard:Variant=made.get("encounter")
 if not view is SubViewport or not is_instance_valid(view) or not view.is_inside_tree() or view==_view or view.world_3d==_forbidden_world or not room is Node3D or not guard is Node3D or not _room_matches(m.room,room,guard) or not view.is_ancestor_of(room) or not room.is_ancestor_of(guard) or room.get_world_3d()!=view.world_3d or not room.global_transform.is_equal_approx(m.transform) or guard.authority or not guard.active or guard.visit_key!=m.group or guard.seats.keys()!=[m.seat]:
  _discard_candidate(view)
  return false
 if not codec.bind_guest(room,guard,m.group,m.seat,m.token):
  _discard_candidate(view)
  return false
 room.hide()
 _destroy_guest()
 _view=view;_room=room;_encounter=guard;_codec=codec;_active=m.duplicate(true);_epoch=m.epoch;_last_token=m.token
 return true

func _discard_candidate(view:Variant)->void:
 # Never free the already active view or the actual gameplay world even if
 # a trusted factory accidentally returns them as its candidate.
 if view is SubViewport and is_instance_valid(view) and view!=_view and view.world_3d!=_forbidden_world:view.queue_free()

func guest_snapshot(m:Dictionary,sender:int)->bool:
 if not _guest or _closed or sender!=1 or not _valid_header(m,"snapshot",10) or not _matches(m) or not m.get("packet") is Dictionary or not is_instance_valid(_codec) or not is_instance_valid(_room):return false
 if not _codec.receive_host(m.packet,sender):return false
 _room.show()
 return true

func guest_close(m:Dictionary,sender:int)->bool:
 if not _guest or _closed or sender!=1 or not _valid_header(m,"close",9) or not _matches(m):return false
 _destroy_guest()
 return true

func guest_disconnect()->void:
 if _guest:
  _closed=true
  _destroy_guest()

func _destroy_guest()->void:
 if is_instance_valid(_codec):_codec.clear_guest()
 if is_instance_valid(_room):_room.hide()
 if is_instance_valid(_view):_view.queue_free()
 _active.clear();_view=null;_room=null;_encounter=null;_codec=null

func guest_tick(delta:float)->void:
 if _guest and not _closed and is_instance_valid(_codec) and _codec.has_method("tick_guest_visual"):_codec.tick_guest_visual(delta)

## Read-only UI/visual lease access, not campaign reward/health authority.
func guest_visual_room()->Node3D:return _room
func guest_visual_view()->SubViewport:return _view
func guest_state()->Dictionary:
 if _active.is_empty() or not is_instance_valid(_codec):return {}
 return {"room":_active.room,"site":_active.site,"group":_active.group,"epoch":_active.epoch,"seat":_seat,"token":_active.token,"receipt":_codec.private_receipt,"eligible":_codec.private_eligible,"hp":_codec.private_health}
