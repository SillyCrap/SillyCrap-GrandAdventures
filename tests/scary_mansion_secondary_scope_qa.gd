extends "res://tests/scary_mansion_scope_qa.gd"
## Separate walk from lower Spires trail, new scenic west-flank route,
## grand stair and actual lower mansion court, then the identical return.
func second_line(mansion:Node3D)->Array:
	var route:Array=[]
	for p:Vector3 in mansion.PLAN.SECOND_ROAD:route.append(mansion.to_local(p))
	# Both roads share exactly the same lower grand stair.
	for p:Vector3 in mansion.PLAN.ROAD.slice(10):route.append(mansion.to_local(p))
	route.append(Vector3(0.,0.,15.))
	route.append(Vector3(0.,0.,10.))
	return route
func public_line(mansion:Node3D,ground:Node)->Array:
	var route:Array=[]
	for x:float in [-48.,-42.,-36.,-31.,-26.,-20.,-15.]:
		var z:=lerpf(-570.,-576.,(x+50.)/42.)
		route.append(mansion.to_local(Vector3(x,ground.land_face_y(x,z),z)))
	return route
func run()->void:
	var world:=Node3D.new();root.add_child(world)
	var high:=Mountain.new();world.add_child(high);high.build()
	var mansion=load("res://scripts/scary_mansion.gd").install(world,high)
	var line:=second_line(mansion);var old:=public_line(mansion,high)
	for i in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));pet.controlled=true;pet.forced={"move":Vector3.ZERO};world.add_child(pet)
		pet.position=mansion.to_global(old[0])+Vector3.UP*.15
		for f in 12:await physics_frame
		if not await walk(pet,mansion,old,"P%d LOWER SPIRES forward"%(i+1)):quit(2);return
		var rev:=old.duplicate();rev.reverse()
		if not await walk(pet,mansion,rev,"P%d LOWER SPIRES reverse"%(i+1)):quit(3);return
		if not await walk(pet,mansion,old.slice(0,4),"P%d ALT junction"%(i+1)):quit(4);return
		if not await walk(pet,mansion,line,"P%d ALT up"%(i+1)):quit(5);return
		rev=line.duplicate();rev.reverse()
		if not await walk(pet,mansion,rev,"P%d ALT return"%(i+1)):quit(6);return
		pet.queue_free();await process_frame
	print("RIDER WAITE SECONDARY SCOPE PASS both real Pets lower Spires public road both ways, separate scenic approach and great stair both ways")
	quit()
