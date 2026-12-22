extends RefCounted
## Authored pedestrian centerlines. Heights are sampled from the same terrain
## the player uses. Keep the wagon on its wider, independently tested loop.
const BROCK := [
	Vector2(0.25, 24.0), Vector2(0.75, 20.3), Vector2(0.75, 15.1),
	Vector2(0.75, 11.0), Vector2(0.5, 7.3),
]
const GATE := [
	# Patrol inside the rampart, alongside (not across) the central gate bay.
	# Captain Hu is large enough to block the complete public lane otherwise.
	Vector2(-96.5, -45.7), Vector2(-98.5, -45.7), Vector2(-101.0, -45.7), Vector2(-103.5, -45.7),
]
const FOREST := [
	Vector2(-119.0, -86.0), Vector2(-119.0, -92.0), Vector2(-119.0, -95.0),
	Vector2(-119.0, -101.0), Vector2(-119.0, -109.5), Vector2(-119.0, -115.5),
]
const CITY_CROSSING := [
	Vector2(-99.5, -43.0), Vector2(-111.0, -43.0), Vector2(-118.5, -44.3),
	Vector2(-119.0, -49.0), Vector2(-119.0, -62.0),
	Vector2(-119.0, -74.0), Vector2(-119.0, -87.5), Vector2(-119.0, -94.5),
]

static func lifted(terrain: Terrain, points: Array) -> Array:
	var result := []
	for p: Vector2 in points:
		result.append(Vector3(p.x, terrain.ground_y(p.x, p.y), p.y))
	return result


static func assign(npc: Npc, points: Array, terrain: Terrain, relocate := false) -> void:
	npc.path = lifted(terrain, points)
	npc.path_i = 1 if relocate else 0
	npc.extra["walking_route"] = true
	if relocate:
		npc.home = npc.path[0] + Vector3.UP * 0.10
		npc.global_position = npc.home
