extends SceneTree
## Live line 4: seed the test occupants inside the real wagon at each stop,
## then let normal dispatch and moving-floor physics carry the riders.
func _initialize()->void:
	run.call_deferred()

func settle(p:CharacterBody3D, at:Vector3)->void:
	p.global_position=at
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})

func ride(cart:Node, rider:CharacterBody3D, end:int)->bool:
	var wagon:Node3D=cart.get_node("RollingOreWagon")
	var old_trips:int=cart.trips
	settle(rider,wagon.to_global(Vector3(0,.76,0.0)))
	var was_traveling:=false
	var open_frames:=0
	var missing:=0
	var longest:=0
	for frame in 1650:
		await physics_frame
		if cart.is_traveling:
			was_traveling=true
		var gap:=wagon.global_position.z < -805.5 and wagon.global_position.z > -823.0
		if was_traveling and gap:
			open_frames+=1
			if not cart.has_rider(rider):
				missing+=1
				longest=maxi(longest,missing)
			else:
				missing=0
			if longest>15:
				print("CART LOST RIDER at ",wagon.global_position," rider ",rider.global_position)
				return false
		if cart.trips>old_trips and not cart.is_traveling:
			print("CLIFFWORKS RIDE ",rider.get("char_name")," stop=",cart.current_stop,
				" open frames=",open_frames," longest off floor=",longest," aboard=",cart.has_rider(rider))
			return cart.current_stop==end and open_frames>70 and cart.has_rider(rider)
	print("CART TIMEOUT ",rider.get("char_name")," state=",cart.network_state())
	return false

func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing():
		await process_frame
	game.start(0)
	game.join(2,0)
	for f in 10:await physics_frame
	var cliff:Node3D=game.level.mine.line_hub.cliff
	var deck:Node3D=cliff.get_node("CliffRackWalkableDeck")
	var cart:Node=game.level.mine.line_hub.get_node("JadeLineCart3")
	var count:=0
	for i in range(cliff.route.size()-1):
		if not cliff.rail_only_segment(i):
			continue
		count+=1
		var mid:Vector3=cliff.route[i].lerp(cliff.route[i+1],.5)
		var side:Vector3=cliff.outer[i]
		for lateral:float in [-2.15,0.0,2.15]:
			var at:=mid+side*lateral
			var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.24,at-Vector3.UP*.22,1)
			var hit:=cliff.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				print("SPAN HAS FOOT SUPPORT at ",at,", collider=",hit.collider.get_path()," deck=",deck.get_path())
				quit(2)
				return
	if count<9 or count!=int(cliff.get_meta("open_track_segments",0)):
		quit(3)
		return
	print("CLIFFWORKS OPEN SPAN ",count," segments, ",count*3," probes absent")
	var goat:CharacterBody3D=game.player(1).pet
	var llama:CharacterBody3D=game.player(2).pet
	var safe:Vector3=cliff.lower_foot+Vector3.UP*.15
	settle(llama,safe)
	if not await ride(cart,goat,1):
		quit(4)
		return
	settle(goat,safe)
	for n in 30:await physics_frame
	if not await ride(cart,llama,0):
		quit(5)
		return
	print("CLIFFWORKS OPEN TRESTLE PASS")
	game.queue_free()
	await process_frame
	quit(0)
