extends RefCounted
## Default-unwired boundary policy for an already-authoritative streaming
## provider. This does NOT infer ownership from height or atlas pins.
## Resolver signature: (explicit_stratum:String, exact_world_point:Vector3,
## intent:String) -> {"state":String,"keys":Array|PackedStringArray}.
## READY = native verified resident; FULL = known complete fallback world;
## VOID = authority confirms authored empty space (allow original falls);
## PENDING/FAILED/UNKNOWN all fail closed for expected streamed geometry.
const CLEAR_STATES := ["ready","full"]
const MAX_SEGMENTS := 64
const EDGE_MARGIN := .012  # keep the capsule just inside the last safe footprint
# Conservative square around the round capsule (extra corner coverage is
# intentional at shared-cell seams).
const FOOTPRINT := [
	Vector2.ZERO,Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1),
	Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)
]


## Check the actual grounded horizontal displacement at the original Y and
## along its proposed XYZ sweep. Clip only horizontal displacement; preserve
## gravity/downward floor snap on a certified current footprint. Airborne
## long jumps, elevators, respawns and other discontinuities require separate
## explicit destination/route reservations before initiating the transition.
static func clip_grounded_motion(feet: Vector3, motion: Vector3, radius: float,
		stratum: String, resolver: Callable, known_current_ready := false,
		max_step := .22) -> Dictionary:
	if not feet.is_finite() or not motion.is_finite() or not is_finite(radius) or radius <= 0.0 			or not is_finite(max_step) or max_step <= 0.0 or stratum.is_empty() or not resolver.is_valid():
		return _result(Vector3.ZERO,0.0,"invalid_input",PackedStringArray(),true)
	var requests := {}
	if not known_current_ready:
		var initial := _footprint(feet,radius,stratum,resolver,requests)
		if initial!="ready":
			# This indicates activation/admission was incomplete. A caller
			# must keep this one body safe; do not emit death/respawn or
			# assume the next lower stratum is its floor.
			return _result(Vector3.ZERO,0.0,"current_"+initial,_keys(requests),true)
	var distance := Vector2(motion.x,motion.z).length()
	if distance < .000001:
		return _result(motion,1.0,"ready",_keys(requests),false)
	var step := minf(max_step,maxf(.025,radius*.5))
	var segments := ceili(distance/step)
	if segments>MAX_SEGMENTS:
		# An oversized discontinuity requires explicit route admission;
		# never silently leap over unsampled collision.
		return _result(Vector3(0,motion.y,0),0.0,"requires_destination_reservation",_keys(requests),false)
	var lo := 0.0
	for segment in range(1,segments+1):
		var hi := float(segment)/segments
		var state := _footprint(feet+motion*hi,radius,stratum,resolver,requests)
		if state=="ready":
			lo=hi
			continue
		var blocked_state := state
		# Bound the last certified continuous footprint before the first
		# missing cell. No teleport: only reduce this tick's displacement.
		for _i in 8:
			var mid := (lo+hi)*.5
			if _footprint(feet+motion*mid,radius,stratum,resolver,requests)=="ready":
				lo=mid
			else:
				hi=mid
		var fraction := maxf(0.,lo-EDGE_MARGIN/distance)
		return _result(Vector3(motion.x*fraction,motion.y,motion.z*fraction),
			fraction,blocked_state,_keys(requests),false)
	return _result(motion,1.0,"ready",_keys(requests),false)


## A separate exact destination intent for seat spawn/respawn, ferry,
## elevator, mine/portal and bubble return. The provider's destination
## resolver MUST include actual floor/headroom/route readiness; a coordinate
## alone or a successful movement sweep is not destination certification.
## Request every pending key across all active seats, never just first seat.
static func reserve_destinations(targets: Array, resolver: Callable) -> Dictionary:
	if targets.is_empty() or not resolver.is_valid():
		return {"allowed":false,"rows":[],"requests":PackedStringArray(),"reason":"invalid_targets"}
	var rows: Array[Dictionary] = []
	var requests := {}
	var allowed := true
	for entry: Variant in targets:
		if not entry is Dictionary or not entry.get("at") is Vector3 or not entry.at.is_finite() 				or not entry.get("stratum") is String or String(entry.stratum).is_empty():
			return {"allowed":false,"rows":[],"requests":_keys(requests),"reason":"invalid_targets"}
		var state := _state(resolver,String(entry.stratum),entry.at,"destination",requests)
		var ok := state in CLEAR_STATES
		allowed=allowed and ok
		rows.append({"stratum":entry.stratum,"at":entry.at,"state":state,"allowed":ok})
	return {"allowed":allowed,"rows":rows,"requests":_keys(requests),
		"reason":"ready" if allowed else "destination_not_ready"}


static func _footprint(at: Vector3, radius: float, stratum: String,
		resolver: Callable, requests: Dictionary) -> String:
	var result := "ready"
	for offset: Vector2 in FOOTPRINT:
		var at_sample := at + Vector3(offset.x*radius,0,offset.y*radius)
		var state := _state(resolver,stratum,at_sample,"walk",requests)
		# Original authored falls/edges retain their physics. Do not turn
		# missing expected terrain into VOID when constructing the resolver.
		if state in CLEAR_STATES or state=="void": continue
		if result=="ready" or state=="failed" or (state=="unknown" and result=="pending"):
			result=state
	return result


static func _state(resolver: Callable, stratum: String, at: Vector3,
		intent: String, requests: Dictionary) -> String:
	var info: Variant = resolver.call(stratum,at,intent)
	if not info is Dictionary or not info.get("state") is String:
		return "unknown"
	var state: String = info.state
	if not state in ["ready","full","void","pending","failed","unknown"]:
		return "unknown"
	if state=="pending":
		var keys: Variant = info.get("keys",[])
		if keys is Array or keys is PackedStringArray:
			for key: Variant in keys:
				if key is String and not key.is_empty(): requests[String(key)]=true
	return state


static func _keys(requests: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in requests: out.append(key)
	out.sort()
	return out


static func _result(motion: Vector3, fraction: float, reason: String,
		requests: PackedStringArray, current_unready: bool) -> Dictionary:
	return {"motion":motion,"safe_fraction":fraction,"blocked":fraction<1.0,
		"reason":reason,"requests":requests,"current_unready":current_unready}
