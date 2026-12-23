extends SceneTree
## Use an isolated XDG_DATA_HOME. Test a late save rather than waiting an hour.
var game
var room
var keeper
var failed := false

func _initialize() -> void:
	run.call_deferred()


func check(ok: bool,why: String) -> void:
	if not ok:
		failed=true
		push_error(why)


func frames(n: int) -> void:
	for i in n: await physics_frame


func go(p: CharacterBody3D,goals: PackedVector3Array) -> bool:
	for local in goals:
		var point: Vector3 = room.to_global(local)
		for i in 155:
			var delta := (point-p.global_position).slide(Vector3.UP)
			if delta.length()<.25:
				break
			p.forced={"move":delta.normalized()*.7}
			await physics_frame
			if i==154 or absf(point.y-p.global_position.y)>3.3:
				print("Island stop ",room.to_local(p.global_position)," heading for ",local)
				for j in p.get_slide_collision_count():
					print(p.get_slide_collision(j).get_collider().get_path(),p.get_slide_collision(j).get_normal())
				return false
	p.forced={"move":Vector3.ZERO}
	return true


func quiet(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children(): quiet(child)


func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(1,0)
	await frames(12)
	room=game.level.get_node("GoldenHoneyRoute").cavern
	keeper=room.keeper
	keeper.restore({})
	check(keeper.small.actual.name=="OriginalMountainSnail" and keeper.big.actual.name=="OriginalGoldenRingSlug","original cave models")
	var a=game.player(1).pet
	var b=game.player(2).pet
	quiet(game)
	keeper.set_physics_process(true)
	a.set_physics_process(true)
	b.set_physics_process(true)
	for p in [a,b]:
		p.forced={"move":Vector3.ZERO}
	var path := PackedVector3Array()
	for i in range(0,room.side_strip.size(),3):
		path.append(room.side_strip[i])
	path.append(room.side_strip[-1])
	for p in [a,b]:
		p.global_position=room.to_global(path[0])+Vector3.UP*.14
		p.velocity=Vector3.ZERO
		await frames(7)
		check(await go(p,path),"spur to ring")
		var back := path.duplicate()
		back.reverse()
		check(await go(p,back),"return to ledge")
		print("Island round trip ",p.char_name," ",p.global_position)
		p.global_position=Vector3(0,.4,4)
		p.forced={"move":Vector3.ZERO}
		p.velocity=Vector3.ZERO
		await frames(8)
	var elapsed: float=keeper.clock.watched_seconds
	await frames(14)
	check(elapsed==keeper.clock.watched_seconds,"empty room still ticking")
	a.global_position=room.to_global(Vector3(1,.27,-7))
	b.global_position=room.to_global(Vector3(3,.27,-7))
	keeper.restore({"watched_seconds":3589.5})
	await frames(60)
	check(absf(keeper.clock.watched_seconds-3590.5)<.03 and keeper.playing_cue,"double count or missed countdown")
	var save=load("res://scripts/save_game.gd")
	check(save.save(game,"user://ring-test.json"),"save")
	keeper.restore({})
	check(save.load_into(game,"user://ring-test.json") and keeper.clock.watched_seconds>3590.,"lost crawl")
	check(not game.play_as(game.player(1),"Super Slug"),"early unlock")
	await frames(810)
	print("After cue ",keeper.clock.save_state(),room.to_local(a.global_position),room.to_local(b.global_position))
	check(keeper.awards==1 and keeper.big.visible and not keeper.ring.visible,"reveal")
	check(save.save(game,"user://ring-test.json"),"save flex")
	keeper.restore({})
	check(save.load_into(game,"user://ring-test.json") and keeper.clock.unlocked,"lost unlock")
	check(game.play_as(game.player(1),"Super Slug"),"roster unavailable")
	var hero=game.player(1).pet
	await frames(22)
	var y: float=hero.global_position.y
	hero.forced={"jump":true,"hold":true,"signature":true}
	await frames(75)
	check(hero.global_position.y>y+4. and hero.model.swig>0.,"flight or milk failed")
	hero.forced={"move":Vector3.ZERO}
	await frames(110)
	check(keeper.awards==1 and hero.is_on_floor() and hero.model.swig<=0.,"landing or repeat award")
	print("RING ISLAND ", "FAIL" if failed else "PASS")
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
