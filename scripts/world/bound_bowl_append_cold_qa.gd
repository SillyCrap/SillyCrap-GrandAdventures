extends Node
## Source-only exact original BeeBowl independent append owner. Original
## far/speck native LOD appears whenever original visibility could matter;
## exact high/physical Things and all original terrain overlap support are
## deferred until actual player/camera or transport physical interest.
const DRESS=preload("res://scripts/land/dress.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const HOW=preload("res://scripts/visual/how_fine.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
const FLAG="--qa-bound-cold-bowl"
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
enum State {COLD,REQUESTED,ATTACHING,READY,FAILED}
var state:=State.COLD
var rows:Dictionary={}
var deps:=PackedStringArray()
var region:=AABB()
var records:Dictionary={}
var proxies:Dictionary={}
var kinds:Dictionary={}
var count:=0
var terrain:Node3D
var things:Node3D
var land
var native_host:Node
var holder:Node3D
var _poll:=0.
var _attach_frame:=-1
var _publication_scheduled:=false
var _visual_pending:Dictionary={}

static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args()

static func distance(box:AABB,p:Vector3)->float:
 var hit:=Vector3(clampf(p.x,box.position.x,box.end.x),clampf(p.y,box.position.y,box.end.y),clampf(p.z,box.position.z,box.end.z))
 return p.distance_to(hit)

static func certified_artifacts()->PackedStringArray:return PackedStringArray(["owner.res"])
static func certified_record_ok(record:Dictionary)->bool:
 if record.size()!=5 or record.get("schema")!=1 or not record.get("deps") is PackedStringArray or record.deps.is_empty() or not record.get("bounds") is AABB or not record.bounds.has_volume() or not record.get("count") is int or record.count not in [327,818] or not record.get("records") is Dictionary or record.records.is_empty():return false
 for id in record.records:
  var r:Variant=record.records[id]
  if not id is String or not r is Dictionary or not r.get("kind") is String or not r.get("ordinal") is int or not r.get("bounds") is AABB or not r.bounds.has_volume() or not r.get("far") is float or not is_finite(r.far) or not r.get("lead") is float or not is_finite(r.lead):return false
 return true

static func inspect(data,plan:Dictionary,appended:Dictionary,permit:RefCounted=null)->Dictionary:
 if permit==null:
  if not allowed():return {}
 elif not AUTHORITY.accepts(permit) or permit.bound_region_binding("bowl").is_empty():return {}
 var out:Dictionary={"deps":PackedStringArray(),"bounds":AABB(),"count":0,"records":{}}
 var desc:Array=data.mesh_descriptors()
 var choices:Dictionary={}
 var native_land=data.land()
 for k in DRESS.chosen(native_land):choices[k.name]=k
 var pinned:Dictionary={}
 var first:=true
 for kind in appended:
  if not choices.has(kind) or choices[kind].get("near",false):return {}
  var k:Dictionary=choices[kind]
  for ordinal in appended[kind].size():
   var q:Array=appended[kind][ordinal]
   var mesh:Mesh=DRESS.meshes(native_land,k,false)[q[0]]
   var shape:=mesh.get_aabb()
   if k.has("plain"):shape=shape.merge(DRESS.meshes(native_land,k,true)[q[0]].get_aabb())
   if k.has("speck"):shape=shape.merge(DRESS.meshes(native_land,k,true,"speck")[q[0]].get_aabb())
   var row_box:=AABB();var row_first:=true
   for item in q[2]:
    var box:AABB=item[0]*shape
    out.count+=1;out.bounds=box if first else out.bounds.merge(box);first=false
    row_box=box if row_first else row_box.merge(box);row_first=false
    for i in desc.size():
     if HIGH._overlap_xz(box,desc[i].bounds):pinned[i]=true
   if row_first:return {}
   var id:String=String(kind)+":"+str(ordinal)
   var near_distance:float=HOW.swap(float(k.get("swap",0.)))+DRESS.CELL*.7
   out.records[id]={"kind":kind,"ordinal":ordinal,"bounds":row_box,"far":float(k.get("far",120.))+DRESS.CELL*.7,"lead":maxf(96.,near_distance+48.)}
 for i in pinned:
  out.deps.append(String(plan.generation)+":"+String(plan.grid_keys[i]))
 out.deps.sort()
 if out.count!=(327 if HOW.lite else 818) or out.deps.is_empty() or not out.bounds.has_volume():return {}
 return out

static func initial_near(active:Dictionary,record:Dictionary)->bool:
 var points:Array=active.get("cameras",[]).duplicate()
 for row in active.get("seats",[]):points.append(row.at)
 for row in active.get("pins",[]):
  if not row.get("registration_only",false):points.append(row.at)
 for p in points:
  for r in record.records.values():
   if distance(r.bounds,p)<=4.:return true
 return false

func configure(data,rt:Node3D,owner:Node3D,record:Dictionary,appended:Dictionary,permit:RefCounted=null)->bool:
 if record.is_empty() or appended.is_empty():return false
 if permit==null:
  if not allowed():return false
 else:
  var expected:Dictionary=record.duplicate(true);expected.schema=1
  if not AUTHORITY.accepts(permit) or not permit.valid_bound_region_record("bowl",expected):return false
 var delta:=PREP.appended({},appended)
 if not delta.ok or delta.digest!=HIGH.expected_bowl_digest(HOW.lite):return false
 land=data.land();terrain=rt;things=owner
 rows=appended;deps=record.deps;region=record.bounds;records=record.records;count=record.count
 for k in DRESS.chosen(land):kinds[k.name]=k
 return true

func prepare_initial_visuals(points:Array):
 # Original far-only visual exact original mesh, row buffer, transforms,
 # visibility/speck LOD. No Things.add or native collision while cold.
 for id in records:
  var r:Dictionary=records[id]
  if points.any(func(p):return distance(r.bounds,p)<=r.far):_make_proxy(id)

func _make_proxy(id:String):
 if proxies.has(id) or not records.has(id) or rows.is_empty():return
 var r:Dictionary=records[id];var k:Dictionary=kinds[r.kind];var q:Array=rows[r.kind][r.ordinal]
 var node:=Node3D.new();node.name="OriginalBowlFarProxy";add_child(node,true)
 DRESS.put_far_proxy(land,node,k,q,DRESS.material(land,k))
 proxies[id]=node

func set_host(host:Node):native_host=host

func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 if state==State.READY or not region.grow(4.).intersects(box):return true
 var overlap:=false
 for r in records.values():
  var guard:AABB=r.bounds.grow(4.)
  if not guard.intersects(box):continue
  overlap=true
  if actor==null or TARGET.request_for_shape(native_host,actor,guard,r.lead):_request();break
 return not overlap

func _request():
 if state!=State.COLD:return
 state=State.REQUESTED
 terrain.request_cell_keys(deps)

func _physics_process(dt:float)->void:
 if not is_instance_valid(native_host) or not native_host.admitted:return
 if state==State.READY or state==State.FAILED:return
 if state==State.ATTACHING:
  if Engine.get_physics_frames()>=_attach_frame+2:
   if PhysicsServer3D.body_get_shape_count(things.get_rid())!=things._next_shape_index:
    state=State.FAILED;printerr("BOUND COLD BOWL failed native original shape publication")
   else:
    state=State.READY;get_parent().set_meta("full_resident_bowl_appended",count)
    print("BOUND COLD BOWL original append native ready rows=",count," support_cells=",deps.size())
  return
 if state==State.REQUESTED:
  var ready:=true
  for key in deps:
   if terrain.state(key)!=terrain.CellState.READY:ready=false
  if ready:
   var ring:=get_parent().get_parent().get_node_or_null("BeeBowl/Ring") as StaticBody3D
   if is_instance_valid(ring) and ring.is_inside_tree() and PhysicsServer3D.body_get_shape_count(ring.get_rid())==2 and not _publication_scheduled:
    _publication_scheduled=true;_publish.call_deferred()
  if _publication_scheduled:return
 _poll-=dt
 if _poll>0.:return
 _poll=.25
 var main=native_host.get_parent()
 if not is_instance_valid(main) or not main.is_playing():return
 var sources:Array=[]
 for pl in main.players:
  var pet=pl.pet
  if not is_instance_valid(pet) or pl.leaving or pet.puppet or pet.roster_dormant:continue
  sources.append({"at":pet.global_position,"velocity":TARGET.intent_velocity(pet),"physical":true})
  if is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam):sources.append({"at":pl.cam.cam.global_position,"velocity":Vector3.ZERO,"physical":false})
 for id in records:
  var r:Dictionary=records[id]
  for q in sources:
   var p:Vector3=q.at;var dist:=distance(r.bounds,p)
   if q.physical:
    var closest:=Vector3(clampf(p.x,r.bounds.position.x,r.bounds.end.x),clampf(p.y,r.bounds.position.y,r.bounds.end.y),clampf(p.z,r.bounds.position.z,r.bounds.end.z))
    var toward:=closest-p;var velocity:Vector3=q.velocity
    if dist<=4. or (dist<=r.lead and velocity.length()>.15 and velocity.normalized().dot(toward.normalized())>.15):_request()
   if dist<=r.far+16. and not proxies.has(id):_visual_pending[id]=true
 if not _visual_pending.is_empty():_pump_visual.call_deferred()

