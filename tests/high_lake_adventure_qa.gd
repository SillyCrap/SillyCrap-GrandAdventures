extends SceneTree
const LAND := preload("res://scripts/high_lake_landform.gd")
var game: Node
var checks:=0
var misses:=0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if ok: checks+=1
	else: misses+=1

func floor_at(level: Node3D, p: Vector2) -> Dictionary:
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,246.,p.y),Vector3(p.x,90.0,p.y),1)
	return level.get_world_3d().direct_space_state.intersect_ray(ray)

func walking(level: Node3D, pet, line: Array, drift: float = .72) -> bool:
	for point in line:
		var at: Vector3=point
		var floor:=floor_at(level,Vector2(at.x,at.z))
		if floor.is_empty():
			print("NO GROUND AT ",at)
			return false
		at.y=floor.position.y
		var reached:=false
		for frame in 150:
			var diff: Vector3=(at-pet.global_position).slide(Vector3.UP)
			if diff.length()<drift and absf(at.y-pet.global_position.y)<1.2:
				reached=true
				break
			pet.forced={"move":diff.normalized()}
			await physics_frame
		if not reached:
			print("ROUTE STALL target ",at," from ",pet.global_position," on floor ",pet.is_on_floor())
			for i in pet.get_slide_collision_count():
				print("BLOCK ",pet.get_slide_collision(i).get_collider().get_path())
			pet.forced={"move":Vector3.ZERO}
			return false
	pet.forced={"move":Vector3.ZERO}
	return true

