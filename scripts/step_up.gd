extends RefCounted
## Stepping up over a small edge: a bridge's end plate, a kerb, a doorstep, a lip in the ground. Without it a body
## stops dead against even a two-centimetre edge, and you'd have to jump it.
## Call right after move_and_slide(). Returns how far up it stepped (0: it didn't).

const HEIGHT := 0.34                 # an easy step for something this big; anything taller is a wall, or a jump
const REACH := 0.10


static func over(body: CharacterBody3D, want: Vector2, half: float, dt: float, height := HEIGHT) -> float:
	if want.length_squared() < 0.16 or not body.is_on_wall():
		return 0.0
	var dir := want.normalized()
	var wall := cos(body.floor_max_angle)                              # (steeper than it can walk on. A round body meets a low edge at a slant, and that counts too)
	var facing_it := false                                             # against something still, in the way we're going?
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		for k in hit.get_collision_count():                            # (one collision can touch the floor and the edge at once: look at every contact)
			var n := hit.get_normal(k)
			if absf(n.y) < wall and hit.get_collider(k) is StaticBody3D and Vector2(n.x, n.z).dot(dir) < -0.2:
				facing_it = true
				break
	if not facing_it:
		return 0.0
	# The hitbox is square to the world. Straight ahead of the middle first; on a slant it's a corner of it that gets there before
	# the middle does, so then as far as that reaches: but only on to something level (on rough ground that would hoist you into a hole).
	var near := half / maxf(absf(dir.x), absf(dir.y)) + REACH
	var far := half * (absf(dir.x) + absf(dir.y)) + REACH
	var up := _up(body, want, dir, near, half, dt, height, 0.7)
	return up if up > 0.0 or far - near < 0.01 else _up(body, want, dir, far, half, dt, height, 0.97)


static func _up(body: CharacterBody3D, want: Vector2, dir: Vector2, front: float, half: float, dt: float, height: float, level: float) -> float:
	var space := body.get_world_3d().direct_space_state
	var feet := body.global_position
	var top := -INF
	var ahead := Vector3(dir.x, 0, dir.y) * front
	var side := Vector3(-dir.y, 0, dir.x) * half * 0.8                 # (a corner of the box may be what's caught)
	for at: Vector3 in [ahead, ahead + side, ahead - side]:
		var from := feet + at + Vector3.UP * (height + 0.06)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (height + 0.05), body.collision_mask, [body.get_rid()])
		var hit := space.intersect_ray(q)
		if hit and hit.normal.y > level and hit.collider is StaticBody3D:
			top = maxf(top, hit.position.y)
	var rise := top - feet.y
	if rise < 0.004 or rise > height:
		return 0.0
	rise += 0.012
	var go := Vector3(dir.x, 0, dir.y) * maxf(want.length() * dt, 0.05)
	if body.test_move(body.global_transform, Vector3.UP * rise) or body.test_move(body.global_transform.translated(Vector3.UP * rise), go):
		return 0.0                                                     # (no headroom, or more wall behind it)
	body.global_position += Vector3.UP * rise + go
	body.velocity = Vector3(want.x, 0.0, want.y)
	return rise
