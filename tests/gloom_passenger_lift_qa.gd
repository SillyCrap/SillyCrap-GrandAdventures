extends SceneTree
func _initialize()->void:run.call_deferred()
func walk(pets:Array,target:float)->bool:
 var done:=[false,false]
 for i in 650:
  await physics_frame
  for j in 2:
   if done[j]:continue
   var pet:CharacterBody3D=pets[j]
   var goal:=Vector2(target,-889.+(-.65 if j==0 else .65))
   var d:=goal-Vector2(pet.position.x,pet.position.z)
   if d.length()<.22:
    pet.set("forced",{"move":Vector3.ZERO});done[j]=true
   else:pet.set("forced",{"move":Vector3(d.normalized().x,0.,d.normalized().y)*clampf(d.length()*.6,.22,1.)})
  if done[0] and done[1]:return true
 for p in pets:
  var contacts:Array=[]
  for j in p.get_slide_collision_count():contacts.append(str(p.get_slide_collision(j).get_collider().get_path()))
  print("WALK STALL ",target," ",p.position," contacts ",contacts)
 return false
func arrive(lift:Node3D,pets:Array,floor_index:int)->bool:
 var worst:=0.
 for i in 1150:
  await physics_frame
  if lift.moving:
   for p in pets:worst=maxf(worst,absf(p.position.y-lift.deck.position.y))
  if not lift.moving and lift.dock==floor_index:
   print("LIFT ARRIVED at ",lift.deck.position.y," worst rider deck distance ",worst)
   return worst<.32 and pets.all(func(p):return absf(p.position.y-lift.deck.position.y)<.3)
 print("LIFT arrival timed out ",lift.dock," ",lift.moving)
 return false
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.w=131;high.d=191;high.heights.resize(high.w*high.d)
 for j in high.d:
  for i in high.w:high.heights[j*high.w+i]=high.height_at(-260.+i*4.,-1000.+j*4.)
 var stage:=Node3D.new();root.add_child(stage)
 var lift:Node3D=load("res://scripts/gloom_passenger_lift.gd").new().build(high);stage.add_child(lift)
 var harbor:Node3D=load("res://scripts/gloom_lightning_harbor.gd").new().build(high);stage.add_child(harbor)
 var pets:=[]
 var roster=load("res://scripts/characters.gd")
 for i in 2:
  var pet=load("res://scripts/pet.gd").new();pet.setup(roster.of(i+1),"p%d_"%(i+1));pet.position=Vector3(-218.,172.55,-889.+(-.65 if i==0 else .65));pet.controlled=true;pet.forced={"move":Vector3.ZERO};stage.add_child(pet);pets.append(pet)
 for i in 10:await physics_frame
 if not await walk(pets,-225.):quit(2);return
 if not await arrive(lift,pets,1):quit(3);return
 if not await walk(pets,-220.):quit(4);return
 if not await walk(pets,-225.):quit(5);return
 if not await arrive(lift,pets,0):quit(6);return
 if not await walk(pets,-220.):quit(7);return
 print("LIGHTNING LIFT QA PASS two physical pets ride both ways with doors and real deck")
 stage.queue_free();high.free();await process_frame;quit()
