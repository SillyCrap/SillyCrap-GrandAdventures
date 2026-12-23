extends RefCounted
## Low camera-local fill. The daylight environment remains a moving reference
## for weather and split-screen players who are not underground.
const MINE_FLOOR := 0.066
const CAVE_FLOOR := 0.078
const COURT_FLOOR := 0.10                          # (the Queen's hall: a hole in the roof, and lanterns. Otherwise it's dark in there)
const MINE_TINT := Color("#879eac")
const CAVE_TINT := Color("#aaa09a")
const DEEP_MINE_CEILING := -151.0


static func apply(view: Environment, outside: Environment, cover: float, mine: float, court: float) -> void:
	var shelter := clampf(cover, 0.0, 1.0)
	var closed := clampf(mine, 0.0, 1.0)
	var inner := clampf(court, 0.0, 1.0)
	var fill := minf(outside.ambient_light_energy, lerpf(CAVE_FLOOR, COURT_FLOOR, inner))
	var cave_amount := maxf(shelter, closed)
	view.ambient_light_source = outside.ambient_light_source
	view.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if cave_amount > .78 else outside.reflected_light_source
	view.ambient_light_energy = lerpf(lerpf(outside.ambient_light_energy, fill, shelter),
		minf(outside.ambient_light_energy, MINE_FLOOR), closed)
	view.ambient_light_sky_contribution = outside.ambient_light_sky_contribution * (1.0 - cave_amount)
	view.ambient_light_color = outside.ambient_light_color.lerp(CAVE_TINT.lerp(MINE_TINT, closed), cave_amount * 0.72)


## Most older mine pieces use the ordinary outdoor render layer, even
## entirely below the world. Use world-space bounds so bakes with their
## origin at zero count; do not change open cuts, portals or mixed batches.
static func shield_deep_meshes(mine: Node3D, cave_layer: int) -> int:
	var count := 0
	for piece in mine.find_children("*", "GeometryInstance3D", true, false):
		var geo := piece as GeometryInstance3D
		if not (geo is MeshInstance3D or geo is MultiMeshInstance3D) or not geo.visible or (geo.layers & 1) == 0:
			continue
		if _moves_between_rooms(geo, mine):
			continue
		var box := geo.global_transform * geo.get_aabb()
		if box.size.length_squared() < 0.0001 or box.end.y > DEEP_MINE_CEILING:
			continue
		geo.layers = (geo.layers & ~1) | cave_layer
		count += 1
	return count


static func _moves_between_rooms(geo: Node, mine: Node) -> bool:
	var parent:=geo.get_parent()
	while parent != null and parent != mine:
		# A shuttle can be built in a deep station but emerges into daylight.
		if parent is AnimatableBody3D or parent is CharacterBody3D or parent is RigidBody3D:
			return true
		parent=parent.get_parent()
	return false
