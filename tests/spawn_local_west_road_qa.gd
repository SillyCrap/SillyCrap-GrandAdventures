extends SceneTree
var game
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,description:String)->void:
 checks+=1
 if not ok:fails+=1
 print("WEST NATIVE ","PASS " if ok else "FAIL ",description)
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
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("title unavailable");quit(2);return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 game._title_front.play_button.pressed.emit();await process_frame
 var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
 if not is_instance_valid(entry):printerr("fresh picker unavailable");quit(2);return
 entry.text="West Road Native QA";entry.text_submitted.emit(entry.text)
 if not await wait_for(func():return game.is_playing() and game.players.size()==1,600.):printerr("adventure timeout");quit(2);return
 var p=game.player(1).pet
 var director=game.get_node("SnowEnemyEncounters")
 var id:="snow_lowland_west_pass"
 check(director.available_stretches.has(id),"actual West Pass candidate registered")
 check(director.zones.values().all(func(z):return z.selection_tries==0),"no distant zone exhausted its preflight at hut")
 for i in 720:
  if not p.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 var fire=game.level.find_child("WestPassTurnoutFire",true,false)
 if not is_instance_valid(fire):printerr("actual neighboring checkpoint absent");quit(3);return
 root.get_node("Game").set_checkpoint(fire.checkpoint_position(),1);p.respawn()
 check(await wait_for(func():return not director.selected_stretch(id).is_empty() or director.zones[id].selection_tries>=3,20.),"actual player approaches West road native preflight")
 var data:Dictionary=director.available_stretches[id][0]
 var a:Vector2=director._axis_edge(data,-1.)
 var b:Vector2=director._axis_edge(data,1.)
 var axis:Vector2=data.axis.normalized();var side:=axis.orthogonal()
 var space=root.world_3d.direct_space_state
 for off in data.lane_offsets:
  var misses:Array=[];var last:=INF
  for i in range(20):
   var uv:=a.lerp(b,float(i)/19.)+side*float(off)
   var hit:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y))
   if hit.is_empty():misses.append([i,"ground"]);continue
   if not director._empty(hit.position,true,director._exclude_actors()):misses.append([i,"clearance"])
   if is_finite(last) and absf(last-hit.position.y)>.48:misses.append([i,"step"])
   last=hit.position.y
  print("WEST NATIVE LANE ",off," misses=",misses)
 for uv in [a,b]:
  var ground:Dictionary=director._surface_near(Vector3(uv.x,0.,uv.y))
  if ground.is_empty():print("WEST NATIVE endpoint has no actual floor ",uv);continue
  var anchors=[]
  for center in director._ordered_fixed_anchors(data,uv):
   var f:Array=director._formation(data,ground.position+Vector3.UP*.025,center,0.,true)
   if f.size()==3:anchors.append(center)
  print("WEST NATIVE VALID FORMATIONS ",uv," ",anchors)
  check(not anchors.is_empty(),"actual safe complete 2+1 formation for endpoint")
 check(director._lowland_escape_lanes(data),"two contiguous original capsule-clear escape lanes")
 check(director._stretch_supported(data),"actual native full route support")
 check(not director.selected_stretch(id).is_empty(),"local director selects an actually supported window")
 if not director.selected_stretch(id).is_empty():
  data=director.selected_stretch(id)
  a=director._axis_edge(data,-1.)
  axis=data.axis.normalized()
  var outside:Vector2=a-axis*1.45
  var support:Dictionary=director._surface_near(Vector3(outside.x,0.,outside.y))
  if support.is_empty():check(false,"native entry start exists")
  else:
   p.global_position=support.position+Vector3.UP*.55;p.velocity=Vector3.ZERO
   p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
   for frame in 30:await physics_frame
   # Set a deterministic QA seed whose genuine production chance roll
   # passes; never enable the fixture-only force-chance switch in Main.
   var random:=RandomNumberGenerator.new()
   for n in 100:
    random.seed=n
    if random.randf()<.20:director.entry_rng.seed=n;break
   var entry_tries:int=director.zones[id].entry_rolls
   var appeared:=false
   for frame in 240:
    p.forced={"move":Vector3(axis.x,0.,axis.y),"action":false,"action_held":false}
    await physics_frame
    if director.pack_for(id).size()==3:appeared=true;break
   p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
   check(appeared and director.zones[id].entry_rolls==entry_tries+1,"real Pet walks into verified road; actual chance spawns one full pack")
   if appeared:
    var pack:Array=director.pack_for(id)
    check(pack[0].life==2 and pack[1].life==2 and pack[2].life==3,"solo actual roster 2+2+3 hit count")
    var health_before:int=director.remaining_hits(id,1)
    for frame in 100:await physics_frame
    check(pack.all(func(e):return is_instance_valid(e) and e.emerge_left<=0.),"actual clawing snow emergence finishes")
    check(director.remaining_hits(id,1)==health_before,"no damage during emergence")
    var hits:=0
    var done:=false
    for frame in 2700:
     await physics_frame
     if not root.get_node("Game").snow_zone_ready(id):done=true;break
     var living:Array=director.pack_for(id).filter(func(e):return is_instance_valid(e) and e.life>0)
     if living.is_empty():break
     living.sort_custom(func(x,y):return x.global_position.distance_to(p.global_position)<y.global_position.distance_to(p.global_position))
     var enemy=living[0]
     var delta:Vector3=(enemy.global_position-p.global_position).slide(Vector3.UP)
     var move:=delta.normalized()
     var action:bool=delta.length()<2.25 and p.facing.dot(move)>.45 and p.is_on_floor() and not p.winding and p.charging<=0. and p.butt<=0.
     if is_instance_valid(p.rig) and p.rig.ragdolling:move=Vector3.ZERO;action=false
     p.forced={"move":move,"action":action,"action_held":false,"sprint":false}
    p.forced={"move":Vector3.ZERO}
    check(done,"actual Stiffles can clear whole narrow West Pass pack using ordinary ram input")
 print("WEST NATIVE SUMMARY ",checks-fails,"/",checks)
 quit(1 if fails else 0)
