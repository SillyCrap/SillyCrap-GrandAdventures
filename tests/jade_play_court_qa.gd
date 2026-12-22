extends SceneTree
## Actual Main: north gate, all four walk-in halls, inn alley and forest return.
var game
var space:PhysicsDirectSpaceState3D
var pets:Array=[]
var respawns:Dictionary={}
func _initialize()->void:call_deferred("run")
func floor_at(p:Vector3)->Vector3:
 var exclude:Array[RID]=[]
 for pet in pets:exclude.append(pet.get_rid())
 for i in 12:
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.25,p-Vector3.UP*3.0,1,exclude)
  var h:=space.intersect_ray(ray)
  if h.is_empty():return Vector3.INF
  if h.collider is StaticBody3D:return h.position
  exclude.append(h.collider.get_rid())
 return Vector3.INF
func walk(p:CharacterBody3D,dest:Vector3,index:int)->bool:
 var last:=0;var best:=INF;var prev:=p.global_position
 for frame in 400:
  var delta:Vector3=(dest-p.global_position).slide(Vector3.UP)
  if delta.length()<.30 and absf(p.global_position.y-dest.y)<.65:
   p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":delta.normalized()*clampf(delta.length()*.9,.25,1.)}
  await physics_frame
  if p.global_position.distance_to(prev)>2.1 or respawns[p]!=0 or p.has_meta("passing"):
   printerr("JADE PLAY COURT unintended transfer ",p.char_name," ",prev," -> ",p.global_position);return false
  prev=p.global_position
  if delta.length()<best-.02:best=delta.length();last=frame
  if frame-last>120:break
 var hits:Array=[]
 for j in p.get_slide_collision_count():
  var c:=p.get_slide_collision(j)
  hits.append([c.get_collider().get_path(),c.get_normal(),c.get_position()])
 printerr("JADE PLAY COURT STALL ",p.char_name," index ",index," at ",p.global_position," goal ",dest," ",hits)
 return false
func link(result:Array[Vector3],a:Vector3,b:Vector3)->bool:
 var n:=maxi(1,ceili(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))/.95))
 for i in range(1,n+1):
  var q:=a.lerp(b,float(i)/n);var at:=floor_at(q)
  if not at.is_finite():printerr("JADE PLAY COURT no floor ",q);return false
  result.append(at)
 return true

func run()->void:
 seed(42)
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while not game.is_processing() or game.pause==null:await process_frame
 game.start(1,0)
 for n in game.folk.all:n.set_played(true)
 game.level.town_ext.sky.next_straggle=INF
 for pu in game.powerups:pu.visible=false;pu.gone_until=INF;pu.set_deferred("monitoring",false)
 for i in 35:await physics_frame
 pets=[game.player(1).pet,game.player(2).pet];space=root.world_3d.direct_space_state
 var court=game.level.valley.get_node_or_null("JadeHoneyPlayCourt")
 if not is_instance_valid(court):printerr("Missing court");quit(2);return
 # Main street, slide approach, climb and descend, watchtower entry and
 # walk through its open shelter, then return to the cliff steps street.
 var route:Array[Vector3]=[
 Vector3(-119.,-32.,-64.),Vector3(-113.,-32.,-62.),Vector3(-105.,-32.,-61.8),
 Vector3(-104.6,-32.,-65.0),Vector3(-104.6,-32.,-71.9),Vector3(-109.5,-32.,-72.45),
 Vector3(-109.5,-32.,-72.1),Vector3(-109.5,-31.24,-69.45),Vector3(-109.5,-31.24,-68.35),Vector3(-109.5,-32.,-65.75),
 Vector3(-109.5,-32.,-64.8),Vector3(-104.9,-32.,-64.8),Vector3(-101.8,-32.,-64.8),court.tower_entry,
 Vector3(-101.8,court.deck_y,-67.2),Vector3(-101.8,court.deck_y,-69.1),Vector3(-101.8,court.deck_y,-70.4),
 Vector3(-101.8,court.deck_y,-69.1),court.tower_entry,Vector3(-101.8,-32.,-64.8),Vector3(-98.1,-32.,-62.25),Vector3(-96.1,-32.,-65.),Vector3(-96.45,-32.,-70.4)]
 var points:Array[Vector3]=[floor_at(route[0])]
 for i in route.size()-1:
  if not link(points,route[i],route[i+1]):quit(2);return
 for p in pets:
  respawns[p]=0
  p.global_position=points[0]+Vector3.UP*.12;p.velocity=Vector3.ZERO
  for i in 16:await physics_frame
  for i in range(1,points.size()):
   if not await walk(p,points[i],i):quit(3);return
  p.forced={}
  print("JADE PLAY COURT WALK PASS ",p.char_name," ",points.size()," floor points")
  p.global_position=Vector3(-118.,-32.,-83.);p.velocity=Vector3.ZERO
 var tower=court.get_node("EastWatchtower")
 for q in [Vector2(-1.1,-1.1),Vector2(0.,0.),Vector2(1.1,1.1)]:
  var at:=floor_at(Vector3(tower.position.x+q.x,court.deck_y,tower.position.z+q.y))
  if absf(at.y-court.deck_y)>.07:printerr("Watchtower deck is not continuous ",at);quit(4);return
 for name_ in ["Bao","Mei Mei"]:
  var kid=game.folk.by_name[name_]
  if kid.path.size()!=7 or kid.anim==null:printerr("Missing real animated kid route ",name_);quit(4);return
 print("JADE PLAY COURT PASS: both heroes, tower deck and children")
 quit()
