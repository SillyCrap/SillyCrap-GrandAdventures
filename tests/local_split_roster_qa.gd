extends SceneTree
## godot --headless --fixed-fps 60 --script tests/local_split_roster_qa.gd
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func hidden(game: Node, hero) -> bool:
	return hero.roster_dormant and not hero.visible and not hero.can_process() \
		and not hero.is_in_group("pet") and not game.all_pets().has(hero) \
		and not game.level.flock.targets.has(hero)

func physical(hero) -> bool:
	var probe := PhysicsPointQueryParameters3D.new()
	probe.position = hero.col.global_position
	for hit in hero.get_world_3d().direct_space_state.intersect_point(probe, 24):
		if hit.collider == hero:
			return true
	return false

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget = true
	root.add_child(game)
	current_scene = game
	while game.pause == null or not game.is_processing():
		await process_frame
	game.start(0)
	await frames(8)
	var goat = game.stiffles
	var llama = game.larry
	if not check(goat.visible and llama.visible, "Solo heroes must be present"):
		return
	var p1 = game.player(1)
	var p2 = game.join(2, 101)
	var p3 = game.join(3, 102)
	if not check(game.play_as(p1, "Walter") and game.play_as(p2, "Alf"), "Roster changes failed"):
		return
	await frames(8)
	if not check(hidden(game, goat) and hidden(game, llama) and not physical(goat) and not physical(llama),
			"Unclaimed hero still active, colliding or targetable"):
		return
	goat.forced = {"move": Vector3.RIGHT, "action": true}
	var parked: Vector3 = goat.global_position
	await frames(15)
	if not check(goat.global_position == parked, "Unclaimed Stiffles still moved"):
		return
	var at: Vector3 = p3.pet.global_position
	if not check(game.play_as(p3, "Stiffles"), "P3 could not claim parked Stiffles"):
		return
	await frames(3)
	if not check(p3.pet == goat and goat.controlled and goat.visible and goat.can_process() and physical(goat)
			and goat.global_position.distance_to(at) < 1.1, "P3 did not receive a playable Stiffles at their seat"):
		return
	if not check(game.play_as(p3, "Larry") and hidden(game, goat) and llama.controlled and llama.visible,
			"P3 switch did not retire Stiffles and restore Larry"):
		return
	# Complete a P2 departure, rejoin while Larry belongs to P3, then return to solo.
	game._gone(p2)
	p2 = game.join(2, 101)
	if not check(p2.pet != llama and p3.pet == llama and game.taken().size() == 3, "Rejoining P2 stole claimed Larry"):
		return
	game._gone(p2)
	game._gone(p3)
	await frames(5)
	if not check(goat.visible and llama.visible and not goat.roster_dormant and not llama.roster_dormant
			and goat.friend == p1.pet and llama.friend == p1.pet and not goat.controlled and not llama.controlled,
			"Solo companions failed to return"):
		return
	if not check(goat.global_position.distance_to(p1.pet.global_position) < 6.0 and llama.global_position.distance_to(p1.pet.global_position) < 6.0, "Restored heroes stranded at old locations"):
		return
	if not check(goat.global_position.distance_to(llama.global_position) > 1.0, "Returning companions stacked in one spot"):
		return
	print("LOCAL SPLIT ROSTER PASS: 3 seats, unclaimed invisible/non-physical, P3 claims both heroes, rejoin preserves ownership, solo companions return")
	game.queue_free()
	await process_frame
	quit()
