extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Actual Spires east district plus club and native heightfield.
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var high:=LocalMountain.new();world.add_child(high);high.build()
 var town=load("res://scripts/penguin_town_first_pass.gd").new().build(high);world.add_child(town)
 var club=load("res://scripts/boots_pants_club.gd").install(world,high)
 var junction:Array=[]
 for w:Vector2 in [Vector2(118,-612),Vector2(124,-613.72),Vector2(130,-615.43),Vector2(134,-617.2),Vector2(133.3,-622),Vector2(133.0,-627),Vector2(134,-631),Vector2(140,-638.1),Vector2(145,-644)]:
  junction.append(club.to_local(Vector3(w.x,high.land_face_y(w.x,w.y),w.y)))
 var spur:Array=[]
 for w:Vector2 in [Vector2(135.2,-627)]:
  spur.append(club.to_local(Vector3(w.x,high.land_face_y(w.x,w.y),w.y)))
 for i in 2:
  var pet=load("res://scripts/pet.gd").new()
  pet.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));pet.controlled=true;pet.forced={"move":Vector3.ZERO};world.add_child(pet)
  pet.position=club.to_global(junction[0])+Vector3.UP*.15
  for f in 12:await physics_frame
  if not await walk(pet,club,junction,"P%d district to Alf"%(i+1)):quit(2);return
  var reverse:=junction.duplicate();reverse.reverse()
  if not await walk(pet,club,reverse,"P%d Alf to district"%(i+1)):quit(3);return
  if not await walk(pet,club,junction.slice(0,6)+spur,"P%d turn to club"%(i+1)):quit(4);return
  if not await walk(pet,club,Array(club.nav),"P%d club approach"%(i+1)):quit(5);return
  pet.queue_free();await process_frame
 print("CLUB JUNCTION PASS")
 quit()
