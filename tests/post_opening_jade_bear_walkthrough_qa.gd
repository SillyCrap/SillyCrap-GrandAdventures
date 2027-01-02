extends SceneTree
## Real source Main and legitimate saved completed opening. The fixture
## repositions only outside the market trigger (not into combat), then
## actual normal movement and mapped action drive the original Bear and fire.
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print("POST OPENING BEAR ","PASS " if ok else "FAIL ",label)
func frames(n:int):
 for i in n:await physics_frame
func run():
 var started:=Time.get_ticks_msec()
 var main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing() or main.startup_world_pending():
  if Time.get_ticks_msec()-started>420000:quit(2);return
  await process_frame
 await main._finish_title_adventure({"fresh":false,"devices":[-1],"host":false})
 await frames(45)
 var g=root.get_node("Game");var chapter=g.opening_chapter
 ck(chapter.complete(),"genuine completed opening save admitted via Continue")
 if not chapter.complete():quit(1);return
 var d=main.story.checkpoint_bear
 var fire=d._fire_for("jade_valley");var p=main.player(1).pet
 if not is_instance_valid(fire):ck(false,"original Jade kettle present");quit(1);return
 var prior:Vector3=g.checkpoint_for(1)
 var producer=main.get_node("OpeningStoryAmbush")
 var at:=Vector3(-119.4,-31.55,-90.)
 var floor:Dictionary=producer._surface_near(at)
 if floor.is_empty():ck(false,"original market shoulder supported");quit(1);return
 p.global_position=floor.position+Vector3.UP*.1;p.velocity=Vector3.ZERO
 main.larry.global_position=floor.position+Vector3(0,.1,1.4);main.larry.velocity=Vector3.ZERO
 p.forced={"move":Vector3.ZERO};await frames(60)
 ck(d.site.is_empty() and d.pending.is_empty() and not fire.overlaps_body(p),"fixture begins outside genuine Jade challenge with no preactivation")
 for i in 240:
  var delta:Vector3=(fire.global_position-p.global_position).slide(Vector3.UP)
  p.forced={"move":delta.normalized()*.42}
  await physics_frame
  if d.site=="jade_valley":break
 p.forced={"move":Vector3.ZERO}
 ck(d.site=="jade_valley" and d.pending.has("jade_valley") and not fire.lit,"ordinary actual foot entry starts original Jade Bear after story")
 ck(g.checkpoint_for(1).is_equal_approx(prior),"unresolved challenge does not relocate saved checkpoint")
 if d.site!="jade_valley":quit(1);return
 for i in 180:
  await physics_frame
  if d.landed:break
 ck(d.landed and d.hp==d.HITS and main.story.bear.is_on_floor(),"original Bear lands on real floor at full difficulty")
 if not d.landed:quit(1);return
 var b=main.story.bear
 var death0:int=p.death_serial
 # Real Pet controls approach, press and back away during attack tells.
 # No injected damage, HP writes, position changes or invulnerability.
 for i in 3600:
  await physics_frame
  if d.receipts.has("jade_valley"):break
  if p.death_serial!=death0 or d.site!="jade_valley":break
  var delta:Vector3=(b.global_position-p.global_position).slide(Vector3.UP)
  var dist:=delta.length();var dir:=delta.normalized()
  if d.tell>=0.0:
   p.forced={"move":-dir,"sprint":true}
  elif dist>2.4:
   p.forced={"move":dir*.70}
  elif d.clock-float(d.hit_at.get(p,-100.))>.68 and not p.rig.ragdolling and p.is_on_floor():
   p.forced={"move":dir*.42,"action":true,"action_held":false}
  else:p.forced={"move":Vector3.ZERO}
  if i%300==0:print("POST OPENING BEAR combat ",i," hp=",d.hp," actor=",p.global_position," bear=",b.global_position," death=",p.death_serial," tell=",d.tell)
 p.forced={}
 ck(d.receipts.has("jade_valley") and d.receipts.size()==1,"real mapped-input Bear victory earns one Jade receipt")
 ck(fire.lit and g.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()),"victory actually lights and saves original Jade checkpoint")
 if fails==0:ck(load("res://scripts/save_game.gd").save(main,"user://post_opening_jade_bear.json"),"real completed chapter and Bear receipt save to disk")
 print("POST OPENING BEAR QA ",checks-fails,"/",checks)
 quit(int(fails>0))
