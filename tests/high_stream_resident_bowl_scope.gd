extends SceneTree
## Actual high geometry with all original Bowl appended batches resident
## under original Things/Lawn, both quality profiles. No full Main.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const SPLIT=preload("res://scripts/world/high_stream_candidate.gd")
const HOW=preload("res://scripts/visual/how_fine.gd")
var good:=0
var bad:=0
var world:=Node3D.new()
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("HIGH BOWL ","PASS " if ok else "FAIL ",label)
func spin(n:int):
 for i in n:await physics_frame
func run():
 root.add_child(world)
 var draft=ResourceLoader.load("user://high-actual-authoring.draft.res")
 var ppath:="user://high-prepared-audit.prepared-draft.res"
 var base:Dictionary=draft.get_meta("plan")
 var survey:Dictionary=draft.get_meta("survey")
 var high:Vector3=base.required.continue[0]
 var low:Vector3=survey.unassigned.spawn[0]
 var old_lite:=HOW.lite
 for lite in [false,true]:
  HOW.lite=lite
  var prepared=ResourceLoader.load(ppath,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
  var plan:=base.duplicate(true)
  plan.schema=2;plan.generation="prepared-high:"+prepared.get_meta(PREP.META).identity.fingerprint
  plan.source_sha=FileAccess.get_sha256(ppath)
  plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
  plan.native_route_certificate=true;plan.admission_owner_verified=true
  var active:={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":low,"requires_here":false},{"slot":2,"at":high,"requires_here":true}],"pins":[],"cameras":[]}
  var built:=SPLIT.compose(prepared,plan,active)
  check(not built.is_empty(),"actual original quality append accepted "+str(lite))
  if built.is_empty():quit(2);return
  var land:Node3D=built.root
  var rt=land.get_meta("cell_stream")
  var holder:=land.get_node("OriginalBowlScatterResident")
  var things:=land.get_node("Things")
  check(built.append_count==(327 if lite else 818) and built.delta_digest==built.expected_append,"exact original per-quality append all present")
  check(built.overlap_pins>0 and rt.initial_keys().size()<343,"original support pin union stays subset")
  check(land.find_children("Things","",true,false).size()==1 and land.find_children("Lawn","",true,false).size()==1,"single original Things and Lawn")
  var seen:=0
  for mesh in holder.find_children("*","MultiMeshInstance3D",true,false):seen+=mesh.multimesh.instance_count
  check(seen>=built.append_count,"all original appended render buffers physically instantiated")
  var ring=load("res://scripts/world/bee_bowl.gd").rock(prepared.land().skin())
  world.add_child(land);world.add_child(ring)
  for i in 600:
   if rt.initial_ready():break
   await physics_frame
  check(rt.initial_ready(),"native selected high geometry and original decor certified")
  check(PhysicsServer3D.body_get_shape_count(things.get_rid())==things._next_shape_index,"original appended and base scatter collision registered once")
  var hit:=world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(high+Vector3.UP*2.5,high-Vector3.UP*2.5,1))
  check(not hit.is_empty() and hit.position.distance_to(high)<.025,"actual upper checkpoint floor parity")
  print("HIGH BOWL actual quality lite=",lite," appended=",built.append_count," support cells=",built.overlap_pins," physical initial=",rt.initial_keys().size(),"/343 skyline=",rt._far.size()," original Tree collision shapes=",things._next_shape_index," seen visual instance refs=",seen)
  land.queue_free();ring.queue_free();await spin(4)
 HOW.lite=old_lite
 print("HIGH BOWL scope ",good,"/",good+bad)
 world.queue_free();await process_frame;quit(int(bad>0))
