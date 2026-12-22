extends "res://tests/chick_camp_qa.gd"
func run():
 var high=load("res://scripts/high_mountain.gd").new()
 var plan=load("res://scripts/snow_city_plan.gd")
 high.w=int((high.X1-high.X0)/high.STEP)+1
 high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.heights.resize(high.w*high.d)
 for j in range(int((-494.-high.Z0)/high.STEP),int((-294.-high.Z0)/high.STEP)+2):
  for i in range(int((-98.-high.X0)/high.STEP),int((162.-high.X0)/high.STEP)+2):
   high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
 root.add_child(high)
 var terrain:=StaticBody3D.new();terrain.name="NativeGround"
 var cs:=CollisionShape3D.new();var hm:=HeightMapShape3D.new()
 hm.map_width=high.w;hm.map_depth=high.d;hm.map_data=high.heights;cs.shape=hm;cs.scale=Vector3(high.STEP,1,high.STEP)
 terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5);terrain.add_child(cs);high.add_child(terrain)
 load("res://scripts/visual/strata.gd").mountain(high)
 var city=load("res://scripts/snow_city.gd").new().build(high)
 high.add_child(city)
 for i in 12:await physics_frame
 var space=city.get_world_3d().direct_space_state
 print("CITY structures ",city.houses," houses, ",city.shops," shops, ",city.lifts.size()," lifts")
 var count:=0;var bad:=0
 for line in plan.routes():
  for point in line:
   var result=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*15.,point-Vector3.UP*12.,1))
   if result.is_empty() or result.normal.y<.80 or absf(result.position.y-point.y)>1.4:
    bad+=1
    print("BAD road ",point," ",result.get("position")," ",result.get("normal")," ",result.get("collider"))
   count+=1
 print("CITY road survey ",count," bad ",bad)
 var curb_bad:=0;var curb_checks:=0
 for row in range(5,9):
  var line:PackedVector3Array=plan.routes()[row]
  for i in range(2,line.size()-2,2):
   for side:float in [-1.,1.]:
    var foot:=sidewalk_point(line,i,side,row-5)
    foot.y=high.land_face_y(foot.x,foot.z)
    var ray=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*1.5,foot-Vector3.UP*1.2,1))
    var shape:=CapsuleShape3D.new();shape.radius=.38;shape.height=1.5
    var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.collision_mask=1;query.transform=Transform3D(Basis.IDENTITY,foot+Vector3.UP*.83)
    if ray.is_empty() or ray.normal.y<.78 or space.intersect_shape(query,5).any(func(hit):return hit.collider.name!="NativeGround" and hit.collider.name!="Ground"):
     print("BAD CURB ",row," ",i," ",side," ",foot," ",ray.get("normal")," ",space.intersect_shape(query,1));curb_bad+=1
    curb_checks+=1
 print("CITY SIDEWALK survey ",curb_checks," bad ",curb_bad)
 bad+=curb_bad
 var checkpoint=load("res://scripts/upper_route_checkpoints.gd")
 print("CITY checkpoint seats ",checkpoint._seat_pads(space,plan.FIRE,{}))
 if bad!=0:quit(1);return
 if "--survey-only" in OS.get_cmdline_user_args():quit(0);return
 var pets:Array=[]
 for j in 2:
  var pet=load("res://scripts/pet.gd").new()
  pet.setup("stiffles" if j==0 else "larry","p%d_"%(j+1))
  root.add_child(pet);pet.controlled=true;pet.forced={"move":Vector3.ZERO};pets.append(pet)
 var ok:bool
 if "--forest-spurs" in OS.get_cmdline_user_args():
  ok=await forest_spur_walk(pets,plan)
  quit(0 if ok else 2);return
 ok=await density_walk(high,pets,plan) if "--density-only" in OS.get_cmdline_user_args() else await city_route(high,city,pets,plan)
 if ok and not "--baseline-only" in OS.get_cmdline_user_args() and not "--density-only" in OS.get_cmdline_user_args():ok=await density_walk(high,pets,plan)
 quit(0 if ok else 2)