func _pump_visual():
 if _publication_scheduled or state in [State.ATTACHING,State.READY,State.FAILED]:return
 var keys:Array=_visual_pending.keys()
 for i in mini(4,keys.size()):
  var id:String=keys[i];_visual_pending.erase(id);_make_proxy(id)

func _publish():
 if state!=State.REQUESTED:return
 holder=Node3D.new();holder.name="OriginalBowlScatterResident";get_parent().add_child(holder)
 var actual:=0;var batches:=0
 for kind in rows:
  if not kinds.has(kind):state=State.FAILED;return
  for ordinal in rows[kind].size():
   var q:Array=rows[kind][ordinal];var k:Dictionary=kinds[kind]
   DRESS.put_batch(land,holder,things,k,q,DRESS.material(land,k))
   var id:String=String(kind)+":"+str(ordinal)
   if proxies.has(id) and is_instance_valid(proxies[id]):proxies[id].hide();proxies[id].queue_free()
   proxies.erase(id);actual+=q[2].size();batches+=1
   if batches%4==0:
    await get_tree().process_frame
    if not is_instance_valid(things) or not is_inside_tree():return
 if actual!=count:state=State.FAILED;return
 rows={};_visual_pending.clear()
 _attach_frame=Engine.get_physics_frames();state=State.ATTACHING
