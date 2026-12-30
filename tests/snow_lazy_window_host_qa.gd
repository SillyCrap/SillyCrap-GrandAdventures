extends SceneTree
## Actual original prepared high terrain + original scatter vs exact
## native streamed owner with all original snow candidate/jitter support.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const PIN=preload("res://scripts/world/snow_stream_support_pins.gd")
const EAST="snow_east_approach"
const WEST="snow_west_approach"
class Level:
 extends RefCounted
 var high:Node3D
 var terrain:Node3D
 var mine
 var campfires=[]
class MainFixture:
 extends Node3D
 var state:=1
 var guest=false
 var net
 var world_stream_host:Node
 var stiffles:Node
 var larry:Node
 var hud
 var exploration_map
 var players=[]
 var level:=Level.new()
 func is_playing():return state==1
 func has_mirror_assignments():return false
 func _layout(_b):pass
 func _flash(_text):pass
 func _refresh_menu_pause():pass
 func all_pets()->Array:return players.map(func(s):return s.pet)
 func free_slot()->int:
  for slot in range(1,6):
   if player(slot)==null:return slot
  return -1
 func join(slot:int,device:int):
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").named("Larry"),"p%d_"%slot)
  add_child(p);p.global_position=Vector3.ZERO;p.controlled=true;p.frozen=false;p.set_physics_process(false)
  var s:=Seat.new();s.slot=slot;s.remote=device>=300;s.pet=p;s.view=Control.new();add_child(s.view)
  players.append(s)
  if slot==2:larry=p
  return s
 func leave(seat):
  players.erase(seat);seat.pet.queue_free();seat.view.queue_free()

 func player(slot):
  for s in players:
   if s.slot==slot:return s
  return null
class Seat:
 extends RefCounted
 var pet:Node3D
 var view:Control
 var slot=1
 var remote=false
 var leaving=false
class Traveller:
 extends CharacterBody3D
 signal respawned
 var char_name="Stiffles"
 var prefix="p1_"
 var controlled=true
 var menu_input_blocked=false
 var roster_dormant=false
 var puppet=false
 var knocks=0
 func can_return_to_checkpoint():return true
 func knocked(_d,_big=false):knocks+=1
 func respawn():position=Vector3.ZERO;respawned.emit()
class HighSlice:
 extends Node3D
 var baked:Resource
 func land_face_y(x:float,z:float)->float:
  var gx:=clampf((x-baked.from.x)/baked.step,0.,baked.w-1.001)
  var gz:=clampf((z-baked.from.y)/baked.step,0.,baked.d-1.001)
  var i:=int(gx);var j:=int(gz);var u:=gx-i;var v:=gz-j
  var n:int=baked.w;var h:PackedFloat32Array=baked.h;var o:=j*n+i
  return h[o]+(h[o+1]-h[o])*u+(h[o+n]-h[o])*v if u+v<=1.0 else h[o+1+n]+(h[o+n]-h[o+1+n])*(1.-u)+(h[o+1]-h[o+1+n])*(1.-v)
var good:=0
var bad:=0
var game
var director_script:Script
var snapshots:={}
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("SNOW OWNER ","PASS " if ok else "FAIL ",label)
func spin(n:int):
 for i in n:await physics_frame
func checkpoints(main)->void:
 for at in [Vector3(2.28,13,-181.5),Vector3(-78.4,70.27,-429.2),Vector3(-97,96.9,-551.2),Vector3(-69.9,100.06,-568.1),Vector3(-101.6,107.2,-497),Vector3(-98.6,112,-525.2),Vector3(-188,84,-502.5),Vector3(-142.236,90.91792,-533.694),Vector3(-158,125.8,-601.5),Vector3(-8,104,-577.2),Vector3(54.675,105,-594.563),Vector3(118,106,-613.2),Vector3(197,115.45,-633.5),Vector3(157.4,131.5,-566.8),Vector3(87.,49.,-339.),Vector3(-76.5,146.9387,-741.),Vector3(-20.5,159.,-690.)]:
  var n:=Node3D.new();main.add_child(n);n.position=at;main.level.campfires.append(n)
