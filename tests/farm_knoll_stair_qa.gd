extends SceneTree
## Native exact farm land and authored pavilion step builder. No simulated physics.
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
 if ok: checks += 1;print("STAIR PASS ",message)
 else: failures += 1;printerr("STAIR FAIL ",message)
func walk(p: CharacterBody3D, land, a: Vector2, b: Vector2) -> bool:
 p.global_position=Vector3(a.x,land.height(a.x,a.y)+.45,a.y);p.velocity=Vector3.ZERO
 p.forced={"move":Vector3.ZERO}
 for i in 30: await physics_frame
 var maxrise := 0.0
 var last:Vector3=p.global_position
 for i in 360:
  var toward:Vector3=Vector3(b.x,p.global_position.y,b.y)-p.global_position
  if toward.length() < .28:
   p.forced={"move":Vector3.ZERO}
   for k in 15:await physics_frame
   print("ARRIVED ",p.name," ",p.global_position," after ",i," frames, peak per-frame rise ",maxrise)
   # The pavilion's ramp and raised floor are real colliders; the broad
   # pet foot can contact a higher edge beside its center. Check the real
   # support under its footprint as well as the engine's floor normal.
   var support := -INF
   var extent: Vector3 = p.get("col").shape.size * 0.42
   var space := p.get_world_3d().direct_space_state
   for x:float in [-extent.x,0.0,extent.x]:
    for z:float in [-extent.z,0.0,extent.z]:
     var at := p.global_position + Vector3(x,0,z)
     var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.08,at-Vector3.UP*.38,1,[p.get_rid()]))
     if not hit.is_empty() and hit.normal.y>.64:support=maxf(support,hit.position.y)
   print("LANDING FOOTPRINT ",support," floor normal ",p.get_floor_normal())
   return absf(p.global_position.y-support)<.12 and p.get_floor_normal().y>.64 and maxrise<.38 and p.is_on_floor()
  p.forced={"move":toward.normalized()*.75}
  await physics_frame
  maxrise=maxf(maxrise,p.global_position.y-last.y);last=p.global_position
 print("STUCK ",p.name," ",p.global_position)
 p.forced={"move":Vector3.ZERO}
 return false
func run():
 var F=load("res://scripts/world/farm_land.gd")
 var land=F.land()
 var world:=Node3D.new();root.add_child(world)
 var farm=load("res://scripts/world/farm_place.gd").new().build(null);world.add_child(farm)
 var stair: Node3D=farm.get_node_or_null("PavilionStoneStair")
 check(stair!=null,"authored exact pavilion road resolves")
 if stair==null:quit(1);return
 var steps:StaticBody3D=stair.get_node("Steps")
 var rails:StaticBody3D=stair.get_node("PavilionStairRail")
 var count:=0;var maxrise:=0.0;var prior:float=-INF
 for c in steps.get_children():
  if not c is CollisionShape3D:continue
  var y:float=steps.position.y+c.position.y+c.shape.size.y*.5
  if prior>-INF:maxrise=maxf(maxrise,y-prior)
  prior=y;count+=1
 check(count>=18 and maxrise<=.28,"low native stone risers: %d treads; max %.3fm"%[count,maxrise])
 var posts:=0;var guards:=0;var vertical:=true;var anchored:=true
 for c in rails.get_children():
  if c is MeshInstance3D and c.has_meta("foot"):
   posts+=1;vertical=vertical and c.basis.y.is_equal_approx(Vector3.UP)
   anchored=anchored and float(c.get_meta("foot"))<land.height(c.position.x,c.position.z)
  if c is CollisionShape3D:guards+=1
 check(posts==10 and guards==8 and vertical and anchored,"vertical, embedded posts and continuous guards both edges")
 await physics_frame
 await physics_frame
 # Confirm that the stone treads sit above the authored bare slope at
 # representative points along the full clear travel corridor.
 var road: Dictionary=land.roads.filter(func(r):return r.kind=="stairs")[0]
 var line=road.line
 var hits := 0
 var space := world.get_world_3d().direct_space_state
 for i in range(1,16):
  var n:float=(line.at.size()-1)*i/16.0
  for off:float in [-0.65,0.0,0.65]:
   var spot:Vector2=line.spot(n)+line.way(n).orthogonal()*off
   var ground_y:float=land.height(spot.x,spot.y)
   var at:=Vector3(spot.x,ground_y,spot.y)
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.6,at-Vector3.UP*0.1,1))
   if not hit.is_empty() and hit.collider==steps and hit.position.y>=ground_y-.01:hits+=1
 # Upper end transitions onto the raised pavilion, so a few samples may
 # rightly hit its actual floor rather than the last separate tread.
 check(hits>=39,"continuous treads cover the authored bare slope (%d/45 center-corridor rays)"%hits)
 var defs:Array=load("res://scripts/characters.gd").STARTERS
 var low:=Vector2(77.0,10.0);var high:=Vector2(70.9,4.5)
 for name_ in ["Chef Whiskers","Stiffles","Larry"]:
  var def=defs.filter(func(d):return d.name==name_)[0]
  var p=load("res://scripts/pet.gd").new();p.setup(def,"p1_");world.add_child(p);p.controlled=true
  check(await walk(p,land,low,high),name_+" walks up actual stair and lands, without jump")
  check(await walk(p,land,high,low),name_+" walks back down actual stair and lands")
  p.free()
 print("FARM KNOLL STAIR QA ",checks," passed, ",failures," failed")
 quit(1 if failures else 0)
