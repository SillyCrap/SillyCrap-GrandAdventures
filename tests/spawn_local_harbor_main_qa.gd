extends SceneTree
var game
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,description:String)->void:
 checks+=1
 if not ok:fails+=1
 print("HARBOR MAIN ","PASS " if ok else "FAIL ",description)
func pad(device:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func wait_for(predicate:Callable,seconds:float)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.0)
 while Time.get_ticks_msec()<deadline:
  if predicate.call():return true
  await process_frame
 return false
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("title unavailable");quit(2);return
 check(game.level==null,"title before world construction")
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 game._title_front.play_button.pressed.emit();await process_frame
 var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
 if not is_instance_valid(entry):printerr("fresh picker unavailable");quit(2);return
 entry.text="Spawn Harbor Native QA";entry.text_submitted.emit(entry.text)
 if not await wait_for(func():return game.is_playing() and game.players.size()==1,600.):printerr("adventure timeout");quit(2);return
 var p=game.player(1).pet
 check(game.level.home.indoors(p.global_position),"actual fresh player in hut")
 var n=game.level.passenger_network
 check(n._deferred_ports,"actual selected deferred network")
 check([0,1,2,3].all(func(i):return not n.is_port_ready(i)),"all four distant groups cold")
 check(not game.level.has_node("BearWharf"),"bear wharf physically absent")
 check(n.ports==[null,null] and n.extensions==[null,null,null,null,null,null],"no actual distant port roots")
 check(n.ferries.size()==2 and n.saddles.size()==4 and n.landings.size()==4,"logical routes intact")
 check(is_instance_valid(n._far_island_proxy) and n._far_island_proxy.get_child_count()>0 and n._far_island_proxy.find_children("*","CollisionObject3D",true,false).is_empty(),"authored island light silhouette without collision")
 check(n.cold_checkpoint_sites().size()==3,"cold port checkpoint registrations deferred")
 var ridge=game.level.ridge
 check(not ridge.is_resident() and ridge.place==null and is_instance_valid(ridge._proxy),"mainland dock and detailed cliff scenery cold")
 check(ridge._proxy.find_children("*","CollisionObject3D",true,false).is_empty(),"mainland dock vista has no false collision")
 check(not game.folk.by_name.has("Dockmaster Wu"),"seven dockhand residents not instantiated cold")
 check(not is_instance_valid(game.level.find_child("CloudDockApproachFire",true,false)) and not is_instance_valid(game.level.find_child("HiddenShrineSpurFire",true,false)),"cold mainland and shrine checkpoint not registered")
 var farm=game.level.farm
 check(not farm.is_resident() and farm.made.is_empty() and is_instance_valid(farm._proxy),"East Terraces far landscape only at hut")
 check(farm._proxy.find_children("*","CollisionObject3D",true,false).is_empty(),"farm proxy has no collision")
 check(not game.folk.by_name.has("Dozy Lu") and not is_instance_valid(game.level.find_child("EastTerracesFire",true,false)),"farm local actors and checkpoint cold")
 for i in 720:
  if not p.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 var base=game.level.campfires[0]
 root.get_node("Game").set_checkpoint(base.checkpoint_position(),1);p.respawn()
 check(await wait_for(func():return farm.is_resident() and not farm._building,75.),"actual old town checkpoint approached East Terraces")
 check(farm.made.has("Barn") and farm.made.has("Bell") and farm.made.has("Haystack") and farm.has_node("FarmLand"),"full original farm buildings, bell, haystack, terrain")
 check(game.folk.by_name.has("Dozy Lu") and game.folk.by_name.has("Butter Bean") and game.folk.by_name.has("Brother Bo"),"actual farm cow routines and named residents present")
 var farm_fire=game.level.find_child("EastTerracesFire",true,false)
 check(is_instance_valid(farm_fire) and farm_fire.seat_pads.size()==5,"actual East Terraces checkpoint registered")
 var fire=game.level.find_child("GlacierOverlookSpurFire",true,false)
 if not is_instance_valid(fire):printerr("actual approach checkpoint absent");quit(3);return
 check(fire.seat_pads.size()==5,"actual Glacier Overlook checkpoint registered")
 root.get_node("Game").set_checkpoint(fire.checkpoint_position(),1)
 p.respawn()
 check(await wait_for(func():return n.is_port_ready(0) and ridge.is_resident() and not ridge._building,75.),"actual neighboring player checkpoint wakes mainland and Cloud Island")
 check(is_instance_valid(ridge.place) and is_instance_valid(ridge.place.made.MainGangway) and not is_instance_valid(ridge._proxy),"full authored mainland boardwalk and quay replace proxy")
 check(game.folk.by_name.has("Dockmaster Wu") and game.folk.by_name.has("Lookout Lu"),"actual dockhand routines installed on hydration")
 var dock_fire=game.level.find_child("CloudDockApproachFire",true,false)
 check(is_instance_valid(dock_fire) and dock_fire.seat_pads.size()==5,"actual mainland physical checkpoint registered")
 var shrine_fire=game.level.find_child("HiddenShrineSpurFire",true,false)
 check(is_instance_valid(shrine_fire) and shrine_fire.seat_pads.size()==5,"actual shrine spur five-pad checkpoint registered")
 check(is_instance_valid(n.island_harbor) and not is_instance_valid(n._far_island_proxy),"authored island replaces far proxy")
 check(is_instance_valid(n.island_harbor.place.made.get("PassengersGangway")) and not n.island_harbor.place.made.PassengersGangway.find_children("*","CollisionShape3D",true,false).is_empty(),"actual passenger gangway includes collision shapes")
 check(not n.is_port_ready(1) and not n.is_port_ready(2) and not n.is_port_ready(3),"other port groups remain cold")
 check(not n._can_board(p,0,1),"boarding blocks until destination loaded")
 check(await wait_for(func():return n.is_port_ready(1),45.),"requested actual next port ready")
 check(n._can_board(p,0,1),"boarding permits resident next stop")
 check(not n.is_port_ready(2) and not n.is_port_ready(3),"remaining high ports stay cold")
 var site=game.level.find_child("WestSwitchbackHarborFire",true,false)
 check(is_instance_valid(site) and site.seat_pads.size()==5,"actual West Switchback checkpoint with five native pads")
 print("HARBOR MAIN SUMMARY ",checks-fails,"/",checks)
 quit(0 if fails==0 else 3)
