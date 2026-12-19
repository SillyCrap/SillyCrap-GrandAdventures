extends SceneTree
## godot --headless --fixed-fps 60 --script tests/switchback_qa.gd
## Test the live mountain including the terrain seam shared with Summit Camp.
const FENCE_TEST := 1 << 25
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		push_error(why)


func _run() -> void:
	seed(49)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(false)
	for i in 60:
		await physics_frame
	var land = main.level.high
	var bodies: Array[Node] = land.find_children("SwitchbackFence*","StaticBody3D",false,false)
	for body in bodies:
		_check((body.collision_layer & main.stiffles.collision_mask) != 0,"Player cannot hit fence")
		# Isolate the rails so that a neighboring boulder cannot mask a miss.
		body.collision_layer = FENCE_TEST
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = land.get_world_3d().direct_space_state
	var count := 0
	var closest := INF
	for body in bodies:
		var faces: PackedVector3Array = body.get_child(0).shape.get_faces()
		for i in range(0,faces.size(),6):
			count += 1
			var a := faces[i]
			var b := faces[i+1]
			var p := a.lerp(b,.45)+Vector3.UP*.58
			var side := (b-a).cross(Vector3.UP).normalized()*.23
			for dir: float in [1.0,-1.0]:
				var q := PhysicsRayQueryParameters3D.create(p+side*dir,p-side*dir,FENCE_TEST)
				_check(space.intersect_ray(q).get("collider") == body,"Rail missed at %s" % p)
			var x := Vector2(a.x,a.z)
			var y := Vector2(b.x,b.z)
			for j in land.TRAIL.size()-1:
				var start: Vector3 = land.TRAIL[j]
				var end: Vector3 = land.TRAIL[j+1]
				var pair := Geometry2D.get_closest_points_between_segments(x,y,
					Vector2(start.x,start.y),Vector2(end.x,end.y))
				closest = minf(closest,pair[0].distance_to(pair[1]))
	_check(count > 0 and closest > 2.35,"Rails too close to trail or missing")
	print("Guard spans ",count," nearest to center ",closest," bodies ",bodies.size())
	print("SWITCHBACK ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
