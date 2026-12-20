extends SceneTree

var space: PhysicsDirectSpaceState3D
var issues: Array[String] = []
var tests := 0
var approach_sites := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	tests += 1
	if not ok: issues.append(why)

func down(point: Vector3, start: float, end_: float) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * start, point + Vector3.UP * end_, 1))

func clear_at(point: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = .46
	capsule.height = 1.78
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1 | 8
	q.shape = capsule
	q.transform.origin = point + Vector3.UP * 1.02
	return space.intersect_shape(q, 1).is_empty()

func route(start: Vector3, direction: Vector3, radius: float) -> bool:
	# Start outside the square trigger (incl. diagonals) and walk in along
	# continuous floor slices, with clearance for a conservative capsule.
	var length := (radius + .30) / maxf(absf(direction.x), absf(direction.z))
	var current := start
	for i in range(1, ceili(length / .4) + 1):
		var step := start + direction * (i * .4)
		step.y = current.y
		var hit := down(step, .42, -.45)
		if hit.is_empty() or hit.normal.y < .80 or absf(hit.position.y - current.y) > .36 or not clear_at(hit.position):
			return false
		current = hit.position
	return true

func exact_body_land(point: Vector3) -> bool:
	var body := BoxShape3D.new()
	body.size = Vector3(1.10, 1.70, 1.10)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = 1 | 8
	q.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * .85)
	if not space.intersect_shape(q, 1).is_empty():
		return false
	q.motion = Vector3(0, -1.30, 0)
	var blend := space.cast_motion(q)
	return blend.size() == 2 and blend[0] > .52 and blend[0] < .86

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	for i in 16:
		await physics_frame
	space = game.get_world_3d().direct_space_state
	var state = root.get_node("Game")
	var placements = load("res://scripts/upper_route_checkpoints.gd")
	var by_site := {}
	for fire in game.level.campfires:
		var key := String(fire.get_meta("checkpoint_site", ""))
		check(not key.is_empty(), "unattributed fire at " + str(fire.global_position))
		check(not by_site.has(key), "duplicate coverage ID: " + key)
		by_site[key] = fire
		var pads: PackedVector3Array = fire.seat_pads
		check(pads.size() == 5, "five seated pads at " + key)
		var center: Vector3=fire.checkpoint_position()
		var registered: PackedVector3Array=state._checkpoint_site_pads.get(Vector3i((center*10.0).round()),PackedVector3Array())
		check(registered==pads,"five pads actually registered with the respawn service at "+key)
		for i in pads.size():
			var p: Vector3 = pads[i]
			check(exact_body_land(p), "full-width body settles on safe floor " + key + " seat " + str(i + 1))
			var survey := down(p, .1, -1.38)
			check(not survey.is_empty(), "safe floor " + key + " seat " + str(i + 1))
			if not survey.is_empty():
				check(absf(survey.position.y + 1.0 - p.y) < .014, "height snapped " + key + " seat " + str(i + 1))
				check(clear_at(survey.position), "capsule head/body clearance " + key + " seat " + str(i + 1))
			for j in range(i):
				var gap := Vector2(p.x - pads[j].x, p.z - pads[j].z).abs()
				check(gap.length() >= 1.25 and maxf(gap.x, gap.y) > 1.12, "wide seats do not overlap " + key)
	for site_id in by_site:
		var fire = by_site[site_id]
		for pad: Vector3 in fire.seat_pads:
			for other_id in by_site:
				if site_id == other_id:
					continue
				var other = by_site[other_id]
				for child in other.get_children():
					if child is CollisionShape3D and child.shape is BoxShape3D:
						var d: Vector3 = child.to_local(pad).abs()
						var bounds: Vector3 = child.shape.size * .5 + Vector3(.46, 1.0, .46)
						check(d.x > bounds.x or d.y > bounds.y or d.z > bounds.z,
								"seat at " + site_id + " overlaps " + other_id + " trigger")
	for map_site in game.exploration_map._sites():
		check(by_site.has(map_site.id), "no campfire for live atlas location " + String(map_site.id))
	for row: Array in placements.SITES:
		var fire = by_site.get(row[3])
		check(is_instance_valid(fire), "missing authored campfire " + String(row[3]))
		if not is_instance_valid(fire):
			continue
		var center: Vector3 = fire.global_position
		var found := false
		for d in 16:
			var angle := TAU * float(d) / 16.0
			if route(center, Vector3(cos(angle), 0, sin(angle)), row[2]):
				found = true
				break
		check(found, "no capsule-clear walk-in from outside fire trigger: " + String(row[3]))
		if found: approach_sites += 1
		if row[3] in ["mount_gloom", "gloom_wharf", "brassworks"]:
			for pool in game.level.gloom.lava_pools:
				for point in [center] + Array(fire.seat_pads):
					var clearance := Vector2(point.x - pool[0].x, point.z - pool[0].z).length()
					check(clearance > float(pool[1]) + .48, "lava clearance " + String(row[3]))
	if "--walk" in OS.get_cmdline_user_args():
		await _real_crossings(game,by_site,state)
	print("CHECKPOINT COVERAGE ", by_site.size(), " fires; ", game.exploration_map._sites().size(),
			" live atlas sites; ", approach_sites, " traversable authored approaches; ", tests, " checks")
	for issue in issues: push_error(issue)
	quit(0 if issues.is_empty() else 1)


