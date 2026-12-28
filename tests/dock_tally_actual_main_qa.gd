extends SceneTree
## Actual full Main/CloudDock/Porter Min route and local input smoke.
## Run only in a dedicated temporary XDG_DATA_HOME. QA positions the
## controlled hero at supported native points beside Wu/Pickup/return;
## the actual loaded leg must be completed by native walking input.
## -- --staged-title-startup --full-world-startup-reference --mobile-main-thread-build
const ID:="wu_lunch_cover"
var main
var p
var q
var job
var g
var n:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
 n+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label);return ok
func wait_for(f:Callable,seconds:float)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<deadline:
  if f.call():return true
  await process_frame
 return false
func finish(code:=0)->void:
 print("DOCK TALLY ACTUAL MAIN ",n-bad,"/",n)
 quit(code if code!=0 else int(bad>0))
func pad(device:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func place_beside(actor)->bool:
 for d in [Vector3(0,0,.85),Vector3(0,0,-.85),Vector3(1.15,0,0),Vector3(-1.15,0,0)]:
  var at:Vector3=actor.global_position+d
  var space=actor.get_world_3d().direct_space_state
  var excluded:Array[RID]=[p.get_rid(),actor.get_rid()]
  var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.6,at-Vector3.UP*.6,1,excluded)
  var hit=space.intersect_ray(ray)
  if hit.is_empty() or hit.normal.y<.8 or absf(hit.position.y-actor.global_position.y)>.5:continue
  if not space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.15,hit.position+Vector3.UP*1.5,1,excluded)).is_empty():continue
  p.global_position=hit.position+Vector3.UP*.10;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
  for k in 8:await physics_frame
  if p.is_on_floor() and job._near(p,actor):return true
 return false
func press(expected:Callable)->bool:
 p.forced={}
 await process_frame
 Input.action_press("p1_interact")
 for i in 3:
  await physics_frame
  await process_frame
 Input.action_release("p1_interact")
 return await wait_for(expected,2.)
func follow_min(seconds:=40.)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<deadline:
  if job.phase()>=2:p.forced={"move":Vector3.ZERO};return true
  var actor=job.porter()
  if not is_instance_valid(actor):p.forced={"move":Vector3.ZERO};await physics_frame;continue
  var to:Vector3=actor.global_position+Vector3(0,0,.75)-p.global_position;to.y=0.
  if actor.routine_i==1 and actor.extra.get("at_stop",false)==false and to.length()>.15:p.forced={"move":to.normalized()*.32}
  else:p.forced={"move":Vector3.ZERO}
  await physics_frame
 p.forced={"move":Vector3.ZERO}
 return false
