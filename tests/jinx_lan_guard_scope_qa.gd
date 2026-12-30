extends SceneTree
const WIRE=preload("res://scripts/world/jinx_lan_wire.gd")
const REPLICA=preload("res://scripts/world/jinx_lan_replica.gd")
class Seat extends Node:
 var slot:=2
 var remote:=true
 var leaving:=false
 var pet:CharacterBody3D
class PetBody extends CharacterBody3D:
 var puppet:=false
class Host extends Node3D:
 var seat:Seat
 var streamed:=false
 func player(slot:int):return seat if slot==2 else null
 func streamed_lan_host()->bool:return streamed
 func streamed_lan_guest()->bool:return false
 func is_playing()->bool:return true
class WireNet extends Node:
 var main:Host
 var mode:=1
 var guests:Dictionary={}
 var _protocol_verified:Dictionary={}
 func snow_remote_ready(_slot:int)->bool:return true
 func is_guest()->bool:return false
var pass_count:=0
var fail_count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1;print("PASS ",label)
 else:fail_count+=1;printerr("FAIL ",label)
func run()->void:
 var host=Host.new();host.name="Main";root.add_child(host)
 var seat=Seat.new();host.add_child(seat);host.seat=seat
 var pet=PetBody.new();host.add_child(pet);seat.pet=pet
 var body=CharacterBody3D.new();host.add_child(body)
 var unrelated=CharacterBody3D.new();host.add_child(unrelated)
 var net=WireNet.new();net.main=host;host.add_child(net)
 net.guests[2]={"slot":2,"blocked":false,"last":Time.get_ticks_msec()};net._protocol_verified[2]=true
 var wire=WIRE.new()
 check(WIRE.remote_peer(net,2,pet)==0,"disconnected peer cannot own remote seat")
 check(not wire.host_ack(net,2,"actor:1",1),"forged/disconnected ACK denied")
 check(not wire.ready_for(net,2,pet,"actor:1"),"unadmitted actor not ready")
 check(not wire.ready_for(net,2,pet,"drop:1"),"separate unadmitted drop not ready")
 check(not wire.clear_for_nearby(net,Vector3.ZERO,"drop:1"),"nearby unacknowledged bystander blocks drop risk")
 body.add_collision_exception_with(unrelated)
 wire.protect_body(net,body,"actor:1")
 check(body.get_collision_exceptions().has(pet),"unadmitted body's outgoing physical exclusion")
 check(pet.get_collision_exceptions().has(body),"unadmitted Pet's incoming physical exclusion")
 check(body.get_collision_exceptions().has(unrelated),"unrelated existing exception retained")
 wire.protect_body(net,body,"actor:1")
 check(body.get_collision_exceptions().count(pet)==1,"idempotent repeated refresh")
 var replacement=PetBody.new();host.add_child(replacement);seat.pet=replacement
 wire.protect_body(net,body,"actor:1")
 check(not body.get_collision_exceptions().has(pet) and not pet.get_collision_exceptions().has(body),"old replaced body exception released")
 check(body.get_collision_exceptions().has(replacement) and replacement.get_collision_exceptions().has(body),"replacement fresh body protected")
 check(not wire.ready_for(net,2,replacement,"actor:1"),"replacement never inherits admission")
 net.mode=0
 wire.protect_body(net,body,"actor:1")
 check(not body.get_collision_exceptions().has(replacement) and not replacement.get_collision_exceptions().has(body),"offline clears both owned exceptions")
 check(body.get_collision_exceptions().has(unrelated),"offline preserves unrelated exception")
 net.mode=1;host.streamed=true
 check(not WIRE.resident(net),"streamed host remains unsupported")
 check(not wire.clear_for_nearby(net,Vector3.ZERO,"drop:1"),"streamed hazard gate closed")
 var packed:=PackedFloat32Array()
 for i in 22:packed.append_array(PackedFloat32Array([i,2.,0.,3.,0.,0.,0.,1.]))
 var row:Array=["drop",Vector3.ZERO,2,"fracture",["piano",Transform3D.IDENTITY,Vector3.ZERO,Vector2(1.8,1.2),1.,packed,Vector3.ZERO,true]]
 var size:=var_to_bytes(row).size()
 check(size<=WIRE.PACKET_LIMIT and size>=704 and WIRE.valid_envelope("drop:20",row),"all 22 actual piano fragment pose indices fit one bounded packet (%d bytes)"%size)
 var presentation=REPLICA.new();presentation.kind="drop";presentation.asset="piano"
 check(presentation._valid(row),"full certified piece pose envelope structurally valid")
 var wrong=row.duplicate(true);wrong[4][5][8]=0.
 check(not presentation._valid(wrong),"duplicate fragment identity refused")
 wrong=row.duplicate(true);wrong[4][5][4]=5.
 check(not presentation._valid(wrong),"invalid fragment orientation refused")
 wrong=row.duplicate(true);wrong[4][0]="pot"
 check(not presentation._valid(wrong),"unavailable prop kind refused")
 check(not WIRE.valid_envelope("actor:1",row),"cross-kind row refused")
 check(not WIRE.valid_envelope("drop:0",row),"invalid entity identity refused")
 wrong=row.duplicate(true);wrong[1]=Vector3.INF
 check(not WIRE.valid_envelope("drop:20",wrong),"nonfinite transform origin refused")
 wrong=row.duplicate(true);wrong[4].append("x".repeat(1100))
 check(not WIRE.valid_envelope("drop:20",wrong),"oversized packet refused")
 presentation.free()
 print("JINX_WIRE_SCOPE ",pass_count,"/",pass_count+fail_count," packet bytes ",size)
 host.queue_free()
 quit(fail_count)
