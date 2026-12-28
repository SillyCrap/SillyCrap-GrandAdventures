extends SceneTree
func _initialize():run.call_deferred()
func run():
 var scene:PackedScene=load("res://dungeons/dragon_kings_vault.tscn")
 var m:Node3D=scene.instantiate();root.add_child(m)
 for i in 5:await physics_frame
 var rows:Array[String]=[]
 for node:CollisionObject3D in m.find_children("*","CollisionObject3D",true,false):
  if node.collision_layer==0:continue
  for sid:int in node.get_shape_owners():
   for i:int in node.shape_owner_get_shape_count(sid):
    var shape:Shape3D=node.shape_owner_get_shape(sid,i)
    var tr:Transform3D=node.global_transform*node.shape_owner_get_transform(sid)
    var val=""
    if shape is BoxShape3D:val=str(shape.size)
    elif shape is CapsuleShape3D:val=str(shape.radius)+":"+str(shape.height)
    else:val=shape.get_class()
    rows.append(str(node.get_class())+"|"+str(node.collision_layer)+"|"+str(node.collision_mask)+"|"+str(tr)+"|"+val)
 rows.sort()
 for row in rows:print("COLLISION ",row)
 print("COLLISION COUNT ",rows.size())
 quit()
