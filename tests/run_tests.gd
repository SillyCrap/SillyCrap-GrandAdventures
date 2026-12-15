extends SceneTree
## Gameplay tests, run headless:  godot --headless --path . --fixed-fps 60 --script tests/run_tests.gd
## Each test loads a fresh level, puts the pets somewhere and drives them like a player would.
## The level's puzzles must only be solvable together: each test checks both what works and what doesn't.
## (Untyped on purpose: this script compiles before the Game autoload exists.)

var main
var s           # Stiffles
var l           # Larry
var failures := 0
var passed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tests := [
		"test_they_land_and_stand",
		"test_jump_heights",
		"test_stiffles_cant_reach_the_shelf_alone",
		"test_bouncing_off_larry_reaches_the_shelf",
		"test_the_plate_on_the_shelf_lifts_larry_up",
		"test_larry_cant_get_through_the_ice",
		"test_stiffles_headbutt_smashes_the_ice",
		"test_stiffles_cant_cross_the_gap",
		"test_larry_glides_across_the_gap",
		"test_the_plate_over_the_gap_slides_out_a_bridge",
		"test_falling_off_goes_back_to_the_campfire",
		"test_honey_is_counted",
		"test_both_at_the_summit_wins",
		"test_solo_the_other_one_follows",
	]
	for t in tests:
		await _fresh()
		var before := failures
		await call(t)
		if failures == before:
			passed += 1
			print("ok   ", t)
		else:
			print("FAIL ", t)
	print("\n%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("     ", what)


func _fresh(two_player := true) -> void:
	if main:
		main.queue_free()
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(two_player)
	s = main.stiffles
	l = main.larry
	await frames(20)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func put(p, x: float, y: float) -> void:
	p.global_position = Vector3(x, y, 0)
	p.velocity = Vector3.ZERO


func park(p) -> void:
	put(p, 6.0, 1.0)                         # out of the way, in town


## Hold right and jump; for Stiffles, jump again at the top. Returns the highest point.
func run_jump(p, x_dir: float, double := false, glide := false, frames_ := 90) -> float:
	var top: float = p.global_position.y
	p.forced = {"x": x_dir, "jump": true, "hold": true}
	for i in frames_:
		await physics_frame
		top = max(top, p.global_position.y)
		if double and i == 22:
			p.forced = {"x": x_dir, "jump": true, "hold": true}
		if glide and i == 14:
			p.forced = {"x": x_dir, "action": true, "hold": true}
	p.forced = {}
	return top


# ------------------------------------------------------------------ tests

func test_they_land_and_stand() -> void:
	await frames(60)
	check(s.is_on_floor() and l.is_on_floor(), "both on the ground in town")
	check(absf(s.global_position.y) < 0.2 and absf(l.global_position.y) < 0.2, "standing on the street (y %.2f, %.2f)" % [s.global_position.y, l.global_position.y])


func test_jump_heights() -> void:
	put(s, 10, 0.1); put(l, 16, 0.1); await frames(20)
	var st: float = await run_jump(s, 0.0, true, false, 70)
	var lt: float = await run_jump(l, 0.0, false, false, 60)
	check(st > 3.2 and st < 4.3, "Stiffles' double jump: %.2f m" % st)
	check(lt > 1.0 and lt < 1.7, "Larry's jump: %.2f m" % lt)


func test_stiffles_cant_reach_the_shelf_alone() -> void:
	park(l)
	put(s, 55.5, 2.6); await frames(20)
	await run_jump(s, 1.0, true, false, 100)
	await frames(30)
	check(s.global_position.y < 5.0, "Stiffles alone stays below the shelf (y %.2f)" % s.global_position.y)


func test_bouncing_off_larry_reaches_the_shelf() -> void:
	put(l, 56.6, 2.8); await frames(30)                # Larry against the cliff (on the lift, still down)
	put(s, 56.6, 6.5)                                   # coming down onto Larry's back
	var squished := [false]
	l.squished.connect(func(): squished[0] = true)
	var top := 0.0
	for i in 140:
		await physics_frame
		top = max(top, s.global_position.y)
		if s.bounced and s.velocity.y < 1.5 and not s.forced.has("x"):
			s.forced = {"x": 1.0, "jump": true, "hold": true}     # second jump at the top, and over
	s.forced = {}
	await frames(20)
	check(squished[0], "Larry got squished")
	check(top > 8.0, "bounced high (top %.2f)" % top)
	check(s.global_position.y > 8.2 and s.global_position.x > 58.0, "Stiffles is up on the shelf (%.1f, %.1f)" % [s.global_position.x, s.global_position.y])


func test_the_plate_on_the_shelf_lifts_larry_up() -> void:
	put(l, 56.9, 3.0); await frames(30)
	check(not main.level.lift.running, "the lift waits for the plate")
	put(s, 63.0, 8.8); await frames(30)
	check(main.level.lift.running, "the plate starts the lift")
	var top := 0.0
	for i in 60 * 6:
		await physics_frame
		top = max(top, l.global_position.y)
	check(top > 8.0, "Larry rode the lift up (top %.2f)" % top)


func test_larry_cant_get_through_the_ice() -> void:
	park(s)
	put(l, 86.0, 8.8); await frames(20)
	l.forced = {"x": 1.0}
	await frames(180)
	l.forced = {"x": 1.0, "action": true}               # not even with a fart
	await frames(90)
	l.forced = {}
	check(is_instance_valid(main.level.ice), "the ice is still there")
	check(l.global_position.x < main.level.ICE_X, "Larry is stuck on this side (x %.1f)" % l.global_position.x)


func test_stiffles_headbutt_smashes_the_ice() -> void:
	park(l)
	put(s, 88.5, 8.8); await frames(30)
	s.forced = {"x": 1.0}
	await frames(40)
	s.forced = {"x": 1.0, "action": true}
	await frames(20)
	check(not is_instance_valid(main.level.ice), "the ice is smashed")
	s.forced = {"x": 1.0}
	await frames(90)
	s.forced = {}
	check(s.global_position.x > main.level.ICE_X + 1.0, "and Stiffles goes on through (x %.1f)" % s.global_position.x)


func test_stiffles_cant_cross_the_gap() -> void:
	park(l)
	put(s, 104.0, 8.8); await frames(20)
	s.forced = {"x": 1.0}
	await frames(45)                                     # run up to the edge
	while s.global_position.x < main.level.GAP_FROM - 0.6:
		await physics_frame
	await run_jump(s, 1.0, true, false, 150)
	check(s.global_position.x < main.level.GAP_TO or s.global_position.y < 5.0 or s.global_position.x < main.level.GAP_FROM,
		"Stiffles can't make it across alone (%.1f, %.1f)" % [s.global_position.x, s.global_position.y])


func test_larry_glides_across_the_gap() -> void:
	park(s)
	put(l, 104.0, 8.8); await frames(20)
	l.forced = {"x": 1.0}
	while l.global_position.x < main.level.GAP_FROM - 0.8:
		await physics_frame
	await run_jump(l, 1.0, false, true, 130)
	l.forced = {"x": 1.0}
	await frames(30)
	l.forced = {}
	check(l.global_position.x > main.level.GAP_TO and l.global_position.y > 8.0,
		"Larry glided over (%.1f, %.1f)" % [l.global_position.x, l.global_position.y])


func test_the_plate_over_the_gap_slides_out_a_bridge() -> void:
	put(l, 139.5, 9.0); await frames(40)
	check(main.level.bridge.running, "the plate slides the bridge out")
	await frames(120)
	put(s, 106.0, 8.8); await frames(20)
	s.forced = {"x": 1.0}
	await frames(200)
	s.forced = {}
	check(s.global_position.x > main.level.GAP_TO + 1.0 and s.global_position.y > 8.0,
		"Stiffles walks over the bridge (%.1f, %.1f)" % [s.global_position.x, s.global_position.y])


func test_falling_off_goes_back_to_the_campfire() -> void:
	put(s, 44.0, 3.0); await frames(40)                 # lights the campfire at 44
	check(game().checkpoint.x > 40.0, "checkpoint moved to the campfire (%.1f)" % game().checkpoint.x)
	put(s, 116.5, 2.0)                                   # down the gap
	await frames(90)
	check(absf(s.global_position.x - 44.9) < 1.5 and s.global_position.y > 1.5, "back at the campfire (%.1f, %.1f)" % [s.global_position.x, s.global_position.y])


func test_honey_is_counted() -> void:
	var before: int = game().honey
	put(s, 12.0, 1.4); await frames(10)
	check(game().honey == before + 1, "a pot of honey counted (%d)" % game().honey)
	check(game().honey_total >= 10, "plenty to find (%d)" % game().honey_total)


func test_both_at_the_summit_wins() -> void:
	put(s, main.level.SUMMIT_X, 13.5); await frames(40)
	check(not game().won, "one at the top isn't enough with two players")
	put(l, main.level.SUMMIT_X - 1.5, 13.5); await frames(40)
	check(game().won, "both at the top: summit!")


func test_solo_the_other_one_follows() -> void:
	await _fresh(false)
	check(s.controlled and not l.controlled, "solo starts as Stiffles")
	s.forced = {"x": 1.0}
	await frames(150)
	s.forced = {}
	await frames(90)
	check(absf(l.global_position.x - s.global_position.x) < 4.0, "Larry trotted after him (%.1f vs %.1f)" % [l.global_position.x, s.global_position.x])
	main._drive(l)
	check(l.controlled and not s.controlled, "Y swaps to Larry")


func game():
	return root.get_node("/root/Game")
