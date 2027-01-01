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

var frame_samples:Array[float]=[]
var _last_frame:=0
var _last_pipelines:=PackedInt32Array()
func _sample_frame()->void:
 var now:=Time.get_ticks_usec()
 var pipelines:=PackedInt32Array([int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)),int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))])
 if _last_frame>0:
  var interval:float=(now-_last_frame)/1000.
  frame_samples.append(interval)
  if interval>=200. and _last_pipelines.size()==4:
   var delta:=PackedInt32Array()
   for j in 4:delta.append(pipelines[j]-_last_pipelines[j])
   print("NATIVE PIPELINE HITCH interval_ms=",interval," mesh/surface/draw/specialization delta=",delta," total=",pipelines," at=",main.player(1).pet.global_position)
 _last_pipelines=pipelines
 _last_frame=now
func _walk_hidden_track(p:CharacterBody3D)->bool:
 var wood=load("res://scripts/world/stump_wood.gd")
 var door:Vector3=main.level.home.doorway()
 var way:Array=[Vector2(door.x,door.z),Vector2(-278,-16)]
 way.append_array(wood.TRACK)
 way.append_array([Vector2(-193.5,-38.5),Vector2(-195.4,-45),Vector2(-195.2,-53),Vector2(-191.5,-61.5)])
 var next:=0;var stuck:=0;var best:=INF;var low:=INF
 var jade_cold_on_enclosed_track:=true
 var far_ready_before_crack:=true;var saw_visibility_gate:=false
 var start:=Time.get_ticks_msec();var jumps:=0
 _last_frame=0;frame_samples.clear();process_frame.connect(_sample_frame)
 print("HOME BOG WALK START ",p.global_position," authored stops=",way.size())
 for i in 60*90:
  if next>=way.size():break
  var here:=Vector2(p.global_position.x,p.global_position.z)
  if here.x<=wood.TRACK[-1].x and wood._to_line(here,wood.TRACK).x<=5.0 and p.global_position.y<=wood.FLOOR+5.0:
   var jade=main.world_stream_host.cold_jade_qa
   jade_cold_on_enclosed_track=jade_cold_on_enclosed_track and is_instance_valid(jade) and jade.state==jade.State.COLD
   if "--qa-native-far-prefetch" in OS.get_cmdline_user_args() and wood._to_line(here,wood.TRACK).y>=float(wood.CRACK-1)/(wood.TRACK.size()-1):
    saw_visibility_gate=true
    for owner in [main.world_stream_host.cold_bog_qa,jade]:
     if owner.state==owner.State.READY:continue
     var shell:Node3D=owner.far_visuals
     far_ready_before_crack=far_ready_before_crack and is_instance_valid(shell) and shell.get_meta("physical_authority",true)==false and shell.find_children("*","CollisionObject3D",true,false).is_empty()
  var to:Vector2=way[next]
  var d:=here.distance_to(to);low=minf(low,p.global_position.y)
  if d<1.6:
   print("HOME BOG WALK POINT ",next," at=",p.global_position," elapsed_ms=",Time.get_ticks_msec()-start)
   next+=1;best=INF;stuck=0;continue
  if d<best-.05:best=d;stuck=0
  else:stuck+=1
  var go:Vector2=(to-here).normalized()
  var turn:=stuck%120
  if turn>50:go=go.rotated((2.0 if (stuck/120)%2==0 else -2.0)*(1.0 if turn<85 else .4))
  if turn==45 or turn==90:
   print("ROUTE JUMP at=",p.global_position," goal=",to," stuck=",stuck)
   if p.global_position.x>=-254. and p.global_position.x<=-245. and p.global_position.z>=-27. and p.global_position.z<=-16.:jumps+=1
  p.forced={"move":Vector3(go.x,0,go.y),"jump":turn==45 or turn==90}
  await physics_frame
  if p.death_active or p.fainted or stuck>480:
   print("HOME BOG WALK STOP stuck=",stuck," at=",p.global_position," stop=",to," death=",p.death_active)
   break
 p.forced={"move":Vector3.ZERO}; process_frame.disconnect(_sample_frame)
 frame_samples.sort();var n:=frame_samples.size()
 if n>0:print("HOME BOG WALK METRICS frames=",n," p50_ms=",frame_samples[n/2]," p95_ms=",frame_samples[mini(n-1,int(n*.95))]," p99_ms=",frame_samples[mini(n-1,int(n*.99))]," max_ms=",frame_samples[-1]," over_50=",frame_samples.filter(func(x):return x>50.).size()," over_100=",frame_samples.filter(func(x):return x>100.).size()," over_1000=",frame_samples.filter(func(x):return x>1000.).size())
 print("HOME BOG WALK END stops=",next,"/",way.size()," at=",p.global_position," minimum_y=",low)
 _check(jumps==0,"original Stump bridge crossing needs no jumps")
 _check(jade_cold_on_enclosed_track,"enclosed original StumpWood track does not activate unrelated Jade")
 if "--qa-native-far-prefetch" in OS.get_cmdline_user_args():_check(saw_visibility_gate and far_ready_before_crack,"authentic visual-only shells or exact physical owners ready before first crack bend")
 return next>=way.size() and low>-36.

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
 # Real selected title P1 and original authored hidden track, with normal
 # player motion, not checkpoint teleport or manually triggered owner loads.
 var pet:CharacterBody3D=main.player(1).pet
 _check(is_instance_valid(host.cold_bog_qa) and host.cold_bog_qa.state==host.cold_bog_qa.State.COLD,"Bog is cold before actual walking")
 _check(await _walk_hidden_track(pet),"original hut-to-Bog player motion")
 _check(host.cold_bog_qa.state==host.cold_bog_qa.State.READY,"Bog naturally mounted during walking")
 _check(host.cold_bog_qa.valley.bog.land.has_meta("region_cache_geometry"),"actual Bog land uses verified bulk native geometry")
 _check(host.cold_bog_qa.valley.bog.land.has_meta("region_cache_scatter"),"actual Bog land uses verified bulk native scatter")
 _check(is_instance_valid(host.cold_mine_qa) and host.cold_mine_qa.state==host.cold_mine_qa.State.COLD,"walking to Bog never constructs mine rails")
 var banks=preload("res://scripts/world/bog_banks.gd")
 var bank_root=host.cold_bog_qa.valley.bog.get_node("Banks")
 for id in banks.native_ids():
  var piece=bank_root.get_node_or_null(id)
  _check(is_instance_valid(piece) and piece.get_meta("qa_native_bog_bank",false),"actual original static bank native scene "+id)
 for n in host.cold_bog_qa.valley.bog.made.roots:
  _check(is_instance_valid(n) and n.get_meta("qa_native_bog_root",false),"actual original bank root is native scene")
 if "--qa-native-jade-soft-prefetch" in OS.get_cmdline_user_args():
  var jade=host.cold_jade_qa
  _check(jade.state==jade.State.COLD,"walking around Bog does not attach or activate Jade")
  _check(jade._pilot_prefetch_attempted and jade._pilot_wall_requested and jade._pilot_houses_requested,"next region is fetched without scene attachment")
  _check(ResourceLoader.load_threaded_get_status(jade._pilot_wall_path)==ResourceLoader.THREAD_LOAD_LOADED and ResourceLoader.load_threaded_get_status(jade._pilot_houses_path)==ResourceLoader.THREAD_LOAD_LOADED,"both native Jade resources ready in background while still in Bog")
 if "--qa-native-bog-expanded-huts" in OS.get_cmdline_user_args():
  var bog=host.cold_bog_qa.valley.bog
  var town=preload("res://scripts/world/bog_town.gd")
  for h in town.HUTS:
   var node:Node3D=bog.made.get(h[0])
   _check(is_instance_valid(node) and node.has_meta("qa_native_bog_scene"),"actual native frog hut "+h[0])
   if not is_instance_valid(node):continue
   var nostrils:=0
   for plume in node.find_children("*","Node3D",true,false):
    if plume.get_script()==preload("res://scripts/props/smoke_plume.gd") and plume.kind=="nostril" and is_instance_valid(plume._eye) and is_instance_valid(plume._draw):nostrils+=1
   _check(nostrils==2,"original live nostril emitters "+h[0])
 var bog_live=host.cold_bog_qa.valley.bog
 for id in ["WillowBankHutRocker","LonelyHutRocker"]:
  var chair=bog_live.made.get(id)
  _check(is_instance_valid(chair) and chair.has_meta("native_rocking_visual") and is_instance_valid(chair._chair),"original live native chair "+id)
  if is_instance_valid(chair):
   var bodies=chair.find_children("*","StaticBody3D",true,false)
   _check(bodies.size()==1 and bodies[0].get_child_count()==2 and chair.seat().is_finite(),"original chair seat and fixed supports "+id)
 var station=main.level.get_node_or_null("TwoSpoonsIceCream")
 _check(is_instance_valid(station) and station.has_node("SuppliedHoneyGasStation") and station.has_node("PatrolWagon"),"original station and wagon mounted")
 _check(host.cold_bog_qa._station_prefetch_count>=3 and host.cold_bog_qa._station_pending.is_empty(),"station assets acquired before original mount without unresolved request")
 if is_instance_valid(station):
  var wanted=station.find_children("OriginalHanddrawnArtCrumpledPaper","MeshInstance3D",true,false)
  var exact:bool=wanted.size()==2
  for paper in wanted:
   var art:Texture2D=paper.material_override.albedo_texture
   exact=exact and art is CompressedTexture2D and art.resource_path==preload("res://scripts/thief_cat_wanted_notice.gd").SOURCE and art.get_width()==1728 and art.get_height()==2304 and art.get_image().has_mipmaps()
  _check(exact,"both original wanted signs reuse the exact full-resolution native mipmapped art")
 await _finish(failures==0)
