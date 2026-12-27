extends SceneTree
## Real source high+lower physical availability and native XYZ sweep
## before full Main integration; actual original registered floor points.
var HOST:Script
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const CELL=preload("res://scripts/land/cell_stream.gd")
var good:=0
var bad:=0
var stage:=Node3D.new()
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("WORLD PAIR ","PASS " if ok else "FAIL ",label)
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
func run():
 HOST=load("res://scripts/world/world_stream_host_candidate.gd")
 root.add_child(stage)
 var cfg:=config()
 var pair:Dictionary=HOST.prepare(cfg)
 check(not pair.is_empty(),"both exact detached original provider candidates preflight")
 if bad:quit(2);return
 var host:Node=HOST.new()
 var low:Node3D=pair.low;var high:Node3D=pair.high.root
 var ring=load("res://scripts/world/bee_bowl.gd").rock(pair.high.prepared.land().skin())
 stage.add_child(low);stage.add_child(high);stage.add_child(ring);stage.add_child(host)
 host.set_physics_process(false)
 host.runtimes.assign([low.get_meta("cell_stream"),high.get_meta("cell_stream")])
 check(is_instance_valid(host.runtimes[0].publication_budget) and host.runtimes[0].publication_budget==host.runtimes[1].publication_budget,"actual original provider pair shares optional submission tokens")
 for i in 900:
  if host.initial_ready():break
  await physics_frame
 check(host.initial_ready(),"both actual registration pin unions certifies original physical cells")
 var mandatory_ok:=true
 var pin_total:=0
 for i in 2:
  var rt:Node3D=host.runtimes[i]
  var active:Dictionary=cfg.lower_active if i==0 else cfg.high_active
  for pin in active.pins:
   pin_total+=1
   for key in rt.interested(pin.at,1.0):
    if not rt.initial_keys().has(key) or rt.state(key)!=CELL.CellState.READY:mandatory_ok=false
 check(mandatory_ok and pin_total>0,"all %d original registration/transport pin footprints remain initially READY"%pin_total)
 check(pair.high.append_count==818 and pair.high.overlap_pins==35 and high.get_meta("full_resident_bowl_appended")==818,"actual full-quality Bowl append and original overlap pins preserved")
 check(host.runtimes[0].initial_keys().size()==5 and host.runtimes[1].initial_keys().size()==125,"exact original lower5/129 and lazy high125/343 startup union")
 for rt in host.runtimes:
  check(bool(rt.get_meta("lazy_snow_support",false)) and rt.get_meta("eager_snow_support_keys",[]).is_empty() and rt.get_meta("eager_snow_support_batches",[]).is_empty(),"lazy local snow support enabled on actual provider; no eager snow keys/batches")
 print("WORLD PAIR eager snow support keys ",host.runtimes[1].get_meta("eager_snow_support_keys",[]).size()," exact batch count ",host.runtimes[1].get_meta("eager_snow_support_batches",[]).size())
 if bad:quit(2);return
 host.admit()
 check(host.lazy_snow_support(),"admitted actual host enables local snow windows")
 for rt in host.runtimes:print("WORLD PAIR actual initial ",rt.initial_keys().size(),"/",rt.ids().size()," original skyline ",rt._far.size())
 var mine:=Vector3(-39.35,-194.14,-207.5) # actual authored transit, not actor destination
 var highrt:Node3D=host.runtimes[1]
 var overlap:PackedStringArray=highrt.interested(mine,0.)
 check(not overlap.is_empty(),"actual mine XZ overlaps genuine upper source")
 var before_high:int=host.high_seen
 check(host.sweep(mine,mine+Vector3(.2,0,0),.55,1.7) and host.high_seen==before_high,"true XYZ low transit does not consult upper collision, even when separately pinned for snow")
 var high_key:=""
 for k in highrt.ids():
  if highrt.state(k)==CELL.CellState.MISSING:high_key=k;break
 check(not high_key.is_empty(),"distant actual upper source remains physically absent after mandatory pins")
 if high_key.is_empty():stage.queue_free();await process_frame;quit(2);return
 var suffix:=high_key.trim_prefix(String(cfg.high_plan.generation)+":")
 var ray:Array=cfg.high_plan.probes[suffix][0]
 var at:Vector3=(ray[0]+ray[1])*.5
 check(not host.sweep(at+Vector3.UP*.1,at+Vector3(.2,.1,0),.55,1.7),"unpublished original upper cell blocks swept body before physics")
 for i in 900:
  if host.sweep(at+Vector3.UP*.1,at+Vector3(.2,.1,0),.55,1.7):break
  await physics_frame
 check(host.sweep(at+Vector3.UP*.1,at+Vector3(.2,.1,0),.55,1.7) and highrt.state(high_key)==CELL.CellState.READY,"same true XYZ sweep becomes physically available")
 check(host.sweep(mine,mine+Vector3(.2,0,0),.55,1.7),"unrelated lower transit retains original non-high authority")
 var high_scatter=highrt.scatter_stream
 check(highrt.state(high_key)==CELL.CellState.READY and not highrt._exact_requested.has(high_key),"published exact body cell retires demand only after real publication and certification")
 print("WORLD PAIR actual ",host.diagnostic()," final high ",highrt.ids().size()-highrt._far.size(),"/343")
 print("WORLD PAIR scope ",good,"/",good+bad)
 stage.queue_free();await process_frame;quit(int(bad>0))