func clear_view(level: Node3D, eye: Vector3, target: Vector3) -> bool:
	var q:=PhysicsRayQueryParameters3D.create(eye,target,1)
	return level.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(1)
	for i in 8: await physics_frame
	var level: Node3D=game.level
	var zone:=level.get_node_or_null("HighMountain/HighLakeAdventure")
	check(is_instance_valid(zone),"upper lake and waterfall assemble in the live game")
	if not is_instance_valid(zone):
		quit(1)
		return
	var house:=zone.get_node_or_null("StifflesAndLarryHiddenHome") as Node3D
	check(is_instance_valid(house),"stump home is at the end of the real path")
	if not is_instance_valid(house):
		quit(1)
		return
	var inlet: Vector3=zone.get_meta("upper_cascade_crest")
	var outlet: Vector3=zone.get_meta("upper_cascade_receiver")
	check(absf(inlet.y-LAND.LAKE_Y)<.065 and inlet.y-outlet.y>6.55 and absf(outlet.y-LAND.TOE_Y)<.01,
		"lake feeds the 6.7-meter cascade and its plunge basin downhill")
	var map_ids: Array=[]
	for row: Dictionary in game.exploration_map._sites():
		map_ids.append(row.id)
		check_map_private(row)
	check(not map_ids.has("stump_lake") and not map_ids.has("stiffles_larry_home") and not map_ids.has("stump_home"),
		"lake discovery doesn't add a home or lake map pin")
	var contact:=get_first_node_in_group("world_water_contact")
	var lake_sample:Dictionary=contact._water(Vector3(LAND.CENTER.x,LAND.LAKE_Y,LAND.CENTER.y),LAND.LAKE_Y-.02,LAND.LAKE_Y+.02)
	check(not lake_sample.is_empty() and lake_sample.mesh.name=="HighMountainLake","lake is reactive open water on its real basin")
	var crossing:=zone.get_node_or_null("LakeOutletBridge") as Node3D
	check(is_instance_valid(crossing),"dressed suspension bridge connects the shore paths")
	var center:=LAND.BRIDGE_EAST.lerp(LAND.BRIDGE_WEST,.5)
	var under:Dictionary=contact._water(center,LAND.LAKE_Y-.045,LAND.LAKE_Y+.045)
	var across_north:Dictionary=contact._water(center-Vector3.BACK*8.,LAND.LAKE_Y-.045,LAND.LAKE_Y+.045)
	check(not under.is_empty() and not across_north.is_empty() and center.y-LAND.LAKE_Y>1.4,
		"lake water passes under the bridge and opens into the north basin")
	check(int(zone.get_meta("shore_pines_added",0))>=23,"broad shoreline has clustered snowy trees")
	for i in LAND.THAW_POOLS.size():
		var puddle:=zone.get_node_or_null("SnowSwampPuddle%d"%i) as MeshInstance3D
		var pos:Vector2=LAND.THAW_POOLS[i][0]
		var hit:Dictionary=contact._water(Vector3(pos.x,LAND.THAW_Y,pos.y),LAND.THAW_Y-.025,LAND.THAW_Y+.025)
		check(is_instance_valid(puddle) and not hit.is_empty() and hit.mesh==puddle,
			"snow swamp thaw pool %d follows real terrain and registers as water"%i)


	var view_cases:=[
		["Approach turn",Vector2(52.,-738.4)],
		["Upper approach",Vector2(70.,-734.0)],
		["East bend",Vector2(87.3,-730.5)],
		["Monastery road",Vector2(-18.,-748.9)],
		["Dry lookout above the road",Vector2(68.2,-752.62)],
		["Lake branch entrance",Vector2(62.2,-760.35)],
		["North shoulder",Vector2(95.4,-785.6)]
	]
	var visible_places:=0
	for row: Array in view_cases:
		var floor:=floor_at(level,row[1])
		if floor.is_empty(): continue
		var eye: Vector3=floor.position+Vector3.UP*2.0
		var see_lake:=false
		var see_falls:=false
		for spot: Vector2 in [Vector2(55.,-782.0),Vector2(65.8,-783.7),Vector2(61.16,-774.0),Vector2(48.1,-779.7)]:
			see_lake=see_lake or (eye.y>LAND.LAKE_Y+.44 and clear_view(level,eye,Vector3(spot.x,LAND.LAKE_Y+.10,spot.y)))
		for i in range(2,5):
			see_falls=see_falls or clear_view(level,eye,LAND.FLOW[i]+Vector3.UP*.32)
		print("VISTA ",row[0],", eye ",eye,", lake ",see_lake,", cascade ",see_falls)
		if eye.distance_to(Vector3(55.,145.48,-782.))>20. and see_lake and see_falls: visible_places+=1
	check(visible_places>0,"at least one distant hike viewpoint sees both lake and falls")
	# Cross the bridge itself in both directions, checking the real
	# collision deck and dry planks rather than using just anchor math.
	var c=game.player(1).pet
	var east:=LAND.BRIDGE_EAST+Vector3.RIGHT*.94
	var deck_start:=floor_at(level,Vector2(east.x,east.z))
	c.global_position=(deck_start.get("position",east) as Vector3)+Vector3.UP*.14
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for i in 10: await physics_frame
	var deck: Array=[LAND.BRIDGE_EAST,center,LAND.BRIDGE_WEST,LAND.BRIDGE_WEST+Vector3.LEFT*.98]
	var before:=int(contact.contact_count)
	check(await walking(level,c,deck,.66),"Stiffles crosses to the west shore over the lake")
	var back:=deck.duplicate()
	back.reverse()
	back.append(east)
	check(await walking(level,c,back,.66),"Stiffles can cross the outlet bridge back east")
	check(contact.contact_count==before,"walking on planks does not create water splashes")

	var outward:Array=LAND.PATH.slice(1)
	var inbound:Array=LAND.PATH.duplicate()
	inbound.reverse()
	var shore:Array=LAND.SHORE.slice(1)
	var route_delta:=0.0
	for knot: Vector3 in LAND.PATH:
		var hit:=floor_at(level,Vector2(knot.x,knot.z))
		if not hit.is_empty():
			route_delta=maxf(route_delta,absf(knot.y-hit.position.y))
			print("TREAD ",knot," => y",hit.position.y,", ",hit.collider.get_path())
	check(route_delta<1.0,"sculpted hike follows physical floor")
	for i in [1,2]:
		var pet=game.player(i).pet
		var other=game.player(2 if i==1 else 1).pet
		other.set_physics_process(false)
		pet.set_physics_process(true)
		var start:Vector3=LAND.PATH.front()
		var approach_floor:=floor_at(level,Vector2(start.x,start.z))
		pet.global_position=(approach_floor.get("position",start) as Vector3)+Vector3.UP*.12
		pet.velocity=Vector3.ZERO
		pet._unassisted_drop_start=INF
		pet.forced={"move":Vector3.ZERO}
		for f in 14: await physics_frame
		check(await walking(level,pet,outward),"player %d walks the full hidden trail to the front step"%i)
		check(await walking(level,pet,inbound),"player %d walks back to the public ridge"%i)
		# Park at the same altitude on the old road. A large test relocation
		# down to Lantern Town would deliberately trip normal fall recovery
		# and could return a hero to spawn during the next assertion.
		var park:=Vector2(36.0-7.0*float(i),-742.6)
		var floor:=floor_at(level,park)
		if not floor.is_empty():
			pet.global_position=floor.position+Vector3.UP*.20
			pet.velocity=Vector3.ZERO
			pet._unassisted_drop_start=INF
	c.set_physics_process(true)
	game.player(2).pet.set_physics_process(false)
	var shore_start:Vector3=LAND.SHORE[0]
	var shore_floor:=floor_at(level,Vector2(shore_start.x,shore_start.z))
	c.global_position=(shore_floor.get("position",shore_start) as Vector3)+Vector3.UP*.19
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for f in 8: await physics_frame
	check(await walking(level,c,shore,.65),"the shore spur can be walked and explored")
	var dry:=floor_at(level,Vector2(72.6,-795.4))
	before=int(contact.impact_count)
	if not dry.is_empty():
		c.global_position=(dry.position as Vector3)+Vector3.UP*.72
		c.velocity=Vector3.ZERO
		c._unassisted_drop_start=INF
		for i in 22: await physics_frame
	check(not dry.is_empty() and contact.impact_count==before,"dry snowy shore landing does not splash")
	c.global_position=Vector3(LAND.CENTER.x,LAND.LAKE_Y+.98,LAND.CENTER.y)
	c.velocity=Vector3.ZERO
	c._unassisted_drop_start=INF
	c.forced={"move":Vector3.ZERO}
	for i in 32: await physics_frame
	check(contact.impact_count==before+1 and contact.last_surface==&"HighMountainLake",
		"a real player landing in the enlarged lake splashes once")
	print("HIGH LAKE ", "PASS" if misses==0 else "FAIL"," · ",checks," passed, ",misses," failed")
	game.queue_free()
	await process_frame
	quit(0 if misses==0 else 1)

func check_map_private(row: Dictionary) -> void:
	var at:Vector3=row.at
	if at.distance_to(LAND.HOME)<9.0:
		check(false,"no public map row located at hidden house")
