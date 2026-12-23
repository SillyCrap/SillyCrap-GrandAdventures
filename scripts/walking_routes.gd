extends RefCounted
## Authored pedestrian centerlines. Heights are sampled from the same terrain
## the player uses. Keep the wagon on its wider, independently tested loop.
const BROCK := [
	Vector2(0.25, 24.0), Vector2(0.75, 20.3), Vector2(0.75, 15.1),
	Vector2(0.75, 11.0), Vector2(0.5, 7.3),
]
## Jade Valley (scripts/world/jade_town.gd). Captain Hu's beat is inside the East Gate, along the south side of the street
## (the noodle shop's stairs come down on the other): he's large enough to block the way through it.
const GATE := [Vector2(-104.6, -56.8), Vector2(-109.0, -56.4), Vector2(-114.0, -56.6)]
## Forest Monk Jin's, round the garden behind the hall.
const GARDEN := [Vector2(-116.6, -128.0), Vector2(-116.4, -124.2), Vector2(-118.0, -121.4), Vector2(-121.8, -120.9), Vector2(-124.2, -121.5)]
## Stallkeeper Lan's, up and down the market.
const MARKET := [Vector2(-117.4, -58.6), Vector2(-117.0, -64.2), Vector2(-117.3, -72.0), Vector2(-117.7, -79.4), Vector2(-117.9, -86.4)]
## Two games of Bao and Mei Mei's: round and round the roundabout, and running back to the slide's steps for another go.
const ROUND := [Vector2(-124.6, -73.2), Vector2(-125.7, -71.1), Vector2(-128.2, -71.1), Vector2(-129.4, -73.2), Vector2(-128.2, -75.4), Vector2(-125.7, -75.4)]
const SLIDE := [Vector2(-132.6, -73.4), Vector2(-132.4, -79.5), Vector2(-132.2, -86.0), Vector2(-133.2, -89.2)]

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
