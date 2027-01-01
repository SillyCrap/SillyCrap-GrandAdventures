extends "res://scripts/land/bound_scatter_runtime.gd"
## Original special snow draw path; source QA or sealed native owner only. Never changes original physics,
## row order, original transforms/snow or normal production scatter.
const DRAGON=preload("res://scripts/dungeons/dragon_highlake_tread_source.gd")
const TREAD=preload("res://scripts/dungeons/weaver_summit_tread_source.gd")
# The exact target poses are independently validated below by DRAGON.plan.
const TARGET_ORIGINS=[Vector3(109.364,169.391,-864.5164),Vector3(115.2559,170.2964,-864.8898),Vector3(117.2359,169.8784,-862.0186),Vector3(114.9141,169.2896,-861.5228)]
var _treads:Dictionary={}
var _tread_rows:Dictionary={}
func setup_treads(data)->bool:
 if not _runtime_data_allowed() or not _treads.is_empty():return false
 var found:Dictionary={}
 for index in data.scatter_descriptors().size():
  var desc:Dictionary=data.scatter_descriptors()[index]
  if not TARGET_ORIGINS.any(func(p):return desc.origin_bounds.grow(.02).has_point(p)):continue
  var rows:Array=data.raw_scatter(index)
  if rows.is_empty():return false
  for j in rows.size():
   var row:Array=rows[j]
   if not row[0] in ["drift","snow bank"]:continue
   for item in row[2][2]:
    if not String(str(item[0])) in DRAGON.TARGETS.values():continue
    if not found.has(row[0]):found[row[0]]=[]
    # A target-bearing complete original row is retained once, no reroll.
    if not found[row[0]].has(row[2]):found[row[0]].append(row[2])
    for id in _rows:
     var source:Dictionary=_footprints.descriptor(id)
     if source.location==[index,j]:_tread_rows[id]=true
 var get_mesh:=func(k:Dictionary,variant:int,plain:bool):return DRESS.meshes(_land,k,plain)[variant]
 _treads=DRAGON.plan(_all,found,get_mesh)
 return _treads.size()==DRAGON.TARGETS.size() and not _tread_rows.is_empty()

func _publish(key:String,detached:=false)->void:
 if not _tread_rows.has(key):super._publish(key,detached);return
 var row:Dictionary=_rows[key]
 if row.state!=BatchState.MISSING:return
 var source:=_source_row(key)
 if source.is_empty():row.state=BatchState.FAILED;return
 var holder:=Node3D.new();holder.name="ScatterBatch";holder.set_meta("scatter_batch_id",key)
 add_child(holder,true)
 DRESS.put_batch(_land,holder,_things,row.kind,source,_paint(row.kind),row.bounds,_treads)
 if is_instance_valid(row.proxy):row.proxy.hide();row.proxy.queue_free();row.proxy=null
 row.shape_count=_things._next_shape_index;row.state=BatchState.PREPARED if detached else BatchState.ATTACHED
 _retire_visual_index(key);row.frame=Engine.get_physics_frames()
 if not detached:_attaching[key]=true

func _make_proxy(key:String)->void:
 if not _tread_rows.has(key):super._make_proxy(key);return
 var row:Dictionary=_rows[key]
 if row.state!=BatchState.MISSING or is_instance_valid(row.proxy):return
 var source:=_source_row(key)
 if source.is_empty():row.state=BatchState.FAILED;return
 var split:=TREAD.batch(row.kind.name,source[1],source[2],_treads)
 if split.is_empty() or row.kind.has("speck") or not row.kind.has("plain"):row.state=BatchState.FAILED;return
 var holder:=Node3D.new();holder.name="ScatterFar";add_child(holder,true)
 var q:Array=[source[0],split.buffer,source[2]]
 DRESS.put_far_proxy(_land,holder,row.kind,q,_paint(row.kind),row.bounds)
 var proxy:=holder.get_child(0) as MultiMeshInstance3D
 if proxy==null:holder.queue_free();row.state=BatchState.FAILED;return
 for ix in split.edits:
  var edit:Dictionary=split.edits[ix]
  TREAD.copy_visual(holder,proxy,edit.plain,edit.original,edit.id)
 row.proxy=holder;_retire_visual_index(key)