func run()->void:
 var temp:=OS.get_environment("XDG_DATA_HOME")
 if not temp.begins_with("/tmp/") or not ProjectSettings.globalize_path("user://").begins_with(temp+"/") or FileAccess.file_exists("user://save.json"):
  printerr("Dedicated disposable data required");finish(2);return
 seed(42)
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 root.add_child(main);current_scene=main;g=root.get_node("Game")
 if not check(await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,240.),"real Main interactive title"):
  finish(2);return
 main._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 main._title_front.play_button.pressed.emit();await process_frame
 var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
 if not check(is_instance_valid(entry),"actual New Adventure named picker"):
  finish(2);return
 entry.text="Wu dock tally native QA";entry.text_submitted.emit(entry.text)
 if not check(await wait_for(func():return main.is_playing() and main.players.size()==1,650.),"actual Main starts"):
  finish(2);return
 p=main.player(1).pet
 if not check(await wait_for(func():return not p.dozing and not main.in_cutscene and not main.has_node("StumpMorning"),35.),"actual home wake completes"):
  finish(2);return
 q=main.quests;job=q.terrace_jobs.dock_job
 var fire=main.level.find_child("CloudDockApproachFire",true,false)
 if not check(is_instance_valid(fire) and fire.seat_pads.size()==5,"authored Cloud Dock checkpoint and native registered pads"):
  finish(2);return
 # Authoring QA begins at the genuine dock checkpoint; no production
 # teleport or new gameplay anchor exists.
 g.set_checkpoint(fire.checkpoint_position(),1);p.respawn()
 await wait_for(func():return is_instance_valid(job.giver()) and p.is_on_floor(),30.)
 var wu=job.giver()
 if not check(is_instance_valid(wu) and is_instance_valid(job.porter(false)) and is_instance_valid(job.deck()) and job.survey(),"actual native Wu/Min route and lower wharf support"):
  finish(3);return
 if not check(await place_beside(wu),"native controlled player has support and clear interaction at Wu"):
  finish(3);return
 var offered:=false
 for s in 300:
  q.schedule._seed=s+17
  if q.schedule.offer(job.GIVER,true,true)==ID:offered=true;break
 var before:int=g.gold_for(1)
 if not check(offered and await press(func():return q.state.get(ID)=="on"),"actual fresh input accepts Wu’s random ordinary offer"):
  finish(3);return
 var journal=load("res://scripts/pause_adventure.gd").ordinary_jobs_projection(main,1)
 check(journal.jobs.any(func(row):return row.id==ID and row.status=="Active"),"accepted-only real journal projection")
 main.quest_compass.credit_purchase(1)
 check(main.quest_compass.can_track(1,ID) and main.quest_compass.select_quest(1,ID),"one test-purchased map fragment points at genuine Min")
 var at:Vector3=job.PICKUP+Vector3(0,0,.8)
 var hit=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.4,at-Vector3.UP*.4,1,[p.get_rid()]))
 if not check(not hit.is_empty() and job.deck().is_ancestor_of(hit.collider),"actual Lower deck supports start beside Min"):
  finish(3);return
 p.global_position=hit.position+Vector3.UP*.10;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 if not check(await wait_for(func():return job._at_stop(job.porter(),0) and job._near(p,job.porter()),70.),"native Min reaches actual pickup stop"):
  finish(3);return
 if not check(await press(func():return job.phase()==1),"real input tallies original pickup"):
  finish(3);return
 var saved=q.to_save();q.restore(saved)
 check(job.phase()==1 and q.carrier_seat.get(ID)==1,"actual quest save restore preserves pickup progress")
 if not check(await follow_min(),"actual native hero walks beside genuinely moving loaded Min"):
  finish(3);return
 # Wait for the same actor's real unloading stop; adjust player through
 # its native movement controller, never set the porter phase or pose.
 var deadline:=Time.get_ticks_msec()+45000
 while Time.get_ticks_msec()<deadline:
  var min_actor=job.porter()
  if is_instance_valid(min_actor) and job._at_stop(min_actor,1) and job._near(p,min_actor):break
  if is_instance_valid(min_actor):
   var to:Vector3=min_actor.global_position+Vector3(0,0,.75)-p.global_position;to.y=0.
   p.forced={"move":to.normalized()*.34 if to.length()>.20 else Vector3.ZERO}
  await physics_frame
 if not check(job._at_stop(job.porter(),1) and job._near(p,job.porter()),"native porter reached unload and player follows"):
  finish(3);return
 if not check(await press(func():return job.phase()==3) and job.target(1)==job.giver(),"actual fresh unload press points purchased guide back to Wu"):
  finish(3);return
 check(g.gold_for(1)==before,"no reward before report")
 wu=job.giver()
 if not is_instance_valid(wu):
  p.global_position=fire.checkpoint_position()+Vector3.UP
  await wait_for(func():return is_instance_valid(job.giver()),15.);wu=job.giver()
 if not check(is_instance_valid(wu) and await place_beside(wu),"native return interaction point supported"):
  finish(3);return
 check(await press(func():return q.state.get(ID)=="done") and g.gold_for(1)==before+2,"actual Main turn-in exactly two gold")
 check(await press(func():return true) and g.gold_for(1)==before+2,"repeat input cannot mint another reward")
 finish()
