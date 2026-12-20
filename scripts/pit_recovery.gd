extends RefCounted
## A fall plane cannot catch a player on solid ground above it. After a
## real drop, confirm a tall, enclosed pocket before using the same respawn.
## Wide banks, low walls, and roofed passages are not considered pits.

const MIN_DROP := 6.5
const WALL_HEIGHT := 5.0
const REACH := 8.0
const SETTLE_TIME := 1.65
const TEST_WINDOW := 5.0

var last_floor := Vector3.INF
var lip := Vector3.INF
var remaining := 0.0
var grounded_time := 0.0
var probe_time := 0.0


func reset() -> void:
	last_floor = Vector3.INF
	lip = Vector3.INF
	remaining = 0.0
	grounded_time = 0.0
	probe_time = 0.0


func step(body: CharacterBody3D, dt: float) -> bool:
	var at := body.global_position
	if not body.is_on_floor():
		if not lip.is_finite() and last_floor.is_finite():
			lip = last_floor
		grounded_time = 0.0
		return false
	if lip.is_finite():
		var distance := Vector2(at.x-lip.x, at.z-lip.z).length()
		if lip.y-at.y >= MIN_DROP and distance <= 18.0:
			remaining = TEST_WINDOW
		lip = Vector3.INF
	last_floor = at
	if remaining <= 0.0:
		return false
	remaining -= dt
	grounded_time += dt
	probe_time -= dt
	if grounded_time < SETTLE_TIME or probe_time > 0.0:
		return false
	probe_time = 0.55
	if _enclosed(body):
		reset()
		return true
	return false


func _enclosed(body: CharacterBody3D) -> bool:
	var p := body.global_position
	var space := body.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.exclude = [body.get_rid()]
	query.collide_with_areas = false
	query.collision_mask = 1 # the solid world, not markers or effects
	query.from = p + Vector3.UP * .75
	query.to = p + Vector3.UP * 8.5
	if not space.intersect_ray(query).is_empty():
		return false # could be a room, walkway or tunnel
	query.from = p + Vector3.UP * WALL_HEIGHT
	for i in 8:
		var angle := TAU * float(i) / 8.0
		query.to = query.from + Vector3(cos(angle), 0.0, sin(angle)) * REACH
		var hit := space.intersect_ray(query)
		if hit.is_empty() or absf(hit.normal.y) > .55 or hit.collider is AnimatableBody3D or hit.collider is CharacterBody3D:
			return false
	return true
