extends "res://tests/terrain_placement_rollout_qa.gd"
## Uses actual pet movement/JUMP and the real headless scene physics. Runs
## isolated seats, full in-world arc with no transforms written after takeoff.
const AXIS := Vector3(.96152,0,-.27472)
const SIDE := Vector3(.27472,0,.96152)

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	game.join(2,0)
	for i in 15: await physics_frame
	var town:Node3D=game.find_child("WaltersPenguinTown",true,false)
	assert(town and game.level.high.bridges.size()==2)
	var west:Node3D=town.get_child(0)
	var mid:Node3D=town.get_child(1)
	var lip:Area3D=west.get_node("WestSpiresWindLaunch")
	var p1:CharacterBody3D=game.player(1).pet
	var p2:CharacterBody3D=game.player(2).pet
	var departure := west.to_global(Vector3(13.88,2.83,8.06))
	var waiting := Vector3(1,.15,8)
	root.get_node("Game").set_checkpoint(Vector3(2,1,0),1)
	root.get_node("Game").set_checkpoint(Vector3(14,18,-232),2)
	place(p2,waiting)
	if not await depart(p1,west,departure,lip):
		quit(2)
		return
	if not await land(p1,p2,mid):
		quit(4)
		return
	# Stiffles stays in Spires but keeps the landing clear while Larry's
	# wider collider makes its own full crossing, then the deliberate miss.
	place(p1,mid.global_position+Vector3.UP*.18)
	for i in 8: await physics_frame
	if not await depart(p2,west,departure,lip) or not await land(p2,p1,mid):
		quit(7)
		return
	if not await depart(p2,west,departure,lip):
		quit(5)
		return
	var count := [0]
	var fall_points: Array[Vector3] = []
	p2.event.connect(func(kind: String):
		if kind=="fall": fall_points.append(p2.global_position))
	p2.respawned.connect(func(): count[0]+=1)
	for frame in 360:
		await physics_frame
		# Pull back to cancel in the open gorge, then release the stick;
		# don't run back onto the launch deck and off its unrelated edge.
		var miss_move := AXIS if frame<55 else -AXIS if frame==55 else Vector3.ZERO
		p2.forced={"move":miss_move,"hold":frame<55}
		if frame%20==0:
			print("WIND MISS trace t=",frame," at=",p2.global_position," gl=",p2.glide," falls=",fall_points.size())
		if count[0]==1:
			print("WIND MISS normal respawn at ",p2.global_position," (checkpoint ",root.get_node("Game").checkpoint_for(2),") fall signals=",fall_points.size())
			assert(p2.global_position.distance_to(root.get_node("Game").checkpoint_for(2))<3.0)
			# The ordinary ragdoll path emits once at the initial flail and
			# again at the fatal solid landing. A single fall marker may also
			# be enough on a camera/route whose floor is already in reach.
			assert(not fall_points.is_empty())
			var impact: Vector3 = fall_points[-1]
			var floor_limit: float = load("res://scripts/valley.gd").fall_limit(impact)
			assert(impact.y < departure.y-14.0 and impact.y > floor_limit+3.0)
			print("WIND MISS fatal solid impact ",impact," vs below-world threshold ",floor_limit)
			assert(p1.global_position.distance_to(root.get_node("Game").checkpoint_for(2))>40.0 and p1._spire_wind_speed<=0.0)
			print("WIND PASS player-local crossing, ordinary miss, checkpoint, two original ropes")
			game.queue_free()
			await process_frame
			quit()
			return
	quit(6)

func land(hero: CharacterBody3D, other: CharacterBody3D, mid: Node3D) -> bool:
	for frame in 290:
		await physics_frame
		hero.forced={"move":AXIS+SIDE*(.040 if frame<22 else -.020),"hold":true}
		if frame%20==0:
			print("WIND ARC ",hero.char_name," t=",frame," local=",mid.to_local(hero.global_position)," gl=",hero.glide)
		if other.glide>0.0 or other._spire_wind_speed>0.0:
			return false
		var local := mid.to_local(hero.global_position)
		if local.x> -14.95 and local.x < -5.40 and local.y>2.02 and local.y<3.04 and absf(local.z-8.06)<1.24 and hero.is_on_floor():
			hero.forced={"move":Vector3.ZERO}
			print("WIND SUCCESS ",hero.char_name," real steering from west to marked center landing ",hero.global_position)
			return true
	return false

func depart(hero: CharacterBody3D, west: Node3D, departure: Vector3, lip: Area3D) -> bool:
	# Begin on the original pad and physically walk onto the off-trail
	# gallery and launch lip, then issue the exact normal JUMP input.
	place(hero,west.global_position+Vector3.UP*.15)
	for i in 10: await physics_frame
	var lane := west.to_global(Vector3(0,2.3,8.06))
	if not await walk(hero,Vector2(lane.x,lane.z),"Wind gallery"):
		return false
	if not await walk(hero,Vector2(departure.x,departure.z),"Wind launch lip"):
		return false
	assert(lip.overlaps_body(hero) and hero.has_meta("spire_wind_lip"))
	assert(hero.is_on_floor() and is_zero_approx(hero._spire_wind_speed))
	hero.forced={"move":AXIS,"jump":true,"hold":true}
	for i in 2: await physics_frame
	return hero.glide>1.80 and hero._spire_wind_speed>14.0
