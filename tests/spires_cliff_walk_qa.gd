extends "res://tests/summit_ferry_qa.gd"
## Both real rigs run at once on different cliffs. No repositioning within a
## route. Enter the two living spaces, turn inside, and follow the same way out.
const SIDES := [[0,1.],[1,-1.],[1,1.],[2,-1.]]
var finished := 0
var failed := false

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(1)
	for i in 10: await physics_frame
	var town=game.find_child("WaltersPenguinTown",true,false)
	if not town or town.doorways.size()!=13 or town.lower_doors.size()!=8:
		push_error("Expected 13 upper and 8 lower homes")
		quit(1)
		return
	_rounds(town,game.player(1).pet,0)
	_rounds(town,game.player(2).pet,2)
	while finished<2 and not failed:
		await physics_frame
	if not failed:
		print("CLIFF WALK PASS both seats, eight lower homes each")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)

func _rounds(town,hero: CharacterBody3D,offset:int) -> void:
	for k in 4:
		var side: Array=SIDES[(k+offset)%4]
		var district: Node3D=town.get_node(town.DISTRICTS[side[0]][0])
		var w:float=side[1]
		var x0:float=-1.2 if side[0]==1 else 0.
		var x:float=town.GORGE.APRON*w
		var y:float=town.GORGE.DECK
		var route: Array[Vector3]=[Vector3(x0,0,0),Vector3(x0,2.3,8.51),
			Vector3(10.74*w,2.3,8.51),Vector3(10.74*w,2.3,11.6),
			Vector3(x,2.3,11.6),Vector3(x,y,30.38)]
		var back:=route.duplicate()
		back.reverse()
		for z:float in [30.38,35.66]:
			route.append_array([Vector3(x,y,z),Vector3(10.14*w,y,z),Vector3(x,y,z)])
		route.append_array(back)
		place(hero,district.to_global(route[0]+Vector3.UP*.16))
		for frame in 10: await physics_frame
		for p:Vector3 in route:
			var dst:=district.to_global(p)
			if not await walk(hero,Vector2(dst.x,dst.z),hero.char_name) or absf(hero.position.y-dst.y)>.3:
				push_error("%s on %s toward %s at %s"%[hero.char_name,side,p,district.to_local(hero.position)])
				failed=true
				return
		print("Street PASS ",hero.char_name," ",side)
	finished+=1
