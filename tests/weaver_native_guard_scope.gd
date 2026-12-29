extends SceneTree
## Native actual original source Weaver room, actual Pet and existing
## guardians. No fake encounter receipt or direct damage. Chamber-only,
## not surface admission/Doc wallet certification.
var room:Node3D
var p
var enc:Node
var pass_count:=0
var fail_count:=0
const DRIVER:=preload("res://tests/weaver_native_fight_driver.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 pass_count+=int(ok);fail_count+=int(not ok);print("WEAVER NATIVE SCOPE ","PASS " if ok else "FAIL ",label);return ok
func frames(n:int)->void:
 for i in n:await physics_frame
func walk(points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false
  for f in 600:
   await physics_frame
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor() and absf(room.to_local(p.global_position).y-local.y)<.48:reached=true;break
   p.forced={"move":move.normalized()*clampf(move.length()*.55,.22,.62)}
   if room.to_local(p.global_position).y<-.45 or p.death_active:break
  if not reached:
   print("WEAVER NATIVE SCOPE route BLOCK ",room.to_local(p.global_position)," target=",local);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func press()->String:
 p.forced={};Input.action_press("p1_interact");await frames(2);Input.action_release("p1_interact");await frames(3)
 return room.interact(1,p)
func select(index:int)->bool:
 var result:=await press();print("WEAVER NATIVE SCOPE mapped lever ",index," actual ",result)
 if result!="strand_redirected_"+str(index+1):return false
 await frames(150);return room._amount[index]>.99
func guard(key:String,index:int)->bool:
 return await DRIVER.run(room,p,enc,index,func():return enc.active and room.shared_member_valid(key,1,p,1))
func finish(code:int)->void:
 print("WEAVER NATIVE SCOPE SUMMARY ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();await frames(12);quit(code)
func run()->void:
 room=load("res://dungeons/weaver_maidens_loom.tscn").instantiate();root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.10;p.forced={"move":Vector3.ZERO};await frames(24)
 var key:="weaver_actual_native_skill_scope"
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 check(p.is_on_floor(),"actual native Stiffles grounded original room entry")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true),"room shared native owner identity")
 check(enc.begin_visit(key,"weaver_maidens_loom",true,room,{1:p},cls.reviewed_arenas("weaver_maidens_loom")),"actual existing three native guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound room encounter guard")
 if not check(await walk([Vector3(-2,0,16.3)]),"actual native first lever approach") or not check(await select(0),"actual mapped first strand and native detent"):await finish(1);return
 if not check(await walk([Vector3(-3.85,0,15.13),Vector3(-10.1,0,9.9),Vector3(-12.2,0,9.0)]),"native gold bridge across to workshop"):await finish(2);return
 if not check(await guard(key,0),"actual first native guardian defeated via mapped attacks"):await finish(3);return
 if not check(await walk([Vector3(-11.7,0,6.2)]),"actual second selector approach") or not check(await select(1),"actual mapped second strand and native detent"):await finish(4);return
 if not check(await walk([Vector3(-9.7,0,5.6),Vector3(-4.15,1,-2.05),Vector3(-4.25,1,1.9),Vector3(-2.6,1,1.7)]),"actual rising bridge and central workshop"):await finish(5);return
 if not check(await guard(key,1),"actual second native guardian defeated via mapped attacks"):await finish(6);return
 if not check(await walk([Vector3(-4.25,1,1.9),Vector3(3.8,1,1.9),Vector3(3.8,1,-.2)]),"actual third selector approach") or not check(await select(2),"actual mapped third strand and native detent"):await finish(7);return
 if not check(await walk([Vector3(5.1,1,-3),Vector3(11.9,2,-3),Vector3(13.4,2,-2.)]),"actual violet bridge and gallery"):await finish(8);return
 if not check(await guard(key,2),"actual third native guardian defeated via mapped attacks"):await finish(9);return
 if not check(await walk([Vector3(12.8,2,-5.)]),"actual fourth gallery selector approach") or not check(await select(3),"actual mapped fourth strand and native detent"):await finish(10);return
 if not check(await walk([Vector3(11.9,2,-6.4),Vector3(5.15,3,-14.6),Vector3(0,3,-15.65)]),"actual physical final bridge to original shuttle"):await finish(11);return
 check(enc.status().complete,"all three authentic native guardians defeated")
 check(await press()==room.RECEIPT,"actual native guarded tool receipt only")
 var reverse:Array=[Vector3(5.15,3,-14.6),Vector3(11.9,2,-6.4),Vector3(12.8,2,-5.),Vector3(11.9,2,-3),Vector3(5.1,1,-3),Vector3(3.8,1,-.2),Vector3(3.8,1,1.9),Vector3(-4.25,1,1.9),Vector3(-4.15,1,-2.05),Vector3(-9.7,0,5.6),Vector3(-11.7,0,6.2),Vector3(-10.1,0,9.9),Vector3(-3.85,0,15.13),Vector3(-2,0,16.3),room.to_local(room.entry_position())]
 check(await walk(reverse),"same native Pet physical return from original shuttle to entry")
 await finish(int(fail_count>0))
