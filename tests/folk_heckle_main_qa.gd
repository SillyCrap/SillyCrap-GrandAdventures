extends SceneTree
## Pending the full checked-out game: exact production Folk, resident and Pet.
func _initialize()->void:call_deferred("run")
func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	for i in 60:await physics_frame
	var folk=game.folk
	var hero=game.player(1).pet
	var h=folk._heckles
	var old:int=h.count
	var found:=false
	for n in folk.all:
		if not h.eligible(n):continue
		# Move only the real test player for setup onto a nearby genuine floor.
		for u in 8:
			var dir:=Vector3(cos(u*TAU/8.),0.,sin(u*TAU/8.))
			var p:Vector3=n.global_position+dir*3.0
			var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.5,p-Vector3.UP*1.5,1)
			var floor:=n.get_world_3d().direct_space_state.intersect_ray(ray)
			if floor.is_empty() or floor.normal.y<.8:continue
			hero.global_position=floor.position+Vector3.UP*.1
			hero.velocity=Vector3.ZERO
			hero.forced={"move":Vector3.ZERO}
			for t in 18:await physics_frame
			if not h.eligible(n):break
			game.set_meta(&"speech_ambient_until",0)
			h.next_scan=0.
			await process_frame
			if h.count>old:
				found=true;break
		if found:break
	if not found:
		printerr("HECKLE MAIN FAIL no actual speaker");quit(2);return
	print("HECKLE MAIN PASS actual production Folk process, real player and resident")
	game.queue_free();await process_frame;quit()
