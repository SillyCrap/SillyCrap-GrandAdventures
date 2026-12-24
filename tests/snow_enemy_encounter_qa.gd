extends SceneTree
const DIRECTOR := preload("res://scripts/snow_enemy_encounters.gd")
var passed := 0
var failed := 0
class DummyNet:
 extends RefCounted
 var mode := 0
class DummyLevel:
 extends RefCounted
 var high:Node3D
 var campfires:Array=[]
class DummySeat:
 extends RefCounted
 var slot:=1
 var pet:Node3D
 var remote:=false
 var leaving:=false
class DummyPlayer:
 extends CharacterBody3D
 var frozen:=false
 var fainted:=false
 var knocks:=0
 func knocked(_direction:Vector3,_big:=false)->void:knocks+=1
class DummyMain:
 extends Node3D
 var state:=1
 var guest:=false
 var net:=DummyNet.new()
 var level:=DummyLevel.new()
 var players:Array=[]
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:
 call_deferred("_run")
func _run()->void:
 var main:=DummyMain.new()
 root.add_child(main)
 var high:=Node3D.new()
 high.name="HighMountainFixture"
 main.add_child(high)
 main.level.high=high
 var ground:=StaticBody3D.new()
 ground.name="Ground"
 var box:=BoxShape3D.new()
 box.size=Vector3(100,2,100)
 var shape:=CollisionShape3D.new()
 shape.shape=box
 ground.add_child(shape)
 ground.position=Vector3(104,-1,-275)
 high.add_child(ground)
 var pet:=DummyPlayer.new()
 pet.position=Vector3(104,.02,-275)
 main.add_child(pet)
 var seat:=DummySeat.new()
 seat.pet=pet
 main.players.append(seat)
 var director:=DIRECTOR.new().setup(main)
 main.add_child(director)
 director.rng.seed=23
 await physics_frame
 await physics_frame
 pet.frozen=true
 check(not director.try_spawn(pet),"frozen seat does not trigger")
 pet.frozen=false
 var checkpoint:=Node3D.new()
 main.add_child(checkpoint)
 checkpoint.global_position=pet.global_position+Vector3(4,0,0)
 main.level.campfires.append(checkpoint)
 check(not director.try_spawn(pet),"active checkpoint safety radius")
 main.level.campfires.clear()
 checkpoint.queue_free()
 main.net.mode=1
 check(not director.try_spawn(pet),"network host disabled without replication")
 main.net.mode=0
 main.state=0
 check(not director.try_spawn(pet),"title cannot spawn")
 main.state=1
 check(director.try_spawn(pet),"native pack spawns on continuous valid ground")
 check(director.pack.size()==3,"exactly three pack members")
 if director.pack.size()!=3:
  quit(1)
  return
 var one=director.pack[0]
 var two=director.pack[1]
 var general=director.pack[2]
 check(not one.commander and not two.commander and general.commander,"two real round PomEyes with distinct Commander")
 check(one.life==2 and general.life==4,"commander stronger")
 check(one.collision_layer==0 and one.mesh_root.position.y<0 and one.puff.emitting,"snow pop-up visual and safe initial collision")
 check(not director.try_spawn(pet),"cannot duplicate pack")
 check(one.anim.has_animation("attack") and general.anim.has_animation("attack"),"actual character animations used")
 await create_timer(1.05).timeout
 check(one.collision_layer==1 and one.mesh_root.position.y==0.0,"emerge enables contact after animation")
 check(one.can_be_hit_by(pet),"actual Pet-compatible source authorization")
 var old_life:int=one.life
 one.get_hit(Vector3.FORWARD,.25,pet)
 check(one.life==old_life,"minor incidental bumps do not damage")
 one.get_hit(Vector3.FORWARD,1.0,pet)
 check(one.life==old_life-1,"real signature-contact hook damages enemy")
 one.get_hit(Vector3.FORWARD,1.0,pet)
 check(one.life==old_life-1,"per-source damage cooldown")
 # Put commander into melee range on ground and permit its timed windup.
 general.global_position=pet.global_position+Vector3(1.25,0,0)
 general.velocity=Vector3.ZERO
 general.ready_at=0.0
 general.cooldown_until=0.0
 general.windup_until=0.0
 var knocks_before:=pet.knocks
 await create_timer(1.1).timeout
 check(pet.knocks>knocks_before,"commander telegraphed strike invokes local Pet.knocked")
 # Pack vanishes safely when user enters a network session.
 main.net.mode=1
 await physics_frame
 await physics_frame
 check(director.pack.is_empty(),"network session clears unsynchronized pack")
 print("SNOW PACK QA PASS=%d FAIL=%d"%[passed,failed])
 quit(1 if failed else 0)