func city_route(high:Node,city:Node,pets:Array,plan)->bool:
 var through:PackedVector3Array=plan.routes()[0]
 for k in 2:
  var p:CharacterBody3D=pets[k]
  var parking:CharacterBody3D=pets[1-k]
  parking.frozen=true;parking.global_position=Vector3(96.,72.,-377.)
  p.frozen=false;p.global_position=through[0]+Vector3.UP*.24;p.velocity=Vector3.ZERO
  for i in 16:await physics_frame
  var steps:=0
  for i in range(4,through.size(),4):
   if not await walk_one(p,Vector2(through[i].x,through[i].z),steps):return false
   steps+=1
  if not await walk_one(p,Vector2(through[-1].x,through[-1].z),steps):return false
  for i in range(through.size()-1,0,-4):
   if not await walk_one(p,Vector2(through[i].x,through[i].z),steps):return false
   steps+=1
  # Walk alternate city gate and return to central market.
  for goal in [Vector2(93,-366),Vector2(87,-358),Vector2(76,-350),Vector2(76,-342),Vector2(85,-335),Vector2(109,-334),Vector2(121,-335),Vector2(129,-337),Vector2(138,-339),Vector2(145,-338),Vector2(138,-339),Vector2(129,-337),Vector2(121,-335),Vector2(109,-334),Vector2(85,-335),Vector2(78,-328)]:
   if not await walk_one(p,goal,steps):return false
   steps+=1
  if not await ride(p,city.lifts[0],0):return false
  if not await walk_one(p,Vector2(54,-328),steps):return false
  for goal in [Vector2(45,-333),Vector2(35,-334),Vector2(33,-340)]:
   if not await walk_one(p,goal,steps):return false
   steps+=1
  if not await ride(p,city.lifts[1],0):return false
  if not await walk_one(p,Vector2(9,-340),steps):return false
  # Both lifts in reverse, without any position editing.
  if not await ride(p,city.lifts[1],1):return false
  if not await walk_one(p,Vector2(33,-340),steps):return false
  for goal in [Vector2(35,-334),Vector2(45,-333),Vector2(54,-328)]:
   if not await walk_one(p,goal,steps):return false
   steps+=1
  if not await ride(p,city.lifts[0],1):return false
  if not await walk_one(p,Vector2(78,-328),steps):return false
  # Follow the upper neighborhood's independent winding connector
  # from the old highway, into the high residential street and back.
  for goal in [Vector2(85,-335),Vector2(76,-342),Vector2(76,-350),Vector2(87,-358),Vector2(93,-366),Vector2(95,-372),Vector2(85,-374.7),Vector2(72,-378.13)]:
   if not await walk_one(p,goal,steps):return false
   steps+=1
  var north:PackedVector3Array=plan.routes()[4]
  for i in range(3,north.size(),3):
   if not await walk_one(p,Vector2(north[i].x,north[i].z),steps):return false
   steps+=1
  if not await walk_one(p,Vector2(north[-1].x,north[-1].z),steps):return false
  for i in range(north.size()-1,-1,-3):
   if not await walk_one(p,Vector2(north[i].x,north[i].z),steps):return false
   steps+=1
  print("CITY WALK LIFT PASS ",p.char_name," boulevard both directions, east gate both ways, both lifts up and down ",steps," actual waypoints")
 return true
func ride(p:CharacterBody3D,lift:Node,dock:int)->bool:
 var sign_:=1. if dock==0 else -1.
 var center:Vector2=Vector2(lift.global_position.x,lift.global_position.z)
 if lift.dock!=dock:
  if not await walk_one(p,center+Vector2(sign_*4.6,0.),99):return false
  for i in 680:
   await physics_frame
   if not lift.moving and lift.dock==dock:break
 if not await walk_one(p,center,100):return false
 var worst:=0.
 for i in 750:
  await physics_frame
  if lift.moving:worst=maxf(worst,absf(p.global_position.y-lift.deck.position.y))
  if not lift.moving and lift.dock!=dock:
   print("CITY LIFT ",p.char_name," ",dock,"->",lift.dock," y=",p.global_position.y," deck=",lift.deck.position.y," drift=",worst)
   return worst<.45 and absf(p.global_position.y-lift.deck.position.y)<.32
 printerr("CITY lift failed ",lift.name," at ",p.global_position," car ",lift.deck.position.y)
 return false


func sidewalk_point(line:PackedVector3Array,index:int,side:float,row:=-1)->Vector3:
 var p:Vector3=line[index]
 var tang:Vector3=(line[mini(index+1,line.size()-1)]-line[maxi(0,index-1)]).slide(Vector3.UP).normalized()
 var scale:float=1. if row<0 else load("res://scripts/snow_city_plan.gd").sidewalk_scale(Vector2(p.x,p.z),row)
 return p+Vector3(-tang.z,0,tang.x)*side*3.03*scale
