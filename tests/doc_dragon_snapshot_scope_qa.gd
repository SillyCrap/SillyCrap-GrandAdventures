extends SceneTree
## Small codec-only delayed snapshot fixture. Real native Dragon scene,
## encounter, guardian replica creation and production receive validation.
## Synthetic packet ordering at the authenticated sender boundary is scoped:
## no live host gameplay, wallet grant or combat defeat claim is fabricated.
const CODEC:=preload("res://scripts/dungeons/dragon_replication.gd")
var passes:=0
var fails:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passes+=int(ok);fails+=int(not ok);print("DRAGON SNAPSHOT ", "PASS " if ok else "FAIL ",label)
func packet()->Dictionary:
 return {"v":1,"room":CODEC.ROOM,"group":"scope_visit","seat":2,"token":17,"rev":1,"intake":false,"spillway":false,"water":-2.75,"raft":-2.75,"bridge":4.3,"rotors":[0.,0.],"pearl":true,"pearl_angle":0.,"breath":0.,"exhaling":0.,"guardians":[],"complete":false,"receipt":false,"eligible":true,"hp":3}
func run()->void:
 var room:Node3D=load("res://dungeons/dragon_kings_vault.tscn").instantiate()
 root.add_child(room);current_scene=room
 var actor:=CharacterBody3D.new();room.add_child(actor)
 var enc_source=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");var encounter:Node3D=enc_source.new();room.add_child(encounter)
 var adapter:=CODEC.new()
 check(encounter.begin_visit("scope_visit",CODEC.ROOM,false,room,{2:actor},enc_source.reviewed_arenas(CODEC.ROOM)),"actual native non-authoritative encounter")
 check(adapter.bind_guest(room,encounter,"scope_visit",2,17),"actual production typed Dragon guest bind")
 var baseline:=packet()
 check(adapter.receive_host(baseline,1) and not room.spillway and not encounter.complete and not adapter.private_receipt,"actual authenticated baseline remains unsolved/private")
 # Host-side file markers must not imply a guest network update.
 for i:int in 4:await physics_frame
 check(not room.spillway and not encounter.complete and not adapter.private_receipt,"delay before next actual snapshot cannot advance native projection")
 var solved:=baseline.duplicate(true)
 solved.rev=2;solved.intake=true;solved.spillway=true;solved.water=-.32;solved.raft=0.;solved.bridge=0.;solved.rotors=[1.6,1.6];solved.complete=true
 for i:int in encounter.spawn_slots.size():
  var slot:Dictionary=encounter.spawn_slots[i]
  var row:Array=[room.to_global(slot.at),Transform3D.IDENTITY,"idle",0.,0,5,false,0.,0.,"defeat",false,true,["",Vector3.ZERO,"",0.,-1.,0],[]]
  solved.guardians.append([i,slot.commander,row])
 check(not adapter.receive_host(solved,2) and not room.spillway,"nonhost sender cannot advance solved projection")
 var invalid:=solved.duplicate(true);invalid.guardians[0][2][4]=1
 check(not adapter.receive_host(invalid,1) and not room.spillway,"host packet claiming complete with live guardian rejected")
 check(adapter.receive_host(solved,1),"actual valid delayed host snapshot accepted")
 check(room.spillway and absf(room.bridge.position.y)<.025 and encounter.complete and not adapter.private_receipt,"bounded guest assertion condition true after actual authenticated projection, before receipt")
 check(encounter.actors.size()==2 and not encounter.authority,"native actual guardian replicas present; never host combat authority")
 check(not adapter.receive_host(baseline,1),"stale baseline cannot reopen solved projection")
 var malformed:=solved.duplicate(true);malformed.rev=3;malformed.receipt=true;malformed.bridge=.5
 check(not adapter.receive_host(malformed,1) and not adapter.private_receipt,"invalid early receipt cannot mint even on authenticated boundary")
 var receipt:=solved.duplicate(true);receipt.rev=3;receipt.receipt=true
 check(adapter.receive_host(receipt,1) and adapter.private_receipt and encounter.complete and room.spillway and room.bridge.position.y<.025,"actual authenticated private receipt requires all solved state")
 adapter.clear_guest()
 check(not adapter.private_receipt and not encounter.active,"native clear invalidates private receipt and encounter")
 room.queue_free();await process_frame
 print("DRAGON SNAPSHOT RESULT ",passes,"/",passes+fails);quit(int(fails>0))
