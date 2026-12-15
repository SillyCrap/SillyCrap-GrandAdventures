extends SceneTree
## Gameplay tests, run headless:  godot --headless --path . --fixed-fps 60 --script tests/run_tests.gd
## Each test loads a fresh level, puts the pets somewhere and drives them like a player would.
## The puzzles must only be solvable together: each test checks both what works and what doesn't.
## (Untyped on purpose: this script compiles before the Game autoload exists.)

const NORTH := Vector3(0, 0, -1)

var main
var lv
var s           # Stiffles
var l           # Larry
var failures := 0
var passed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tests := [
		"test_they_land_and_stand",
		"test_they_walk_any_way",
		"test_jump_heights",
		"test_stiffles_cant_reach_the_shelf_alone",
		"test_bouncing_off_larry_reaches_the_shelf",
		"test_the_plate_on_the_shelf_lifts_larry_up",
		"test_larry_cant_get_through_the_ice",
		"test_stiffles_headbutt_smashes_the_ice",
		"test_stiffles_cant_cross_the_chasm",
		"test_larry_glides_across_the_chasm",
		"test_the_plate_over_the_chasm_slides_out_a_bridge",
		"test_falling_off_goes_back_to_the_campfire",
		"test_honey_is_counted",
		"test_both_at_the_summit_wins",
		"test_solo_the_other_one_follows",
		"test_split_screen_for_two",
		"test_springs_on_the_floppy_bits",
		"test_the_head_turns_to_look",
		"test_a_big_fall_knocks_them_flat_then_they_get_up",
		"test_a_headbutt_knocks_larry_over",
		"test_gliding_into_a_wall_flops_him",
		"test_they_fidget_when_left_alone",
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


func game():
	return root.get_node("/root/Game")


func _fresh(two_player := true) -> void:
	if main:
		main.queue_free()
		await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(two_player)
	lv = main.level
	s = main.stiffles
	l = main.larry
	await frames(20)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func put(p, at: Vector3, face := NORTH) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.facing = face


func park(p) -> void:
	put(p, Vector3(10, 0.6, 8))                      # out of the way, in town


func walk(p, dir: Vector3, n: int) -> void:
	p.forced = {"move": dir}
	await frames(n)
	p.forced = {}


## Hold a direction and jump; Stiffles jumps again near the top; Larry glides. Returns the highest point.
func run_jump(p, dir: Vector3, double := false, glide := false, n := 90) -> float:
	var top: float = p.global_position.y
	p.forced = {"move": dir, "jump": true, "hold": true}
	for i in n:
		await physics_frame
		top = max(top, p.global_position.y)
		if double and i == 22:
			p.forced = {"move": dir, "jump": true, "hold": true}
		if glide and i == 14:
			p.forced = {"move": dir, "action": true, "hold": true}
	p.forced = {}
	return top


# ------------------------------------------------------------------ tests

func test_they_land_and_stand() -> void:
	await frames(60)
	check(s.is_on_floor() and l.is_on_floor(), "both on the ground in town")
	check(absf(s.global_position.y) < 0.2 and absf(l.global_position.y) < 0.2, "standing in the plaza (y %.2f, %.2f)" % [s.global_position.y, l.global_position.y])


func test_they_walk_any_way() -> void:
	put(s, Vector3(0, 0.1, 0)); await frames(10)
	await walk(s, Vector3(1, 0, 1).normalized(), 60)
	check(s.global_position.x > 3.0 and s.global_position.z > 3.0, "walked diagonally (%.1f, %.1f)" % [s.global_position.x, s.global_position.z])
	check(s.facing.dot(Vector3(1, 0, 1).normalized()) > 0.95, "and turned to face that way")


func test_jump_heights() -> void:
	put(s, Vector3(-6, 0.1, 0)); put(l, Vector3(6, 0.1, 0)); await frames(20)
	var st: float = await run_jump(s, Vector3.ZERO, true, false, 70)
	var lt: float = await run_jump(l, Vector3.ZERO, false, false, 60)
	check(st > 3.2 and st < 4.3, "Stiffles' double jump: %.2f m" % st)
	check(lt > 1.0 and lt < 1.7, "Larry's jump: %.2f m" % lt)


func test_stiffles_cant_reach_the_shelf_alone() -> void:
	park(l)
	put(s, Vector3(0, 2.6, lv.CLIFF_Z + 1.5)); await frames(20)
	await run_jump(s, NORTH, true, false, 100)
	await frames(30)
	check(s.global_position.y < 5.0, "Stiffles alone stays below the shelf (y %.2f)" % s.global_position.y)


func test_bouncing_off_larry_reaches_the_shelf() -> void:
	put(l, Vector3(0, 2.8, lv.CLIFF_Z + 0.8)); await frames(30)         # Larry against the cliff
	put(s, Vector3(0, 6.5, lv.CLIFF_Z + 0.8))                           # coming down onto his back
	var squished := [false]
	l.squished.connect(func(): squished[0] = true)
	var top := 0.0
	for i in 150:
		await physics_frame
		top = max(top, s.global_position.y)
		if s.bounced and s.velocity.y < 1.5 and not s.forced.has("move"):
			s.forced = {"move": NORTH, "jump": true, "hold": true}       # second jump at the top, and over
	s.forced = {}
	await frames(20)
	check(squished[0], "Larry got squished")
	check(top > 8.6, "bounced high (top %.2f)" % top)
	check(s.global_position.y > 8.2 and s.global_position.z < lv.CLIFF_Z, "Stiffles is up on the shelf (y %.1f, z %.1f)" % [s.global_position.y, s.global_position.z])


func test_the_plate_on_the_shelf_lifts_larry_up() -> void:
	put(l, Vector3(-8, 3.0, lv.CLIFF_Z + 1.6)); await frames(30)
	check(not lv.lift.running, "the lift waits for the plate")
	put(s, Vector3(4, 8.8, lv.CLIFF_Z - 8.0)); await frames(30)
	check(lv.lift.running, "the plate starts the lift")
	var top := 0.0
	for i in 60 * 6:
		await physics_frame
		top = max(top, l.global_position.y)
	check(top > 8.0, "Larry rode the lift up (top %.2f)" % top)


func test_larry_cant_get_through_the_ice() -> void:
	park(s)
	put(l, Vector3(0, 8.8, lv.ICE_Z + 6.0)); await frames(20)
	await walk(l, NORTH, 180)
	l.forced = {"move": NORTH, "action": true}                          # not even with a fart
	await frames(90)
	l.forced = {}
	check(is_instance_valid(lv.ice), "the ice is still there")
	check(l.global_position.z > lv.ICE_Z, "Larry is stuck on this side (z %.1f)" % l.global_position.z)


func test_stiffles_headbutt_smashes_the_ice() -> void:
	park(l)
	put(s, Vector3(0, 8.8, lv.ICE_Z + 3.5)); await frames(30)
	await walk(s, NORTH, 40)
	s.forced = {"move": NORTH, "action": true}
	await frames(20)
	check(not is_instance_valid(lv.ice), "the ice is smashed")
	await walk(s, NORTH, 90)
	check(s.global_position.z < lv.ICE_Z - 1.0, "and Stiffles goes on through (z %.1f)" % s.global_position.z)


func test_stiffles_cant_cross_the_chasm() -> void:
	park(l)
	put(s, Vector3(0, 8.8, lv.CHASM_Z0 + 6.0)); await frames(20)
	s.forced = {"move": NORTH}
	while s.global_position.z > lv.CHASM_Z0 + 0.6:
		await physics_frame
	await run_jump(s, NORTH, true, false, 150)
	check(not (s.global_position.z < lv.CHASM_Z1 and s.global_position.y > 8.0),
		"Stiffles can't make it across alone (y %.1f, z %.1f)" % [s.global_position.y, s.global_position.z])


func test_larry_glides_across_the_chasm() -> void:
	park(s)
	put(l, Vector3(0, 8.8, lv.CHASM_Z0 + 6.0)); await frames(20)
	l.forced = {"move": NORTH}
	while l.global_position.z > lv.CHASM_Z0 + 0.8:
		await physics_frame
	await run_jump(l, NORTH, false, true, 130)
	await walk(l, NORTH, 30)
	check(l.global_position.z < lv.CHASM_Z1 and l.global_position.y > 8.0,
		"Larry glided over (y %.1f, z %.1f)" % [l.global_position.y, l.global_position.z])


func test_the_plate_over_the_chasm_slides_out_a_bridge() -> void:
	put(l, Vector3(7, 9.0, -144.0)); await frames(40)
	check(lv.bridge.running, "the plate slides the bridge out")
	await frames(120)
	put(s, Vector3(0, 8.8, lv.CHASM_Z0 + 4.0)); await frames(20)
	await walk(s, NORTH, 220)
	check(s.global_position.z < lv.CHASM_Z1 - 1.0 and s.global_position.y > 8.0,
		"Stiffles walks over the bridge (y %.1f, z %.1f)" % [s.global_position.y, s.global_position.z])


func test_falling_off_goes_back_to_the_campfire() -> void:
	put(s, Vector3(6, 2.8, -36.0)); await frames(40)                    # lights the campfire on the terrace
	check(game().checkpoint.z < -30.0, "checkpoint moved to the campfire (z %.1f)" % game().checkpoint.z)
	put(s, Vector3(0, 2.0, (lv.CHASM_Z0 + lv.CHASM_Z1) * 0.5))         # down the chasm
	await frames(120)
	var back: Vector3 = game().checkpoint
	check(Vector2(s.global_position.x - back.x, s.global_position.z - back.z).length() < 3.0 and s.global_position.y > 2.0,
		"back at the campfire (%s)" % s.global_position)


func test_honey_is_counted() -> void:
	var before: int = game().honey
	put(s, Vector3(-10, 0.6, 8)); await frames(15)
	check(game().honey == before + 1, "a pot of honey counted (%d)" % game().honey)
	check(game().honey_total >= 12, "plenty to find (%d)" % game().honey_total)


func test_both_at_the_summit_wins() -> void:
	put(s, lv.SUMMIT + Vector3(0, 0.5, 0)); await frames(40)
	check(not game().won, "one at the top isn't enough with two players")
	put(l, lv.SUMMIT + Vector3(-1.5, 0.5, 0)); await frames(40)
	check(game().won, "both at the top: summit!")


func test_solo_the_other_one_follows() -> void:
	await _fresh(false)
	check(s.controlled and not l.controlled, "solo starts as Stiffles")
	await walk(s, NORTH, 150)
	await frames(120)
	var d: float = Vector2(l.global_position.x - s.global_position.x, l.global_position.z - s.global_position.z).length()
	check(d < 4.5, "Larry trotted after him (%.1f m behind)" % d)
	main._drive(l)
	check(l.controlled and not s.controlled, "Y swaps to Larry")
	check(main.solo_cam.target == l, "and the camera follows Larry")


func test_split_screen_for_two() -> void:
	check(main.split.visible, "two players: split screen")
	check(main.cams[0].target == s and main.cams[1].target == l, "left is Stiffles, right is Larry")
	await walk(s, Vector3(1, 0, 0), 60)
	check(main.cams[0].global_position.distance_to(s.global_position) < 3.0, "the left camera keeps up with Stiffles")


func test_springs_on_the_floppy_bits() -> void:
	check(s.rig.spring_count() >= 3, "Stiffles: tail, tongue and bell swing (%d)" % s.rig.spring_count())
	check(l.rig.spring_count() >= 4, "Larry: tail, tongue, scarf and mug swing (%d)" % l.rig.spring_count())
	check(s.rig.bodies.size() >= 12 and l.rig.bodies.size() >= 12, "ragdoll bodies built (%d, %d)" % [s.rig.bodies.size(), l.rig.bodies.size()])


func test_the_head_turns_to_look() -> void:
	put(s, Vector3(0, 0.1, 0)); put(l, Vector3(3, 0.1, 0)); await frames(60)
	check(s.rig.look.influence > 0.5, "looking at something (influence %.2f)" % s.rig.look.influence)
	check(s.rig.look_target.global_position.distance_to(l.global_position) < 2.0, "at Larry, right next to him")


func test_a_big_fall_knocks_them_flat_then_they_get_up() -> void:
	park(l)
	put(s, Vector3(0, 12.0, 0)); await frames(5)
	var went_limp := false
	for i in 120:
		await physics_frame
		went_limp = went_limp or s.rig.ragdolling
	check(went_limp, "a 12 m drop: down they go")
	var up := false
	for i in 60 * 6:
		await physics_frame
		if not s.rig.ragdolling:
			up = true
			break
	check(up, "and back up within a few seconds")
	await frames(20)
	var x0: float = s.global_position.x
	await walk(s, Vector3(1, 0, 0), 40)
	check(s.global_position.x > x0 + 1.5, "and in control again")


func test_a_headbutt_knocks_larry_over() -> void:
	put(l, Vector3(0, 0.1, -2.5)); put(s, Vector3(0, 0.1, 0.5)); await frames(30)
	await walk(s, NORTH, 10)
	s.forced = {"move": NORTH, "action": true}
	var knocked := false
	for i in 40:
		await physics_frame
		knocked = knocked or l.rig.ragdolling
	s.forced = {}
	check(knocked, "Larry goes flying")


func test_gliding_into_a_wall_flops_him() -> void:
	park(s)
	put(l, Vector3(6, 8.8, -60), Vector3(1, 0, 0)); await frames(20)     # facing the plateau's east wall
	await run_jump(l, Vector3(1, 0, 0), false, true, 70)
	check(l.rig.ragdolling, "splat into the rock")


func test_they_fidget_when_left_alone() -> void:
	park(l)
	put(s, Vector3(0, 0.1, 0)); await frames(20)
	var seen := {}
	for i in 60 * 11:
		await physics_frame
		seen[s.cur_anim] = true
	check(seen.size() >= 2, "more than standing still: %s" % str(seen.keys()))
