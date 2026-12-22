extends "res://tests/passenger_dolphin_network_qa.gd"
## Real Main: the passenger dock is reached from the ore terrace through a
## working elevator, elevated skywalk and carved basalt annex; no teleport.
func walk_pair(pets:Array,targets:Array,caption:String)->bool:
 var best=[INF,INF];var last=[0,0];var done=[false,false]
 for k in 1800:
  await physics_frame
  for j in 2:
   if done[j]:continue
   var pet:CharacterBody3D=pets[j]
   var d:Vector2=targets[j]-Vector2(pet.global_position.x,pet.global_position.z)
   if d.length()<.25:
    pet.set("forced",{"move":Vector3.ZERO});done[j]=true;continue
   var m:=d.normalized()*clampf(d.length()*.59,.19,1.)
   pet.set("forced",{"move":Vector3(m.x,0.,m.y)})
   if d.length()<best[j]-.02:best[j]=d.length();last[j]=k
   if k-last[j]>90:
    for n in pet.get_slide_collision_count():
     var col:=pet.get_slide_collision(n)
     var obj=col.get_collider()
     var idx:=col.get_collider_shape_index()
     var owner:Node=obj.shape_owner_get_owner(obj.shape_find_owner(idx)) if obj is CollisionObject3D else null
     print("GLOOM STALL CONTACT ",obj.get_path() if obj is Node else obj," shape=",owner.name if owner else "?", " normal=",col.get_normal()," position=",col.get_position())
    return check(false,caption+" P%d stall %s → %s"%( [j+1,pet.position,targets[j]]))
  if done[0] and done[1]:return check(true,caption)
 return check(false,caption+" timed out")
func walk_aligned(pets:Array,at:Vector3,axis:Vector3,span:float,label_:String)->bool:
 var sep:Vector3=pets[0].global_position-pets[1].global_position
 if sep.dot(axis)<0.:axis=-axis
 return await walk_pair(pets,offsets(at,axis,span),label_)
func lift_arrival(lift:Node3D,pets:Array,stop:int)->bool:
 var worst:=0.
 for i in 1300:
  await physics_frame
  if lift.moving:
   for pet in pets:worst=maxf(worst,absf(pet.global_position.y-lift.deck.global_position.y))
  if not lift.moving and lift.dock==stop:
   return check(worst<.37 and pets.all(func(p):return absf(p.global_position.y-lift.deck.global_position.y)<.35),
    "actual lift arrives "+str(stop)+" max relative height="+str(worst))
 return check(false,"lift arrival timeout")
func lane_walk(pets:Array,points:PackedVector3Array,label_:String,axis:=Vector3.ZERO)->bool:
 for i in points.size():
  var side:=axis
  if side==Vector3.ZERO:
   var next:Vector3=points[mini(points.size()-1,i+1)]
   var prev:Vector3=points[maxi(0,i-1)]
   side=(next-prev).cross(Vector3.UP).normalized()
   if side==Vector3.ZERO:side=Vector3.FORWARD
  var separation:Vector3=pets[0].global_position-pets[1].global_position
  if side.dot(separation)<0.:side=-side
  if not await walk_pair(pets,offsets(points[i],side,.62),label_+" "+str(points[i])):return false
 return true
