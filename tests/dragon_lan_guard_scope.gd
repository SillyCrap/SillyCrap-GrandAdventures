extends "res://tests/dragon_native_guard_scope.gd"
## Genuine two native Pet shared source guardian skill at full scaled HP.
## Scope only, no gameplay world/seat RPC or campaign receipt.
const SHARED_DRIVER:=preload("res://tests/dragon_lan_guard_driver.gd")
var larry:CharacterBody3D
func walk_body(hero:CharacterBody3D,points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false
  for f in 650:
   await physics_frame
   var move:Vector3=(dst-hero.global_position).slide(Vector3.UP)
   if move.length()<tol and hero.is_on_floor() and absf(room.to_local(hero.global_position).y-local.y)<.48:reached=true;break
   hero.forced={"move":move.normalized()*clampf(move.length()*.65,.22,1.)}
   if room.to_local(hero.global_position).y<-.45 or hero.death_active:break
  if not reached:print("DRAGON SHARED SCOPE route block ",hero.char_name," at ",room.to_local(hero.global_position)," target ",local);hero.forced={"move":Vector3.ZERO};return false
 hero.forced={"move":Vector3.ZERO};await frames(4);return true
func finish(code:int)->void:
 print("DRAGON SHARED GUARD SCOPE RESULT ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();larry.queue_free();await frames(12);quit(code)
func run()->void:
 room=load("res://dungeons/dragon_kings_vault.tscn").instantiate();room.transform=preload("res://scripts/dungeons/dungeon_catalog.gd").approved_site("dragon_kings_vault").interior_world_transform;root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.1
 larry=load("res://scripts/pet.gd").new();larry.setup("larry","p2_");larry.controlled=true;root.add_child(larry);larry.global_position=room.entry_position()+Vector3(1.35,.1,0)
 p.forced={"move":Vector3.ZERO};larry.forced={"move":Vector3.ZERO};await frames(24)
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 var key:="dragon_actual_shared_skill_scope"
 check(p.is_on_floor() and larry.is_on_floor(),"actual both Pet native bodies grounded")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true) and room.add_shared_member(key,2,larry,2,true),"actual two native shared member identities")
 check(enc.begin_visit(key,"dragon_kings_vault",true,room,{1:p,2:larry},cls.reviewed_arenas("dragon_kings_vault")),"actual native scaled shared encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound source combat authority")
 if not check(await walk_body(larry,[Vector3(4.2,0,3.4)]),"actual Larry reaches native intake"):await finish(1);return
 larry.forced={};Input.action_press("p2_interact");await frames(2);Input.action_release("p2_interact");await frames(3)
 if not check(room.interact(2,larry)=="vault_intake_open","actual physical Larry mapped B native intake"):await finish(1);return
 await frames(275);check(absf(room.float_deck.position.y)<.025,"actual native raised raft aligned")
 if not check(await walk_body(p,[Vector3(0,0,4.8),Vector3(0,0,10.4),Vector3(0,0,15.1),Vector3(2.5,0,16.3)]),"actual native Stiffles traverses original raft to guarded island"):await finish(2);return
 if not check(await SHARED_DRIVER.run(room,p,enc,0,func():return enc.active and room.shared_member_valid(key,1,p,1)),"actual scaled first guardian defeated with native supported action inputs"):await finish(3);return
 if not check(await SHARED_DRIVER.run(room,p,enc,1,func():return enc.active and room.shared_member_valid(key,1,p,1)),"actual scaled second guardian defeated with native supported action inputs"):await finish(4);return
 await frames(8)
 check(enc.complete and enc.defeated.size()==2,"actual shared native encounter complete")
 await finish(int(fail_count>0))
