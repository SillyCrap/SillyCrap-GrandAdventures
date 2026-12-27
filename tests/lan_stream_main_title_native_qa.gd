extends "res://tests/world_stream_combined_main_qa.gd"
## Real Main title, source-native terrain/owner inputs, independent ENet processes.
## This QA fixture never grants compiled certificate authority.
var sync:String
var role:String
var pass_count:=0
var fail_count:=0
func mark(s:String):
 var f:=FileAccess.open(sync.path_join(s),FileAccess.WRITE);f.store_string(s)
func marked(s:String)->bool:return FileAccess.file_exists(sync.path_join(s))
func check(ok:bool,label:String):
 print("FULL LAN ",role," ","PASS " if ok else "FAIL ",label)
 pass_count+=int(ok);fail_count+=int(not ok)
func finish_lan():
 print("FULL LAN ",role," QA ",pass_count,"/",pass_count+fail_count)
 if is_instance_valid(game) and is_instance_valid(game.net) and game.net.mode!=0:game.net.stop()
 quit(int(fail_count>0))
func watch(predicate:Callable,seconds:float)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000.)
 var next:=0
 while Time.get_ticks_msec()<end:
  if predicate.call():return true
  if Time.get_ticks_msec()>=next:
   next=Time.get_ticks_msec()+5000
   print("FULL LAN STATUS ",role," net=",game.net.mode," status=",game.net.status," peers=",game.net.multiplayer.get_peers()," pending=",game.net._pending_stream_guests.keys()," selected=",game.world_stream_decision.get("mode")," pause=",game.pause.is_open()," page=",game.pause.page)
  await process_frame
 return predicate.call()
func run()->void:
 seed(42)
 role=OS.get_environment("LAN_STREAM_ROLE");sync=OS.get_environment("LAN_STREAM_SYNC")
 var registry:Dictionary=ResourceLoader.load("user://world_stream_checkpoint_registry.draft.res").get_meta("checkpoint_registry_v1")
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 game.world_stream_candidate=config()
 game.world_stream_selection={"verified":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[1],"supported_modes":["lan_host","lan_guest"],"unsupported_modes":["unknown_checkpoint"],"tested_mode_seats":{"lan_host":[1],"lan_guest":[1]},"tested_lan_host_rosters":[[1,2]]},"registry":registry}
 game.world_stream_candidate.building_options={"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}
 game.world_stream_candidate.cave_artifact=ResourceLoader.load("user://queen_cave_stream_exact.res");game.world_stream_candidate.cave_host_verified=true
 root.add_child(game);current_scene=game
 check(await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.),"actual early title ready")
 if fail_count:finish_lan();return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 game._title_front.online_button.pressed.emit();await process_frame
 if role=="host":
  game.pause.find_child("HostNewAdventure",true,false).pressed.emit();await process_frame
  var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
  entry.text="Stream LAN QA "+str(int(Time.get_unix_time_from_system()));entry.text_submitted.emit(entry.text)
  check(await wait_for(func():return game.is_playing() and game.net.mode==1 and game.players.size()==1,600.),"fresh actual hosted title starts ONE physically streamed adventure")
  if fail_count:finish_lan();return
  check(game.streamed_lan_host() and game._startup_gate.worker_count==1 and game.world_stream_host.admitted,"actual world host ownership and title LAN role selected")
  # Let authored waking sequence settle. Choose exact original registered
  # upper checkpoint independently of P1's home, without altering its save.
  var g=root.get_node("Game")
  var center:=Vector3.INF
  for key in registry.pads:
   if registry.owners[key][1]=="high" and registry.pads[key][1].y>120.:
    for fire in game.level.campfires:
     var at:Vector3=fire.checkpoint_position()
     if Vector3i((at*10.).round())==key:center=at;break
    if center.is_finite():break
  check(center.is_finite(),"actual registered high checkpoint selected for remote seat")
  if fail_count:finish_lan();return
  g.set_checkpoint(center,2)
  mark("host_ready")
  check(await watch(func():return game.player(2)!=null and game.net.guests.size()==1 and game.net.snapshots>0,180.),"actual authenticated guest accepted only after native remote seat")
  if fail_count:finish_lan();return
  var remote=game.player(2).pet;var at:Vector3=g.checkpoint_spawn_for(2)
  check(remote.global_position.distance_to(at)<3. and game.player(2).remote and game.player(1).pet.global_position.distance_to(at)>100.,"host P2 distinct high checkpoint and P1 home simultaneously")
  check(await wait_for(func():return marked("guest_ready"),120.),"independent actual guest presents admitted native target")
  mark("done")
  check(await wait_for(func():return game.player(2)==null and game.net.guests.is_empty(),60.),"real disconnect frees sealed remote slot")
 else:
  check(await wait_for(func():return marked("host_ready"),600.),"host first builds before this guest requests actual world")
  if fail_count:finish_lan();return
  game.pause._join_network_address("127.0.0.1")
  check(game._startup_gate.has_request("join") and game.players.is_empty(),"actual guest title queued exact join before worker")
  check(await watch(func():return game.guest and game.net.my_slot==2 and game.net.snapshots>0,180.),"actual guest full streamed title + ENet welcome")
  if fail_count:finish_lan();return
  var gate=game.net.guest_presentation();var p=game.player(1).pet
  check(game.streamed_lan_guest() and is_instance_valid(gate) and game._startup_gate.worker_count==1,"actual guest role installs presenter before first welcome")
  if fail_count:finish_lan();return
  check(await wait_for(func():return gate.diagnostic().frames>0 and p.global_position.y>120.,120.),"automatic actual Pet presents high authenticated seat")
  check(game.world_stream_host.admitted and game.world_stream_host.active!=game.world_stream_host and not load("res://scripts/save_game.gd").save(game),"guest has native owners but no host motion/save authority")
  mark("guest_ready")
  check(await wait_for(func():return marked("done"),120.),"host verified independent remote seat")
 finish_lan()
