extends Node3D
## Entry-triggered local encounters. Shared pack per zone; health per seat.
## A full clear alone writes campaign state; the travel ledger handles rearm.
const ENEMY := preload("res://scripts/snow_enemy.gd")
# Narrow approach corridors on HighMountain.TRAIL, outside SnowCity bounds,
# Lantern Pass, ridge shops, and the mid-harbor spur. Actual terrain and
# checkpoint/structure clearance are still required before any spawn.
const ZONES := {
	"snow_east_approach": {"bounds": Rect2(83.0,-286.0,35.0,23.0), "center": Vector2(100.,-276.), "axis": Vector2(60.,-28.)},
	"snow_west_approach": {"bounds": Rect2(-152.,-485.,13.,20.), "center": Vector2(-148.,-477.), "axis": Vector2(-18.,-56.)}
}
const EXIT_MARGIN := 1.0
const CHECKPOINT_BUFFER := 23.0
const HIT_INTERVAL := 1.0
const MAX_ENTRY_SPEED := 55.0 # exceeds any authored normal ram/scoot
var main: Node3D
var high: Node3D
var zones: Dictionary = {}
var previous: Dictionary = {}
var clock := 0.0

func setup(main_: Node3D) -> Node3D:
	main = main_
	high = main.level.high
	name = "SnowEnemyEncounters"
	add_to_group("snow_enemy_encounter_director")
	for id in ZONES:
		zones[id] = {"occupants": {}, "pack": [], "health": {}, "hit_after": {}, "active": false, "max_players": 0}
	return self

func _playing() -> bool:
	return main.state == 1 and not main.guest and (main.net == null or main.net.mode == 0)

func _seat(p: Node3D) -> int:
	if not is_instance_valid(p): return 0
	for seat in main.players:
		if seat.pet == p and not seat.remote and not seat.leaving:
			return seat.slot
	return 0

func is_local_player(p: Node3D) -> bool:
	if not _playing() or _seat(p) == 0: return false
	var slot := _seat(p)
	return p.controlled and not p.menu_input_blocked and p.can_return_to_checkpoint() \
		and (not main.has_method("menu_for") or not main.menu_for(slot))

func _physically_present(p: Node3D, id: String, was_inside: bool) -> bool:
	if not is_instance_valid(p) or p.roster_dormant or p.puppet: return false
	var at := p.global_position
	var bounds: Rect2 = ZONES[id].bounds
	if was_inside: bounds = bounds.grow(EXIT_MARGIN)
	if not bounds.has_point(Vector2(at.x,at.z)): return false
	# Reject upper floors, exposed voids, and checkpoint buffers. A menu,
	# ragdoll, temporary freeze or hit does not itself count as exiting.
	if not _away_from_checkpoint(at): return false
	if was_inside:
		# Entry requires nearby actual ground, but occupancy must survive
		# ordinary high jumps, double jumps, glides and pauses in this same
		# horizontal zone. Otherwise jumping would heal/reset a pack.
		# A true vertical warp well away from this terrain still exits.
		if high.has_method("land_face_y"):
			var relative := at.y-float(high.land_face_y(at.x,at.z))
			return relative>=-5.0 and relative<=28.0
		var support := _ground(at,30.0,false)
		if not support.is_empty():
			var relative := at.y-float(support.position.y)
			return relative>=-5.0 and relative<=28.0
		# Unbaked fixture/ground with a momentary obstructed ray: retain
		# horizontal occupancy rather than silently healing under a player.
		return true
	var hit := _ground(at,4.0,false)
	return not hit.is_empty() and absf(at.y-hit.position.y)<=3.5

