extends "res://tests/snow_city_scoped_qa.gd"
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1;high.heights.resize(high.w*high.d)
 for j in range(int((-494.-high.Z0)/high.STEP),int((-294.-high.Z0)/high.STEP)+2):
  for i in range(int((-98.-high.X0)/high.STEP),int((162.-high.X0)/high.STEP)+2):high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
 root.add_child(high)
 var terrain:=StaticBody3D.new();terrain.name="NativeGround"
 var cs:=CollisionShape3D.new();var hm:=HeightMapShape3D.new();hm.map_width=high.w;hm.map_depth=high.d;hm.map_data=high.heights;cs.shape=hm;cs.scale=Vector3(high.STEP,1,high.STEP);terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5);terrain.add_child(cs);high.add_child(terrain)
 var city=load("res://scripts/snow_city.gd").new().build(high);high.add_child(city)
 for i in 14:await physics_frame
 var stairs:Array=[]
 for b in city.blocks:print("GUILD ENTRY ",b.index," row ",b.district," stair ",b.stair," delta ",b.front.y," size ",b.w," ",b.d," side ",b.connected_side)
 for row in 4:
  var candidates:Array=city.blocks.filter(func(b):return b.stair and b.district==row and absf(b.front.y)<.48)
  if candidates.is_empty():
   candidates=city.blocks.filter(func(b):return b.district==row and absf(b.front.y)<.28)
   if candidates.is_empty():printerr("No actual accessible hall district ",row);quit(1);return
  # Prefer spacious interiors and a joined upper gallery.
  candidates.sort_custom(func(a,b):return a.d+a.w+(2. if a.connected_side!=0. else 0.)>b.d+b.w+(2. if b.connected_side!=0. else 0.))
  stairs.append(candidates[0])
 var selected:Dictionary={}
 for link in city.links:
  if link.a.index==15:selected=link;break
  if link.b.index==15:
   selected={"a":link.b,"b":link.a,"ground_from":link.ground_to,"ground_to":link.ground_from,"upper_from":link.upper_to,"upper_to":link.upper_from};break
 if selected.is_empty():printerr("No walkable connected stair compound");quit(1);return
 if not stairs.has(selected.a):stairs.append(selected.a)
 for k in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup("stiffles" if k==0 else "larry","p%d_"%(k+1));root.add_child(p);p.controlled=true;p.forced={"move":Vector3.ZERO}
  for block in stairs:
   print("INTERIOR START ",p.char_name," ",block.name," district ",block.district," size ",block.w," x ",block.d," stair=",block.stair)
   var outside:Vector3=block.to_global(block.front+Vector3(0,0,1.2));outside.y=high.land_face_y(outside.x,outside.z)+.24
   p.global_position=outside;p.velocity=Vector3.ZERO
   for f in 20:await physics_frame
   if not await walk3(p,block.to_global(block.front),"threshold"):quit(2);return
   if not block.stair:
    if not await follow_local(p,block,block.walk_points,"ground hall"):quit(3);return
    if not await walk3(p,block.to_global(block.front),"street threshold"):quit(3);return
    if not await walk3(p,outside-Vector3.UP*.24,"street return"):quit(3);return
    print("INTERIOR PASS ",p.char_name," ",block.name," street→ground room→street")
    continue
   if not await follow_local(p,block,block.upper_points,"stair up"):quit(3);return
   if not await walk3(p,block.to_global(Vector3(0,block.LEVEL,block.d*.5+.36)),"front gallery"):quit(4);return
   if not await walk3(p,block.to_global(Vector3(0,block.LEVEL,block.d*.5-.95)),"upper return"):quit(5);return
   if block==selected.a:
    var b:Node3D=selected.b
    var door:Vector3=block.to_global(Vector3(block.connected_side*(block.w*.5-.4),block.LEVEL,0.))
    var other:Vector3=b.to_global(Vector3(b.connected_side*(b.w*.5-.4),b.LEVEL,0.))
    if not await walk3(p,door,"joined upper door"):quit(6);return
    if not await walk3(p,(selected.upper_from+selected.upper_to)*.5,"physical upper bridge"):quit(6);return
    if not await walk3(p,other,"neighbor upper door"):quit(6);return
    if not await walk3(p,b.to_global(Vector3(0,b.LEVEL,0.)),"neighbor upper room"):quit(6);return
    for goal in [other,(selected.upper_from+selected.upper_to)*.5,door,block.to_global(Vector3(0,block.LEVEL,block.d*.5-.95))]:
     if not await walk3(p,goal,"upper bridge return"):quit(6);return
   var rev:PackedVector3Array=block.upper_points.duplicate();rev.reverse()
   if not await follow_local(p,block,rev,"stair down"):quit(7);return
   if not await walk3(p,block.to_global(block.front),"street threshold"):quit(7);return
   if not await walk3(p,outside-Vector3.UP*.24,"street return"):quit(7);return
   print("INTERIOR PASS ",p.char_name," ",block.name," street→door→stairs→balcony→stairs→street")
  p.queue_free();await process_frame
 print("CITY GUILD INTERIOR PASS both real heroes each explored ",stairs.size()," distinct district buildings and connected upper gallery")
 quit(0)
func follow_local(p:CharacterBody3D,block:Node3D,line:PackedVector3Array,label:String)->bool:
 for j in line.size():
  if not await walk3(p,block.to_global(line[j]),label+" "+str(j)):return false
 return true
func walk3(p:CharacterBody3D,goal:Vector3,label:String)->bool:
 var best:=INF;var last:=0
 for f in 1000:
  await physics_frame
  var delta:Vector3=goal-p.global_position;var horizontal:=delta.slide(Vector3.UP)
  if horizontal.length()<.23 and absf(delta.y)<.40 and p.is_on_floor():
   p.forced={"move":Vector3.ZERO};print("INTERIOR WAYPOINT ",p.char_name," ",label," ",p.global_position);return true
  var distance:=horizontal.length()+absf(delta.y)*.4
  if distance<best-.014:best=distance;last=f
  if f-last>135:
   printerr("INTERIOR STALL ",p.char_name," ",label," goal ",goal," actual ",p.global_position)
   for j in p.get_slide_collision_count():
    var hit:=p.get_slide_collision(j)
    var collider=hit.get_collider()
    var owner=collider.shape_owner_get_owner(collider.shape_find_owner(hit.get_collider_shape_index()))
    print("CONTACT ",collider," ",hit.get_normal()," collider shape ",hit.get_collider_shape_index()," local ",collider.to_local(p.global_position)," owner ",owner.position," ",owner.shape)
   return false
  p.forced={"move":horizontal.normalized()*clampf(horizontal.length()*.75,.24,.75)}
 return false
