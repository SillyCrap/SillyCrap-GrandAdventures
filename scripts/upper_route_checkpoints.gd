extends RefCounted
## New fires at route shoulders, each before the next long ascent.
## Positions were selected against the existing ferry and walking lanes.
const SITES := [
	["SummitCampFire",Vector3(2.28,13.0,-181.5),3.3],
	["LanternPassFire",Vector3(-80.0,69.0,-411.9),3.6],
	["FrostbiteTrailFire",Vector3(-73.5,148.0,-758.9),3.6],
]
const SOLID := 1
# Include both existing respawn offsets (+/-1.0 x, +1.5 z), with room to turn.
const FEET := [
	Vector2.ZERO,Vector2(-1.50,.4),Vector2(1.50,.4),
	Vector2(-1.50,1.98),Vector2(0,1.98),Vector2(1.50,1.98),
]

static func install(level: Node3D) -> void:
	# Physics only after the terrain slabs and carved pads are registered.
	await level.get_tree().physics_frame
	await level.get_tree().physics_frame
	if not is_instance_valid(level) or not level.is_inside_tree():
		return
	var space := level.get_world_3d().direct_space_state
	for row: Array in SITES:
		if level.has_node(row[0]):
			continue
		var at := _solid_shoulder(space,row[1])
		if not at.is_finite():
			push_warning("Checkpoint campfire skipped: unfit shoulder at "+str(row[0]))
			continue
		var fire := Campfire.new().build(at + Vector3.UP*.015,row[2])
		fire.name = row[0]
		fire.use_summit_wisp = fire.name == &"SummitCampFire"
		level.add_child(fire)
		level.campfires.append(fire)
		if fire.name == &"SummitCampFire":
			fire.add_child(preload("res://scripts/summit_flipper_warmers.gd").new())


static func _solid_shoulder(space: PhysicsDirectSpaceState3D, at: Vector3) -> Vector3:
	var low := INF
	var high := -INF
	var seat := Vector3.INF
	for pad: Vector2 in FEET:
		var p := at + Vector3(pad.x,0,pad.y)
		var down := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.64,p-Vector3.UP*.78,SOLID)
		var hit := space.intersect_ray(down)
		if hit.is_empty() or hit.normal.y < .94:
			return Vector3.INF
		low = minf(low,hit.position.y)
		high = maxf(high,hit.position.y)
		if pad == Vector2.ZERO:
			seat = hit.position
		var head := PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.13,hit.position+Vector3.UP*1.94,SOLID)
		head.hit_from_inside = true
		if not space.intersect_ray(head).is_empty():
			return Vector3.INF
	return seat if high-low < .30 else Vector3.INF
