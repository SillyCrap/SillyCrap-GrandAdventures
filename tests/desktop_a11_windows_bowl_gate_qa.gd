extends SceneTree
## Actual high source and ordinary Main's actual physical audit only.
## No full Main, no approved sidecar, no permanent generated project asset.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const HOW=preload("res://scripts/visual/how_fine.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var good:=0
var bad:=0
const DRAFT:="user://high-prepared-audit.prepared-draft.res"
const SOURCE_DRAFT:="user://high-actual-authoring.draft.res"
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
 good+=int(ok);bad+=int(not ok)
 print("HIGH PREP ","PASS " if ok else "FAIL ",what)
func count(scatter:Dictionary)->int:
 var n:=0
 for rows in scatter.values():
  for row in rows:n+=row[2].size()
 return n
func raw_cut():
 var it=ResourceLoader.load(PREP.SOURCE,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 it.ours()
 var rock=load("res://scripts/world/mountain_rock.gd")
 it.press(rock.bee_lantis())
 return it
func fresh():
 return ResourceLoader.load(DRAFT,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
func run():
 var original_sha:=FileAccess.get_sha256(PREP.SOURCE)
 var begin:=Time.get_ticks_msec()
 var original=raw_cut() # existing runtime exact source sequence
 print("HIGH PREP source notes ",original.notes.keys()," cells=",original.cells.size()," base scatter=",count(original.strewn))
 var actual:=PREP.components(original)
 check(not actual.is_empty() and original._stream_geometry_changed,"actual original runtime cut digest and mutation flag")
 if actual.is_empty():quit(2);return
 var result:=PREP.prepare()
 check(result.ok,"exact independent original preparation")
 if not result.ok:print(result);quit(2);return
 check(result.prepared==actual and result.raw!=actual,"all post-cut grid/near+plain mesh/LOD/scatter/notes exact original runtime")
 var identity:Dictionary=result.identity
 print("HIGH PREP generation ",identity.fingerprint," source ",identity.source_sha," cut segments ",identity.cut_segments)
 print("HIGH PREP original prepared digests ",actual)
 check(identity.source_sha==original_sha and PREP.generation()==identity,"deterministic source/code/actual cut identity")
 check(PREP.save_draft(result,"user://no.stream.res")!=OK and PREP.save_draft(result,"res://assets/land/high_test.prepared-draft.res")!=OK,"approved/project sidecar outputs forbidden")
 check(PREP.save_draft(result,DRAFT)==OK,"write separate uncertified user:// prepared draft")
 var prepared=fresh()
 check(PREP.verify_draft(prepared) and PREP.components(prepared)==actual,"exact save/reload all data, no runtime cut flag authority")
 check(not prepared._stream_geometry_changed and prepared.has_meta("ours"),"prepared artifact restores ordinary ownership cleanly, only audit metadata")
 var meta:Dictionary=prepared.get_meta(PREP.META).duplicate(true)
 var tampered:=meta.duplicate(true);tampered.identity.source_sha="not_the_actual_source";prepared.set_meta(PREP.META,tampered)
 check(not PREP.verify_draft(prepared) and PREP.save_draft({"ok":true,"resource":prepared},"user://stale.prepared-draft.res")!=OK,"stale source identity and export rejected")
 prepared.set_meta(PREP.META,meta.duplicate(true))
 var altered:PackedFloat32Array=prepared.h.duplicate();altered[0]+=1.;prepared.h=altered
 check(not PREP.verify_draft(prepared) and PREP.save_draft({"ok":true,"resource":prepared},"user://altered.prepared-draft.res")!=OK,"altered original geometry digest and export rejected")
 var repeated=fresh()
 repeated.press(identity.cut_segments,PREP.UNDER,PREP.STEEP)
 print("HIGH PREP repeat cut mutation flag=",repeated._stream_geometry_changed," exact equality=",PREP.components(repeated)==actual," (never repeat an approved prepared cut)")
 check(repeated._stream_geometry_changed,"even repeated cut marks original mutation flag; prepared generation must skip cut only by verified identity")
 repeated=null
 prepared=null;original=null;result={}
 var old_lite:=HOW.lite
 var variants:=[]
 var bowl=load("res://scripts/world/bee_bowl.gd")
 for lite in [false,true]:
  HOW.lite=lite
  var runtime=raw_cut()
  var runtime_base:Dictionary=runtime.strewn.duplicate(true)
  bowl.trees(runtime)
  var runtime_delta:=PREP.appended(runtime_base,runtime.strewn)
  var candidate=fresh()
  var candidate_base:Dictionary=candidate.strewn.duplicate(true)
  bowl.trees(candidate)
  var candidate_delta:=PREP.appended(candidate_base,candidate.strewn)
  var runtime_total:=PREP.components(runtime)
  var candidate_total:=PREP.components(candidate)
  check(runtime_delta.ok and candidate_delta.ok and runtime_delta.digest==candidate_delta.digest and runtime_total==candidate_total,"exact original "+("lite" if lite else "PC")+" independent tree scatter append and geometry")
  var matches:=0;var instances:=0;var exact_rows:=true
  for kind in runtime_delta.rows:
   var orig:Array=runtime_delta.rows[kind]
   var fresh_rows:Array=candidate_delta.rows.get(kind,[])
   if orig.size()!=fresh_rows.size():exact_rows=false;continue
   for idx in orig.size():
    var x:Array=orig[idx];var y:Array=fresh_rows[idx]
    if x.size()!=y.size() or x[0]!=y[0] or x[1]!=y[1] or x[2].size()!=y[2].size():exact_rows=false;continue
    for j in x[2].size():
     instances+=1
     if var_to_bytes(x[2][j])==var_to_bytes(y[2][j]):matches+=1
     else:exact_rows=false
  check(exact_rows and matches==instances and instances==(327 if lite else 818),"exact per-instance variant, batch order, transform and snow bytes "+str(lite))
  var altered_rows:Dictionary=candidate_delta.rows.duplicate(true)
  var first_kind:Variant=altered_rows.keys()[0]
  var first:Array=altered_rows[first_kind][0][2][0]
  first[0]=Transform3D(first[0].basis,first[0].origin+Vector3(.001,0,0))
  check(PREP._hash(altered_rows)!=candidate_delta.digest,"native one-mm transform mutation changes exact digest "+str(lite))
  var selected: String=load("res://scripts/world/high_stream_candidate.gd").expected_bowl_digest(lite)
  check(selected==candidate_delta.digest and PREP._hash(altered_rows)!=selected,"exact platform gate accepts original only; mutation refused "+str(lite))
  print("WINDOWS APPEND EXACT ",OS.get_name()," x86_64=",OS.has_feature("x86_64")," engine=",Engine.get_version_info()," renderer=",RenderingServer.get_current_rendering_method()," lite=",lite," matched=",matches,"/",instances, " digest=",candidate_delta.digest)
  var delta_count:=count(candidate_delta.rows) if candidate_delta.ok else -1
  print("HIGH PREP quality lite=",lite," appended trees=",delta_count," base=",count(candidate_base)," total=",count(candidate.strewn)," digest=",candidate_delta.get("digest",""))
  variants.append({"lite":lite,"rows":candidate_delta.get("rows",{}),"count":delta_count,"digest":candidate_delta.get("digest","")})
  runtime=null;candidate=null
 HOW.lite=old_lite
 check(variants.size()==2 and variants[0].count>variants[1].count and variants[0].digest!=variants[1].digest,"original PC/mobile quality variants remain separate")
 var draft:Resource=ResourceLoader.load(SOURCE_DRAFT)
 check(is_instance_valid(draft),"actual full-Main post-cut high native draft present")
 if not is_instance_valid(draft):quit(2);return
 var plan:Dictionary=draft.get_meta("plan")
 var native:Dictionary=draft.get_meta("survey")
 check(plan.source_sha==original_sha and native.runtime_geometry_mutated and native.missing_probes.is_empty() and native.rows.size()==343,"actual original full-Main high post-cut native census")
 prepared=fresh()
 var land:=Node3D.new();land.name="PreparedHighNativeScope"
 var ground:=StaticBody3D.new();ground.name="Ground";land.add_child(ground)
 var mat:Material=prepared.land().skin()
 for pair in prepared.cells:SKIN.show(land,ground,pair,mat,SKIN.CELL*prepared.step)
 root.add_child(land)
 for i in 4:await physics_frame
 check(PhysicsServer3D.body_get_shape_count(ground.get_rid())==343,"all actual prepared high native collision shapes")
 var space:=land.get_world_3d().direct_space_state
 var checks:=0;var hit_ok:=0;var worst:=0.
 for row in native.rows:
  var rays:Array=plan.probes[row.key]
  for j in rays.size():
   var ray:Array=rays[j]
   var expected:Vector3=row.matches[j].at
   var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(ray[0],ray[1],1))
   checks+=1
   if h.is_empty() or h.collider!=ground or int(h.shape)!=int(row.shape_index):continue
   worst=maxf(worst,h.position.distance_to(expected))
   if h.position.distance_to(expected)<=.001:hit_ok+=1
 print("HIGH PREP native original cell probes ",hit_ok,"/",checks," worst m=",worst)
 check(hit_ok==checks and checks>=343,"all real postcut source shape-index native probes repeat")
 var route_checks:=0;var route_ok:=0;var route_worst:=0.
 for p in plan.required.route+plan.required.continue:
  var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.5,p-Vector3.UP*2.5,1))
  route_checks+=1
  if h.is_empty() or h.collider!=ground:continue
  route_worst=maxf(route_worst,h.position.distance_to(p))
  if h.position.distance_to(p)<=.025:route_ok+=1
 print("HIGH PREP original route/pad native rays ",route_ok,"/",route_checks," worst m=",route_worst)
 check(route_ok==route_checks and route_checks==409,"all 409 actual spawn-local desktop high-owned route/pad rays from current raw survey; scoped only")
 # Native independent bowl floor ownership, no assumed elevation from XZ.
 var ring:Node3D=bowl.rock(mat);land.add_child(ring)
 for i in 3:await physics_frame
 var ring_body:=ring.get_node("Ring") as StaticBody3D
 for variant in variants:
  HOW.lite=variant.lite
  var owners:={"ring":0,"high":0,"unresolved":0}
  var exact_ring_batches:=[]
  for kind in variant.rows:
   for bi in variant.rows[kind].size():
    var row:Array=variant.rows[kind][bi]
    var all_ring:=true
    for si in row[2].size():
     var spot:Array=row[2][si]
     var p:Vector3=spot[0].origin
     var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*4.,p-Vector3.UP*4.,1))
     var key:="ring" if h.get("collider")==ring_body else ("high" if h.get("collider")==ground else "unresolved")
     owners[key]+=1
     all_ring=all_ring and key=="ring"
     if key=="unresolved":
      var broad:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*16.,p-Vector3.UP*16.,1))
      var label:="ring" if broad.get("collider")==ring_body else ("high" if broad.get("collider")==ground else "no_hit")
      print("HIGH PREP unresolved original tree lite=",variant.lite," kind=",kind," appended_batch=",bi," index=",si," at=",p," snow=",spot[1]," broad_diagnostic=",label," broad_hit=",broad.get("position",Vector3.INF)," (not certified)")
    if all_ring and not row[2].is_empty():exact_ring_batches.append([kind,bi,row])
  print("HIGH PREP quality native tree provider lite=",variant.lite," ",owners," exact Ring-only batches=",exact_ring_batches.size())
  check(owners.ring>0 and not exact_ring_batches.is_empty(),"actual independent bowl Ring support requires distinct provider, lite="+str(variant.lite))
  # Publish one entire native Ring-only original batch in world metres:
  # no second Lawn, no high terrain dependency, no rebake/reroll/loss.
  # Separate world-identity holder (Ring itself is rotated/translated).
  var quality_bake=fresh()
  var quality_land=quality_bake.land()
  var descriptor:Dictionary={}
  var chosen_batch:Array=[]
  for batch in exact_ring_batches:
   for k in DRESS.chosen(quality_land):
    var solid:Variant=k.get("solid","")
    if k.name==batch[0] and (not solid is String or not solid.is_empty()):descriptor=k;chosen_batch=batch;break
   if not chosen_batch.is_empty():break
  check(not chosen_batch.is_empty(),"native Ring-only original solid tree batch found lite="+str(variant.lite))
  if chosen_batch.is_empty():continue
  var holder:=Node3D.new();holder.name="IndependentBowlTreeBatch";land.add_child(holder)
  holder.set_meta("floor_provider","BeeBowl/Ring")
  var things:=DRESS.make_things(quality_land,holder)
  var q:Array=chosen_batch[2]
  DRESS.put_batch(quality_land,holder,things,descriptor,q,DRESS.material(quality_land,descriptor))
  for i in 4:await physics_frame
  var same_buffer:=false
  for child in holder.find_children("*","MultiMeshInstance3D",true,false):
   if child.multimesh.buffer==q[1]:same_buffer=true;break
  var same_records:bool=things.list.size()==q[2].size()
  if same_records:
   for i in q[2].size():same_records=same_records and things.list[i][4]==q[2][i][0] and things.list[i][5]==q[2][i][1]
  var native_shapes:=PhysicsServer3D.body_get_shape_count(things.get_rid())
  check(same_buffer and same_records and native_shapes==things._next_shape_index and native_shapes>0 and not holder.has_node("Lawn"),"exact original Ring-only batch separate real collision/visual and no duplicate Lawn lite="+str(variant.lite))
  print("HIGH PREP independent Ring batch lite=",variant.lite," kind=",chosen_batch[0]," appended_batch=",chosen_batch[1]," instances=",q[2].size()," native_shapes=",native_shapes)
  holder.queue_free();await process_frame
 HOW.lite=old_lite
 check(FileAccess.get_sha256(PREP.SOURCE)==original_sha,"original high source unchanged")
 print("HIGH PREP artifact draft SHA ",FileAccess.get_sha256(DRAFT)," bytes ",FileAccess.get_file_as_bytes(DRAFT).size()," elapsed ms ",Time.get_ticks_msec()-begin," (not approved)")
 land.queue_free();await process_frame
 print("HIGH PREP scope ",good,"/",good+bad)
 quit(int(bad>0))
