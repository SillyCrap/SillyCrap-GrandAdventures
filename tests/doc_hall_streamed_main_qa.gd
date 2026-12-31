extends SceneTree
## Actual source-selected staged Main with native Lower/High authored drafts
## and post-cut prepared geometry. No exported profile certificate created.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const POLICY=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const SEATS=preload("res://scripts/world/lan_stream_seats.gd")
const OWNER=preload("res://scripts/dungeons/dungeon_surface_owner.gd")
var main
var host
var p1
var p2
var passed:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failures+=int(not ok);print("HALL STREAM PASS " if ok else "HALL STREAM FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func wait_for(pred:Callable,seconds:float)->bool:
 var until:=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<until:
  if pred.call():return true
  await physics_frame
 return pred.call()
func tap(slot:int)->void:
 main.player(slot).pet.forced={}
 var a:="p%d_interact"%slot
 Input.action_press(a);await physics_frame;await physics_frame;Input.action_release(a)
 await frames(6)
func walk(p,points:Array,tol:=.30)->bool:
 for dst:Vector3 in points:
  var best:=INF;var stale:=0
  for f in 1200:
   await physics_frame
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor():p.forced={"move":Vector3.ZERO};break
   p.forced={"move":move.normalized()*clampf(move.length()*.65,.22,1.)}
   if move.length()<best-.015:best=move.length();stale=0
   else:stale+=1
   if stale>300 or f==1199:
    print("HALL STREAM BLOCK ",p.char_name," goal ",dst," actual ",p.global_position," floor ",p.is_on_floor()," host ",host.diagnostic())
    return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func actual_source_floor(point:Vector3)->Dictionary:
 var ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.5,point-Vector3.UP*1.5,1)
 var hit:Dictionary=main.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():return {}
 for rt in host.runtimes:
  if rt.is_ancestor_of(hit.collider) and rt.owns_ready_floor(hit.collider,hit.position):return hit
 return {}
func physical_test_road_start(p,point:Vector3)->bool:
 # Explicit test-only start at exact previously surveyed ordinary public
 # road point; source physical provider must actually publish before moving
 # the real actor. Entire 48m off-road route then uses native Pet movement.
 if not await wait_for(func():return host.sweep(point,point-Vector3.UP*.5,.8,2.2,p) and not actual_source_floor(point).is_empty(),90.):return false
 var source:=actual_source_floor(point)
 if source.position.distance_to(point)>.30:return false
 p.global_position=source.position+Vector3.UP*.1;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 await frames(12)
 return p.is_on_floor()
func finish()->void:
 print("HALL STREAM ACTUAL MAIN ",passed,"/",passed+failures)
 if is_instance_valid(main):main.queue_free();await process_frame
 quit(0 if failures==0 else 1)
