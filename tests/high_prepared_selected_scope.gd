extends SceneTree
## Test-only actual prepared high terrain selection. No Main, no approved
## sidecar, no actor teleport or real transport admission.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const RUNTIME=preload("res://scripts/land/baked_stream_runtime.gd")
const DRESS=preload("res://scripts/land/dress.gd")
var good:=0
var bad:=0
var world:=Node3D.new()
const DRAFT:="user://high-prepared-audit.prepared-draft.res"
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
 good+=int(ok);bad+=int(not ok)
 print("HIGH SELECT ","PASS " if ok else "FAIL ",what)
func spin(n:int):
 for i in n:await physics_frame
func load_prepared():
 return ResourceLoader.load(DRAFT,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
func diagnose(it:Resource,plan:Dictionary,active:Dictionary):
 var runtime=RUNTIME.new()
 if not runtime.configure_plan(plan,it.cells,it.land().skin(),32.,active):
  print("HIGH SELECT candidate failed cell plan preflight");runtime.free();return
 var missing:=[]
 var counts:={}
 for k in DRESS.chosen(it.land()):
  if k.get("near",false) or not it.strewn.has(k.name):continue
  for bi in it.strewn[k.name].size():
   var q:Array=it.strewn[k.name][bi]
   for i in q[2].size():
    var p:Vector3=q[2][i][0].origin
    if runtime.interested(p,0.).is_empty():
     counts[k.name]=int(counts.get(k.name,0))+1
     if missing.size()<20:missing.append([k.name,bi,i,p])
 print("HIGH SELECT scatter origins outside actual high compact cells ",counts," examples ",missing)
 runtime.free()
func run():
 root.add_child(world)
 var prepared=load_prepared()
 var captured=ResourceLoader.load("user://high-actual-authoring.draft.res")
 check(PREP.verify_draft(prepared) and is_instance_valid(captured),"verified actual prepared high and captured real-world native probes")
 if bad:quit(2);return
 var baseline:Dictionary=captured.get_meta("plan")
 var survey:Dictionary=captured.get_meta("survey")
 # Find a real authored lower mine transit sample whose XZ is within an
 # actual high sloping cell but at least 60 m below it (no fake lower seat).
 var lower:=Vector3.INF
 var overlap:={}
 for p in survey.unassigned.route:
  if p.y>-100.:continue
  for row in survey.rows:
   var box:AABB=row.bounds
   if p.x<box.position.x or p.x>box.end.x or p.z<box.position.z or p.z>box.end.z or box.position.y-p.y<60.:continue
   lower=p;overlap=row;break
  if lower.is_finite():break
 check(lower.is_finite() and not overlap.is_empty(),"actual lower authored mine transit and high overlapping XZ cell")
 if bad:quit(2);return
 var high:=Vector3.INF
 var maxdistance:=0.
 for p in baseline.required.continue:
  var d:=Vector2(p.x-lower.x,p.z-lower.z).length()
  if d>maxdistance:maxdistance=d;high=p
 check(high.is_finite() and maxdistance>96.,"actual high-owned registered pad floor away from low transit")
 print("HIGH SELECT actual lower transit=",lower," overlap=",overlap.key," bounds=",overlap.bounds," native high pad floor=",high)
 var plan:Dictionary=baseline.duplicate(true)
 plan.schema=2;plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint
 plan.source_sha=FileAccess.get_sha256(DRAFT)
 plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
 # Explicit scoped test authority only; original persisted metadata remains
 # uncertified and no production build_streamed_or_full() is invoked.
 plan.native_route_certificate=true;plan.admission_owner_verified=true
 var external_pin={"reason":"actual mine transit interest; not an approved actor landing","at":lower,"requires_here":false}
 var ext_active={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":survey.unassigned.spawn[0],"requires_here":false}],"pins":[external_pin],"cameras":[]}
 var ext:Node3D=prepared.build_stream_candidate(plan,ext_active)
 if not is_instance_valid(ext):
  diagnose(prepared,plan,ext_active);check(false,"actual prepared high external-only candidate blocked");quit(2);return
 var a=ext.get_meta("cell_stream")
 var key:String=plan.generation+":"+String(overlap.key)
 check(a.initial_keys().is_empty() and a._far.size()==343 and a.state(key)==a.CellState.MISSING,"true low mine transit does not manufacture high physical residency")
 world.add_child(ext)
 await spin(5)
 check(a.initial_ready(),"independent home/external-transit intent doesn't wait for unrelated upper collision")
 a.request_points([lower])
 await spin(20)
 check(a.state(key)==a.CellState.MISSING,"real lower external XYZ prefetch still leaves upper overlap absent")
 ext.queue_free();await spin(4)
 # Mixed actual selected high standing floor plus external lower transit.
 prepared=load_prepared()
 var mixed_active={"schema":1,"host_verified":true,"seats":[{"slot":2,"at":high,"requires_here":true}],"pins":[external_pin],"cameras":[]}
 var selected:Node3D=prepared.build_stream_candidate(plan,mixed_active)
 if not is_instance_valid(selected):
  diagnose(prepared,plan,mixed_active);check(false,"mixed actual high candidate blocked");quit(2);return
 var rt=selected.get_meta("cell_stream")
 print("HIGH SELECT native initial physical ",rt.initial_keys().size(),"/",rt.ids().size()," original skyline proxies ",rt._far.size())
 check(rt.initial_keys().size()>0 and rt.initial_keys().size()<343 and rt.state(key)==rt.CellState.MISSING,"actual selected upper pad starts subset, low overlap still absent")
 world.add_child(selected)
 for i in 240:
  if rt.initial_ready():break
  await physics_frame
 check(rt.initial_ready(),"actual upper selected terrain/decor certifies")
 var space:=world.get_world_3d().direct_space_state
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(high+Vector3.UP*2.5,high-Vector3.UP*2.5,1))
 check(not hit.is_empty() and hit.position.distance_to(high)<=.025,"actual selected high pad native floor parity")
 # Reserve the exact original native upper-cell face, NOT a transport
 # landing. The separate lower transit remains outside actor admission.
 var probe:Vector3=overlap.matches[0].at
 check(rt.reserve_destination("actual upper provider physical probe, not an actor destination",probe),"explicit upper provider request")
 for i in 400:
  if rt.destination_ready("actual upper provider physical probe, not an actor destination"):break
  await physics_frame
 check(rt.destination_ready("actual upper provider physical probe, not an actor destination") and rt.state(key)==rt.CellState.READY,"same real upper cell becomes physically ready only when requested")
 var ray:Array=baseline.probes[overlap.key][0]
 hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(ray[0],ray[1],1))
 check(not hit.is_empty() and hit.collider==rt._entries[key].body and hit.position.distance_to(probe)<=.001,"actual overlapping upper face shape native exact")
 hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(lower+Vector3.UP*3.,lower-Vector3.UP*3.,1))
 check(hit.is_empty(),"no high floor at actual lower transit height despite upper cell now ready")
 print("HIGH SELECT actual physical publication ",rt.ids().size()-rt._far.size(),"/343 final; generic XZ cell readiness never means low transit actor admission")
 print("HIGH SELECT scope ",good,"/",good+bad)
 world.queue_free();await process_frame
 quit(int(bad>0))
