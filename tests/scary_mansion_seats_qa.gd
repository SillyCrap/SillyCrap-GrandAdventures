extends "res://tests/scary_mansion_scope_qa.gd"
## Five real collision rigs drop onto the surveyed court simultaneously.
func run()->void:
	var world:=Node3D.new();root.add_child(world)
	var high:=Mountain.new();world.add_child(high);high.build()
	var manor=load("res://scripts/scary_mansion.gd").install(world,high)
	for i in 4:await physics_frame
	var check=load("res://scripts/upper_route_checkpoints.gd")
	var space:=world.get_world_3d().direct_space_state
	var pads:PackedVector3Array=check._seat_pads(space,Vector3(-21.,159.,-695.),{})
	if pads.size()!=5:print("FIVE SEAT FAIL pad survey");quit(2);return
	var pets:Array=[]
	for i in 5:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1))
		pet.controlled=true;pet.forced={"move":Vector3.ZERO};world.add_child(pet)
		pet.position=pads[i];pet.velocity=Vector3.ZERO;pets.append(pet)
	for f in 95:await physics_frame
	for i in 5:
		var p=pets[i]
		if not p.is_on_floor() or absf(p.position.y-159.)>.15 or (p.position-pads[i]).slide(Vector3.UP).length()>.32:
			print("FIVE SEAT FAIL P",i+1," position ",p.position," grounded ",p.is_on_floor());quit(3);return
		for j in range(i+1,5):
			if p.position.distance_to(pets[j].position)<1.12:
				print("FIVE SEAT FAIL overlap ",i+1,"/",j+1);quit(4);return
	print("MANSION FIVE SEATS PASS 5 actual distinct controlled Pet bodies settle safely on the physical court")
	world.queue_free();await process_frame;quit()