func run()->void:
 seed(42)
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=true
 var config_data:=config()
 check(not config_data.is_empty(),"exact real false survey/prepared source artifacts loaded")
 if config_data.is_empty():finish();return
 main.world_stream_candidate=config_data
 var survey:Dictionary=ResourceLoader.load("user://high-actual-authoring.draft.res").get_meta("survey")
 var homes:=PackedVector3Array(survey.unassigned.spawn.slice(0,5))
 # Original actual combined source-selected fixture admission, NOT an
 # externally signed/packaged certificate. No invented provider.
 main.world_stream_selection={"verified":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[2],"supported_modes":["offline_fresh"],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_mode_seats":{"offline_fresh":[2]}},"registry":{"schema":1,"pads":{},"owners":{},"home_points":homes,"home_owners":["independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome"]}}
 root.add_child(main);current_scene=main
 if not await wait_for(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,120.):
  check(false,"actual staged title shell");finish();return
 check(main.startup_world_pending() and main.level==null and main.players.is_empty(),"actual title precedes native worker")
 main._title_front.skip_intro()
 for device in [1,2]:pad(device,JOY_BUTTON_A)
 check(main._title_devices.size()==2,"actual two local device seats")
 main._title_front.play_button.pressed.emit()
 await process_frame
 var entry:LineEdit=main._title_picker.find_child("AdventureName",true,false)
 if not is_instance_valid(entry):check(false,"actual fresh adventure selection");finish();return
 entry.text="Hall Stream Native QA";entry.text_submitted.emit(entry.text)
 check(main._startup_gate.has_request("adventure") and main.players.is_empty(),"selected request waits on one actual startup build")
 if not await wait_for(func():return main.is_playing() and main.players.size()==2,600.):
  check(false,"actual streamed Main admission "+str(main.world_stream_decision));finish();return
 host=main.world_stream_host
 check(is_instance_valid(host) and host.admitted and host.runtimes.size()==2,"actual original Lower/High stream providers")
 if not is_instance_valid(host):finish();return
 check(main.world_stream_decision.get("stream",false) and main.world_stream_decision.seats==[1,2] and host.selected_dispatch_ready(),"exact selected two-seat native source authority")
 check(OWNER.deployment_allowed(main) and not is_instance_valid(host.verified_package),"source opt-in Hall only, no signed profile invented")
 check(main._startup_gate.worker_count==1 and main.level.campfires.size()==load("res://scripts/checkpoint_bear.gd").registered_ids().size(),"one world and original ordinary checkpoint count")
 p1=main.player(1).pet;p2=main.player(2).pet
 check(main.level.home.indoors(p1.global_position) and main.level.home.indoors(p2.global_position),"actual original StumpHome bunks")
 if not await wait_for(func():return not p1.dozing and not p2.dozing and not main.in_cutscene and not main.has_node("StumpMorning"),120.):
  check(false,"actual wake/title transition");finish();return
 var game=root.get_node("Game")
 var near_fire=main.level.find_child("WindBellFortressFire",true,false)
 var far_fire=main.level.find_child("LanternPassFire",true,false)
 check(is_instance_valid(near_fire) and is_instance_valid(far_fire),"actual named registered ordinary kettles")
 if not is_instance_valid(near_fire) or not is_instance_valid(far_fire):finish();return
 game.set_checkpoint(near_fire.checkpoint_position(),1);game.set_checkpoint(far_fire.checkpoint_position(),2)
 p1.respawn();p2.respawn()
 var cp:Vector3=game.checkpoint_for(1);var cp2:Vector3=game.checkpoint_for(2)
 check(await wait_for(func():return p1.is_on_floor() and p2.is_on_floor() and p1.global_position.distance_to(cp)<18. and p2.global_position.distance_to(cp2)<18.,90.),"real ordinary checkpoint native recovery via selected host")
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/hall-site-lantern-pass-route.json"))
 var route:Array=[]
 for strp:String in data.route:
  var tmp:=strp.trim_prefix("(").trim_suffix(")").split(",")
  route.append(Vector3(float(tmp[0]),float(tmp[1]),float(tmp[2])))
 for slot in [1,2]:
  var actor=p1 if slot==1 else p2
  check(await physical_test_road_start(actor,route[0]),"P%d exact original source world public-road point physically resident"%slot)
  if not actor.is_on_floor():finish();return
  var mounted:bool=await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("hall_of_mirrors"),90.)
  check(mounted,"P%d Hall mounts only after actual source floor/collision ready"%slot)
  if not mounted:finish();return
  var site:Dictionary=main.dungeon_campaign.sites.hall_of_mirrors
  var gate:Node3D=site.surface.get_node("Threshold")
  var pad_node:Node3D=site.surface.get_node("ReturnPad")
  var room:Node3D=site.room
  var points=route.duplicate();points.append_array([pad_node.global_position,gate.to_global(Vector3(0,0,2.1)),gate.to_global(Vector3(0,0,1.3))])
  check(await walk(actor,points),"P%d continuous 48m actual streamed native road-to-hidden-gate route"%slot)
  check(POLICY.in_front(gate,actor,site.row.aperture),"P%d grounded native actual aperture"%slot)
  var mask:int=main.player(slot).cam.cam.cull_mask
  await tap(slot)
  check(main.dungeon_has_visit(slot),"P%d actual mapped B enters real room"%slot)
  if not main.dungeon_has_visit(slot):finish();return
  var committed:Vector3=main.dungeon_surface_interest(slot)
  var interest:Dictionary=SEATS.collect(main)
  check(committed.is_equal_approx(pad_node.global_position) and interest.points.has(committed) and not interest.points.has(actor.global_position),"P%d exact committed surface interest, never chamber pose"%slot)
  check(not interest.cameras.has(main.player(slot).cam.cam.global_position),"P%d interior viewport not used for mountain streaming"%slot)
  check(main.player(slot).cam.cam.environment!=null and actor.has_meta("dungeon_visual_lease"),"P%d actual dark room lease"%slot)
  check(host.sweep(committed,committed-Vector3.UP*.7,.75,2.2,actor),"P%d actual committed surface native sweep remains ready"%slot)
  check(await walk(actor,[room.to_global(Vector3(0,0,1.3))]),"P%d actual interior exit approach"%slot)
  if slot==1:
   await tap(slot)
   check(not main.dungeon_has_visit(slot) and actor.global_position.distance_to(pad_node.global_position+Vector3.UP*.065)<.5,"P1 actual B returns exact original pad")
   check(main.player(slot).cam.cam.cull_mask==mask and not actor.has_meta("dungeon_visual_lease"),"P1 native view/actor isolation restored")
   if main.dungeon_has_visit(slot):finish();return
   # Native standard old-kettle return to clear pad for P2, not a new save.
   actor.respawn()
   check(await wait_for(func():return actor.is_on_floor() and actor.global_position.distance_to(cp)<18.,90.),"P1 original ordinary kettle still physically reachable")
  else:
   var block:=StaticBody3D.new();block.collision_layer=1;main.add_child(block)
   var shape:=BoxShape3D.new();shape.size=Vector3(1.7,2.7,1.7)
   var col:=CollisionShape3D.new();col.shape=shape;block.add_child(col);block.global_position=pad_node.global_position+Vector3.UP*1.35
   await frames(4);await tap(slot)
   check(await wait_for(func():return not main.dungeon_has_visit(slot),120.),"P2 actual blocked return safely recovers via previous native kettle")
   check(actor.global_position.distance_to(cp2)<18. and main.player(slot).cam.cam.cull_mask==mask and not actor.has_meta("dungeon_visual_lease"),"P2 restored native view and ordinary kettle")
   block.queue_free()
  check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"both ordinary checkpoint values unchanged in dungeon")
 check(not main.dungeon_campaign.has_visitors(),"no orphaned native chamber visit")
 print("HALL STREAM PHYSICAL PROVIDER DIAGNOSTIC ",host.diagnostic())
 finish()
func config()->Dictionary:
 var low=ResourceLoader.load("user://lower-actual-authoring.draft.res")
 var high=ResourceLoader.load("user://high-actual-authoring.draft.res")
 var ppath:="user://high-prepared-audit.prepared-draft.res"
 var prepared=ResourceLoader.load(ppath)
 if not is_instance_valid(low) or not is_instance_valid(high) or not is_instance_valid(prepared):return {}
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
