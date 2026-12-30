extends "res://tests/weaver_native_guard_scope.gd"
## Actual native Weaver shared chamber and two bodies, exact authored
## interior transform, ordinary native supported movement/actions. Compact
## gameplay skill scope only; no actual LAN connection or campaign wallet.
const SHARED_DRIVER:=preload("res://tests/weaver_lan_guard_driver.gd")
const BRIDGE_ROUTE:=preload("res://tests/weaver_native_bridge_route.gd")
var larry:CharacterBody3D
func guard(key:String,index:int)->bool:
 return await SHARED_DRIVER.run(room,p,enc,index,func():return enc.active and room.shared_member_valid(key,1,p,1))
func walk_body(hero:CharacterBody3D,points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false;var hop_sent:=false
  for f:int in 650:
   await physics_frame
   var delta:Vector3=(dst-hero.global_position).slide(Vector3.UP)
   if delta.length()<tol and hero.is_on_floor() and absf(room.to_local(hero.global_position).y-local.y)<.48:reached=true;break
   var move:=delta.normalized()*(clampf(delta.length()*.62,.16,.48) if hero==larry else clampf(delta.length()*.65,.22,.78))
   if delta.length()<tol:move=Vector3.ZERO
   hero.forced={"move":move}
   # Ordinary stock jump at the third raised bridge's upper gallery lip,
   # only on an aligned verified native floor. No flying or warp.
   if hero==larry and not hop_sent and f>90 and hero.is_on_floor() and local.distance_to(room.FINISH[2])<.03 and room.to_local(hero.global_position).x>11.8:
    hero.forced={"move":move,"jump":true,"hold":false};hop_sent=true
    print("WEAVER native ordinary jump at supported third bridge lip ",room.to_local(hero.global_position))
   if room.to_local(hero.global_position).y<-.45 or hero.death_active:break
  if not reached:print("WEAVER SHARED SCOPE route blocked ",hero.char_name," actual ",room.to_local(hero.global_position)," target ",local);hero.forced={"move":Vector3.ZERO};return false
 hero.forced={"move":Vector3.ZERO};await frames(4);return true
func finish(code:int)->void:
 print("WEAVER ACTUAL TWO-BODY SCOPE RESULT ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();larry.queue_free();await frames(12);quit(code)
func run()->void:
 room=load("res://dungeons/weaver_maidens_loom.tscn").instantiate();room.transform=preload("res://scripts/dungeons/dungeon_catalog.gd").approved_site("weaver_maidens_loom").interior_world_transform;root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.1
 larry=load("res://scripts/pet.gd").new();larry.setup("larry","p2_");larry.controlled=true;root.add_child(larry);larry.global_position=room.entry_position()+Vector3(1.35,.1,0)
 p.forced={"move":Vector3.ZERO};larry.forced={"move":Vector3.ZERO};await frames(24)
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 var key:="weaver_actual_shared_skill_scope"
 check(p.is_on_floor() and larry.is_on_floor(),"actual two native Pet bodies grounded")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true) and room.add_shared_member(key,2,larry,2,true),"actual two native member identities")
 check(enc.begin_visit(key,"weaver_maidens_loom",true,room,{1:p,2:larry},cls.reviewed_arenas("weaver_maidens_loom")),"actual existing shared scaled three guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound native combat authority")
 if not check(await walk_body(larry,[Vector3(-2,0,16.3)]),"Larry actual physical first native selector reach"):await finish(1);return
 larry.forced={};Input.action_press("p2_interact");await frames(2);Input.action_release("p2_interact");await frames(3)
 if not check(room.interact(2,larry)=="strand_redirected_1","actual Larry B interacts with native first strand"):await finish(2);return
 await frames(150)
 if not check(room._amount[0]>.99 and await walk_body(larry,[Vector3(0,0,17.6)]),"actual first raised bridge and Larry clears native route"):await finish(2);return
 if not check(await walk_body(p,[Vector3(-2,0,16.3),Vector3(-3.85,0,15.13),Vector3(-10.1,0,9.9),Vector3(-12.2,0,9.0)]),"Stiffles actual physical native gold bridge/workshop"):await finish(3);return
 if not check(await guard(key,0),"actual first shared scaled guardian defeated by normal native input"):await finish(4);return
 if not check(await walk_body(p,[Vector3(-11.7,0,6.2)]) and await select(1),"native second selector and raised bridge"):await finish(5);return
 if not check(await walk_body(p,[Vector3(-9.7,0,5.6),Vector3(-4.15,1,-2.05),Vector3(-4.25,1,1.9),Vector3(-2.6,1,1.7)]),"actual rising bridge and central workshop"):await finish(6);return
 if not check(await guard(key,1),"actual second shared scaled guardian defeated through native input"):await finish(7);return
 if not check(await walk_body(p,[Vector3(-4.25,1,1.9),Vector3(3.8,1,1.9),Vector3(3.8,1,-.2)]) and await select(2),"native third selector and raised violet bridge"):await finish(8);return
 if not check(await walk_body(p,[Vector3(5.1,1,-3),Vector3(11.9,2,-3),Vector3(13.4,2,-2.)]),"actual violet link to gallery"):await finish(9);return
 if not check(await guard(key,2),"actual third shared scaled guardian defeated through native input"):await finish(10);return
 if not check(await walk_body(p,[Vector3(12.8,2,-5.)]) and await select(3),"native fourth selector and raised original final bridge"):await finish(11);return
 await frames(8)
 check(enc.complete and enc.defeated.size()==3,"actual native scaled encounter complete and three native guardian defeats")
 if not check(await walk_body(p,[Vector3(13.4,2,-2.),Vector3(15.1,2,-1.2),Vector3(16.,2,.5)]),"actual Stiffles clears native gallery path to separate far side"):await finish(12);return
 if not check(await walk_body(larry,BRIDGE_ROUTE.forward(room),.13),"actual broad Larry crosses all four true native bridge centerlines to Shuttle approach"):await finish(13);return
 if not check(await walk_body(larry,BRIDGE_ROUTE.reverse(room),.13),"actual broad Larry reverses all four native bridge centerlines"):await finish(14);return
 await finish(int(fail_count>0))
