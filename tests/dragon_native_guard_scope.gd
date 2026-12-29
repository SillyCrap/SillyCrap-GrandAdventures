extends SceneTree
## Actual original chamber source, real native Pet and guarded original
## encounter, native moving raft and lowered bridge. Scope only; no public
## gate or campaign receipt wallet authority.
var room:Node3D
var p
var enc:Node
var pass_count:=0
var fail_count:=0
const DRIVER:=preload("res://tests/dragon_native_fight_driver.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 pass_count+=int(ok);fail_count+=int(not ok);print("DRAGON NATIVE SCOPE ","PASS " if ok else "FAIL ",label);return ok
func frames(n:int)->void:
 for i in n:await physics_frame
func walk(points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false
  for f in 650:
   await physics_frame
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor() and absf(room.to_local(p.global_position).y-local.y)<.48:reached=true;break
   p.forced={"move":move.normalized()*clampf(move.length()*.55,.22,.62)}
   if room.to_local(p.global_position).y<-.45 or p.death_active:break
  if not reached:
   print("DRAGON NATIVE SCOPE route BLOCK ",room.to_local(p.global_position)," target=",local);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func press()->String:
 p.forced={};Input.action_press("p1_interact");await frames(2);Input.action_release("p1_interact");await frames(3)
 return room.interact(1,p)
func guard(key:String,index:int)->bool:
 return await DRIVER.run(room,p,enc,index,func():return enc.active and room.shared_member_valid(key,1,p,1))
func finish(code:int)->void:
 print("DRAGON NATIVE SCOPE SUMMARY ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();await frames(12);quit(code)
func run()->void:
 room=load("res://dungeons/dragon_kings_vault.tscn").instantiate();root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.10;p.forced={"move":Vector3.ZERO};await frames(24)
 var key:="dragon_actual_native_skill_scope"
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 check(p.is_on_floor(),"actual native Stiffles grounded original room entry")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true),"room shared native owner identity")
 check(enc.begin_visit(key,"dragon_kings_vault",true,room,{1:p},cls.reviewed_arenas("dragon_kings_vault")),"actual existing two native guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound room encounter guard")
 if not check(await walk([Vector3(4.2,0,3.4)]),"actual native intake approach") or not check(await press()=="vault_intake_open","actual mapped hydraulic intake"):await finish(1);return
 await frames(275)
 check(absf(room.float_deck.position.y)<.025,"native raised bamboo raft aligns to intended floor")
 if not check(await walk([Vector3(0,0,4.8),Vector3(0,0,10.4),Vector3(0,0,15.1),Vector3(2.5,0,16.3)]),"actual native physical raised raft crossing and island approach"):await finish(2);return
 if not check(await guard(key,0),"first actual guardian defeated via native mapped supported attacks"):await finish(3);return
 if not check(await guard(key,1),"second actual guardian defeated via native mapped supported attacks"):await finish(4);return
 if not check(await walk([Vector3(0,0,15.1),Vector3(-3.65,0,15.2)]),"actual native spillway selector approach") or not check(await press()=="vault_spillway_released","actual mapped hydraulic bridge release"):await finish(5);return
 await frames(320)
 check(absf(room.bridge.position.y)<.025,"real native lowered bridge reaches physical walk alignment")
 if not check(await walk([Vector3(0,0,17.5),Vector3(0,0,22.16),Vector3(0,0,31.8),Vector3(0,0,32.9)]),"actual native crossing both physical bridge and rear vault"):await finish(6);return
 check(enc.status().complete,"both authentic native guardians defeated")
 check(await press()==room.RECEIPT,"actual native guarded pearl receipt only")
 check(await walk([Vector3(0,0,31.8),Vector3(0,0,22.16),Vector3(0,0,17.5),Vector3(0,0,15.1),Vector3(0,0,10.4),Vector3(0,0,4.8),room.to_local(room.entry_position())]),"same native Pet physical return from original pearl to entry")
 await finish(int(fail_count>0))
