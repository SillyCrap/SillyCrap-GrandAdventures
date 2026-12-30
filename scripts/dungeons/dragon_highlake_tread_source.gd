extends RefCounted
## Exact four original loose visual snow/drift source instances. No terrain,
## original collision, tree or source neighbor alteration.
const ORIGINAL:=preload("res://scripts/dungeons/weaver_summit_tread_source.gd")
const ROOT:="res://assets/models/dungeons/dragon_highlake_tread/"
const TARGETS:Dictionary={
 5521:"[X: (0.58725, 0.559711, -1.332014), Y: (0.076269, 1.423822, 0.631914), Z: (1.442817, -0.303076, 0.508748), O: (109.364, 169.391, -864.5164)]",
 5522:"[X: (1.103168, 0.288132, -0.412342), Y: (-0.20898, 1.166532, 0.256038), Z: (0.457573, -0.161889, 1.111055), O: (115.2559, 170.2964, -864.8898)]",
 5523:"[X: (0.296449, 0.233856, -1.07792), Y: (-0.060799, 1.117941, 0.225817), Z: (1.101319, -0.001232, 0.302617), O: (117.2359, 169.8784, -862.0186)]",
 5524:"[X: (-0.58382, -0.318757, 0.507351), Y: (-0.265026, 0.772685, 0.18049), Z: (-0.537376, -0.03477, -0.640215), O: (114.9141, 169.2896, -861.5228)]",
}
static func plan(all:Array,sown:Dictionary,get_mesh:Callable)->Dictionary:
 var out:Dictionary={};var matched:Dictionary={}
 for k:Dictionary in all:
  if not k.name in ["drift","snow bank"] or not k.get("loose",false) or not k.has("plain") or not sown.has(k.name):continue
  for q:Array in sown[k.name]:
   if q.size()!=3 or q[1].size()!=q[2].size()*20:return {}
   for item:Array in q[2]:
    var id:=0
    for candidate:int in TARGETS:
     if str(item[0])==TARGETS[candidate]:id=candidate;break
    if id==0:continue
    if matched.has(id) or (k.name=="drift")!=(id==5521):return {}
    var prefix:="drift_" if id==5521 else "bank_"+str(id)+"_"
    var high:Mesh=get_mesh.call(k,q[0],false);var plain:Mesh=get_mesh.call(k,q[0],true)
    var high_original:=load(ROOT+prefix+"high_original.res") as Mesh;var plain_original:=load(ROOT+prefix+"plain_original.res") as Mesh
    var high_edit:=load(ROOT+prefix+"high_edited.res") as Mesh;var plain_edit:=load(ROOT+prefix+"plain_edited.res") as Mesh
    if not ORIGINAL.same_original(high,high_original) or not ORIGINAL.same_original(plain,plain_original):return {}
    if not ORIGINAL.valid_derived(high,high_edit) or not ORIGINAL.valid_derived(plain,plain_edit):return {}
    out[TARGETS[id]]={"id":id,"kind":k.name,"high":ORIGINAL.drawn_like(high,high_edit),"plain":ORIGINAL.drawn_like(plain,plain_edit)};matched[id]=true
 return out if matched.size()==TARGETS.size() else {}
