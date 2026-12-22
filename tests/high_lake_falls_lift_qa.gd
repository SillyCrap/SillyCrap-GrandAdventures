extends SceneTree
const PLAN := preload("res://scripts/high_lake_lift_plan.gd")
var failed := 0
var passed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ",description)
	if ok: passed += 1
	else: failed += 1

func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children(): quiet(child)

func walk(pet, way: Array) -> bool:
	for point: Vector3 in way:
		var reached := false
		for i in 100:
			var off: Vector3 = (point-pet.global_position).slide(Vector3.UP)
			if off.length()<.18 and absf(pet.global_position.y-point.y)<.48:
				reached = true;break
			pet.forced = {"move":off.limit_length(1.)}
			await physics_frame
		if not reached:
			print("STALLED ",point," from ",pet.global_position)
			for i in pet.get_slide_collision_count():
				var x = pet.get_slide_collision(i)
				print("BLOCK ", x.get_collider().get_path(), " ",x.get_normal())
			pet.forced = {"move":Vector3.ZERO}
			return false
	pet.forced = {"move":Vector3.ZERO}
	return true

func ride(pet, lift, stop: int) -> bool:
	var contact := 0
	for frame in 600:
		await physics_frame
		if pet.fainted or absf(pet.global_position.y-lift.deck.global_position.y)>.48:
			print("RIDER LOST ",pet.global_position," deck ",lift.deck.global_position)
			return false
		if pet.is_on_floor():contact += 1
		if not lift.moving and lift.dock==stop:
			print("RIDE TO ",stop," contact ticks ",contact)
			return contact > 230
	return false

func blocking(level, a: Vector3, b: Vector3) -> Node:
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
	return hit.get("collider")

func run() -> void:
	seed(51)
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(1)
	for i in 12: await physics_frame
	var level: Node3D = game.level
	var lift = level.get_node_or_null("HighMountain/HighLakeAdventure/FallsArcadeMarketLift")
	var rail = level.get_node_or_null("JadeMine/JadeiteExchange/HighLakeUndercrossingRail")
	check(is_instance_valid(lift) and is_instance_valid(rail),"live mine station and market lift exist")
	if failed:quit(1);return
	var pet = game.player(1).pet
	quiet(game)
	lift.set_physics_process(true)
	pet.set_physics_process(true)
	var b: Vector3 = rail.boards[1]
	var start := b+Vector3.UP*.12
	pet.revive(start)
	pet.global_position = start
	pet.velocity = Vector3.ZERO
	pet._unassisted_drop_start = INF
	for i in 9: await physics_frame
	var top: float = PLAN.UPPER
	var low: float = PLAN.LOWER
	var z: float = PLAN.CENTER.y
	var x: float = PLAN.CENTER.x
	var upper_gate := blocking(level,Vector3(x-2.30,top+.8,z),Vector3(x-1.40,top+.8,z))
	check(upper_gate==lift.door[1],"top gate physically protects the empty shaft")
	var centre_floor := blocking(level,Vector3(x,top+1.,z),Vector3(x,low-.15,z))
	check(centre_floor==lift.deck,"rendered mountain and collision leave a clear continuous shaft")
	var route := [Vector3(-33.40,low,-789.46),Vector3(-33.75,low,z),
		Vector3(-35.80,low,z),Vector3(x,low,z)]
	if not await walk(pet,route):
		check(false,"actual player can walk from rail boarding deck into lift")
		quit(1);return
	check(true,"actual player walks from rail boarding deck into lift")
	if not await ride(pet,lift,1):
		check(false,"real player stays aboard during upward stroke")
		quit(1);return
	check(true,"real player stays aboard during upward stroke")
	for i in 94: await physics_frame
	check(lift.dock==1 and not lift.moving,"unloading rider can pause without auto-return")
	var upper_route := [Vector3(-41.71,top,z),Vector3(-45.1,top,z),Vector3(-45.3,top,-789.8)]
	if not await walk(pet,upper_route):
		check(false,"real player walks from upper car to south market sidewalk")
		quit(1);return
	check(true,"real player walks from upper car to south market sidewalk")
	var lower_gate := blocking(level,Vector3(x+2.30,low+.8,z),Vector3(x+1.40,low+.8,z))
	check(lower_gate==lift.door[0],"lower gate protects empty shaft")
	var return_route := [Vector3(-45.1,top,z),Vector3(-41.71,top,z),Vector3(x,top,z)]
	if not await walk(pet,return_route) or not await ride(pet,lift,0):
		check(false,"player boards upstairs and rides back down")
		quit(1);return
	check(true,"player boards upstairs and rides back down")
	route.reverse()
	route.append(b)
	check(await walk(pet,route),"player walks back onto Falls Arcade boarding deck")
	var official := wagon_blocks(level,rail.path,[-.52,0.,.52],[.8,1.79,2.35])
	var wide_before := wagon_blocks(level,rail.path,[-.82,0.,.82],[.68,1.32,1.94])
	check(official.is_empty(),"original scheduled wagon envelope remains unobstructed")
	var covered := 0
	for eye: Vector3 in [Vector3(1.5,195.3,-819.),Vector3(-10.,154.4,-803.),
			Vector3(-8.,154.4,-780.),Vector3(27.,155.,-812.)]:
		for mark: Vector3 in [b+Vector3.UP*1.5, rail.path[-1]+Vector3.UP*3.7, rail.path[-1]+Vector3.UP*.2]:
			var hit := blocking(level,eye,mark)
			if hit and hit.name in [&"Ground",&"RockAroundMine"]: covered += 1
	check(covered==12,"lake-facing earth still hides the station after carving the vertical shaft")
	# Begin a separate calling trial on the top public landing.
	pet.revive(Vector3(-45.1,top+.12,z))
	pet.global_position = Vector3(-45.1,top+.12,z)
	pet.velocity = Vector3.ZERO
	for i in 8: await physics_frame
	var on_call := await walk(pet,[Vector3(-41.63,top,z)])
	var called := false
	for i in 360:
		await physics_frame
		if lift.dock == 1 and not lift.moving:
			called = true;break
	check(on_call and called and not pet.fainted,"upper call tile summons the empty lift from below")
	lift.queue_free()
	await process_frame
	await physics_frame
	var wide_after := wagon_blocks(level,rail.path,[-.82,0.,.82],[.68,1.32,1.94])
	check(wide_before == wide_after,"extra-wide clearance matches bare rail: no added collider intrudes")
	print("FALLS LIFT ",passed," passed / ",failed," failed; wider baseline contact ",wide_after)
	quit(0 if not failed else 1)

func wagon_blocks(level: Node3D, line: PackedVector3Array, offsets: Array, heights: Array) -> Array[String]:
	var hits: Array[String] = []
	for i in range(2,line.size()-2,2):
		var p := line[i]
		var n := line[i+2]
		var forward := (n-p).slide(Vector3.UP).normalized()
		if forward.length_squared()<.1:continue
		for lateral: float in offsets:
			for height: float in heights:
				var side := forward.cross(Vector3.UP)*lateral
				var collider := blocking(level,p+side+Vector3.UP*height,n+side+Vector3.UP*height)
				if collider: hits.append("%d:%.2f:%.2f:%s" % [i,lateral,height,collider.name])
	return hits
