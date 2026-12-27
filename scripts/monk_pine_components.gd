extends RefCounted
## Split the existing textured kit into its actual disconnected tree/bush
## components. Each distinct root can then be seated on the local terrain
## independently; no artificial base plane underneath a whole cluster.
static var cache:Dictionary={}
static var detail_cache:Dictionary={}
static var needle_material:ShaderMaterial
static func find_root(parent:PackedInt32Array,x:int)->int:
 while parent[x]!=x:x=parent[x]
 return x
static func merge(parent:PackedInt32Array,a:int,b:int)->void:
 var ar:=find_root(parent,a);var br:=find_root(parent,b)
 if ar!=br:parent[br]=ar
static func parts(kind:String)->Array:
 if cache.has(kind):return cache[kind]
 if Terrain.GROVES.has(kind):cache[kind]=grown(kind);return cache[kind]
 var kit:Array=Terrain.kit_mesh(kind)
 if kit.is_empty():return []
 var source:Mesh=kit[0]
 var output:Array=[]
 # Both original winter foliage kit meshes are one textured surface.
 if source.get_surface_count()!=1:return []
 var arrays:Array=source.surface_get_arrays(0)
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 if indices.is_empty():return []
 var parent:=PackedInt32Array();parent.resize(vertices.size())
 var welded:Dictionary={}
 for i in vertices.size():
  parent[i]=i
  var key:=Vector3i((vertices[i]*10000.).round())
  if welded.has(key):merge(parent,i,int(welded[key]))
  else:welded[key]=i
 for i in range(0,indices.size(),3):
  merge(parent,indices[i],indices[i+1]);merge(parent,indices[i],indices[i+2])
 # Preserve the imported mesh's native simplification index lists.
 # Godot's serialized ArrayMesh surface stores alternating error values
 # and packed indices. Fall back to public ImporterMesh if unavailable.
 var source_lods:Dictionary={}
 var raw_surfaces:Variant=source.get("_surfaces")
 if raw_surfaces is Array and not raw_surfaces.is_empty():
  var raw:Dictionary=raw_surfaces[0]
  var raw_lods:Array=raw.get("lods",[])
  var stride:int=raw.index_data.size()/maxi(1,raw.index_count)
  if stride in [2,4]:
   for j in range(0,raw_lods.size()-1,2):
    if not raw_lods[j+1] is PackedByteArray:continue
    var data:PackedByteArray=raw_lods[j+1];var list:=PackedInt32Array()
    for b in range(0,data.size(),stride):
     list.append(data.decode_u16(b) if stride==2 else data.decode_u32(b))
    source_lods[float(raw_lods[j])]=list
 var groups:Dictionary={}
 for i in range(0,indices.size(),3):
  var key:=find_root(parent,indices[i])
  if not groups.has(key):groups[key]=PackedInt32Array()
  groups[key].append(indices[i]);groups[key].append(indices[i+1]);groups[key].append(indices[i+2])
 for key in groups:
  var old:PackedInt32Array=groups[key]
  var unique:Dictionary={}
  var min_y:=INF;var max_y:=-INF
  for i in old:
   unique[i]=true;min_y=minf(min_y,vertices[i].y);max_y=maxf(max_y,vertices[i].y)
  var roots:Array[Vector3]=[]
  var center:=Vector3.ZERO
  var tol:=maxf(.012,(max_y-min_y)*.048)
  for i in unique:
   if vertices[i].y<min_y+tol:
    roots.append(vertices[i]);center+=vertices[i]
  if roots.is_empty():continue
  center/=float(roots.size());center.y=min_y
  # Retain actual UVs, normal and tangent data for the original art.
  var remap:Dictionary={};var ix:=PackedInt32Array()
  var v:=PackedVector3Array();var n:=PackedVector3Array();var uv:=PackedVector2Array()
  var tang:=PackedFloat32Array();var col:=PackedColorArray();var uv2:=PackedVector2Array()
  for i in old:
   if not remap.has(i):
    remap[i]=v.size();v.append(vertices[i]-center)
    if arrays[Mesh.ARRAY_NORMAL]!=null:n.append(arrays[Mesh.ARRAY_NORMAL][i])
    if arrays[Mesh.ARRAY_TEX_UV]!=null:uv.append(arrays[Mesh.ARRAY_TEX_UV][i])
    if arrays[Mesh.ARRAY_TEX_UV2]!=null:uv2.append(arrays[Mesh.ARRAY_TEX_UV2][i])
    if arrays[Mesh.ARRAY_COLOR]!=null:col.append(arrays[Mesh.ARRAY_COLOR][i])
    if arrays[Mesh.ARRAY_TANGENT]!=null:
     for j in 4:tang.append(arrays[Mesh.ARRAY_TANGENT][4*i+j])
   ix.append(remap[i])
  var a:Array=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_INDEX]=ix
  if not n.is_empty():a[Mesh.ARRAY_NORMAL]=n
  if not uv.is_empty():a[Mesh.ARRAY_TEX_UV]=uv
  if not uv2.is_empty():a[Mesh.ARRAY_TEX_UV2]=uv2
  if not tang.is_empty():a[Mesh.ARRAY_TANGENT]=tang
  if not col.is_empty():a[Mesh.ARRAY_COLOR]=col
  var lods:Dictionary={}
  for threshold in source_lods:
   var entries:PackedInt32Array=source_lods[threshold];var subset:=PackedInt32Array()
   for i in range(0,entries.size(),3):
    var va:=entries[i];var vb:=entries[i+1];var vc:=entries[i+2]
    if remap.has(va) and remap.has(vb) and remap.has(vc):subset.append(remap[va]);subset.append(remap[vb]);subset.append(remap[vc])
   if not subset.is_empty():lods[threshold]=subset
  if lods.size()<2:
   lods.clear()
   var imported:=ImporterMesh.new()
   imported.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},source.surface_get_material(0))
   imported.generate_lods(60.,25.,[])
   for i in imported.get_surface_lod_count(0):
    lods[imported.get_surface_lod_size(0,i)]=imported.get_surface_lod_indices(0,i)
  var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods);m.surface_set_material(0,source.surface_get_material(0))
  var samples:Array[Vector3]=[]
  # Test every unique native low vertex (including separate trunk toes
  # in the fused component). No assumed flat ground at the bounding box.
  var contact_keys:Dictionary={}
  for p in roots:
   var offset:=p-center
   var contact_key:=Vector3i((offset*10000.).round())
   if not contact_keys.has(contact_key):samples.append(offset);contact_keys[contact_key]=true
  var radius:=0.
  for p in v:radius=maxf(radius,Vector2(p.x,p.z).length())
  m.resource_name="%s_component_%d"%[kind,output.size()]
  output.append({"mesh":m,"center":center,"contacts":samples,"radius":radius,"triangles":ix.size()/3,"height":max_y-min_y,"lods":lods})
 output.sort_custom(func(a,b):return a.height>b.height)
 cache[kind]=output
 return output

