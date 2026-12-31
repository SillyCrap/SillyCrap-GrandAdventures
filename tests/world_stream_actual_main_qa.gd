extends SceneTree
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
## Real assembled Main, original Lantern Town-to-Jade trail and both
## controllable heroes out and back, no jump or checkpoint shortcuts.
var game
var route_gate:Node
var streamed:Node3D
var ready_before:=0
var startup_us:=0
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*3.,p-Vector3.UP*4.,1,exclude)
  var h:=space.intersect_ray(ray)
  if h.is_empty():return Vector3.INF
  if h.collider is StaticBody3D:return h.position
  exclude.append(h.collider.get_rid())
 return Vector3.INF
func walk(p:CharacterBody3D,dest:Vector3,index:int)->bool:
 var last:=0;var best:=INF;var prev:=p.global_position;var round_them:=0
 for frame in 430:
  var delta:Vector3=(dest-p.global_position).slide(Vector3.UP)
  if delta.length()<.45 and absf(p.global_position.y-dest.y)<1.1:
   p.forced={"move":Vector3.ZERO};return true
  # Somebody standing in the lane isn't the land's fault: go round them, as a player would.
  for j in p.get_slide_collision_count():
   if p.get_slide_collision(j).get_collider().is_in_group("folk"):round_them=40
  round_them-=1
  p.forced={"move":delta.normalized().rotated(Vector3.UP,1.15 if round_them>0 else 0.)}
  await physics_frame
  if p.global_position.distance_to(prev)>2.1 or respawns[p]!=0 or p.has_meta("passing"):
   printerr("WEST unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.028:best=delta.length();last=frame
  if frame-last>150:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var hit:=p.get_slide_collision(j)
  hits.append([str(hit.get_collider().get_path()),hit.get_normal(),hit.get_position(),hit.get_travel(),hit.get_remainder()])
 print("WEST STALL STATE velocity ",p.velocity," floor ",p.is_on_floor()," wall ",p.is_on_wall()," frozen ",p.frozen," actual motion ",p.get_position_delta()," forced ",p.forced)
 printerr("WEST STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func run()->void:
 seed(42)
 startup_us=Time.get_ticks_usec()
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 game.world_stream_candidate=config()
 print("WORLD HOST exact two provider config lower pins ",game.world_stream_candidate.lower_active.pins.size()," high pins ",game.world_stream_candidate.high_active.pins.size())
 root.add_child(game);current_scene=game
 if not "--staged-title-startup" in OS.get_cmdline_user_args():printerr("WORLD HOST integrated title gate required");await finish(2);return
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("WORLD HOST title shell timed out");await finish(2);return
 if not game.startup_world_pending() or game.level!=null or not game.players.is_empty():printerr("WORLD HOST title did not precede actual worker");await finish(2);return
 print("WORLD HOST staged title interactive ms=",(Time.get_ticks_usec()-startup_us)/1000.0)
 game._title_front.skip_intro()
 for device in [1,2]:pad(device,JOY_BUTTON_A)
 if game._title_devices.size()!=2:printerr("WORLD HOST two early title seats missing");await finish(2);return
 game._title_front.settings_button.pressed.emit()
 if not game.pause.is_open() or game.pause.page!="settings":printerr("WORLD HOST early settings unavailable");await finish(2);return
 game.pause.close()
 game._title_front.play_button.pressed.emit()
 await process_frame
 var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
 if not is_instance_valid(entry):printerr("WORLD HOST early fresh picker unavailable");await finish(2);return
 entry.text="World Stream Native QA"
 entry.text_submitted.emit(entry.text)
 if not game._startup_gate.has_request("adventure") or not game.players.is_empty():printerr("WORLD HOST fresh queued request not held");await finish(2);return
 var identity:int=game.get_instance_id()
 if not await wait_for(func():return game.is_playing() and game.players.size()==2,600.):printerr("WORLD HOST staged actual adventure timed out");await finish(2);return
 if game.get_instance_id()!=identity or game._startup_gate.worker_count!=1 or game.startup_world_pending() or game._startup_gate.has_request():printerr("WORLD HOST duplicate world or request");await finish(2);return
 if game._startup_gate.profile.title_visible>=game._startup_gate.profile.world_ready:printerr("WORLD HOST no title overlap");await finish(2);return
 if not game.level.home.indoors(game.player(1).pet.global_position) or not game.level.home.indoors(game.player(2).pet.global_position):printerr("WORLD HOST actual fresh seats not home");await finish(2);return
 print("WORLD HOST staged actual title + queued adventure one worker, true both hut seats, phases ",game._startup_gate.profile)
 route_gate=game.world_stream_host
 if not is_instance_valid(route_gate) or not route_gate.initial_ready():printerr("WORLD HOST not actual two providers");await finish(2);return
 streamed=route_gate.runtimes[0];var highrt=route_gate.runtimes[1]
 if game.level.campfires.size()!=load("res://scripts/checkpoint_bear.gd").registered_ids().size():printerr("WORLD HOST checkpoint count changed ",game.level.campfires.size());await finish(2);return
 for fire in game.level.campfires:
  if fire.seat_pads.size()!=5:printerr("WORLD HOST checkpoint pad missing ",fire.name);await finish(2);return
 printerr("WORLD HOST original 56 checkpoints/280 seat pads intact, actual initial lower ",streamed.initial_keys().size(),"/129 high ",highrt.initial_keys().size(),"/343")
 ready_before=streamed.ids().size()-streamed._far.size()
 var high_before:int=highrt.ids().size()-highrt._far.size()
 for i in 720:
  if not game.player(1).pet.dozing and not game.player(2).pet.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 if game.player(1).pet.dozing or game.player(2).pet.dozing:printerr("WORLD HOST home wake incomplete");await finish(2);return
 var director=game.get_node_or_null("SnowEnemyEncounters")
 if not is_instance_valid(director):printerr("WORLD HOST missing original enemy director");await finish(2);return
 var enemy_status:Dictionary=director.encounter_status()
 printerr("WORLD HOST actual snow enemy selection ",enemy_status)
 for id in ["snow_east_approach","snow_west_approach"]:
  if director.selected_stretch(id).is_empty() or not director._stretch_supported(director.selected_stretch(id)):
   printerr("WORLD HOST original enemy region failed native support ",id);await finish(2);return
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 for p in pets:respawns[p]=0;p.respawned.connect(func():respawns[p]+=1)
 # Actual registered save/checkpoint targets, not a hand-picked arbitrary
 # actor teleport. Game resolves each exact seat pad before real respawn.
 var g=root.get_node("Game")
 var high_fire=game.level.find_child("BearPeakTrailFire",true,false)
 if not is_instance_valid(high_fire):printerr("WORLD HOST missing actual BearPeak checkpoint");await finish(2);return
 var points:Array[Vector3]=[]
 var trail:Array=game.level.valley.public_trail()
 for i in trail.size()-1:
  var a:Vector3=trail[i];var b:Vector3=trail[i+1]
  var n:=ceili(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))/2.)
  for j in n:
   var q:=a.lerp(b,float(j)/n);points.append(Vector3(q.x,q.z,q.y))
 var last:Vector3=trail[-1];points.append(Vector3(last.x,last.z,last.y))
 var low_fire=game.level.find_child("WestPassTurnoutFire",true,false)
 if not is_instance_valid(low_fire):printerr("WORLD HOST missing actual designated WestPassTurnoutFire");await finish(2);return
 var nearest:=0;var best:=INF
 for i in points.size():
  var d:float=low_fire.seat_pads[0].distance_to(points[i])
  if d<best:best=d;nearest=i
 printerr("WORLD HOST designated actual West turnout pad nearest authored route index ",nearest," geometric distance ",best)
 g.set_checkpoint(low_fire.checkpoint_position(),1);g.set_checkpoint(high_fire.checkpoint_position(),2)
 var low_pad:Vector3=g.checkpoint_spawn_for(1);var high_pad:Vector3=g.checkpoint_spawn_for(2)
 printerr("WORLD HOST registered actual checkpoints ",low_fire.name," low ",low_pad," ",high_fire.name," high ",high_pad)
 for p in pets:
  p.forced={"move":Vector3.ZERO}
  p.respawn()
 for i in 240:
  if respawns[pets[0]]==1 and respawns[pets[1]]==1 and pets[0].is_on_floor() and pets[1].is_on_floor():break
  await physics_frame
 if respawns[pets[0]]!=1 or respawns[pets[1]]!=1 or not pets[0].is_on_floor() or not pets[1].is_on_floor() or pets[0].global_position.distance_to(low_pad)>2. or pets[1].global_position.distance_to(high_pad)>2.:
  printerr("WORLD HOST dual actual checkpoint admission failed ",pets.map(func(p):return p.global_position)," respawns ",respawns);await finish(3);return
 printerr("WORLD HOST both different-elevation seats grounded by real registered checkpoint respawn")
 # Actual low route, keep high seat live independently (not frozen).
 for p in pets:respawns[p]=0
 for i in range(nearest,points.size()):
  var dest:Vector3=await admission(points[i])
  if not dest.is_finite() or not await walk(pets[0],dest,i):await finish(4);return
  if i%8==0:printerr("WORLD HOST WEST outward ",i," at ",pets[0].global_position," upper seat ",pets[1].global_position)
 for i in range(points.size()-2,-1,-1):
  var dest:Vector3=await admission(points[i])
  if not dest.is_finite() or not await walk(pets[0],dest,i):await finish(4);return
  if i%8==0:printerr("WORLD HOST WEST return ",i," at ",pets[0].global_position)
 for i in range(1,nearest+1):
  var dest:Vector3=await admission(points[i])
  if not dest.is_finite() or not await walk(pets[0],dest,i):await finish(4);return
 if respawns[pets[0]]!=0 or respawns[pets[1]]!=0 or not game.exploration_map.to_save().has("west_pass"):printerr("WORLD HOST unexpected respawn or undiscovered route");await finish(4);return
 if not pets[1].is_on_floor() or pets[1].global_position.distance_to(high_pad)>3.:printerr("WORLD HOST distant upper seat lost physical floor");await finish(4);return
 # Actual upper checkpoint's originating authored approach direction is the
 # genuine upper route map row. Walk a portion of that route, no teleport.
 var upper_anchor:Vector3=Vector3(0.,192.,-908.) # HighMountain.TRAIL exact final authored row
 var delta:Vector3=(upper_anchor-pets[1].global_position).slide(Vector3.UP)
 var upper_before:Vector3=pets[1].global_position
 var dest2=await admission(upper_before+delta.normalized()*3.)
 if not dest2.is_finite() or not await walk(pets[1],dest2,1000):printerr("WORLD HOST actual upper approach not traversed");await finish(4);return
 if respawns[pets[1]]!=0 or pets[1].global_position.distance_to(upper_before)<2. or not pets[1].is_on_floor():await finish(4);return
 var low_final:int=streamed.ids().size()-streamed._far.size();var high_final:int=highrt.ids().size()-highrt._far.size()
 printerr("WORLD HOST actual final lower ",low_final," from ",ready_before," high ",high_final," from ",high_before," guards ",route_gate.diagnostic()," high position ",pets[1].global_position)
 if low_final<=ready_before or high_final<=high_before or route_gate.lower_seen==0 or route_gate.high_seen==0:printerr("WORLD HOST physical progress missing");await finish(5);return
 printerr("WORLD HOST SUCCESS actual 74-point low out/back + live high registered checkpoint and approach, no extra world")
 await finish(0)

