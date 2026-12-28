extends RefCounted
## Detached, host->guest Mountain of Knives snapshot seam. No RPC, wallet, checkpoints,
## room admission, or damage authority. The transport must bind the sender
## and the already-authenticated recipient visit on its reliable lifecycle.
const ROOM := "mountain_of_knives"
const VERSION := 1
const MAX_PACKET := 8192
const MAX_REV := 2147483647
var _revision := 0
var _received := -1
var _key := ""
var _seat := 0
var _token := 0
var _room: Node3D
var _encounter: Node3D
var _visual := false
var private_receipt := false
var private_eligible := false
var private_health := 3
var private_crossings:Array[bool]=[false,false]
var private_pending_hazard:=""

static func _identity(key:String,seat:int,token:int)->bool:
 return not key.is_empty() and key.length()<=128 and seat>=1 and seat<=5 and token>0 and token<=MAX_REV

## Host must resolve peer -> seat from its authenticated transport table.
## Passing a client-provided seat is explicitly outside this seam.
func host_packet(room:Node3D,encounter:Node3D,key:String,seat:int,actor:CharacterBody3D,token:int)->Dictionary:
 if not _identity(key,seat,token) or not is_instance_valid(room) or not is_instance_valid(encounter) or not is_instance_valid(actor):return {}
 if not room.shared_member_valid(key,seat,actor,token) or not encounter.authority or not encounter.active or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.get(seat)!=actor:return {}
 if _revision>=MAX_REV:return {}
 _revision+=1
 var e:Dictionary=encounter.snapshot()
 var member:Dictionary=room._group_members[seat]
 var stripes:Array=[]
 for stripe:MeshInstance3D in room._wind_streamers:stripes.append([stripe.position.x,stripe.visible])
 var p:Dictionary={"v":VERSION,"room":ROOM,"group":key,"seat":seat,"token":token,"rev":_revision,
 "clock":fposmod(room._clock,56.),"blade":room.blade_phase(),"wind":room.wind_phase(),"blade_x":room._blade_carriage.position.x,
 "stripes":stripes,"cleared":[room._first_cleared,room._second_cleared],"door":room._door.position.y,
 "fan":room._fan.visible,"breath":room._dimension_breath,"exhaling":room._dimension_exhale,
 "guardians":e.rows,"complete":e.complete,"receipt":room.shared_claimed(seat),
 "eligible":room.shared_reward_eligible(key,seat,actor,token),"hp":int(encounter.health.get(seat,0)),
 "personal":[member.first_cleared,member.second_cleared],"hazard":member.pending_hazard}
 return p if _valid(p,room,encounter) else {}

## Bind only a distinct presentation-only guest room + nonauthority native
## encounter created on reliable host admission. Never bind host room.
func bind_guest(room:Node3D,encounter:Node3D,key:String,seat:int,token:int)->bool:
 if _visual or not _identity(key,seat,token) or not is_instance_valid(room) or not is_instance_valid(encounter) or not is_instance_valid(room._blade_carriage) or not is_instance_valid(room._door) or not is_instance_valid(room._fan) or room._wind_streamers.size()!=9 or room._owner!=0 or not room.shared_group_key().is_empty():return false
 if not encounter.active or encounter.authority or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.keys()!=[seat]:return false
 _room=room;_encounter=encounter;_key=key;_seat=seat;_token=token;_visual=true;_received=-1
 # Disable host puzzle update and all collision authority. The visual room
 # still displays native meshes, with physics-free guest guardian actors.
 room.set_physics_process(false)
 room.hide()
 for n in room.find_children("*","CollisionObject3D",true,false):
  n.collision_layer=0;n.collision_mask=0
  if n is Area3D:n.monitoring=false;n.monitorable=false
  if n is AnimatableBody3D:n.sync_to_physics=false
  if n is AnimatableBody3D:n.sync_to_physics=false
 return true

func clear_guest()->void:
 if not _visual:return
 if is_instance_valid(_encounter):_encounter.end_visit()
 if is_instance_valid(_room):_room.hide()
 _visual=false;_room=null;_encounter=null;_key="";_seat=0;_token=0;_received=-1
 private_receipt=false;private_eligible=false;private_health=3;private_crossings.assign([false,false]);private_pending_hazard=""

## Must be called with multiplayer.get_remote_sender_id(), not client input.
## Entire packet validated before changing any guest presentation state.
func receive_host(packet:Dictionary,sender:int)->bool:
 if sender!=1 or not _visual or not is_instance_valid(_room) or not is_instance_valid(_encounter) or _encounter.authority:return false
 if not _valid(packet,_room,_encounter) or packet.group!=_key or packet.seat!=_seat or packet.token!=_token or packet.rev<=_received:return false
 if not _encounter.apply_host_snapshot({"visit":_key,"revision":packet.rev,"rows":packet.guardians,"complete":packet.complete}):return false
 _received=packet.rev
 # Native fixed bridge geometry stays unchanged. In an unowned guest
 # presentation room, run the existing zero-delta visual telegraphs only.
 # No hazard observation, recovery, crossing credit, or physics authority.
 _room._clock=packet.clock
 _room._first_cleared=packet.cleared[0];_room._second_cleared=packet.cleared[1]
 _room._physics_process(0.)
 _room._blade_carriage.position.x=packet.blade_x
 for i in 9:
  _room._wind_streamers[i].position.x=packet.stripes[i][0]
  _room._wind_streamers[i].visible=packet.stripes[i][1]
 _room._door.position.y=packet.door
 _room._fan.visible=packet.fan
 _room.set_dungeon_breath(packet.breath,packet.exhaling)
 _room.show()
 private_receipt=packet.receipt;private_eligible=packet.eligible;private_health=packet.hp
 private_crossings.assign(packet.personal);private_pending_hazard=packet.hazard
 return true

