extends "res://tests/scary_mansion_scope_qa.gd"
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var high:=Mountain.new();world.add_child(high);high.build()
 var manor=load("res://scripts/scary_mansion.gd").install(world,high)
 var boundary=manor.get_node("RiderWaiteDimensionBoundary")
 var field=manor.get_node("RiderWaiteAnomalyField")
 if boundary.fissures<12 or boundary.crack_points.size()<60 or boundary.stone_chips<10:printerr("RIDER BOUNDARY missing fractures ",boundary.fissures," ",boundary.stone_chips);quit(2);return
 for p:Vector3 in boundary.crack_points:
  var w:Vector3=manor.to_global(p)
  if absf(w.y-high.land_face_y(w.x,w.z)-.045)>.006 or not field._safe(Vector2(p.x,p.z)):printerr("RIDER fissure root failure ",p);quit(3);return
 if not boundary.find_children("*","CollisionObject3D",true,false).is_empty():printerr("RIDER bubble collision must not exist");quit(4);return
 var sphere:MeshInstance3D=boundary.bubble
 # Actual dome must enclose the roof, all four corners and the front wing.
 for p in [Vector3(0,37,0),Vector3(-22,32,-18),Vector3(22,32,18),Vector3(15,17,27),Vector3(-18,0,23)]:
  if ((p-boundary.CENTER)/boundary.RADII).length()>1.:printerr("RIDER incomplete envelope ",p);quit(5);return
 print("RIDER BOUNDARY PASS ",boundary.fissures," branching cracks ",boundary.crack_points.size()," grounded samples ",boundary.stone_chips," seated rock fragments, full roof/wing extent and no collider")
 quit()