func finish(status:int)->void:
 printerr("WORLD HOST result exit ",status," orphan before cleanup ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
 Node.print_orphan_nodes()
 if is_instance_valid(game) and not game._building_apart:
  game.queue_free();await process_frame;await process_frame
  await physics_frame;await physics_frame
  printerr("WORLD HOST orphan after queue_free ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT));Node.print_orphan_nodes()
 quit(status)

func admission(p:Vector3)->Vector3:
 for i in 240:
  if route_gate.sweep(p+Vector3.UP*.12,p+Vector3.UP*.12,.55,1.7):
   var hit:=floor_at(p)
   if hit.is_finite():return hit
  await physics_frame
 printerr("WORLD HOST admission timed out at ",p," ",route_gate.diagnostic())
 return Vector3.INF

func config()->Dictionary:
 var low=ResourceLoader.load("user://lower-actual-authoring.draft.res")
 var high=ResourceLoader.load("user://high-actual-authoring.draft.res")
 var ppath:="user://high-prepared-audit.prepared-draft.res"
 var prepared=ResourceLoader.load(ppath)
 var out:={"prepared_path":ppath}
 for name in ["lower","high"]:
  var d=low if name=="lower" else high
  var plan:Dictionary=d.get_meta("plan").duplicate(true)
  var survey:Dictionary=d.get_meta("survey")
  var pins:Array=[]
  for bucket in ["continue","transport"]:
   for p in plan.required[bucket]:
    pins.append({"reason":"actual native "+bucket+" registration","at":p,"requires_here":true,"registration_only":true})
  var seats:Array=[]
  for i in 2:seats.append({"slot":i+1,"at":survey.unassigned.spawn[i],"requires_here":false})
  plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true
  plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
  if name=="high":plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint;plan.source_sha=FileAccess.get_sha256(ppath)
  out[name+"_plan"]=plan
  out[name+"_active"]={"schema":1,"host_verified":true,"seats":seats,"pins":pins,"cameras":[]}
 return out

func pad(device:int,button:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=down;root.push_input(e,true)
func wait_for(predicate:Callable,seconds:float)->bool:
 var deadline:=Time.get_ticks_msec()+int(seconds*1000.0)
 while Time.get_ticks_msec()<deadline:
  if predicate.call():return true
  await process_frame
 return false
