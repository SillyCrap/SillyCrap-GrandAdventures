extends "res://tests/native_bound_owner_main_review_qa.gd"
## Independent real ENet Main processes; all source-only flags remain non-exported.
var sync:String
var role:String
var chosen:Dictionary={}
var game:Node3D
var commit:String
var profile:String
func check(ok:bool,label:String):_check(ok,label)
func wait_for(pred:Callable,seconds:float)->bool:return await _wait(pred,seconds)
func pad(device:int,button:JoyButton):_pad(device,button)
func mark(key:String):FileAccess.open(sync.path_join(key),FileAccess.WRITE).store_string(key)
func marked(key:String)->bool:return FileAccess.file_exists(sync.path_join(key))
func finish():
 print("BOUND REAL LAN ",role," ",checks-failures,"/",checks," failed=",failures)
 if is_instance_valid(game) and is_instance_valid(game.net) and game.net.mode!=0:game.net.stop()
 quit(1 if failures else 0)
func watch(pred:Callable,seconds:float)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000.);var next:=0
 while Time.get_ticks_msec()<end:
  if pred.call():return true
  if Time.get_ticks_msec()>=next:
   next=Time.get_ticks_msec()+5000
   print("BOUND LAN STATUS ",role," mode=",game.net.mode," status=",game.net.status," peers=",game.net.multiplayer.get_peers()," pending=",game.net._pending_stream_guests.keys()," snap=",game.net.snapshots)
  await process_frame
 return pred.call()
func cold_unrelated(h)->bool:
 return h.cold_jade_qa.state==h.cold_jade_qa.State.COLD and h.cold_bog_qa.state==h.cold_bog_qa.State.COLD and h.cold_mine_qa.state==h.cold_mine_qa.State.COLD and h.cold_fixed_high_qa.records.saddle.state==h.cold_fixed_high_qa.State.COLD and h.cold_fixed_high_qa.records.city.state==h.cold_fixed_high_qa.State.COLD
func exercise_host_story()->bool:
 var h=game.world_stream_host;var jade=h.cold_jade_qa;var state=root.get_node("Game");var chapter=state.opening_chapter
 check(chapter.stage()=="initial_ambush" and chapter.pending_native_source(game,jade) and not chapter.world_certified(game),"actual authenticated fresh LAN host opening enrolled, native story certificate correctly pending")
 if failures:return false
 var p=game.player(1).pet
 for i in 1200:
  if not p.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 check(not p.dozing,"actual host opening input released")
 if failures:return false
 var target:Vector3=jade.original.pads[0]
 check(not h.sweep(target,target+Vector3.DOWN*1.35,.55,1.7,p),"actual host assigned Jade request blocked until exact original physical owner")
 check(await watch(func():return jade.state in [jade.State.READY,jade.State.FAILED],180.) and jade.state==jade.State.READY,"actual host original complete Jade native owner mounted")
 check(chapter.world_certified(game) and not chapter.pending_native_source(game,jade),"actual LAN host original opening native route and cast certificate")
 if failures:return false
 var producer=game.get_node("OpeningStoryAmbush");var cinema=game.get_node("OpeningCinematics");var route=load("res://scripts/opening_chapter_route.gd")
 var a:=Vector3(-136.5,-31.55,-56.8);var ground:Dictionary=producer._surface_near(a)
 if ground.is_empty():check(false,"actual original outside ambush route floor");return false
 for i in 600:
  if h.sweep(ground.position+Vector3.UP*.1,ground.position,.55,1.7,p):break
  await physics_frame
 var cheats=load("res://scripts/dev_cheats.gd").new();cheats.main=game;game.add_child(cheats)
 cheats._move(game.player(1),ground.position+Vector3.UP*.1,Vector3.RIGHT)
 p.forced={"move":Vector3.ZERO}
 for i in 90:await physics_frame
 check(p.is_on_floor(),"actual original dry outside ambush body grounded")
 var spawned:=false;var saw_precombat:=false;var released:=false
 for f in 3600:
  await physics_frame
  var pack:Array=producer.pack_for(route.AMBUSH_ID);var alive:Array=[]
  for e in pack:
   if is_instance_valid(e) and e.life>0:alive.append(e)
  if pack.size()==3 and not alive.is_empty():spawned=true
  if chapter.stage()=="meet_queen":break
  if cinema.token>0 and cinema.beat=="precombat":saw_precombat=true;p.forced={};continue
  if saw_precombat and not p.frozen and not released:released=true
  var aim_at:=Vector3(-128.,p.global_position.y,-56.8);var press:=false
  if not alive.is_empty():
   alive.sort_custom(func(a,b):return a.global_position.distance_to(p.global_position)<b.global_position.distance_to(p.global_position))
   var enemy=alive[0];var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP);var direction:=delta.normalized()
   aim_at=enemy.global_position
   if enemy.emerge_left>0 or p.rig.ragdolling:aim_at=p.global_position
   elif p.winding or p.charging>0. or p.butt>0. or p.glide>0.:pass
   elif enemy.windup_until>0. and enemy.target==p and delta.length()<1.8 and p.facing.dot(direction)<.35:aim_at=p.global_position+direction.cross(Vector3.UP)*2.
   elif delta.length()<2.25 and p.facing.dot(direction)>.45 and p.is_on_floor():press=true
  var d:Vector3=(aim_at-p.global_position).slide(Vector3.UP)
  p.forced={"move":d.normalized() if d.length()>.18 else Vector3.ZERO,"action":press,"action_held":false,"sprint":false}
 p.forced={"move":Vector3.ZERO}
 check(spawned and saw_precombat and released,"actual native LAN host authored three-member ambush and original cinematic relinquishes input")
 check(chapter.stage()=="meet_queen","actual original native host combat completes first story and advances only after defeat")
 if failures:return false
 # Now the same real authenticated assigned remote P2 gets a host-owned
 # direct original surveyed destination. Guest receives only ordinary RPC
 # snapshots and independently publishes local terrain, never quests.
 var remote=game.player(2);var at:Vector3=jade.original.pads[1]
 check(game.net.quest_remote_owner(2,remote.pet),"actual authenticated remote P2 actor authority on host")
 check(state.set_checkpoint(jade.original.center,2),"actual host stores original Jade checkpoint for remote P2")
 remote.pet.respawn()
 check(await watch(func():return remote.pet.is_on_floor() and remote.pet.global_position.distance_to(at)<3.,90.),"actual host checkpoint recovery grounds remote P2 at original surveyed Jade pad")
 mark("jade_sent")
 return failures==0
