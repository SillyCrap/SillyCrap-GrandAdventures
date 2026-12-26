extends RefCounted
## Host-local shared clearance cooldowns. Live enemy occupancy/partial attempts
## belong to the director, never the save. A cleared zone receives exactly two
## qualified distinct-settlement arrivals before becoming eligible on fresh entry.
const ZONES := ["snow_east_approach", "snow_west_approach", "snow_lowland_west_pass", "snow_upper_east_approach", "snow_spires_approach", "snow_high_ridge_approach", "snow_manor_road_approach", "snow_mine_approach", "snow_camper_approach"]
const REQUIRED_TRAVELS := 2
const ARRIVAL_DWELL := 0.65
const MIN_ROUTE_DISTANCE := 18.0
const MIN_ROUTE_TIME := 2.0
# Bound continuous tracking even for fast/airborne heroes; teleporting is not
# travel. A large physics discontinuity invalidates the whole in-flight journey.
const MAX_SAMPLE_SPEED := 55.0
const MAX_SAMPLE_GAP := 0.15

var _remaining := {}
var _journeys := {}
var _edge_credit := {}
var _clock := 0
var _world_id := 0

func ready(zone_id: String) -> bool:
	return zone_id in ZONES and int(_remaining.get(zone_id, 0)) == 0

func cleared(zone_id: String) -> void:
	if ready(zone_id):
		_remaining[zone_id] = REQUIRED_TRAVELS

func save_state() -> Dictionary:
	var result := {}
	for id in ZONES:
		var n := int(_remaining.get(id, 0))
		if n > 0: result[id] = n
	return result

func reset() -> void:
	_remaining.clear()
	_reset_journeys()
	_world_id = 0

func restore(data: Variant) -> void:
	reset()
	if not data is Dictionary: return
	for id in ZONES:
		var value: Variant = data.get(id)
		if (value is int or value is float) and is_finite(float(value)) and float(value) in [1.0, 2.0]:
			_remaining[id] = int(value)

func _reset_journeys() -> void:
	_journeys.clear()
	_edge_credit.clear()
	_clock = 0

func _invalidate(slot: int, instance_id: int) -> void:
	if _journeys.has(slot) and _journeys[slot].actor == instance_id:
		_journeys.erase(slot)

## Same directed journey by a split party is one shared travel even if its
## members arrive on different ticks. A later departure of the same edge is
## a new actual journey; a reverse edge is distinct. No first-discovery flag.
func _qualified_arrival(origin: String, destination: String, left_at: int) -> void:
	var edge := origin + ">" + destination
	if int(_edge_credit.get(edge, -1)) >= left_at:
		return
	_edge_credit[edge] = _clock
	for id in ZONES:
		var n := int(_remaining.get(id, 0))
		if n > 1: _remaining[id] = n - 1
		elif n == 1: _remaining.erase(id)

func _record(slot: int, actor: int, at: Vector3, town: String, origin_core: String, grounded: bool, dt: float) -> void:
	var j: Dictionary = _journeys.get(slot,{})
	if j.is_empty() or j.actor != actor or at.distance_to(j.last) > MAX_SAMPLE_SPEED*dt+0.12:
		j = {"actor":actor,"last":at,"origin":"","origin_at":at,"candidate":"","dwell":0.0,"left":-1,"time":0.0}
		_journeys[slot] = j
	j.last = at
	if not str(j.origin).is_empty():
		# Hysteresis is based on the actual expanded origin boundary, not marker jitter.
		if origin_core == j.origin:
			j.left=-1; j.time=0.0
		elif j.left < 0:
			j.left=_clock
		if j.left >= 0:
			j.time += dt
	if not grounded or town.is_empty():
		j.candidate = ""; j.dwell = 0.0
		return
	if town != j.candidate:
		j.candidate = town; j.dwell = 0.0
	j.dwell += dt
	if j.dwell < ARRIVAL_DWELL or j.origin == town:
		return
	if not str(j.origin).is_empty():
		# Neighbouring town catchments may overlap. Do not rebase early on
		# the first edge of a destination while still inside the origin.
		if j.left < 0 or at.distance_to(j.origin_at) < MIN_ROUTE_DISTANCE or j.time < MIN_ROUTE_TIME:
			return
		_qualified_arrival(j.origin,town,j.left)
	# This arrival becomes the next origin, even if a teleported/short approach
	# was invalidated. Standing at spawn never counts as a travel.
	j.origin = town; j.origin_at=at; j.left=-1; j.dist=0.0; j.time=0.0

func observe(main, game, dt: float) -> void:
	if not is_instance_valid(main) or main.guest or not main.is_playing() or not main.exploration_map:
		_reset_journeys()
		_world_id=0
		return
	var world_id: int = main.get_instance_id()
	if _world_id != world_id:
		_reset_journeys()
		_world_id = world_id
	if not is_finite(dt) or dt <= 0.0 or dt > MAX_SAMPLE_GAP:
		_reset_journeys()
		return
	_clock += 1
	var seen := {}
	for pl in main.players:
		if pl == null or pl.leaving or not is_instance_valid(pl.pet):
			continue
		var pet = pl.pet
		var slot: int = pl.slot
		if pl.remote:
			# Only an admitted, fresh, unblocked authoritative host avatar
			# may contribute. Pauses, disconnects and missing transport
			# invalidate its journey instead of inventing travel credit.
			var net = main.get("net")
			if not is_instance_valid(net) or net.mode!=1 or not net.has_method("snow_remote_ready") or not net.snow_remote_ready(slot):
				_journeys.erase(slot)
				continue
		if main.player(slot) != pl or game.wallet_owner(pet) != slot:
			continue
		if not pet is CharacterBody3D or not pet.can_return_to_checkpoint() or not pet.global_position.is_finite():
			_journeys.erase(slot)
			continue
		seen[slot] = true
		if pet.has_meta("dev_encounter_practice"):continue
		var actor: int = pet.get_instance_id()
		# Even a same-town checkpoint respawn can invalidate an in-progress journey.
		var reset_track := _invalidate.bind(slot, actor)
		if not pet.respawned.is_connected(reset_track):
			pet.respawned.connect(reset_track)
		var at: Vector3 = pet.global_position
		var origin: String = str(_journeys.get(slot,{}).get("origin",""))
		var expanded: String = main.exploration_map.snow_travel_town(at, origin, 3.0)
		var town: String = main.exploration_map.snow_travel_town(at)
		_record(slot,actor,at,town,expanded,pet.is_on_floor(),dt)
	for slot in _journeys.keys():
		if not seen.has(slot): _journeys.erase(slot)
