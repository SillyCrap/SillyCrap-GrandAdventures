extends "res://tests/cauldron_native_guard_scope.gd"
## Two actual Pet actors, genuine shared group and actual native guardian
## 5HP scaling, no fake damage and no altered geometry. Source-scope test
## of input skill before costly two-world campaign proof; no receipt grant.
const SHARED_DRIVER:=preload("res://tests/cauldron_lan_guard_driver.gd")
var larry:CharacterBody3D
func walk_body(hero:CharacterBody3D,points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:Vector3=room.to_global(local);var reached:=false
  for f in 650:
   await physics_frame
   var move:Vector3=(dst-hero.global_position).slide(Vector3.UP)
   if move.length()<tol and hero.is_on_floor():reached=true;break
   hero.forced={"move":move.normalized()*clampf(move.length()*.65,.22,1.)}
   if room.to_local(hero.global_position).y<-.45:break
  if not reached:print("SHARED CAULDRON ROUTE BLOCK ",hero.char_name," at ",room.to_local(hero.global_position)," goal ",local);hero.forced={"move":Vector3.ZERO};return false
 hero.forced={"move":Vector3.ZERO};await frames(4);return true
func run()->void:
 room=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate();root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.1
 larry=load("res://scripts/pet.gd").new();larry.setup("larry","p2_");larry.controlled=true;root.add_child(larry);larry.global_position=room.entry_position()+Vector3(-1.35,.1,0)
 p.forced={"move":Vector3.ZERO};larry.forced={"move":Vector3.ZERO};await frames(24)
 var key:="cauldron_actual_shared_skill_scope"
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 check(p.is_on_floor() and larry.is_on_floor(),"both actual native Pet bodies grounded original room entry")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true) and room.add_shared_member(key,2,larry,2,true),"native real shared owner identities")
 check(enc.begin_visit(key,"cauldron_of_reincarnation",true,room,{1:p,2:larry},cls.reviewed_arenas("cauldron_of_reincarnation")),"actual shared native guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound room combat")
 check(await walk_body(larry,[Vector3(-1.4,0,4.2),Vector3(0,0,5.9)]),"Larry actually parks at source center bell")
 check(await walk_body(p,[Vector3(1.3,0,5.4),Vector3(1.5,0,7.2),Vector3(2.5,0,9),Vector3(4.4,0,11),Vector3(5.2,0,13),Vector3(8.5,0,13),Vector3(9.4,0,13)]),"native Stiffles right dry ring/bridge actual path")
 var won:bool=await SHARED_DRIVER.run(room,p,enc,1,func():return enc.active and room.shared_member_valid(key,1,p,1))
 check(won,"shared 5HP right guardian defeated by actual movement/normal attacks")
 if not won:print("SHARED SCOPE FAILED ",enc.status());quit(1);return
 check(await walk_body(larry,[Vector3(0,0,3.4)]),"Larry physically clears front ring")
 check(await walk_body(p,[Vector3(10.5,0,11.7),Vector3(9,0,13),Vector3(8.5,0,13),Vector3(5.2,0,13),Vector3(4.4,0,11),Vector3(2.5,0,9),Vector3(0,0,6),Vector3(0,0,7),Vector3(-2.5,0,9),Vector3(-4.4,0,11),Vector3(-5.2,0,13),Vector3(-8.5,0,13),Vector3(-9.4,0,13)]),"native dry crossing from right to left")
 won=await SHARED_DRIVER.run(room,p,enc,0,func():return enc.active and room.shared_member_valid(key,1,p,1))
 check(won,"shared 5HP left guardian defeated by actual movement/normal attacks")
 await frames(8)
 check(enc.complete and enc.defeated.size()==2,"genuine shared source encounter completed")
 print("CAULDRON SHARED GUARD SCOPE RESULT ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();larry.queue_free();await frames(12);quit(int(fail_count>0))
