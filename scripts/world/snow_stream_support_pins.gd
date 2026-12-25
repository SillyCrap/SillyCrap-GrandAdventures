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
