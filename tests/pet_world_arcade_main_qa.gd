extends SceneTree
## Actual Main, actual authored physical club and original local seats.
var main
var passes:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passes+=int(ok);failures+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func frames(n:int)->void:
 for i in n:await physics_frame
func walk(p,club,points:Array)->bool:
 for dst:Vector3 in points:
  var goal:Vector3=club.to_global(dst)
  var best:=INF;var recent:=0
  for f in 600:
   await physics_frame
   var d:Vector3=(goal-p.global_position).slide(Vector3.UP)
   if d.length()<.43 and p.is_on_floor():
    p.forced={"move":Vector3.ZERO};break
   p.forced={"move":d.normalized()*clampf(d.length()*.6,.25,1.)}
   if d.length()<best-.02:best=d.length();recent=f
   if f-recent>130 or f==599:
    print("BLOCK ",p.char_name," goal ",dst," actual ",club.to_local(p.global_position));return false
 return true
func run()->void:
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);await process_frame;main.start(true)
 await frames(30)
 var club=main.level.get_node_or_null("BootsAndPantsClub")
 if not is_instance_valid(club):printerr("real club not mounted");quit(2);return
 var cabinet=club.get_node_or_null("SillyPadPetWorldArcade")
 check(is_instance_valid(cabinet) and cabinet is StaticBody3D,"one actual physical cabinet in existing club")
 if not is_instance_valid(cabinet):quit(2);return
 var p1=main.player(1);var p2=main.player(2)
 if p1==null or p2==null:printerr("need two actual seats");quit(2);return
 var path:Array=[Vector3(27,0,2.7),Vector3(31,0,2.7),Vector3(31,0,-.15)]
 var world1:Vector3=p1.pet.global_position
 var world2:Vector3=p2.pet.global_position
 p1.pet.global_position=club.to_global(path[0])+Vector3.UP*.13
 p2.pet.global_position=club.to_global(Vector3(33.2,0,6.3))+Vector3.UP*.13
 await frames(18)
 check(await walk(p1.pet,club,path),"real Stiffles physically reaches cabinet from existing public aisle")
 var gold_before:int=root.get_node("Game").gold_for(1)
 var old_checkpoint:Vector3=root.get_node("Game").checkpoint_for(1)
 Input.action_press("p1_interact");await process_frame;await process_frame;Input.action_release("p1_interact")
 await frames(5)
 check(cabinet.sessions.has(1),"actual mapped interact opened arcade through real cabinet")
 if not cabinet.sessions.has(1):quit(2);return
 var panel=cabinet.sessions[1].panel
 check(p1.pet.menu_input_blocked and not p2.pet.menu_input_blocked and not paused,"actual Main mutes only selected seat")
 var before:Vector3=p1.pet.global_position
 var second:Vector3=p2.pet.global_position
 p1.pet.forced={"move":Vector3.RIGHT};p2.pet.forced={"move":Vector3.LEFT}
 await frames(30)
 p2.pet.forced={"move":Vector3.ZERO}
 check(p1.pet.global_position.distance_to(before)<.20 and p2.pet.global_position.distance_to(second)>.30,"first seat cannot walk out, second actual world actor still moves")
 check(main.menu_for(1)==null and main.ferry_input_blocked(1),"arcade uses real menu/camera action guard")
 check(panel.field.art.size()==12 and cabinet._screen.material_override.albedo_texture==panel.game_texture(),"authentic actual playable field on real cabinet")
 var gold_after:int=root.get_node("Game").gold_for(1)
 check(gold_before==gold_after and old_checkpoint==root.get_node("Game").checkpoint_for(1),"arcade has no wallet or checkpoint mutation")
 Input.action_press("p1_start");await frames(20);Input.action_release("p1_start");await frames(6)
 check(not cabinet.sessions.has(1) and not cabinet.blocks(1) and not p1.pet.menu_input_blocked and main.menu_for(1)==null,"actual Start exit and release guard do not open pause")
 p1.pet.forced={"move":Vector3.ZERO}
 var back:Array=path.duplicate();back.reverse()
 check(await walk(p1.pet,club,back),"real Stiffles walks back along unobstructed club aisle")
 p2.pet.global_position=club.to_global(path[0])+Vector3.UP*.13
 await frames(12)
 check(await walk(p2.pet,club,path),"real Larry reaches cabinet too")
 Input.action_press("p2_interact");await process_frame;await process_frame;Input.action_release("p2_interact");await frames(5)
 check(cabinet.sessions.has(2) and p2.pet.menu_input_blocked and not p1.pet.menu_input_blocked,"real second seat owns its independent arcade")
 if cabinet.sessions.has(2):cabinet.sessions[2].panel.close()
 await frames(6)
 check(not cabinet.blocks(2),"real second seat controls released")
 print("ACTUAL MAIN ARCADE ",passes,"/",passes+failures)
 main.queue_free();await process_frame;quit(int(failures>0))