## The grown pines (scripts/land/plants.gd): every tree of the clump by itself, standing on its own roots.
static func grown(kind:String)->Array:
 var output:Array=[]
 for tree in Terrain.GROVES[kind][0]:
  var high:float=tree[2];var m:ArrayMesh=preload("res://scripts/land/plants.gd").grove([[tree[0],Vector3.ZERO,high]],Terrain.GROVES[kind][1],true)
  var samples:Array[Vector3]=[]
  for i in 6:samples.append(Vector3(cos(i*TAU/6.),0.,sin(i*TAU/6.))*high*.035)
  m.resource_name="%s_component_%d"%[kind,output.size()]
  output.append({"mesh":m,"center":tree[1],"contacts":samples,"radius":high*.27,"triangles":m.surface_get_array_index_len(0)/3,"height":high,"lods":{}})
 output.sort_custom(func(a,b):return a.height>b.height)
 return output

## Actual small textured individual needle sprigs grow out of proven green
## triangle centers on tall branches. The underlying original art stays
## intact. No large crossed planes pretending to be an entire tree.
static func detailed(kind:String,component:int)->Mesh:
 var id:="%s_%d"%[kind,component]
 if detail_cache.has(id):return detail_cache[id]
 var part=parts(kind)[component]
 var base:Mesh=part.mesh
 var a:Array=base.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var mat:=base.surface_get_material(0) as StandardMaterial3D
 if mat==null or mat.albedo_texture==null:return base
 var im:=mat.albedo_texture.get_image()
 if im==null:return base
 if im.is_compressed():im.decompress()
 var r:=RandomNumberGenerator.new();r.seed=821+component*351
 var centers:Array=[];var tris:Array=[]
 for j in range(0,ix.size(),3):tris.append(j)
 # Deterministic random ordering without touching the game RNG.
 for j in range(tris.size()-1,0,-1):
  var k:=r.randi_range(0,j);var tmp=tris[k];tris[k]=tris[j];tris[j]=tmp
 var detail:=SurfaceTool.new();detail.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count:=0
 for j:int in tris:
  var ia:=ix[j];var ib:=ix[j+1];var ic:=ix[j+2]
  var p:Vector3=(v[ia]+v[ib]+v[ic])/3.
  var tex:Vector2=(uv[ia]+uv[ib]+uv[ic])/3.
  var c:=im.get_pixel(clampi(int(fposmod(tex.x,1.)*im.get_width()),0,im.get_width()-1),clampi(int(fposmod(tex.y,1.)*im.get_height()),0,im.get_height()-1))
  var normal:Vector3=(normals[ia]+normals[ib]+normals[ic]).normalized()
  if p.y<part.height*.14 or p.y>part.height*.91 or normal.y>.32 or normal.y<-.84:continue
  if c.g<c.r*1.19 or c.g<c.b*1.08 or c.g>.59 or c.g<.13:continue
  var spaced:=true
  for q in centers:
   if p.distance_to(q)<.074:spaced=false;break
  if not spaced:continue
  centers.append(p)
  var out:=Vector3(normal.x,0.,normal.z).normalized()
  if out.length()<.05:continue
  var to:=p+out*r.randf_range(.029,.047)+Vector3.UP*r.randf_range(-.012,.020)
  var start:=p-normal*.009
  _detail_card(detail,start,to,r.randf_range(.010,.017),r,normal)
  count+=1
  if count>=45:break
 if count==0:return base
 if needle_material==null:
  var shader:=Shader.new()
  shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D sprig : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 n;
