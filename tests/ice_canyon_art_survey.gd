extends SceneTree
## Read the native assembled Main terrain and actual canyon arch geometry.
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 20:await physics_frame
 var level=game.level;var terrain=level.terrain
 var chosen:MeshInstance3D
 for n in level.get_children():
  if n is StaticBody3D and absf(n.position.z+88.)<.02 and n.position.y>20.:
   for item in n.find_children("*","MeshInstance3D",true,false):
    if item.mesh!=null and item.mesh.get_aabb().size.x>20.:chosen=item;break
 if chosen==null:printerr("ICE native arch absent");quit(2);return
 var arr:Array=chosen.mesh.surface_get_arrays(0)
 var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var min_y:=INF;var near:int=0
 for v in points:
  var at:=chosen.to_global(v)
  if absf(at.x)<2.7:
   min_y=minf(min_y,at.y);near+=1
 print("ICE ARCH actual ",chosen.get_path()," vertices ",points.size()," centerline underside ",min_y," sampled ",near)
 var file:=FileAccess.open("/tmp/ice-canyon-native-terrain.bin",FileAccess.WRITE)
 file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices(),"arch_transform":chosen.global_transform,"arch_arrays":arr})
 file.close()
 game.queue_free();await process_frame;quit(0)
