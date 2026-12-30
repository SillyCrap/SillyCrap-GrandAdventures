extends RefCounted
const MECHANISM_AUDIO=preload("res://scripts/dungeons/dungeon_mechanism_audio.gd")
## Detached typed Dragon host-to-guest presentation snapshot. No RPC or
## world, checkpoint, wallet, receipt, puzzle or damage authority.
const ROOM := "dragon_kings_vault"
const VERSION := 1
const MAX_PACKET := 8192
const MAX_REV := 2147483647
var _revision := 0
var _received := -1
var _key := ""
var _seat := 0
var _token := 0
var _room:Node3D
var _encounter:Node3D
var _visual := false
var private_receipt := false
var private_eligible := false
var private_health := 3

static func _native_pair(room:Node3D,encounter:Node3D)->bool:
 if not is_instance_valid(room) or not is_instance_valid(encounter):return false
 var room_script:Script=room.get_script();var combat_script:Script=encounter.get_script()
 return is_instance_valid(room_script) and is_instance_valid(combat_script) and room_script.resource_path=="res://scripts/dungeons/dragon_kings_vault.gd" and combat_script.resource_path=="res://scripts/dungeons/dungeon_enemy_encounter.gd"

static func _identity(key:String,seat:int,token:int)->bool:
 return not key.is_empty() and key.length()<=128 and seat>=1 and seat<=5 and token>0 and token<=MAX_REV

func host_packet(room:Node3D,encounter:Node3D,key:String,seat:int,actor:CharacterBody3D,token:int)->Dictionary:
 if not _identity(key,seat,token) or not _native_pair(room,encounter) or not is_instance_valid(actor):return {}
 if not room.shared_member_valid(key,seat,actor,token) or not encounter.authority or not encounter.active or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.get(seat)!=actor:return {}
 if _revision>=MAX_REV:return {}
 _revision+=1
 var e:Dictionary=encounter.snapshot()
 var p:Dictionary={"v":VERSION,"room":ROOM,"group":key,"seat":seat,"token":token,"rev":_revision,
 "intake":room.intake,"spillway":room.spillway,"water":room.water_height,"raft":room.float_height,"bridge":room.bridge_height,
 "rotors":[room.rotors[0].rotation.z,room.rotors[1].rotation.z],"pearl":room.pearl.visible,"pearl_angle":fposmod(room.pearl_globe.rotation.y,TAU),
 "breath":room.dimension_breath,"exhaling":room.dimension_exhaling,
 "guardians":e.rows,"complete":e.complete,"receipt":room.shared_claimed(seat),"eligible":room.shared_reward_eligible(key,seat,actor,token),"hp":int(encounter.health.get(seat,0))}
 return p if _valid(p,room,encounter) else {}

func bind_guest(room:Node3D,encounter:Node3D,key:String,seat:int,token:int)->bool:
 if _visual or not _identity(key,seat,token) or not _native_pair(room,encounter) or not is_instance_valid(room.bridge) or room.owner_seat!=0 or not room.shared_group_key().is_empty():return false
 if not encounter.active or encounter.authority or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.keys()!=[seat]:return false
 _room=room;_encounter=encounter;_key=key;_seat=seat;_token=token;_visual=true;_received=-1
 room.set_physics_process(false)
 room.set_process(false)
 for n in room.find_children("*","CollisionObject3D",true,false):
  n.collision_layer=0;n.collision_mask=0
  if n is AnimatableBody3D:n.sync_to_physics=false
 return true

func clear_guest()->void:
 if not _visual:return
 if is_instance_valid(_encounter):_encounter.end_visit()
 if is_instance_valid(_room):MECHANISM_AUDIO.stop(_room)
 _visual=false;_room=null;_encounter=null;_key="";_seat=0;_token=0;_received=-1
 private_receipt=false;private_eligible=false;private_health=3

