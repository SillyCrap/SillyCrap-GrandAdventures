extends "res://tests/world_stream_combined_main_qa.gd"
## Actual selected solo fresh (and separate second-run Continue with the
## saved actual registered pad), true independent companion physical return.
## Requires isolated XDG and the same exact native terrain/owner artifacts.
func settled(p:CharacterBody3D)->bool:
 var exclude:Array[RID]=[]
 for actor in pets:exclude.append(actor.get_rid())
 var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.4,p.global_position-Vector3.UP*1.1,1,exclude)
 var hit:=space.intersect_ray(ray)
 return p.is_on_floor() and absf(p.velocity.y)<.25 and not hit.is_empty() and hit.normal.y>=.65 and absf(p.global_position.y-hit.position.y)<.45
func run()->void:
 seed(42)
 startup_us=Time.get_ticks_usec()
 var continuing:bool="--solo-continue" in OS.get_cmdline_user_args()
 var save=load("res://scripts/save_game.gd")
 var survey:Dictionary=ResourceLoader.load("user://high-actual-authoring.draft.res").get_meta("survey")
 var homes:=PackedVector3Array(survey.unassigned.spawn.slice(0,5))
 var registry:Dictionary={"schema":1,"pads":{},"owners":{},"home_points":homes,"home_owners":["independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome","independent:StumpHome"]}
 if continuing:
  var draft=ResourceLoader.load("user://world_stream_checkpoint_registry.draft.res")
  if draft==null:printerr("SOLO previous actual native registry missing");await finish(2);return
  registry=draft.get_meta("checkpoint_registry_v1")
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 game.world_stream_candidate=config()
 game.world_stream_selection={"verified":true,"certificate":{"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[1],"supported_modes":["offline_fresh","offline_continue"],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_mode_seats":{"offline_fresh":[1],"offline_continue":[1]}},"registry":registry}
 game.world_stream_candidate.building_options={"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}
 game.world_stream_candidate.cave_artifact=ResourceLoader.load("user://queen_cave_mobile_stream_exact.res" if preload("res://scripts/visual/how_fine.gd").lite else "user://queen_cave_stream_exact.res");game.world_stream_candidate.cave_host_verified=true
 root.add_child(game);current_scene=game
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("SOLO title unavailable");await finish(2);return
 game._title_front.skip_intro();pad(1,JOY_BUTTON_A)
 if game._title_devices.size()!=1:printerr("SOLO exact one early title device missing");await finish(2);return
 var old_sha:=""
 if continuing:
  var slots:Array=save.list_slots()
  var exists:Array=slots.filter(func(row):return row.name=="World Stream Solo Native QA" and row.has_save)
  if exists.size()!=1:printerr("SOLO exact saved prior adventure missing");await finish(2);return
  var id:String=exists[0].id
  old_sha=FileAccess.get_sha256("user://adventures/"+id+".json")
  game._title_front.load_button.pressed.emit();await process_frame
  var button:Button
  for node in game._title_picker.find_children("*","Button",true,false):
   if node.text=="World Stream Solo Native QA":button=node;break
  if not is_instance_valid(button):printerr("SOLO actual saved row unavailable");await finish(2);return
  button.pressed.emit()
  if FileAccess.get_sha256("user://adventures/"+id+".json")!=old_sha:printerr("SOLO selected read-only save changed before dispatch");await finish(2);return
 else:
  game._title_front.play_button.pressed.emit();await process_frame
  var entry:LineEdit=game._title_picker.find_child("AdventureName",true,false)
  if not is_instance_valid(entry):printerr("SOLO actual fresh picker missing");await finish(2);return
  entry.text="World Stream Solo Native QA";entry.text_submitted.emit(entry.text)
 if not game._startup_gate.has_request("adventure") or not game.players.is_empty():printerr("SOLO exact queued request not held");await finish(2);return
 if not await wait_for(func():return game.is_playing() and game.players.size()==1,600.):printerr("SOLO actual selected start timeout ",game.world_stream_decision);await finish(2);return
 route_gate=game.world_stream_host
 var decision:Dictionary=game.world_stream_decision
 if not is_instance_valid(route_gate) or not decision.stream or game._startup_gate.worker_count!=1 or decision.seats!=[1] or decision.companion.is_empty():
  printerr("SOLO actual independent selected authority absent ",decision);await finish(2);return
 if continuing and (decision.mode!="offline_continue" or decision.save_sha256!=old_sha):
  printerr("SOLO actual selected save identity mismatch");await finish(2);return
 var p=game.player(1).pet
 var companion=game.larry if p==game.stiffles else game.stiffles
 pets=[p,companion]
 space=root.world_3d.direct_space_state
 if not p.controlled or companion.controlled or companion.roster_dormant or game._owned(companion):
  printerr("SOLO actual true companion ownership mismatch");await finish(2);return
 if not continuing and (not game.level.home.indoors(p.global_position) or not game.level.home.indoors(companion.global_position)):
  printerr("SOLO original actual home bunks missing");await finish(2);return
 printerr("SOLO selected actual ",decision.mode," human ",p.global_position," companion ",companion.global_position," expected ",decision.companion," no second seat")
 for i in 720:
  if not p.dozing and not companion.dozing and not game.in_cutscene and not game.has_node("StumpMorning"):break
  await physics_frame
 if p.dozing or companion.dozing:printerr("SOLO wake incomplete");await finish(2);return
 var g=root.get_node("Game")
 if continuing:
  for i in 180:
   if p.is_on_floor() and companion.is_on_floor():break
   await physics_frame
  if not p.is_on_floor() or not companion.is_on_floor() or p.global_position.distance_to(decision.positions[0].at)>3. or companion.global_position.distance_to(decision.companion.at)>3.:
   printerr("SOLO exact loaded arrival failed ",pets.map(func(q):return q.global_position));await finish(3);return
  printerr("SOLO actual original selected Continue two independent physical roots grounded")
 else:
  var fire=game.level.find_child("WestPassTurnoutFire",true,false)
  if not is_instance_valid(fire):printerr("SOLO actual checkpoint missing");await finish(3);return
  g.set_checkpoint(fire.checkpoint_position(),1)
 var old_secondary:Dictionary=g.secondary_checkpoints_to_save().duplicate(true)
 for q in pets:respawns[q]=0;q.respawned.connect(func():respawns[q]+=1);q.forced={"move":Vector3.ZERO}
 p.respawn();companion.respawn()
 for i in 240:
  if i>=40 and pets.all(func(q):return settled(q) and respawns[q]==1):break
  await physics_frame
 if not pets.all(func(q):return settled(q) and respawns[q]==1) or game.players.size()!=1 or g.secondary_checkpoints_to_save()!=old_secondary or companion.controlled:
  printerr("SOLO genuine companion physical respawn failed ",pets.map(func(q):return q.global_position)," respawns ",respawns," secondary ",g.secondary_checkpoints_to_save());await finish(3);return
 printerr("SOLO actual primary/independent AI companion respawn grounded ",pets.map(func(q):return q.global_position)," same secondary inventories/checkpoints")
 if continuing:
  var success:=false;var invalid_tested:=false
  var points:Array[Vector3]=[]
  var trail:Array=game.level.valley.public_trail()
  for i in trail.size()-1:
   var a:Vector3=trail[i];var b:Vector3=trail[i+1]
   var n:=maxi(1,ceili(Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))/2.))
   for j in n:
    var q:=a.lerp(b,float(j)/n);points.append(Vector3(q.x,q.z,q.y))
  var nearest:=0;var best:=INF
  for i in points.size():
   var d:float=p.global_position.distance_to(points[i])
   if d<best:best=d;nearest=i
  for attempt in 9:
   if attempt>0:
    var index:int=mini(points.size()-1,nearest+attempt-1)
    var dest:=floor_at(points[index])
    if not dest.is_finite():continue
    respawns[p]=0
    if not await walk(p,dest,index):break
    for frame in 40:await physics_frame
    if not settled(p):continue
   for dir in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3(1,0,1).normalized(),Vector3(-1,0,1).normalized(),Vector3(1,0,-1).normalized(),Vector3(-1,0,-1).normalized()]:
    p.facing=dir
    var target:Vector3=p.global_position-dir*2.+Vector3.UP*.4
    var native:Vector3=companion._clear_recovery_spot(target)
    var prior:Vector3=companion.global_position
    var catches:int=companion.catch_ups
    if not native.is_finite() and not invalid_tested:
     companion._catch_up()
     if companion.global_position!=prior or companion.catch_ups!=catches:printerr("SOLO unsafe fog recovery moved companion");await finish(3);return
     invalid_tested=true
    elif native.is_finite() and native.distance_to(prior)>.4 and not success:
     companion._catch_up()
     success=companion.catch_ups==catches+1 and companion.global_position.distance_to(native)<.001
     if not success:printerr("SOLO valid fog recovery mismatch");await finish(3);return
   if success:break
  if not success:printerr("SOLO original actual native fog recovery candidate unavailable");await finish(3);return
  printerr("SOLO actual fog catch-up uses native ready destination; unsafe native candidate held=",invalid_tested," final ",companion.global_position)
 var key:=Vector3i((g.checkpoint*10.).round())
 var capture=load("res://tests/world_stream_checkpoint_capture.gd")
 var source_commit:="54d6821e49ed36e7588fb8b91f89a1409195382e"
 for arg:String in OS.get_cmdline_user_args():
  if arg.begins_with("--qa-source-commit="):source_commit=arg.trim_prefix("--qa-source-commit=")
 var draft:Dictionary=capture.write_draft(game,source_commit)
 if draft.is_empty() or not save.save(game):printerr("SOLO actual saved adventure/registry capture failed");await finish(4);return
 var actual=ResourceLoader.load("user://world_stream_checkpoint_registry.draft.res","",ResourceLoader.CACHE_MODE_IGNORE).get_meta("checkpoint_registry_v1")
 if not actual.pads.has(key) or not actual.companion_returns.has(key):
  printerr("SOLO original mode not certified for next Continue, registry owner unavailable ",key);await finish(4);return
 printerr("SOLO SUCCESS actual ",decision.mode," checkpoint ",key," companion original Continue ",actual.companion_returns[key]," native host diagnostics ",route_gate.diagnostic())
 await finish(0)
