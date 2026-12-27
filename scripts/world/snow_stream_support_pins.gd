extends RefCounted
## Original eager snow encounter director chooses its regional stretch
## before any player approaches. Preserve all candidate/jitter native
## terrain and exact intersecting decor at startup, not RNG or retry edits.
const CELL=preload("res://scripts/land/cell_stream.gd")
const SCATTER=preload("res://scripts/land/scatter_batch_stream.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const SKIN=preload("res://scripts/land/skin.gd")

static func rectangles(stretches:Dictionary)->Array[Rect2]:
 var out:Array[Rect2]=[]
 for zone in stretches:
  for row in stretches[zone]:
   var box:Rect2=row.bounds
   var axis:Vector2=row.axis.normalized()
   var a:=Rect2(box.position+axis*row.jitter.x,box.size)
   var b:=Rect2(box.position+axis*row.jitter.y,box.size)
   # Actual director validates both boundaries ±1.5m, clearance capsules
   # and complete approach/formation. Keep 3m original support envelope.
   out.append(box.merge(a).merge(b).grow(3.0))
 return out

static func _rect(box:AABB)->Rect2:
 return Rect2(box.position.x,box.position.z,box.size.x,box.size.z)

static func _hits(box:AABB,rects:Array)->bool:
 for rect in rects:
  if rect.intersects(_rect(box),true):return true
 return false

static func _refuse(reason:String)->Dictionary:
 if "--cache-release-smoke" in OS.get_cmdline_user_args() or "--startup-profile" in OS.get_cmdline_user_args():
  printerr("WORLD STREAM PREFLIGHT snow support: "+reason)
 return {"ok":false}

static func apply(bake:Resource,plan:Dictionary,active:Dictionary,rects:Array,permit:RefCounted=null)->Dictionary:
 if rects.is_empty():return {"ok":true,"active":active,"keys":PackedStringArray(),"batches":PackedStringArray()}
 var runtime:=CELL.new()
 var land=bake.land()
 if not runtime.configure(plan.generation,bake.cells,land.skin(),SKIN.CELL*bake.step,plan.grid_keys,permit):
  runtime.free();return _refuse("actual cell configure rejected")
 var scatter:=SCATTER.new()
 if not scatter.configure(land,bake.strewn,runtime,DRESS.chosen(land)):
  runtime.free();scatter.free();return _refuse("exact scatter configure rejected")
 var wanted:={}
 var batches:=PackedStringArray()
 for key in runtime.ids():
  if _hits(runtime.bounds(key),rects):wanted[key]=true
 for key in scatter._rows:
  var row:Dictionary=scatter._rows[key]
  if _hits(row.bounds,rects):
   batches.append(key)
   for dep in row.deps:wanted[dep]=true
 var result:=active.duplicate(true)
 var keys:=PackedStringArray(wanted.keys());keys.sort();batches.sort()
 for key in keys:
  var suffix:=String(key).trim_prefix(String(plan.generation)+":")
  var rays:Variant=plan.probes.get(suffix,[])
  if not rays is Array or rays.is_empty():runtime.free();scatter.free();return _refuse("missing original support face probe")
  var at:Vector3=(rays[0][0]+rays[0][1])*.5
  result.pins.append({"reason":"actual eager snow window support "+suffix,"at":at,"requires_here":true,"registration_only":true})
 runtime.free();scatter.free()
 return {"ok":true,"active":result,"keys":keys,"batches":batches}

## Actual live owner path: use exactly the same conservative XZ envelope as
## the previous eager preflight, and its original complete batch dependencies.
## No detached reconfiguration, duplicated material, or physics publication.
static func live_requirements(runtime:Node3D,rects:Array)->Dictionary:
 if not is_instance_valid(runtime) or not is_instance_valid(runtime.scatter_stream):return {"ok":false}
 var scatter:Node3D=runtime.scatter_stream
 var wanted:Dictionary={}
 var batches:Dictionary={}
 for rect:Rect2 in rects:
  var p:=Vector3(rect.get_center().x,0.,rect.get_center().y)
  var radius:=rect.size.length()*.5+.01
  for key in runtime.interested(p,radius):
   if _hits(runtime.bounds(key),[rect]):wanted[key]=true
  for key in scatter._near_rows(p,radius):
   var row:Dictionary=scatter._rows[key]
   if not _hits(row.bounds,[rect]):continue
   batches[key]=true
   for dep in row.deps:wanted[dep]=true
 var keys:=PackedStringArray(wanted.keys());keys.sort()
 var batch_keys:=PackedStringArray(batches.keys());batch_keys.sort()
 return {"ok":true,"keys":keys,"batches":batch_keys}

static func live_request_ready(runtime:Node3D,required:Dictionary)->bool:
 if not required.get("ok",false) or not is_instance_valid(runtime) or not is_instance_valid(runtime.scatter_stream):return false
 var keys:PackedStringArray=required.keys
 runtime.request_cell_keys(keys)
 var ready:=true
 for key in keys:
  if runtime.state(key)!=CELL.CellState.READY:ready=false
 # Exact batch request consumes original batch keys only, with the actual
 # native Things readiness barrier and original terrain dependencies.
 var scatter:Node3D=runtime.scatter_stream
 return scatter.request_batch_keys(required.batches) and ready

static func supports_live_requests()->bool:
 var probe:=SCATTER.new()
 var ok:=probe.has_method("request_batch_keys")
 probe.free()
 return ok
