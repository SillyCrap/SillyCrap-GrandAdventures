extends SceneTree
## Actual ordinary native Main: fresh local title selection, wake action, and
## original authored home-to-Bog walking route. Not a streamed-pack GPU benchmark.
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print("FRESH WALK ","PASS " if ok else "FAIL ",label)
func frames(n:int):
 for i in n:await physics_frame
func run():
 var started:=Time.get_ticks_msec()
 var main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true;root.add_child(main);current_scene=main
 while main.pause==null or not main.is_processing() or main.startup_world_pending():
  if Time.get_ticks_msec()-started>420000:quit(2);return
  await process_frame
 await main._finish_title_adventure({"fresh":true,"devices":[-1],"host":false});await frames(45)
 var g=root.get_node("Game");var p=main.player(1).pet
 ck(g.opening_chapter.stage()=="initial_ambush","fresh opening chapter through real title dispatch")
 Input.action_press("p1_jump");await frames(3);Input.action_release("p1_jump")
 for i in 900:
  if not p.dozing and not p.frozen and not main.in_cutscene:break
  await physics_frame
 ck(not p.dozing and not p.frozen,"actual mapped wake restores hero control")
 var wood=load("res://scripts/world/stump_wood.gd")
 var door:Vector3=main.level.home.doorway()
 var way:Array=[Vector2(door.x,door.z),Vector2(-278,-16)]
 way.append_array(wood.TRACK)
 way.append_array([Vector2(-193.5,-38.5),Vector2(-195.4,-45),Vector2(-195.2,-53),Vector2(-191.5,-61.5)])
 var next:=0;var stuck:=0;var best:=INF;var low:=INF;var bridge_jumps:=0
 var death0:int=p.death_serial
 var wall_started:=Time.get_ticks_msec()
 for i in 60*90:
  if next>=way.size():break
  var here:=Vector2(p.global_position.x,p.global_position.z)
  var goal:Vector2=way[next]
  var distance:=here.distance_to(goal);low=minf(low,p.global_position.y)
  if distance<1.6:
   print("FRESH WALK waypoint ",next," at=",p.global_position);next+=1;best=INF;stuck=0;continue
  if distance<best-.05:best=distance;stuck=0
  else:stuck+=1
  var go:Vector2=(goal-here).normalized()
  var phase:=stuck%120
  if phase>50:go=go.rotated((2.0 if (stuck/120)%2==0 else -2.0)*(1.0 if phase<85 else .4))
  var hop:=phase==45 or phase==90
  if hop:
   print("FRESH WALK recovery hop ",p.global_position," goal=",goal)
   if p.global_position.x>=-254. and p.global_position.x<=-245. and p.global_position.z>=-27. and p.global_position.z<=-16.:bridge_jumps+=1
  p.forced={"move":Vector3(go.x,0,go.y),"jump":hop,"sprint":true}
  await physics_frame
  if p.death_serial!=death0 or p.fainted or stuck>480:
   print("FRESH WALK STOP ",p.global_position," next=",next," stuck=",stuck," death=",p.death_serial);break
 p.forced={}
 ck(next==way.size() and low>-36.,"all original hut-to-Bog authored checkpoints walked on actual floor")
 ck(bridge_jumps==0,"bridge needs no recovery jump")
 ck(p.death_serial==death0 and not p.fainted,"no unexplained death/respawn")
 ck(g.opening_chapter.stage()=="initial_ambush","normal hut/Bog exploration leaves quest available")
 print("FRESH WALK QA ",checks-fails,"/",checks," elapsed_ms=",Time.get_ticks_msec()-wall_started)
 quit(int(fails>0))
