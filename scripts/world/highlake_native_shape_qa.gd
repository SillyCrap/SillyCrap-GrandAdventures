extends RefCounted
## Source observation only. Exact authored immutable shape geometry,
## transforms, filters and stable relative source hierarchy. Dynamic
## originals keep their native relative shapes, not a frozen tick pose.
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
static func _digest(v:Variant)->String:
 var c:=HashingContext.new();c.start(HashingContext.HASH_SHA256);c.update(var_to_bytes(v));return c.finish().hex_encode()
static func capture(root:Node3D)->Dictionary:
 if not is_instance_valid(root):return {}
 var out:Array=[]
 if not _walk(root,Transform3D.IDENTITY,[],false,out) or out.is_empty():return {}
 return {"count":out.size(),"sha":_digest(out)}
static func _walk(n:Node3D,at:Transform3D,path:Array,dynamic:bool,rows:Array)->bool:
 dynamic=dynamic or n is AnimatableBody3D or n is RigidBody3D or n is CharacterBody3D
 if n is CollisionShape3D:
  if n.shape==null:return false
  var parent=n.get_parent()
  if not parent is CollisionObject3D:return false
  var values:Dictionary={}
  for p in n.shape.get_property_list():
   var key:String=p.name
   if not p.usage&PROPERTY_USAGE_STORAGE or key.begins_with("resource_") or key.begins_with("metadata/") or key in ["script"]:continue
   var v:Variant=n.shape.get(key)
   if not BAKE.pure(v):return false
   values[key]=v
  rows.append([path,("" if String(n.name).begins_with("@") else String(n.name)),parent.get_class(),parent.collision_layer,parent.collision_mask,n.shape.get_class(),_digest(values),n.transform if dynamic else at,n.disabled,dynamic])
 var i:=0
 for child in n.get_children():
  if child is Node3D:
   var key:=path.duplicate();key.append(i)
   if not _walk(child,at*child.transform,key,dynamic,rows):return false
  i+=1
 return true
