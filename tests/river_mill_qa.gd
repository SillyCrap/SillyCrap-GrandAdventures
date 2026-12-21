extends SceneTree
## Exercise the live wheel at the existing bank, including its stationary block.
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		printerr("MILL FAIL ",why)
		failed = true


func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(1,0)
	for i in 8:
		await physics_frame
	var river = game.level.river
	var wheel = river.wheel
	var plan = load("res://scripts/river.gd")
	var journal: Vector3 = wheel.rotor.global_position
	var bracket: Transform3D = wheel.global_transform
	var shape := wheel.get_child(0) as CollisionShape3D
	var envelope: Transform3D = shape.global_transform
	check(wheel.global_position.distance_to(Vector3(30.4705,2.73957,37.74754))<.015,"bank anchor")
	check(shape.shape.size.distance_to(Vector3(3.2,3.318305,1.998509))<.001,"clearance box")
	check(river.bridges.size()==2 and is_instance_valid(game.level.get_node("CaseysTumbledownTavern")),"bridges and tavern")
	var wet: float = plan.nearest(journal.x,journal.z)[1]
	var downstream := Vector3(-1.,0.,12.).normalized()
	var initial: float = wheel.rotor.rotation.z
	for i in 12:
		await process_frame
	check(wheel.rotor.rotation.z>initial,"drum must turn in play")
	var immersed := 0
	var peak := -INF
	for i in 180:
		var before: Vector3 = wheel.rotor.to_global(Vector3.DOWN*wheel.RADIUS)
		wheel._process(TAU/(wheel.angular_speed*180.))
		var after: Vector3 = wheel.rotor.to_global(Vector3.DOWN*wheel.RADIUS)
		if before.y < wet:
			immersed += 1
			check((after-before).dot(downstream)>0.,"wet paddle running upstream")
		peak = maxf(peak,before.y)
		check(bracket.is_equal_approx(wheel.global_transform) and envelope.is_equal_approx(shape.global_transform),"moving collision")
		check(wheel.rotor.global_position.distance_to(journal)<.0001,"wandering shaft")
	check(immersed>25 and immersed<80 and peak>wet+2.,"paddle immersion")
	check(absf(wheel.spray.global_position.y-wet)<.08 and (wheel.spray.global_position-journal).dot(downstream)>.9,"exit spray")
	print("RIVER MILL ", "FAIL" if failed else "PASS", " wet samples ",immersed,"/180, speed ",wheel.angular_speed)
	quit(1 if failed else 0)
