extends SceneTree
## godot --headless --path . --script tests/west_honeyfalls_port_qa.gd
## The exact HighMountain triangular terrain; no Main construction or saves.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var high = load("res://scripts/high_mountain.gd").new()
	high.w = 131
	high.d = 191
	high.heights.resize(high.w*high.d)
	for j in high.d:
		for i in high.w:
			high.heights[j*high.w+i] = high.height_at(-260.+i*4.,-1000.+j*4.)
	var p = load("res://scripts/west_honeyfalls_port.gd").new()
	p.build(high)
	root.add_child(p)
	await physics_frame
	await physics_frame
	var failures := PackedStringArray()
	var max_grade := 0.
	var min_clear := INF
	for i in range(p.route.size()-1):
		var a:Vector3 = p.route[i]
		var b:Vector3 = p.route[i+1]
		var d := b-a
		max_grade = maxf(max_grade,absf(d.y)/Vector2(d.x,d.z).length())
		var mid := (a+b)*.5
		var qry := PhysicsRayQueryParameters3D.create(mid+Vector3.UP*2.,mid+Vector3.DOWN*2.)
		var hit := root.world_3d.direct_space_state.intersect_ray(qry)
		if hit.is_empty() or hit.collider != p.walk:
			failures.append("Missing walk collision at "+str(i))
		min_clear = minf(min_clear,mid.y-p.ground_y(mid.x,mid.z))
	if max_grade > .38 or min_clear < -.10:
		failures.append("Walkway slope/terrain")
	if absf(p.route[0].y-p.ground_y(p.route[0].x,p.route[0].z))>.22:
		failures.append("Trail entry step")
	var distance: float = Vector2(-204,-500).distance_to(p.CARGO)
	if distance < 43.:
		failures.append("Cargo plaza too close to active dolphin saddle")
	if p.flume[0].y-p.flume[-1].y < 25. or absf(p.flume[-1].y-p.catch_y)>.12:
		failures.append("Source/catch vertical connection")
	for i in range(p.flume.size()-1):
		if p.flume[i].y <= p.flume[i+1].y:
			failures.append("Uphill honey at "+str(i))
	if p.support_clearance <= 0. or p.walk.get_child_count()<30:
		failures.append("Terrain supports or collisions")
	print("West honeyfalls native fixture: grade=",max_grade," clear=",min_clear," cargo spacing=",distance," drop=",p.flume[0].y-p.flume[-1].y," shapes=",p.walk.get_child_count())
	for fail in failures: push_error(fail)
	p.queue_free()
	high.free()
	var audio := root.get_node_or_null("Sfx")
	if audio:
		for n in audio.get_children():
			if n is AudioStreamPlayer:
				n.stop()
				n.stream = null
	await process_frame
	await create_timer(.12).timeout
	quit(0 if failures.is_empty() else 1)
