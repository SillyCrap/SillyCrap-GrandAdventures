extends SceneTree
const M:=preload("res://scripts/high_lake_market_plan.gd")
const L:=preload("res://scripts/high_lake_landform.gd")
var game
func _initialize()->void:run.call_deferred()
func ground(pos:Vector3)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*1.15,pos-Vector3.UP*9.,1)
 return game.level.get_world_3d().direct_space_state.intersect_ray(q)
func points()->Array:
 var line:Array=load("res://scripts/alf_farm.gd").ROUTE.duplicate();line.reverse()
 line[0]=Vector3(191.,115.10,-629.75)
 for p:Vector3 in load("res://scripts/high_mountain.gd").TRAIL:
  if p.y<=-650. and p.y>=-765.:line.append(Vector3(p.x,p.z,p.y))
 line.append_array(M.SOUTH_JOIN[0].slice(0,3))
 line.append_array(M.rounded_join(M.SOUTH_JOIN[0].slice(3)))
 var street:Array=M.sidewalk(0)
 for i in range(0,street.size(),2):line.append(street[i])
 if line.back()!=street.back():line.append(street.back())
 var join:Array=M.SOUTH_JOIN[1].duplicate();join.reverse();line.append_array(join)
 for z:float in [-799.,-805.,-812.,-819.,-827.,-835.]:line.append(Vector3(L.bridge_center_x(z),L.BRIDGE_SOUTH.y,z))
 var compact:Array=[line[0]]
 for i in range(1,line.size()-1):
  var prev:Vector3=compact.back();var p:Vector3=line[i];var next:Vector3=line[i+1]
  if p.distance_to(prev)<.025:continue
  # Remove redundant collinear spline samples, not rounded bends. This
  # retains the actual curve within 15cm and exercises the same path.
  if prev.distance_to(next)<4.0 and p.distance_to(Geometry3D.get_closest_point_to_segment(p,prev,next))<.15:continue
  compact.append(p)
 compact.append(line.back())
 var result:Array=[]
 for i in compact.size()-1:
  var a:Vector3=compact[i];var b:Vector3=compact[i+1]
  var n:=maxi(1,ceili(a.distance_to(b)/(8.0 if a.x> -44. and a.z> -755. and b.z> -755. else 3.1)))
  for k in n:result.append(a.lerp(b,float(k)/n))
 result.append(compact.back())
 return result
func walk(p,waypoints:Array,label:String)->bool:
 for at:Vector3 in waypoints:
  var hit:=ground(at)
  if hit.is_empty():print("NO FLOOR ",at);return false
  var target:Vector3=hit.position
  var best:=INF;var progress:=0
  for frame in 900:
   await physics_frame
   var d:Vector3=(target-p.position).slide(Vector3.UP)
   if d.length()<.50 and p.is_on_floor() and absf(p.position.y-target.y)<1.85:
    p.forced={"move":Vector3.ZERO};print(label," reached ",target);break
   p.forced={"move":d.normalized()*clampf(d.length()*.67,.29,1.)}
   if d.length()<best-.025:best=d.length();progress=frame
   if frame-progress>95 or frame==899:
    print(label," STALL target=",target," pos=",p.position," vel=",p.velocity," frozen=",p.frozen," floor=",p.is_on_floor()," floor_normal=",p.get_floor_normal()," rag=",p.rig.ragdolling)
    for j in p.get_slide_collision_count():var c=p.get_slide_collision(j); print("CONTACT ",c.get_collider().get_path()," normal=",c.get_normal()," pos=",c.get_position())
    var trial:=KinematicCollision3D.new()
    if p.test_move(p.global_transform,d.normalized()*.12,trial):print("TEST BLOCK ",trial.get_collider()," normal=",trial.get_normal())
    return false
 return true
func run()->void:
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true;root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0)
 for i in 12:await physics_frame
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 var route:=points()
 var return_only:=OS.get_cmdline_user_args().has("--p1-return")
 var p2_only:=OS.get_cmdline_user_args().has("--p2-only")
 print("ROUTE count=",route.size())
 for k in range(1 if p2_only else 0,2):
  var p=pets[k];var other=pets[1-k]
  other.position=Vector3(6,1,2);other.velocity=Vector3.ZERO;other.forced={"move":Vector3.ZERO}
  var skip_outbound:=return_only and k==0
  var at:Vector3=route[-1] if skip_outbound else route[0]
  var hit:=ground(at);p.position=hit.position+Vector3.UP*.15;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
  for i in 12:await physics_frame
  if not skip_outbound and not await walk(p,route,"P%d outbound"%(k+1)):quit(1);return
  var reverse:=route.duplicate();reverse.reverse()
  if not await walk(p,reverse,"P%d return"%(k+1)):quit(2);return
 print("ALF TO GREAT WALL verified P2 both directions" if p2_only else ("ALF TO GREAT WALL verified P1 return and P2 both directions" if return_only else "ALF TO GREAT WALL verified both real Pets both directions"))
 game.queue_free();await process_frame;quit()
