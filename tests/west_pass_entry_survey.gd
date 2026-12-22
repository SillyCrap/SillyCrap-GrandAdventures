extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 20:await physics_frame
 var t=game.level.terrain
 var space:=root.world_3d.direct_space_state
 var exclude:Array[RID]=[]
 for p in game.players:exclude.append(p.pet.get_rid())
 print("WEST ENTRY survey x -32 to -9 (step .75), z -16 to 10; . clear / # solid / ^ steep/no floor")
 var points:Array=[]
 for z in range(-16,11):
  var line:=""
  for i in 32:
   var x:float=-32.+i*.75
   var h:float=t.ground_y(x,float(z))
   # near the authored plaza, use actual top floor rather than the lower terrain sample
   if x>=-18. and z>=-14 and z<=16:h=maxf(h,0.)
   var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,h+1.8,z),Vector3(x,h-2.0,z),1,exclude)
   var hit:=space.intersect_ray(ray)
   if hit.is_empty() or hit.normal.y<.60:
    line+="^";continue
   var floor:Vector3=hit.position
   var q:=PhysicsShapeQueryParameters3D.new();var shape:=CapsuleShape3D.new();shape.radius=.36;shape.height=1.24;q.shape=shape
   q.transform=Transform3D(Basis.IDENTITY,floor+Vector3.UP*.66);q.collision_mask=1|(1<<22);q.exclude=exclude
   var blockers:Array=[]
   for col in space.intersect_shape(q,10):
    if col.collider!=hit.collider: blockers.append(String(col.collider.get_path()))
   var building:bool=str(hit.collider.get_path()).contains("Market_") and not str(hit.collider.get_path()).contains("Floor")
   if building or not blockers.is_empty():
    line+="#"
   else:
    line+=".";points.append([x,z,floor.y,hit.normal.y])
  print("%+3d "%z,line)
 var f:=FileAccess.open("/tmp/west-pass-entry-grid.json",FileAccess.WRITE);f.store_string(JSON.stringify(points));f.close()
 for n in game.level.get_children():
  if "Market_" in str(n.name):
   print("MARKET ",n.name," ",n.position)
 game.queue_free();await process_frame;quit()
