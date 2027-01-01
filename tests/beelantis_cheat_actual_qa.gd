extends Node
const DEV:=preload("res://scripts/dev_cheats.gd")
const VIEW:=preload("res://scripts/bee_latis_view_access.gd")
var game
var checks:=0
var bad:=0
func _ready()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func frames(n:int)->void:
 for i in n:await get_tree().physics_frame
func run()->void:
 game=load("res://tests/beelantis_cheat_actual_fixture_main.gd").new()
 get_tree().root.add_child(game);get_tree().current_scene=game
 await frames(35)
 var p1=game.player(1);var p2=game.player(2)
 var at:Vector3=p1.pet.global_position;var other:Vector3=p2.pet.global_position
 var seal=game.gate.get_node("RoyalSeal")
 check(p1.pet.is_on_floor() and p2.pet.is_on_floor(),"both actual imported pets grounded on native start deck")
 check(not game.story.honey_gate_unlocked() and seal.collision_layer==1 and not is_instance_valid(game.gate.road),"authored campaign seal closed and city absent")
 var snapshot=Game.finite_pot_receipts_to_save().duplicate(true)
 var bear=game.story.checkpoint_bear.receipts.duplicate(true)
 var gold=Game.gold;var honey=Game.honey;var checkpoint=Game.checkpoint
 var menu=game.pause
 menu.open(1);menu._show("extras");await get_tree().create_timer(.7,true).timeout
 menu._dev_settings_button.pressed.emit();await get_tree().create_timer(.7,true).timeout
 check(menu.page=="dev_enable" and not DEV.available(game,1),"real Extras menu requires explicit offline opt-in")
 menu.dev_enable_button.pressed.emit();await get_tree().create_timer(.7,true).timeout
 check(menu.page=="dev_cheats" and DEV.available(game,1),"actual opt-in callback enables local cheat")
 if not menu.pages.has("dev_cheats"):
  printerr("Cheat page unavailable: ",menu.page);get_tree().quit(1);return
 var btn=menu.pages.dev_cheats.find_child("GateCode",true,false)
 btn.pressed.emit()
 var session=game.get_node(DEV.SESSION_NAME)
 check(is_instance_valid(session),"real BEELANTIS named menu action creates session")
 if not is_instance_valid(game.gate.road):
  print("Old cheat status: ",menu.dev_status.text," Visit button visible ",menu.dev_visit.visible)
  if menu.dev_visit.visible:menu.dev_visit.pressed.emit()
  await frames(35)
  check(false,"real BEELANTIS code reaches actual authored city, not old scenic study")
  print("BEELANTIS ACTUAL QA ",checks-bad,"/",checks," actor at ",p1.pet.global_position)
  get_tree().quit(1);return
 var city=game.gate.road.get_node("GrandBeeLatis")
 check(is_instance_valid(city) and game.level.is_ancestor_of(city) and city.has_node("BeeCity"),"original RoyalAscent supplies real authored city")
 check(session.has_visitors() and not SaveGame.save(game),"pending admission already blocks save")
 await frames(60)
 check(session.is_visiting(1) and not menu.is_open() and VIEW.player_inside(city,p1.pet.global_position),"one menu action admits only requesting seat")
 check(p1.pet.is_on_floor() and city.to_local(p1.pet.global_position).distance_to(Vector3(0,0,-3.3))<.25,"actual city-native floor holds authentic goat")
 check(seal.collision_layer==1 and not game.story.honey_gate_unlocked(),"campaign seal remains physically closed, no story unlock")
 check(p2.pet.global_position.distance_to(other)<.1 and not VIEW.came_in(city,p2.pet),"other independent seat stays outside test")
 p1.cam.sync_bee_latis_view();p2.cam.sync_bee_latis_view()
 check(p1.cam.cam.get_cull_mask_value(VIEW.LAYER) and not p2.cam.cam.get_cull_mask_value(VIEW.LAYER),"only authorized camera sees real city")
 check(session.has_visitors() and not SaveGame.save(game),"save path refuses while actual city test active")
 check(not game.play_as(p1,"Larry"),"normal roster swap cannot steal an active city test body")
 # Actual hero motion along the original descending timber walkway.
 var dest:Vector3=city.to_global(Vector3(.55,-.70,-9.))
 for i in 150:
  var delta:Vector3=dest-p1.pet.global_position;delta.y=0.
  if delta.length()<.24:break
  p1.pet.forced={"move":delta.normalized()*.65}
  await get_tree().physics_frame
 p1.pet.forced={"move":Vector3.ZERO};await frames(15)
 check(p1.pet.is_on_floor() and p1.pet.global_position.distance_to(dest)<.55,"actual city walkway traversed by ordinary native pet movement")
 if session.is_visiting(1):
  menu.open(1);menu._show("dev_cheats")
  menu.pages.dev_cheats.find_child("GateCode",true,false).pressed.emit()
  await frames(35)
  check(p1.pet.global_position.distance_to(at)<.15 and p1.pet.is_on_floor() and not session.has_visitors(),"same menu code returns to verified original native floor")
  check(not is_instance_valid(game.gate.road) and seal.collision_layer==1 and not p1.pet.has_meta("dev_beelantis_visit"),"temporary city provider released, normal campaign still sealed")
 else:check(false,"active visit return")
 check(Game.gold==gold and Game.honey==honey and Game.checkpoint==checkpoint and Game.finite_pot_receipts_to_save()==snapshot and game.story.checkpoint_bear.receipts==bear,"gold, honey, checkpoint, receipt state unchanged")
 # A campaign-unlocked city already exists; the cheat must reuse it rather
 # than build a second city or close it on return. Temporary fixture receipts
 # use the original Game/Story restoration APIs and are restored afterward.
 p1.remote=true
 check(DEV.run_code(game,1,DEV.GATE_CODE).contains("offline") and not is_instance_valid(game.gate.road),"remote seat cannot trigger offline city test")
 p1.remote=false
 Game.restore_finite_pot_receipts(Game.finite_pot_ids())
 game.story.checkpoint_bear.restore({"rewarded":game.story.checkpoint_bear.required_ids()})
 await frames(8)
 check(game.story.honey_gate_unlocked() and is_instance_valid(game.gate.road) and seal.collision_layer==0,"ordinary campaign still legitimately opens original seal/provider")
 if is_instance_valid(game.gate.road):
  var live_id:int=game.gate.road.get_instance_id()
  var live_city=game.gate.road.get_node("GrandBeeLatis")
  menu.open(1);menu._show("dev_cheats");menu.pages.dev_cheats.find_child("GateCode",true,false).pressed.emit()
  await frames(45)
  check(session.is_visiting(1) and game.gate.road.get_instance_id()==live_id,"test reuses already unlocked real city by exact object ID")
  # Fall outside authored visit bounds: private fall path returns rather than
  # recording a lethal campaign checkpoint respawn.
  p1.pet.global_position=live_city.to_global(Vector3(0,-50,-9))
  p1.pet.velocity=Vector3.DOWN*22.
  await frames(35)
  check(not session.has_visitors() and p1.pet.global_position.distance_to(at)<.15 and not p1.pet.death_active,"outside-test fall returns to origin without campaign death")
  check(game.gate.road.get_instance_id()==live_id and seal.collision_layer==0,"return leaves normal unlocked provider and seal untouched")
 Game.restore_finite_pot_receipts(snapshot);game.story.checkpoint_bear.restore({"rewarded":bear.keys()})
 await frames(6)
 check(not game.story.honey_gate_unlocked() and not is_instance_valid(game.gate.road) and seal.collision_layer==1,"fixture receipt restore closes normal route")
 print("BEELANTIS ACTUAL QA ",checks-bad,"/",checks)
 get_tree().quit(int(bad>0))
