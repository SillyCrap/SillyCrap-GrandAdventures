extends RefCounted
## Freeze existing character assets into actual static stone geometry. This
## uses the imported skin matrices and chosen authored action frame, not an
## active NPC or a second animated skeleton for a decorative sculpture.
static func build(body:Node3D,kind:String,clip:String,phase:float,height:float,max_width:float,stone:Material)->bool:
 var source:=load("res://assets/models/folk/"+kind+".glb") as PackedScene
 if source==null:return false
 var actor:=source.instantiate() as Node3D
 body.add_child(actor)
 var players:=actor.find_children("*","AnimationPlayer",true,false)
 if players.is_empty():
  actor.queue_free();return false
 var animation:AnimationPlayer=players[0]
 if not animation.has_animation(clip):
  actor.queue_free();return false
 animation.play(clip)
 animation.seek(animation.get_animation(clip).length*phase,true)
 animation.advance(0.)
 for sk:Skeleton3D in actor.find_children("*","Skeleton3D",true,false):sk.force_update_all_bone_transforms()
 var shell:=Node3D.new();shell.name="StaticPetrifiedGuest"
 var bounds:=AABB();var first:=true;var total:=0;var movement:=0.
 for item:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
  if item.mesh==null:continue
  var static_mesh:=ArrayMesh.new()
  var skeleton:=item.get_node_or_null(item.skeleton) as Skeleton3D
  var skin:=item.skin
  var matrices:Array[Transform3D]=[]
  if skeleton!=null and skin!=null:
   for j in skin.get_bind_count():
    var index:=skin.get_bind_bone(j)
    if index<0:index=skeleton.find_bone(skin.get_bind_name(j))
    if index<0:
     shell.free();actor.queue_free();return false
    matrices.append(skeleton.get_bone_global_pose(index)*skin.get_bind_pose(j))
  for surface in item.mesh.get_surface_count():
   var arrays:Array=item.mesh.surface_get_arrays(surface)
   var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   if points.is_empty():continue
   if not matrices.is_empty() and arrays[Mesh.ARRAY_BONES]!=null:
    var bone_ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
    var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
    var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
    var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
    var stride:int=bone_ids.size()/points.size()
    if stride<1 or stride>8 or weights.size()!=bone_ids.size():
     shell.free();actor.queue_free();return false
    for i in points.size():
     var old:=points[i];var p:=Vector3.ZERO;var n:=Vector3.ZERO;var t:=Vector3.ZERO
     var sum:=0.
     for j in stride:
      var offset:=i*stride+j;var w:=weights[offset]
      if w<=0.:continue
      var bind:=bone_ids[offset]
      if bind<0 or bind>=matrices.size():
       shell.free();actor.queue_free();return false
      var xf:=matrices[bind];p+=(xf*old)*w
      if not normals.is_empty():n+=(xf.basis*normals[i])*w
      if not tangents.is_empty():t+=(xf.basis*Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2]))*w
      sum+=w
     if sum<.001:continue
     p/=sum
     movement=maxf(movement,old.distance_to(p));points[i]=p
     if not normals.is_empty():normals[i]=n.normalized()
     if not tangents.is_empty():
      t=t.normalized();tangents[i*4]=t.x;tangents[i*4+1]=t.y;tangents[i*4+2]=t.z
    arrays[Mesh.ARRAY_VERTEX]=points
    if not normals.is_empty():arrays[Mesh.ARRAY_NORMAL]=normals
    if not tangents.is_empty():arrays[Mesh.ARRAY_TANGENT]=tangents
    arrays[Mesh.ARRAY_BONES]=null;arrays[Mesh.ARRAY_WEIGHTS]=null
   # The stone shader is triplanar: strip now-unused authored UV/tangent
   # seams, then weld exact duplicate position/normal vertices. The
   # silhouette and hard normal edges remain untouched.
   arrays[Mesh.ARRAY_TEX_UV]=null;arrays[Mesh.ARRAY_TEX_UV2]=null;arrays[Mesh.ARRAY_TANGENT]=null
   var lods:Dictionary={}
   if item.mesh.surface_get_primitive_type(surface)==Mesh.PRIMITIVE_TRIANGLES:
    var temp:=ArrayMesh.new()
    temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var compact:=SurfaceTool.new()
    compact.create_from(temp,0);compact.deindex();compact.index()
    arrays=compact.commit_to_arrays()
    var imported:=ImporterMesh.new()
    imported.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},stone)
    imported.generate_lods(60.,25.,[])
    for level in imported.get_surface_lod_count(0):
     lods[imported.get_surface_lod_size(0,level)]=imported.get_surface_lod_indices(0,level)
   total+=arrays[Mesh.ARRAY_VERTEX].size()
   static_mesh.add_surface_from_arrays(item.mesh.surface_get_primitive_type(surface),arrays,[],lods)
  if static_mesh.get_surface_count()==0:continue
  var figure:=MeshInstance3D.new();figure.mesh=static_mesh;figure.material_override=stone
  figure.transform=Kit._xf_to(item,actor)
  shell.add_child(figure)
  var box:=figure.transform*static_mesh.get_aabb()
  bounds=box if first else bounds.merge(box);first=false
 body.remove_child(actor);actor.queue_free()
 if first or total<1000 or movement<.02 or bounds.size.y<.15:
  shell.free();return false
 var scale_:float=minf(height/bounds.size.y,max_width/maxf(bounds.size.x,bounds.size.z))
 shell.scale=Vector3.ONE*scale_
 shell.position=Vector3(-bounds.get_center().x*scale_,.18-bounds.position.y*scale_,-bounds.get_center().z*scale_)
 shell.set_meta("frozen_kind",kind);shell.set_meta("pose_clip",clip);shell.set_meta("pose_delta",movement)
 shell.set_meta("baked_vertices",total);shell.set_meta("foot_height",.18)
 shell.set_meta("fitted_bounds",Transform3D(shell.basis,shell.position)*bounds)
 body.add_child(shell)
 return true
