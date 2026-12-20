extends RefCounted
## Underground profiles reduce sky fill in one camera instead of darkening
## the shared world. Authored lamps, emissive materials and shafts are untouched.

static func bee_depth(feet: Vector3, cover: float) -> float:
	if not BeeCavePassage.protects_fall(feet):
		return 0.0
	# The mouth and the cold skylight stay naturally bright. Past the bend,
	# indirect daylight falls away and the authored honey lamps take over.
	var past_mouth := smoothstep(150.0, 175.0, -feet.z)
	var below_roof := 1.0 - smoothstep(-41.0, -30.0, feet.y)
	return clampf(cover * past_mouth * below_roof, 0.0, 1.0)


static func local_ambient(existing_energy: float, enclosure: float, minimum_scale: float) -> float:
	# Retain a small legibility floor, not a second universal key light.
	return existing_energy * lerpf(1.0, minimum_scale, clampf(enclosure, 0.0, 1.0))