static func _number(v:Variant,lo:float,hi:float)->bool:
 return (v is float or v is int) and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func _vec(v:Variant,limit:float)->bool:
 return v is Vector3 and v.is_finite() and absf(v.x)<=limit and absf(v.y)<=limit and absf(v.z)<=limit
static func _text(v:Variant,max_len:int)->bool:
 return v is String and v.length()<=max_len
static func _bool(v:Variant)->bool:return v is bool
static func _int(v:Variant,lo:int,hi:int)->bool:return v is int and v>=lo and v<=hi

static func _valid(p:Dictionary,room:Node3D,e:Node3D)->bool:
 # Fixed key set rejects hidden wallet/checkpoint/other-seat records and
 # arbitrary nested Variants before size serialization.
 if p.size()!=23 or not _int(p.get("v"),VERSION,VERSION) or p.get("room")!=ROOM or not _text(p.get("group"),128) or not _int(p.get("seat"),1,5) or not _int(p.get("token"),1,MAX_REV) or not _int(p.get("rev"),1,MAX_REV):return false
 if not _identity(p.group,p.seat,p.token):return false
 if not _number(p.get("clock"),0.,56.) or not _number(p.get("blade_x"),-3.4001,3.4001):return false
 if not _text(p.get("blade"),8) or not _text(p.get("wind"),8):return false
 var t:=fposmod(float(p.clock),7.);var w:=fposmod(float(p.clock),8.)
 var blade:="safe" if t<3.2 else ("warning" if t<4.2 else ("danger" if t<6.2 else "reset"))
 var wind:="safe" if w<4.6 else ("warning" if w<5.6 else ("danger" if w<7.5 else "reset"))
 if p.blade!=blade or p.wind!=wind:return false
 # Blade visual state must match exact authored seven-second phase.
 var blade_x:=-3.4 if t<4.2 else (lerpf(-3.4,3.4,(t-4.2)/2.) if t<6.2 else 3.4)
 if absf(float(p.blade_x)-blade_x)>.001:return false
 if not p.get("stripes") is Array or p.stripes.size()!=9:return false
 for stripe in p.stripes:
  if not stripe is Array or stripe.size()!=2 or not _number(stripe[0],-2.9001,2.9001) or not _bool(stripe[1]) or stripe[1]!=(wind in ["warning","danger"]):return false
 for k in ["cleared","personal"]:
  if not p.get(k) is Array or p[k].size()!=2 or not _bool(p[k][0]) or not _bool(p[k][1]) or (p[k][1] and not p[k][0]):return false
 for k in ["fan","complete","receipt","eligible"]:
  if not _bool(p.get(k)):return false
 if not _number(p.get("door"),0.,5.7) or (not p.cleared[1] and p.door>.01):return false
 if not _number(p.get("breath"),0.,1.) or not _number(p.get("exhaling"),0.,1.):return false
 if not _int(p.get("hp"),0,3) or (p.receipt and (not p.eligible or not p.complete or not p.personal[1] or not p.cleared[1])):return false
 if not _text(p.get("hazard"),8) or p.hazard not in ["","blade","fall"]:return false
 if not p.get("guardians") is Array or p.guardians.size()>2 or p.guardians.size()>e.spawn_slots.size():return false
 var ids:Dictionary={}
 for item in p.guardians:
  if not item is Array or item.size()!=3 or not _int(item[0],0,e.spawn_slots.size()-1) or ids.has(item[0]) or not _bool(item[1]) or item[1]!=bool(e.spawn_slots[item[0]].commander):return false
  ids[item[0]]=true
  if not _row(item[2],room,e.spawn_slots[item[0]],e):return false
 return var_to_bytes(p).size()<=MAX_PACKET

static func _row(r:Variant,room:Node3D,slot:Dictionary,e:Node3D)->bool:
 if not r is Array or r.size()!=14 or not _vec(r[0],100000.) or not r[1] is Transform3D or not r[1].is_finite():return false
 var local:=room.to_local(r[0])
 var a:Dictionary=e.arenas[int(slot.arena)]
 if not a.bounds.grow(3.).has_point(Vector2(local.x,local.z)) or absf(local.y-float(a.floor_y))>8.:return false
 if not _vec(r[1].origin,10.) or not _vec(r[1].basis.x,6.) or not _vec(r[1].basis.y,6.) or not _vec(r[1].basis.z,6.):return false
 if not _text(r[2],32) or r[2] not in ["","idle","walk","run","attack","hit","emerge","defeated"] or not _number(r[3],0.,300.) or not _int(r[4],0,16) or not _int(r[5],1,16) or r[4]>r[5]:return false
 if not _bool(r[6]) or not _number(r[7],-10.,60.) or not _number(r[8],-10.,60.) or not _text(r[9],32) or r[9] not in ["","buried","emerge","emerging","idle","attack","impact","defeat","stunned","burrow","guard","slip","counter"]:return false
 if not _bool(r[10]) or not _bool(r[11]):return false
 var power=r[12]
 if not power is Array or power.size()!=6 or not _text(power[0],16) or power[0] not in ["","gloves","honey"] or not _vec(power[1],100000.) or not _text(power[2],16) or power[2] not in ["","gloves","honey"] or not _number(power[3],0.,300.) or not _number(power[4],-1.,60.) or not _int(power[5],0,1):return false
 var splat=r[13]
 if not splat is Array or splat.size() not in [0,4]:return false
 if splat.size()==4 and (not _vec(splat[0],100000.) or not _vec(splat[1],2.) or not _vec(splat[2],2.) or not _number(splat[3],0.,30.)):return false
 return true