func run():
 role=OS.get_environment("LAN_STREAM_ROLE");sync=OS.get_environment("LAN_STREAM_SYNC")
 commit=OS.get_environment("LAN_STREAM_COMMIT");profile=OS.get_environment("LAN_STREAM_PROFILE")
 if OS.has_feature("template") or not REVIEW.requested() or role not in ["host","guest"] or profile not in ["mobile","full"] or commit.length()!=40 or not commit.is_valid_hex_number(false) or sync.is_empty() or not DirAccess.dir_exists_absolute(sync):quit(2);return
 var mobile:=profile=="mobile"
 var options:=ConfigFile.new();options.set_value("game","material_quality",1 if mobile else 0);options.set_value("game","opening_film",false);options.save("user://settings.cfg")
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile
 load("res://scripts/mats.gd").set_handheld_materials(mobile);load("res://scripts/terrain.gd").set_handheld_materials(mobile)
 var config:=_config();var reg:=_registry(false)
 if config.is_empty() or reg.is_empty() or reg.get("actual_native_host_verified")!=false or reg.get("source_commit")!=commit:check(false,"exact current source profile and actual named registry");finish();return
 var named:Resource=ResourceLoader.load(REVIEW.ROOT+"named_checkpoints/owner.res","Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if named==null or named.get_script()!=null:check(false,"actual typed source named record");finish();return
 chosen=named.get_meta("native_owner_record",{}).get("named",{}).get("monk_forest",{})
 if chosen.is_empty() or chosen.pads.size()!=5 or not chosen.aliases.all(func(k):return reg.pads.get(k)==chosen.pads and reg.owners.get(k)==chosen.owners):check(false,"exact original named Monk pad registry");finish();return
 game=load("res://scenes/main.tscn").instantiate();main=game;game.force_mobile_budget=mobile;game.world_stream_candidate=config
 var mode:="lan_host" if role=="host" else "lan_guest"
 game.world_stream_selection={"verified":true,"source_qa_only":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[1],"supported_modes":[mode],"unsupported_modes":["offline_fresh","offline_continue","unknown_checkpoint","lan_guest" if role=="host" else "lan_host"],"tested_mode_seats":{mode:[1]},"tested_lan_host_rosters":[[1,2]] if role=="host" else []},"registry":reg}
 root.add_child(game);current_scene=game
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):check(false,"real title interactive");finish();return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A);game._title_front.online_button.pressed.emit();await process_frame
 if role=="host":
  game.pause.find_child("HostNewAdventure",true,false).pressed.emit();await process_frame
  var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false);entry.text="Bound LAN "+str(int(Time.get_unix_time_from_system()));entry.text_submitted.emit(entry.text)
  check(await wait_for(func():return game.is_playing() and game.net.mode==1 and game.players.size()==1,500.),"real host local Fresh startup")
  if failures:finish();return
  var h=game.world_stream_host
  check(game.streamed_lan_host() and h.admitted and cold_unrelated(h) and h.cold_fixed_high_qa.records.monk.state==h.cold_fixed_high_qa.State.COLD and h.verified_package==null and h.review_context!=null and h.review_context.review_allowed() and not h.review_context.has_method("is_verified_for_stream") and h.build_profile=={"lite":mobile,"plain":mobile,"handheld":1 if mobile else 0},"actual source-only host selected cold owners, exact profile and no signed package authority")
  var state=root.get_node("Game")
  check(state.set_checkpoint(chosen.center,2),"actual selected original independent P2 recovery stored in Game while native owner cold")
  if failures:finish();return
  mark("host_ready")
  check(await watch(func():return game.player(2)!=null and game.net.guests.size()==1 and game.net.snapshots>0,500.),"real authenticated remote P2 accepted after original Monk native owner ready")
  if failures:finish();return
  var p=game.player(2).pet
  check(game.player(2).remote and p.global_position.distance_to(chosen.pads[1])<3. and game.player(1).pet.global_position.distance_to(chosen.pads[1])>100.,"host remote actor actual exact Monk pad and P1 distant home")
  check(h.cold_fixed_high_qa.records.monk.state==h.cold_fixed_high_qa.State.READY and cold_unrelated(h),"host only requested actual remote owner, unrelated physical owners cold")
  check(await watch(func():return marked("guest_ready"),240.),"independent real guest native presentation admitted")
  if not await exercise_host_story():finish();return
  check(await watch(func():return marked("guest_jade_ready"),240.),"actual guest independently remounts real host-authoritative Jade target")
  check(h.cold_fixed_high_qa.records.city.state==h.cold_fixed_high_qa.State.COLD,"actual host combat and authenticated remote Jade travel never prewarm unrelated City")

  var mode_record:Dictionary=load("res://tests/bound_native_host_draft_capture.gd").write_mode(main,commit,["actual_enet_authenticated_host_p1_remote_p2_monk_and_jade","actual_enet_host_native_opening_ambush","actual_enet_remote_original_checkpoint_grounded"])
  check(mode_record.get("ok",false),"actual connected host mode observation: "+str(mode_record.get("reason","")))
  if failures:finish();return
  mark("done")
  check(await watch(func():return game.player(2)==null and game.net.guests.is_empty(),60.),"actual ENet disconnect clears remote seat")
 else:
  check(await wait_for(func():return marked("host_ready"),600.),"independent host original source world prepared")
  if failures:finish();return
  game.pause._join_network_address("127.0.0.1")
  check(game._startup_gate.has_request("join") and game.players.is_empty(),"actual guest title join queued")
  check(await watch(func():return game.guest and game.net.my_slot==2 and game.net.snapshots>0,500.),"real ENet guest authenticated welcome")
  if failures:finish();return
  var h=game.world_stream_host;var presenter=game.net.guest_presentation();var p=game.player(1).pet
  check(game.streamed_lan_guest() and is_instance_valid(presenter) and h.admitted and h.active!=h and h.verified_package==null and h.review_context!=null and h.review_context.review_allowed() and not h.review_context.has_method("is_verified_for_stream") and h.build_profile=={"lite":mobile,"plain":mobile,"handheld":1 if mobile else 0},"actual native source guest provider, exact profile and no host movement or package authority")
  check(await watch(func():return presenter.diagnostic().frames>0 and p.global_position.distance_to(chosen.pads[1])<3.,240.),"actual authenticated guest presents own original remote Monk pad after owner physical ready")
  check(h.cold_fixed_high_qa.records.monk.state==h.cold_fixed_high_qa.State.READY and cold_unrelated(h),"guest native own target only, distant source owners cold")
  check(not load("res://scripts/save_game.gd").save(game),"guest cannot write local host save")
  if failures:finish();return
  mark("guest_ready")
  check(await watch(func():return marked("jade_sent"),420.),"actual host original LAN story completed then authoritative remote Jade destination sent")
  if failures:finish();return
  var jade=h.cold_jade_qa;var at:Vector3=jade.original.pads[1]
  check(await watch(func():return jade.state in [jade.State.READY,jade.State.FAILED],240.) and jade.state==jade.State.READY,"actual authenticated guest local complete original Jade native physical publication")
  check(await watch(func():return p.global_position.distance_to(at)<3.,90.),"actual guest presents host-authored own surveyed Jade destination after native floor ready")
  var chapter=root.get_node("Game").opening_chapter
  check(not chapter.world_certified(game) and not chapter.pending_native_source(game,jade),"guest original native region without host opening/cast progression authority")
  check(h.cold_bog_qa.state==h.cold_bog_qa.State.COLD and h.cold_mine_qa.state==h.cold_mine_qa.State.COLD,"unrelated native Bog/Mine remain cold after second authenticated target")
  check(h.cold_fixed_high_qa.records.city.state==h.cold_fixed_high_qa.State.COLD,"actual guest own Monk and Jade travel never prewarm unrelated City")

  if failures:finish();return
  var mode_record:Dictionary=load("res://tests/bound_native_host_draft_capture.gd").write_mode(main,commit,["actual_enet_authenticated_guest_own_monk_and_jade","actual_enet_guest_no_save_or_story_authority"])
  check(mode_record.get("ok",false),"actual authenticated guest mode observation: "+str(mode_record.get("reason","")))
  if failures:finish();return
  mark("guest_jade_ready")
  check(await watch(func():return marked("done"),90.),"actual paired host verifies both source-only remote destinations")
 finish()
