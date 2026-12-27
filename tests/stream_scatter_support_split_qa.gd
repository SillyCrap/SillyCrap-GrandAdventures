extends SceneTree
var HOST:Script
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
const SCATTER=preload("res://scripts/land/scatter_batch_stream.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var stage:=Node3D.new()
var good:=0
var bad:=0
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("DEP ","PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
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
   for p in plan.required[bucket]:pins.append({"reason":"actual native "+bucket+" registration","at":p,"requires_here":true,"registration_only":true})
  var seats:Array=[]
  for i in 2:seats.append({"slot":i+1,"at":survey.unassigned.spawn[i],"requires_here":false})
  plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true
  plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
  if name=="high":plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint;plan.source_sha=FileAccess.get_sha256(ppath)
  out[name+"_plan"]=plan
  out[name+"_active"]={"schema":1,"host_verified":true,"seats":seats,"pins":pins,"cameras":[]}
 return out
func report(rt:Node3D,points:Array,tag:String)->Dictionary:
 rt.request_points(points,[points[0]+Vector3(0.,3.,5.)])
 var direct:Dictionary={}
 for p in points:
  for key in rt._anisotropic_interest(p):
   if rt.state(key)==CELL.CellState.MISSING:direct[key]=true
 var extra:Dictionary={}
 var rows=rt.scatter_stream
 var types:Dictionary={}
 var chosen:=""
 var bush:=""
 var loose:=""
 for key in rows._wanted:
  var row:Dictionary=rows._rows[key]
  for dep in row.deps:
   if rt.state(dep)!=CELL.CellState.MISSING or direct.has(dep):continue
   extra[dep]=true
   types[row.kind.name]=int(types.get(row.kind.name,0))+1
   if chosen.is_empty() and row.kind.name=="leaning pine":chosen=key
   if bush.is_empty() and row.kind.has("bush"):bush=key
   if loose.is_empty() and row.kind.has("loose"):loose=key
 var max_dist:=0.
 var tri_count:=0
 for key in extra:
  tri_count+=rt._entries[key].pair[0].surface_get_array_index_len(0)/3
  var nearest:=INF
  for p in points:nearest=minf(nearest,sqrt(SCATTER._distance_sq(rt.bounds(key),p)))
  max_dist=maxf(max_dist,nearest)
 var expected:=direct.keys();expected.sort()
 var actual:Array=rt._requested.duplicate();actual.sort()
 check(expected==actual and rt._prefetch_requested.is_empty(),"all genuine direct terrain keys retained; zero scatter-only terrain keys "+tag)
 print("DEP ",tag," prior direct ",direct.size()," avoided physical terrain ",extra.size()," triangles ",tri_count," max distance ",max_dist," types ",types)
 return {"direct":direct,"extra":extra,"chosen":chosen,"bush":bush,"loose":loose,"triangles":tri_count}
func run():
 HOST=load("res://scripts/world/world_stream_host_candidate.gd")
 root.add_child(stage)
 var cfg:=config();var pair:Dictionary=HOST.prepare(cfg)
 if pair.is_empty():quit(2);return
 var low:Node3D=pair.low;var high:Node3D=pair.high.root
 var rts:Array=[low.get_meta("cell_stream"),high.get_meta("cell_stream")]
 check(rts[0].initial_keys().size()==5 and rts[1].initial_keys().size()==125,"original mandatory pin startup low5 high125 unchanged")
 var routes:Array=[["hut",Vector3(-288.05,-27.73,-15.35),Vector3.ZERO],["west",Vector3(-82.56,-30.95,-41.22),Vector3(-4,0,-3)],["jade",Vector3(-118.10,-31.47,-100.82),Vector3(0,0,-5)],["upper",cfg.high_plan.required.continue[-1],Vector3(3,0,-3)]]
 var west:Dictionary={}
 for row in routes:
  var points:Array=[row[1]]
  for sec in [1.,2.,4.]:points.append(row[1]+row[2]*sec)
  for i in 2:
   var stats:=report(rts[i],points,row[0]+[" lower"," high"][i])
   if row[0]=="west" and i==0:
    west=stats;check(stats.extra.size()==4 and stats.triangles==8200,"West actual four dependency-only cells removed")
   elif row[0]=="jade" and i==0:check(stats.extra.size()==3 and stats.triangles==13540,"Jade actual three dependency-only cells removed")
   elif row[0]=="upper" and i==1:check(stats.extra.size()==2 and stats.triangles==12738,"upper actual two dependency-only cells removed")
 var ring=load("res://scripts/world/bee_bowl.gd").rock(pair.high.prepared.land().skin())
 var host:Node=HOST.new()
 stage.add_child(low);stage.add_child(high);stage.add_child(ring);stage.add_child(host)
 host.set_physics_process(false)
 host.runtimes.assign(rts)
 for rt in rts:
  rt.set_physics_process(false);rt._requested.clear();rt.scatter_stream._wanted.clear();rt.scatter_stream._proxy_wanted.clear();rt.scatter_stream.set_physics_process(false)
 # Initial native certification requires both runtime/Things physics.
 for rt in rts:rt.set_physics_process(true);rt.scatter_stream.set_physics_process(true)
 for i in 900:
  if host.initial_ready():break
  await physics_frame
 check(host.initial_ready(),"mandatory startup exact terrain and original Things certified")
 host.admit()
 check(host.admitted and host.lazy_snow_support(),"actual host admission retains lazy snow authority")
 var rt:Node3D=rts[0];var scatter:Node3D=rt.scatter_stream
 rt.set_physics_process(false)
 for kind in ["bush","loose"]:
  var non_solid_key:String=west[kind]
  check(not non_solid_key.is_empty(),"actual West cold non-solid "+kind+" row identified")
  if non_solid_key.is_empty():continue
  var ns:Dictionary=scatter._rows[non_solid_key]
  var before_list:int=scatter._things.list.size()
  var before_shapes:int=scatter._things._next_shape_index
  scatter._wanted={non_solid_key:0.};scatter._proxy_wanted.clear()
  for i in 15:
   if ns.state==SCATTER.BatchState.SHAPE_READY:break
   await physics_frame
  var source:Array=ns.source
  var origin:Vector3=source[2][0][0].origin
  var interaction:=false
  if kind=="bush":interaction=before_list in scatter._things.around(origin+Vector3.UP*.1,1.6)
  else:
   for item in scatter._things._loose(origin,1.6):
    if item[1]==before_list:interaction=true;break
  check(ns.state==SCATTER.BatchState.SHAPE_READY and scatter._things.list.size()==before_list+source[2].size() and scatter._things._next_shape_index==before_shapes and interaction,"actual full non-solid "+kind+" metadata and authored Things interaction preserved without a native collider or cold floor request")
  check(not scatter._deps_ready(ns) and Array(ns.deps).all(func(k):return not rt._requested.has(k)),"non-solid "+kind+" does not create speculative terrain work")
 var key:String=west.chosen
 check(not key.is_empty() and scatter._rows[key].state==SCATTER.BatchState.MISSING,"actual West cold leaning pine identified")
 if key.is_empty():quit(2);return
 var row:Dictionary=scatter._rows[key]
 var things:Node3D=scatter._things
 var count_before:int=things.list.size()
 var shapes_before:int=things._next_shape_index
 var exact_deps:PackedStringArray=row.deps.duplicate()
 var cold:PackedStringArray=[]
 for dep in exact_deps:
  if rt.state(dep)==CELL.CellState.MISSING:cold.append(dep)
 check(not cold.is_empty() and not scatter._deps_ready(row),"real original terrain support still cold before optional shape")
 rt.set_physics_process(false)
 scatter._wanted={key:0.};scatter._proxy_wanted.clear()
 for i in 15:
  if row.state==SCATTER.BatchState.SHAPE_READY:break
  await physics_frame
 check(row.state==SCATTER.BatchState.SHAPE_READY and not scatter._deps_ready(row),"actual optional native shape registered, not admission READY")
 check(Array(cold).all(func(k):return rt.state(k)==CELL.CellState.MISSING and not rt._requested.has(k)),"no cold terrain bodies requested by optional scatter publication")
 var q:Array=row.source;var count:int=q[2].size()
 check(things.list.size()==count_before+count and things._next_shape_index==shapes_before+count,"actual original Things metadata and all real cylinders registered exactly once")
 var mm:MultiMesh=things.list[count_before][1];var plain:MultiMesh=things.list[count_before][2]
 var same:=true
 var actual_buffer:PackedFloat32Array=mm.buffer
 for i in count:
  var item:Array=things.list[count_before+i]
  var at:Transform3D=q[2][i][0]
  var expected:=Transform3D(Basis.IDENTITY,at.origin+Vector3.UP*1.7)
  if item[4]!=at or item[5]!=q[2][i][1] or item[3]!=i or item[0]!=row.kind or item[1]!=mm or item[2]!=plain:same=false
  if not PhysicsServer3D.body_get_shape_transform(things.get_rid(),shapes_before+i).is_equal_approx(expected):same=false
 check(same and actual_buffer==q[1] and plain.buffer==q[1],"exact original transform, all MultiMesh instance bytes, snow, Things metadata and native collider transforms")
 var holder:Node3D
 for child in scatter.get_children():
  if child.has_meta("scatter_batch_id") and child.get_meta("scatter_batch_id")==key:holder=child;break
 var ref_root:=Node3D.new()
 var ref_things:=DRESS.make_things(scatter._land,ref_root)
 DRESS.put_batch(scatter._land,ref_root,ref_things,row.kind,q,scatter._paint(row.kind))
 var original:Array=ref_root.get_children().filter(func(n):return n is MultiMeshInstance3D)
 var mounted:Array=holder.get_children().filter(func(n):return n is MultiMeshInstance3D)
 var exact_visual:=original.size()==mounted.size()
 for i in original.size():
  if i>=mounted.size():break
  var a=original[i];var b=mounted[i]
  exact_visual=exact_visual and a.multimesh.mesh==b.multimesh.mesh and a.multimesh.buffer==b.multimesh.buffer and a.material_override==b.material_override and a.cast_shadow==b.cast_shadow and a.visibility_range_begin==b.visibility_range_begin and a.visibility_range_end==b.visibility_range_end
 ref_root.free()
 check(exact_visual and not original.is_empty(),"all original near/plain/speck mesh refs, instance bytes, material, shadow and LOD thresholds preserved")
 var origin:Vector3=q[2][0][0].origin
 # A body at the actual upper end of a cylinder must be denied until
 # every floor dependency of the already registered shape is certified.
 var at:=origin+Vector3.UP*3.65
 check(not host.sweep(at,at+Vector3(.1,0,0),.55,1.7),"airborne actual body sweep refuses SHAPE_READY scatter until full support")
 check(Array(exact_deps).all(func(k):return rt.state(k)==CELL.CellState.READY or rt._exact_requested.has(k)),"exact sweep requests unchanged complete original terrain dependencies")
 check(not scatter.request_batch_keys(PackedStringArray([key])) and not scatter.decor_ready(origin),"exact snow/support and destination cannot treat SHAPE_READY as READY")
 rt.set_physics_process(true)
 for i in 900:
  if row.state==SCATTER.BatchState.READY:break
  await physics_frame
 check(row.state==SCATTER.BatchState.READY and scatter._deps_ready(row) and not scatter._support_waiting.has(key),"one-shot exact request promotes only after all original terrain floor certificates without repeated caller polling")
 check(is_instance_valid(holder) and things.list.filter(func(x):return x[1]==mm).size()==count and things.list[count_before][1]==mm,"no model or collider duplication on exact promotion")
 for i in 900:
  if host.sweep(at,at+Vector3(.1,0,0),.55,1.7):break
  await physics_frame
 check(host.sweep(at,at+Vector3(.1,0,0),.55,1.7),"same actual airborne body sweep admits after support cert")
 print("DEP scope ",good,"/",good+bad)
 stage.queue_free();await process_frame;quit(int(bad>0))