func walk_line(p:CharacterBody3D,line:PackedVector3Array,backwards:bool,side:float,row:=-1)->bool:
 var ids:Array=range(0,line.size(),5)
 if ids[-1]!=line.size()-1:ids.append(line.size()-1)
 if backwards:ids.reverse()
 for i in ids:
  # Cross junctions in the rounded central lane, then follow the paved
  # sidewalk at its exact normal offset for the full middle street.
  var offset:float=side if i>4 and i<line.size()-5 else 0.
  var q:=sidewalk_point(line,i,offset,row)
  if not await walk_one(p,Vector2(q.x,q.z),i):return false
 return true
func density_walk(high:Node,pets:Array,plan)->bool:
 var all: Array=plan.routes()
 for k in 2:
  var pet:CharacterBody3D=pets[k];var park:CharacterBody3D=pets[1-k]
  park.frozen=true;park.global_position=Vector3(146.,65.,-335.)
  var start:Vector3=all[5][-1]
  pet.frozen=false;pet.global_position=start+Vector3.UP*.24;pet.velocity=Vector3.ZERO
  for i in 14:await physics_frame
  var side:=1. if k==0 else -1.
  # Four complete contour streets on opposite sidewalks for the two heroes.
  if not await walk_line(pet,all[5],true,side,0):return false
  for goal in [Vector2(-25,-331),Vector2(-24,-341),Vector2(-29,-350),Vector2(-39,-351)]:
   if not await walk_one(pet,goal,100):return false
  if not await walk_line(pet,all[6],false,side,1):return false
  for goal in [Vector2(118,-356),Vector2(106,-365),Vector2(110,-360),Vector2(106,-365),Vector2(118,-356)]:
   if not await walk_one(pet,goal,101):return false
  if not await walk_line(pet,all[7],true,side,2):return false
  # Actual west cross alley, around the pagoda and through stepped streets.
  for goal in [Vector2(-28,-374),Vector2(-26,-386),Vector2(-27,-398),Vector2(-40,-400)]:
   if not await walk_one(pet,goal,102):return false
  if not await walk_line(pet,all[8],false,side,3):return false
  # East connector back down and park entry from public upper street.
  if not await walk_one(pet,Vector2(117,-411),103):return false
  if not await walk_line(pet,all[10],true,0.):return false
  for goal in [Vector2(85,-325),Vector2(72,-318),Vector2(63,-320),Vector2(54,-322),Vector2(43,-325),Vector2(27,-327),Vector2(15,-330),Vector2(3,-330),Vector2(-10,-330),Vector2(-25,-331),Vector2(-24,-341),Vector2(-29,-350),Vector2(-14,-348)]:
   if not await walk_one(pet,goal,104):return false
  if not await walk_line(pet,all[11],false,0.):return false
  # Park-to-forest connection via the upper row and west alley.
  for goal in [Vector2(-28,-374),Vector2(-26,-386),Vector2(-27,-398),Vector2(-40,-400)]:
   if not await walk_one(pet,goal,105):return false
  if not await walk_line(pet,all[12],false,0.):return false
  if not await walk_line(pet,all[12],true,0.):return false
  print("CITY CONTOUR WALK PASS ",pet.char_name," four curving sidewalks, both cross alleys and Willow Lantern Park")
 return true

func forest_spur_walk(pets:Array,plan)->bool:
 var all:Array=plan.routes()
 var line:PackedVector3Array=all[12]
 for k in 2:
  var p:CharacterBody3D=pets[k];var other:CharacterBody3D=pets[1-k]
  other.frozen=true;other.global_position=Vector3(120,68,-410)
  p.frozen=false;p.global_position=line[0]+Vector3.UP*.24;p.velocity=Vector3.ZERO
  for f in 12:await physics_frame
  var visited:Dictionary={}
  for i in line.size():
   var q:Vector3=line[i]
   for spur in [17,16]:
    if visited.has(spur):continue
    var at:Vector3=all[spur][0]
    if Vector2(q.x,q.z).distance_to(Vector2(at.x,at.z))<.7:
     if not await walk_one(p,Vector2(q.x,q.z),i):return false
     if not await walk_line(p,all[spur],false,0.):return false
     if not await walk_line(p,all[spur],true,0.):return false
     visited[spur]=true
   if i%5==0 or i==line.size()-1:
    if not await walk_one(p,Vector2(q.x,q.z),i):return false
  if visited.size()!=2:printerr("Missing physical shrine or rest spur");return false
  if not await walk_line(p,line,true,0.):return false
  print("CITY FOREST PASS ",p.char_name," high street → long wooded loop and two physical shrine spurs → high street, no jump")
 return true
