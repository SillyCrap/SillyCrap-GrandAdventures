extends RefCounted
## Full original HighMountain publication only. Three authenticated
## ordinary loose visual snow source instances, no tree or collision edit.
## Original source buffers and per-instance indices are not re-created.
const ROOT:="res://assets/models/dungeons/weaver_summit_treads/"
const TARGETS:Dictionary={
 321:"[X: (-0.824441, -0.113329, -0.279228), Y: (-0.13098, 0.867267, 0.034735), Z: (0.271396, 0.074289, -0.831469), O: (28.56209, 20.68841, -247.1274)]",
 325:"[X: (0.131191, -0.047671, 0.674028), Y: (-0.099519, 0.677763, 0.067305), Z: (-0.668343, -0.110279, 0.122285), O: (28.20936, 20.85222, -249.9997)]",
 431:"[X: (1.656934, -0.268532, -0.666873), Y: (0.465801, 1.677195, 0.481983), Z: (0.547593, -0.614141, 1.607866), O: (22.30307, 21.71086, -254.3897)]",
}
## (The UV and most of the colour aren't compared: they only tell land_snow.gdshader how to draw the snow, and that may change. drawn_like() hands the current ones on.)
static func same_original(mesh:Mesh,old:Mesh)->bool:
 if mesh==null or old==null or mesh.get_surface_count()!=old.get_surface_count():return false
 for i in mesh.get_surface_count():
  var a:=mesh.surface_get_arrays(i);var b:=old.surface_get_arrays(i)
  for field:int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX]:
   if a[field]!=b[field]:return false
  if not same_height(a[Mesh.ARRAY_COLOR],b[Mesh.ARRAY_COLOR]):return false
 return true
## Of its colour only the green is the snow's shape (how high up); the rest is free for dress.gd to say how the ground lies under it.
static func same_height(a:PackedColorArray,b:PackedColorArray)->bool:
 if a.size()!=b.size():return false
 for i in a.size():
  if a[i].g8!=b[i].g8:return false
 return true
static func valid_derived(old:Mesh,mesh:Mesh)->bool:
 if old==null or mesh==null or old.get_surface_count()!=mesh.get_surface_count():return false
 for i in old.get_surface_count():
  var a:=old.surface_get_arrays(i);var b:=mesh.surface_get_arrays(i)
  if a[Mesh.ARRAY_VERTEX].size()!=b[Mesh.ARRAY_VERTEX].size():return false
  if a[Mesh.ARRAY_INDEX]!=b[Mesh.ARRAY_INDEX] or not same_height(a[Mesh.ARRAY_COLOR],b[Mesh.ARRAY_COLOR]):return false
 return true
static func drawn_like(mesh:Mesh,derived:Mesh)->Mesh:
 const HOW:Array[int]=[Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR]
 var same:=true
 for i in mesh.get_surface_count():
  for field:int in HOW:same=same and mesh.surface_get_arrays(i)[field]==derived.surface_get_arrays(i)[field]
 if same:return derived
 var out:=ArrayMesh.new()
 for i in derived.get_surface_count():
  var a:=derived.surface_get_arrays(i)
  for field:int in HOW:a[field]=mesh.surface_get_arrays(i)[field]
  out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);out.surface_set_material(i,derived.surface_get_material(i))
 return out
static func authored(id:int,profile:String,mesh:Mesh)->Mesh:
 var old:=load(ROOT+"summit_tread_%s_original_%d.res"%[profile,id]) as Mesh
 if not same_original(mesh,old):return null
 var derived:=load(ROOT+"summit_tread_%s_edited_%d.res"%[profile,id]) as Mesh
 return drawn_like(mesh,derived) if valid_derived(old,derived) else null
## Validate all three original exact source pose + original high/plain
## mesh bytes and original publication rows before altering any batch.
## get_mesh(kind, variant, plain) returns the actual existing source mesh.
static func plan(all:Array,sown:Dictionary,get_mesh:Callable)->Dictionary:
 var out:Dictionary={};var seen:Dictionary={}
 for k:Dictionary in all:
  if not k.get("loose",false) or not k.has("plain") or not k.name in ["snow bank","drift"] or not sown.has(k.name):continue
  for q:Array in sown[k.name]:
   if q.size()!=3 or q[1].size()!=q[2].size()*20:return {}
   for item:Array in q[2]:
    for id:int in TARGETS:
     if str(item[0])!=TARGETS[id]:continue
     if seen.has(id):return {}
     var high:=authored(id,"high",get_mesh.call(k,q[0],false))
     var low:=authored(id,"plain",get_mesh.call(k,q[0],true))
     if high==null or low==null:return {}
     seen[id]=true;out[TARGETS[id]]={"id":id,"kind":k.name,"high":high,"plain":low}
 return out if seen.size()==TARGETS.size() else {}
## Pure source-buffer split. Every non-target 20-float row is bit-exact.
## Original target row remains at its existing stable slot, with only
## its 3x3 render basis zeroed; original position/color/custom bytes stay.
## Replacement uses the untouched original 20-float row, not renderer
## readback (unavailable in headless and unnecessary in all backends).
static func batch(kind:String,source:PackedFloat32Array,where:Array,plan_:Dictionary)->Dictionary:
 if plan_.is_empty() or source.size()!=where.size()*20:return {}
 var hidden:PackedFloat32Array=source.duplicate();var edits:Dictionary={}
 for i:int in where.size():
  var wanted:Dictionary=plan_.get(str(where[i][0]),{})
  if wanted.is_empty() or wanted.kind!=kind:continue
  var original:=source.slice(i*20,i*20+20)
  edits[i]={"id":wanted.id,"high":wanted.high,"plain":wanted.plain,"original":original}
  for offset:int in [0,1,2,4,5,6,8,9,10]:hidden[i*20+offset]=0.
 if edits.is_empty():return {}
 return {"buffer":hidden,"edits":edits}
static func copy_visual(root:Node3D,old:MultiMeshInstance3D,mesh:Mesh,row:PackedFloat32Array,id:int)->MultiMesh:
 var fresh:=MultiMesh.new();fresh.transform_format=MultiMesh.TRANSFORM_3D;fresh.use_colors=true;fresh.use_custom_data=true;fresh.mesh=mesh;fresh.instance_count=1;fresh.buffer=row;fresh.custom_aabb=old.multimesh.custom_aabb
 var node:=old.duplicate(0) as MultiMeshInstance3D;node.multimesh=fresh;node.custom_aabb=old.custom_aabb;node.name="AuthoredSummitTread%d_%s"%[id,old.name];root.add_child(node)
 return fresh
