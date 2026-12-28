extends Node3D
const DIRECTOR=preload("res://scripts/dungeons/dungeon_enemy_encounter.gd")
const HALL=preload("res://dungeons/hall_of_mirrors.tscn")
const PORT:=43077
var peer:ENetMultiplayerPeer
var remote:=0
var passed:=0
var failed:=0
class Probe extends CharacterBody3D:
 var controlled=true
 var puppet=false
 var frozen=false
 var fainted=false
 var death_active=false
 var menu_input_blocked=false
 func can_return_to_checkpoint()->bool:return true
 func _ready():
  var s=BoxShape3D.new();s.size=Vector3(.9,1.543586,.9)
  var c=CollisionShape3D.new();c.shape=s;c.position.y=s.size.y*.5;add_child(c)
  collision_layer=2;collision_mask=1
 func _physics_process(dt):
  if not is_on_floor():velocity.y-=30.*dt
  move_and_slide()
 func gusted(_dir:Vector3,_fast:float):pass
 func set_injury_health(_h:int,_source:StringName):pass
 func clear_injury_health(_source:StringName):pass
 func die(_impact:Vector3,_hard:bool,_region:String)->bool:return false
func check(v:bool,label:String):
 if v:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func send(to:int,payload:Dictionary)->void:
 peer.set_target_peer(to);peer.transfer_mode=MultiplayerPeer.TRANSFER_MODE_RELIABLE
 var err=peer.put_packet(var_to_bytes(payload))
 if err!=OK:printerr("ENet send error ",err)
func _ready():
 var host="--host" in OS.get_cmdline_user_args()
 var room=HALL.instantiate();add_child(room)
 var body=Probe.new();add_child(body);body.global_position=room.to_global(Vector3(-8.4,.08,25.2))
 var d=DIRECTOR.new();add_child(d)
 var areas=[{"bounds":Rect2(-10.5,20.,21.,8.),"floor_y":0.,"anchors":[Vector3(-8.4,0,21.1),Vector3(8.4,0,25.6)],"protected":[Rect2(-2.,20.,4.,8.)],"commanders":[]}]
 check(d.begin_visit("real-enet-hall","hall_of_mirrors",host,room,{1:body},areas),"visit role installed")
 peer=ENetMultiplayerPeer.new()
 peer.peer_connected.connect(func(id:int):remote=id)
 if host:
  peer.set_bind_ip("127.0.0.1")
  check(peer.create_server(PORT,1)==OK,"actual loopback ENet server")
 else:check(peer.create_client("127.0.0.1",PORT)==OK,"actual loopback ENet client")
 if failed:finish(host);return
 var sent:=false;var received:=false;var stale_ok:=false;var forged:=false;var ack:=false;var first:Dictionary={}
 for i in 1700:
  await get_tree().physics_frame
  peer.poll()
  if host and remote>1 and not sent and d.actors.size()==2:
   first=d.snapshot()
   send(remote,{"kind":"host_visual","row":first})
   send(remote,{"kind":"host_visual","row":first})
   sent=true
  if not host and peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED and not forged:
   # Unsolicited guest claim intentionally reaches actual host transport.
   send(1,{"kind":"forged_visual","row":{"visit":"real-enet-hall","revision":99999,"rows":[],"complete":true}})
   forged=true
  while peer.get_available_packet_count()>0:
   var sender=peer.get_packet_peer()
   var data=bytes_to_var(peer.get_packet())
   if not data is Dictionary:continue
   if host:
    if data.get("kind")=="forged_visual":
     check(sender==remote and not d.apply_host_snapshot(data.row) and not d.may_claim_reward(),"guest-supplied completion rejected by host authority")
     received=true
    elif data.get("kind")=="test_ack":
     ack=true
   elif sender==1 and data.get("kind")=="host_visual":
    if not received:
     check(d.apply_host_snapshot(data.row),"guest authentic host snapshot applied")
     check(d.actors.size()==2,"actual imported guardian replicas instantiated")
     for a in d.actors.values():
      check(a.network_replica and a.collision_layer==0 and a.collision_mask==0 and a.anim.has_animation("attack"),"real native guest replica animation, no damage collision")
     check(not d.may_claim_reward() and d.snapshot().is_empty(),"guest cannot issue final combat grant or host snapshot")
     received=true
    else:
     check(not d.apply_host_snapshot(data.row),"same revision refused across real ENet")
     send(1,{"kind":"test_ack"});stale_ok=true
  if host and sent and received and ack:
   check(not d.may_claim_reward(),"live host pack still blocks claim despite forged client completion")
   check(d.actors.size()==2,"host retains actual authoritative pack")
   break
  elif not host and stale_ok:
   await get_tree().create_timer(.3).timeout;peer.poll();break
 if host:check(sent and received and ack,"real ENet host received forgery and test acknowledgement")
 else:check(received and stale_ok,"real ENet guest completed snapshot/stale review")
 d.end_visit();peer.close();finish(host)
func finish(host:bool):
 print("DUNGEON_ENEMY_ENET_", "HOST" if host else "GUEST"," ",passed,"/",passed+failed," passed")
 get_tree().quit(0 if failed==0 else 1)
