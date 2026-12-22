extends SceneTree
## Native assembled Main survey of the existing Honey Bog wax workshop.
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for i in 30:await physics_frame
 var bog=game.level.valley.bog
 var house:Node3D=bog.get_node("WillowBankHamlet/WaxWeighHouse")
 var space:=root.world_3d.direct_space_state
 print("BOG WORKSHOP origin ",house.global_position," rotation ",house.rotation.y)
 for z in [-1.5,-.8,-.1,.5,1.0,1.5,2.0,2.5,3.0,3.5,4.0,4.5,5.0]:
  for x in [-1.65,-1.1,-.55,0.,.55,1.1,1.65]:
   var p:=house.to_global(Vector3(x,0,z))
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.1,p-Vector3.UP*3.5,1))
   if hit.is_empty():continue
   var f:Vector3=house.to_local(hit.position)
   var q:=PhysicsShapeQueryParameters3D.new();var shape:=CapsuleShape3D.new();shape.radius=.24;shape.height=.75;q.shape=shape
   q.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.48);q.collision_mask=1|(1<<22)
   var obstacles:Array=[]
   for col in space.intersect_shape(q,10):
    if col.collider!=hit.collider:obstacles.append(String(col.collider.name))
   print("BOG SITE ",Vector2(x,z)," y=",f.y," normal ",hit.normal.y," ",hit.collider.get_path()," obstacles ",obstacles)
 # Save exact cropped terrain and house transform for native visual render.
 var terrain=game.level.terrain
 var file:=FileAccess.open("/tmp/bog-workshop-terrain.bin",FileAccess.WRITE)
 file.store_var({"heights":terrain.heights,"w":terrain.w,"d":terrain.d,"floors":terrain.floors,"vertices":terrain.visual_surface_vertices(),"house":house.global_transform})
 file.close()
 game.queue_free();await process_frame;quit()
