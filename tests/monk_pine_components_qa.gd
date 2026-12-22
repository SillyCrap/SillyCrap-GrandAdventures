extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
 var kit=load("res://scripts/monk_pine_components.gd")
 for kind in ["pines","pine_clump"]:
  var parts:Array=kit.parts(kind);var total:=0
  for p in parts:
   total+=p.triangles
   print("PINE COMPONENT ",kind," root=",p.center," contacts=",p.contacts.size()," triangles=",p.triangles," height=",p.height)
   if p.contacts.is_empty() or p.lods.size()<2 or absf(p.mesh.get_aabb().position.y)>.001:quit(1);return
  if total!=(5656 if kind=="pines" else 7412) or parts.size()!=(4 if kind=="pines" else 2):quit(2);return
  var mesh:Mesh=kit.detailed(kind,0)
  if mesh.get_surface_count()!=2:print("missing sprigs ",kind);quit(3);return
  var a=mesh.surface_get_arrays(1)
  print("DETAIL ",kind," additional triangles=",a[Mesh.ARRAY_INDEX].size()/3)
  if a[Mesh.ARRAY_INDEX].size()/3>100:quit(4);return
 quit()
