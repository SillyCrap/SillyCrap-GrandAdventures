extends RefCounted
## Detached typed Cauldron host-to-guest presentation snapshot. No RPC or
## world, checkpoint, wallet, receipt, puzzle or damage authority.
const ROOM := "cauldron_of_reincarnation"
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
var _ringing:Array = [false,false,false]
var private_receipt := false
var private_eligible := false
var private_health := 3

static func _native_pair(room:Node3D,encounter:Node3D)->bool:
 if not is_instance_valid(room) or not is_instance_valid(encounter):return false
 var room_script:Script=room.get_script();var combat_script:Script=encounter.get_script()
 return is_instance_valid(room_script) and is_instance_valid(combat_script) and room_script.resource_path=="res://scripts/dungeons/cauldron_of_reincarnation.gd" and combat_script.resource_path=="res://scripts/dungeons/dungeon_enemy_encounter.gd"

static func _identity(key:String,seat:int,token:int)->bool:
 return not key.is_empty() and key.length()<=128 and seat>=1 and seat<=5 and token>0 and token<=MAX_REV

func host_packet(room:Node3D,encounter:Node3D,key:String,seat:int,actor:CharacterBody3D,token:int)->Dictionary:
 if not _identity(key,seat,token) or not _native_pair(room,encounter) or not is_instance_valid(actor):return {}
 if not room.shared_member_valid(key,seat,actor,token) or not encounter.authority or not encounter.active or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.get(seat)!=actor:return {}
 if _revision>=MAX_REV:return {}
 _revision+=1
 var e:Dictionary=encounter.snapshot()
 var bells:Array=[];var ringing:Array=[]
 for i in 3:
  bells.append(room._bells[i].rotation.z)
  ringing.append(is_instance_valid(room._bell_tweens[i]) and room._bell_tweens[i].is_running())
 # The actual visual exhale is recorded in the original shader; do not invent
 # a phase or advance the authoritative atmosphere clock on the guest.
 var pressure:Variant=room._flow.get_shader_parameter("chamber_pressure")
 var exhale:Variant=room._flow.get_shader_parameter("chamber_exhale")
 # Until the shared breath driver first writes the uniform Godot exposes
 # null: exact original shader defaults are both zero.
 if pressure==null:pressure=0.
 if exhale==null:exhale=0.
 var p:Dictionary={"v":VERSION,"room":ROOM,"group":key,"seat":seat,"token":token,"rev":_revision,
 "step":room._step,"opened":room._opened,"gate":room._gate.position.y,"bells":bells,"ringing":ringing,"tool":room._tool.visible,"breath":pressure,"exhale":exhale,
 "guardians":e.rows,"complete":e.complete,"receipt":room.shared_claimed(seat),"eligible":room.shared_reward_eligible(key,seat,actor,token),"hp":int(encounter.health.get(seat,0))}
 return p if _valid(p,room,encounter) else {}

func bind_guest(room:Node3D,encounter:Node3D,key:String,seat:int,token:int)->bool:
 if _visual or not _identity(key,seat,token) or not _native_pair(room,encounter) or not is_instance_valid(room._gate) or room._owner!=0 or not room.shared_group_key().is_empty():return false
 if not encounter.active or encounter.authority or encounter.visit_key!=key or encounter.profile_id!=ROOM or encounter.room!=room or encounter.seats.keys()!=[seat]:return false
 _room=room;_encounter=encounter;_key=key;_seat=seat;_token=token;_visual=true;_received=-1;_ringing=[false,false,false]
 room.set_physics_process(false)
 for n in room.find_children("*","CollisionObject3D",true,false):
  n.collision_layer=0;n.collision_mask=0
  if n is AnimatableBody3D:n.sync_to_physics=false
 return true

func clear_guest()->void:
 if not _visual:return
 if is_instance_valid(_encounter):_encounter.end_visit()
 if is_instance_valid(_room):
  for tone in _room._tones:tone.stop()
 _visual=false;_room=null;_encounter=null;_key="";_seat=0;_token=0;_received=-1;_ringing=[false,false,false]
 private_receipt=false;private_eligible=false;private_health=3

func receive_host(packet:Dictionary,sender:int)->bool:
 if sender!=1 or not _visual or not is_instance_valid(_room) or not is_instance_valid(_encounter) or _encounter.authority:return false
 if not _valid(packet,_room,_encounter) or packet.group!=_key or packet.seat!=_seat or packet.token!=_token or packet.rev<=_received:return false
 if not _encounter.apply_host_snapshot({"visit":_key,"revision":packet.rev,"rows":packet.guardians,"complete":packet.complete}):return false
 _received=packet.rev
 _room._step=packet.step;_room._opened=packet.opened
 _room._gate.position.y=packet.gate
 for i in 3:
  _room._channels[i].visible=i<packet.step
  _room._indicators[i].material_override=_room._lit if i<packet.step else _room._dull
  _room._bells[i].rotation.z=packet.bells[i]
  if packet.ringing[i] and not _ringing[i] and DisplayServer.get_name()!="headless":_room._tones[i].play()
  _ringing[i]=packet.ringing[i]
 _room._tool.visible=packet.tool
 # Invert source amplitude only where meaningful; endpoints have zero visual
 # exhale and no need to infer hold/inhale/exhale direction.
 var envelope:=sin(PI*(1.0-float(packet.breath)))
 var phase:=clampf(float(packet.exhale)/envelope,0.,1.) if envelope>0.00001 else 0.
 _room.set_dungeon_breath(packet.breath,phase)
 private_receipt=packet.receipt;private_eligible=packet.eligible;private_health=packet.hp
 return true

## Native shader TIME animates only the visual honey/mist. Bell swing and gate
## are actual host samples, not locally simulated or guessed from step.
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
 if p.size()!=19 or not _int(p.get("v"),VERSION,VERSION) or not _text(p.get("room"),64) or p.get("room")!=ROOM or not _text(p.get("group"),128) or not _int(p.get("seat"),1,5) or not _int(p.get("token"),1,MAX_REV) or not _int(p.get("rev"),1,MAX_REV):return false
 if not _identity(p.group,p.seat,p.token):return false
 if not _int(p.get("step"),0,3) or not _number(p.get("gate"),1.799,4.501):return false
 for k in ["opened","tool","complete","receipt","eligible"]:
  if not _bool(p.get(k)):return false
 if p.opened!=(p.step==3) or (not p.opened and absf(float(p.gate)-1.8)>.002):return false
 if not p.get("bells") is Array or p.bells.size()!=3 or not p.get("ringing") is Array or p.ringing.size()!=3:return false
 for i in 3:
  if not _number(p.bells[i],-.056,.091) or not _bool(p.ringing[i]):return false
 if not _number(p.get("breath"),0.,1.) or not _number(p.get("exhale"),0.,1.) or float(p.exhale)>sin(PI*(1.-float(p.breath)))+.00001:return false
 if not _int(p.get("hp"),0,3) or (p.receipt and (not p.eligible or not p.opened or not p.complete or float(p.gate)<4.1)):return false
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
