extends SceneTree
func _initialize()->void:
 var hall=load("res://assets/models/hive/rock_hall.res")
 var down=load("res://assets/models/hive/rock_down.res")
 var s:=Vector3(1.12,1.04,1.33)
 var xf:=Transform3D(Basis.IDENTITY.scaled(s),Vector3(2.45,-12.1,26.12))
 var protect:=AABB(Vector3(-20,-.30,-4.5),Vector3(41,5.6,41.0))
 for resource in [hall,down]:
  var blocks:Array=resource.get_meta("blocks")
  print(resource.resource_path," transformed")
  for idx:int in range(blocks.size()):
   var mesh:Mesh=blocks[idx];var hit:int=0
   if not (xf*mesh.get_aabb()).intersects(protect):continue
   var a:=mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ind:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for k:int in range(0,ind.size(),3):
    var triangle:=AABB(xf*v[ind[k]],Vector3.ZERO).expand(xf*v[ind[k+1]]).expand(xf*v[ind[k+2]])
    if triangle.intersects(protect):hit+=1
   print(" block ",idx," ",xf*mesh.get_aabb()," coarse intersect ",hit)
 quit()
