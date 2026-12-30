extends SceneTree
var game
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,description:String)->void:
 checks+=1
 if not ok:failures+=1
 print("CITY LOCAL ","PASS " if ok else "FAIL ",description)
func wait_for(predicate:Callable,seconds:float)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<deadline:
  if predicate.call():return true
  await process_frame
 return false
func pad(device:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("CITY title unavailable");quit(2);return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 game._title_front.play_button.pressed.emit();await process_frame
 var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
 if not is_instance_valid(entry):printerr("CITY fresh picker unavailable");quit(2);return
 entry.text="Spawn City Native QA";entry.text_submitted.emit(entry.text)
 if not await wait_for(func():return game.is_playing() and game.players.size()==1,600.):printerr("CITY adventure timeout");quit(2);return
 var p=game.player(1).pet
 var city=game.level.high.get_node("Three Lantern City")
 check(game.level.home.indoors(p.global_position),"actual P1 fresh hut")
 check(not city.is_resident() and city.made.is_empty(),"distant city has none of its houses up")
 check(is_instance_valid(city._proxy) and city._proxy.find_children("*","CollisionObject3D",true,false).is_empty(),"source-matched far roofs and walls have no physics")
 var arrival:Vector3=city.get_node("Arrival").position
 check(city._proxy.get_child_count()>4 and absf(arrival.y-game.level.high.land_face_y(arrival.x,arrival.z))<.1,"the town as you see it from far off, and a map arrival on its ground")
 check(not game.folk.has_node("ThreeLanternCityLocals"),"city NPC residents not instantiated cold")
 check(not is_instance_valid(game.level.find_child("ThreeLanternCityFire",true,false)),"cold city checkpoint not falsely registered")
 check(not city.point_near(Vector3(85,-190,-335)) and city.point_near(Vector3(85,49,-335)),"elevation-aware admission")
 for i in 720:
  if not p.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 var fire=game.level.find_child("LanternPassFire",true,false)
 if not is_instance_valid(fire):printerr("CITY neighboring checkpoint absent");quit(3);return
 root.get_node("Game").set_checkpoint(fire.checkpoint_position(),1);p.respawn()
 check(await wait_for(func():return city.is_resident() and not city._building,90.),"actual player arriving at neighboring checkpoint hydrates city")
 var town=load("res://scripts/world/city_town.gd")
 check((town.HOUSES+town.BIG+town.HUNG).all(func(h):return city.made.has(h[0])),"every house up")
 check(not is_instance_valid(city._proxy) and city.has_node("CitySolidFoundations"),"far proxy replaced by real physical city")
 var local=game.folk.get_node_or_null("ThreeLanternCityLocals")
 check(is_instance_valid(local) and local.residents.size()>45 and local.vendors.size()>0,"actual local vendors and routines instantiated once")
 var fire_city=game.level.find_child("ThreeLanternCityFire",true,false)
 check(is_instance_valid(fire_city) and fire_city.seat_pads.size()==5,"actual city five-pad checkpoint safely registered")
 if is_instance_valid(fire_city):
  root.get_node("Game").set_checkpoint(fire_city.checkpoint_position(),1);p.respawn()
  for f in 120:await physics_frame
  check(p.is_on_floor() and p.global_position.distance_to(fire_city.checkpoint_position())<4.,"real player respawns on city floor")
 print("CITY LOCAL SUMMARY ",checks-failures,"/",checks)
 quit(1 if failures else 0)
