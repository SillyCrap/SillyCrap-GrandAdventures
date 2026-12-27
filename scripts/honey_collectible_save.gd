extends RefCounted
## Versioned scene-snapshot data for the finite authored honey pots. Ambient
## bear-fight refill drops are not tagged and are intentionally regenerable.
const KEY := "honey_collectibles_v2"
const LEGACY_KEY := "honey_left"
const POUCH_CREDIT := "recoverable_pouch_credit"
const POUCH_CREDIT_BY_SEAT := "recoverable_pouch_credit_by_seat"

static func capture(main: Node) -> Dictionary:
	var level: Node = main.get("level")
	if not is_instance_valid(level):
		return {KEY: {}, LEGACY_KEY: [], POUCH_CREDIT: 0, POUCH_CREDIT_BY_SEAT: {}}
	var sites: Dictionary = level.get_meta(&"honey_collectible_sites", {})
	var snapshot := {}
	var legacy := []
	var pouch_credit := 0
	var credit_by_seat := {}
	for id in sites:
		snapshot[id] = "taken"
	for n in main.get_tree().get_nodes_in_group("honey"):
		if n is HoneyPot and main.is_ancestor_of(n) and not n.is_queued_for_deletion():
			snapshot[n.collectible_id] = "pot"
			var point := _legacy_point(n.collectible_id, n.authored_world_site)
			legacy.append([point.x, point.y])
	# An authored ID remains recoverable at its original site even when the thief
	# reaches the den. An active chase preserves one loose drop at the recorded origin.
	for n in main.get_tree().get_nodes_in_group("folk"):
		if not main.is_ancestor_of(n) or n.get("role") != "cat":
			continue
		var cargo: Dictionary = n.get("extra")
		# Saving ends the NPC chase. Unconsumed theft from the shared pouch
		# is returned to the saved balance, not duplicated as another pot.
		if cargo.get("carrying",false) and cargo.get("stolen_from_pouch",false):
			pouch_credit += 1
			var slot := clampi(int(cargo.get("stolen_pouch_seat",1)),1,5)
			credit_by_seat[slot] = int(credit_by_seat.get(slot,0))+1
		var id := str(cargo.get("stolen_authored_honey", ""))
		var anchor: Variant = cargo.get("stolen_honey_anchor")
		if cargo.get("carrying", false) and sites.has(id) and snapshot[id] == "taken" and anchor is Vector3 and anchor.is_finite():
			snapshot[id] = [anchor.x, anchor.y, anchor.z]
			var origin: Vector3 = sites[id]
			var point := _legacy_point(id, origin)
			legacy.append([point.x, point.y])
	for n in main.get_tree().get_nodes_in_group("authored_honey_drop"):
		if n is HoneyDrop and main.is_ancestor_of(n) and not n.collected and not n.is_queued_for_deletion():
			var pos: Vector3 = (n.get_parent() as Node3D).to_global(n.persistence_position)
			if n.persistence_fallback_world.is_finite():
				var origin: Vector3 = sites.get(n.collectible_id, n.persistence_fallback_world)
				if pos.distance_to(origin) >= 12.0:
					pos = n.persistence_fallback_world
			snapshot[n.collectible_id] = [pos.x, pos.y, pos.z]
			# Old builds can at least restore an intact pot for a pending drop.
			if sites.has(n.collectible_id):
				var at: Vector3 = sites[n.collectible_id]
				var point := _legacy_point(n.collectible_id, at)
				legacy.append([point.x, point.y])
	for drop in main.get_tree().get_nodes_in_group("recoverable_pouch_honey"):
		if drop is HoneyDrop and main.is_ancestor_of(drop) and not drop.collected and not drop.is_queued_for_deletion():
			pouch_credit += 1
			var slot := clampi(int(drop.get_meta("stolen_pouch_seat",1)),1,5)
			credit_by_seat[slot] = int(credit_by_seat.get(slot,0))+1
	return {KEY: snapshot, LEGACY_KEY: legacy, POUCH_CREDIT: pouch_credit, POUCH_CREDIT_BY_SEAT: credit_by_seat}

static func restore(main: Node, data: Dictionary) -> void:
	var authored: Variant = data.get(KEY)
	var legacy: Variant = data.get(LEGACY_KEY)
	# Missing/malformed legacy lists are not an instruction to remove all pots.
	var legacy_valid: bool = legacy is Array and legacy.all(_valid_legacy_pair)
	if not authored is Dictionary and not legacy_valid:
		return
	for n in main.get_tree().get_nodes_in_group("honey"):
		if not (n is HoneyPot and main.is_ancestor_of(n)) or n.is_queued_for_deletion():
			continue
		if authored is Dictionary:
			# Unknown/newly placed IDs remain untouched.
			var state: Variant = authored.get(n.collectible_id, "pot")
			if state is String and state == "taken":
				_retire(n)
			elif state is Array and state.size() == 3 and state.all(_finite_number):
				var pos := Vector3(float(state[0]), float(state[1]), float(state[2]))
				if pos.distance_to(n.authored_world_site) < 12.0:
					var drop := HoneyDrop.new().build((n.get_parent() as Node3D).to_local(pos), n.collectible_id)
					n.get_parent().add_child(drop)
					_retire(n)
		elif not legacy.any(func(xz): return _legacy_point(n.collectible_id, n.authored_world_site).distance_to(Vector2(xz[0], xz[1])) < 0.5):
			_retire(n)

# Coordinate IDs encode the original old-format honey_left key. Explicitly
# retaining that ID when a pot is moved must also preserve legacy saves.
static func _legacy_point(id: String, current_site: Vector3) -> Vector2:
	var parts := id.split(":")
	if parts.size() == 3 and parts[0] == "pot" and parts[1].is_valid_int() and parts[2].is_valid_int():
		return Vector2(int(parts[1]), int(parts[2]))*.01
	return Vector2(current_site.x, current_site.z)

static func _retire(pot: HoneyPot) -> void:
	pot.broken = true
	pot.remove_from_group("honey")
	pot.remove_from_group("honeypot")
	pot.queue_free()

static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func _valid_legacy_pair(xz: Variant) -> bool:
	return xz is Array and xz.size() == 2 and xz.all(_finite_number)
