extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func check(ok:bool, reason:String)->bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok
func run()->void:
	var sfx=root.get_node("Sfx")
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	game.start(0,0)
	var bird = game.folk.by_name["Walter"]
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(10,1,10)
	shape.shape=box
	floor.add_child(shape)
	floor.position=Vector3(300,200,80)
	game.add_child(floor)
	bird.global_position=floor.position+Vector3.UP*1.15
	bird.path=[]
	bird.home=bird.global_position
	bird.extra["next_fly"]=INF
	for i in 30:
		await physics_frame
	if not check(bird.is_on_floor(),"Walter's staged landing wasn't grounded"):
		return
	sfx.sub.stop()
	var first: int=sfx.next
	game.folk.footstep(bird)
	var step: AudioStreamPlayer3D=sfx.pool[first]
	if not check(sfx.played.back()=="snow_step" and step.max_distance<=12.0 and step.unit_size==1.5
			and step.volume_db<=-17.0 and not sfx.sub.playing, "Walking still played a deep or long-range thump"):
		return
	bird.extra["fly"]="hop"
	bird.extra["fly_t"]=bird.clock-0.5
	first=sfx.next
	bird._walter()
	var flop: AudioStreamPlayer3D=sfx.pool[first]
	if not check(bird.extra.fly=="flop" and sfx.played.back()=="thud" and flop.max_distance==11.0
			and flop.global_position.distance_to(bird.global_position)<.02 and not sfx.sub.playing,
			"Walter did not land locally, or still hit the global bass bus"):
		return
	sfx.next=first
	sfx.play("thud",bird.global_position,-4.0,1.0,.35)
	if not check(flop.max_distance==70.0 and flop.unit_size==6.0 and sfx.sub.playing,
			"Shared pool retained the ambient range or suppressed an intentional combat bass effect"):
		return
	print("NPC IMPACTS PASS: quiet nearby step, Walter's actual 11m belly flop, no ambient Sub, normal combat bass intact")
	game.queue_free()
	await process_frame
	quit()
