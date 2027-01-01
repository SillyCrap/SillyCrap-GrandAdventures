extends Node
## Source-only independent actual fixed high owners. Native raw source
## ResourceLoader request is made only for selected seat/camera approach;
## exact original owner, collision and all original site aliases must be
## published before moving a player into a cold physical footprint.
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const SOURCE=preload("res://scripts/world/bound_fixed_land_qa.gd")
const SHAPES=preload("res://scripts/world/highlake_native_shape_qa.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const BUDGET=preload("res://scripts/world_budget.gd")
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const LEAD=235.
const ADMIT_GUARD=1.0
const NEAR=6.0
const VERTICAL_LEAD=48.0
enum State {COLD,REQUESTED,LOADING,MOUNTING,READY,FAILED}
var world:Node3D
var high:Node3D
var host:Node
var records:Dictionary={}
var queue:Array[String]=[]
var active:=""
var _poll:=0.
var _city_assembly
var _far_queue:Array[String]=[]
var _far_active:=""
var _far_paths:PackedStringArray=[]
var _far_started:=0
var _far_waiting:=false
var _permit:RefCounted
var _review:RefCounted
func _context()->RefCounted:return _permit if _permit!=null else _review
func _bound_choice_ok(choice:Dictionary)->bool:
 return SOURCE.review_choice_ok(choice,_review) if _review!=null else SOURCE.certified_choice_ok(choice,_permit)
func configure(level:Node3D,node:Node3D,choices:Dictionary,permit:RefCounted=null,review:RefCounted=null)->bool:
 if permit!=null and review!=null:return false
 if permit!=null:
  if not SOURCE._permit_ok(permit) or choices.is_empty():return false
  _permit=permit
 elif review!=null:
  if not SOURCE.review_ok(review) or choices.is_empty():return false
  _review=review
 elif not SOURCE.allowed():return false
 world=level;high=node
 var owners={"saddle":"Saddle","monk":"MonkForest","city":"Three Lantern City"}
 for id in choices:
  if not owners.has(id) or not choices[id] is Dictionary:return false
  var owner:Node3D=high.get_node_or_null(owners[id])
  if not is_instance_valid(owner) or not is_instance_valid(owner.land):return false
  if owner.land.get_meta("source_qa_cold_fixed_land","")!=id:
   # An existing original constructor may reject a stale visual archive
   # and construct the entire region instead. Never manage that fallback.
   if _context()!=null and not owner.is_resident():return false
   continue
  if _context()!=null and not _bound_choice_ok(choices[id]):return false
  var script=load(SOURCE.RECORDS[id][0]);var g=script._land.g
  var min_y:=INF;var max_y:=-INF
  for y in g.h:min_y=minf(min_y,y);max_y=maxf(max_y,y)
  var box:=AABB(Vector3(script.BOX.position.x,min_y-20.,script.BOX.position.y),Vector3(script.BOX.size.x,max_y-min_y+60.,script.BOX.size.y))
  records[id]={"owner":owner,"original":choices[id].rows,"box":box,"state":State.COLD,"start":0,"memory":0,"max_stage":0,"far_record":choices[id],"far_ready":not owner.land.get_meta("source_qa_far_deferred",false),"far_requested":false}
  owner.set_meta("source_qa_fixed_managed",true)
  if not records[id].far_ready:_far_waiting=true
 return not records.is_empty()
# Independent fixed owner assembly can construct original visual-only
# children in a different order. Compare every exact native physical row
# as a multiset, with authored node name, shape, filters and transform;
# the original named checkpoint paths/floors are separately hard-gated.
static func capture_certified_shapes(node:Node3D)->Dictionary:
 if not is_instance_valid(node):return {}
 var rows:Array=[]
 if not SHAPES._walk(node,Transform3D.IDENTITY,[],false,rows) or rows.is_empty():return {}
 var stable:Array=[]
 for row in rows:
  var physical:Array=row.duplicate(true);physical.pop_front()
  stable.append(SHAPES._digest(physical))
 stable.sort()
 return {"count":stable.size(),"sha":SHAPES._digest(stable)}
func set_host(h:Node):host=h
func cold_ids()->Array:
 var out:=[]
 for id in records:
  if records[id].state!=State.READY:out.append_array(records[id].original.keys())
 return out
func request(id:String,reason:="unspecified"):
 if not records.has(id) or records[id].state!=State.COLD:return
 print("FIXED NATIVE REQUEST ",id," reason=",reason," box=",records[id].box)
 records[id].state=State.REQUESTED;queue.append(id)
func _controlled(actor:CharacterBody3D)->bool:
 if not is_instance_valid(actor) or not is_instance_valid(host) or not host._actor_verified(actor):return false
 var main=host.get_parent()
 return host._seat_for_actor(actor)>0 or actor in [main.stiffles,main.larry]
func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 var ready:=far_motion_ready(actor,box.get_center())
 for id in records:
  var r:Dictionary=records[id]
  if r.state==State.READY or not r.box.grow(ADMIT_GUARD).intersects(box):continue
  if TARGET.request_for_shape(host,actor,r.box,LEAD):request(id,"sweep actor=%s at=%s sweep=%s"%[actor.name,actor.global_position,box])
  ready=false
 return ready
func direct_ready(at:Vector3)->bool:
 var ready:=true
 if _far_waiting and not HOME.inside(at,true):_request_all_far();ready=_far_all_ready()
 for id in records:
  var r:Dictionary=records[id]
  if r.state!=State.READY and r.box.grow(ADMIT_GUARD).has_point(at):request(id,"direct target %s"%at);ready=false
 return ready
func _process(dt:float)->void:
 if _city_assembly!=null:_city_assembly.poll()
 _pump_far()
 if not is_instance_valid(host) or not host.admitted:return
 var main=host.get_parent()
 if not is_instance_valid(main) or not main.is_playing():return
 _poll-=dt
 if _poll<=0.:
  _poll=.15
  if _far_waiting:
   for seat in main.players:
    if not is_instance_valid(seat.pet) or not _controlled(seat.pet):continue
    # Real movement gives standard background requests lead before the
    # original screened woodland crack. An already exterior camera or
    # body also needs its exact skyline. A resting opening bunk does not.
    if TARGET.intent_velocity(seat.pet).length()>.15 or not HOME.inside(seat.pet.global_position,true) or (is_instance_valid(seat.cam) and is_instance_valid(seat.cam.cam) and not HOME.inside(seat.cam.cam.global_position,true)):
     _request_all_far();break
  for id in records:
   if records[id].state!=State.COLD:continue
   var box:AABB=records[id].box
   var land_source=load(SOURCE.RECORDS[id][0]);var rect:Rect2=land_source.BOX
   for seat in main.players:
    if is_instance_valid(seat.pet) and _controlled(seat.pet) and _approach(rect,box,seat.pet.global_position,TARGET.intent_velocity(seat.pet),land_source.ground_y):request(id,"body seat=%s at=%s intent=%s"%[host._seat_for_actor(seat.pet),seat.pet.global_position,TARGET.intent_velocity(seat.pet)]);break
    if is_instance_valid(seat.cam) and is_instance_valid(seat.cam.cam) and _approach(rect,box,seat.cam.cam.global_position,Vector3.ZERO,land_source.ground_y):request(id,"camera seat=%s at=%s"%[host._seat_for_actor(seat.pet),seat.cam.cam.global_position]);break
 if active.is_empty() and not queue.is_empty():
  active=queue.pop_front();_begin(active)
 if active.is_empty() or records[active].state!=State.LOADING:return
 var raw_path:String=SOURCE.RECORDS[active][2]
 var status=ResourceLoader.load_threaded_get_status(raw_path)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
 if status!=ResourceLoader.THREAD_LOAD_LOADED:
  if status==ResourceLoader.THREAD_LOAD_FAILED:ResourceLoader.load_threaded_get(raw_path)
  _fail(active,"actual original source native threaded request failed");return
 var raw:Resource=ResourceLoader.load_threaded_get(raw_path)
 var id=active;records[id].state=State.MOUNTING;_mount.call_deferred(id,raw)
# Full physical acquisition follows a body actually headed towards the
# owner, or a real very-close camera/body; a distant stationary view
# already has the exact native far scene and must not warm neighbours.
func _approach(rect:Rect2,box:AABB,at:Vector3,velocity:=Vector3.ZERO,ground:=Callable())->bool:
 if not at.is_finite() or at.y<box.position.y-12. or at.y>box.end.y+20.:return false
 var p:=Vector2(at.x,at.z);var near:=Vector2(clampf(p.x,rect.position.x,rect.end.x),clampf(p.y,rect.position.y,rect.end.y));var toward:=near-p
 if toward.length()<=NEAR:return true
 var v:=Vector2(velocity.x,velocity.z)
 if toward.length()>LEAD or v.length()<=.15 or not ground.is_valid():return false
 var entry:=_intent_corridor_entry(rect.grow(NEAR),p,v,LEAD)
 if not entry.is_finite():return false
 # Query the exact original authored native height at the projected
 # entrance, not the owner's entire cliff AABB. Lowland combat must not
 # acquire an unrelated uphill city simply because their AABBs overlap Y.
 var actual:=Vector2(clampf(entry.x,rect.position.x,rect.end.x),clampf(entry.y,rect.position.y,rect.end.y))
 var y:Variant=ground.call(actual.x,actual.y)
 return (y is int or y is float) and is_finite(float(y)) and absf(float(y)-at.y)<=VERTICAL_LEAD
# Follow the actual assigned body's forward horizontal segment and its
# earliest intersection. Direct, near-body and exact swept safety remain.
static func _intent_corridor_entry(rect:Rect2,from:Vector2,intent:Vector2,distance:float)->Vector2:
 if not from.is_finite() or not intent.is_finite() or intent.length()<=.15 or not is_finite(distance) or distance<=0.:return Vector2.INF
 var end:=from+intent.normalized()*distance
 if rect.has_point(from):return from
 var corners:Array[Vector2]=[rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
 var nearest:=Vector2.INF
 var best:=INF
 for i in range(4):
  var hit:Variant=Geometry2D.segment_intersects_segment(from,end,corners[i],corners[(i+1)%4])
  if hit is Vector2 and from.distance_squared_to(hit)<best:
   best=from.distance_squared_to(hit);nearest=hit
 return nearest
func _begin(id:String):
 var r:Dictionary=records[id];r.start=Time.get_ticks_msec();r.memory=OS.get_static_memory_usage()
 if id=="city" and _context()==null:
  var candidate=load("res://scripts/world/city_native_assembly_qa.gd").new()
  if candidate.begin(host.get_parent()):_city_assembly=candidate;print("CITY SOURCE explicit native bounded prefetch began only on owner request")
 var source:Array=SOURCE.RECORDS[id]
 var expected_sha:String=source[3]
 if _context()!=null:
  if not _bound_choice_ok(r.far_record):_fail(id,"verified package owner binding no longer matches");return
  expected_sha=r.far_record.record.raw_sha
 if FileAccess.get_sha256(source[2])!=expected_sha or ResourceLoader.load_threaded_request(source[2],"Resource",false,ResourceLoader.CACHE_MODE_REUSE)!=OK:
  _fail(id,"actual native raw source identity/thread request denied");return
 r.state=State.LOADING
func _fail(id:String,why:String):
 records[id].state=State.FAILED;active="";printerr("COLD FIXED ",id," refused ",why)
func _phase(r:Dictionary,id:String,name_:String,start:int):
 var ms:=Time.get_ticks_msec()-start;r.max_stage=maxi(r.max_stage,ms);print("COLD FIXED ",id," actual original phase ",name_," ms=",ms)
func _live(owner:Node)->bool:return is_instance_valid(owner) and owner.is_inside_tree() and is_instance_valid(world) and is_instance_valid(host)
func _mount(id:String,raw:Resource)->void:
 var r:Dictionary=records[id];var owner:Node3D=r.owner
 if not _live(owner) or raw==null:_fail(id,"original owner absent");return
 if _context()!=null and not _bound_choice_ok(r.far_record):_fail(id,"verified package owner binding no longer matches");return
 var script=load(SOURCE.RECORDS[id][0]);var original=script._land;var header=SOURCE._headers[id]
 # Compare every original immutable source field BEFORE normal native
 # DRESS.chosen adds exact aliases of existing ground layers into maps.
 # The ordinary original native probe showed these additional maps are
 # expected (road, kept, wet, ash, green, snow, scree), not changed terrain.
 raw.ours();var pre=raw.land()
 var expected_h:PackedFloat32Array=header.h;var expected_lies:Dictionary=header.lies.duplicate(true);var expected_order:Dictionary=header.order.duplicate(true);var expected_maps:Dictionary=header.maps.duplicate(true)
 if pre.g.h!=expected_h or pre.g.lies!=expected_lies or pre.order!=expected_order or pre.get_meta("maps",{})!=expected_maps or original.g.h!=expected_h or original.g.lies!=expected_lies or original.order!=expected_order or not _exact_native_maps(original,expected_maps):
  print("COLD FIXED original source pre fields ",[pre.g.h==expected_h,pre.g.lies==expected_lies,pre.order==expected_order,pre.get_meta("maps",{})==expected_maps,original.g.h==expected_h,original.g.lies==expected_lies,original.order==expected_order]);_fail(id,"exact immutable original query pre-DRESS differs");return
 var phase:=Time.get_ticks_msec();var actual:Node3D=raw.build()
 var query=actual.get_meta("land",null)
 if query==null or query.g.h!=expected_h or query.g.lies!=expected_lies or query.order!=expected_order or not _exact_native_maps(query,expected_maps):actual.free();_fail(id,"original native post-DRESS ground/query differs");return
 print("COLD FIXED ",id," original immutable source exact before and after original DRESS; native map aliases=",query.get_meta("maps",{}).size()-expected_maps.size())
 actual.name=SOURCE.RECORDS[id][1];load("res://scripts/land_cover.gd").beneath(actual);BUDGET.tidy(actual,host.get_parent()._mobile_mode())
 if _context()!=null and capture_certified_shapes(actual)!=r.far_record.record.land_shape:
  actual.free();_fail(id,"original physical land shape does not match verified native owner");return
 var far:Node3D=owner.land;owner.remove_child(far);owner.land=actual;owner.add_child(actual);far.queue_free();script._land=query;_phase(r,id,"complete native terrain/collision",phase)
 await get_tree().process_frame
 if not _live(owner):return
 var main=host.get_parent()
 if id in ["saddle","monk"]:
  while _live(owner) and not owner.is_resident():
   phase=Time.get_ticks_msec();owner._advance(main,false);_phase(r,id,"original authored assembly step",phase)
   await get_tree().process_frame
 else:
  owner._building=true
  await owner._hydrate(main,_city_assembly,func(label,start):_phase(r,id,label,start),_context()==null)
  if _city_assembly!=null:print("CITY SOURCE native bounded prefetch result ",_city_assembly.report())
 if not _live(owner) or not owner.is_resident():_fail(id,"original authored owner not resident");return
 if id=="city" and _context()!=null and not load("res://scripts/visual/how_fine.gd").lite:
  # Full original Main applies its world budget to the already built city.
  # A late native Full city must receive that same visual treatment.
  phase=Time.get_ticks_msec();BUDGET.tidy(owner,false);_phase(r,id,"original Full native world budget",phase)
 for i in 60:
  await SITES.install(world,r.original.keys())
  await get_tree().physics_frame
  if not _live(owner):return
  if _exact_ready(r):
   if _context()!=null and (not _bound_choice_ok(r.far_record) or capture_certified_shapes(owner)!=r.far_record.record.owner_shape):_fail(id,"original physical owner shape does not match verified settled native observation");return
   if _context()!=null and id=="city":
    # The original Folk installation adds the real Balcony Band drum
    # collider to WarmWool; verify the immutable constructor BEFORE that
    # gameplay installation, then preserve the exact ordinary live prop.
    if not is_instance_valid(main.folk):_fail(id,"original city folk unavailable");return
    main.folk.install_snow_city_locals(owner)
    await get_tree().physics_frame
    if not _live(owner) or not _exact_ready(r):_fail(id,"original city physical supports unavailable after native folk");return
   if _context()!=null and r.far_record.record.has("ready_owner_shape") and capture_certified_shapes(owner)!=r.far_record.record.ready_owner_shape:_fail(id,"actual complete native owner runtime physical shape differs from Full profile observation");return
   r.state=State.READY;r.far_ready=true;_far_all_ready();owner.remove_meta("source_qa_fixed_managed");active=""
   if is_instance_valid(main.exploration_map):main.exploration_map._register_new_public_sites(world)
   print("COLD FIXED ",id," actual original owner READY ms=",Time.get_ticks_msec()-r.start," static_delta=",OS.get_static_memory_usage()-r.memory," max_stage_ms=",r.max_stage," sites=",r.original.keys())
   return
 _fail(id,"original complete native physical pads/aliases refused")
# Existing original DRESS.chosen adds only maps[l]=g.layer(l) or the
# exact original woods() generator; require existing baked maps unchanged
# and each additional map to be exactly that native derived value.
func _exact_native_maps(land,expected:Dictionary)->bool:
 var maps:Dictionary=land.get_meta("maps",{})
 for k in expected:
  if not maps.has(k) or maps[k]!=expected[k]:return false
 for k in maps:
  if expected.has(k):continue
  if k=="wood":
   if maps[k]!=load("res://scripts/land/dress.gd").woods(land):return false
  elif not land.g.lies.has(k) or maps[k]!=land.g.lies[k]:return false
 return true
func _exact_ready(r:Dictionary)->bool:
 var game=get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(game):return false
 var pads:Dictionary=game.get("_checkpoint_site_pads");var space=world.get_world_3d().direct_space_state;var exclusions:Array[RID]=[]
 for id in r.original:
  var row:Dictionary=r.original[id];var fire=world.find_child(row.fire,true,false)
  if not is_instance_valid(fire) or fire.get_meta("checkpoint_site","")!=id or not fire.checkpoint_position().is_equal_approx(row.center) or not NAMED._same_pads(fire.seat_pads,row.pads):return false
  for i in row.pads.size():
   var hit:Dictionary=host._native_floor_at(space,row.pads[i]-Vector3.UP,1.,exclusions)
   if host._owner_name(hit)!=row.owners[i] or hit.normal.y<.81 or absf(row.pads[i].y-hit.position.y-1.)>.035:return false
  for alias in row.aliases:
   if not pads.has(alias) or not NAMED._same_pads(pads[alias],row.pads):return false
 return true
# Standard Godot resource loading, one region's two tiny original
# archives at a time. Both authentic far views are validated using the
# exact existing original loaders; no fake collision or stitched proxy.
func _far_all_ready()->bool:
 for r in records.values():
  if not r.far_ready and r.state!=State.READY:return false
 _far_waiting=false;return true
func _request_all_far():
 if not _far_waiting:return
 for id in records:
  var r:Dictionary=records[id]
  if r.far_ready or r.state==State.READY or r.far_requested:continue
  r.far_requested=true;_far_queue.append(id)
func far_motion_ready(actor:CharacterBody3D,at:Vector3)->bool:
 if not _far_waiting or not is_instance_valid(actor) or not is_instance_valid(host) or host._seat_for_actor(actor)==0:return true
 if TARGET.intent_velocity(actor).length()>.15:_request_all_far()
 if HOME.inside(at,true):return true
 _request_all_far()
 # Before emerging beyond the actual screened home woodland or an
 # explicit direct/respawn destination, wait for the exact visible views.
 return _far_all_ready()
func _pump_far():
 if not _far_active.is_empty():
  for path in _far_paths:
   if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
  var loaded:Dictionary={}
  for path in _far_paths:
   var status=ResourceLoader.load_threaded_get_status(path)
   loaded[path]=ResourceLoader.load_threaded_get(path) if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED] else null
  var id:=_far_active;_far_active="";_far_paths.clear()
  if records.has(id):
   var r:Dictionary=records[id]
   if r.state==State.READY:r.far_ready=true
   elif not _publish_far(id,loaded):
    # Missing/corrupt exact immutable source never authorizes false
    # scenery. Acquire the authentic original full physical owner; the
    # reveal guard stays closed until it really completes.
    print("COLD FIXED FAR exact original ",id," native view refused; original owner fallback");request(id)
   _far_all_ready()
 if _far_active.is_empty() and not _far_queue.is_empty():
  var id:String=_far_queue.pop_front();var r:Dictionary=records[id]
  if r.far_ready or r.state==State.READY:return
  var owner=r.owner
  if not is_instance_valid(owner):return
  _far_active=id;_far_started=Time.get_ticks_msec();_far_paths=PackedStringArray([r.far_record.far])
  if id in ["saddle","monk"]:_far_paths.append(owner.VISTA_PATH)
  var issued:=PackedStringArray();var successful:=true
  for path in _far_paths:
   if ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK:issued.append(path)
   else:successful=false
  _far_paths=issued
  if not successful:
   # Issued requests will drain normally and publish will refuse missing
   # rows; exact fallback acquires original physical owner, not a proxy.
   request(id)
func _publish_far(id:String,loaded:Dictionary)->bool:
 var r:Dictionary=records[id];var owner:Node3D=r.owner
 if not is_instance_valid(owner) or not _live(owner):return false
 if r.state==State.READY:return true
 var placeholder:Node3D=owner.land;var land_shell:Node3D=null
 if placeholder.get_meta("source_qa_far_deferred",false):
  var choice:Dictionary=r.far_record.duplicate();choice.defer_far=false
  var packed:PackedScene=loaded.get(choice.far)
  if packed==null:return false
  land_shell=SOURCE.shell(choice,packed)
  if not is_instance_valid(land_shell):return false
 var vista:Node3D=null;var old_vista:Node3D=owner._proxy if id=="city" else owner._vista
 if is_instance_valid(old_vista) and old_vista.get_meta("source_qa_far_deferred",false):
  if id=="city":vista=load(owner.TOWN.FAR).show()
  else:
   var original:PackedScene=loaded.get(owner.VISTA_PATH)
   if original!=null:vista=owner._load_vista(original)
  if not is_instance_valid(vista) or not vista.find_children("*","CollisionObject3D",true,false).is_empty():
   if is_instance_valid(land_shell):land_shell.free()
   if is_instance_valid(vista):vista.free()
   return false
 var native_land_rows:int=land_shell.get_child_count() if is_instance_valid(land_shell) else 0
 var native_vista_rows:int=vista.get_child_count() if is_instance_valid(vista) else 0
 var mobile:bool=host.get_parent()._mobile_mode()
 if is_instance_valid(land_shell):
  BUDGET.tidy(land_shell,mobile);owner.remove_child(placeholder);owner.land=land_shell;owner.add_child(land_shell);placeholder.queue_free()
 if is_instance_valid(vista):
  BUDGET.tidy(vista,mobile);owner.remove_child(old_vista)
  if id=="city":owner._proxy=vista
  else:owner._vista=vista
  owner.add_child(vista);old_vista.queue_free()
 r.far_ready=true
 print("COLD FIXED FAR original native ",id," skyline ready land_rows=",native_land_rows," vista_rows=",native_vista_rows," ms=",Time.get_ticks_msec()-_far_started," physical authority=",r.state==State.READY)
 return true
func _exit_tree():
 for path in _far_paths:ResourceLoader.load_threaded_get(path)
 _far_paths.clear()
 if _city_assembly!=null:_city_assembly.close();_city_assembly=null
 if not active.is_empty() and records[active].state==State.LOADING:
  ResourceLoader.load_threaded_get(SOURCE.RECORDS[active][2])
