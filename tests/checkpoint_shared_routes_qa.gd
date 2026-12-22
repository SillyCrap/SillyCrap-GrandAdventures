extends SceneTree
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var failed:=false
func _initialize()->void:call_deferred("run")
func _floor(p:Vector2,h:float)->Vector3:
 var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,h+1.0,p.y),Vector3(p.x,h-1.5,p.y),1)
 var hit:=space.intersect_ray(q)
 if hit.is_empty() or hit.normal.y<.78:return Vector3.INF
 var capsule:=CapsuleShape3D.new();capsule.radius=.55;capsule.height=1.65
 var shape:=PhysicsShapeQueryParameters3D.new();shape.shape=capsule;shape.collision_mask=1
 shape.transform.origin=hit.position+Vector3.UP*.87
 if not space.intersect_shape(shape,1).is_empty():return Vector3.INF
 return hit.position

func _route(a:Vector3,b:Vector3)->Array[Vector3]:
 var step:=.65
 var lo:=Vector2(minf(a.x,b.x)-9.,minf(a.z,b.z)-9.)
 var hi:=Vector2(maxf(a.x,b.x)+9.,maxf(a.z,b.z)+9.)
 var sz:=Vector2i(ceil((hi.x-lo.x)/step),ceil((hi.y-lo.y)/step))
 var points:Dictionary={};var nav:=AStarGrid2D.new();nav.region=Rect2i(Vector2i.ZERO,sz);nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;nav.update()
 var start:=Vector2i(-1,-1);var end:=start;var da:=INF;var db:=INF
 for j in sz.y:
  for i in sz.x:
   var id:=Vector2i(i,j);var q:=lo+Vector2(id)*step
   var p:=_floor(q,a.y)
   if not p.is_finite():nav.set_point_solid(id);continue
   points[id]=p
   var d:=Vector2(p.x,p.z).distance_to(Vector2(a.x,a.z))
   if d<da:da=d;start=id
   d=Vector2(p.x,p.z).distance_to(Vector2(b.x,b.z))
   if d<db:db=d;end=id
 if da>1.0 or db>1.0:return []
 var path:Array[Vector3]=[]
 for id in nav.get_id_path(start,end):path.append(points[id])
 return path

func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for n in game.folk.all:n.set_played(true)
 game.level.town_ext.sky.next_straggle=INF
 for p in game.powerups:p.visible=false;p.gone_until=INF;p.set_deferred("monitoring",false)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var state=root.get_node("Game");var fires:Dictionary={}
 for f in game.level.campfires:fires[String(f.get_meta("checkpoint_site",""))]=f
 print("SHARED CHECKPOINT ACTUAL COUNT ",game.level.campfires.size()," unique ",fires.size())
 for old_id in state.SHARED_CHECKPOINT_CENTERS:
  var row:Array=state.SHARED_CHECKPOINT_CENTERS[old_id]
  if fires.has(old_id) or not fires.has(row[1]):printerr("Missing sharing ",old_id);quit(1);return
  var fire=fires[row[1]]
  for slot in range(1,6):
   state.set_checkpoint(row[0],slot)
   if state.checkpoint_spawn_for(slot).distance_to(fire.seat_pads[slot-1])>.005:printerr("Lost saved center ",old_id,slot);quit(1);return
  var a:Vector3=row[0]-Vector3.UP*.5
  var b:Vector3=fire.seat_pads[3]-Vector3.UP
  var route:=_route(a,b)
  if route.size()<2:printerr("No walkable connection ",old_id);quit(2);return
  for pet in pets:
   pet.revive(route[0]+Vector3.UP*.13)
   pet.forced={"move":Vector3.ZERO}
   for i in 10:await physics_frame
   for i in range(1,route.size()):
    var dst:Vector3=route[i];var arrived:=false
    for f in 130:
     var delta:Vector3=(dst-pet.global_position).slide(Vector3.UP)
     if delta.length()<.30:arrived=true;break
     pet.forced={"move":delta.normalized()*clampf(delta.length()*.9,.25,1.)}
     await physics_frame
    if not arrived:printerr("Shared checkpoint stalled ",old_id," ",pet.char_name," ",pet.global_position," -> ",dst);quit(3);return
   pet.forced={}
   for i in 3:await physics_frame
   if state.checkpoint_for(state.input_slot(pet.prefix)).distance_to(fire.checkpoint_position())>.1:printerr("Did not save retained checkpoint ",old_id);quit(4);return
   print("SHARED CHECKPOINT WALK PASS ",old_id," ",pet.char_name," ",route.size())
   pet.revive(Vector3(0.,0.,20.))
 print("SHARED CHECKPOINTS PASS 3 aliases and all five historical seats")
 quit()
