extends SceneTree
## Explicit source-only selected native Main review. Creates only disposable
## test adventures in a dedicated QA data namespace. This never writes a
## certificate or activates a compiled package.
const AUTHOR=preload("res://tools/land/bound_slope_inventory.gd")
const REVIEW=preload("res://scripts/world/native_bound_owner_review.gd")
const REGISTRY="user://world_stream_checkpoint_registry.draft.res"
var main:Node3D
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func _check(ok:bool,label:String):
 checks+=1;failures+=int(not ok);print("NATIVE BOUND MAIN ", "PASS " if ok else "FAIL ",label)
func _wait(probe:Callable,seconds:float)->bool:
 var end:=Time.get_ticks_msec()+int(seconds*1000)
 while Time.get_ticks_msec()<end:
  if probe.call():return true
  await process_frame
 return false
func _pad(device:int,button:JoyButton):
 for state in [true,false]:
  var event:=InputEventJoypadButton.new();event.device=device;event.button_index=button;event.pressed=state;root.push_input(event,true)
func _config()->Dictionary:
 var out:Dictionary={"bound_source_qa":true,"bound_inventory":{},"prepared_path":"res://assets/prebaked_cache/terrain_stream/high_prepared.res"}
 for owner in ["lower","high"]:
  var draft:Resource=ResourceLoader.load("user://"+owner+"-actual-authoring.draft.res","",ResourceLoader.CACHE_MODE_IGNORE)
  if draft==null:return {}
  var p:Dictionary=draft.get_meta("plan",{});var pack:Dictionary=AUTHOR.collect(owner)
  if p.is_empty() or pack.is_empty() or pack.actual_native_host_verified!=false:return {}
  var pins:Array=[]
  for bucket in ["continue","transport"]:
   for at in p.required[bucket]:pins.append({"reason":"actual original native "+bucket+" registration","at":at,"requires_here":true,"registration_only":true})
  out[owner+"_plan"]=p
  out[owner+"_active"]={"schema":1,"host_verified":true,"seats":[],"pins":pins,"cameras":[]}
  out.bound_inventory[owner]=pack
 out.building_options={"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}
 var cave_path:String="user://queen_cave_mobile_stream_exact.res" if load("res://scripts/visual/how_fine.gd").lite else "user://queen_cave_stream_exact.res"
 if not ResourceLoader.exists(cave_path):return {}
 out.cave_artifact=ResourceLoader.load(cave_path)
 out.cave_host_verified=out.cave_artifact!=null
 return out if out.cave_host_verified else {}
func _registry(author_only:bool)->Dictionary:
 if not author_only:
  var r:Resource=ResourceLoader.load(REGISTRY,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  return r.get_meta("checkpoint_registry_v1",{}) if r!=null else {}
 var h:Resource=ResourceLoader.load("user://high-actual-authoring.draft.res","",ResourceLoader.CACHE_MODE_IGNORE)
 if h==null:return {}
 var survey:Dictionary=h.get_meta("survey",{})
 var homes:=PackedVector3Array(survey.get("unassigned",{}).get("spawn",[]))
 if homes.size()!=5:return {}
 return {"schema":1,"pads":{},"owners":{},"home_points":homes,"home_owners":["independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome"],"actual_native_host_verified":false}
func _slot_label(profile:String,phase:String)->String:return "Native Owner "+profile+" "+phase
func _finish(ok:bool):
 print("NATIVE BOUND MAIN FINAL ",checks-failures,"/",checks," source only, no native package authority")
 if is_instance_valid(main):main.queue_free();await process_frame
 quit(0 if ok and failures==0 else 1)

func run():
 if OS.has_feature("template") or not OS.is_debug_build() or not "--qa-bound-world-main" in OS.get_cmdline_user_args():quit(2);return
 var opts:Dictionary={}
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--native-review-") and arg.contains("="):var parts=arg.split("=",true,1);opts[parts[0]]=parts[1]
 var phase:String=opts.get("--native-review-phase","");var profile:String=opts.get("--native-review-profile","")
 var commit:String=opts.get("--native-review-commit","")
 if phase not in ["author","fresh","fresh_boot","fresh_transport","continue"] or profile not in ["mobile","full"] or commit.length()!=40 or not commit.is_valid_hex_number(false):quit(2);return
 var author_only:bool=phase=="author";var mobile:bool=profile=="mobile"
 if author_only!=("--qa-native-owner-author-only" in OS.get_cmdline_user_args()) or (not author_only and not REVIEW.requested()):quit(2);return
 var count:int=int(opts.get("--native-review-seats","1" if phase=="continue" else "5"))
 if count<1 or count>5 or (phase=="fresh_transport" and count!=2):quit(2);return
 var settings:=ConfigFile.new();settings.set_value("game","material_quality",1 if mobile else 0);settings.set_value("game","opening_film",false);settings.save("user://settings.cfg")
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile
 load("res://scripts/mats.gd").set_handheld_materials(mobile);load("res://scripts/terrain.gd").set_handheld_materials(mobile)
 var config:=_config();var registry:=_registry(author_only)
 if config.is_empty() or registry.is_empty():_check(false,"exact source terrain/building/cave preconditions");await _finish(false);return
 if not author_only and (registry.get("source_commit")!=commit or registry.get("actual_native_host_verified")!=false):_check(false,"actual current source registry");await _finish(false);return
 main=load("res://scenes/main.tscn").instantiate();main.force_mobile_budget=mobile;main.world_stream_candidate=config
 var mode:String="offline_continue" if phase=="continue" else "offline_fresh"
 # Explicit native source fixture dispatch only; no production cert
 # or native-host-verified record is created by this test.
 main.world_stream_selection={"verified":true,"source_qa_only":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[count],"supported_modes":[mode],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_mode_seats":{mode:[count]}},"registry":registry}
 root.add_child(main);current_scene=main
 if not await _wait(func():return is_instance_valid(main._title_front) and main._title_front.visible and not main._title_loading,150.):_check(false,"actual early title");await _finish(false);return
 _check(main.startup_world_pending() and main.level==null,"title before actual owner worker")
 main._title_front.skip_intro()
 for device in range(1,count+1):_pad(device,JOY_BUTTON_A)
 if phase=="continue":
  main._title_front.load_button.pressed.emit();await process_frame
  var button:Button
  for n in main._title_picker.find_children("*","Button",true,false):
   if n.text==_slot_label(profile,"fresh"):button=n;break
  if button==null:_check(false,"actual prior disposable QA adventure");await _finish(false);return
  button.pressed.emit()
 else:
  main._title_front.play_button.pressed.emit();await process_frame
  var field:LineEdit=main._title_picker.find_child("AdventureName",true,false)
  if field==null:_check(false,"actual fresh title name entry");await _finish(false);return
  field.text=_slot_label(profile,"boot"+str(count) if phase=="fresh_boot" else ("ferry2" if phase=="fresh_transport" else phase));field.text_submitted.emit(field.text)
 if not await _wait(func():return main.is_playing() and main.players.size()==count,600.):_check(false,"actual selected title became playable");await _finish(false);return
 var host:Node=main.world_stream_host
 _check(is_instance_valid(host) and host.admitted and host.verified_package==null and main.world_stream_decision.get("stream",false) and main.world_stream_decision.mode==mode,"actual source selected native host; compiled authority absent")
 if failures:await _finish(false);return
 _check(host.build_profile=={"lite":mobile,"plain":mobile,"handheld":1 if mobile else 0},"exact actual native profile")
 if author_only:
  _check(host.building_owners.size()==21 and host.cave_owners.size()==1 and main.level.campfires.size()==load("res://scripts/checkpoint_bear.gd").registered_ids().size(),"actual complete original native owners before source record capture")
  if failures:await _finish(false);return
  var low:Dictionary=await load("res://tests/bound_lowland_native_author.gd").new().capture(main)
  _check(not low.is_empty() and low.get("regions",{}).size()==2,"actual original complete lowland far/pad author capture")
  if failures:await _finish(false);return
  for id in ["bog","jade"]:
   var evidence:Dictionary=low.regions[id]
   var raw:Resource=ResourceLoader.load(evidence.owner_path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
   var source_data:Variant=raw.get_meta("native_owner_record") if raw!=null else null
   var folder:String=REVIEW.ROOT+id;var output:String=folder+"/owner.res";var output_far:String=folder+"/far.scn"
   if not source_data is Dictionary or FileAccess.get_sha256(evidence.owner_path)!=evidence.owner_sha256 or FileAccess.file_exists(output) or FileAccess.file_exists(output_far) or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:_check(false,"exact new lowland data source "+id);await _finish(false);return
   var canonical:=Resource.new();canonical.set_meta("native_owner_record",source_data)
   if ResourceSaver.save(canonical,output,ResourceSaver.FLAG_COMPRESS)!=OK or DirAccess.copy_absolute(ProjectSettings.globalize_path(evidence.far_path),ProjectSettings.globalize_path(output_far))!=OK or FileAccess.get_sha256(output_far)!=FileAccess.get_sha256(evidence.far_path):_check(false,"exact lowland canonical visual-only data "+id);await _finish(false);return
   _check(true,"data-only lowland owner record "+id)
  var r:Dictionary=load("res://tests/bound_region_native_author_capture.gd").capture(main,commit)
  _check(not r.is_empty() and r.actual_native_host_verified==false,"native named and Bowl exact actual data capture")
  if not r.is_empty():
   var resource:=Resource.new();resource.set_meta("checkpoint_registry_v1",r.registry)
   _check(not FileAccess.file_exists(REGISTRY) and ResourceSaver.save(resource,REGISTRY,ResourceSaver.FLAG_COMPRESS)==OK,"fresh independently observed native registry source draft")
  await _finish(failures==0);return
 _check(await _wait(func():return main.players.all(func(p):return not p.pet.dozing) and not main.in_cutscene and not main.has_node("StumpMorning"),30.),"actual opening wake")
 if failures:await _finish(false);return
 var context:RefCounted=host.review_context
 _check(context!=null and context.review_allowed() and not context.has_method("is_verified_for_stream"),"actual typed source review context only")
 if phase=="continue":
  for i in count:
   var selected:Vector3=main.world_stream_decision.positions[i].at;var pet:CharacterBody3D=main.player(i+1).pet
   _check(await _wait(func():return pet.is_on_floor() and pet.global_position.distance_to(selected)<3.,15.),"actual selected saved native seat grounded")
  if not failures:
   var mode_record:Dictionary=load("res://tests/bound_native_host_draft_capture.gd").write_mode(main,commit,["actual_bound_owner_continue_native_profile"])
   _check(mode_record.get("ok",false),"actual selected source Continue mode observation bytes")
  await _finish(failures==0);return
 # Actual source physical regional admission, not fabricated physics.
 for pair in [["jade",host.cold_jade_qa],["bog",host.cold_bog_qa],["fixed_high",host.cold_fixed_high_qa],["highlake",host.cold_highlake_qa],["mine",host.cold_mine_qa],["named",host.cold_named_checkpoint_qa],["bowl",host.cold_bowl_qa]]:
  _check(is_instance_valid(pair[1]),"actual source owner initially deferred "+pair[0])
 if failures:await _finish(false);return
 if phase in ["fresh_boot","fresh_transport"]:
  # Independent actual title-selected roster; no inferred seat matrix
  # from Fresh5, nor repetition of the full route identity suite.
  for i in count:
   var selected:Vector3=main.world_stream_decision.positions[i].at;var pet:CharacterBody3D=main.player(i+1).pet
   _check(await _wait(func():return pet.is_on_floor() and pet.global_position.distance_to(selected)<3.,15.),"actual selected fresh seat "+str(i+1)+" grounded")
  var labels:Array=["actual_bound_owner_fresh_native_profile","actual_selected_fresh_ground_and_cold_owners"]
  if not failures and phase=="fresh_transport":
   var transport:Dictionary=await load("res://tests/bound_native_review_routes.gd").new().run_transport(main)
   _check(transport.get("ok",false),"actual selected two-rider ferry route")
   if not failures:labels.append_array(transport.routes)
  if not failures:
   var mode_record:Dictionary=load("res://tests/bound_native_host_draft_capture.gd").write_mode(main,commit,labels)
   _check(mode_record.get("ok",false),"actual selected source Fresh mode observation bytes")
  await _finish(failures==0);return
 var points:Array=[]
 for entry in [["jade","jade_valley"],["bog","honey_bog"]]:
  var row:Dictionary=context.bound_region_binding(entry[0]).record.checkpoints[entry[1]];points.append([entry[1],row])
 var fixed:Dictionary=context.bound_region_binding("fixed_high").record.regions
 for owner in fixed:
  var rows:Dictionary=fixed[owner].sites
  var key:String=rows.keys()[0];points.append([key,rows[key]])
 var lake:Dictionary=context.bound_region_binding("highlake").record.sites
 var lake_key:String=lake.keys()[0];points.append([lake_key,lake[lake_key]])
 var mine:Dictionary=context.bound_region_binding("mine").record
 # Last saved checkpoint exercises actual original deep Mine Continue.
 points.append(["jade_mine",mine.original["jade_mine"]])
 points.append(["jade_exchange",mine.gold.sites["jade_exchange"]])
 var g=root.get_node("Game");var pet:CharacterBody3D=main.player(1).pet
 for pair in points:
  var row:Dictionary=pair[1];var at:Vector3=row.pads[0]
  # Native admitted host-authored destination, native owner publication and
  # true original Game checkpoint respawn; no direct physics reposition.
  var ready:bool=await _wait(func():
   for owner in [host.cold_jade_qa,host.cold_bog_qa,host.cold_fixed_high_qa,host.cold_highlake_qa,host.cold_mine_qa]:
    if is_instance_valid(owner) and not owner.direct_ready(at):return false
   return host.sweep(at,at+Vector3.DOWN*1.35,.55,1.7),140.)
  if not ready:_check(false,"native owner route ready "+pair[0]);break
  var fire:Node3D=main.level.find_child(row.fire,true,false)
  if not is_instance_valid(fire) or fire.seat_pads!=row.pads:_check(false,"original exact registered checkpoint "+pair[0]);break
  g.set_checkpoint(fire.checkpoint_position(),1);pet.forced={"move":Vector3.ZERO};pet.respawn()
  _check(await _wait(func():return pet.is_on_floor() and pet.global_position.distance_to(at)<3.,30.),"actual original checkpoint player landing "+pair[0])
  if failures:break
 if not failures:
  var bowl=host.cold_bowl_qa;bowl._request()
  _check(await _wait(func():return bowl.state==bowl.State.READY,100.),"actual original Bowl append physical publication")
  if failures:await _finish(false);return
  var route:Dictionary=await load("res://tests/bound_native_review_routes.gd").new().run(main)
  _check(route.get("ok",false),"actual original selected route, portals, cave, cart and applicable ferry: "+str(route.get("blocker","")))
  if failures:await _finish(false);return
  # Restore the exact actual deep Mine checkpoint before the disposable
  # selected Continue test. Physical Game respawn, not a position write.
  var deep:Dictionary=points[-1][1];var fire:Node3D=main.level.find_child(deep.fire,true,false)
  g.set_checkpoint(fire.checkpoint_position(),1);pet.forced={"move":Vector3.ZERO};pet.respawn()
  _check(await _wait(func():return pet.is_on_floor() and pet.global_position.distance_to(deep.pads[0])<3.,30.),"actual final deep Mine native selected save arrival")
  _check(load("res://scripts/save_game.gd").save(main),"actual disposable selected native save")
  if failures:await _finish(false);return
  var labels:Array=route.routes.duplicate();labels.append("actual_bound_owner_fresh_native_profile")
  var capture=load("res://tests/bound_native_host_draft_capture.gd")
  var mode_record:Dictionary=capture.write_mode(main,commit,labels)
  _check(mode_record.get("ok",false),"actual current source Fresh mode observation bytes")
  var draft:Dictionary=capture.write_fresh_identity(main,commit,labels)
  _check(draft.get("ok",false) and draft.get("actual_native_host_verified")==false,"actual native combined identity FALSE source draft: "+str(draft.get("reason","")))
 await _finish(failures==0)
