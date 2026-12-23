extends SceneTree
## The Monk Forest's pines one by one: each on its own roots, with plainer selves for further off.
func _initialize()->void:run.call_deferred()
func run()->void:
 var kit=load("res://scripts/monk_pine_components.gd")
 for kind in ["pines","pine_clump"]:
  var parts:Array=kit.parts(kind)
  if parts.size()!=load("res://scripts/terrain.gd").GROVES[kind][0].size():print("wrong number of trees ",kind);quit(2);return
  for p in parts:
   var box:AABB=p.mesh.get_aabb();var levels:Array=p.mesh.get("_surfaces")[0].get("lods",[])
   print("PINE COMPONENT ",kind," root=",p.center," contacts=",p.contacts.size()," triangles=",p.triangles," levels=",levels.size()/2," height=",p.height," box=",box)
   if p.contacts.is_empty() or levels.size()/2<2 or box.end.y<p.height*.85 or box.position.y<-p.height*.15 or box.position.y>0. or p.triangles>4000:quit(1);return
 quit()
