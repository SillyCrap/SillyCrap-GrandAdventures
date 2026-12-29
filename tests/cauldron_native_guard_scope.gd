extends SceneTree
## Actual source chamber + actual native Pet + actual bound SnowEnemy encounter.
## This is not Main's surface entry or campaign inventory authority; tests
## native skill and puzzle gate with the source room's genuine controls.
var room:Node3D
var p
var enc:Node
var pass_count:=0
var fail_count:=0
const DRIVER=preload("res://tests/cauldron_native_fight_driver.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 pass_count+=int(ok);fail_count+=int(not ok);print("CAULDRON NATIVE SCOPE ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func walk(points:Array,tol:=.17)->bool:
 for local:Vector3 in points:
  var dst:=room.to_global(local);var reached:=false
  for f in 450:
   await physics_frame
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor():reached=true;break
   p.forced={"move":move.normalized()*clampf(move.length()*.65,.22,.70)}
   if room.to_local(p.global_position).y<-.45:break
  if not reached:
   print("CAULDRON NATIVE SCOPE route BLOCK ",room.to_local(p.global_position)," target=",local);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func ring(index:int,expected:int)->bool:
 p.forced={};Input.action_press("p1_interact");await frames(2);Input.action_release("p1_interact");await frames(3)
 var r=room.interact(1,p);print("CAULDRON SCOPE actual mapped physical bell ",index," result=",r," step=",room._step)
 return room._step==expected
func run()->void:
 room=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate();root.add_child(room)
 p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");p.controlled=true;root.add_child(p);p.global_position=room.entry_position()+Vector3.UP*.10;p.forced={"move":Vector3.ZERO};await frames(24)
 var key:="cauldron_actual_native_skill_scope"
 var cls=load("res://scripts/dungeons/dungeon_enemy_encounter.gd");enc=cls.new();room.add_child(enc)
 check(p.is_on_floor(),"actual native Stiffles grounded original room entry")
 check(room.begin_shared_group(key) and room.add_shared_member(key,1,p,1,true),"room shared native owner identity")
 check(enc.begin_visit(key,"cauldron_of_reincarnation",true,room,{1:p},cls.reviewed_arenas("cauldron_of_reincarnation")),"actual existing reviewed native guardian encounter")
 check(room.bind_dungeon_encounter(enc,true),"actual bound room encounter guard")
 var right:Array=[Vector3(0,0,7),Vector3(2.5,0,9),Vector3(4.4,0,11),Vector3(5.2,0,13),Vector3(8.5,0,13),Vector3(9.4,0,13)]
 check(await walk(right),"actual native right island dry ring and bridge")
 var won:bool=await DRIVER.run(room,p,enc,1,func():return enc.active and room.shared_member_valid(key,1,p,1))
 check(won,"actual native right guardian defeated using supported quick-butt timing")
 if not won:quit(1);return
 check(await walk([Vector3(10.5,0,11.7)]),"actual native east physical bell range")
 check(await ring(1,1),"authentic mapped right bell")
 var back:Array=[Vector3(9,0,13),Vector3(8.5,0,13),Vector3(5.2,0,13),Vector3(4.4,0,11),Vector3(2.5,0,9),Vector3(0,0,6.0)]
 check(await walk(back),"actual native back across original dry bridge")
 check(await ring(2,2),"authentic mapped center bell")
 var left:Array=[Vector3(0,0,7),Vector3(-2.5,0,9),Vector3(-4.4,0,11),Vector3(-5.2,0,13),Vector3(-8.5,0,13),Vector3(-9.4,0,13)]
 check(await walk(left),"actual native west island dry path")
 won=await DRIVER.run(room,p,enc,0,func():return enc.active and room.shared_member_valid(key,1,p,1))
 check(won,"actual native left guardian defeated using supported quick-butt timing")
 if not won:quit(2);return
 check(await walk([Vector3(-10.5,0,11.7)]),"actual native west physical bell range")
 check(await ring(0,3),"authentic mapped left bell final sequence")
 await frames(150)
 check(enc.status().complete and room._gate.position.y>=4.1,"genuine both native guardian defeats and animated physical gate")
 var rear:Array=[Vector3(-9,0,13),Vector3(-8.5,0,13),Vector3(-4.65,0,13),Vector3(-4.65,0,15.5),Vector3(-4.4,0,17),Vector3(-3,0,18.7),Vector3(-1.8,0,19.4),Vector3(0,0,21),Vector3(0,0,25.5)]
 check(await walk(rear),"actual native dry rear-ring to original tool")
 p.forced={};Input.action_press("p1_interact");await frames(2);Input.action_release("p1_interact");await frames(3)
 check(room.interact(1,p)==room.RECEIPT,"actual native source tool guarded receipt signal only, no campaign inventory")
 var route_back:Array=[Vector3(0,0,21),Vector3(-1.8,0,19.4),Vector3(-3,0,18.7),Vector3(-4.4,0,17),Vector3(-4.65,0,15.5),Vector3(-4.65,0,13),Vector3(-4.4,0,11),Vector3(-2.5,0,9),Vector3(0,0,7),Vector3(0,0,1.25)]
 check(await walk(route_back,.15),"actual same native Pet supported physical return from tool to original exit threshold")
 print("CAULDRON NATIVE SCOPE SUMMARY ",pass_count,"/",pass_count+fail_count)
 enc.end_visit();room.queue_free();p.queue_free();await frames(12);quit(int(fail_count>0))
