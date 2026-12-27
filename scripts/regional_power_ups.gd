extends RefCounted
## Predictable good finds along newer routes, rather than only randomly at the
## starting grove. All spawn off the route's center; no pickups on bridges.
const SITES := [
	["HoneyBog", "honey", Vector3(-187.4, -31.35, -94.2), Vector2(0.2, 1.0)],
	["CloudDock", "gloves", Vector3(57.4, 32.2, -65.2), Vector2(1.0, 0.10)],
	["WestSpires", "gloves", Vector3(-8.0, 104.0, -576.0), Vector2(0.14, 1.0)],
	["AlfsPlateau", "honey", Vector3(197.0, 115.53, -633.5), Vector2(-1.0, 0.20)],
	["Frostbite", "giant", Vector3(-75.0, 185.0, -762.0), Vector2(0.1, 1.0)],
	["JadeiteExchange", "gloves", Vector3(-46.0, -205.0, -125.0), Vector2(-0.1, 1.0)],
	["GoldenHoneyChasm", "gloves", Vector3(264.8, -203.0, -268.9), Vector2(-0.8, -0.6)],
	["GloomWharf", "gloves", Vector3(-168.5, 172.84, -908.6), Vector2(-1.0, 0.20)],
	["BearSummit", "giant", Vector3(2.0, 192.0, -918.0), Vector2(1.0, 0.10)],
	# Fixed player-only berries regenerate using the normal 25s timer.
	# Spread around the flat fight floor and sheltered arrival shoulder.
	["PitGlovesWest", "gloves", Vector3(-170.,109.,-644.),Vector2(-1.,0.)],
	["PitGlovesEast", "gloves", Vector3(-150.,109.,-644.),Vector2(1.,0.)],
	["PitGlovesNorth", "gloves", Vector3(-160.,109.,-655.),Vector2(0.,-1.)],
	["PitHoneySouthWest","honey",Vector3(-167.,109.,-636.),Vector2(-1.,.5)],
	["PitHoneySouthEast","honey",Vector3(-153.,109.,-636.),Vector2(1.,.5)],
	["PitHoneyNorthWest","honey",Vector3(-167.,109.,-652.),Vector2(-.8,-.45)],
	["PitHoneyNorthEast","honey",Vector3(-153.,109.,-652.),Vector2(.8,-.45)],
	["PitGiantWest","giant",Vector3(-167.,109.,-644.),Vector2(0.,-1.)],
	["PitGiantEast","giant",Vector3(-153.,109.,-644.),Vector2(0.,1.)],
	["PitArrivalGloves","gloves",Vector3(-159.,112.7,-584.),Vector2(-1.,0.)],
	["PitTierGloves","gloves",Vector3(-181.8,116.5,-645.),Vector2(-1.,0.)],
	["PitTierHoney","honey",Vector3(-184.3,117.32,-649.4),Vector2(0.,-1.)],
]
const SOLIDS := 1 | 8


static func _floor(space: PhysicsDirectSpaceState3D, at: Vector3, rise: float, drop: float) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * rise, at - Vector3.UP * drop, SOLIDS))


static func _shelf(space: PhysicsDirectSpaceState3D, anchor: Vector3, toward: Vector2) -> Vector3:
	var center := _floor(space, anchor, 2.0, 2.1)
	if center.is_empty() or not center.collider is StaticBody3D:
		return Vector3.INF
	var start: Vector3 = center.position
	var side := Vector3(toward.x, 0.0, toward.y).normalized()
	for d in [2.3, 3.0, 1.7]:
		for yaw in [0.0, -PI * 0.33, PI * 0.33, -PI * 0.66, PI * 0.66, PI]:
			var step: Vector3 = side.rotated(Vector3.UP, yaw) * d
			var p := start
			var passed := true
			for f in [0.25, 0.5, 0.75, 1.0]:
				var hit := _floor(space, start + step * f, 0.50, 0.52)
				if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y < 0.77:
					passed = false
					break
				var to: Vector3 = hit.position
				var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.52,
					to + Vector3.UP * 0.52, SOLIDS)
				if not space.intersect_ray(q).is_empty():
					passed = false
					break
				p = to
			if not passed:
				continue
			for edge in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.ZERO]:
				var edge_p: Vector3 = p + edge * 0.48
				var lip := _floor(space, edge_p, 0.18, 0.22)
				var head := PhysicsRayQueryParameters3D.create(edge_p + Vector3.UP * 0.20,
					edge_p + Vector3.UP * 1.95, SOLIDS)
				head.hit_from_inside = true
				if lip.is_empty() or lip.normal.y < 0.80 or not space.intersect_ray(head).is_empty():
					passed = false
					break
			if passed:
				return p + Vector3.UP * 0.04
	return Vector3.INF


static func install(main) -> void:
	# Wait until the terrain, decks and authored cave floor are in the physics space.
	if not is_instance_valid(main) or not main.is_inside_tree():
		return
	var tree: SceneTree = main.get_tree()
	await tree.physics_frame
	if not is_instance_valid(main) or not main.is_inside_tree():
		return
	await tree.physics_frame
	if not is_instance_valid(main) or main.guest or not main.is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var missing:Array=[]
	for row: Array in SITES:
		if not _install_one(main,space,row):missing.append(row)
	if missing.is_empty():return
	# An initially cold physical region is NOT a failed permanent spawn.
	# Retry only one unresolved, nearby authored shelf per second. Never
	# touch an existing pickup, its current power, drop or respawn timer.
	var timer:=Timer.new()
	timer.name="RegionalBerrySiteRetry";timer.wait_time=1.;timer.process_callback=Timer.TIMER_PROCESS_PHYSICS
	main.add_child(timer)
	timer.timeout.connect(func():
		if main.guest:
			timer.stop();timer.queue_free();return
		if not main.is_playing():return
		var nearby:Array=[]
		for row in missing:
			for pl in main.players:
				if pl.leaving or not is_instance_valid(pl.pet):continue
				var at:Vector3=pl.pet.global_position
				if absf(at.y-row[2].y)<28. and at.distance_to(row[2])<72.:
					nearby.append(row);break
		if nearby.is_empty():return
		# Rotate failed nearby candidates: one unavailable shelf cannot
		# prevent another valid point in the same district being retried.
		var row:Array=nearby[0]
		missing.erase(row)
		if not _install_one(main,main.get_world_3d().direct_space_state,row):missing.append(row)
		if missing.is_empty():timer.stop();timer.queue_free()
	)
	timer.start()


static func _install_one(main,space:PhysicsDirectSpaceState3D,row:Array)->bool:
	if not is_instance_valid(main) or main.guest:return false
	var key:="RegionalBerry"+String(row[0])
	if main.get_node_or_null(key)!=null:return true
	var at := _shelf(space, row[2], row[3])
	if not at.is_finite():return false
	var pu := PowerUp.new().build(at, main, row[1])
	pu.name = key
	# The fight pit is a deliberate power-up playground. Its fixed
	# pickups display the same existing ability icon above the berry.
	if String(row[0]).begins_with("Pit"):
		pu.icon.texture=PowerUp.icon_texture(row[1])
		pu.icon.pixel_size=.007
		pu.icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		pu.icon.position=Vector3.UP*.92
		pu.icon.visible=true
	pu.add_to_group("regional_powerup")
	main.add_child(pu)
	main.powerups.append(pu)
	return true
