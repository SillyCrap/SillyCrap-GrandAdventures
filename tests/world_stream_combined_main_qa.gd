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
var initial_cave_fire:int=0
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
  for boat in game.level.passenger_network.ferries:
   if not boat.fare_offer_id(p).is_empty():boat.accept_fare(p) # explicit fixture input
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
 var survey:Dictionary=ResourceLoader.load("user://high-actual-authoring.draft.res").get_meta("survey")
 var homes:=PackedVector3Array(survey.unassigned.spawn.slice(0,5))
 # Actual native survey roots; source QA only, no production cert.
 game.world_stream_selection={"verified":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[2],"supported_modes":["offline_fresh"],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_mode_seats":{"offline_fresh":[2]}},"registry":{"schema":1,"pads":{},"owners":{},"home_points":homes,"home_owners":["independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome"]}}
 game.world_stream_candidate.building_options={"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}
 game.world_stream_candidate.cave_artifact=ResourceLoader.load("user://queen_cave_mobile_stream_exact.res" if preload("res://scripts/visual/how_fine.gd").lite else "user://queen_cave_stream_exact.res")
 game.world_stream_candidate.cave_host_verified=true
 print("WORLD HOST exact two provider config lower pins ",game.world_stream_candidate.lower_active.pins.size()," high pins ",game.world_stream_candidate.high_active.pins.size())
 root.add_child(game);current_scene=game
 if not "--staged-title-startup" in OS.get_cmdline_user_args() or not "--experimental-world-stream-select" in OS.get_cmdline_user_args():printerr("WORLD HOST integrated title gate required");await finish(2);return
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
 if not game.world_stream_decision.get("stream",false) or game.world_stream_decision.seats!=[1,2]:
  printerr("COMBINED selected title did not activate exact QA path ",game.world_stream_decision);await finish(2);return
 printerr("COMBINED owner census ",route_gate.building_owners.map(func(o):return [String(o.get_parent().name)+"/"+String(o.name),o._key,o.state()]))
 if route_gate.building_owners.size()!=21 or route_gate.cave_owners.size()!=1:
  printerr("COMBINED actual physical owner count incorrect ",route_gate.diagnostic());await finish(2);return
 var cave=route_gate.cave_owners[0]
 var cold:int=route_gate.building_owners.filter(func(o):return not o.resident()).size()
 var original_cave_fire=game.level.find_child("BeeCaveDryFloorFire",true,false)
 initial_cave_fire=original_cave_fire.get_instance_id() if is_instance_valid(original_cave_fire) else 0
 printerr("COMBINED initial actual shop owners cold ",cold,"/21; cave ",cave.state," hall loads ",cave._near_loads," original cave fire ",initial_cave_fire)
 if cold==0 or cave.state!=cave.State.COLD or cave._near_loads!=0 or initial_cave_fire==0 or original_cave_fire.seat_pads.size()!=5:
  printerr("COMBINED not true cold owners");await finish(2);return
 if game.level.campfires.size()!=load("res://scripts/checkpoint_bear.gd").registered_ids().size():printerr("WORLD HOST checkpoint count changed ",game.level.campfires.size());await finish(2);return
 for fire in game.level.campfires:
  if fire.seat_pads.size()!=5:printerr("WORLD HOST checkpoint pad missing ",fire.name);await finish(2);return
 printerr("WORLD HOST 56 original resident checkpoint groups with genuine cave deep hall cold, actual initial lower ",streamed.initial_keys().size(),"/129 high ",highrt.initial_keys().size(),"/343")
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
 var lazy_snow:bool=route_gate.lazy_snow_support()
 for id in ["snow_east_approach","snow_west_approach"]:
  if lazy_snow:
   # From the actual distant home, no eager road selection or chance roll.
   # Local native envelope/entry parity is a separate scoped encounter test.
   if not director.selected_stretch(id).is_empty() or enemy_status[id].attempts!=0 or enemy_status[id].entry_rolls!=0:
    printerr("WORLD HOST distant snow region consumed preflight at home ",id);await finish(2);return
  elif director.selected_stretch(id).is_empty() or not director._stretch_supported(director.selected_stretch(id)):
   printerr("WORLD HOST original eager enemy region failed native support ",id);await finish(2);return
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
 if game.join(3,3)!=null or game.players.size()!=2:
  printerr("COMBINED unsafe unverified extra seat joined");await finish(6);return
 game.leave(game.player(2))
 if game.player(2).leaving or game.players.size()!=2:
  printerr("COMBINED unsafe roster change");await finish(6);return
 printerr("COMBINED uncertified mid-game topology held; existing two seats intact")
 if not await verify_cave(cave,g):await finish(6);return
 if not await verify_shops():await finish(7);return
 if not await verify_ferry():await finish(8);return
 var capture=load("res://tests/world_stream_checkpoint_capture.gd")
 # Use the exact nominated source context, but only false-marked drafts.
 var source_commit:="3d8ad043eeea6a803cbdf6ef89a8aad54a56cd49"
 for arg:String in OS.get_cmdline_user_args():
  if arg.begins_with("--qa-source-commit="):source_commit=arg.trim_prefix("--qa-source-commit=")
 # The actual previously travelled original lower/upper primitive is
 # selected in the ordinary per-seat save; leave current ferry arrival
 # bodies untouched. Separate Continue fixture will read these exact bytes.
 g.set_checkpoint(low_fire.checkpoint_position(),1);g.set_checkpoint(high_fire.checkpoint_position(),2)
 var save=load("res://scripts/save_game.gd")
 if not save.save(game):printerr("COMBINED actual selected two-seat save failed");await finish(9);return
 var saved_sha:=FileAccess.get_sha256("user://adventures/"+save.active_slot()+".json")
 printerr("COMBINED actual saved selected two independent checkpoint identities ",g.checkpoint_spawn_for(1)," / ",g.checkpoint_spawn_for(2)," SHA ",saved_sha)
 var registry:Dictionary=capture.write_draft(game,source_commit)
 printerr("COMBINED actual checkpoint draft ",registry)
 if registry.is_empty():await finish(9);return
 var observed_routes:Array=["actual_stump_two_seat_fresh_ui","actual_west_74_point_out_and_back","actual_registered_upper_checkpoint_approach","actual_distant_snow_cold_before_approach" if lazy_snow else "actual_east_west_selected_native_snow_support","actual_queen_cave_mouth_to_deep_corridor","actual_lantern_jade_bog_named_portals_native","actual_bear_to_moving_cloud_two_rider_lease"]
 var evidence:={"source_commit":source_commit,"engine":Engine.get_version_info(),"build_profile":route_gate.build_profile,"mode":game.world_stream_decision.mode,"actual_seats":game.world_stream_decision.seats,"route_checks":observed_routes,"initial_lower":ready_before,"initial_high":high_before,"all_initial_native_fires":56,"same_cave_fire_id":initial_cave_fire,"actual_saved_sha":saved_sha,"exact_final_checkpoint_pads":[g.checkpoint_spawn_for(1),g.checkpoint_spawn_for(2)],"native_final":route_gate.diagnostic(),"source_draft_only":true}
 for path in ["user://building_stream_host_native_acceptance.log","user://world_stream_host_native_acceptance.log"]:
  var report:=FileAccess.open(path,FileAccess.WRITE)
  if report==null:await finish(9);return
  report.store_string("Native actual full Main selected offline fresh two seats; no automatic approval.\n"+str(evidence)+"\n")
  report.close()
 var fine=load("res://scripts/visual/how_fine.gd")
 var ver:=Engine.get_version_info()
 var profile={"engine_hash":ver.hash,"engine_string":ver.string,"game_version":str(ProjectSettings.get_setting("application/config/version","")),"os":OS.get_name(),"arch":"x86_64","features":[] if route_gate.build_profile.lite else ["linux"],"lite":route_gate.build_profile.lite,"plain":route_gate.build_profile.plain,"handheld":route_gate.build_profile.handheld}
 var built:Dictionary=load("res://tests/building_stream_host_capture.gd").write_draft(game,route_gate,source_commit,profile,{"LanternTown":true,"JadeValley":true,"HoneyBog":true})
 printerr("COMBINED building host capture success ",built.get("ok",false)," reason ",built.get("reason","")," counts ",built.get("evidence",{}).get("resident_counts",{})," cold ",built.get("evidence",{}).get("cold_counts",{}))
 if not built.get("ok",false):await finish(9);return
 var host_draft:Dictionary=load("res://tests/world_stream_host_capture.gd").write_draft(game,source_commit,profile,observed_routes)
 printerr("COMBINED actual host false draft ",host_draft)
 if not host_draft.get("ok",false):await finish(9);return
 printerr("COMBINED SUCCESS no duplicate world; exact owner native evidence, drafts false")
 await finish(0)

# Original named mouth fire, actual checkpoint respawn and authored route,
# not a guessed cave entrance or teleport to the deep room.
func verify_cave(cave:Node3D,g:Node)->bool:
 var fire=game.level.find_child("BeeCaveMouthFire",true,false)
 if not is_instance_valid(fire):return false
 var p:CharacterBody3D=pets[0]
 g.set_checkpoint(fire.checkpoint_position(),1)
 respawns[p]=0;p.respawn()
 for i in 240:
  if respawns[p]==1 and p.is_on_floor():break
  await physics_frame
 if respawns[p]!=1 or not p.is_on_floor():printerr("COMBINED cave mouth return failed");return false
 respawns[p]=0
 var route:Array=load("res://scripts/bee_cave_passage.gd").ROUTE
 # The exact checkpoint can already intersect the authored predictive
 # approach, waking before the player sees the hall. Never require a delay.
 var nearest:=0;var best:=INF
 for i in route.size():
  var dist:float=(p.global_position-route[i]).length()
  if dist<best:best=dist;nearest=i
 for i in range(nearest,route.size()):
  if not await walk(p,route[i],2000+i):
   printerr("COMBINED actual cave corridor failed at ",i," ",p.global_position);return false
 for i in 180:
  if cave.state==cave.State.READY:break
  await physics_frame
 var deep=game.level.find_child("BeeCaveDryFloorFire",true,false)
 var ok:bool=cave.state==cave.State.READY and cave._near_loads==(0 if preload("res://scripts/visual/how_fine.gd").lite else 1) and is_instance_valid(deep) and deep.get_instance_id()==initial_cave_fire and deep.seat_pads.size()==5 and game.level.campfires.size()==56
 printerr("COMBINED actual cave corridor/one native hall publication/deep fire ",ok," state=",cave.state," load=",cave._near_loads," sites=",game.level.campfires.size())
 return ok

func verify_shops()->bool:
 # Explicit destination requests use the actual named original portal and
 # current real P1 seat. No player teleport, ray check uses this owner only.
 var region_seen:={}
 for owner in route_gate.building_owners:
  var region:=String(owner.get_parent().name)
  if region_seen.has(region):continue
  var sockets:Dictionary=owner.get_meta("sockets",{})
  if not sockets.get("door") is Vector3:continue
  var at:Vector3=owner.to_global(sockets.door)
  if not route_gate.request_actual_portal(pets[0],owner,"door",at):
   for i in 100:
    await physics_frame
    if owner.resident():break
  if not owner.resident() or owner.fallback_used() or owner.admissions()!=1:return false
  var body:StaticBody3D=owner.body()
  if not is_instance_valid(body) or PhysicsServer3D.body_get_space(body.get_rid())!=owner.get_world_3d().space or PhysicsServer3D.body_get_shape_count(body.get_rid())!=owner._expected_shapes:return false
  var inside:Vector3=owner.to_global(sockets.inside)
  var ray:=PhysicsRayQueryParameters3D.create(inside+Vector3.UP,inside-Vector3.UP,1)
  var hit:Dictionary=owner.get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty() or hit.collider!=body:return false
  region_seen[region]=String(owner.name)
  printerr("COMBINED named actual portal owner native ",region,"/",owner.name," shapes=",owner._expected_shapes," floor ",hit.position)
 return region_seen.size()==3

# QA-only staging at the exact original Bear departure floor after the
# same native seat/provider check; both heroes then physically walk aboard
# and fly the genuine Bear→moving Cloud leg. Never claim mountain-to-dock walk.
func verify_ferry()->bool:
 for slot in [1,2]:root.get_node("Game").add_gold(6,slot)
 var net=game.level.passenger_network
 var boat=net.ferries[0];net.ferries[1].set_physics_process(false)
 boat.set_physics_process(false)
 boat.at_stop=3;boat.flying=-1.;boat.cooldown=1000.;boat.position=boat.dock_saddle(3);boat.rotation=Vector3(0,net.yaws[3],0)
 var origin:Vector3=boat.dock_landing(3);var axis:Vector3=-Basis(Vector3.UP,net.yaws[3]).x
 var rows:Array=[]
 for i in 2:
  var at:Vector3=origin+axis*(.78 if i==0 else -.78)+Vector3.UP*.6
  rows.append(net._stream_destination(3,i+1,at))
 var destination=load("res://scripts/world/physical_destination_scope.gd")
 for frame in 120:
  if destination.check_all(rows,space).allowed:break
  await physics_frame
 if not destination.check_all(rows,space).allowed:printerr("COMBINED actual ferry departure pad failed ",destination.check_all(rows,space));return false
 for i in 2:
  var p:CharacterBody3D=pets[i]
  p.global_position=rows[i].frame.to_global(rows[i].local_root);p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO};respawns[p]=0
 boat.set_physics_process(true)
 for i in 30:await physics_frame
 for i in 2:
  var dest:Vector3=boat.dock_saddle(3)+axis*(.65 if i==0 else -.65)
  if not await walk(pets[i],dest,3000+i):return false
 for rider in pets:
  if not boat.fare_offer_id(rider).is_empty():boat.accept_fare(rider)
 boat.cooldown=.05
 for i in 240:
  if boat.flying>=0.:break
  await physics_frame
 if boat.riders.size()!=2 or not pets.all(func(p):return p.frozen) or net._stream_guard.leases.is_empty():
  printerr("COMBINED actual ferry board failed ",boat.flying," riders ",boat.riders.size()," guard ",net._stream_guard.last);return false
 printerr("COMBINED actual both physically boarded with explicit lease ",net._stream_guard.last)
 for i in 8000:
  if boat.at_stop==0 and boat.flying<0. and not pets[0].has_meta("dolphin_ride") and not pets[1].has_meta("dolphin_ride"):break
  await physics_frame
 for i in 30:await physics_frame
 var target:Vector3=boat.dock_landing(0)
 var ok:bool=boat.at_stop==0 and boat.flying<0. and net._stream_guard.leases.is_empty() and pets.all(func(p):return p.is_on_floor() and p.global_position.distance_to(target)<3.2) and pets[0].global_position.distance_to(pets[1].global_position)>.5
 printerr("COMBINED actual moving Cloud atomic ferry arrival ",ok," target ",target," pets ",pets.map(func(p):return p.global_position)," guard ",net._stream_guard.last)
 return ok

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
  if route_gate.sweep(p+Vector3.UP*.12,p+Vector3.UP*.12,.55,1.7,pets[0] if not pets.is_empty() else null):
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