func _real_crossings(game: Node, by_site: Dictionary, state: Node) -> void:
	# Actual controlled bodies for the five route types least like a flat
	# plaza: slope, overlook trail, low cave, buried branch and high deck.
	game.start(4,0)
	for pl in game.players:
		pl.pet.forced = {"move":Vector3.ZERO}
	await _walk_ticks(24)
	var target_ids := ["west_pass","glacier_overlook","bee_cave_interior","honeyvein_lower","bear_watch_terrace"]
	for i in target_ids.size():
		var key: String = target_ids[i]
		if not by_site.has(key):
			continue
		var fire: Node3D = by_site[key]
		var radius := 0.0
		for child in fire.get_children():
			if child is CollisionShape3D and child.shape is BoxShape3D:
				radius = child.shape.size.x*.5
				break
		check(radius>0.0,"missing physical trigger at "+key)
		if radius<=0.0:
			continue
		var seat := i+1
		var pet = game.player(seat).pet
		var saved := PackedVector3Array()
		for slot in range(1,6):
			saved.append(state.checkpoint_for(slot))
		var arrived := false
		for d in 16:
			var theta := TAU*float(d)/16.0
			var direction := Vector3(cos(theta),0,sin(theta))
			if not route(fire.global_position,direction,radius+.43):
				continue
			var length := (radius+.73)/maxf(absf(direction.x),absf(direction.z))
			var start := down(fire.global_position+direction*length,1.6,-3.25)
			if start.is_empty():
				continue
			pet.global_position = start.position+Vector3.UP*.12
			pet.velocity = Vector3.ZERO
			pet.forced = {"move":Vector3.ZERO}
			await _walk_ticks(5)
			pet.forced = {"move":-direction*.68}
			for t in 110:
				await physics_frame
				if state.checkpoint_for(seat).is_equal_approx(fire.checkpoint_position()):
					arrived=true
					break
			pet.forced = {"move":Vector3.ZERO}
			if arrived:
				break
		check(arrived,"P%d could not walk up to %s through a verified corridor"%[seat,key])
		if arrived:
			for other in range(1,6):
				if seat!=other:
					check(state.checkpoint_for(other).is_equal_approx(saved[other-1]),
						"P%d crossing at %s changed P%d"%[seat,key,other])
			pet.respawn()
			await _walk_ticks(35)
			check(pet.is_on_floor() and pet.global_position.distance_to(state.checkpoint_spawn_for(seat))<1.45,
				"actual respawn floor at "+key)
			print("LIVE CHECKPOINT WALK P%d %s"%[seat,key])


func _walk_ticks(frames: int) -> void:
	for i in frames:
		await physics_frame