func build(streamed:bool,lazy:=false)->Dictionary:
 var main:=MainFixture.new();main.name="Main";root.add_child(main)
 var high:=HighSlice.new();main.add_child(high);main.level.high=high
 var ppath:="user://high-prepared-audit.prepared-draft.res"
 high.baked=ResourceLoader.load(ppath,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not PREP.verify_draft(high.baked):return {}
 var bowl=load("res://scripts/world/bee_bowl.gd")
 var land:Node3D
 var rt:Node3D
 var old_requirements:Dictionary={}
 if streamed:
  var draft=ResourceLoader.load("user://high-actual-authoring.draft.res")
  var plan:Dictionary=draft.get_meta("plan").duplicate(true)
  var survey:Dictionary=draft.get_meta("survey")
  plan.schema=2;plan.generation="prepared-high:"+high.baked.get_meta(PREP.META).identity.fingerprint
  plan.source_sha=FileAccess.get_sha256(ppath);plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
  plan.native_route_certificate=true;plan.admission_owner_verified=true
  var pins:Array=[]
  for bucket in ["continue","transport"]:
   for at in plan.required[bucket]:pins.append({"reason":"actual original "+bucket,"at":at,"requires_here":true,"registration_only":true})
  var active:={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":survey.unassigned.spawn[0],"requires_here":false}],"pins":pins,"cameras":[]}
  old_requirements=PIN.apply(high.baked,plan,active,PIN.rectangles(director_script.STRETCHES))
  var result:=HIGH.compose(high.baked,plan,active,PIN.rectangles(director_script.STRETCHES),null,lazy)
  if result.is_empty():return {}
  land=result.root;rt=land.get_meta("cell_stream")
 else:
  bowl.trees(high.baked);land=high.baked.build()
 high.add_child(land);high.add_child(bowl.rock(high.baked.land().skin()))
 main.exploration_map=load("res://scripts/exploration_map.gd").new()
 main.exploration_map.register_atlas_site("three_lantern_city",Vector3(85,49,-335))
 checkpoints(main)
 var pet:=Traveller.new();var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.25;shape.height=1.;c.shape=shape;c.position.y=.5;pet.add_child(c);main.add_child(pet);pet.position=Vector3(0,50,-220)
 var seat:=Seat.new();seat.pet=pet;main.players.append(seat);main.stiffles=pet
 return {"main":main,"high":high,"pet":pet,"rt":rt,"old_requirements":old_requirements,"land":land}

func sample(d:Node3D)->Dictionary:
 var report:={}
 for id in director_script.STRETCHES:
  var rows:Array=[]
  for data in director_script.STRETCHES[id]:
   var axis:Vector2=data.axis.normalized()
   for j in [data.jitter.x,0.,data.jitter.y]:
    var q:Dictionary=data.duplicate(true);q.center=data.center+axis*j;q.bounds=Rect2(data.bounds.position+axis*j,data.bounds.size)
    rows.append([data.key,j,d._stretch_supported(q)])
  report[id]=rows
 return report
func at_ground(d:Node3D,p:Vector2)->Vector3:
 var y:float=d.high.land_face_y(p.x,p.y)
 var hit:Dictionary=d._ground(Vector3(p.x,y,p.y),2.8,false)
 return Vector3.INF if hit.is_empty() else hit.position+Vector3.UP*.025
func enter(d:Node3D,p:Traveller,id:String,data:Dictionary,direction:int)->bool:
 p.global_position=Vector3(0,50,-220);await spin(1);d._physics_process(1./60.)
 var axis:Vector2=data.axis.normalized()*float(direction)
 var edge:Vector2=d._axis_edge(data,-float(direction))
 for j in 10:
  var pos:=at_ground(d,edge+axis*(-1.5+.4*j))
  if not pos.is_finite():return false
  p.global_position=pos;await spin(1);d._physics_process(1./60.)
  if not d.pack_for(id).is_empty():return true
 return false
func low_owner(main)->Dictionary:
 var low=load("res://scripts/world/lower_slopes.gd").baked()
 var raw=ResourceLoader.load("user://lower-actual-authoring.draft.res")
 var plan:Dictionary=raw.get_meta("plan").duplicate(true);var survey:Dictionary=raw.get_meta("survey")
 plan.schema=2;plan.auto_interest=false;plan.lead_radius=48.;plan.vertical_lead=40.;plan.native_route_certificate=true;plan.admission_owner_verified=true
 var pins:Array=[]
 for bucket in ["continue","transport"]:
  for at in plan.required[bucket]:pins.append({"reason":"actual original "+bucket,"at":at,"requires_here":true,"registration_only":true})
 var active:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":survey.unassigned.spawn[0],"requires_here":false}],"pins":pins,"cameras":[]}
 var lowland=load("res://scripts/lowland_snow_road.gd")
 var rects:=PIN.rectangles({"west":lowland.windows(load("res://scripts/valley.gd").pass_trail()),"camp":lowland.camper_windows(load("res://scripts/valley.gd").pass_trail())})
 var exact:=PIN.apply(low,plan,active,rects)
 var land:Node3D=low.build_stream_candidate(plan,active)
 if not is_instance_valid(land):return {}
 main.add_child(land);var rt:Node3D=land.get_meta("cell_stream");rt.set_meta("lazy_snow_support",true)
 return {"rt":rt,"land":land,"old":exact,"rects":rects}
func union_rows(rt:Node3D,data:Dictionary)->Dictionary:
 var all_keys:Dictionary={};var all_batches:Dictionary={}
 for id in data:
  for row in data[id]:
   var actual:=PIN.live_requirements(rt,PIN.rectangles({id:[row]}))
   if not actual.ok:return {}
   for key in actual.keys:all_keys[key]=true
   for key in actual.batches:all_batches[key]=true
 var keys:=PackedStringArray(all_keys.keys());keys.sort()
 var b:=PackedStringArray(all_batches.keys());b.sort()
 return {"keys":keys,"batches":b}
func wait_until(fn:Callable,seconds:=30.)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<end:
  if fn.call():return true
  await process_frame
 return fn.call()
func mark(s:String):
 var f:=FileAccess.open(OS.get_environment("SNOW_SYNC").path_join(s),FileAccess.WRITE);f.store_string(s);f.close()
func marked(s:String)->bool:return FileAccess.file_exists(OS.get_environment("SNOW_SYNC").path_join(s))
func approach(d,id:String,at_offset:float)->Vector3:
 var data:Dictionary=director_script.STRETCHES[id][0]
 var uv:Vector2=data.center-data.axis.normalized()*at_offset
 return Vector3(uv.x,d.high.land_face_y(uv.x,uv.y)+1.,uv.y)
func ready_keys(rt:Node3D,required:Dictionary)->bool:
 return Array(required.keys).all(func(key):return rt.state(key)==rt.CellState.READY) and Array(required.batches).all(func(key):return rt.scatter_stream._rows[key].state==rt.scatter_stream.BatchState.READY)
func finish(main:Node3D):
 if is_instance_valid(main):
  main.queue_free();await process_frame;await process_frame
 var enemy=load("res://scripts/snow_enemy.gd")
 await wait_until(func():return enemy._warm_requests.is_empty(),15.)
 for type in ["AudioStreamPlayer","AudioStreamPlayer2D","AudioStreamPlayer3D"]:
  for p in root.find_children("*",type,true,false):p.stop();p.stream=null
 await create_timer(.3).timeout
 print("SNOW LAZY QA ",good,"/",good+bad)
 quit(int(bad>0))
func run():
 game=root.get_node("Game");game.reset()
 director_script=load("res://scripts/snow_enemy_encounters.gd")
 check(PIN.supports_live_requests(),"actual exact mandatory scatter API available")
 if bad:await finish(null);return
 # Exact prior eager native high owner as oracle, not a fake plane.
 var eager:=build(true,false)
 check(not eager.is_empty(),"original eager High source owner")
 if bad:await finish(null);return
 check(await wait_until(func():return eager.rt.initial_ready() and ready_keys(eager.rt,eager.old_requirements),60.),"prior eager original all snow native cell and batch support")
 if bad:await finish(eager.main);return
 var oracle=director_script.new().setup(eager.main,1,true);eager.main.add_child(oracle);oracle.set_physics_process(false)
 var prior_support:=sample(oracle)
 var initial_eager:int=eager.rt.initial_keys().size()
 var eager_bowl:int=eager.land.get_meta("full_resident_bowl_appended")
 var eager_pins:int=eager.land.get_meta("bowl_overlap_pins")
 var original_eager_keys:PackedStringArray=eager.rt.initial_keys()
 print("SNOW LAZY eager initial ",initial_eager," old keys ",eager.old_requirements.keys.size()," batches ",eager.old_requirements.batches.size()," bowl ",eager_bowl," pins ",eager_pins)
 eager.main.queue_free();await spin(5);eager.clear();oracle=null
 game.reset()
 var stage:=build(true,true)
 check(not stage.is_empty(),"actual lazy High source owner")
 if bad:await finish(null);return
 var low:=low_owner(stage.main)
 check(not low.is_empty(),"actual original lower native owner")
 if bad:await finish(stage.main);return
 var rt:Node3D=stage.rt
 var host=load("res://scripts/world/world_stream_host_candidate.gd").new();stage.main.add_child(host);host.runtimes.assign([low.rt,rt]);host.admitted=true;host.selected_decision={"mode":"lan_host"};host.set_physics_process(false);stage.main.world_stream_host=host
 check(await wait_until(func():return rt.initial_ready() and low.rt.initial_ready(),60.),"actual mandatory registration/transport/Bowl initial owner support")
 check(rt.initial_keys().size()<initial_eager and Array(rt.initial_keys()).all(func(k):return original_eager_keys.has(k)) and stage.land.get_meta("full_resident_bowl_appended")==eager_bowl and stage.land.get_meta("bowl_overlap_pins")==eager_pins,"fewer initial high cells, original Bowl and mandatory registration subset untouched")
 print("SNOW LAZY initial ",rt.initial_keys().size(),"/343 versus eager ",initial_eager)
 var exact:=union_rows(rt,director_script.STRETCHES)
 check(exact.keys==stage.old_requirements.keys and exact.batches==stage.old_requirements.batches,"union of every lazy original high jitter envelope matches precise old eager physical keys and complete batch deps")
 var low_live:=PIN.live_requirements(low.rt,low.rects)
 check(low_live.ok and low_live.keys==low.old.keys and low_live.batches==low.old.batches,"exact old lowland West/camper envelope keys and decor dependencies retained")
 var d=director_script.new().setup(stage.main,1,true);stage.main.add_child(d);d.set_physics_process(false)
 var before_rng:int=d.rng.state;var before_entry:int=d.entry_rng.state
 stage.pet.position=Vector3(-80.,-25.,-30.)
 d._physics_process(.25)
 check(d.rng.state==before_rng and d.entry_rng.state==before_entry and d.encounter_status().values().all(func(q):return q.attempts==0 and q.entry_rolls==0 and q.selected==""),"distant home does not select/RNG/roll any original snow encounter")
 var net=load("res://scripts/net_coop.gd").new().setup(stage.main);stage.main.net=net;stage.main.add_child(net);net.set_process(false)
 check(net.host(),"genuine ENet host with actual native streamed providers")
 mark("host_ready")
 check(await wait_until(func():return marked("guest_ready") and stage.main.player(2)!=null and net.guests.size()==1,60.),"authentic independent NetCoop P2 admitted")
 if bad:mark("done");await finish(stage.main);return
 var remote=stage.main.player(2).pet
 check(load("res://scripts/world/lan_stream_seats.gd").actor(stage.main,stage.main.player(2))==remote,"actual live mapped remote actor verified")
 # Both real controlled positions are outside the windows, but inside the
 # original XYZ approach envelope. Unmapped remote flag cannot request mine.
 stage.pet.global_position=approach(d,WEST,55.)
 remote.global_position=approach(d,EAST,55.)
 var fake:=Traveller.new();stage.main.add_child(fake);fake.global_position=approach(d,"snow_mine_approach",0.)
 var bogus:=Seat.new();bogus.slot=3;bogus.remote=true;bogus.pet=fake;stage.main.players.append(bogus)
 check(load("res://scripts/world/lan_stream_seats.gd").actor(stage.main,bogus)==null,"unmapped remote flags cannot contribute native window support")
 var current={1:{"pet":stage.pet,"at":stage.pet.global_position,"eligible":true},2:{"pet":remote,"at":remote.global_position,"eligible":false}}
 var wanted:Dictionary={}
 for id in d.available_stretches:
  for row in d._near_candidates(id,current):wanted[row.key]=row
 check(not d._near_candidates(EAST,current).is_empty() and not d._near_candidates(WEST,current).is_empty(),"real independent player positions approach both original areas")
 var requested:=union_rows(rt,{"near":wanted.values()})
 var cold_groups:Array=[]
 var ready_groups:Array=[]
 for id in d.available_stretches:
  var near:Array=d._near_candidates(id,current)
  if near.is_empty():continue
  var required:=union_rows(rt,{id:near})
  if ready_keys(rt,required):ready_groups.append(id)
  else:cold_groups.append(id)
 d._physics_process(.25)
 var statuses:Dictionary=d.encounter_status()
 print("SNOW LAZY actual approach pre-ready ",ready_groups," cold ",cold_groups," status ",statuses)
 check(not cold_groups.is_empty() and cold_groups.all(func(id):return statuses[id].attempts==0 and statuses[id].entry_rolls==0 and statuses[id].selected=="") and d.entry_rng.state==before_entry and (not ready_groups.is_empty() or d.rng.state==before_rng),"every cold approached region waits for all native keys without RNG/retry/entry (independently ready region may select)")
 check(cold_groups.has(EAST) and ready_groups.has(WEST) and cold_groups.all(func(id):return statuses[id].reason=="awaiting_native_window") and ready_groups.all(func(id):return statuses[id].attempts>=1),"real authenticated remote East drives cold exact request; local already-supported West selects independently")
 check(d.encounter_status()["snow_mine_approach"].selected=="" and d.encounter_status()["snow_mine_approach"].attempts==0,"unmapped distant remote flag does not select or request a mine window")
 check(await wait_until(func():return ready_keys(rt,requested),60.),"complete original native exact approach cells, scatter batches, and dependencies ready for both seats")
 d._physics_process(.25)
 check(not d.selected_stretch(EAST).is_empty() and not d.selected_stretch(WEST).is_empty() and d._stretch_supported(d.selected_stretch(EAST)) and d._stretch_supported(d.selected_stretch(WEST)),"only after support both original regions select native validated stretches")
 # Test all prior authored original window endpoints, one exact native request
 # per window. This is explicit source parity QA, not startup behavior.
 for id in director_script.STRETCHES:
  for item in director_script.STRETCHES[id]:
   host.snow_window_ready(item,false)
 check(await wait_until(func():return ready_keys(rt,exact),60.),"explicit QA every original window full terrain and scatter dependencies available")
 check(sample(d)==prior_support,"all original authored base/jitter native surface and formation support matches old eager reference")
 # The local player makes a genuine boundary crossing in a selected window.
 remote.global_position=approach(d,WEST,55.)
 var data:Dictionary=d.selected_stretch(EAST)
 var axis:Vector2=data.axis.normalized();var edge:Vector2=d._axis_edge(data,-1.)
 var start:=at_ground(d,edge-axis*1.5)
 if start.is_finite():
  stage.pet.global_position=start;d._physics_process(.016)
  for j in 10:
   var dest:=at_ground(d,edge+axis*(-1.5+.4*j))
   if not dest.is_finite():break
   stage.pet.global_position=dest;d._physics_process(1./60.)
   if not d.pack_for(EAST).is_empty():break
 check(not d.pack_for(EAST).is_empty() and d.encounter_status()[EAST].entry_rolls==1,"genuine supported local boundary gets exactly one roll and actual safe enemy formation")
 var rolls:int=d.encounter_status()[EAST].entry_rolls
 stage.pet.global_position=Vector3(85.,49.,-335.)
 d._physics_process(1./60.)
 check(d.pack_for(EAST).is_empty() and game.snow_zone_ready(EAST) and d.encounter_status()[EAST].entry_rolls==rolls,"safe-town movement retreats original pack without clear or reroll")
 mark("done")
 check(await wait_until(func():return marked("guest_done") and net.guests.is_empty(),40.),"actual remote disconnect releases seat and no unauthenticated window claim")
 net.stop()
 await finish(stage.main)
