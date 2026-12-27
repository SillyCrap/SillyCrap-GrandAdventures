extends SceneTree
var main
var game
var p
var buddy
var director
var chapter
var count:=0
var failed:=0
func _initialize():
 create_timer(900.).timeout.connect(quit.bind(2));run.call_deferred()
func check(ok:bool,label:String):
 count+=1
 if not ok:failed+=1;push_error("FAIL "+label)
 else:print("PASS ",label)
func frames(n:int):
 for i in n:await physics_frame
func run():
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing() or main.startup_world_pending():await process_frame
 game=root.get_node("Game");chapter=game.opening_chapter
 director=main.get_node("OpeningCinematics")
 await main._finish_title_adventure({"fresh":true,"devices":[-1],"host":false})
 await frames(45)
 p=main.player(1).pet;buddy=main.larry
 Input.action_press("p1_jump");await frames(3);Input.action_release("p1_jump")
 for i in 900:
  if not p.dozing and not p.frozen:break
  await physics_frame
 check(chapter.stage()=="initial_ambush","fresh authentic chapter before West Queen")
 # Fixture starts outside the arrival threshold in the actual descent, not
 # inside the encounter. Player's own motion enters the authored overlook.
 var from:=Vector3(-181.6,-49.40,-176.5)
 p.global_position=from;buddy.global_position=from+Vector3(-.7,0.,1.2)
 p.velocity=Vector3.ZERO;buddy.velocity=Vector3.ZERO
 await frames(45)
 check(p.is_on_floor() and director.token==0,"real tunnel floor before early scene boundary")
 var old_gold:int=game.gold;var old_honey:int=game.honey;var old_total:int=game.honey_total
 var seen:=false;var moved:=false;var pot_grab:=false;var vanished:=false;var old_stage:String=chapter.stage()
 var old_position:=Vector3.INF
 for i in 1600:
  if director.beat=="early_cave_theft" and is_instance_valid(director.camera):
   if not seen:
    seen=true;old_position=p.global_position
    check(p.frozen and main.player(1).vp.get_camera_3d()==director.camera,"actual native private cinematic camera and P1 held")
    check((main.player(1).cam.cam.cull_mask & director.early_cave.MASK)==0 and (director.camera.cull_mask & director.early_cave.MASK)!=0,"private layer excluded by ordinary game camera")
    check(not director.early_cave.bear.is_in_group("folk") and not director.early_cave.pot.is_in_group("honeypot"),"source actors are private presentation not gameplay duplicate/collectible")
    check(director.early_cave.points.size()>=80 and director.early_cave.total>35.,"real sampled floor route throne through bridge")
    check(load("res://scripts/story/voice_scene_gate.gd").cinematic(main),"ambient narrator/microphone suppressed")
   var art=director.early_cave
   if art.last_sample>3. and art.bear.global_position.distance_to(art.points[0])>4.:moved=true
   if art.last_sample>2. and art.pot.global_position.distance_to(art.pot_at)>1.:pot_grab=true
   if art.concealed and not art.bear.visible and not art.pot.visible:vanished=true
  elif seen:break
  else:
   var d:Vector3=(Vector3(-181.,-49.45,-182.)-p.global_position).slide(Vector3.UP)
   if d.length()>.15:p.forced={"move":d.normalized(),"action":false,"sprint":false}
   else:p.forced={}
  # allow scene claim as soon as the actual input reaches the physical
  # overlook; injected test movement is released before claim.
  if not seen and p.global_position.z<-180.3:p.forced={}
  await physics_frame
 p.forced={}
 check(seen,"fresh actual cave arrival triggered alternate scene before West")
 check(moved and pot_grab and vanished,"Bear takes pot, continuously runs past into fog and vanishes")
 check(chapter.stage()==old_stage and chapter.save_state().get("early_cave_seen",false),"one-time alternate receipt saved without normal advancement")
 check(game.gold==old_gold and game.honey==old_honey and game.honey_total==old_total,"no gold or honey reward or total mutation")
 check(not p.frozen and p.global_position.distance_to(old_position)<.25 and main.player(1).vp.get_camera_3d()==main.player(1).cam.cam,"actual hero and camera restored in original place")
 await frames(120)
 check(director.token==0 and not chapter.early_cave_eligible(main,game),"standing at same location does not replay")
 var path:="user://early_cave_seen_qa.json"
 check(load("res://scripts/save_game.gd").save(main,path),"actual SaveGame writes completed alternate scene")
 var file:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 check(file.opening_chapter.get("early_cave_seen",false),"actual save file includes one-time flag")
 var saved=chapter.save_state()
 var roundtrip=load("res://scripts/opening_chapter_state.gd").new();roundtrip.restore(saved)
 check(roundtrip.save_state().get("early_cave_seen",false) and roundtrip.stage()==old_stage,"one-time story flag round trips through save")
 # Independent normal-WEST saved-state fixture, with no early receipt.
 # Use the actual same Main and real physical cave approach, not a fake
 # stage completion. Prior native opening combat/Queen proof covers
 # how the normal MAYOR state is earned; this tests restored divergence.
 chapter.restore({"version":1,"stage":"meet_mayor","route_leg":0})
 check(chapter.certify_ambush(main,main.get_node("OpeningStoryAmbush")),"normal post-West fixture recertifies actual Main")
 check(not chapter.save_state().get("early_cave_seen",false),"normal-West fixture has no prior theft receipt")
 p.global_position=from;p.velocity=Vector3.ZERO;await frames(45)
 for i in 180:
  var direction:Vector3=(Vector3(-181.,-49.45,-182.)-p.global_position).slide(Vector3.UP)
  p.forced={"move":direction.normalized(),"action":false,"sprint":false} if direction.length()>.2 else {}
  if p.global_position.z<-180.3:p.forced={}
  await physics_frame
 p.forced={};await frames(90)
 check(p.is_on_floor() and p.global_position.z<-180. and chapter.stage()=="meet_mayor","actual physical cave return in post-West saved-state fixture")
 check(director.token==0 and not chapter.early_cave_eligible(main,game) and not chapter.save_state().get("early_cave_seen",false),"post-West arrival never plays alternate scene")
 print("EARLY CAVE ACTUAL ",count-failed,"/",count)
 quit(1 if failed else 0)