void vertex(){n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){vec4 t=texture(sprig,UV);ALBEDO=t.rgb*COLOR.rgb;ALPHA=t.a;ALPHA_SCISSOR_THRESHOLD=.29;NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n),0.)).xyz);ROUGHNESS=.98;SPECULAR=0.;}
"""
  needle_material=ShaderMaterial.new();needle_material.shader=shader
  needle_material.set_shader_parameter("sprig",load("res://assets/shared/world_detail/monk_snow_sprig.webp"))
 detail.set_material(needle_material);detail.index()
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],part.lods);mesh.surface_set_material(0,mat)
 var detail_arrays:=detail.commit_to_arrays()
 var full:PackedInt32Array=detail_arrays[Mesh.ARRAY_INDEX]
 var half:=PackedInt32Array()
 for i in range(0,full.size(),12):
  for j in range(i,mini(i+6,full.size())):half.append(full[j])
 var far:=full.slice(0,mini(6,full.size()))
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,detail_arrays,[],{.045:half,.18:far})
 mesh.surface_set_material(1,needle_material)
 mesh.resource_name="%s_grounded_needles"%id
 detail_cache[id]=mesh
 return mesh

static func _detail_card(st:SurfaceTool,start:Vector3,end:Vector3,w:float,r:RandomNumberGenerator,n:Vector3)->void:
 var axis:=(end-start).normalized()
 var side:=Vector3.UP.cross(axis).normalized()
 if side.length()<.1:side=Vector3.RIGHT
 var soft:=(n+Vector3.UP*.60).normalized()
 var roll:=r.randf_range(-.54,.55)
 side=side.rotated(axis,roll)
 var snowy:=r.randf()<.18
 var lo:=.502 if snowy else .002
 var hi:=.998 if snowy else .498
 var color:=Color(.92,.97,.87).lerp(Color(1.08,1.09,.95),r.randf())
 var a:=start-side*w;var b:=start+side*w;var c:=end-side*w;var d:=end+side*w
 var points:=[a,b,c,b,d,c]
 var uv:=[Vector2(lo,1),Vector2(hi,1),Vector2(lo,0),Vector2(hi,1),Vector2(hi,0),Vector2(lo,0)]
 for i in 6:
  st.set_normal(soft);st.set_color(color);st.set_uv(uv[i]);st.add_vertex(points[i])

## Plant the audited real native mesh parts at their actual world roots.
## Preserve the authored random stream, position and height. The one
## fused clump is retained only on a close-to-level seat; a single actual
## original tree replaces a fused clump where its foot envelope can't fit.
## The forest grew across the existing old scenic highway because the city
## loop distance did not include that road. Preserve its authored 3.4m
## half-width plus a little clearance from each exact placed source crown/
## shrub footprint. Conservative horizontal AABB radius, build-time only;
## no terrain, collision, source mesh or random stream changes.
static func highway_clear(plan:Script,mesh:Mesh,tf:Transform3D)->bool:
 var box:=tf*mesh.get_aabb()
 var center:=Vector2(box.get_center().x,box.get_center().z)
 var reach:=Vector2(box.size.x,box.size.z).length()*.5
 return plan._road_distance(center)>=3.4+reach+.15

static func plant(grove:Node3D,ground:Node,plan:Script,kind:String,candidates:Array,shrine:Vector3,records:Array,enable_detail:=true)->Dictionary:
 var kit:Array=Terrain.kit_mesh(kind)
 var parts_:Array=parts(kind)
 var buckets:Dictionary={}
 var stats:Dictionary={"accepted":0,"rejected":0,"highway_rejected":0,"replaced_fused":0,"detailed":0,"triangles":0,"max_burial":0.,"old_contact_samples":0,"old_float_contacts":0,"old_max_float":0.}
 if parts_.is_empty():return stats
 var source_scale:float=kit[1]
 var detail_slots:=0
 for i in candidates.size():
  var entry:Array=candidates[i];var base:Vector3=entry[0]
  var scale_:float=source_scale*entry[1]
  var rot:=Basis(Vector3.UP,float(entry[2]))
  for k in parts_.size():
   var part:Dictionary=parts_[k]
   var root_xz:Vector3=base+rot*(Vector3(part.center.x,0.,part.center.z)*scale_)
   var p:=Vector2(root_xz.x,root_xz.z)
   var old_y:float=base.y+(part.center.y-(kit[0] as Mesh).get_aabb().position.y)*scale_-.05
   for oq:Vector3 in part.contacts:
    var op:=rot*(oq*scale_)
    var gap:float=old_y+op.y-ground.land_face_y(p.x+op.x,p.y+op.z)
    stats.old_contact_samples+=1
    if gap>.05:stats.old_float_contacts+=1
    stats.old_max_float=maxf(stats.old_max_float,gap)
   var near:float=plan.nearest(p).x
   var reserved:bool=plan.forest_reserved(p)
   if reserved or p.distance_to(Vector2(shrine.x,shrine.z))<4.8 or p.distance_to(Vector2(-54.,-453.))<4.3:
    stats.rejected+=1;continue
   # Keep the actual path, shoulders and low branches from overlapping.
   # Tree upper canopy may overhang at height, but shrubs and roots
   # never touch the walking corridor.
   var radius:float=part.radius*scale_
   var min_clear:=2.0+radius*(.56 if part.height>.30 else .86)
   if near<maxf(2.65,min_clear):
    stats.rejected+=1;continue
   var source_kind:=kind;var source_part:=k;var plant_scale:=scale_
   var support:=_seat(ground,p,rot,part,plant_scale)
   # One imported fused clump contains multiple inseparable roots. On
   # too-steep terrain reuse a tall single tree instead, same root and
   # comparable height, fewer triangles rather than invisible support.
   if support.burial>.43 and kind=="pine_clump" and part.height<.75 and part.contacts.size()>18:
    var single:Dictionary=parts("pines")[0]
    plant_scale=scale_*float(part.height)/float(single.height)
    part=single;source_kind="pines";source_part=0
    support=_seat(ground,p,rot,part,plant_scale)
    stats.replaced_fused+=1
   if support.burial>.59:
    stats.rejected+=1;continue
   var detail:bool=enable_detail and part.height*plant_scale>3.0 and near<8.0 and (i+k)%3==0 and detail_slots<42
   var mesh:Mesh=detailed(source_kind,source_part) if detail else part.mesh
   if detail and mesh.get_surface_count()>1:detail_slots+=1
   else:detail=false
   var origin:=Vector3(p.x,support.y,p.y)
   var placed:=Transform3D(rot.scaled(Vector3.ONE*plant_scale),origin)
   # Consume the original detail slot even for a clipped tree, preserving
   # every surviving tree's source/detail assignment and transform.
   if not highway_clear(plan,mesh,placed):
    stats.rejected+=1;stats.highway_rejected+=1;continue
   if detail:stats.detailed+=1
   var id:="%s_%d_%s"%[source_kind,source_part,"needles" if detail else "stock"]
   if not buckets.has(id):buckets[id]={"mesh":mesh,"transforms":[]}
   buckets[id].transforms.append(placed)
   stats.accepted+=1
   stats.triangles+=part.triangles+(90 if detail else 0)
   stats.max_burial=maxf(stats.max_burial,support.burial)
   records.append({"kind":kind,"part":source_part,"source":source_kind,"root":origin,"scale":plant_scale,"basis":rot,"contacts":part.contacts,"burial":support.burial,"path_distance":near,"radius":part.radius*plant_scale,"detail":detail})
 for id in buckets:
  var m:Mesh=buckets[id].mesh
  var xfs:Array=buckets[id].transforms
  # Frustum cull local grove patches, instead of a whole-world batch.
  preload("res://scripts/pine_render_chunks.gd").add_to(grove,m,xfs,"%s_%s"%[kind,id],48.)
 return stats

static func _seat(ground:Node,p:Vector2,rot:Basis,part:Dictionary,s:float)->Dictionary:
 var low:=INF;var high:=-INF
 for q:Vector3 in part.contacts:
  var offset:=rot*(q*s)
  var y:float=ground.land_face_y(p.x+offset.x,p.y+offset.z)-offset.y
  low=minf(low,y);high=maxf(high,y)
 # Ensure each actual bottom vertex is touching or slightly submerged.
 # Contacts are sampled from the real mesh base, not its AABB center.
 return {"y":low-.035,"burial":high-low+.035}
