extends SceneTree
## Actual cold process named-save title path on the mobile main-thread world
## builder. Three separate invocations share ONLY a disposable profile:
##   --staged-title-startup --full-world-startup-reference --mobile-main-thread-build write
##   --spawn-local-production-qa --mobile-main-thread-build read-home
##   --spawn-local-production-qa --mobile-main-thread-build read-route
## Pass these after --. No physical Android device claim from desktop QA.
const TRACE:="user://android-continue-main-qa.json"
const HOME_NAME:="Mobile continue home QA"
const ROUTE_NAME:="Mobile continue reconnect QA"
var game
var g
var save
var checks:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
 checks+=1;bad+=int(not ok)
 print(("PASS " if ok else "FAIL ")+label)
 return ok
func wait_for(f:Callable,seconds:float)->bool:
 var until:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<until:
  if f.call():return true
  await process_frame
 return false
func pad(device:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new()
  e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func xyz(p:Vector3)->Array:return [p.x,p.y,p.z]
func vec(p:Array)->Vector3:return Vector3(p[0],p[1],p[2])
func finish(code:int=0)->void:
 print("ANDROID CONTINUE ACTUAL MAIN ",checks-bad,"/",checks)
 quit(code if code!=0 else int(bad>0))
func run()->void:
 var temp:=OS.get_environment("XDG_DATA_HOME")
 var args:=OS.get_cmdline_user_args()
 var mode:=""
 for x in ["write","read-home","read-route"]:
  if x in args:mode=x
 if not temp.begins_with("/tmp/") or not ProjectSettings.globalize_path("user://").begins_with(temp+"/") or mode.is_empty() or FileAccess.file_exists("user://save.json") or (mode=="write" and FileAccess.file_exists(TRACE)):
  printerr("Dedicated disposable profile, no preexisting save, explicit mode required");finish(2);return
 save=load("res://scripts/save_game.gd")
 g=root.get_node("Game")
 seed(42)
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 if not check(await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,240.),"actual mobile Main title becomes interactive"):
  finish(2);return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 if mode=="write":await write_saves()
 else:await read_save(mode=="read-route")
 finish()
func write_saves()->void:
 game._title_front.play_button.pressed.emit();await process_frame
 var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
 if not check(is_instance_valid(entry),"actual New Adventure named picker"):
  bad+=1;return
 entry.text=HOME_NAME;entry.text_submitted.emit(entry.text)
 if not check(await wait_for(func():return game.is_playing() and game.players.size()==1,650.),"actual fresh mobile Main played once"):
  return
 # Use actual generated registered fire and pads, not atlas coordinates.
 var h=game.level.find_child("StumpHomeFire",true,false)
 if not check(is_instance_valid(h) and h.seat_pads.size()==5,"authored actual home kettle and physical five pads"):
  return
 g.set_checkpoint(h.checkpoint_position(),1)
 var home_id:String=save.active_slot()
 if not check(save.save(game),"actual Main wrote real home save"):
  return
 var home_record={"id":home_id,"sha":FileAccess.get_sha256(save._slot_path(home_id)),"centers":{"1":xyz(g.checkpoint_for(1))},"pads":{"1":xyz(g.checkpoint_spawn_for(1))}}
 var names:={1:"CloudDockApproachFire",2:"WestSwitchbackHarborFire",5:"WatchTerraceFire"}
 var route=save.create_slot(ROUTE_NAME)
 if not check(route.has("id") and save.activate_slot(route.id),"actual separate named route adventure"):
  return
 var centers:={};var row_pads:={}
 for slot in names:
  var fire=game.level.find_child(names[slot],true,false)
  if not check(is_instance_valid(fire) and fire.seat_pads.size()==5,"native route kettle and physical pads: "+names[slot]):
   return
  g.set_checkpoint(fire.checkpoint_position(),slot)
  centers[str(slot)]=xyz(g.checkpoint_for(slot));row_pads[str(slot)]=xyz(g.checkpoint_spawn_for(slot))
 if not check(save.save(game),"actual Main persisted route and future reconnect checkpoints"):
  return
 var route_record={"id":route.id,"sha":FileAccess.get_sha256(save._slot_path(route.id)),"centers":centers,"pads":row_pads}
 check(save._write_json(TRACE,{"home":home_record,"route":route_record}),"actual fixture identities and digests persisted")
func read_save(route:bool)->void:
 var trace:Variant=save._read_json(TRACE)
 if not check(trace is Dictionary and trace.has_all(["home","route"]),"prior real writer trace available"):
  return
 var expected:Dictionary=trace.route if route else trace.home
 var title:=ROUTE_NAME if route else HOME_NAME
 var path:String=save._slot_path(expected.id)
 if not check(FileAccess.get_sha256(path)==expected.sha,"real save bytes unchanged across process restart"):
  return
 game._title_front.load_button.pressed.emit();await process_frame
 var selected:Button
 for b in game._title_picker.find_children("*","Button",true,false):
  if b.text==title:selected=b;break
 if not check(is_instance_valid(selected),"actual title Load Game named row"):
  return
 selected.pressed.emit()
 if not check(await wait_for(func():return game.is_playing() and game.players.size()==1,650.),"actual selected cold-load mobile Main reached gameplay"):
  return
 check(game.loaded and game._spawn_region_interest.get("ordinary_continue",false),"real ordinary mobile continuation used selected-save construction interest")
 check(game.level.passenger_network._deferred_ports,"distant unneeded harbor geometry deferred in real Main")
 check(game._startup_gate.worker_count==1,"actual one-world startup")
 var n=game.level.passenger_network
 if route:
  check(n.is_port_ready(0) and n.is_port_ready(1) and n.is_port_ready(3) and not n.is_port_ready(2),"all stored recovery regions warm, unrelated Gloom remains cold")
 else:
  check([0,1,2,3].all(func(i):return not n.is_port_ready(i)),"saved home resumes without distant authored ports")
 for key:String in expected.centers:
  var slot:=int(key)
  check(g.checkpoint_for(slot).is_equal_approx(vec(expected.centers[key])),"saved center retained seat "+key)
  check(g.checkpoint_spawn_for(slot).is_equal_approx(vec(expected.pads[key])),"actual registered five-pad return unchanged seat "+key)
  var player=game.player(1) if slot==1 else game.join(slot,100+slot)
  check(is_instance_valid(player) and player.pet.global_position.distance_to(vec(expected.pads[key]))<1.5,"actual resumed/spawned player near own saved pad seat "+key)
  check(is_instance_valid(player.view) and player.view.is_inside_tree() and is_instance_valid(player.map_notice) and is_instance_valid(player.cam) and player.cam.is_inside_tree(),"actual joined saved seat has an active map view and camera "+key)
  if slot==5:
   var labels:Array=[player.wallet_hud.map_label,player.wallet_hud.gold_label,player.wallet_hud.honey_label] if is_instance_valid(player.wallet_hud) else []
   check(labels.size()==3 and labels.all(func(label):return is_instance_valid(label) and label.is_inside_tree() and label.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER),"P5 wallet labels created and centered on joined map view")
 check(FileAccess.get_sha256(path)==expected.sha,"no writes or reset of selected save during Continue")
