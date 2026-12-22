extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
## Native terrain from exact generated map and actual real Pet movement.
class Mountain extends Node3D:
	var source
	func land_face_y(x:float,z:float)->float:
		var lo:=Vector2(floorf(x/4.)*4.,floorf(z/4.)*4.)
		var u:=(x-lo.x)/4.;var v:=(z-lo.y)/4.
		var a:float=source.height_at(lo.x,lo.y);var b:float=source.height_at(lo.x+4.,lo.y)
		var c:float=source.height_at(lo.x,lo.y+4.);var d:float=source.height_at(lo.x+4.,lo.y+4.)
		return a+(b-a)*u+(c-a)*v if u+v<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-v)
	func build()->void:
		source=load("res://scripts/high_mountain.gd").new()
		var width:=33;var depth:=27
		var values:=PackedFloat32Array()
		for z in depth:
			for x in width:values.append(source.height_at(-80.+4.*x,-760.+4.*z))
		var body:=StaticBody3D.new();body.name="NativeMansionGround"
		body.position=Vector3(-80.+float(width-1)*2.,0.,-760.+float(depth-1)*2.)
		var shape:=HeightMapShape3D.new();shape.map_width=width;shape.map_depth=depth;shape.map_data=values
		var collider:=CollisionShape3D.new();collider.shape=shape;collider.scale=Vector3(4.,1.,4.);body.add_child(collider);add_child(body)
	func _exit_tree()->void:source.free()
func run()->void:
	var w:=Node3D.new();root.add_child(w)
	var ground:=Mountain.new();w.add_child(ground);ground.build()
	var manor=load("res://scripts/scary_mansion.gd").install(w,ground)
	for i in 4:await physics_frame
	var cp=load("res://scripts/upper_route_checkpoints.gd")
	var space:=w.get_world_3d().direct_space_state
	var fire_hit=cp._floor_at(space,Vector3(-20.5,159.,-690.),.78)
	var pads=cp._seat_pads(space,Vector3(-21.,159.,-695.),{})
	if fire_hit.is_empty() or not cp._standing_clear(space,fire_hit.position) or pads.size()!=5:
		print("MANSION SCOPE CHECKPOINT FAIL ",fire_hit," pads=",pads);quit(2);return
	print("MANSION SCOPE CHECKPOINT PASS five full-body spawn pads")
	var line:Array=manor.nav.duplicate()
	var junction:Array=[]
	for pt:Vector2 in [Vector2(46,-737.1),Vector2(39,-737.7),Vector2(32,-738.325),Vector2(25,-739),Vector2(18,-739.5),Vector2(10,-740.25)]:
		junction.append(manor.to_local(Vector3(pt.x,ground.land_face_y(pt.x,pt.y),pt.y)))
	var nview:Vector3=manor.to_global(manor.PLAN.N_LOOK)+Vector3.UP*1.8
	var sview:Vector3=manor.to_global(manor.PLAN.S_LOOK)+Vector3.UP*1.8
	for row:Array in [[nview,Vector3(0,195,-925),"bear"],[sview,Vector3(119,78,-423),"city north rooftop"],[sview,Vector3(122,74,-402),"city east rooftops"],[sview,Vector3(-31,80,-363),"city temple"]]:
		var max_intrusion:float=-INF
		for k in range(1,100):
			var p:Vector3=row[0].lerp(row[1],k/100.)
			max_intrusion=maxf(max_intrusion,ground.land_face_y(p.x,p.z)-p.y)
		if max_intrusion>0.:print("MANSION VISTA FAIL ",row[2]," intrusion ",max_intrusion);quit(3);return
		print("MANSION VISTA ",row[2]," terrain clearance ",-max_intrusion)
	for i in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1));pet.controlled=true;pet.forced={"move":Vector3.ZERO};w.add_child(pet)
		pet.position=manor.to_global(junction[0])+Vector3.UP*.15
		for f in 12:await physics_frame
		if not await walk(pet,manor,junction,"P%d public forward"%(i+1)):quit(4);return
		var rev:=junction.duplicate();rev.reverse()
		if not await walk(pet,manor,rev,"P%d public reverse"%(i+1)):quit(5);return
		if not await walk(pet,manor,junction.slice(0,3),"P%d mansion fork"%(i+1)):quit(6);return
		if not await walk(pet,manor,line,"P%d manor up"%(i+1)):quit(7);return
		rev=line.duplicate();rev.reverse()
		if not await walk(pet,manor,rev,"P%d manor down"%(i+1)):quit(8);return
		pet.queue_free();await process_frame
	print("MANSION SCOPE PASS both real Pets, road both directions, four flights and both rooftop overlooks")
	quit()