func _physics_process(dt: float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(high): return
	if not _playing():
		Game.snow_observe_travel(main, -1.0) # invalidate an interrupted journey
		# No invisible local host-only attacks on an online guest.
		for id in zones:
			_reset_attempt(id)
			zones[id].occupants.clear()
		previous.clear()
		return
	clock += dt
	Game.snow_observe_travel(main, dt)
	var current := {}
	for seat in main.players:
		if seat.remote or seat.leaving or not is_instance_valid(seat.pet): continue
		var p: Node3D = seat.pet
		current[seat.slot] = {"pet": p, "at": p.global_position,
			"eligible": is_local_player(p)}
	for id in zones:
		var group: Dictionary = zones[id]
		var before: Dictionary = group.occupants
		var occupants := {}
		var entry: Node3D = null
		for slot in current:
			var p: Node3D = current[slot].pet
			if not _physically_present(p, id, before.has(slot)): continue
			occupants[slot] = p
			if before.has(slot): continue
			# New/replaced/loaded/teleported seats are never a boundary crossing.
			if not previous.has(slot): continue
			var prior: Dictionary = previous[slot]
			if not is_instance_valid(prior.pet) or prior.pet != p or not prior.eligible \
					or not current[slot].eligible or dt<=0.0 or dt>.15 \
					or prior.at.distance_to(p.global_position)>MAX_ENTRY_SPEED*dt+.12:
				continue
			# If multiple seats enter on the same sample, deterministic lowest seat.
			if entry == null or slot < _seat(entry): entry = p
		group.occupants = occupants
		for slot in group.health.keys():
			if not occupants.has(slot):
				group.health.erase(slot)
				group.hit_after.erase(slot)
		if occupants.is_empty():
			if group.active: _reset_attempt(id)
			continue
		if group.active:
			_scale_pack(id)
			for slot in occupants:
				if not group.health.has(slot): group.health[slot] = 3
		# Rearming while another player is still inside never spawns under them.
		elif before.is_empty() and entry != null and Game.snow_zone_ready(id):
			_spawn(id, entry)
	previous = current

func pack_for(id: String) -> Array:
	return zones[id].pack if zones.has(id) else []

func remaining_hits(id: String, slot: int) -> int:
	return int(zones[id].health.get(slot, 3)) if zones.has(id) else 3

func _reset_attempt(id: String) -> void:
	var group: Dictionary = zones[id]
	for actor in group.pack:
		if is_instance_valid(actor):
			actor.hide()
			actor.set_physics_process(false)
			actor.set_deferred("collision_layer", 0)
			actor.queue_free()
	group.pack = []
	group.active = false
	group.max_players = 0
	group.health.clear()
	group.hit_after.clear()

func _belongs(actor: Node3D, id: String) -> bool:
	return zones.has(id) and zones[id].active and is_instance_valid(actor) and actor in zones[id].pack and actor.life > 0

func actor_defeated(actor: Node3D) -> void:
	var id: String = actor.zone_id
	if not zones.has(id) or not zones[id].active or not actor in zones[id].pack: return
	for enemy in zones[id].pack:
		if is_instance_valid(enemy) and enemy.life > 0: return
	# All authored members must have been genuinely defeated, never vanished
	# because of a cliff or a reset. Actors remain tracked through their fall.
	for enemy in zones[id].pack:
		if not is_instance_valid(enemy): return
	zones[id].active = false
	zones[id].health.clear()
	zones[id].hit_after.clear()
	Game.snow_zone_cleared(id)
	# Let the authentic defeat animation finish before recycling nodes.
	for enemy in zones[id].pack: enemy.retire_after_defeat = true
	zones[id].pack = []

func _roster_count() -> int:
	var count := 0
	for seat in main.players:
		if not seat.remote and not seat.leaving and is_instance_valid(seat.pet) and seat.pet.controlled and not seat.pet.roster_dormant:
			count += 1
	return clampi(count,1,5)

func _scale_pack(id: String) -> void:
	var group: Dictionary = zones[id]
	var n := _roster_count()
	if n <= int(group.max_players): return
	group.max_players = n
	for actor in group.pack:
		if is_instance_valid(actor) and actor.life > 0:
			actor.set_roster_size(n)

func accept_player_ram(actor: Node3D, source: Node3D, direction: Vector3, force: float, epoch: int) -> bool:
	var id: String = actor.zone_id
	if epoch <= 0 or force < 0.9 or not _belongs(actor,id) or actor.emerge_left > 0.0 or not is_local_player(source): return false
	if not zones[id].occupants.has(_seat(source)): return false
	if not _physically_present(source,id,true): return false
	var delta := actor.global_position - source.global_position
	if absf(delta.y) > 1.6 or delta.length() > 3.0: return false
	var flat := delta.slide(Vector3.UP)
	if flat.length() > 0.15 and direction.slide(Vector3.UP).normalized().dot(flat.normalized()) < 0.25: return false
	if not clear_strike(actor,source): return false
	_scale_pack(id)
	if not actor.take_ram(source, direction, epoch): return false
	if actor.life <= 0: actor_defeated(actor)
	return true

func accept_enemy_strike(actor: Node3D, target: Node3D, direction: Vector3, force: float) -> bool:
	var id: String = actor.zone_id
	if not _belongs(actor,id) or actor.emerge_left > 0.0 or not is_local_player(target): return false
	var slot := _seat(target)
	var group: Dictionary = zones[id]
	if not group.occupants.has(slot) or not _physically_present(target,id,true): return false
	if target.global_position.distance_to(actor.global_position) > actor.reach + 0.15 or not clear_strike(actor,target): return false
	if clock < float(group.hit_after.get(slot,0.0)): return false
	var left := int(group.health.get(slot,3))
	if left <= 0: return false
	left -= 1
	group.health[slot] = left
	group.hit_after[slot] = clock + HIT_INTERVAL
	if left == 0:
		# This is the same controlled, per-seat checkpoint recovery as a
		# fatal fall. Pet.faint() is for removing departing players, not death.
		target.respawn()
	else:
		target.knocked(direction.normalized()*force)
	return true

func can_body_check(source: Node3D) -> bool:
	if not is_local_player(source): return false
	for id in zones:
		if zones[id].active and zones[id].occupants.has(_seat(source)) and _physically_present(source,id,true): return true
	return false

func closest_target(id: String, at: Vector3) -> Node3D:
	var best: Node3D = null
	var distance := 16.0
	if not zones.has(id) or not zones[id].active: return null
	for slot in zones[id].occupants:
		var p: Node3D = zones[id].occupants[slot]
		if not is_local_player(p): continue
		var d := p.global_position.distance_to(at)
		if d < distance:
			best = p
			distance = d
	return best

func _away_from_checkpoint(at: Vector3) -> bool:
	for fire in main.level.campfires:
		if is_instance_valid(fire) and fire.global_position.distance_to(at) < CHECKPOINT_BUFFER: return false
	return true

func _exclude_actors() -> Array[RID]:
	var out: Array[RID] = []
	for seat in main.players:
		if is_instance_valid(seat.pet) and seat.pet is CollisionObject3D: out.append(seat.pet.get_rid())
	for id in zones:
		for actor in zones[id].pack:
			if is_instance_valid(actor): out.append(actor.get_rid())
	return out

func _ground(at: Vector3, max_rise := 2.0, walkable := true) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_rise,at-Vector3.UP*max_rise,1,_exclude_actors())
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty(): return {}
	# Both unbaked and actual baked world structure: high/Ground or
	# high/Land/Ground. Never generic "land" group, a roof or bridge.
	if hit.collider != high.get_node_or_null("Ground") and hit.collider != high.get_node_or_null("Land/Ground"): return {}
	if walkable and hit.normal.y < 0.84: return {}
	return hit