func receive_host(packet:Dictionary,sender:int)->bool:
 if sender!=1 or not _visual or not is_instance_valid(_room) or not is_instance_valid(_encounter) or _encounter.authority:return false
 if not _valid(packet,_room,_encounter) or packet.group!=_key or packet.seat!=_seat or packet.token!=_token or packet.rev<=_received:return false
 if not _encounter.apply_host_snapshot({"visit":_key,"revision":packet.rev,"rows":packet.guardians,"complete":packet.complete}):return false
 var live:=MECHANISM_AUDIO.live_delta(_received,packet.rev)
 _received=packet.rev
 if live:
  if packet.spillway and not _room.spillway:_room.play_valve_audio(1)
  elif packet.intake and not _room.intake:_room.play_valve_audio(0)
 _room.intake=packet.intake;_room.spillway=packet.spillway
 _room.water_height=packet.water;_room.float_height=packet.raft;_room.bridge_height=packet.bridge
 # Native source visual routine sets moving meshes and original waterfall,
 # mist, vapor, under-honey lighting; collisions remain disabled.
 _room._present()
 for i in 2:_room.rotors[i].rotation.z=packet.rotors[i]
 _room.notices[0].text="RIVER OPEN • WAIT FOR RAFT" if packet.intake else "I • OPEN RIVER"
 _room.notices[1].text="BRIDGE LOWERING" if packet.spillway else "II • RELEASE BRIDGE"
 _room.pearl.visible=packet.pearl;_room.pearl_light.visible=packet.pearl
 _room.pearl_globe.rotation.y=packet.pearl_angle
 _room.set_dungeon_breath(packet.breath,packet.exhaling)
 private_receipt=packet.receipt;private_eligible=packet.eligible;private_health=packet.hp
 return true

## Native shader TIME animates honey/mist; hydraulic heights and rotary
## states are actual host samples, not locally advanced or guessed.
func tick_guest_visual(_delta:float)->void:pass

static func _number(v:Variant,lo:float,hi:float)->bool:
 return (v is float or v is int) and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func _vec(v:Variant,limit:float)->bool:
 return v is Vector3 and v.is_finite() and absf(v.x)<=limit and absf(v.y)<=limit and absf(v.z)<=limit
static func _text(v:Variant,max_len:int)->bool:
 return v is String and v.length()<=max_len
static func _bool(v:Variant)->bool:return v is bool
static func _int(v:Variant,lo:int,hi:int)->bool:return v is int and v>=lo and v<=hi

static func _valid(p:Dictionary,room:Node3D,e:Node3D)->bool:
 if p.size()!=21 or not _int(p.get("v"),VERSION,VERSION) or not _text(p.get("room"),64) or p.get("room")!=ROOM or not _text(p.get("group"),128) or not _int(p.get("seat"),1,5) or not _int(p.get("token"),1,MAX_REV) or not _int(p.get("rev"),1,MAX_REV):return false
 if not _identity(p.group,p.seat,p.token):return false
 for k in ["intake","spillway","pearl","complete","receipt","eligible"]:
  if not _bool(p.get(k)):return false
 if not _number(p.get("water"),-2.751,-.319) or not _number(p.get("raft"),-2.751,.001) or not _number(p.get("bridge"),-.001,4.301):return false
 if not p.intake and (p.spillway or absf(float(p.water)+2.75)>.002 or absf(float(p.raft)+2.75)>.002):return false
 if p.intake and absf(float(p.raft)-float(p.water)-.32)>.002 and (absf(float(p.water)+2.75)>.002 or absf(float(p.raft)+2.75)>.002):return false
 if not p.spillway and absf(float(p.bridge)-4.3)>.002:return false
 if p.spillway and float(p.raft)<-.071:return false
 if not p.get("rotors") is Array or p.rotors.size()!=2 or not _number(p.rotors[0],-.001,1.601) or not _number(p.rotors[1],-.001,1.601):return false
 if not _number(p.get("pearl_angle"),0.,TAU) or not _number(p.get("breath"),0.,1.) or not _number(p.get("exhaling"),0.,1.):return false
 if not _int(p.get("hp"),0,3) or (p.receipt and (not p.eligible or not p.intake or not p.spillway or not p.complete or float(p.bridge)>=.08)):return false
 if not p.get("guardians") is Array or p.guardians.size()>2 or p.guardians.size()>e.spawn_slots.size():return false
 var ids:Dictionary={}
 var dead:=0
 for item in p.guardians:
  if not item is Array or item.size()!=3 or not _int(item[0],0,e.spawn_slots.size()-1) or ids.has(item[0]) or not _bool(item[1]) or item[1]!=bool(e.spawn_slots[item[0]].commander):return false
  ids[item[0]]=true
  if not _row(item[2],room,e.spawn_slots[item[0]],e):return false
  if item[2][4]==0:dead+=1
 if p.complete and (dead!=e.spawn_slots.size() or dead==0):return false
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
