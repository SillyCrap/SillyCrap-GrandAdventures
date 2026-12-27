extends SceneTree
## Actual prepared high land native stream, original grass shader/placement.
## Neither mock bodies nor full Main. No signed package or production bake.
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("FROSTBITE STREAM GRASS ","PASS " if ok else "FAIL ",label)
func run():
 var path:String=OS.get_environment("LAN_STREAM_DRAFTS")
 var draft=load(path.path_join("high-actual-authoring.draft.res"))
 var prepared=load(path.path_join("high-prepared-audit.prepared-draft.res"))
 if not is_instance_valid(draft) or not is_instance_valid(prepared):quit(2);return
 var high=load("res://scripts/high_mountain.gd").new();root.add_child(high)
 high.rock=prepared;high.fine=prepared.h
 high.fine_x=roundi((high.X0-prepared.from.x)/prepared.step);high.fine_z=roundi((high.Z0-prepared.from.y)/prepared.step)
 var pilot=load("res://scripts/frostbite_windgrass.gd").new().build(high);high.add_child(pilot);pilot.set_physics_process(false)
 var centers:Array[Vector3]=[]
 for clump:Vector3 in pilot.CLUMPS:centers.append(Vector3(clump.x,high.land_face_y(clump.x,clump.y),clump.y))
 var active:Dictionary={"schema":1,"host_verified":true,"seats":[],"pins":[],"cameras":[]}
 for i in centers.size():active.seats.append({"slot":i+1,"at":centers[i],"requires_here":true})
 var plan:Dictionary=draft.get_meta("plan").duplicate(true)
 plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true;plan.auto_interest=false;plan.lead_radius=48.;plan.vertical_lead=40.
 var land:Node3D=prepared.build_stream_candidate(plan,active)
 check(is_instance_valid(land),"actual prepared high source runtime")
 if bad:quit(2);return
 high.add_child(land)
 var rt=land.get_meta("cell_stream")
 for i in centers.size():pilot._plant(i,centers[i],55.)
 check(pilot.batches.all(func(n):return n.multimesh==null),"no premature cosmetic planting into cold native cells")
 for i in 600:
  if rt.initial_ready():break
  await physics_frame
 check(rt.initial_ready(),"actual original high native bodies ready at Frostbite clumps")
 if bad:quit(2);return
 var total:=0
 var streamed:Array[PackedVector3Array]=[]
 for i in centers.size():
  pilot._plant(i,centers[i],55.)
  var points:PackedVector3Array=pilot.anchors[i]
  check(points.size()>0 and points.size()<=pilot.MAX_STANDARD,"original high-quality patch "+str(i)+" nonempty "+str(points.size()))
  streamed.append(points.duplicate())
  var all_exact:=true
  for at in points:
   var hit:Dictionary=high.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1))
   if hit.is_empty() or not rt.owns_ready_floor(hit.collider,hit.position) or absf(hit.position.y-at.y-.034)>.15 or float(hit.normal.y)<pilot.NORMAL_LIMIT or not pilot.stays_off_route(Vector2(at.x,at.z)):all_exact=false;break
  check(all_exact,"all patch anchors belong to exact READY native floor and stay off route")
  var original:=points.duplicate()
  pilot.batches[i].multimesh=null;pilot._plant(i,centers[i],55.)
  check(original==pilot.anchors[i],"deterministic original placement after visual rebuild")
  total+=points.size()
 check(pilot.find_children("*","CollisionObject3D",true,false).is_empty(),"grass remains cosmetic and creates no new collision")
 # Original full baked Ground from the identical prepared source, not an
 # approximate proxy or altered normal threshold. The high-LOD design
 # should not change just because native geometry is physically streamed.
 high.remove_child(land);land.queue_free()
 for i in 4:await physics_frame
 var full:Node3D=prepared.build()
 high.add_child(full)
 for i in 4:await physics_frame
 check(is_instance_valid(full.get_node_or_null("Ground")),"original complete baked Land/Ground owner present")
 for i in centers.size():
  pilot.batches[i].multimesh=null
  pilot._plant(i,centers[i],55.)
  check(streamed[i]==pilot.anchors[i],"exact original full/streamed patch "+str(i)+" anchor parity count "+str(streamed[i].size())+" vs "+str(pilot.anchors[i].size()))
 print("FROSTBITE STREAM GRASS total ",total," anchor instances; QA ",good,"/",good+bad)
 high.queue_free();await process_frame;quit(int(bad>0))
