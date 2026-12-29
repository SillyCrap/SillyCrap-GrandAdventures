extends SceneTree
## Exact immutable original source publication, genuine native row/mesh
## references and original loose-snow lifecycle. No headless renderer
## readback claims; source original 20-float buffer bytes are the contract.
const PUB:=preload("res://scripts/dungeons/weaver_summit_tread_source.gd")
const DRAGON:=preload("res://scripts/dungeons/dragon_highlake_tread_source.gd")
var source:Resource
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
 passed+=int(ok);failed+=int(not ok);print("SUMMIT+DRAGON TREAD PUBLICATION ","PASS " if ok else "FAIL ",label);return ok
func profile(lite:bool)->void:
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=lite;var dress=load("res://scripts/land/dress.gd");var model=source.land();var all:Array=dress.chosen(model);var land:=Node3D.new();root.add_child(land);var things=dress.make_things(model,land)
 var plan:=PUB.plan(all,source.strewn,func(k:Dictionary,variant:int,plain:bool):return dress.meshes(model,k,plain)[variant]);var msg:="lite" if lite else "standard"
 var dragon:=DRAGON.plan(all,source.strewn,func(k:Dictionary,variant:int,plain:bool):return dress.meshes(model,k,plain)[variant])
 check(plan.size()==3 and dragon.size()==4,msg+" independent Weaver3 and Dragon4 exact original high/plain source mesh sets validated atomically")
 for key in dragon:plan[key]=dragon[key]
 check(DRAGON.plan(all,source.strewn,func(_k:Dictionary,_variant:int,_plain:bool):return null).is_empty(),msg+" Dragon changed or absent original source mesh independently rejects before any publication")
 check(PUB.plan(all,source.strewn,func(_k:Dictionary,_variant:int,_plain:bool):return null).is_empty(),msg+" changed or absent original source mesh fails closed before any publication")
 var targets:=0;var immutable:=true;var other_rows:=true;var target_rows:=true;var source_bounds:=true;var native_snow:=true;var before_size:=0;var original_other_done:=false
 for k:Dictionary in all:
  if not k.get("loose",false) or not source.strewn.has(k.name):continue
  for q:Array in source.strewn[k.name]:
   var old_buffer:PackedFloat32Array=q[1].duplicate();var split:=PUB.batch(k.name,q[1],q[2],plan);var edited:bool=not split.is_empty()
   if not edited and original_other_done:continue
   if not edited:original_other_done=true
   if edited:
    targets+=split.edits.size();immutable=immutable and q[1]==old_buffer and split.buffer.size()==q[1].size()
    for i:int in q[2].size():
     var original:=old_buffer.slice(i*20,i*20+20);var pub:PackedFloat32Array=split.buffer.slice(i*20,i*20+20)
     if split.edits.has(i):
      immutable=immutable and split.edits[i].original==original
      for j:int in 20:immutable=immutable and (pub[j]==0. if j in [0,1,2,4,5,6,8,9,10] else pub[j]==original[j])
     else:immutable=immutable and pub==original
   var start_index:int=things.list.size();dress.put_batch(model,land,things,k,q,dress.material(model,k),AABB(),plan)
   before_size+=q[2].size();immutable=immutable and q[1]==old_buffer
   var high:Mesh=dress.meshes(model,k,false)[q[0]];var plain:Mesh=dress.meshes(model,k,true)[q[0]]
   var full_bounds:AABB=fine.multimesh_lod_bounds([plain] if lite else [high,plain],q[1])
   for i:int in q[2].size():
    var row:Array=things.list[start_index+i];var orig:Array=q[2][i]
    if not edited or not split.edits.has(i):
     other_rows=other_rows and row[3]==i and row[4]==orig[0] and row[5]==orig[1] and row[1].mesh==(plain if lite else high) and row[1].instance_count==q[2].size()
     if not lite:other_rows=other_rows and row[2]!=null and row[2].mesh==plain
     continue
    var edit:Dictionary=split.edits[i]
    target_rows=target_rows and row[3]==0 and row[4]==orig[0] and row[5]==orig[1] and row[1].mesh==(edit.plain if lite else edit.high) and row[1].instance_count==1
    target_rows=target_rows and (row[2]==null if lite else row[2]!=null and row[2].mesh==edit.plain and row[2].instance_count==1)
    for mm:MultiMesh in [row[1],row[2]]:
     if mm==null:continue
     source_bounds=source_bounds and mm.custom_aabb.is_equal_approx(full_bounds)
     var found:=false
     for node:Node in land.get_children():
      if node is MultiMeshInstance3D and node.multimesh==mm and node.name.begins_with("AuthoredSummitTread"):
       found=true;source_bounds=source_bounds and node.custom_aabb.is_equal_approx(full_bounds)
     source_bounds=source_bounds and found
    var old_index:int=start_index+i;things._size(row,.55);things._white(row,.20)
    native_snow=native_snow and is_equal_approx(things.list[old_index][7],.55) and is_equal_approx(things.list[old_index][8],.20) and things.list[old_index][3]==0 and things.list[old_index][4]==orig[0]
 check(targets==7,msg+" exact seven original source buffers split; no changes to prior Weaver source mesh rows")
 check(immutable,msg+" immutable complete original bytes, untouched every non-target 20-float row, exact replacement original bytes")
 check(things.list.size()==before_size and other_rows and original_other_done,msg+" original native Things record ordering, indices and neighbor mesh references unchanged")
 check(target_rows,msg+" exact per-target native derived mesh references, high/plain variant and same original source transform/snow")
 check(source_bounds,msg+" original exact common native LOD bounds retained for each replacement, including single lite mode")
 check(native_snow,msg+" actual original Things size/white calls retain source record and update only replacement references")
 check(things.get_shape_owners().size()==0,msg+" native loose snow never receives collider")
 land.queue_free();await physics_frame;await physics_frame
func run()->void:
 source=load("res://assets/land/high_mountain.res");source.ours();await profile(false);await profile(true)
 print("SUMMIT+DRAGON TREAD PUBLICATION SUMMARY ",passed,"/",passed+failed)
 source.set("_land",null);source=null;finish.call_deferred()
func finish()->void:
 for i in 6:await physics_frame
 quit(int(failed>0))
