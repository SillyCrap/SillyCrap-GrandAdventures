extends SceneTree
## Use Main's actual carts, riders, colliders and lake contact registrations.
const LAND:=preload("res://scripts/high_lake_landform.gd")
var passes:=0
var fails:=0

func _initialize()->void: run.call_deferred()

func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAIL ",msg)
	if ok:passes+=1
	else:fails+=1

func quiet(n:Node)->void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():quiet(child)

func run()->void:
	seed(51)
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 12:await physics_frame
	var level:Node3D=game.level
	var rail:=level.get_node_or_null("JadeMine/JadeiteExchange/HighLakeUndercrossingRail")
	check(is_instance_valid(rail),"existing mine builds the new transfer cart and rail crossing")
	if not is_instance_valid(rail):quit(1);return
	var hub=level.get_node("JadeMine/JadeiteExchange")
	var cart=rail.get("shuttle")
	var path:PackedVector3Array=rail.get("path")
	var world:=level.get_world_3d().direct_space_state
	var existing:Vector3=hub.cliff.lower_portal
	print("TRANSFER ",existing," new ",path[0],", distance ",existing.distance_to(path[0]))
	check(existing.distance_to(path[0])<13.,"west transfer is beside existing Cliffworks rail service")
	var clearance_fail:=0
	var first:Dictionary={}
	var obstructed:Dictionary={}
	var checked:=0
	for i in range(2,path.size()-2,2):
		var p:=path[i]
		var after:=path[i+2]
		var forward:=(after-p).slide(Vector3.UP).normalized()
		if forward.length_squared()<.1:continue
		var right:=forward.cross(Vector3.UP)
		for offset:float in [-.52,0.,.52]:
			for y:float in [.8,1.79,2.35]:
				var a:=p+right*offset+Vector3.UP*y
				var b:=after+right*offset+Vector3.UP*y
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
				checked+=1
				if not hit.is_empty():
					clearance_fail+=1
					if clearance_fail<12:print("BLOCK RAIL ",a," => ",hit.position," ",hit.collider.get_path())
					obstructed[hit.collider.get_path()]=[obstructed.get(hit.collider.get_path(),[a])[0],a]
					if first.is_empty():first={"at":a,"hit":hit.collider.get_path()}
	print("RAIL PASSAGE ",checked," probes; ",clearance_fail," blocked; first ",first," grouped ",obstructed)
	check(clearance_fail==0,"wagon air gap is unobstructed from the mine transfer to the east siding")
	var spans:=0
	for p:Vector3 in path:
		var offset:=p.x-LAND.bridge_center_x(p.z)
		if absf(p.z+817.)<16.5 and offset>5.0 and offset<15.0 and p.y>LAND.LAKE_Y+1.4 and p.y+2.4<LAND.BRIDGE_SOUTH.y:
			spans+=1
	check(spans>=18,"lower rails stay beside the arches, below the pedestrian bridge and above the water")
	var tubes:PackedByteArray=rail.get("tube_segments")
	var mouths:PackedVector3Array=rail.get("mouths")
	var reveal:Vector2=rail.get("exterior_reveal")
	var covered:=0.
	var uncovered:=0.
	var wrong_side:=0
	var roof_count:=0
	var skylight_count:=0
	var roof_gap:=0
	var weather_errors:=0
	var bore=load("res://scripts/jade_bores.gd")
	for i in tubes.size():
		var center:Vector3=(path[i]+path[i+1])*.5
		var step:=path[i].distance_to(path[i+1])
		if tubes[i]==1: covered+=step
		else: uncovered+=step
		var in_reveal:=center.x> -71. and center.z>=reveal.x and center.z<=reveal.y
		if (tubes[i]==0)!=in_reveal: wrong_side+=1
		if bore.contains(center+Vector3.UP*1.85)!=(tubes[i]==1):weather_errors+=1
		if i%4==0:
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*2.5,center+Vector3.UP*5.25,1))
			var rock:bool=not hit.is_empty() and hit.collider.name==&"EnclosedTunnelRock"
			if tubes[i]==1:
				if rock:roof_count+=1
				else:roof_gap+=1
			elif not rock:skylight_count+=1
	check(tubes.size()==path.size()-1 and tubes[0]==1 and tubes[-1]==1 and covered>uncovered*3. and wrong_side==0,
		"all other rail samples, including both loading platforms, run inside the tunnel")
	check(mouths.size()==2 and absf(mouths[0].z-reveal.x)<2. and absf(mouths[1].z-reveal.y)<2.,
		"two distinct stone mouths mark the short bridge-side reveal")
	check(roof_count>=25 and roof_gap==0 and skylight_count>=5,"actual rock roofs cover the passage while the bridge trestle remains open to sky")
	check(weather_errors==0,"weather treats the new tunnel as sheltered and the central trestle as outdoors")
	var boards:PackedVector3Array=rail.get("boards")
	var board_floors:=0
	for b in boards:
		var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(b+Vector3.UP*1.60,b-Vector3.UP*.2,1))
		if not hit.is_empty() and hit.collider.name==&"LakeTrestleWalkSupports" and absf(hit.position.y-b.y)<.08:
			board_floors+=1
	check(board_floors==2,"both covered transfer and siding platforms have clear grounded boarding space")
	var public_obstacles:=0
	for slope:Array in [LAND.SOUTH_STONE_APPROACH,LAND.NORTH_STONE_APPROACH]:
		for i in 12:
			var a:Vector3=slope[0].lerp(slope[1],float(i)/12.)
			var b:Vector3=slope[0].lerp(slope[1],float(i+1)/12.)
			for height:float in [.53,1.28,1.93]:
				var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(a+Vector3.UP*height,b+Vector3.UP*height,1))
				if not hit.is_empty() and hit.collider.name==&"EnclosedTunnelRock":public_obstacles+=1
	check(public_obstacles==0,"no tunnel-collider obstruction on either paved walking approach")
	var pet=game.player(1).pet
	quiet(game)
	pet.set_physics_process(true)
	cart.set_physics_process(true)
	pet.revive(cart._cart.global_position+Vector3.UP*.83)
	pet.global_position=cart._cart.global_position+Vector3.UP*.83
	pet.velocity=Vector3.ZERO
	pet._unassisted_drop_start=INF
	pet.forced={"move":Vector3.ZERO}
	var passed_under:=false
	var arrived:=false
	var contact_ticks:=0
	for i in 4500:
		await physics_frame
		if pet.global_position.distance_to(cart._cart.global_position)>2.25 or pet.fainted:
			print("RIDER LOST ",i," at ",pet.global_position,", cart ",cart._cart.global_position)
			break
		if i%480==0:print("RIDE ",i," ",pet.global_position," cart ",cart._cart.global_position," travel ",cart.is_traveling," passengers ",cart.passenger_count," stop ",cart.current_stop)
		if cart.passenger_count>0:contact_ticks+=1
		if absf(cart._cart.global_position.z+817.)<3.3 and cart._cart.global_position.x> -70. and cart._cart.global_position.x< -50. and cart.is_traveling and cart.passenger_count>0:
			passed_under=true
		if cart.trips>0 and cart.current_stop==1:
			arrived=true
			break
	print("ARRIVAL ",passed_under," ",arrived," contact ",contact_ticks)
	check(passed_under and arrived and contact_ticks>50,"a real rider carried along the lower trestle and reached the lake siding")
	print("LAKE RAIL ",passes," passed / ",fails," failed")
	game.queue_free()
	await process_frame
	quit(1 if fails else 0)
