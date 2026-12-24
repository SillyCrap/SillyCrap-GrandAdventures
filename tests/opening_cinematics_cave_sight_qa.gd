extends SceneTree
## Source baked collision sightline proof for the cinematic reveal. Does
## not build any terrain or modify the existing game assets.
const SOURCE := preload("res://tests/opening_cinematics_source_cave.gd")
const DIRECTOR := preload("res://scripts/story/opening_cinematics.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not SOURCE.available():
		push_error("Exact cave collision resources missing")
		quit(2)
		return
	var scene := Node3D.new()
	root.add_child(scene)
	SOURCE.install(scene,false)
	await physics_frame
	var space := scene.get_world_3d().direct_space_state
	var at := Vector3(-181,-49.45,-180.6)
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.5,at-Vector3.UP*2.0,1))
	if floor_hit.is_empty() or absf(floor_hit.position.y-at.y)>0.4:
		push_error("Verified source overlook floor changed")
		quit(1)
		return
	var pivot: Vector3 = floor_hit.position+Vector3.UP*0.78
	var old_lower := Vector3(-181,-55,-203)
	var good := 0
	var old_good := 0
	var safe_count := 0
	var shape := SphereShape3D.new()
	shape.radius = 0.29
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	for x in [-2.5,-1.75,-1.0,0.,1.,1.75,2.5]:
		for z in [-1.,0.,1.,2.,3.]:
			for y in [0.5,1.0,1.4]:
				var offset := Vector3(x,y,z)
				if offset.length()<1.12:
					continue
				q.transform = Transform3D(Basis.IDENTITY,pivot)
				q.motion = offset
				var hit := space.cast_motion(q)
				if hit[0]*offset.length()<1.12:
					continue
				var eye := pivot+offset*hit[0]*0.97
				q.transform = Transform3D(Basis.IDENTITY,eye)
				q.motion = Vector3.ZERO
				if not space.intersect_shape(q,1).is_empty():
					continue
				safe_count += 1
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,DIRECTOR.CAVE_HALL_LOOK,1)).is_empty():
					good += 1
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,old_lower,1)).is_empty():
					old_good += 1
	print("Actual source floor ",floor_hit.position," new court aim ",DIRECTOR.CAVE_HALL_LOOK)
	print("Baked cave safe lens samples: current aim ",good,"/",safe_count,"; former lower hall aim ",old_good,"/",safe_count)
	var passed := safe_count >= 50 and good >= int(ceil(float(safe_count)*0.85))
	if not passed:
		push_error("Cave reveal sightline regression: current actual source geometry no longer reliably visible")
	quit(0 if passed else 1)
