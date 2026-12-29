extends SceneTree
## Actual Main, actual club, actual native two-seat controls and both real fields.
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
func tap(slot:int,action:String)->void:
 var a:="p%d_%s"%[slot,action]
 Input.action_press(a);await process_frame;await process_frame;Input.action_release(a)
 await frames(5)
func run()->void:
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);await process_frame;main.start(true)
 await frames(30)
 var club=main.level.get_node_or_null("BootsAndPantsClub")
 if not is_instance_valid(club):printerr("real club absent");quit(2);return
 var pet=club.get_node_or_null("SillyPadPetWorldArcade")
 var pin=club.get_node_or_null("StifflesLarryPinballArcade")
 var router=club.get_node_or_null("ClubArcadeCoordinator")
 check(is_instance_valid(pet) and is_instance_valid(pin) and is_instance_valid(router),"two grounded real cabinets and aggregate")
 if not is_instance_valid(pet) or not is_instance_valid(pin) or not is_instance_valid(router):quit(2);return
 var p1=main.player(1);var p2=main.player(2)
 if p1==null or p2==null:printerr("need two actual seats");quit(2);return
 p1.pet.global_position=club.to_global(Vector3(31,0,2.7))+Vector3.UP*.13
 p2.pet.global_position=club.to_global(Vector3(28.8,0,2.7))+Vector3.UP*.13
 await frames(18)
 check(await walk(p1.pet,club,[Vector3(31,0,-.15)]),"actual Stiffles walks to Pet World")
 check(await walk(p2.pet,club,[Vector3(28.8,0,-.15)]),"actual Larry walks to pinball")
 var wallet1:int=root.get_node("Game").gold_for(1)
 var wallet2:int=root.get_node("Game").gold_for(2)
 var cp1:Vector3=root.get_node("Game").checkpoint_for(1)
 var cp2:Vector3=root.get_node("Game").checkpoint_for(2)
 await tap(1,"interact")
 check(pet.sessions.has(1) and pin.sessions.is_empty(),"mapped Pet World interaction")
 await tap(2,"interact")
 check(pin.sessions.has(2) and pet.sessions.has(1),"mapped independent pinball while Pet World stays open")
 if not pin.sessions.has(2) or not pet.sessions.has(1):quit(2);return
 var a=pet.sessions[1].panel;var b=pin.sessions[2].panel
 check(main.pet_arcade==router and router.blocks(1) and router.blocks(2) and main.ferry_input_blocked(1) and main.ferry_input_blocked(2),"Main aggregate owns both active seat gates")
 check(p1.pet.menu_input_blocked and p2.pet.menu_input_blocked and not paused,"both owners gated without world pause")
 check(a.field!=b.field and a.game_texture()!=b.game_texture() and a.mode=="pet_world" and b.mode=="pinball","independent genuine separate game fields and viewports")
 check(pet._screen.material_override.albedo_texture==a.game_texture() and pin._screen.material_override.albedo_texture==b.game_texture(),"both physical screens use their actual own active field")
 check(not pin.open_for(1) and not pet.open_for(2),"no same-seat duplicate cabinet session")
 await frames(20)
 await tap(2,"interact")
 # Pinball launch occurs only through the actual shared mapped control.
 check(b.field.active and b.field.launch_count==1 and not b.field.ready_ball and b.field.ball_pos.distance_to(Vector2(653,442))>8. and pet.sessions.has(1) and pin.sessions.has(2),"real mapped pinball launch moves ball and leaves Pet World unchanged")
 Input.action_press("p2_left");Input.action_press("p2_action")
 await frames(8)
 check(b.field.flippers[0]>.5 and b.field.flippers[1]>.5,"real second-seat mapped controls actuate both pinball flippers")
 Input.action_release("p2_left");Input.action_release("p2_action");await frames(5)
 Input.action_press("p1_start");await frames(20);Input.action_release("p1_start");await frames(7)
 check(not pet.sessions.has(1) and not router.blocks(1) and pin.sessions.has(2) and router.blocks(2),"Start closes Pet World only and releases its seat")
 check(main.menu_for(1)==null and not p1.pet.menu_input_blocked and p2.pet.menu_input_blocked,"exit does not open pause or unmute pinball seat")
 check(await walk(p1.pet,club,[Vector3(31,0,2.7),Vector3(33.2,0,2.7)]),"released Stiffles walks while other cabinet still active")
 check(pin.sessions.has(2),"other cabinet unchanged by first seat movement")
 main.in_cutscene=true;await frames(5)
 check(pin.sessions.is_empty() and not router.blocks(2),"cutscene safely closes remaining local arcade")
 main.in_cutscene=false;await frames(5)
 check(not p2.pet.menu_input_blocked and main.menu_for(2)==null,"pinball controls restored after cutscene")
 check(wallet1==root.get_node("Game").gold_for(1) and wallet2==root.get_node("Game").gold_for(2) and cp1==root.get_node("Game").checkpoint_for(1) and cp2==root.get_node("Game").checkpoint_for(2),"no wallet/checkpoint changes for either seat")
 check(await walk(p2.pet,club,[Vector3(28.8,0,2.7),Vector3(31,0,2.7),Vector3(31,0,-.15)]),"Larry crosses to original machine after pinball exit")
 await tap(2,"interact")
 check(pet.sessions.has(2) and not pin.sessions.has(2),"same seat can change cabinets after guard release")
 if pet.sessions.has(2):pet.queue_free()
 await frames(8)
 check(not router.blocks(2) and not p2.pet.menu_input_blocked,"one machine teardown safely releases owning seat without aggregate displacement")
 print("ACTUAL MAIN TWO ARCADES ",passes,"/",passes+failures)
 main.queue_free();await process_frame;quit(int(failures>0))
