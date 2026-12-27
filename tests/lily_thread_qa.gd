extends SceneTree
var STOCK:Script
var BOG:Script
var LIQ:Script
var pass_n:=0
var fail_n:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 print("LILY THREAD ", "PASS " if ok else "FAIL ",label)
 pass_n+=int(ok);fail_n+=int(not ok)
func order()->Dictionary:
 return {"level":BOG.LAND.HONEY,"patches":BOG.PADS,"big":BOG.BIG_PADS,"free":func(_p):return 9.0,"seed":6}
func construct(script:Script):
 return script.new().build(order())
func digest(pads:Node3D)->String:
 var rows:Array=[]
 for n in pads.get_children():
  if n is MultiMeshInstance3D:
   var mm:MultiMesh=n.multimesh
   var placements:Array=[]
   for i in mm.instance_count:
    placements.append([mm.get_instance_transform(i),mm.get_instance_custom_data(i)])
   rows.append([n.name,n.transform,n.visibility_range_end,n.cast_shadow,mm.mesh.surface_get_arrays(0),placements,n.material_override.shader.resource_path])
  else:
   var c=n.get_child(0) as CollisionShape3D
   var m=n.get_child(1) as MeshInstance3D
   rows.append([n.transform,n.home,n.turn,c.transform,c.shape.radius,c.shape.height,m.transform,m.visibility_range_end,m.mesh.surface_get_arrays(0),m.material_override.shader.resource_path,m.material_override.get_shader_parameter("rides")])
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(rows));return h.finish().hex_encode()
func materials(pads:Node3D)->Array[ShaderMaterial]:
 var out:Array[ShaderMaterial]=[]
 for n in pads.get_children():
  var m:ShaderMaterial
  if n is MultiMeshInstance3D:m=n.material_override
  else:m=n.get_child(1).material_override
  if not out.has(m):out.append(m)
 return out
func run():
 STOCK=load("res://scripts/liquid/lily_pads.gd");BOG=load("res://scripts/honey_bog.gd");LIQ=load("res://scripts/liquid/liquid.gd")
 var s:Script=load(OS.get_environment("LILY_CANDIDATE"))
 check(s!=null and s.can_instantiate(),"actual staged candidate parses")
 if fail_n:quit(1);return
 LIQ.one();await process_frame
 var normal:Node3D=construct(STOCK);root.add_child(normal);await physics_frame
 var original:=digest(normal)
 var nbig:int=normal.big.size();var nleaves:int=normal.leaves.size()
 var mats:=materials(normal)
 check(nbig==BOG.BIG_PADS.size() and nleaves>80,"original authored 8 big pads and 14 patch orders; common deterministic clearance")
 normal.queue_free();await process_frame
 for m in mats:LIQ._told.erase(m)
 var passes:=0
 var material_ok:=true
 var floor_ok:=true
 var all_worker_detached:=true
 var max_ms:=0.0
 for turn in 24:
  var existing:int=LIQ._told.size()
  var t:=Thread.new()
  check(t.start(construct.bind(s))==OK,"start detached actual Lily builder "+str(turn))
  var start:=Time.get_ticks_usec()
  while t.is_alive():
   # Real Liquid main-thread ring update concurrent with actual detached build.
   LIQ.ring(Vector3(-167.0,BOG.LAND.HONEY,-80.0),.05)
   await process_frame
  max_ms=maxf(max_ms,float(Time.get_ticks_usec()-start)/1000.)
  var built:Node3D=t.wait_to_finish()
  if LIQ._told.size()!=existing:all_worker_detached=false
  if digest(built)==original and built.big.size()==nbig and built.leaves.size()==nleaves:passes+=1
  var bm:=materials(built)
  if not bm.all(func(m):return not LIQ._told.has(m)):material_ok=false
  root.add_child(built)
  await physics_frame;await physics_frame
  if not bm.all(func(m):return LIQ._told.has(m)):material_ok=false
  var seen:Dictionary={}
  for b in built.big:
   var m:ShaderMaterial=b.get_child(1).material_override
   if seen.has(m.get_instance_id()) or m.get_shader_parameter("rides")!=0.:material_ok=false
   seen[m.get_instance_id()]=true
   var at:Vector3=b.global_position
   var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP)
   var hit:Dictionary=b.get_world_3d().direct_space_state.intersect_ray(query)
   if hit.get("collider")!=b:floor_ok=false
  built.queue_free();await process_frame
  for m in bm:LIQ._told.erase(m)
 check(passes==24,"all 24 real worker builds preserve original exact meshes, transforms, placements, rides and bodies")
 check(all_worker_detached and material_ok,"detached construction never mutates live material registry; each original big pad has private rides=0 material; all attach on main")
 check(floor_ok,"all 192 original native big pad collider ray hits")
 print("LILY THREAD original digest ",original," leaves ",nleaves," max worker wall ms ",max_ms," QA ",pass_n,"/",pass_n+fail_n)
 quit(int(fail_n>0))