func _surface_near(at: Vector3) -> Dictionary:
	var p := at
	if high.has_method("land_face_y"): p.y = high.land_face_y(at.x,at.z)
	return _ground(p,2.8)

func _empty(at: Vector3, commander := false, exclude: Array[RID] = []) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.44 if commander else 0.42
	shape.height = 1.9 if commander else 1.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at+Vector3.UP*(shape.height*.5+.14))
	q.collision_mask = 1
	q.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func safe_movement(actor: Node3D, aim: Vector3) -> bool:
	var at := actor.global_position
	var id: String = actor.zone_id
	var bounds: Rect2 = ZONES[id].bounds
	var ahead := at + aim.normalized()*.70
	if not bounds.grow(-0.35).has_point(Vector2(ahead.x,ahead.z)) or not _away_from_checkpoint(ahead): return false
	var hit := _ground(ahead,1.0)
	if hit.is_empty() or absf(hit.position.y-at.y) > .68: return false
	return _empty(hit.position, actor.commander, [actor.get_rid()])

func clear_strike(actor: Node3D, target: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*.6,target.global_position+Vector3.UP*.6,1,[actor.get_rid(),target.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _supported_path(origin: Vector3, destination: Vector3) -> bool:
	var prior := origin
	var count := maxi(1, ceili(origin.distance_to(destination)/.9))
	for j in range(1,count+1):
		var at := origin.lerp(destination,float(j)/count)
		var hit := _surface_near(at)
		if hit.is_empty() or absf(hit.position.y-prior.y) > .78: return false
		prior = hit.position
	return true

func _spawn(id: String, player: Node3D) -> bool:
	var group: Dictionary = zones[id]
	if group.active or not is_local_player(player): return false
	var data: Dictionary = ZONES[id]
	var c: Vector2 = data.center
	var axis: Vector2 = data.axis.normalized()
	var side := Vector2(-axis.y,axis.x)
	var entrant := Vector2(player.global_position.x,player.global_position.z)
	# Fixed candidate vectors, farther approach side first. No RNG or timer.
	var sign_ := 1.0 if (entrant-c).dot(axis) < 0.0 else -1.0
	var anchors: Array[Vector2] = []
	for offset in [0.,3.,-3.,6.,-6.,9.,-9.,12.,-12.]:
		anchors.append(c+axis*float(offset))
	# Prefer a visible fair encounter distance, not the opposite end of a
	# wide region where enemies cannot even find the entering player.
	anchors.sort_custom(func(a:Vector2,b:Vector2):
		var da:=absf(a.distance_to(entrant)-7.5)
		var db:=absf(b.distance_to(entrant)-7.5)
		return a.dot(axis)*sign_>b.dot(axis)*sign_ if is_equal_approx(da,db) else da<db)
	for center in anchors:
		var locations: Array[Vector3] = []
		for i in 3:
			var sample: Vector2 = [center-side*1.5,center+side*1.5,center+axis*sign_*1.8][i]
			var hit := _surface_near(Vector3(sample.x,player.global_position.y,sample.y))
			if hit.is_empty(): break
			var grounded: Vector3 = hit.position
			if not data.bounds.grow(-.5).has_point(sample) or not _away_from_checkpoint(grounded) or not _empty(grounded,i==2): break
			var room := true
			for seat in main.players:
				if is_instance_valid(seat.pet) and seat.pet.global_position.distance_to(grounded) < 3.6:
					room = false
					break
			if not room or grounded.distance_to(player.global_position)>12.0 or not _supported_path(grounded,player.global_position): break
			locations.append(grounded+Vector3.UP*.025)
		if locations.size() != 3: continue
		group.active = true
		group.max_players = _roster_count()
		for slot in group.occupants: group.health[slot] = 3
		for i in 3:
			var enemy := ENEMY.new().build(self,id,locations[i],i==2,group.max_players)
			add_child(enemy,true)
			group.pack.append(enemy)
		return true
	# Unsafe terrain fails closed; never generate an incomplete pack or
	# retry at random underneath someone already in the area.
	return false