func run()->void:
 game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(1,0);await spin(12)
 var level:Node=game.level
 var net:Node=level.passenger_network
 for boat in net.ferries:boat.set_physics_process(false)
 var lift:Node3D=net.find_child("LightningPassengerLiftAndSkywalk",true,false)
 var quay:Node3D=net.find_child("BasaltJadeitePassengerQuay",true,false)
 if not check(is_instance_valid(lift) and is_instance_valid(quay),"actual mine station assembled"):quit(1);return
 var pets:Array=[game.player(1).pet,game.player(2).pet]
 if "--quick" in OS.get_cmdline_user_args():
  # Targeted post-change checks of the new real plaza and the formerly
  # redundant low entrance rail; the normal mode tests both complete rides.
  for j in 2:place(pets[j],Vector3(-211.,225.,-889.5+(-.72 if j==0 else .72)))
  await spin(10)
  var court:PackedVector3Array=lift.terrace_walk_points.duplicate()
  var back:PackedVector3Array=court.duplicate();back.reverse();court.append_array(back)
  if not await lane_walk(pets,court,"actual exchange + return"):quit(17);return
  for j in 2:place(pets[j],Vector3(-218.,172.43,-889.+(-.73 if j==0 else .73)))
  await spin(10)
  if not await walk_pair(pets,[Vector2(-216.08,-889.7),Vector2(-217.32,-888.3)],"lower station separate lanes"):quit(18);return
  for p in [Vector3(-216.7,172.43,-889.),Vector3(-216.7,172.43,-891.9),Vector3(-221.,172.43,-891.9),Vector3(-221.,172.,-900.5)]:
   if not await walk_aligned(pets,p,Vector3.RIGHT,.62,"real cargo return "+str(p)):quit(19);return
  print("GLOOM EXCHANGE AND LOWER EXIT MAIN PASS")
  game.queue_free();await process_frame;quit(int(errors>0));return
 for j in 2:
  var p:=Vector3(-221.+(.65 if j==0 else -.65),0.,-900.5)
  p.y=level.high.land_face_y(p.x,p.z)
  place(pets[j],p)
 await spin(15)
 if not await walk_pair(pets,offsets(Vector3(-221.,172.43,-891.9),Vector3.RIGHT,.64),"real ground into cargo terrace"):quit(2);return
 if not await walk_pair(pets,offsets(Vector3(-216.7,172.43,-891.9),Vector3.RIGHT,.62),"walk around lift side rail"):quit(3);return
 if not await walk_pair(pets,offsets(Vector3(-216.7,172.43,-889.),Vector3.RIGHT,.62),"cargo platform east access lane"):quit(3);return
 if not await walk_pair(pets,[Vector2(-216.08,-889.7),Vector2(-217.32,-888.3)],"align both walkers in separate lift lanes"):quit(3);return
 if not await walk_pair(pets,offsets(Vector3(-218.,172.43,-889.),Vector3.FORWARD,.65),"cargo terrace into lift station"):quit(3);return
 if not await walk_pair(pets,offsets(Vector3(-225.,172.43,-889.),Vector3.FORWARD,.64),"board lower physical lift"):quit(4);return
 if not await lift_arrival(lift,pets,1):quit(5);return
 var upper:=PackedVector3Array([Vector3(-220.,225.,-889.),Vector3(-211.,225.,-889.5),Vector3(-195.,225.,-890.6),quay.path_anchor()])
 # Cross the new stone exchange from the upper bridge and come back before
 # following the passenger quay. Walk sequentially to exercise tight lanes.
 if not await lane_walk(pets,PackedVector3Array([upper[0],upper[1],lift.terrace_walk_points[0]]),"reach exchange entrance",Vector3.FORWARD):quit(15);return
 var exchange:PackedVector3Array=lift.terrace_walk_points.duplicate()
 var reverse_exchange:PackedVector3Array=exchange.duplicate();reverse_exchange.reverse();exchange.append_array(reverse_exchange)
 if not await lane_walk(pets,exchange,"actual Jadeite Exchange visit"):quit(16);return
 upper=PackedVector3Array([lift.terrace_walk_points[0],Vector3(-195.,225.,-890.6),quay.path_anchor()])
 if not await lane_walk(pets,upper,"walk upper bridge",Vector3.FORWARD):quit(6);return
 var deck:PackedVector3Array=quay.deck_centerline()
 print("BASALT QUAY ACTUAL LINE ",deck)
 deck.reverse()
 if not await lane_walk(pets,deck,"walk basalt-jadeite quay"):quit(7);return
 var arr:Vector3=net.landings[2]
 if not await walk_aligned(pets,arr,Vector3.RIGHT,.64,"reach boardable mine landing"):quit(8);return
 deck.reverse()
 if not await lane_walk(pets,deck,"return from basalt quay"):quit(9);return
 upper=PackedVector3Array([Vector3(-179.,225.,-891.),Vector3(-195.,225.,-890.6),Vector3(-211.,225.,-889.5),Vector3(-220.,225.,-889.)])
 if not await lane_walk(pets,upper,"return along upper bridge",Vector3.FORWARD):quit(10);return
 if not await walk_aligned(pets,Vector3(-225.,225.,-889.),Vector3.FORWARD,.64,"board upper physical lift"):quit(11);return
 if not await lift_arrival(lift,pets,0):quit(12);return
 if not await walk_aligned(pets,Vector3(-218.,172.43,-889.),Vector3.FORWARD,.65,"return to cargo terrace"):quit(13);return
 var pair:=[Vector2(-216.08,-889.7),Vector2(-217.32,-888.3)]
 if pets[0].position.z>pets[1].position.z:pair.reverse()
 if not await walk_pair(pets,pair,"return into separate cargo lanes"):quit(14);return
 if not await walk_aligned(pets,Vector3(-216.7,172.43,-889.),Vector3.RIGHT,.62,"return around station side rail"):quit(14);return
 if not await walk_aligned(pets,Vector3(-216.7,172.43,-891.9),Vector3.RIGHT,.62,"return along cargo access lane"):quit(14);return
 if not await walk_aligned(pets,Vector3(-221.,172.43,-891.9),Vector3.RIGHT,.64,"return to cargo shore entrance"):quit(14);return
 print("GLOOM FULL ACCESS PASS")
 game.queue_free();await process_frame;quit(int(errors>0))
