extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
func run()->void:
 var w:=Node3D.new();root.add_child(w)
 var mountain=load("res://scripts/high_mountain.gd").new();w.add_child(mountain)
 mountain.w=131;mountain.d=191;mountain.heights.resize(131*191)
 var values:=PackedFloat32Array()
 var x0:=-156;var z0:=-808;var ww:=31;var dd:=25
 for j in dd:
  for i in ww:
   var x:=x0+i*4;var z:=z0+j*4
   var y:float=mountain.height_at(x,z)
   values.append(y);mountain.heights[(z+1000)/4*131+(x+260)/4]=y
 var body:=StaticBody3D.new();body.name="NativeGround";body.position=Vector3(x0+(ww-1)*2,0,z0+(dd-1)*2)
 var shape:=HeightMapShape3D.new();shape.map_width=ww;shape.map_depth=dd;shape.map_data=values
 var col:=CollisionShape3D.new();col.shape=shape;col.scale=Vector3(4,1,4);body.add_child(col);mountain.add_child(body)
 var towns=load("res://scripts/climb_towns.gd").new();mountain.add_child(towns)
 towns._monastery(towns._pad("monastery"),mountain)
 var plan=load("res://scripts/frostbite_monastery_plan.gd")
 var path:Array=[]
 for p:Vector3 in plan.ROAD:
  path.append(Vector3(p.x,mountain.land_face_y(p.x,p.z),p.z))
 path.append(Vector3(-78.2,mountain.land_face_y(-78.2,-766.9),-766.9))
 path.append(Vector3(-75.0,mountain.land_face_y(-75.,-762.),-762.))
 print("FROSTBITE COURT ",towns.bell.position," floor ",mountain.land_face_y(towns.bell.position.x,towns.bell.position.z))
 print("FROSTBITE ROAD ",path)
 for f in 8:await physics_frame
 var cp=load("res://scripts/upper_route_checkpoints.gd")
 var space:=w.get_world_3d().direct_space_state
 var at:=Vector3(-80.,185.,-759.)
 var hit=cp._floor_at(space,at,.78)
 var pads=cp._seat_pads(space,Vector3(-84.,185.,-759.),{})
 if hit.is_empty() or not cp._standing_clear(space,hit.position) or pads.size()!=5:
  print("FROSTBITE COURT CHECKPOINT FAIL ",hit," ",pads);quit(7);return
 print("FROSTBITE COURT FIVE-SEAT PASS ",pads)
 var hall_test:Array=[]
 for house in towns.houses:
  print("FROST HOUSE ",house.position," stairs ",house.has_node("ShelfAccessRamp"))
  if absf(house.position.x+82.6)<.05:
   var stair=house.get_node_or_null("ShelfAccessRamp")
   if stair==null:print("FROST HALL STAIR FAIL");quit(10);return
   if stair:
    var toe:Vector3=house.to_global(stair.get_meta("toe"))
    var top:Vector3=house.to_global(stair.get_meta("top"))
    print("FROST HALL STAIRS ",toe," to ",top)
    var entry:Vector3=house.to_global(Vector3(0,.015,3.12))
    var inside:Vector3=house.get_node("ShelfHouse/QuietHallCenter").global_position
    hall_test=[Vector3(-84.,mountain.land_face_y(-84.,-763.),-763.),Vector3(toe.x+(toe.x-top.x)*.27,mountain.land_face_y(toe.x+(toe.x-top.x)*.27,toe.z+(toe.z-top.z)*.27),toe.z+(toe.z-top.z)*.27),toe,top,entry,inside,entry,top,toe,Vector3(-84.,mountain.land_face_y(-84.,-763.),-763.)]

 for i in 2:
  var p=load("res://scripts/pet.gd").new()
  p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));p.controlled=true;p.forced={"move":Vector3.ZERO};w.add_child(p)
  p.position=path[0]+Vector3.UP*.20
  for f in 15:await physics_frame
  if not await walk(p,w,path,"FROST P%d uphill"%(i+1)):quit(1);return
  if not await walk(p,w,hall_test,"FROST P%d hall stair"%(i+1)):quit(9);return
  var back:=path.duplicate();back.reverse()
  if not await walk(p,w,back,"FROST P%d downhill"%(i+1)):quit(2);return
  p.queue_free();await process_frame
 print("FROSTBITE REOPENED SCOPE PASS both real Pets")
 w.queue_free();await process_frame;quit()
