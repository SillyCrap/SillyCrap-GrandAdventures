extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 for i in 12:await physics_frame
 var space:=root.world_3d.direct_space_state
 var inst=load("res://scripts/upper_route_checkpoints.gd")
 for x in range(-191,-180):
  for z in [-504.,-503.,-502.5,-501.8,-497.8,-497.,-496.5]:
   var p:=Vector3(x,84.,z)
   var hit:Dictionary=inst._floor_at(space,p,.8)
   if hit.is_empty() or hit.normal.y<.8:continue
   var floor_:Vector3=hit.position
   if not inst._standing_clear(space,floor_):continue
   for direction in [-1.,1.]:
    var pads:PackedVector3Array=inst._seat_pads(space,floor_,{},[Vector2(1.5,.6*direction),Vector2(-1.5,.6*direction),Vector2(-1.5,2.1*direction),Vector2(0.,2.1*direction),Vector2(1.5,2.1*direction)])
    if pads.size()==5:print("WEST HARBOR CHECKPOINT FIT ",floor_," pad dir ",direction," ",pads)
 quit()
