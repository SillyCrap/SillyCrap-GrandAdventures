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
		"test_everyone_walks_the_rock_path_up_the_cliff",
		"test_anyone_can_crack_the_ice_with_a_few_shoves",
		"test_stiffles_headbutt_smashes_the_ice",
		"test_stiffles_cant_cross_the_chasm",
		"test_larry_glides_across_the_chasm",
		"test_the_rope_bridge_over_the_chasm_and_the_pillar_treat",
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
		"test_it_starts_as_stiffles_on_his_own",
		"test_up_to_five_join_in_order",
		"test_the_screen_splits_for_each_count",
		"test_leaving_pumps_fires_faints_and_closes_the_view",
		"test_someone_else_leaving_is_gone_for_good",
		"test_a_quick_headbutt_bonks_off_a_boulder",
		"test_a_charge_smashes_the_boulder",
		"test_a_charge_bowls_larry_over",
		"test_charging_into_rock_bonks_stiffles",
		"test_larry_scoots_under_the_log",
		"test_nobody_standing_fits_under_the_log",
		"test_a_tap_still_glides",
		"test_footprints_and_grooves_in_the_snow",
		"test_the_wind_blows_and_gusts",
		"test_trees_lean_with_the_wind",
		"test_walking_packs_a_path_that_stays",
		"test_a_scoot_carves_a_deep_path_with_heaped_edges",
		"test_tails_and_scarves_blow_in_the_wind",
		"test_lanterns_swing_and_sky_lanterns_drift_up",
		"test_the_washing_blows_in_the_wind",
		"test_the_walkways_are_swept_to_stone",
		"test_they_chatter_on_their_own",
		"test_they_react_to_what_happens",
		"test_two_of_them_have_a_back_and_forth",
		"test_they_comment_on_whats_around",
		"test_the_narrator_sets_the_scene_and_larry_answers",
		"test_the_narrator_notices_where_they_get_to", "test_the_narrator_points_the_way_and_gets_impatient", "test_the_honey_patrol_brock_moo_shu_and_the_wagon", "test_the_kit_packs_furnish_the_mountain", "test_townsfolk_moves_drink_swarm_music_flip_and_weed", "test_feedback_fixes_caves_notes_turtle_and_idle_farts", "test_the_queen_court_walk_conversation_and_honey", "test_lookalikes_differ_and_townsfolk_chat", "test_the_high_mountain_climbs_on_up_to_the_bears_peak", "test_boxing_gloves_come_off_when_the_power_ends", "test_the_adventure_camera_and_walking_by_default", "test_water_splashes_and_honey_drips",
		"test_the_birds_flock_and_one_bonks_into_something",
		"test_things_sound_like_what_they_are",
		"test_everyone_lives_here_at_the_right_size",
		"test_carl_only_has_eyes_for_stiffles_and_larry",
		"test_cheeks_sends_the_chicks_and_belton_punches_them",
		"test_alfs_guitar_stops_everyone_to_listen",
		"test_big_animals_thud_and_you_feel_it",
		"test_the_rat_kids_skip_and_the_rats_work",
		"test_the_jump_rope_stays_in_the_turners_hands",
		"test_the_ram_s_chime_rings_in_the_wind",
		"test_playing_carl_moves_the_wandering_carl_aside",
		"test_ralph_flips_you_off_and_laughs",
		"test_groups_walk_their_paths_and_the_kids_play_tag",
		"test_you_can_see_the_wind",
		"test_a_power_up_gives_the_anime_cut_in",
		"test_boxing_gloves_send_them_flying",
		"test_a_honey_rush_makes_the_controls_drift",
		"test_giant_mode_grows_and_stomps",
		"test_townsfolk_grab_power_ups_and_start_fights",
		"test_each_player_pauses_in_their_own_screen_with_their_own_camera", "test_start_pauses_the_game",
		"test_every_wanted_poster_puts_up",
		"test_saving_and_picking_up_where_you_left_off",
		"test_settings_change_the_sound",
		"test_the_townsfolk_are_rigged_and_walk_properly",
		"test_casey_sits_or_staggers_never_straight",
		"test_casey_flips_his_bottle_and_drinks",
		"test_the_jadeite_mine_and_its_stinky_bees", "test_the_rockfall_and_stiffles_secret_shrine", "test_odd_jobs_for_gold", "test_lantern_pass_and_the_monastery", "test_the_paths_are_worn_into_the_land", "test_medusa_lives_in_her_own_hidden_hollow", "test_gold_nuggets_and_medusa_sells_the_weather",
		"test_round_the_mountain_the_snow_clears_to_sunshine",
		"test_the_anime_look",
		"test_hitting_townsfolk_gets_a_reaction",
		"test_touch_controls_on_a_phone",
		"test_the_menu_works_with_a_controller",
		"test_a_view_goes_to_its_players_device_and_back",
		"test_player_five_pops_up_in_the_middle_and_can_be_squeezed",
		"test_the_lower_street_and_the_valley_city",
		"test_rails_block_walking_but_leave_the_crossings_open",
		"test_the_mountain_path_climbs_to_a_perch",
		"test_penguin_flocks_and_lanterns_fill_the_far_sky",
		"test_everyone_picks_who_they_play",
		"test_the_townsfolk_jump_and_do_their_own_moves",
		"test_walter_tries_to_fly_and_belly_flops",
		"test_the_great_sky_dolphins",
		"test_cartoon_clouds_drift_with_the_weather",
		"test_the_town_goes_about_its_day",
		"test_mischief_now_and_then",
		"test_trodden_paths_fill_in_only_when_it_snows",
		"test_everyone_works_their_own_shop",
		"test_pots_smash_and_come_back",
		"test_a_building_takes_a_beating",
		"test_the_map_the_cave_and_the_bear",
		"test_honey_thief_cats",
		"test_anime_reaction_cut_ins",
		"test_alfs_patch_and_the_honey_blunt",
		"test_a_building_suits_where_it_stands", "test_the_smoke_says_when_to_board", "test_alf_farm_always_has_local_cast_and_cat_repairs_are_reversible", "test_alf_farm_can_be_walked_both_ways",
		"test_jui_jui_the_herder_and_the_cats",
		"test_the_midnight_sun_and_the_very_next_day",
		"test_townsfolk_have_their_own_fidgets",
		"test_a_host_on_the_network_pops_up_an_invite",
		"test_starting_over_the_cats_take_everything",
		"test_the_terraces_climb_and_the_mountain_folk_live_there",
		"test_a_rope_bridge_over_the_gorge_to_medusas_shrine",
		"test_up_the_ridge_to_cloud_dock",
		"test_the_dolphin_ferry_flies_you_to_west_switchback",
		"test_down_the_west_pass_to_jade_valley_and_the_bee_cave", "test_the_honey_bog_its_boardwalks_and_frogs",
		"test_everyone_has_a_job_and_the_land_has_shape",
		"test_shops_sell_power_ups_for_gold",
		"test_townsfolk_leave_tracks_in_the_snow",
	]
	# Optionally run a named subset, e.g. -- test_the_lower_street_and_the_valley_city
	var selected := OS.get_cmdline_user_args()
	for pick in selected:
		if pick not in tests:
			push_error("Unknown test " + pick)
			quit(2)
			return
	for t in tests:
		if not selected.is_empty() and t not in selected:
			continue
		current = t
		await _fresh(t != "test_start_pauses_the_game")
		var before := failures
		await call(t)
		if failures == before:
			passed += 1
			print("ok   ", t)
		else:
			print("FAIL ", t)
	print("\n%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)


var current := ""
const POWER_TESTS := ["test_a_power_up_gives_the_anime_cut_in", "test_townsfolk_grab_power_ups_and_start_fights"]
const FOLK_TESTS := ["test_the_queen_court_walk_conversation_and_honey", "test_everyone_lives_here_at_the_right_size", "test_odd_jobs_for_gold", "test_the_rockfall_and_stiffles_secret_shrine", "test_lantern_pass_and_the_monastery", "test_the_honey_bog_its_boardwalks_and_frogs", "test_townsfolk_moves_drink_swarm_music_flip_and_weed", "test_lookalikes_differ_and_townsfolk_chat", "test_the_honey_patrol_brock_moo_shu_and_the_wagon", "test_carl_only_has_eyes_for_stiffles_and_larry",
	"test_cheeks_sends_the_chicks_and_belton_punches_them", "test_alfs_guitar_stops_everyone_to_listen",
	"test_big_animals_thud_and_you_feel_it", "test_the_rat_kids_skip_and_the_rats_work", "test_the_jump_rope_stays_in_the_turners_hands", "test_the_ram_s_chime_rings_in_the_wind",
	"test_playing_carl_moves_the_wandering_carl_aside", "test_ralph_flips_you_off_and_laughs", "test_everyone_picks_who_they_play", "test_walter_tries_to_fly_and_belly_flops", "test_townsfolk_leave_tracks_in_the_snow",
	"test_the_town_goes_about_its_day", "test_mischief_now_and_then", "test_everyone_has_a_job_and_the_land_has_shape", "test_everyone_works_their_own_shop", "test_pots_smash_and_come_back", "test_the_map_the_cave_and_the_bear", "test_honey_thief_cats", "test_alfs_patch_and_the_honey_blunt", "test_alf_farm_always_has_local_cast_and_cat_repairs_are_reversible", "test_alf_farm_can_be_walked_both_ways", "test_jui_jui_the_herder_and_the_cats", "test_townsfolk_have_their_own_fidgets", "test_shops_sell_power_ups_for_gold",
	"test_groups_walk_their_paths_and_the_kids_play_tag", "test_townsfolk_grab_power_ups_and_start_fights",
	"test_the_townsfolk_are_rigged_and_walk_properly", "test_casey_sits_or_staggers_never_straight",
	"test_casey_flips_his_bottle_and_drinks", "test_gold_nuggets_and_medusa_sells_the_weather",
	"test_hitting_townsfolk_gets_a_reaction"]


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
	load("res://scripts/save_game.gd").wipe()             # (every test starts a new game)
	root.get_tree().paused = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.pause==null or not main.is_processing():await process_frame
	main.start(two_player)
	if not current in FOLK_TESTS:                          # (the townsfolk step aside for the physics tests)
		for n in main.folk.all:
			n.set_played(true)
	main.level.town_ext.sky.next_straggle = INF            # (no stray penguins unless a test sends one)
	for w in main.level.town_ext.dolphins.whales:          # (nor dolphins coming down)
		w.pass_t = INF
	if not current in POWER_TESTS:                         # (and the power-ups are put away)
		for pu in main.powerups:
			pu.visible = false
			pu.gone_until = INF
			pu.set_deferred("monitoring", false)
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
	put(l, Vector3(13.2, 2.8, lv.CLIFF_Z + 0.8)); await frames(30)      # Larry against the cliff (past the rock path)
	put(s, l.global_position + Vector3(0, 4.0, 0))                       # coming down onto his back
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


func test_everyone_walks_the_rock_path_up_the_cliff() -> void:
	park(s)
	put(l, Vector3(lv.PATH_RISE[0].x + 1.5, lv.TERRACE_TOP + 0.6, lv.CLIFF_Z + 1.4)); await frames(20)
	l.forced = {"move": Vector3(-1, 0, 0)}
	for i in 60 * 12:
		await physics_frame
		if l.global_position.x < lv.PATH_RISE[1].x + 0.5:
			break
	l.forced = {"move": NORTH}
	await frames(90)
	l.forced = {}
	check(l.global_position.y > lv.SHELF_TOP - 0.3 and l.global_position.z < lv.CLIFF_Z, "Larry walks the rock path up onto the shelf (y %.1f, z %.1f)" % [l.global_position.y, l.global_position.z])


func test_anyone_can_crack_the_ice_with_a_few_shoves() -> void:
	park(s)
	put(l, Vector3(0, 8.8, lv.ICE_Z + 4.0)); await frames(20)
	l.forced = {"move": NORTH}
	for i in 50:
		await physics_frame
		if lv.ice.cracks > 0:
			break
	check(is_instance_valid(lv.ice) and lv.ice.cracks == 1, "one shove: it cracks, but holds")
	for i in 60 * 6:
		await physics_frame
		if not is_instance_valid(lv.ice):
			break
	await frames(60)
	l.forced = {}
	check(not is_instance_valid(lv.ice), "a few more and it gives way")
	check(l.global_position.z < lv.ICE_Z - 0.5, "and Larry goes on through (z %.1f)" % l.global_position.z)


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


func test_the_rope_bridge_over_the_chasm_and_the_pillar_treat() -> void:
	park(l)
	put(s, Vector3(lv.BRIDGE_X, 8.8, lv.CHASM_Z0 + 4.0)); await frames(20)
	await walk(s, NORTH, 300)
	check(s.global_position.z < lv.CHASM_Z1 - 1.0 and s.global_position.y > 8.0,
		"Stiffles walks over the rope bridge (y %.1f, z %.1f)" % [s.global_position.y, s.global_position.z])
	park(s)
	put(l, Vector3(lv.PILLAR.x, 8.8, lv.CHASM_Z0 + 6.0)); await frames(20)
	l.forced = {"move": NORTH}
	while l.global_position.z > lv.CHASM_Z0 + 0.8:
		await physics_frame
	l.forced = {"move": NORTH, "jump": true, "hold": true}
	for i in 240:
		await physics_frame
		if i == 14:
			l.forced = {"move": NORTH, "action": true, "hold": true}
		if i > 14 and l.forced.get("move") == NORTH and l.global_position.z < lv.PILLAR.z + 1.2:
			l.forced = {"move": -NORTH}                                  # (over the pillar: pull back, drop on it)
		elif l.forced.get("move") == -NORTH and l.global_position.z > lv.PILLAR.z - 0.3:
			l.forced = {}
		if l.forced.is_empty() and l.is_on_floor():
			break
	await frames(30)
	check(l.global_position.y > lv.SHELF_TOP - 0.5 and absf(l.global_position.z - lv.PILLAR.z) < 2.2,
		"Larry glides out onto the pillar (y %.1f, z %.1f)" % [l.global_position.y, l.global_position.z])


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
	var pot = null
	for p in root.get_tree().get_nodes_in_group("honeypot"):
		if p.global_position.distance_to(Vector3(-8.5, 0, 6.0)) < 2.0:
			pot = p
	check(pot != null, "a pot of honey by the tavern")
	await frames(5)
	put(s, pot.global_position + Vector3(0, 0.3, -1.6), Vector3(0, 0, 1)); await frames(10)
	s.forced = {"action": true}
	for i in 40:
		await physics_frame
		if not is_instance_valid(pot) or pot.broken:
			break
	check(not is_instance_valid(pot) or pot.broken, "a head-butt breaks it")
	await frames(30)
	var drops = root.get_tree().get_nodes_in_group("honeydrop")
	check(drops.size() > 0 or game().honey == before + 1, "and out pops the honey")
	if drops.size() > 0:
		put(s, drops[0].global_position); await frames(10)
	check(game().honey == before + 1, "a pot of honey counted (%d)" % game().honey)
	check(game().honey_total >= 12, "plenty to find (%d)" % game().honey_total)


func test_both_at_the_summit_wins() -> void:
	put(s, lv.summit.position + Vector3(0, 0.5, 0)); await frames(40)
	check(not game().won, "one at the top isn't enough with two players")
	put(l, lv.summit.position + Vector3(-1.5, 0.5, 0)); await frames(40)
	check(game().won, "both at the top: summit!")


func test_solo_the_other_one_follows() -> void:
	await _fresh(false)
	check(s.controlled and not l.controlled, "solo starts as Stiffles")
	var start: Vector3 = l.global_position
	var catches_before_walk: int = l.catch_ups
	await walk(s, NORTH, 150)
	await frames(120)
	check(start.z - l.global_position.z > 6.0, "Larry walks north after Stiffles")
	_check_solo_follow_spacing("after the straight", catches_before_walk)
	# Check progress along the turned leg, not just the gap at one snapshot.
	var before_corner: Vector3 = l.global_position
	await walk(s, Vector3(1, 0, 0), 120)
	await frames(150)
	check(l.global_position.x - before_corner.x > 3.0, "Larry walks east around the corner")
	_check_solo_follow_spacing("after the corner", catches_before_walk)
	# A solo buddy is given time to recover instead of teleporting on the next frame.
	var started_behind: int = l.catch_ups
	put(l, s.global_position + Vector3(40, 0.5, 0)); l.crumbs.clear()
	await frames(10)
	check(l.catch_ups == started_behind, "Larry does not warp immediately when separated")
	var finished := false
	for frame in 1200:
		if l.global_position.distance_to(s.global_position) < 7.0:
			finished = true
			break
		await physics_frame
	check(finished, "Larry rejoins Stiffles without a hard stall (gap %.1f m)" % l.global_position.distance_to(s.global_position))
	main._drive(l)
	check(l.controlled and not s.controlled, "Y swaps to Larry")
	check(main.players[0].cam.target == l, "and the camera follows Larry")


func _check_solo_follow_spacing(where: String, catches_before_walk: int) -> void:
	var gap: float = Vector2(l.global_position.x - s.global_position.x, l.global_position.z - s.global_position.z).length()
	# Solo buddies give the player room. The 5.25 m rejoin radius allows
	# a small stop/step tolerance; avoid another exact one-frame cutoff.
	check(gap >= 2.25 and gap <= 5.5, "Larry stays nearby without crowding %s (%.2f m)" % [where, gap])
	check(l.is_on_floor() and l.catch_ups == catches_before_walk,
		"Larry follows on foot without a rescue %s" % where)


func test_split_screen_for_two() -> void:
	await frames(40)
	check(main.players.size() == 2, "two players")
	check(main.players[0].cam.target == s and main.players[1].cam.target == l, "P1 is Stiffles, P2 is Larry")
	var a = main.players[0].view; var b = main.players[1].view
	check(a.size.x < 700 and b.position.x > 600 and absf(a.size.y - b.size.y) < 2, "side by side (%s, %s)" % [a.get_rect(), b.get_rect()])
	await walk(s, Vector3(1, 0, 0), 60)
	check(main.players[0].cam.global_position.distance_to(s.global_position) < 3.0, "the left camera keeps up with Stiffles")


func test_springs_on_the_floppy_bits() -> void:
	check(s.rig.spring_count() >= 3, "Stiffles: tail, tongue and bell swing (%d)" % s.rig.spring_count())
	check(l.rig.spring_count() >= 3, "Larry: tail, tongue and mug swing (%d)" % l.rig.spring_count())
	var cloth := l.model.find_child("LarryClothSolver",true,false) as Node3D
	check(cloth!=null and cloth.get("_point_count")>0 and cloth.get("_current").size()==42,
		"Larry: separate cloth scarf uses its pinned cage rather than the old baked spring")
	check(s.rig.bodies.is_empty(), "no ragdoll until it's needed")
	s.rig.ragdoll(Vector3.ZERO)
	check(s.rig.bodies.size() >= 12, "built when they go limp (%d parts)" % s.rig.bodies.size())
	s.rig.stop_now()
	await frames(2)
	check(s.rig.bodies.is_empty(), "and taken away again")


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


func test_it_starts_as_stiffles_on_his_own() -> void:
	await _fresh(false)
	check(main.players.size() == 1 and main.players[0].pet == s, "one player: Stiffles")
	await frames(40)
	var v = main.players[0].view
	check(v.size.x > 1200 and v.size.y > 700, "full screen (%s)" % v.get_rect())
	check(not l.controlled and l.friend == s, "Larry tags along")


func test_up_to_five_join_in_order() -> void:
	await _fresh(false)
	var names := []
	for i in 4:
		var pl = main.join(main.free_slot(), 200 + i)
		names.append(pl.pet.char_name)
	check(names == ["Larry", "Carl", "Belton", "Alf"], "join order: %s" % str(names))
	check(main.join(main.free_slot(), 300) == null, "no sixth player")
	check(main.players[2].pet.kit == "llama" and main.players[3].pet.kit == "goat", "Carl glides, Belton head-butts")


func test_the_screen_splits_for_each_count() -> void:
	var scr := Vector2(1280, 720)
	var r1: Dictionary = main.layout_rects([1], scr)
	var r3: Dictionary = main.layout_rects([1, 2, 3], scr)
	var r4: Dictionary = main.layout_rects([1, 2, 3, 4], scr)
	var r5: Dictionary = main.layout_rects([1, 2, 3, 4, 5], scr)
	check(r1[1].size.x > 1270, "one: full screen")
	check(r3[1].size.y > 700 and r3[2].size.y < 362 and r3[3].position.y > 355, "three: one tall, two stacked")
	check(r4[4].position.x > 630 and r4[4].position.y > 355, "four: a grid")
	var blob: Rect2 = r5[5]
	check(blob.get_center().distance_to(scr * 0.5) < 2.0 and blob.size.x > 350 and blob.size.x < 500, "five: a blob in the middle (%s)" % blob)
	await _fresh(false)
	for i in 4:
		main.join(main.free_slot(), 200 + i)
	await frames(40)
	var p5 = main.player(5)
	check(p5.view.material == main.blob_mat, "player 5's view is the blob")
	check(p5.view.get_index() == p5.view.get_parent().get_child_count() - 1, "drawn over the other four")


func test_leaving_pumps_fires_faints_and_closes_the_view() -> void:
	main.join(3, 201)
	await frames(40)
	var p2 = main.player(2)
	var sfx = root.get_node("/root/Sfx")
	sfx.played.clear()
	main.leave(p2)
	check("shotgun_rack" in sfx.played, "the shotgun pumps")
	await frames(45)
	check("shotgun_blast" in sfx.played, "then fires")
	check(l.fainted and l.rig.ragdolling, "Larry faints")
	await frames(110)
	check(l.model.get_child_count() > 0 and _faded(l.model), "and fades away")
	await frames(60)
	check(main.players.size() == 2 and main.player(2) == null, "his view is gone (%d players)" % main.players.size())
	await frames(80)
	var a = main.player(1).view; var c = main.player(3).view
	check(c.position.x > 600 and a.size.x < 700, "the other two shift to side by side (%s, %s)" % [a.get_rect(), c.get_rect()])
	check(l.roster_dormant and not l.visible and not l.controlled,
		"Larry stays offstage while two players still share the screen")
	main.leave(main.player(3))
	await frames(60*5)
	check(main.players.size()==1 and not l.roster_dormant and not l.fainted and not l.controlled,
		"Larry returns as a sidekick when only one player remains")


func test_someone_else_leaving_is_gone_for_good() -> void:
	var carl = main.join(3, 201).pet
	await frames(20)
	main.leave(main.player(3))
	await frames(60 * 4)
	check(not is_instance_valid(carl), "Carl's gone")


func _faded(n) -> bool:
	if n is GeometryInstance3D and n.transparency > 0.8:
		return true
	for c in n.get_children():
		if _faded(c):
			return true
	return false


## Hold X to wind up, let go to charge.
func charge(p, dir: Vector3, wind_frames := 30) -> void:
	p.facing = dir
	p.forced = {"move": dir, "action": true, "action_held": true}
	await frames(wind_frames)
	p.forced = {"move": dir}
	await frames(70)
	p.forced = {}


func test_a_quick_headbutt_bonks_off_a_boulder() -> void:
	park(l)
	put(s, Vector3(11.1, lv.SHELF_TOP + 0.2, -67.0), NORTH); await frames(20)
	await walk(s, NORTH, 30)
	s.forced = {"move": NORTH, "action": true}                  # a tap
	await frames(30)
	s.forced = {}
	check(is_instance_valid(lv.boulder), "a tap doesn't break a boulder")


func test_a_charge_smashes_the_boulder() -> void:
	park(l)
	put(s, Vector3(11.1, lv.SHELF_TOP + 0.2, -60.0), NORTH); await frames(20)
	await charge(s, NORTH)
	check(not is_instance_valid(lv.boulder), "a full charge smashes it")
	await walk(s, NORTH, 60)
	check(s.global_position.z < -72.0, "and he's into the pocket (z %.1f)" % s.global_position.z)


func test_a_charge_bowls_larry_over() -> void:
	put(l, Vector3(0, 0.1, -6.0)); put(s, Vector3(0, 0.1, 2.0), NORTH); await frames(20)
	var knocked := [false]
	l.rig.ragdoll_started.connect(func(): knocked[0] = true)
	await charge(s, NORTH)
	check(knocked[0], "Larry goes flying")


func test_charging_into_rock_bonks_stiffles() -> void:
	park(l)
	put(s, Vector3(6.0, lv.TERRACE_TOP + 0.2, -36.0), Vector3(1, 0, 0)); await frames(20)
	var bonked := [false]
	s.rig.ragdoll_started.connect(func(): bonked[0] = true)
	await charge(s, Vector3(1, 0, 0))
	check(bonked[0], "BONK into the terrace wall")


func test_larry_scoots_under_the_log() -> void:
	park(s)
	put(l, Vector3(-11.1, lv.SHELF_TOP + 0.2, -64.0), NORTH); await frames(20)
	l.forced = {"move": NORTH, "action": true, "action_held": true}
	await frames(25)
	check(l.scooting, "holding X: a butt-scoot")
	l.forced = {"move": NORTH, "action_held": true}
	await frames(90)
	l.forced = {"move": NORTH}                                    # let go under the log: stays down till there's room
	await frames(30)
	l.forced = {}
	await frames(30)
	check(l.global_position.z < -72.0, "under the log and into the pocket (z %.1f)" % l.global_position.z)
	check(not l.scooting, "and stands up inside")


func test_nobody_standing_fits_under_the_log() -> void:
	park(l)
	put(s, Vector3(-11.1, lv.SHELF_TOP + 0.2, -66.0), NORTH); await frames(20)
	await walk(s, NORTH, 150)
	check(s.global_position.z > -70.5, "Stiffles can't get under (z %.1f)" % s.global_position.z)


func test_a_tap_still_glides() -> void:
	park(s)
	put(l, Vector3(0, 8.8, -60.0), NORTH); await frames(20)
	l.forced = {"move": NORTH, "action": true}                    # tap on the ground
	await frames(20)
	l.forced = {"move": NORTH}
	await frames(5)
	check(l.glide > 0.0 and not l.scooting, "a hop and a glide, not a scoot")
	l.forced = {}


func test_footprints_and_grooves_in_the_snow() -> void:
	var fx = main.get_tree().get_first_node_in_group("snowfx")
	var before: int = fx.print_count()
	put(s, Vector3(0, 0.1, 6)); await frames(10)
	await walk(s, Vector3(1, 0, 0), 60)
	check(fx.print_count() > before + 4, "hoof prints behind Stiffles (%d)" % (fx.print_count() - before))


func wind():
	return root.get_node("/root/Wind")


func test_the_wind_blows_and_gusts() -> void:
	var w = wind()
	var seen_calm := false; var seen_gust := false
	for i in 900:                                                  # a minute and a half of weather, quickly
		w._step(0.1)
		seen_calm = seen_calm or w.gust < 0.05
		seen_gust = seen_gust or w.gust > 0.6
	check(w.strength() > 1.0, "there's always a breeze (%.1f m/s)" % w.strength())
	check(seen_calm and seen_gust, "calm spells and real gusts")


func test_trees_lean_with_the_wind() -> void:
	var tree = main.get_tree().get_nodes_in_group("trees")[0]
	await frames(240)
	var w: Vector3 = wind().current
	var lean_dir := Vector2(tree.lean.x, tree.lean.y)
	check(lean_dir.length() > 0.01, "leaning (%.3f rad)" % lean_dir.length())
	check(lean_dir.normalized().dot(Vector2(w.x, w.z).normalized()) > 0.3, "downwind")


func test_walking_packs_a_path_that_stays() -> void:
	var g = lv.snow_ground
	park(l)
	var spot := Vector3(-6, 0, 2)
	check(g.packed_at(spot) < 0.05, "fresh powder to start")
	put(s, Vector3(-9, 0.1, 2), Vector3(1, 0, 0)); await frames(10)
	for k in 3:                                                    # up and down the same line
		await walk(s, Vector3(1, 0, 0), 50)
		await walk(s, Vector3(-1, 0, 0), 50)
	check(g.packed_at(spot) > 0.5, "trodden into a path (%.2f)" % g.packed_at(spot))
	await frames(600)
	check(g.packed_at(spot) > 0.5, "and it's still there ten seconds later")


func test_a_scoot_carves_a_deep_path_with_heaped_edges() -> void:
	var g = lv.snow_ground
	park(s)
	put(l, Vector3(0, 8.8, -48), NORTH); await frames(10)
	l.forced = {"move": NORTH, "action": true, "action_held": true}
	await frames(60)
	l.forced = {}
	var mid := Vector3(0, 8.4, -53)
	check(g.packed_at(mid) > 0.8, "packed flat down the middle (%.2f)" % g.packed_at(mid))
	var px: Vector2 = g._px(mid + Vector3(0.75, 0, 0))
	var edge: float = g.image.get_pixel(int(px.x), int(px.y)).g
	check(edge > 0.1, "snow heaped along the edge (%.2f)" % edge)


func test_tails_and_scarves_blow_in_the_wind() -> void:
	await frames(10)
	check(l.rig.springs.external_force.length() > 0.01, "the wind pushes Larry's scarf and tail")


func test_lanterns_swing_and_sky_lanterns_drift_up() -> void:
	var lantern = null
	# Resolve prop scripts after the autoloads. Their material dependencies
	# can reference the running game and must not compile before it exists.
	var hanging = load("res://scripts/props/lantern.gd")
	for n in lv.get_children():
		if is_instance_of(n,hanging):
			lantern = n; break
	var sky = lv.sky
	var y0: float = sky.lanterns[0][0].position.y
	await frames(180)
	check(lantern != null and lantern.swing.length() > 0.001, "the lanterns swing in the wind (%.4f)" % lantern.swing.length())
	check(sky.lanterns[0][0].position.y > y0 + 0.5, "the sky lanterns float up")


func test_the_washing_blows_in_the_wind() -> void:
	var line = null
	var laundry = load("res://scripts/props/laundry.gd")
	for n in lv.get_children():
		if is_instance_of(n,laundry):
			line = n; break
	await frames(240)
	check(line != null and line.started, "pegged out")
	check(line.billow() > 0.08, "billowing out (%.2f m)" % line.billow())


## One from the building maker: jump on its roof, butt its door and get it back, and dive through its window.
func test_a_building_takes_a_beating() -> void:
	var up := Vector3(0, 90, 0); var ground := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new()
	b.size = Vector3(60, 1, 60); c.shape = b; c.position.y = -0.5; ground.add_child(c); lv.add_child(ground); ground.global_position = up
	var n: Node3D = load("res://scripts/buildings/building_maker.gd").make({"style": "house", "seed": 1, "shape": "plain", "walk_in": true, "ajar": 0.0, "porch_rail": false, "green": 0.0, "snow": 0.9,
		"has": {"plant": false, "street": false, "yard": false, "guard": false, "vine": false}})
	lv.add_child(n); n.global_position = up
	var body = n.get_node("Body"); var size: Vector3 = n.get_meta("size"); park(l); await frames(4)
	put(s, up + Vector3(1.5, size.y + 3.0, 1.2)); await frames(150)
	check(s.is_on_floor() and s.global_position.y > up.y + 2.5, "landed on the roof (%.1f up)" % (s.global_position.y - up.y))
	check(body.slides > 0, "and the snow went")
	# the door
	var doors := []
	for d in get_nodes_in_group("swing_door"):
		if n.is_ancestor_of(d) and d.global_basis.x.normalized().dot(Vector3.RIGHT) > 0.7: doors.append(d)
	check(not doors.is_empty(), "it's got doors")
	if not doors.is_empty():
		var d = doors[0]; var mid: Vector3 = d.to_global(Vector3(d.size.x * 0.5, 0, 0)); var got := []; var heard := func(what): got.append(what)
		s.event.connect(heard); put(s, Vector3(mid.x, up.y + 0.6, mid.z + 1.5)); await frames(20)
		s.forced = {"move": NORTH, "action": true}; await frames(2); s.forced = {}
		await frames(100)
		s.event.disconnect(heard); check("doored" in got, "butted the door, and it came back at them (%s)" % [got])
	# the window
	var hole: CollisionShape3D
	for k in body.panes:
		if body.panes[k].global_basis.z.z > 0.8 and (hole == null or body.panes[k].global_position.y < hole.global_position.y): hole = body.panes[k]
	check(hole != null, "it's got a window")
	if hole != null:
		var at := hole.global_position; await frames(200); var was: int = body.broken
		put(s, Vector3(at.x, up.y + 0.6, at.z + 4.2)); await frames(60)
		s.forced = {"move": NORTH, "action": true, "action_held": true}; await frames(30)
		s.forced = {"move": NORTH}; await frames(8); s.forced = {"move": NORTH, "jump": true}; await frames(45); s.forced = {}; await frames(30)
		check(body.broken > was and s.global_position.z < at.z - 0.3, "dived in through the window (%d broken, %.1f m past it)" % [body.broken - was, at.z - s.global_position.z])
	n.queue_free(); ground.queue_free(); park(s); await frames(20)


func test_the_walkways_are_swept_to_stone() -> void:
	var g = lv.snow_ground
	check(g.cleared_at(Vector3(0, 0, 0)) > 0.8, "the plaza walkway is swept")
	check(g.cleared_at(Vector3(0, 8.4, -88)) > 0.8, "and the way up the mountain")
	check(g.cleared_at(Vector3(6, 0, 10)) < 0.1, "but not the whole plaza")


func test_they_chatter_on_their_own() -> void:
	var said := {}
	for i in 60 * 25:                                              # 25 seconds of standing about
		await physics_frame
		for p in [s, l]:
			if p.speech.speaking():
				said[p.speech.text] = true
	check(said.size() >= 2, "they said things: %s" % str(said.keys()))


func test_they_react_to_what_happens() -> void:
	var reacted := false
	for k in 8:                                                    # not every time, but soon enough
		main.banter.last_line.clear()
		l.squish()
		await frames(5)
		if l.speech.speaking() and l.speech.text in Banter.REACT["squished"]["Larry"]:
			reacted = true
			break
		await frames(10)
	check(reacted, "Larry complains about being squished")
func test_two_of_them_have_a_back_and_forth() -> void:
	put(s, Vector3(0, 0.1, 0)); put(l, Vector3(2, 0.1, 0)); await frames(10)
	seed(3)
	var b = main.banter
	var replied := false
	for k in 10:
		b.pending.clear()
		b._chatter(s)
		if not b.pending.is_empty():
			var reply: String = b.pending[0][2]
			for i in 200:
				await physics_frame
				if l.speech.speaking() and l.speech.text == reply:
					replied = true
					break
			break
	check(replied, "Stiffles starts something, Larry answers")


func test_they_comment_on_whats_around() -> void:
	put(s, Vector3(9.6, 0.1, 5.5)); await frames(5)                   # by the washing line
	check(main.banter._sight_near(s) == "washing", "spots the washing")
	put(s, Vector3(0, 8.6, lv.ICE_Z + 3.0)); await frames(5)
	check(main.banter._sight_near(s) == "ice", "spots the ice wall")


func test_the_narrator_sets_the_scene_and_larry_answers() -> void:
	var n = main.narrator
	check(n.said.has("start"), "the story begins")
	var answered := false
	for i in 60 * 14:
		await physics_frame
		if l.speech.speaking() and l.speech.text == "I can HEAR you.":
			answered = true
			break
	check(n.bar.visible or answered, "the words go up")
	check(answered, "and Larry answers back")
	check(n.recorded > 0 and n.player.stream != null, "in the recorded narrator's voice")
	var missing := []
	var names: Array = load("res://scripts/narrator_lines.gd").NAMES
	for d in load("res://scripts/characters.gd").STARTERS:
		check(d.name in names, "%s has a line for turning up" % d.name)
	for k in n.LINES:
		var keys: Array = [k] if not "%s" in n.LINES[k][0] else names.map(func(w): return "%s_%s" % [k, w])
		for kk in keys:
			if not ResourceLoader.exists("res://assets/narrator/%s.ogg" % kk):
				missing.append(kk)
	for site in main.exploration_map._sites():
		if not n.PLACE_BEATS.has(site.id):
			check(n.LINES.has("at_" + site.id), "%s gets a line when it's found" % site.title)
	check(missing.is_empty(), "every line is recorded (missing: %s)" % [missing])


func test_the_narrator_notices_where_they_get_to() -> void:
	var n = main.narrator
	put(s, Vector3(0, 8.8, lv.ICE_Z + 5.0)); await frames(10)
	check(n.said.has("ice"), "the ice wall gets a line")
	put(s, Vector3(0, 8.8, lv.CHASM_Z0 + 4.0)); await frames(10)
	check(n.said.has("chasm"), "so does the chasm")
	var pr: Rect2 = lv.weed.plot
	put(s, Vector3(pr.get_center().x, lv.high.ground_y(pr.get_center().x, pr.get_center().y) + 0.8, pr.get_center().y)); await frames(10)
	check(n.said.has("patch"), "so does Alf's patch")
	var quiet := func(): n.queue.clear(); n.local_queue.clear(); n.busy_until = 0.0          # (asides wait for a gap: see narrator.gd QUIPS)
	lv.town_ext.dolphins.swoop(0)
	check(not n.said.has("dolphin"), "an aside doesn't cut across a story line")
	quiet.call(); lv.town_ext.dolphins.swoop(0)
	check(n.said.has("dolphin"), "and a dolphin coming down low")
	var pots = main.get_tree().get_nodes_in_group("honeypot")
	if not pots.is_empty():
		put(s, pots[0].global_position + Vector3(1.6, 0.6, 0)); await frames(5)      # (nobody there to see it, nothing to say)
		quiet.call(); pots[0].smash()
		check(n.said.has("pot1"), "and the first honey pot smashed")


func test_the_narrator_points_the_way_and_gets_impatient() -> void:
	var n = main.narrator; var st = main.story
	put(s, Vector3(58.0, 32.8, -60.0)); await frames(10)
	check(n.said.has("cloud_dock"), "Cloud Dock gets a line on arrival")
	put(s, Vector3(-110.0, lv.valley.Y + 0.8, -60.0)); await frames(10)
	check(n.said.has("jade_valley"), "so does Jade Valley")
	var ask := func(wait: float) -> String:
		n.queue.clear(); n.clock += 100.0; n.busy_until = 0.0; n.lost_t = wait + 1.0; n.hint_said = ""
		n._guide(0.0)
		return n.hint_said
	n.progress()
	check(ask.call(n.HINT_FAR) == "hint_far", "wandered right off: the narrator says the story's up the mountain")
	put(s, Vector3(10.0, lv.SHELF_TOP + 0.8, -73.0))
	n.progress()
	check(ask.call(n.HINT_AFTER - 10.0) == "", "nothing new for a little while: no nagging yet")
	check(ask.call(n.HINT_AFTER) == "hint_map1", "a while: a hint at the nearest map piece (the boulder pocket)")
	check(ask.call(n.HINT_GAP) == "hint_nudge", "still nothing: a nudge")
	check(ask.call(n.HINT_GAP) == "hint_sigh", "then a sigh")
	check(ask.call(n.HINT_GAP) == "hint_sulk", "then a sulk")
	check(ask.call(n.HINT_GAP) == "hint_map1", "then the hint again")
	st._take(st.pieces[0], s)
	check(n.hints == 0 and n.lost_t == 0.0, "finding a piece starts the clock again")
	st.found = st.PIECES
	check(ask.call(n.HINT_AFTER) == "hint_summit", "with the whole map: off to the bear at the top")


func test_the_honey_patrol_brock_moo_shu_and_the_wagon() -> void:
	var f = main.folk; var pt = f.patrol
	check(pt != null and pt.wagon != null and pt.cop != null and pt.yak != null, "the Honey Patrol: Officer Brock, Moo Shu and the wagon")
	var narrow: Array = pt.blocked()
	check(narrow.is_empty(), "the wagon's route is all wide road (narrow at: %s)" % [narrow.slice(0, 3)])
	var cop = pt.cop
	check(cop.extra.has("cone"), "Brock has his ice cream")
	# a stray jui jui near him: he confiscates it (and gets no power from it)
	var pu = main.get_tree().get_nodes_in_group("powerup")[0]
	cop.riding = null; cop.extra.erase("board")
	pu.drop_here(cop.global_position + Vector3(2.0, 0, 0))
	f.seek_t = 0.0
	var took := false
	for i in 60 * 8:
		await physics_frame
		if cop.confiscated > 0:
			took = true
			break
	check(took and not pu.visible, "he goes and confiscates a stray jui jui")
	check(cop.power == "", "and no power-up for him")
	# trouble in front of him: he says something; he doesn't step in
	put(s, cop.global_position + Vector3(3.0, 0.3, 0))
	var before: int = f.cop_lines
	f.cop_said = -99.0
	f.witness(s, "knocked")
	check(f.cop_lines == before + 1 and cop.speech.speaking(), "a scrap in front of him: he passes comment")
	check(not cop.extra.has("grudge") and cop.power == "", "and doesn't get involved")
	# on patrol: he rides, the yak pulls, the wagon rolls along the street
	pt.board()
	var w0: Vector3 = pt.wagon.global_position
	await frames(60 * 5)
	check(pt.wagon.global_position.distance_to(w0) > 4.0, "the yak pulls the wagon down the street (%.1f m)" % pt.wagon.global_position.distance_to(w0))
	check(cop.global_position.distance_to(pt.seat.global_position) < 0.3, "with Brock up on the seat")
	check(pt.yak.global_position.distance_to(pt.wagon.global_position) < 6.0, "and Moo Shu out in front, in the shafts")
	pt.park()
	check(cop.riding == null and pt.phase == "beat", "parked: Brock climbs down for a wander")


func test_the_kit_packs_furnish_the_mountain() -> void:
	var d = main.dressing
	var total := 0
	for k in d.placed:
		total += d.placed[k]
	check(total >= 60, "the kit packs' pieces are out round the mountain (%d)" % total)
	for k in ["stall_veg", "lantern_post", "well", "cherry_tree", "bamboo", "dock_shop", "mooring_posts", "crane_pulley", "tent", "signpost", "boxing_ring",
			"champ_belt", "treasure_pile", "honey_stalactites", "cave_mushrooms", "honey_throne"]:
		check(d.placed.get(k, 0) > 0, "%s is in the world" % k)
	check(d.skipped.size() <= 5, "and nearly everything found room (skipped: %s)" % [d.skipped])
	var bridges: Array = lv.river.bridges
	check(not bridges.is_empty() and bridges[0].name.contains("footbridge"), "the river's crossed by arched timber footbridges")
	check(main.folk.patrol.blocked().is_empty(), "and none of it is in the Honey Patrol's way")


func test_water_splashes_and_honey_drips() -> void:
	var fall = lv.terraces.falls[0]
	var sp = fall.find_children("Splash*", "", true, false)
	check(not sp.is_empty() and sp[0].has_node("Droplets") and sp[0].has_node("Mist"), "each waterfall lands in a splash: spray, foam, mist")
	check(lv.river.rapids > 0, "the river runs white where it drops fast (%d)" % lv.river.rapids)
	var cave_splashes: Array = lv.valley.find_children("*", "Node3D", true, false).filter(func(n): return n.has_node("Droplets") and "kind" in n and n.kind == "honey")
	check(cave_splashes.size() >= 5, "the honey falls land in slow honey splashes (%d)" % cave_splashes.size())
	var d = main.dressing.drips
	check(d != null and d.drips.size() >= 10, "honey gathers on the stalactites")
	var before: int = d.plops + lv.valley.honey_drips.plops
	await frames(60 * 6)
	check(d.plops + lv.valley.honey_drips.plops > before, "and drips off, plopping into the honey below")
	check(main.sun.light_cull_mask & (1 << (lv.valley.CAVE_LAYER - 1)) == 0, "no sunshine in the bee cave: its own warm light")
	var p := 0
	for k in lv.terrain.extras:
		p += lv.terrain.extras[k].multimesh.instance_count
	check(lv.terrain.extras.has("cherry_tree") and lv.terrain.extras.has("rocks_a") and p > 300,
		"the land's filled out: blossom and bamboo round the sunny side, rocks and stones everywhere (%d)" % p)


func test_the_high_mountain_climbs_on_up_to_the_bears_peak() -> void:
	var hm = lv.high
	check(hm != null and hm.trail_length() > 1200.0, "a long trail on up from Summit Camp (%.0f m)" % hm.trail_length())
	var start: Vector3 = hm.TRAIL[1]
	check(absf(lv.terrain.ground_y(start.x, start.y) - start.z) < 1.5, "the trail runs on out of the camp, cut into the land")
	var lp: Vector3 = hm.pad("lantern_pass")
	check(absf(hm.ground_y(lp.x, lp.z) - lp.y) < 0.5, "flat ground at Lantern Pass")
	check(hm.bridges.size() == 2, "rope bridges between the spires")
	var a: Vector3 = hm.pad("spire_a"); var b: Vector3 = hm.pad("spire_b")
	var mid := (a + b) * 0.5
	check(hm.ground_y(mid.x, mid.z) < a.y - 25.0, "over a deep gorge (%.0f m down)" % (a.y - hm.ground_y(mid.x, mid.z)))
	check(lv.summit.position.distance_to(hm.PEAK) < 1.0 and hm.PEAK.y > 150.0, "the top is the Bear's Peak, way up high")
	check(main.folk.by_name["The Bear"].home.distance_to(hm.PEAK) < 15.0, "and the bear lives up there")


func test_boxing_gloves_come_off_when_the_power_ends() -> void:
	var pw = load("res://scripts/powers.gd")
	var bare = s.model.find_children("glove_*","MeshInstance3D",true,false)
	check(bare.is_empty() and not s.model_root.has_meta("power_glove_anchors"),"base hero has no gloves")
	pw.grant(s,"gloves",main)
	var attached: Array=s.model_root.get_meta("power_glove_anchors",[])
	var equipped := []
	for anchor in attached:
		for c in anchor.get_children():
			if c.is_in_group("power_glove"):
				equipped.append(c)
	check(equipped.size()==2 and equipped.all(func(c):return c.is_visible_in_tree()),"one visible glove on each animated hoof")
	pw.end(s)
	check(not s.model_root.has_meta("power_glove_anchors") and equipped.all(func(c):return not is_instance_valid(c) or not c.is_inside_tree()),
		"both equipment props are removed when boxing ends")


func test_the_jump_rope_stays_in_the_turners_hands() -> void:
	var f = main.folk
	var sq = f.by_name["Squeak"]; var nib = f.by_name["Nib"]
	var rope = f.by_name["Pip"].extra["rope"]
	await frames(30)
	check(rope.a.distance_to(sq.global_position + rope.hand) < 0.05 and rope.b.distance_to(nib.global_position + rope.hand) < 0.05,
		"the rope's ends are in the turners' hands")
	check(rope.turning(), "and it turns")
	sq.fling(Vector3(6, 4, 0), "Wah!")
	await frames(10)
	check(not rope.turning(), "knock a turner flying and the rope drops: nothing floats where she was")
	var pu = main.get_tree().get_nodes_in_group("powerup")[0]
	pu.drop_here(f.by_name["Pip"].global_position + Vector3(2.0, 0, 0))
	for i in 4:
		f.seek_t = 0.0
		await frames(30)
	check(not f.by_name["Pip"].extra.has("seek"), "and the jumper doesn't run off after a power-up mid-game")


func test_the_adventure_camera_and_walking_by_default() -> void:
	var cam = main.players[0].cam
	check(cam.VIEWS[cam.view][0] == "Adventure", "the camera starts over the shoulder (%s)" % cam.VIEWS[cam.view][0])
	check(absf(cam.cam.fov - 38.0) < 0.5 and cam.side > 0.0, "with a 35 mm-ish lens, them off to the left of the frame")
	check(s.WALK < 0.6, "and they walk unless you hold sprint")
	cam.rush = 0.0
	cam._speed_feel(0.016, 0.5)
	var close: float = cam.distance; var lens: float = cam.cam.fov
	for i in 120:
		cam._speed_feel(0.016, s.speed)
	check(cam.distance > close + 1.5 and cam.cam.fov > lens + 15.0, "at a run the camera pulls back and the lens opens wide (%.1f m, %.0f deg)" % [cam.distance, cam.cam.fov])
	s.charging = 0.5
	for i in 60:
		cam._speed_feel(0.016, s.speed)
	s.charging = 0.0
	check(cam.speed_lines and cam.speed_lines.visible, "flat out, speed lines streak in at the sides")
	for i in 400:
		cam._speed_feel(0.016, 0.5)
	check(absf(cam.distance - close) < 0.2, "and walking again it settles back in close")
	var was: float = s.global_position.distance_to(Vector3.ZERO)
	Input.action_press("p1_sprint")
	var inp: Dictionary = s._read_input() if s.controlled else {}
	Input.action_release("p1_sprint")
	check(not s.controlled or inp.has("move"), "(sprint reads)")


func _lookalike_meshes(actor: Node) -> Array[Node]:
	var model: Node = actor.get("model")
	if not is_instance_valid(model):
		return []
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.push_front(model)
	return meshes


func _has_authored_look(actor: Node) -> bool:
	var checked := 0
	for part: MeshInstance3D in _lookalike_meshes(actor):
		if not part.mesh:
			continue
		for surface in part.mesh.get_surface_count():
			var authored := part.mesh.surface_get_material(surface)
			if not authored:
				continue
			checked += 1
			if part.get_active_material(surface) != authored:
				return false
	return checked > 0


func test_lookalikes_differ_and_townsfolk_chat() -> void:
	var f = main.folk
	var chicks: Array = f.all.filter(func(n): return n.role == "chick")
	var heights := {}
	for c in chicks:
		heights[snappedf(c.height, 0.01)] = true
	# The chick is not an approved wardrobe atlas. Keep its original
	# colours while retaining the authored size variety within the flock.
	check(heights.size() >= 4, "Cheeks' chicks vary in size (%d heights)" % heights.size())
	check(chicks.size() > 0 and chicks.all(_has_authored_look), "chicks keep their authored feathers")
	var cheeks = f.by_name.get("Cheeks")
	check(is_instance_valid(cheeks) and _has_authored_look(cheeks), "Cheeks keeps the authored look")
	var outfits := {}
	for n in f.all:
		if n.role != "ratkid":
			continue
		for part: MeshInstance3D in _lookalike_meshes(n):
			if not part.mesh:
				continue
			for surface in part.mesh.get_surface_count():
				var mat := part.get_surface_override_material(surface) as ShaderMaterial
				if mat and mat.get_shader_parameter("profile") == 1:
					var wool = mat.get_shader_parameter("cloth_ink")
					if wool is Color:
						outfits[wool] = true
	check(outfits.size() >= 2, "approved rat-kid wool uses distinct wardrobe swatches (%d colours)" % outfits.size())
	var a = f.by_name["Mayor Ping"]; var b = f.by_name["Noodle Seller Fu"]
	b.global_position = a.global_position + Vector3(1.5, 0, 0)
	for n in [a, b]:
		n.state = "idle"; n.extra.erase("talking_to")
	var before: int = f.chats
	f.chat_t = 0.0
	for i in 30:
		await physics_frame
		if f.chats > before:
			break
	check(f.chats > before, "two townsfolk who meet stop for a chat")


func test_feedback_fixes_caves_notes_turtle_and_idle_farts() -> void:
	# no snow falling in a cave
	var v = lv.valley
	put(s, v.CAVE + Vector3(0, 0.8, 20)); await frames(100)
	check(not main.players[0].cam.flakes.emitting, "no snow falling inside the bee cave")
	# the turtle: a stair up its side, the Queen Bee within reach on top
	check(v.cave_chamber.has_node("QueenCourtSpiral") and v.nest.y - v.CAVE.y < 8.0, "a walkable spiral up to the Queen Bee")
	put(s, v.nest + Vector3(1.5, 0.5, 0)); await frames(30)
	check(s.global_position.y > v.CAVE.y + 6.0, "and you can stand up there with her (y %.1f)" % (s.global_position.y - v.CAVE.y))
	# notes about something happening: only for players near it
	put(s, Vector3(0, 0.8, 30)); await frames(5)
	main.last_flash = ""
	main.folk_note("Something far away.", Vector3(500, 0, 500))
	main.folk_note("Something right here.", s.global_position)
	check(not main.last_flash.contains("far away") and main.last_flash.contains("right here"), "notes only for players near enough (%s)" % main.last_flash)
	# stood about too long: a fart, and the friend nearby keels over
	put(l, s.global_position + Vector3(2.0, 0, 0)); await frames(40)
	s.still_t = s.next_idle_fart + 0.1
	await frames(5)
	check(s.idle_farts > 0, "stand about too long and Stiffles farts")
	await frames(60 * 2)
	check(l.whiffs > 0, "and Larry, close by, gets a whiff")


func test_the_queen_court_walk_conversation_and_honey() -> void:
	park(l)
	var center: Vector3 = lv.valley.CAVE
	var court = load("res://scripts/bee_queen_court.gd")
	var specials = load("res://scripts/specials.gd")
	var points: Array = []
	for at: Vector3 in court.spiral():
		points.append(center + at)
	put(s, center + Vector3(0,0.21,16.1))
	await frames(8)
	s.forced = {"interact": true}
	await frames(12)
	check(main.quests.queen_turns == 0, "cannot start the Queen's conversation from the lower bank")
	# Fork off the main deck, cross both back spans and return without jumps.
	var lookout: Array = []
	for at: Vector3 in [Vector3(4.42,7.33,-8.75), Vector3(3.22,7.31,-11.305),
			Vector3(2.02,7.92,-13.86), Vector3(1.0,7.92,-15.66),
			Vector3(-1.04,7.95,-16.42), Vector3(-3.76,7.665,-17.925),
			Vector3(-6.48,8.34,-19.43), Vector3(-8.95,8.34,-20.67)]:
		lookout.append(center + at)
	var fork := points.find(lookout[0])
	check(fork >= 0, "walkway includes the rear lookout turn")
	if fork >= 0:
		check(await walk_bee_tunnel(s, points.slice(0,fork+1)), "walk to the split behind the turtle")
		check(await walk_bee_tunnel(s,lookout),"cross both rear spans to the old hive lookout")
		lookout.reverse()
		check(await walk_bee_tunnel(s,lookout),"return from the lookout to the Queen's walk")
		# Continue from the fork. Keep the full original points for departure.
	var aboard := await walk_bee_tunnel(s,points.slice(fork+1) if fork >= 0 else points)
	check(aboard, "walk the entire continuous ramp, no jumps or teleport")
	if not aboard:
		return
	var meet := center + Vector3(0.0, court.COURT_HEIGHT, -1.38)
	check(await walk_bee_tunnel(s, [meet]), "walk into the Queen's speaking range")
	s.forced = {"interact": true}
	await frames(20)
	var qb = main.folk.by_name["Queen Bee"]
	check(main.quests.queen_turns == 1 and "bear" in qb.speech.text.to_lower(), "Interact starts the Queen's own dialogue")
	await frames(42)
	s.forced = {"interact": true}
	await frames(20)
	check(main.quests.queen_turns == 2 and "map" in qb.speech.text.to_lower(), "next press reveals the map clue")
	points.reverse()
	check(await walk_bee_tunnel(s, points), "same walking route returns to the bank")
	var dry := float(specials.effect(s)[0])
	put(s,center+Vector3(-4.1,0.10,8.8))
	await frames(5)
	var honey := float(specials.effect(s)[0])
	check(dry > 0.97 and honey < 0.57, "deep honey slows a dry-speed pet; boards and bank do not")
	check(await walk_bee_tunnel(s,[center+Vector3(-4.1,0.06,14.55)]), "can wade back onto the bank")
	check(specials.effect(s)[0] > 0.97, "dry ground restores normal speed")


func test_townsfolk_moves_drink_swarm_music_flip_and_weed() -> void:
	var sp = load("res://scripts/specials.gd")
	var pw = load("res://scripts/powers.gd")
	var f = main.folk
	var casey = f.by_name["Casey"]
	put(s, casey.global_position + Vector3(2, 0.3, 0)); await frames(5)
	pw.grant(s, "gloves", main)
	sp.use(casey, main, "drink")
	check(s.power == "" and sp.effect(s)[0] < 1.0, "Casey drinks: Stiffles' power-up wears off and he chills right out")
	var boss = f.by_name["Cheeks"]
	sp.use(boss, main, "swarm")
	check(boss.victim != null, "Cheeks calls his gang on whoever's closest")
	var alf = f.by_name["Alf"]
	var listener = f.by_name["Granny Ram"]
	listener.global_position = alf.global_position + Vector3(2, 0, 0)
	sp.use(alf, main, "music")
	check(listener.listening_to == alf, "Alf plays: everyone near stops to listen")
	var ralph = f.by_name["Ralph"]
	put(l, ralph.global_position + Vector3(1.5, 0.3, 0)); await frames(5)
	var flips0: int = f.flips
	sp.use(ralph, main, "flip")
	check(f.flips > flips0, "Ralph flips off whoever's nearest")
	sp.use(ralph, main, "weed")
	var inp: Dictionary = pw.steer(l, {"move": Vector3(1, 0, 0)}, 0.016)
	check(inp.move.x < 0.0, "Ralph's honey weed: Larry goes the opposite way to what he means")
	check(ralph.height >= 0.85, "and Ralph's big enough to spot now")


func test_the_birds_flock_and_one_bonks_into_something() -> void:
	var f = lv.flock
	var p0: Vector3 = f.birds[0].node.position
	await frames(60)
	check(f.birds[0].node.position.distance_to(p0) > 1.0, "the birds fly about")
	var spread := 0.0
	for e in f.birds:
		spread = maxf(spread, e.node.position.distance_to(f.birds[0].node.position))
	check(spread < 25.0, "and stay together as a flock (%.1f m)" % spread)
	var before: int = f.crashes
	f.divert()
	for i in 60 * 8:
		await physics_frame
		if f.crashes > before:
			break
	check(f.crashes > before, "one goes off course and SMACK: feathers")


func test_things_sound_like_what_they_are() -> void:
	var sfx = root.get_node("/root/Sfx")
	check(sfx.streams.has("snow_step") and sfx.streams["snow_step"].size() >= 2, "the recordings loaded (%d sounds)" % sfx.streams.size())
	sfx.played.clear()
	put(s, Vector3(0, 0.1, 4)); await frames(10)
	await walk(s, Vector3(1, 0, 0), 50)
	check("snow_step" in sfx.played, "footsteps crunch in the snow")
	put(s, Vector3(0, 9.0, 4)); await frames(70)
	check("thud" in sfx.played, "a landing thuds")
	sfx.played.clear()
	main.leave(main.player(2))
	await frames(50)
	check("shotgun_rack" in sfx.played and "shotgun_blast" in sfx.played, "the shotgun is the real thing")
	check(main.players[0].vp.audio_listener_enable_3d, "player one's view hears the world")


# ------------------------------------------------------------------ the folk
func _mesh_height(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D and n.mesh:
		var bb: AABB = (xf * n.transform) * n.mesh.get_aabb()
		acc[0] = minf(acc[0], bb.position.y); acc[1] = maxf(acc[1], bb.end.y)
	for c in n.get_children():
		if c is Node3D:
			_mesh_height(c, xf * (n.transform if n is Node3D else Transform3D()), acc)


func test_everyone_lives_here_at_the_right_size() -> void:
	var f = main.folk
	check(f.all.size() >= 30, "the whole cast is out and about (%d)" % f.all.size())
	for n in f.all:
		var acc := [INF, -INF]
		_mesh_height(n.model, Transform3D(), acc)
		var h: float = acc[1] - acc[0]
		check(n.model.get_child_count() > 0 and absf(h - n.height) < n.height * 0.08,
			"%s is %.2f m tall (wanted %.2f)" % [n.char_name, h, n.height])
	check(f.by_name["The Bear"].height > f.by_name["Casey"].height and f.by_name["Casey"].height > s.body_h, "the bear towers, Casey's big, the goats are small")


func test_carl_only_has_eyes_for_stiffles_and_larry() -> void:
	var carl = main.folk.by_name["Carl"]
	put(l, Vector3(-12, 0.6, -4))                       # (Larry well out of the way, or Carl goes to him)
	carl.global_position = s.global_position + Vector3(7, 0.3, 0)
	carl.extra["mischief_until"] = carl.clock + 30.0          # (on one of his naughty spells)
	await frames(60 * 4)
	check(carl.global_position.distance_to(s.global_position) < 3.5, "Carl sidles up to Stiffles (%.1f m, %s, %s, %s)" % [carl.global_position.distance_to(s.global_position), carl.state, carl.velocity, carl.global_position])
	check(carl.speech.speaking() or carl.state == "follow", "and makes eyes at him")


func test_cheeks_sends_the_chicks_and_belton_punches_them() -> void:
	var f = main.folk
	var cheeks = f.by_name["Cheeks"]
	cheeks.extra["cool"] = 0.0
	cheeks.extra["mischief_until"] = cheeks.clock + 30.0
	park(l)
	f.by_name["Belton"].global_position = cheeks.global_position + Vector3(-5.0, 0.3, 0.0)   # (he's on patrol nearby)
	put(s, cheeks.global_position + Vector3(0, 0.3, 3.0)); await frames(5)
	var flung := false
	for i in 60 * 10:
		await physics_frame
		for n in f.all:
			if n.role == "chick" and n.state == "flung":
				flung = true
		if f.pecks > 0 and flung:
			break
	check(cheeks.victim != null or f.pecks > 0, "Cheeks spots Stiffles and gives the order")
	check(f.pecks > 0, "the chicks peck him")
	check(flung, "Belton comes over and punches a chick away")


func test_alfs_guitar_stops_everyone_to_listen() -> void:
	var f = main.folk
	var alf = f.by_name["Alf"]
	var cheeks = f.by_name["Cheeks"]
	cheeks.global_position = alf.global_position + Vector3(3, 0.2, 0)
	cheeks.victim = s
	alf.routine = [[alf.global_position + Vector3(0, 0, 8), "chat", 5.0]]   # (a song on his way somewhere, not a busk)
	alf.extra["at_stop"] = false
	alf.start_guitar()
	check(cheeks.listening_to == alf and cheeks.victim == null, "Cheeks stops to listen and forgets about you")
	check(f.music_at(alf.global_position + Vector3(5, 0, 0)), "the music's somewhere you can sneak by")
	await frames(60 * 11)
	check(alf.state != "play" and cheeks.listening_to == null, "the song ends and everyone gets back to it")


func test_big_animals_thud_and_you_feel_it() -> void:
	var f = main.folk
	var casey = f.by_name["Casey"]
	put(s, casey.global_position + Vector3(1.5, 0.3, 0))
	var steps0: int = f.steps
	var felt0: int = main.felt
	await frames(60 * 6)
	check(f.steps > steps0, "Casey's hooves come down with a thud (%d)" % (f.steps - steps0))
	check(main.felt > felt0, "and the players nearby feel it")


func test_the_rat_kids_skip_and_the_rats_work() -> void:
	var f = main.folk
	var pip = f.by_name["Pip"]
	var rope = pip.extra["rope"]
	var y0: float = pip.global_position.y
	var top := y0
	var turns0: int = rope.turns
	for i in 60 * 4:
		await physics_frame
		top = maxf(top, pip.global_position.y)
	check(rope.turns > turns0 + 2, "the rope goes round")
	check(top > y0 + 0.2, "and Pip jumps it (%.2f m)" % (top - y0))
	var rusty = f.by_name["Rusty"]
	var p0: Vector3 = rusty.global_position
	await frames(60 * 4)
	check(rusty.global_position.distance_to(p0) > 1.0 or rusty.state == "work", "Rusty's at work")


func test_the_ram_s_chime_rings_in_the_wind() -> void:
	var ram = main.folk.by_name["Granny Ram"]
	var w = root.get_node("/root/Wind")
	var rang0: int = ram.extra.get("rang", 0)
	w.process_mode = Node.PROCESS_MODE_DISABLED               # (hold the wind in a gust)
	w.current = Vector3(7, 0, 0)
	await frames(60 * 6)
	w.process_mode = Node.PROCESS_MODE_INHERIT
	check(ram.extra.get("rang", 0) > rang0, "the chime tings as the gusts blow")
	check(Synth.chime(1046.0).data.size() > 1000, "the chime's a real sound")


func test_playing_carl_moves_the_wandering_carl_aside() -> void:
	var carl = main.folk.by_name["Carl"]
	main.join(3, 102)
	await frames(10)
	check(not carl.visible, "the player is Carl now; the wandering one steps aside")
	main.leave(main.player(3))
	await frames(60 * 4)
	check(carl.visible, "and comes back when they leave")


func test_everyone_picks_who_they_play() -> void:
	var names := Characters.ALL.map(func(d): return d.name)
	check(names.size() >= 10 and names.has("Ralph") and names.has("Granny Ram") and names.has("Walter") and names.has("Casey"),
		"the townsfolk are playable (%s)" % ", ".join(names))
	check(names.has("Gomez"), "Gomez the hobo dog too")
	for n in ["Rusty", "Pip", "The Bear", "Medusa", "Queen Bee"]:
		check(not names.has(n), "but not %s" % n)
	var p1 = main.player(1); var p2 = main.player(2)
	put(s, Vector3(0, 0.3, 4)); await frames(10)
	check(main.play_as(p1, "Carl"), "player 1 becomes Carl")
	await frames(10)
	var c = p1.pet
	check(c.char_name == "Carl" and c.def.get("folk", false) and c.controlled, "in his own body, under their control")
	check(c.body_h > 1.0 and c.body_h < 1.8, "at his own size (%.2f m)" % c.body_h)
	check(not main.folk.by_name["Carl"].visible, "the wandering Carl steps aside")
	check(not s.controlled and s.roster_dormant, "and Stiffles goes home (with two playing, only who's played is about)")
	check(main.play_as(p2, "Carl") and p2.pet != c and main.play_as(p2, "Larry"), "on one screen somebody else can be Carl too, in a body of their own")
	check(Characters.next_free("Larry", main.taken()).name == "Belton", "the picker skips who's taken")
	var at = c.global_position
	await walk(c, Vector3(1, 0, 0), 60)
	check(c.global_position.distance_to(at) > 1.5, "Carl walks (%.1f m)" % c.global_position.distance_to(at))
	check(c.cur_anim in ["walk", "run"], "with his own walk (%s)" % c.cur_anim)
	# through the pause menu: Change character opens the character select
	main.pause.open(1)
	for i in 3: await process_frame
	main.pause.find_child("PlayAsButton", true, false).pressed.emit()
	await process_frame
	check(main.pause.page == "chars", "the pause menu opens the character select")
	check(main.pause.char_name_label.text == "Carl" and main.pause.turntable.get_child_count() > 0, "on who you are now, turning in the preview")
	check(main.pause.pick_button.disabled, "(you can't pick who you already are)")
	main.pause._char(1, -1)
	check(not main.pause.pick_button.disabled, "Larry too, though P2's playing him")
	await _pad(JOY_BUTTON_DPAD_RIGHT); await _pad(JOY_BUTTON_DPAD_RIGHT)
	check(main.pause.char_name_label.text == "Belton", "the d-pad browses (%s)" % main.pause.char_name_label.text)
	await _pad(JOY_BUTTON_A)
	await frames(5)
	check(p1.pet.char_name == "Belton" and not main.pause.is_open(), "A picks him and you're back in the game")
	check(not is_instance_valid(c) or c.is_queued_for_deletion(), "Carl's player body is gone")
	check(main.folk.by_name["Carl"].visible, "and Carl's back in town")
	check(main.play_as(p1, "Stiffles") and p1.pet == s and s.controlled, "and back to Stiffles")
	await frames(5)


func test_the_townsfolk_jump_and_do_their_own_moves() -> void:
	var p1 = main.player(1)
	put(s, Vector3(0, 0.3, 4)); await frames(10)
	for n in ["Ralph", "Granny Ram", "Belton", "Cheeks", "Walter", "Casey", "Carl", "Alf"]:
		check(main.play_as(p1, n), "playing %s" % n)
		await frames(15)
		var p = p1.pet
		for a in ["air", "crouch", "special"]:
			check(p.anim.has_animation(a), "%s has a %s move" % [n, a])
		var seen := {}
		p.forced = {"move": Vector3(0, 0, -1), "jump": true}
		for i in 40:
			await physics_frame
			seen[p.cur_anim] = true
		check(seen.has("air"), "%s jumps in their own jump (%s)" % [n, ", ".join(seen.keys())])
		p.forced = {}
		await frames(60)
		seen = {}
		p.forced = {"move": Vector3(0, 0, -1), "action": true, "hold": true}
		if p.kit == "llama":
			p.forced["jump"] = true                          # (the glide is from the air)
		for i in 50:
			await physics_frame
			if p.kit == "llama" and i == 12:
				p.forced["action"] = true
			seen[p.cur_anim] = true
		p.forced = {}
		check(seen.has("special"), "%s's X is their own special (%s)" % [n, ", ".join(seen.keys())])
		var idle_loops: bool = p.anim.get_animation("idle").loop_mode != Animation.LOOP_NONE
		check(idle_loops, "%s keeps breathing (idle loops)" % n)
		await frames(40)
	main.play_as(p1, "Stiffles")


func test_walter_tries_to_fly_and_belly_flops() -> void:
	var w = main.folk.by_name["Walter"]
	await frames(30)
	w.extra["next_fly"] = w.clock
	var seen := {}
	for i in 60 * 10:
		await physics_frame
		seen[w.cur_anim] = true
		if w.extra.get("flops", 0) > 0 and w.extra.get("fly", "") == "":
			break
	check(seen.has("flap"), "Walter flaps hard")
	check(seen.has("special"), "hops, belly first")
	check(w.extra.get("flops", 0) == 1, "and belly flops into the snow")
	check(seen.has("brush"), "brushes himself off")
	check(w.extra.get("fly", "x") == "" and w.extra.get("next_fly", 0.0) > w.clock + 20.0, "and gets on with his day (for now)")


func test_the_town_goes_about_its_day() -> void:
	var f = main.folk
	park(l)
	put(s, Vector3(0, 0.3, 4)); await frames(5)
	f.mischief_t = INF                                    # (no naughty spells: just their day)
	var who := ["Carl", "Belton", "Alf", "Cheeks", "Ralph"]
	var start := {}
	for nm in who:
		start[nm] = f.by_name[nm].global_position
	await frames(60 * 40)                                 # (out of sight they carry on too: far_rest.gd)
	var moved := 0
	var stops := 0
	for nm in who:
		var n = f.by_name[nm]
		if n.global_position.distance_to(start[nm]) > 6.0:
			moved += 1
		if n.routine_i > 0 or n.extra.get("at_stop", false):
			stops += 1
	check(moved >= 4, "they go about their day round the town (%d of 5 moved on)" % moved)
	check(stops >= 3, "from one place to the next (%d)" % stops)
	var spread := 0.0; var k := 0
	for a in who:
		for b in who:
			if a < b:
				spread += f.by_name[a].global_position.distance_to(f.by_name[b].global_position); k += 1
	check(spread / k > 12.0, "spread out, not huddled together (%.1f m apart on average)" % (spread / k))
	var crowd := 0
	for n in f.all:
		if n.visible and n.global_position.distance_to(s.global_position) < 3.0:
			crowd += 1
	check(crowd <= 2, "and not crowding round Stiffles (%d close by)" % crowd)


func test_trodden_paths_fill_in_only_when_it_snows() -> void:
	var g = lv.snow_ground
	var w = main.weather
	var at := Vector3(3, 0, 40)
	for k in 4:
		g.stamp(at, 0.6, 1.0)
	var p0: float = g.packed_at(at)
	check(p0 > 0.9, "a trodden patch (%.2f)" % p0)
	w.set_kind("clear")
	await frames(60 * 3)
	check(g.packed_at(at) > p0 - 0.01, "clear skies: it stays (%.2f)" % g.packed_at(at))
	w.set_kind("snow")
	w.start_flurry(60.0)
	await frames(60 * 10)
	var p1: float = g.packed_at(at)
	check(p1 < p0 - 0.04, "fresh snow falling: it fills back in (%.2f)" % p1)
	check(w.flurries == 1, "a fresh fall, now and then")


func test_everyone_has_a_job_and_the_land_has_shape() -> void:
	var f = main.folk
	var t = lv.town_ext
	check(t.drifts.size() >= 8, "snowbanks heaped round town (%d)" % t.drifts.size())
	check(t.pond != null and t.snowman != null, "a frozen pond, and a snowman going up")
	var gus = f.by_name["Gus"]
	check(gus.role == "sweeper", "Gus sweeps")
	park(l)
	put(s, Vector3(0, 0.5, 4)); await frames(5)
	f.mischief_t = INF
	var start_swept := 0.0
	var trail: Array = []
	var sm0: float = t.snowman.progress
	for i in 20:
		await frames(60)
		trail.append(gus.global_position)
	var swept := 0.0
	for p in trail:
		swept = maxf(swept, lv.snow_ground.cleared_at(p))
	check(swept > 0.5, "the walkway behind his broom is swept (%.2f)" % swept)
	check(t.snowman.progress > sm0 + 0.1, "the rat kids are building their snowman (%.2f)" % t.snowman.progress)
	var rusty = f.by_name["Rusty"]
	check(rusty.extra["spots"][1].z > 30.0, "Rusty hauls crates all the way down the street")
	# and the snowbanks are solid: Stiffles can climb one
	var bank: Node3D = t.drifts[0]
	put(s, bank.global_position + Vector3(0, 1.5, 0)); await frames(40)
	check(s.global_position.y > 0.25, "Stiffles stands on a snowbank (%.2f m up)" % s.global_position.y)


func test_pots_smash_and_come_back() -> void:
	var t = lv.town_ext
	check(t.pots.size() >= 15, "pots and vases round town (%d)" % t.pots.size())
	check(t.statues.size() >= 3, "statues: the guardian cats and the town hero")
	var pot = t.pots[0]
	park(l)
	put(s, pot.global_position + Vector3(0, 0.3, -1.6), Vector3(0, 0, 1)); await frames(20)
	s.forced = {"action": true}
	for i in 40:
		await physics_frame
		if pot.broken:
			break
	check(pot.broken, "a head-butt smashes a flower pot")
	pot.wait = 0.0
	var who = null
	for i in 60 * 55:
		await physics_frame
		if who == null and pot.replacer != null:
			who = pot.replacer
		if not pot.broken:
			break
	check(who != null, "someone in town comes over with a new one")
	check(not pot.broken and pot.replaced == 1, "and pulls it out from behind their back")


func test_the_map_the_cave_and_the_bear() -> void:
	var st = main.story
	var g = root.get_node("/root/Game")
	check(st.pieces.size() == 3, "three pieces of the old map hidden about")
	park(l)
	for p in st.pieces.duplicate():
		put(s, p.global_position + Vector3(0, -0.3, 0)); await frames(15)
	check(st.found == 3 and st.has_map(), "Stiffles finds all three (%d)" % st.found)
	check(main.map_label.text.contains("3 / 3"), "the map counter says so")
	check(st.sniffs == 3, "each piece puffs smoke the way to the honey (%d)" % st.sniffs)
	var hn = st.nearest_honey(s.global_position)
	check(hn != null and st.sniff_dir.dot((hn.global_position - s.global_position).normalized()) > 0.6, "pointing at the nearest honey")
	# up to the summit with the whole map: the bear wakes instead of the climb just ending
	g.honey = 5
	put(s, lv.summit.position + Vector3(0, 0.5, 0)); put(l, lv.summit.position + Vector3(1.5, 0.5, 0)); await frames(30)
	check(st.fight and main.state != main.State.WON, "the bear wakes for a fight")
	st.attack_t = 0.0
	put(s, st.bear.global_position + Vector3(0, 0.5, 3.0))
	await frames(4)
	check(not st._bear_tell.is_empty() and st.stomps + st.charges == 0, "the bear telegraphs the attack first")
	await frames(ceil((maxf(st.STOMP_LOAD, st.CHARGE_LOAD) + 0.2) * 60.0))
	check(st.stomps + st.charges > 0, "then follows through with an attack")
	for k in 5:
		st.fed_t = 0.0
		st.bonk(s)
	check(st.feeds == 5 and st.beaten, "five honeys and the bear's full")
	check(main.state == main.State.WON and main.win_label.text.contains("BEAR"), "the real ending")


func test_honey_thief_cats() -> void:
	var f = main.folk
	var cat = f.by_name.get("Chef Whiskers")
	var second = f.by_name.get("Chef Purrcy")
	check(cat != null and second != null and cat != second, "two chef cats in town")
	if cat == null or second == null or cat == second:
		return
	# Other townsfolk step aside, as in the physics tests. Keep the real
	# cat active so both thefts still exercise its in-world chase and pickup.
	for n in f.all:
		if n != cat:
			n.set_played(true)
	park(l)
	for pot in root.get_tree().get_nodes_in_group("honeypot"):        # (just the one pot to go for)
		pot.remove_from_group("honeypot")
	var pot = load("res://scripts/props/honey.gd").new().build(cat.global_position + Vector3(3, 0.7, 0))
	lv.add_child(pot)
	put(s, cat.global_position + Vector3(0, 0.3, -7)); await frames(5)
	cat.extra["next_steal"] = 0.0
	for i in 60 * 8:
		await physics_frame
		if f.stolen > 0:
			break
	check(f.stolen == 1 and cat.extra.get("carrying", false), "a cat sneaks up and nicks a honey pot")
	check(cat.alt.visible and not cat.model.visible, "and runs off hugging the jar")
	cat.get_hit(Vector3(1, 0, 0), 0.9, s)                              # head-butted!
	await frames(5)
	check(f.recovered == 1 and not cat.extra.get("carrying", false), "a head-butt and it drops the honey")
	var recovered_drops := root.get_tree().get_nodes_in_group("honeydrop")
	check(recovered_drops.size() > 0, "the honey splashes out to pick up")
	# The recovered honey belongs to the first scenario. Its random bounce
	# must not credit Stiffles during the second scenario.
	for drop in recovered_drops:
		drop.queue_free()
	# After a headbutt this cat can randomly hold a grudge and start a
	# fight instead of a new theft. Use the other chef for the separate
	# player encounter, at the same known clear lane as the pot chase.
	var lane: Vector3 = cat.home
	cat.set_played(true)
	second.set_played(false)
	second.global_position = lane + Vector3(0, 0.08, 0)
	second.velocity = Vector3.ZERO
	put(s, lane + Vector3(2, 0.3, 0))
	await frames(5)
	var g = root.get_node("/root/Game")
	g.honey = 2
	# No pots remain eligible, so the normal target picker must find Stiffles.
	second.extra["next_steal"] = 0.0
	for i in 60 * 6:
		await physics_frame
		if g.honey < 2:
			break
	check(g.honey == 1 and f.stolen == 2 and second.extra.get("carrying", false), "the other cat swipes honey right off Stiffles")


func test_anime_reaction_cut_ins() -> void:
	var p1 = main.player(1)
	put(s, Vector3(0, 0.3, 4)); await frames(10)
	var r0: int = main.reactions
	main.react_chance = 1.0                                # (everyday reactions are only sometimes: make this one count)
	s.event.emit("knocked_hard")
	await process_frame
	check(main.reactions == r0 + 1, "knocked flying: a reaction cut-in")
	var panel = p1.view.find_child("Reaction", true, false)
	check(panel != null and panel.face_cam != null, "with a live close-up of Stiffles' face")
	s.event.emit("honey")
	await process_frame
	check(main.reactions == r0 + 1, "but not another straight away (rationed)")
	await frames(60 * 2)
	check(p1.view.find_child("Reaction", true, false) == null, "and it's gone in a second or so")


func test_alfs_patch_and_the_honey_blunt() -> void:
	var w = lv.weed
	check(w != null and w.count > 50, "a weed field up on the hill (%d plants)" % w.count)
	var c: Vector2 = w.plot.get_center()
	put(s, Vector3(c.x, lv.high.ground_y(c.x, c.y) + 0.6, c.y)); await frames(20)
	check(w.mellowed > 0, "wander in and Stiffles comes over all giggly")
	var alf = main.folk.by_name["Alf"]
	alf.routine_i = 3; alf.extra["at_stop"] = false
	alf.global_position = Vector3(3.0, 0.3, 50.5)
	for i in 60 * 8:
		await physics_frame
		if alf.extra.get("puffs", 0) > 0:
			break
	check(alf.extra.has("blunt") and alf.extra.get("puffs", 0) > 0, "Alf takes a smoke break with his honey blunt")
	# the plants: pushed aside as you brush past, trampled flat if you charge through, whistled back up by Alf
	var x0: float = w.plot.position.x + 1.0
	put(s, Vector3(x0, lv.high.ground_y(x0, c.y) + 0.6, c.y)); await frames(5)
	var leaning := 0
	for i in w.count:
		if w.bend[i].length() > 0.05:
			leaning += 1
	check(leaning > 0, "plants lean away from Stiffles (%d)" % leaning)
	await walk(s, Vector3(1, 0, 0), 60 * 2)
	check(w.trampled() >= 4, "walking through flattens a trail (%d)" % w.trampled())
	var off: Vector3 = w.centre + Vector3(-14.0, 0, 0); put(s, Vector3(off.x, lv.high.ground_y(off.x, off.z) + 0.6, off.z))      # (he rests when there's nobody about: far_rest.gd)
	var field_alf = main.folk.farm_alf
	field_alf.global_position = w.centre + Vector3(-3.0, 0.2, 0)
	field_alf.extra.erase("next_tend")
	main.folk.replace_t = 0.0
	for i in 60 * 12:
		await physics_frame
		if w.whistled > 0 and w.trampled() == 0:
			break
	check(w.whistled > 0, "Alf comes and whistles at his patch")
	check(w.trampled() == 0, "and it all springs back up")
	put(s, Vector3(10, 0.6, 8)); put(l, Vector3(12, 0.6, 8)); await frames(150)
	check(w.remote_recovery, "and with nobody about it comes up by itself")


## Red smoke at a dock while there's nothing to get on, green while there is (scripts/buildings/berth_signal.gd).
func test_the_smoke_says_when_to_board() -> void:
	var net = lv.passenger_network; put(s, net.landings[0] + Vector3.UP * 0.2); await frames(60)
	var posts: Array = net.find_children("BerthSignal*", "Node3D", true, false); check(posts.size() == 4, "a signal at each of the four docks (%d)" % posts.size())
	for i in net.saddles.size():
		var b: Node3D = net.ferries[0]; var sig: Node3D = null
		for q in posts: if q.global_position.distance_to(net.saddles[i]) < 14.0: sig = q
		check(sig != null and sig.visible, "dock %d: it's found somewhere to stand" % i)
		if sig == null: continue
		put(s, net.landings[i] + Vector3.UP * 0.2); put(l, net.landings[i] + Vector3(0.8, 0.2, 0))
		for f in net.ferries: f.at_stop = (i + 2) % 4; f.flying = -1.0; f.cooldown = 60.0
		await frames(30); check(not sig.open and sig.smoke._alive > 5, "dock %d: red with no dolphin in" % i)
		b.at_stop = i; b.cooldown = 60.0; await frames(30); check(sig.open == net._is_open(i), "dock %d: %s with one in (stood at %s)" % [i, "green" if net._is_open(i) else "still red, it's not open yet,", sig.get_meta("spot", "?")]); print("     dock %d: %s, %s" % [i, sig.get_meta("spot", "?"), "green" if sig.open else "red"])
	put(s, Vector3(10, 0.6, 8)); put(l, Vector3(12, 0.6, 8)); await frames(5)


## Buildings made on the spot suit the spot (scripts/buildings/places.gd, here).
func test_a_building_suits_where_it_stands() -> void:
	var places = load("res://scripts/buildings/places.gd"); var maker = load("res://scripts/buildings/building_maker.gd"); var at := {}
	for q in main.exploration_map.SITES: at[q.id] = q.at
	var town: Dictionary = places.here(lv, at.lantern_town); var bog: Dictionary = places.here(lv, at.honey_bog); var mine: Dictionary = places.here(lv, at.jade_mine); var gloom: Dictionary = places.here(lv, at.mount_gloom); var peak: Dictionary = places.here(lv, at.bears_peak)
	check(town.snow >= 0.5 and town.dark == 0.0, "snow in town: %s" % town); check(bog.wet >= 0.8 and bog.snow < 0.3, "the bog's wet: %s" % bog); check(mine.jade >= 0.9 and mine.dark == 1.0, "jade in the mine: %s" % mine); check(gloom.ash >= 0.9, "ash on Gloom: %s" % gloom); check(peak.cold >= 0.8 and peak.wind >= 0.8, "cold up top: %s" % peak)
	for id in ["lantern_town", "honey_bog", "mount_gloom", "bears_peak", "jade_mine"]:
		var b: Node3D = maker.put(lv, at[id] + Vector3(4, 0, 0), 0.4, {"seed": 5}); check(b.is_inside_tree() and absf(b.global_position.y - at[id].y) < 9.0, "%s: a %s goes up there (%.1f, the ground's about %.1f)" % [id, b.get_meta("order").style, b.global_position.y, at[id].y]); b.queue_free()
	await frames(2)


func test_alf_farm_can_be_walked_both_ways() -> void:
	park(l)
	var path: Array = lv.high.alf_farm.ROUTE.duplicate()
	var first: Vector3 = path[0]
	put(s, first + Vector3.UP * 0.8)
	await frames(30)
	var chart = load("res://scripts/exploration_map.gd").new()
	check(not chart.to_save().has("alfs_plateau"), "farm stays off chart until discovered")
	for pass_idx in 2:
		for target: Vector3 in path:
			for frame in 330:
				var delta: Vector3 = target - s.global_position
				delta.y = 0.0
				if delta.length() < 0.47:
					break
				s.forced = {"move": delta.normalized()}
				await physics_frame
			var pos: Vector3 = s.global_position
			check(Vector2(pos.x - target.x, pos.z - target.z).length() < 0.59 and absf(pos.y - target.y) < 0.8,
				"farm %s on foot: reached %s from %s" % ["outbound" if pass_idx == 0 else "return", target, pos])
		s.forced = {}
		await frames(12)
		if pass_idx == 0:
			check(chart.observe(1, s.global_position, s.is_on_floor()) and chart.to_save().has("alfs_plateau"), "arrival marks the farm on the party chart")
		path.reverse()


func test_alf_farm_always_has_local_cast_and_cat_repairs_are_reversible() -> void:
	var farm = lv.high.alf_farm
	var folk = main.folk
	var field = lv.weed
	check(farm != null and field == farm.weed and farm.route_decks.size() == 3, "three winding spans lead to the real higher field")
	check(folk.farm_alf != folk.by_name["Alf"] and folk.farm_alf.home.y > 100 and folk.by_name["Alf"].home.y < 10, "local farm Alf leaves market Alf in town")
	check(folk.farm_cats.size() == 2, "two farm cats, separate from the honey thieves")
	var cat = folk.farm_cats[0]
	var old_honey: int = root.get_node("/root/Game").honey
	var count: int = field.count
	var c: Vector2 = field.plot.get_center()
	put(s, Vector3(c.x, lv.high.ground_y(c.x, c.y) + 0.65, c.y))
	cat.extra["farm_delay"] = 0.0
	for i in 60 * 45:
		await physics_frame
		if cat.extra.get("farm_takes", 0) > 0:
			break
	check(cat.extra.get("farm_takes", 0) > 0 and field.trampled() > 0
		and root.get_node("/root/Game").honey == old_honey and field.count == count,
		"the cat grabs a sprig and scuffs the field without taking honey or removing plants")
	folk.farm_alf.global_position = cat.global_position + Vector3(1.0, 0.0, 0.0)
	var before: int = folk.farm_alf.extra.get("farm_chases", 0)
	folk.farm_alf.extra["farm_shoo"] = -1.0
	await frames(6)
	check(folk.farm_alf.extra.get("farm_chases", 0) == before + 1, "farm Alf spots and chases the thief")
	for i in 60 * 10:
		await physics_frame
		if cat.extra.get("farm_jumps", 0) > 0:
			break
	check(cat.extra.get("farm_jumps", 0) > 0, "the thief escapes over the fog bank")
	for other in folk.farm_cats:
		other.set_process(false)
		other.set_physics_process(false)
	field.whistle_up(field.centre, false)
	await frames(60 * 5)
	check(field.count == count and field.trampled() == 0, "temporary cat damage grows back")


func test_jui_jui_the_herder_and_the_cats() -> void:
	var g = lv.jui
	check(g != null and g.bushes.size() >= 6, "jui jui bushes about the land")
	# the wind brings the berries: a plain one's a snack, a bad one's a power
	var pu = main.powerups[0]
	main.folk.seek_t = INF                                                # (nobody in town snatches this one first)
	pu.visible = false
	pu.blow_in(Vector3(-7, 0, 1))
	check(pu.falling >= 0.0 and not pu.monitoring, "a jui jui comes down on the wind")
	await frames(60 * 3 + 10)
	check(pu.falling < 0.0 and pu.visible and absf(pu.global_position.y) < 0.6, "and lands in the snow (y %.2f)" % pu.global_position.y)
	pu.drop_here(Vector3(-7, 0, 1), "")
	park(l)
	put(s, Vector3(-7, 0.3, 1)); await frames(15)
	check(not pu.visible and s.power == "" and pu.eaten_plain == 1, "a plain one's just a berry")
	pu.drop_here(Vector3(-7, 0, 3), "giant")
	put(s, Vector3(-7, 0.3, 3)); await frames(15)
	check(s.power == "giant", "a bad jui jui gives a power")
	s.power = ""
	await frames(5)
	# the herder: wander in among the bushes and he's after you with his stick
	var h = main.folk.by_name["Ja-Wu"]
	var b: Vector3 = g.bushes[1]
	var knocked := [false]
	s.rig.ragdoll_started.connect(func(): knocked[0] = true)
	h.global_position = b + Vector3(-30.0, 2.0, 0)                        # (far off: he pops out of the bush)
	put(s, b + Vector3(1.6, 0.6, 1.6))
	for i in 60 * 10:
		await physics_frame
		if knocked[0]:
			break
	check(h.whacks > 0, "the herder comes at Stiffles with his stick")
	check(knocked[0], "WHACK: over Stiffles goes")
	park(s)
	# the cats: one nips into a bush for a berry, the other chases it
	var cats: Array = main.folk.all.filter(func(n): return n.role == "cat")
	var c0 = cats[0]; var c1 = cats[1]
	h.global_position = Vector3(40, 5, 40)                                # (the herder's busy elsewhere)
	h.extra.erase("foe")
	var near: Array = g.nearest(c0.global_position)
	c0.global_position = near[0] + Vector3(2.0, 0.3, 0)
	c1.global_position = near[0] + Vector3(7.0, 0.3, 0)
	c0.berry_run()
	var chased := false
	for i in 60 * 12:
		await physics_frame
		if c1.extra.has("chase") or c0.extra.has("chase"):
			chased = true
		if chased and (c0.swaps + c1.swaps) > 0:
			break
	check(c0.extra.has("berry") or c1.extra.has("berry") or c0.swaps + c1.swaps > 0, "a cat makes off with a jui jui")
	check(chased, "and the other one chases it")


func test_mischief_now_and_then() -> void:
	var f = main.folk
	var carl = f.by_name["Carl"]
	put(s, carl.global_position + Vector3(4, 0.3, 0)); await frames(5)
	f.mischief_t = 0.0
	await frames(3)
	check(f.mischiefs == 1, "someone near Stiffles gets up to mischief")
	var naughty := 0
	for n in f.all:
		if n.mischief():
			naughty += 1
	check(naughty >= 1 and naughty <= 3, "just one of them (or the rat kids together): %d" % naughty)
	check(f.mischief_t > 25.0, "and not again for a good while")


func test_shops_sell_power_ups_for_gold() -> void:
	var f = main.folk
	var fern = f.by_name["Honey Fern"]
	var g = root.get_node("/root/Game")
	g.add_gold(-g.gold)
	park(l)
	put(s, fern.global_position + Vector3(2.2, 0.3, 0)); await frames(20)
	s.forced = {"interact": true}
	await frames(45)
	check(f.sales == 0 and s.power == "", "no gold, no honey")
	g.add_gold(5)
	put(s, fern.global_position + Vector3(2.2, 0.3, 0)); await frames(30)
	s.forced = {"interact": true}                         # (B: buy; not X, which head-butts)
	await frames(10)
	check(f.sales == 1, "Stiffles buys honey at the stall")
	check(s.power == "honey", "and gets the honey power")
	check(g.gold == 3, "for two gold (%d left)" % g.gold)
	var shops := []
	for c in f.get_children():
		for l in c.find_children("*", "Label3D", true, false) + ([c] if c is Label3D else []):
			shops.append(l.text)
	var all_signs := " ".join(shops)
	for w in ["GLOVES", "MILK BAR", "MUSIC", "EGGS", "INSULTS", "CHESTNUTS", "LUCKY CHARMS", "FLYING LESSONS"]:
		check(all_signs.contains(w), "a %s shop" % w)
	var medusa = f.by_name["Medusa"]
	var sign := false
	for c in f.get_children():
		if c is Label3D and c.text.contains("WEATHER"):
			sign = true
	check(sign, "and Medusa's shrine has a sign you can find")


func test_everyone_works_their_own_shop() -> void:
	var f = main.folk
	var g = root.get_node("/root/Game")
	park(l)
	f.mischief_t = INF
	# Carl at the milk bar: he walks there and serves
	var carl = f.by_name["Carl"]
	carl.routine_i = 0; carl.extra["at_stop"] = false
	carl.global_position = Vector3(5.0, 0.3, 34.0)
	for i in 60 * 6:
		await physics_frame
		if carl.extra.get("at_stop", false):
			break
	check(carl.extra.get("at_stop", false) and carl.routine[carl.routine_i][1] == "sell", "Carl's at work behind his milk bar")
	g.add_gold(10)
	put(s, carl.global_position + Vector3(-2.4, 0.3, 0)); await frames(20)
	var sales0: int = f.sales
	s.forced = {"interact": true}; await frames(45)
	check(f.sales == sales0 + 1, "Stiffles buys a warm milk")
	# Ralph's insult booth: the VIP treatment
	var ralph = f.by_name["Ralph"]
	var flips0: int = ralph.extra.get("flips", 0)
	f.sell_as(ralph, "insult", s)
	check(ralph.extra.get("flips", 0) == flips0 + 1, "a gold for a personal insult from Ralph")
	# Walter's flying lesson: he demonstrates
	var walter = f.by_name["Walter"]
	f.sell_as(walter, "flying", s)
	var flapped := false
	for i in 60 * 4:
		await physics_frame
		if walter.extra.get("fly", "") != "":
			flapped = true
			break
	check(flapped, "Walter gives a flying lesson (and we know how that goes)")
	# Alf: a song for a gold
	var alf = f.by_name["Alf"]
	f.sell_as(alf, "song", s)
	check(alf.state == "play", "Alf plays you a song")


func test_ralph_flips_you_off_and_laughs() -> void:
	var f = main.folk
	var ralph = f.by_name["Ralph"]
	put(l, Vector3(-12, 0.6, -4))
	put(s, ralph.global_position + Vector3(4, 0.3, 0)); await frames(5)
	ralph.extra["next_run"] = 0.0
	ralph.extra["mischief_until"] = ralph.clock + 30.0
	var sfx = root.get_node("/root/Sfx")
	for i in 60 * 8:
		await physics_frame
		if f.flips > 0:
			break
	check(f.flips > 0, "Ralph runs up and flips Stiffles off")
	check(ralph.global_position.distance_to(s.global_position) < 3.0, "up close (%.1f m)" % ralph.global_position.distance_to(s.global_position))
	check(ralph.speech.speaking(), "chuckling about it")


func test_groups_walk_their_paths_and_the_kids_play_tag() -> void:
	var f = main.folk
	var chicks: Array = f.all.filter(func(n): return n.role == "chick")
	check(chicks.size() == 10, "Cheeks has ten chicks (%d)" % chicks.size())
	var walter = f.by_name["Walter"]
	var p1 = f.by_name["Penguin 1"]
	var w0: Vector3 = walter.global_position
	put(l, Vector3(-12, 0.6, -4))
	var kid = f.by_name["Bean"]
	var off: Vector3 = kid.global_position - lv.town_ext.snowman.global_position; off.y = 0   # (not with the snowman in the way)
	put(s, kid.global_position + off.normalized() * 3.0 + Vector3(0, 0.3, 0))
	kid.extra["next_play"] = 0.0
	kid.extra["mischief_until"] = kid.clock + 30.0
	var walked := 0.0
	var last: Vector3 = walter.global_position
	for i in 8:
		await frames(60)
		walked += walter.global_position.distance_to(last)
		last = walter.global_position
	var cheeks = f.by_name["Cheeks"]
	var far := 0.0
	for c in chicks:
		far = maxf(far, c.global_position.distance_to(cheeks.global_position))
	check(cheeks.victim != null or far < 2.6, "the chicks stay right by Cheeks (%.1f m)" % far)
	check(walked > 3.0, "Walter leads them round the terrace (%.1f m)" % walked)
	check(p1.global_position.distance_to(walter.global_position) < 2.5, "with the penguins in a line behind (%.1f m)" % p1.global_position.distance_to(walter.global_position))
	check(f.tagged > 0, "a rat kid runs up and tags Stiffles")
	check(f.by_name["Gus"].path_i != 0, "the rats stroll the lanes")
	check(lv.flock.birds[0].node.has_meta("penguin"), "the flock overhead is little flying penguins")


func test_you_can_see_the_wind() -> void:
	var w = root.get_node("/root/Wind")
	var fx = main.players[0].cam.wind_fx
	check(fx != null, "each view has wind you can see")
	put(s, Vector3(0, 0.1, 4)); await frames(10)
	w.process_mode = Node.PROCESS_MODE_DISABLED                    # a big gust, held
	w.gust = 1.0
	w.current = Vector3(8, 0, 3)
	await frames(60 * 4)
	var d: Vector3 = fx.spindrift.direction
	check(Vector2(d.x, d.z).normalized().dot(Vector2(8, 3).normalized()) > 0.95, "the powder streams downwind")
	check(fx.spindrift.initial_velocity_max > 8.0, "fast in a gust (%.1f m/s)" % fx.spindrift.initial_velocity_max)
	check((fx.billows.mesh.material as StandardMaterial3D).albedo_color.a > 0.3, "the gusts roll billows of snow across")
	check(fx.rolled > 0 or fx.clumps.size() > 0, "clumps of snow go tumbling")
	var al: Vector3 = fx.air_lines.direction
	check(Vector2(al.x, al.z).normalized().dot(Vector2(8, 3).normalized()) > 0.95 and fx.lines > 0.9,
		"a rush of anime wind lines slices past in the gust")
	var big := 0.0
	for c in fx.clumps:
		big = maxf(big, c.r)
	var smoking := false
	for h in lv.houses:
		for c in h.get_children():
			if c is CPUParticles3D and c.get("smoking"):
				smoking = true
	check(smoking, "snow smokes off the roof ridges")
	w.gust = 0.0
	w.current = Vector3(1, 0, 0)
	await frames(30)
	check((fx.billows.mesh.material as StandardMaterial3D).albedo_color.a < 0.05, "and it all calms down when the gust passes")
	w.process_mode = Node.PROCESS_MODE_INHERIT


# ------------------------------------------------------------------ power-ups
func test_a_power_up_gives_the_anime_cut_in() -> void:
	check(main.powerups.size() >= 5, "power-ups lie about (%d)" % main.powerups.size())
	var pu = main.powerups[0]
	pu.drop_here(Vector3(-7, 0, 1), "gloves")                          # a bad jui jui, lying in the snow
	put(s, pu.global_position + Vector3(0, 0.3, 0))
	await frames(20)
	check(s.power == "gloves" and not pu.visible, "Stiffles grabs it")
	check(main.cut_ins > 0, "with the anime cut-in")
	await frames(60 * 15)
	check(s.power == "", "it wears off")


func test_boxing_gloves_send_them_flying() -> void:
	var Pw = load("res://scripts/powers.gd")
	put(s, Vector3(0, 0.1, 4), NORTH); put(l, Vector3(0, 0.1, 3.0)); await frames(20)
	Pw.grant(s, "gloves", main)
	var knocked := [false]
	l.rig.ragdoll_started.connect(func(): knocked[0] = true)
	s.forced = {"action": true}
	await frames(30)
	check(knocked[0], "POW: Larry goes flying")
	check(s.butt <= 0.0, "a punch, not a head-butt")


func test_a_honey_rush_makes_the_controls_drift() -> void:
	var Pw = load("res://scripts/powers.gd")
	park(l)
	put(s, Vector3(0, 0.1, 6), NORTH); await frames(10)
	var base: float = s.speed
	Pw.grant(s, "honey", main)
	check(s.speed > base, "faster on honey")
	var start: Vector3 = s.global_position
	await walk(s, Vector3(1, 0, 0), 90)
	var went: Vector3 = s.global_position - start
	check(absf(went.z) > 0.6, "the stick drifts: it wanders off line (%.1f m)" % went.z)
	await frames(60 * 12)
	check(s.power == "" and absf(s.speed - base) < 0.01, "and comes down after")


func test_giant_mode_grows_and_stomps() -> void:
	var Pw = load("res://scripts/powers.gd")
	park(l)
	put(s, Vector3(0, 0.1, 6), NORTH); await frames(10)
	Pw.grant(s, "giant", main)
	await frames(60)
	check(s.model_root.scale.y > 1.5, "HUGE (%.2f)" % s.model_root.scale.y)
	var sfx = root.get_node("/root/Sfx")
	sfx.played.clear()
	var felt0: int = main.felt
	await walk(s, Vector3(1, 0, 0), 60)
	check("thud" in sfx.played, "every step thuds")
	check(main.felt > felt0, "and you feel it")


func test_townsfolk_grab_power_ups_and_start_fights() -> void:
	var f = main.folk
	var rusty = f.by_name["Rusty"]
	var cut_ins0: int = main.cut_ins
	var pu = main.powerups[1]
	pu.drop_here(rusty.global_position + Vector3(-2.0, 0, 0), "gloves")   # (the open side, not behind his crates)
	f.seek_t = INF                                        # (Rusty's the one who goes for it, nobody else)
	rusty.extra["seek"] = pu; rusty.extra["seek_until"] = rusty.clock + 8.0
	for i in 60 * 10:
		await physics_frame
		if i == 60 * 2 and pu.visible:
			rusty.extra["seek"] = pu; rusty.extra["seek_until"] = rusty.clock + 8.0     # (still there: Rusty's on it)
		if rusty.power != "" or not pu.visible:
			break
	var who = rusty if rusty.power != "" else null
	for n in f.all:
		if n.power == "gloves":
			who = n
	check(who != null, "someone in town spots the power-up and grabs it")
	if who == null:
		return
	check(main.cut_ins == cut_ins0, "with no cut-in: it doesn't interrupt anyone")
	var victim = f.by_name["Belton"] if who.char_name != "Belton" else f.by_name["Walter"]
	victim.global_position = who.global_position + Vector3(1.5, 0.3, 0)
	who.extra["foe"] = victim; who.extra["foe_until"] = who.clock + 10.0
	var flung = null
	for i in 60 * 6:
		await physics_frame
		for n in f.all:
			if n != who and n.state == "flung":
				flung = n
		if flung:
			break
	check(flung != null, "%s starts a fight: somebody goes flying" % who.char_name)
	await frames(60 * 3)                                     # (down on his back a moment, then up)
	if flung and flung.char_name == "Belton":
		check(flung.extra.has("grudge"), "and Belton gets up and fights back")


# ------------------------------------------------------------------ the pause menu
func test_each_player_pauses_in_their_own_screen_with_their_own_camera() -> void:
	await _fresh(false)
	for i in 3:
		main.join(main.free_slot(), 200 + i)
	await frames(40)
	var p3 = main.player(3)
	main.pause.open(3)
	await process_frame
	var rb: Control = main.pause.root_box
	var shown := Rect2(rb.position, rb.size * rb.scale)
	check(shown.position.distance_to(p3.view.position) < 2.0 and absf(shown.size.x - p3.view.size.x) < 2.0, "player 3's menu sits in player 3's screen (%s vs %s)" % [shown, Rect2(p3.view.position, p3.view.size)])
	var before: int = main.player(1).cam.view
	var camera_name := Label.new()
	main.pause._camera_pick(float((before + 2) % 5), camera_name)
	camera_name.free()
	check(p3.cam.view == (before + 2) % 5 and main.player(1).cam.view == before, "picking a camera changes only theirs")
	main.pause.close()
	main.pause.open(2)                                                # two at once: each in their own screen
	main.open_menu(3)
	await frames(2)
	var m3 = main.menus.get(3)
	check(m3 != null and m3.is_open() and main.pause.is_open(), "player 2 and player 3 each have their own menu open")
	var r3 := Rect2(m3.root_box.position, m3.root_box.size * m3.root_box.scale)
	check(r3.position.distance_to(main.player(3).view.position) < 2.0, "player 3's in player 3's screen")
	var p2 = main.player(2)
	check(p2.pet.menu_input_blocked and p3.pet.menu_input_blocked and not main.player(1).pet.menu_input_blocked, "only the two menu owners stop steering")
	main.pause.close()
	check(not root.get_tree().paused and not p2.pet.menu_input_blocked and not p2.cam.menu_input_blocked, "player 2 resumes while the split world keeps running")
	check(p3.pet.menu_input_blocked and p3.cam.menu_input_blocked, "player 3 still has their own menu open")
	m3.close()
	check(not root.get_tree().paused and not p3.pet.menu_input_blocked and not p3.cam.menu_input_blocked, "closing the last menu restores player 3's controls")
	_reset_cameras()
	var sp = main.player(1).pet.speech
	sp.say("hello there")
	await frames(2)
	var r_near: float = sp.reach
	check(r_near >= 1.0 and r_near <= 3.2, "speech bubbles size up for small screens, within reason (%.2f)" % r_near)


func _reset_cameras() -> void:
	var SG = load("res://scripts/save_game.gd")
	for k in 5:
		SG.set_setting("camera_p%d" % (k + 1), -1)


func test_start_pauses_the_game() -> void:
	put(s, Vector3(0, 0.1, 4)); await frames(10)
	main.pause.open()
	check(root.get_tree().paused and main.pause.is_open(), "the pause menu is up and the world stops")
	var p0: Vector3 = s.global_position
	s.forced = {"move": Vector3(1, 0, 0)}
	await process_frame; await process_frame; await process_frame
	check(s.global_position.distance_to(p0) < 0.01, "nobody moves while paused")
	check(main.pause.page == "main", "on the main page")
	for pg in ["main", "settings", "net"]:                              # every option on every page fits on the screen
		main.pause._show(pg)
		await process_frame; await process_frame
		var list: Control = main.pause.pages[pg].find_child("List", true, false)
		var r: Rect2 = list.get_global_rect()
		var h: float = list.get_viewport_rect().size.y
		check(r.end.y <= h + 2.0 and r.position.y >= -2.0, "the %s page fits on the screen (%.0f-%.0f of %.0f)" % [pg, r.position.y, r.end.y, h])
	main.pause._show("main")
	main.pause.close()
	s.forced = {}
	check(not root.get_tree().paused, "and Resume carries on")


func test_every_wanted_poster_puts_up() -> void:
	var WP = load("res://scripts/wanted_poster.gd")
	main.pause.open()
	main.pause._show("posters")
	await process_frame
	check(main.pause.poster != null and main.pause.poster.labels.name.text == "STIFFLES", "the first poster: Stiffles")
	for i in WP.CAST.size():
		main.pause._poster(i, 1)
		await process_frame
		var pz = main.pause.poster
		check(pz.turntable.get_child_count() > 0, "%s is in their picture" % WP.CAST[i][0])
		check(pz.labels.crime.text.begins_with("for: "), "with what they're wanted for")
	main.pause._poster(WP.CAST.size(), 1)
	check(main.pause.poster.labels.name.text == "STIFFLES", "and round again to the start")
	var names := []
	for e in WP.CAST:
		names.append(e[0])
	for who in ["Carl", "Belton", "Alf", "Casey", "Cheeks", "Gomez", "Walter", "Granny Ram", "Asshole Ralph", "The Bear", "Queen Bee"]:
		check(who in names, "%s has a poster" % who)
	main.pause.close()


func test_saving_and_picking_up_where_you_left_off() -> void:
	var SG = load("res://scripts/save_game.gd")
	var g = game()
	var pots = root.get_tree().get_nodes_in_group("honey")
	var gone: Vector3 = pots[0].global_position
	pots[0]._on_body(s)                                   # Stiffles grabs one
	await frames(2)
	check(g.honey == 1, "one honey")
	check(SG.save(main), "saved")
	main.queue_free()                                      # start the game again
	await process_frame
	g.reset()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.start(true)
	check(main.loaded, "it picks up the save")
	check(g.honey == 1, "the honey's still counted")
	var still := false
	for h in root.get_tree().get_nodes_in_group("honey"):
		if h.global_position.distance_to(gone) < 0.5 and not h.is_queued_for_deletion():
			still = true
	check(not still, "and the pot you found isn't back")
	SG.wipe()
	lv = main.level; s = main.stiffles; l = main.larry
	await frames(10)


func test_settings_change_the_sound() -> void:
	var SG = load("res://scripts/save_game.gd")
	SG.set_setting("effects", 0.5)
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	check(absf(db - linear_to_db(0.5)) < 0.1, "sound effects at half (%.1f dB)" % db)
	SG.set_setting("rumble", false)
	var felt0: int = main.felt
	main.feel(s.global_position, 1.0)
	check(main.felt > felt0, "(rumble off still lets the game know; it just doesn't buzz the pad)")
	SG.set_setting("effects", 1.0)
	SG.set_setting("rumble", true)


func test_the_townsfolk_are_rigged_and_walk_properly() -> void:
	var f = main.folk
	for who in ["Carl", "Belton", "Alf", "Casey", "Cheeks", "Gomez", "Walter", "Granny Ram", "Rusty", "Pip", "Ralph", "The Bear"]:
		var n = f.by_name[who]
		check(n.anim != null and n.anim.has_animation("walk") and n.anim.has_animation("idle") and n.anim.has_animation("act"),
			"%s has a rig with idle / walk / act" % who)
	var gus = f.by_name["Gus"]                                   # strolling the lanes
	await frames(60 * 3)
	var moving: bool = Vector2(gus.velocity.x, gus.velocity.z).length() > 0.2
	check(gus.cur_anim == ("walk" if moving else "idle") or gus.cur_anim == "act", "Gus walks when he moves (%s)" % gus.cur_anim)
	var b = f.by_name["Belton"]
	b.play_act()
	check(b.cur_anim == "act" and b.anim.current_animation == "act", "Belton throws a proper punch")
	await frames(60)
	check(b.cur_anim != "act", "and goes back to what he was doing")


func test_casey_sits_or_staggers_never_straight() -> void:
	var c = main.folk.by_name["Casey"]
	check(c.state == "sit" or c.extra.get("drunk", "sit") == "sit", "Casey starts off sat on his backside")
	c.extra["drunk_until"] = 0.0                              # up you get
	await frames(10)
	var dirs: Array = []
	for i in 6:
		await frames(30)
		var v := Vector2(c.velocity.x, c.velocity.z)
		if v.length() > 0.1:
			dirs.append(v.normalized())
	var turned := 0.0
	for i in range(1, dirs.size()):
		turned = maxf(turned, absf(dirs[i].angle_to(dirs[i - 1])))
	check(c.extra.get("drunk") == "stagger" and dirs.size() >= 3, "he staggers about")
	check(turned > 0.3, "weaving all over the place (%.2f rad)" % turned)
	c.extra["drunk"] = "sit"; c.extra["drunk_until"] = c.clock + 20.0
	await frames(30)
	check(c.cur_anim == "sit", "and flops down to sit (%s)" % c.cur_anim)


func test_casey_flips_his_bottle_and_drinks() -> void:
	var c = main.folk.by_name["Casey"]
	var b = c.extra["booze"]
	await frames(20)
	check(b.visible and b.bottle.global_position.distance_to(c.global_position) < 3.0, "the bottle drags along behind him on its rope")
	b.next_trick = 0.0
	var high := -INF
	for i in 60 * 4:
		await physics_frame
		high = maxf(high, b.bottle.global_position.y - c.global_position.y)
		if b.drinks > 0 and b.trick == "":
			break
	check(high > 1.5, "it flips up in the air (%.1f m)" % high)
	check(b.drinks > 0, "he catches it in his mouth and drinks")


func test_round_the_mountain_the_snow_clears_to_sunshine() -> void:
	var w = main.weather
	w.set_kind("snow"); await frames(60 * 4)
	check(w.sunny < 0.05, "in town it's the snowy side (%.2f)" % w.sunny)
	var snowy_fog: float = main.env.fog_density
	for pp in [s, l]:
		put(pp, Vector3(76.0, 17.8, 30.0))                         # the top terrace, round to the east
	w.sunny = 0.97; await frames(60 * 2)
	check(w.sunny > 0.9, "round on the terraces it's the sunny side (%.2f)" % w.sunny)
	check(main.env.fog_density < snowy_fog * 0.7, "the air clears (fog %.4f, was %.4f)" % [main.env.fog_density, snowy_fog])
	check(w.now()[2] < 0.2, "and hardly any snow falls")
	check(w.sunniness(Vector3(-110.0, -15.0, -60.0)) > 0.5, "Jade Valley, down low, is mild too")
	check(w.sunniness(Vector3(2.0, 40.0, -172.0)) == 0.0, "the summit stays wild")
	w.set_kind("blizzard"); await frames(60 * 4)
	check(w.now()[2] == w.SET["blizzard"][2], "but a blizzard Medusa sold you blows full strength, even here")
	w.set_kind("snow")


func test_the_jadeite_mine_and_its_stinky_bees() -> void:
	var mine = lv.mine
	check(mine != null and mine.crystals > 80, "a jadeite mine full of glowing jade (%d crystals)" % (mine.crystals if mine else 0))
	check(mine.bees.size() >= 6, "Stinky Mine Bees at work (%d)" % mine.bees.size())
	park(l)
	put(s, mine.MOUTH + Vector3(4.0, 0.8, 0)); await frames(10)
	s.forced = {"move": Vector3(-1, 0, 0)}
	var incline = mine.line_hub.shuttles[5]
	for i in 120:
		await physics_frame
		if s.global_position.x < -177.:
			break
	s.forced = {}
	check(s.global_position.x < -177. and not s.has_meta("passing") and s.global_position.y>159.,
			"walk to the mine cart without forced boarding")
	check(incline._len>800. and incline._path[-1].distance_to(mine.entry)<14.,
			"the incline track reaches the Exchange shaft")
	var bee = mine.bees[0]
	put(l, bee.global_position + Vector3(1.0, -1.0, 0)); await frames(10)
	var w0: int = l.whiffs
	bee.fart()
	await frames(5)
	check(bee.farts >= 1 and l.whiffs > w0, "a bee lets rip and Larry gets a whiff")
	park(l)
	var g = lv.gloom
	var line_three = mine.line_hub.shuttles[2]
	check(line_three._path[-1].distance_to(g.arrive)<10.0 and line_three._len>800.,
			"Line 3 continues from the Exchange out to Mount Gloom")
	check(g.ferry != null and g.eye != null, "with the Eye of Honey, and a dolphin to the Bear")
	check(g.ferry.departure_beat(2) == "gloom_ride" and g.ferry.departure_cutscene(2) > 0.0, "whose take-off is a cut scene, the narrator at full drama")
	var N = load("res://scripts/narrator.gd")
	for k in ["honey_bog", "lantern_pass", "monastery", "goat_shrine", "rockfall", "mine", "gloom", "gloom_ride"]:
		check(N.LINES.has(k) and ResourceLoader.exists("res://assets/narrator/%s.ogg" % k), "the narrator has a line, in his own voice, for %s" % k)
	main.cutscene(0.5)
	await frames(10)
	check(main.in_cutscene, "black bars slide in for a cut scene")
	await frames(50)
	check(not main.in_cutscene, "and away again")
	var pool: Array = g.lava_pools[0]
	var before: int = g.scorched
	put(s, pool[0] + Vector3(0, 0.6, 0)); await frames(20)
	check(g.scorched > before and s.velocity.y > -5.0, "step in the lava: HOT HOT HOT")


func test_the_rockfall_and_stiffles_secret_shrine() -> void:
	var t: Array = lv.high.TRAIL
	var rf := lv.find_child("Rockfall", false, false) as StaticBody3D
	check(rf != null, "a rockfall across the trail past the monastery")
	var gs = lv.goat_shrine
	check(gs != null and gs.offerings.size() == 3, "Stiffles' secret shrine, with honey offerings")
	check(absf(lv.terrain.ground_y(gs.TOP.x, gs.TOP.z) - gs.TOP.y) < 0.6, "on top of its rock pillar (%.1f)" % lv.terrain.ground_y(gs.TOP.x, gs.TOP.z))
	var y0: float = gs.lift.position.y
	await frames(60 * 8)
	check(gs.lift.position.y > y0 + 3.0, "the lift goes up on its own (%.1f -> %.1f)" % [y0, gs.lift.position.y])
	var goats: Array = main.folk.all.filter(func(n): return n.role == "goat")
	check(goats.size() >= 12, "goats everywhere (%d)" % goats.size())
	var faithful: Array = goats.filter(func(n): return n.global_position.distance_to(gs.statue.global_position) < 6.0)
	check(faithful.size() >= 5, "kneeling round the statue (%d)" % faithful.size())


func test_odd_jobs_for_gold() -> void:
	var q = main.quests
	var g = game()
	var bo = main.folk.by_name["Innkeeper Bo"]
	var abbot = main.folk.by_name["Abbot Gyal"]
	park(l)
	bo.set_played(true); abbot.set_played(true)                          # (stand still for the test)
	var g0: int = g.gold
	put(s, bo.global_position + Vector3(1.4, 0.3, 0)); await frames(10)
	s.forced = {"interact": true}; await frames(4); s.forced = {}; await frames(4)
	check(q.state["delivery"] == "on" and s.model_root.has_node("QuestCrate"), "Bo gives Stiffles a crate of honey to carry")
	put(s, abbot.global_position + Vector3(1.4, 0.3, 0)); await frames(10)
	s.forced = {"interact": true}; await frames(4); s.forced = {}; await frames(4)
	check(q.state["delivery"] == "done" and g.gold == g0 + 6, "carried up to the Abbot: paid (%d gold)" % g.gold)
	var wen = main.folk.by_name["Old Wen"]
	wen.set_played(true)
	put(s, wen.global_position + Vector3(1.4, 0.3, 0)); await frames(10)
	s.forced = {"interact": true}; await frames(4); s.forced = {}; await frames(4)
	check(q.state["hat"] == "on" and q.props["hat"].visible, "Old Wen's lost his hat at the Spires")
	put(s, q.props["hat"].global_position + Vector3(0, 0.5, 0)); await frames(10)
	check(q.hat_recovered and not q.props["hat"].visible, "found it")
	put(s, wen.global_position + Vector3(1.4, 0.3, 0)); await frames(10)
	s.forced = {"interact": true}; await frames(4); s.forced = {}; await frames(4)
	check(q.state["hat"] == "done" and g.gold == g0 + 10, "and back to Wen: paid again (%d gold)" % g.gold)


func test_lantern_pass_and_the_monastery() -> void:
	var tw = lv.high.towns
	check(tw != null and tw.houses.size() >= 10, "towns up the climb (%d buildings)" % (tw.houses.size() if tw else 0))
	check(tw.sky.lanterns.size() >= 60 and tw.rising.lanterns.size() >= 20, "Lantern Pass: lanterns floating everywhere")
	for rig in [tw.sky,tw.rising]:
		var copies := 0
		var batches := rig.find_children("*","MultiMeshInstance3D",true,false) as Array
		for batch in batches:
			copies += batch.multimesh.instance_count
		check(copies == rig.lanterns.size()*2 and batches.size() <= 5,"a paper shell and wick per lantern in at most five batches")
	check(tw.stalls.size() >= 2, "market stalls on its street (%d)" % tw.stalls.size())
	for h in tw.houses:
		var p: Vector3 = h.global_position
		var ground: float = lv.high.land_face_y(p.x,p.z)
		# The inn sits on the road. The other homes stand on hewn stone
		# shelves. Test the base of the foundation as well as its top.
		if not h.has_node("ShelfHouse"):
			check(absf(ground-p.y) < 1., "the inn is seated on the terrain (%s)" % p)
			continue
		var base := h.get_node_or_null("HewnRockShelf") as MeshInstance3D
		var cs := h.get_node_or_null("CliffFoundation/FootingVolume") as CollisionShape3D
		check(base != null and cs != null and not cs.disabled, "stone and collision support the house (%s)" % p)
		if base == null or cs == null:
			continue
		var stone: AABB = base.global_transform * base.get_aabb()
		var box := cs.shape as BoxShape3D
		check(stone.position.y <= ground and absf(stone.end.y-p.y) < .02, "the rock reaches terrain and floor (%s)" % p)
		check(cs.global_position.y-box.size.y*.5 <= ground and absf(cs.global_position.y+box.size.y*.5-p.y) < .02,
			"the solid footing spans the full rise (%s)" % p)
	check(tw.wheels.size() >= 4, "prayer wheels at the monastery (%d)" % tw.wheels.size())
	check(tw.telescope != null, "a lookout on the Spires, its telescope on the Bear's Peak")
	var pass_folk: Array = main.folk.all.filter(func(n): return n.role == "pass")
	var monks: Array = main.folk.all.filter(func(n): return n.role == "monk")
	check(pass_folk.size() >= 5 and monks.size() >= 4, "folk live up there (%d, %d monks)" % [pass_folk.size(), monks.size()])
	park(l)
	put(s, tw.bell.global_position + Vector3(2.2, 0.6, 0)); await frames(20)
	var before: int = tw.bell_rings
	s.forced = {"interact": true}; await frames(6); s.forced = {}; await frames(6)
	check(tw.bell_rings == before + 1, "B by the bell: BONG")
	var w: Node3D = tw.wheels[0]
	put(s, w.global_position + Vector3(2.5, 0.6, 0)); await frames(10)
	s.forced = {"move": Vector3(-1, 0, 0)}; await frames(40); s.forced = {}
	check(w.get_meta("spin") > 0.1 or (w.get_node("Drum") as Node3D).rotation.y != 0.0, "walk past a prayer wheel and it spins")


func test_the_paths_are_worn_into_the_land() -> void:
	var P = load("res://scripts/paths.gd")
	var v = lv.valley
	var tp: Vector3 = v.TRAIL[3]
	check(P.weight(tp.x, tp.y) > 0.9, "the pass down to Jade Valley is a worn path")
	var hp: Vector3 = lv.high.TRAIL[5]
	check(P.weight(hp.x, hp.y) > 0.9, "so is the trail up the mountain")
	var mp: Vector3 = lv.hollow.PATH[1]
	check(P.weight(mp.x, mp.z) > 0.2 and P.weight(mp.x, mp.z) < 0.6, "Medusa's is only faintly trodden")
	check(P.weight(0.0, 40.0) == 0.0, "and open ground isn't")
	check(lv.high.cairns.size() >= 10, "cairns mark the bends of the long climb (%d)" % lv.high.cairns.size())


func test_medusa_lives_in_her_own_hidden_hollow() -> void:
	var h = lv.hollow
	var t = lv.terrain
	var m = main.folk.by_name["Medusa"]
	check(h != null and m.home.distance_to(h.home) < 0.5, "Medusa lives in her own hollow")
	var c: Vector3 = h.CENTER
	check(absf(t.ground_y(c.x, c.z) - c.y) < 0.6, "a flat nook in the mountainside (%.1f)" % t.ground_y(c.x, c.z))
	var off := INF
	for p in lv.valley.TRAIL:
		off = minf(off, Vector2(p.x, p.y).distance_to(Vector2(c.x, c.z)))
	check(off > 14.0, "off the trail: you'd only find it wandering (%.1f m)" % off)
	check(h.statues.size() >= 3, "folk who looked her in the eye")
	var worst := 0.0                                                      # a walkable path up to it
	var pts: Array = h.PATH + [Vector3(c.x, c.y, c.z + h.R * 0.6)]
	for i in 40:
		var k := i / 39.0
		var seg := mini(int(k * (pts.size() - 1)), pts.size() - 2)
		var f: float = k * (pts.size() - 1) - seg
		var p := Vector2(pts[seg].x, pts[seg].z).lerp(Vector2(pts[seg + 1].x, pts[seg + 1].z), f)
		worst = maxf(worst, absf(t.ground_y(p.x, p.y + 0.5) - t.ground_y(p.x, p.y - 0.5)) + absf(t.ground_y(p.x + 0.5, p.y) - t.ground_y(p.x - 0.5, p.y)))
	check(worst < 1.2, "the path up is a slope, not a climb (worst %.2f per metre)" % worst)


func test_gold_nuggets_and_medusa_sells_the_weather() -> void:
	var g = game()
	var nug = root.get_tree().get_nodes_in_group("gold")[0]
	put(s, nug.global_position + Vector3(0, 0.3, 0)); await frames(15)
	check(g.gold == 1 and not nug.visible, "Stiffles picks up a gold nugget")
	var m = main.folk.by_name["Medusa"]
	park(l)
	put(s, m.global_position + Vector3(-1.6, 0.3, 0)); await frames(20)
	s.forced = {"interact": true}; await frames(45)
	check(main.weather.kind == "snow", "one gold isn't enough")
	g.add_gold(5)
	put(s, m.global_position + Vector3(-1.6, 0.3, 0)); await frames(20)
	s.forced = {"interact": true}; await frames(10)                       # (B pays; X would head-butt her)
	check(main.weather.kind == "clear" and g.gold == 3, "three gold: Medusa changes the weather (%s, %d gold left)" % [main.weather.kind, g.gold])
	check(m.cur_anim == "act", "with a spell")
	main.weather.set_kind("blizzard")
	await frames(60 * 4)
	var w = root.get_node("/root/Wind")
	check(w.power > 2.0 and main.env.fog_density > 0.01, "a blizzard howls (wind x%.1f)" % w.power)
	main.weather.set_kind("snow"); await frames(60 * 4)


func test_the_anime_look() -> void:
	var found := [false, false]
	var stack: Array = [s.model]
	while not stack.is_empty():
		var n = stack.pop_back()
		if n is MeshInstance3D:
			var m = n.get_active_material(0)
			if m is BaseMaterial3D and m.diffuse_mode == BaseMaterial3D.DIFFUSE_TOON:
				found[0] = true
			if m and m.next_pass is ShaderMaterial:
				found[1] = true
		stack.append_array(n.get_children())
	check(found[0], "Stiffles is cel-shaded")
	check(not found[1], "and no black ink outline (the poster's painted look)")
	check(main.env.adjustment_enabled and main.env.adjustment_saturation > 1.0, "slightly boosted saturation for the painted look")
	put(s, Vector3(0, 0.1, 4), NORTH); await frames(10)
	s.charging = 0.8
	await frames(12)
	check(main.players[0].lines.modulate.a > 0.3, "speed lines when he charges (%.2f)" % main.players[0].lines.modulate.a)
	await frames(60)
	check(main.players[0].lines.modulate.a < 0.2, "and they go when he stops")
	var before: int = main.impacts
	put(l, Vector3(3, 0.1, 4)); await frames(5)
	l.knocked(Vector3(1, 0, 0))
	await frames(2)
	check(main.impacts == before, "an ordinary knock: no impact frame")
	l.knocked(Vector3(1.4, 0, 0))
	await frames(2)
	check(main.impacts > before, "a big hit gets an impact frame")
	var angry := false
	for c in l.get_children():
		if c is Sprite3D and c.get_meta("emote", "") == "anger":
			angry = true
	check(angry, "and an anger vein")
	await frames(60 * 3)


func test_hitting_townsfolk_gets_a_reaction() -> void:
	var f = main.folk
	var gus = f.by_name["Gus"]
	park(l)
	gus.process_mode = Node.PROCESS_MODE_DISABLED
	gus.global_position = Vector3(0, 0.0, 1.0)
	gus.process_mode = Node.PROCESS_MODE_INHERIT
	put(s, Vector3(0, 0.1, 3.0), NORTH); await frames(5)
	s.forced = {"move": NORTH, "action": true}
	var flinched := false
	for i in 40:
		await physics_frame
		flinched = flinched or gus.flinch > 0.3 or gus.state == "flung"
	s.forced = {}
	check(gus.hits > 0 and flinched, "a head-butt: Gus flinches (or goes flying)")
	gus.global_position += Vector3(6, 0, 0)                           # (a head-butt only topples him now: out of the way)
	var walter = f.by_name["Walter"]
	walter.global_position = s.global_position + Vector3(0, 0, -2.0)
	walter.velocity = Vector3.ZERO
	s.charging = 0.8
	var went_down := false
	for i in 90:
		s.forced = {"move": NORTH}
		await physics_frame
		went_down = went_down or walter.state == "down"
	s.forced = {}
	check(walter.hits > 0, "a charge hits Walter")
	check(went_down, "and knocks him flat on his back")
	await frames(60 * 3)
	check(walter.state != "down" and walter.fall < 0.5, "then he picks himself up")

func _tap(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = at; e.pressed = down
	main.touch._input(e)                                   # (headless has no touchscreen to send it through)


func test_touch_controls_on_a_phone() -> void:
	main.force_touch = true
	await process_frame; await process_frame
	var t = main.touch
	check(t.shown, "touch controls show on a phone")
	var jb: Vector2 = t.buttons.jump[0]
	_tap(0, jb, true); await process_frame
	check(Input.is_action_pressed("p1_jump"), "tapping A jumps")
	_tap(0, jb, false); await process_frame
	check(not Input.is_action_pressed("p1_jump"), "and lets go")
	put(s, Vector3(0, 0.1, 4)); await frames(5)
	var start := Vector2(150, 500)
	_tap(1, start, true)
	var d := InputEventScreenDrag.new(); d.index = 1; d.position = start + Vector2(80, 0); d.relative = Vector2(80, 0)
	main.touch._input(d)
	var p0: Vector3 = s.global_position
	await frames(30)
	check(Input.is_action_pressed("p1_right") and s.global_position.distance_to(p0) > 1.0, "the thumbstick walks him")
	_tap(1, start, false); await frames(3)
	check(not Input.is_action_pressed("p1_right"), "let go: he stops")
	var cam = main.player(1).cam                                      # drag on the right: the camera turns with your finger
	var sz: Vector2 = t.root.get_viewport_rect().size
	var look_at := Vector2(sz.x * 0.7, sz.y * 0.3)
	_tap(3, look_at, true)
	var y0: float = cam.yaw
	for k in 6:
		var dl := InputEventScreenDrag.new(); dl.index = 3; dl.position = look_at + Vector2(-20 * (k + 1), 0); dl.relative = Vector2(-20, 0)
		main.touch._input(dl)
		await process_frame
	var turned: float = absf(angle_difference(y0, cam.yaw))
	check(turned > 0.3 and turned < 2.0, "dragging on the right turns the camera, with the finger (%.2f rad)" % turned)
	var y1: float = cam.yaw
	_tap(3, look_at, false)
	await frames(60)
	check(absf(angle_difference(y1, cam.yaw)) < 0.05, "and it stays where you put it")
	var mm := InputEventMouseMotion.new(); mm.relative = Vector2(120, 0); mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(mm)                                      # right drag goes through the root to player 1's viewport
	await frames(2)
	check(absf(angle_difference(y1, cam.yaw)) > 0.4, "the mouse turns it too (right button held)")
	_tap(2, t.buttons.pause[0], true); await process_frame
	_tap(2, t.buttons.pause[0], false)
	check(main.pause.is_open(), "the pause button opens the menu")
	main.pause.close()
	main.force_touch = false
	await process_frame


func _pad(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b; e.pressed = down
		Input.parse_input_event(e)
		await process_frame


func test_the_menu_works_with_a_controller() -> void:
	main.pause.open()
	for i in 4: await process_frame
	await _pad(JOY_BUTTON_DPAD_DOWN)
	var f = root.get_viewport().gui_get_focus_owner()
	check(f is Button and f.text == "World Map", "the d-pad reaches World Map")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	f = root.get_viewport().gui_get_focus_owner()
	check(f is Button and f.text == "Journal / Wanted", "the d-pad reaches Journal / Wanted")
	await _pad(JOY_BUTTON_A)
	await process_frame
	check(main.pause.page == "journal", "A opens the journal (%s)" % main.pause.page)
	f = root.get_viewport().gui_get_focus_owner()
	check(f is Button and f.text == "Wanted Posters", "the journal focuses Wanted Posters")
	await _pad(JOY_BUTTON_A)
	await process_frame
	check(main.pause.page == "posters", "A opens Wanted Posters (%s)" % main.pause.page)
	await _pad(JOY_BUTTON_B)
	await process_frame
	check(main.pause.page == "journal", "B returns to the journal")
	await _pad(JOY_BUTTON_B)
	await process_frame
	check(main.pause.page == "main", "B returns to the pause menu")
	await _pad(JOY_BUTTON_B)
	await process_frame
	check(not main.pause.is_open() and not root.get_tree().paused, "B again resumes")
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(main.pause.is_open(), "Android's Back button pauses (it doesn't quit)")
	main.pause.close()


func test_a_view_goes_to_its_players_device_and_back() -> void:
	var c = main.cast
	c.test_sink = []
	var p2 = main.player(2)
	p2.device = 1                                          # (their controller is the bridge's player 2)
	check(c.start(p2), "player 2 sends their view to their device")
	check(not p2.view.visible, "it leaves the big screen")
	var p1 = main.player(1)
	await process_frame
	await frames(30)
	check(p1.view.size.x > main.screens.size.x * 0.9, "and player 1 gets the whole big screen (%.0f)" % p1.view.size.x)
	var first: PackedByteArray = c.test_sink[0] if not c.test_sink.is_empty() else PackedByteArray()
	check(first.size() >= 7 and first[4] == 1 and first[5] == 2 and first[6] == 1, "the bridge is told: player 2, on")
	var jpegs := 0
	for m in c.test_sink:
		if m.size() >= 8 and m[4] == 2 and m[5] == 2 and m[6] == 0xFF and m[7] == 0xD8:
			jpegs += 1
	check(jpegs > 3, "and gets player 2's picture as JPEG frames (%d)" % jpegs)
	main.open_menu(2)
	var menu = main.menu_for(2)
	check(is_instance_valid(menu), "player 2 can open their own menu while casting")
	if is_instance_valid(menu):
		var multiplayer := menu.menu_buttons.get("net") as Button
		check(multiplayer != null and multiplayer.is_visible_in_tree(), "the pause menu offers Multiplayer")
		if multiplayer and multiplayer.is_visible_in_tree():
			multiplayer.pressed.emit()
			await process_frame
			check(menu.page == "net", "Multiplayer opens the network page")
			var bring_back := menu.pages.net.find_child("CastButton", true, false) as Button
			check(bring_back != null and bring_back.is_visible_in_tree() and bring_back.text.begins_with("Bring P2"), "player 2's Multiplayer menu offers to bring back their view")
			if bring_back and bring_back.is_visible_in_tree():
				bring_back.pressed.emit()
				await process_frame
				check(not menu.is_open(), "bringing the view back closes player 2's menu")
	check(not c.is_cast(2), "the menu button stops casting")
	if c.is_cast(2):
		c.stop(p2) # cleanup after a recorded failure, not a substitute for the button
	var last: PackedByteArray = c.test_sink.back() if not c.test_sink.is_empty() else PackedByteArray()
	check(last.size() >= 7 and last[4] == 1 and last[5] == 2 and last[6] == 0, "the bridge is told: player 2, off")
	await frames(30)
	check(p2.view.visible and p2.view.size.x < main.screens.size.x * 0.6, "back in the split screen")
	c.test_sink = null


func test_player_five_pops_up_in_the_middle_and_can_be_squeezed() -> void:
	for k in 3:
		main.join(main.players.size() + 1, 110 + k)
	await frames(60)
	check(main.player(5) != null and main.player(5).view.material == main.blob_mat, "player 5 is the bubble in the middle")
	var p1 = main.player(1)
	check(p1.cam.frame_offset.x > 0.2 and p1.cam.frame_offset.y < -0.1, "player 1's camera leans away from the middle (%s)" % p1.cam.frame_offset)
	var b: Basis = p1.cam.cam.global_transform.basis
	var toward: Vector3 = (b.x + Vector3(b.z.x, 0, b.z.z).normalized()).normalized()   # right and down the screen: the middle
	var most := 0.0
	var other := 0.0
	s.forced = {"move": Vector3(toward.x, 0, toward.z)}
	for i in 40:
		await physics_frame
		most = maxf(most, main.blob_push.x)
		other = maxf(other, main.blob_push.w)
	s.forced = {}
	check(most > 0.12, "heading for the middle squeezes the bubble on player 1's side (%.2f)" % most)
	check(other < 0.05, "and only on that side")


func test_the_lower_street_and_the_valley_city() -> void:
	var t = lv.town_ext
	check(t.shophouses.size() >= 8, "shophouses line the lower street (%d)" % t.shophouses.size())
	check(t.skyline.multimesh.instance_count > 300, "a valley city of roofs below (%d)" % t.skyline.multimesh.instance_count)
	check(t.pavilions.size() >= 6, "temples perched on the cliffs")
	park(l)
	put(s, Vector3(0, 0.3, 12), Vector3(0, 0, 1)); await frames(10)
	await walk(s, Vector3(0, 0, 1), 60 * 5)
	check(s.global_position.z > 30.0, "Stiffles walks out of the plaza and down the street (z %.0f)" % s.global_position.z)
	await walk(s, Vector3(0, 0, 1), 60 * 5)
	check(s.global_position.z > 60.0 and s.global_position.z < 61.6 and s.global_position.y > -1.0,
		"walks the full lane and stops against the lookout rail (z %.2f)" % s.global_position.z)


func test_penguin_flocks_and_lanterns_fill_the_far_sky() -> void:
	var sky = lv.town_ext.sky
	check(sky.penguins.multimesh.instance_count >= 30, "flocks of penguins over the valley (%d)" % sky.penguins.multimesh.instance_count)
	var tris: int = sky.penguins.multimesh.mesh.get_faces().size() / 3
	check(tris < 120, "low-poly this far off (%d tris)" % tris)
	var a: Vector3 = sky.birds[0]
	var lead1: Vector3 = sky.birds[1]
	check(a.y > 15.0 and a.distance_to(lead1) < 6.0, "flying high, in formation")
	var l0: Vector3 = sky.lights[0].pos
	var rel: int = sky.released
	await frames(60 * 3)
	check(sky.birds[0].distance_to(a) > 5.0, "the flock flies on")
	var l1: Vector3 = sky.lights[0].pos
	check(l1.y > l0.y + 1.0 or sky.released > rel, "sky lanterns drift up out of the valley city")
	# one falls out of formation and comes all the way in to smack into a wall by Stiffles
	var wall := Vector3(3, 2.5, 30)
	put(s, Vector3(3, 0.3, 33)); await frames(10)
	var crashes0: int = lv.flock.crashes
	check(sky.straggle(wall), "a penguin drops out of formation")
	check(sky.out_k >= 0, "leaving a gap in the V")
	for i in 60 * 30:
		await frames(1)
		if sky.straggles > 0:
			break
	check(sky.straggles == 1 and lv.flock.crashes > crashes0, "and pops into the wall in a puff of feathers")
	check(sky.went_close, "the full-detail penguin once it's close")
	check(sky.last_thump > 0.5, "with a bass thump and a rumble right by Stiffles (%.2f)" % sky.last_thump)
	# and one dives at Stiffles: lands short, toboggans in on his belly and bowls him over
	await frames(60 * 3)
	put(s, Vector3(0, 0.3, 30)); await frames(20)
	sky.straggles = 0; sky.bowled = 0; sky.next_straggle = INF
	check(sky.straggle(Vector3(0, 0.6, 22), true), "a penguin dives at Stiffles")
	var slid := false
	var groove = null
	for i in 60 * 30:
		await frames(1)
		if not sky.straggler.is_empty() and sky.straggler.stage == "slide":
			slid = true
			if groove == null and sky.straggler.t > 0.3:
				groove = sky.straggler.node.global_position
		if sky.bowled > 0 or sky.straggles > 0:
			break
	check(slid, "lands belly first and slides")
	check(sky.bowled > 0, "and knocks Stiffles over")
	check(groove != null and lv.snow_ground.packed_at(groove) > 0.1, "ploughing a groove in the snow")


func test_the_great_sky_dolphins() -> void:
	var d = lv.town_ext.dolphins
	check(d.whales.size() == 2, "two giant dolphins in the sky (%d)" % d.whales.size())
	var w0: Node3D = d.whales[0].node
	check(w0.global_position.y > 80.0, "cruising high (%.0f m)" % w0.global_position.y)
	var a = w0.global_position
	await frames(60 * 2)
	var moved: float = w0.global_position.distance_to(a)
	check(moved > 6.0 and moved < 20.0, "slowly (%.1f m in 2 s)" % moved)
	check(d.whales[0].steam.emitting, "trailing steam")
	check(not d.whales[0].rain.emitting, "no rain from way up there")
	# a low pass, right over Stiffles
	d.whales[0].low = 34.0
	await frames(5)
	var low: Vector3 = w0.global_position
	check(low.y < 40.0, "comes down low over the town (%.0f m)" % low.y)
	put(s, Vector3(low.x, low.y - 15.0, low.z)); await frames(2)
	put(s, Vector3(w0.global_position.x, 0.5, w0.global_position.z))
	var sh: MeshInstance3D = d.whales[0].shadow
	await frames(20)
	check((sh.material_override as StandardMaterial3D).albedo_color.a > 0.3, "casting a big dark shadow")
	check(d.whales[0].rain.emitting, "sweating: it rains under it")
	check(d.rained_on > 0, "and Stiffles gets rained on")


func test_cartoon_clouds_drift_with_the_weather() -> void:
	var c = lv.town_ext.clouds
	check(c.clouds.size() >= 10 and c.streaks.size() >= 10, "puffy clouds and high wisps (%d, %d)" % [c.clouds.size(), c.streaks.size()])
	var p0: Vector3 = c.clouds[0].pos
	await frames(60 * 3)
	check(c.clouds[0].pos.distance_to(p0) > 1.0, "drifting on the wind")
	main.weather.set_kind("blizzard")
	for i in 20:
		await frames(60)
	check(c.gloom > 0.4 and c.low > 0.3, "a blizzard brings them down low and grey (%.2f, %.2f)" % [c.gloom, c.low])
	main.weather.set_kind("clear")
	for i in 25:
		await frames(60)
	check(c.cover < 0.8 and c.gloom < 0.3, "clear skies: fewer, whiter (%.2f, %.2f)" % [c.cover, c.gloom])


func test_townsfolk_leave_tracks_in_the_snow() -> void:
	var f = main.folk
	var g = lv.snow_ground
	var rusty = f.by_name["Rusty"]
	var start: Vector3 = rusty.global_position
	var trail: Array = []
	for i in 12:
		await frames(30)
		trail.append(rusty.global_position)
	var best := 0.0
	for p in trail:
		best = maxf(best, g.packed_at(p))
	check(rusty.global_position.distance_to(start) > 1.0 or trail[0].distance_to(trail[-1]) > 1.0, "Rusty's been walking about")
	check(best > 0.05, "and his feet have pressed the snow down (%.2f)" % best)


func test_rails_block_walking_but_leave_the_crossings_open() -> void:
	park(l)
	var middle: Vector3 = lv.bridge.point(.5)
	for side: float in [-1.,1.]:
		put(s,middle+Vector3.UP*.3)
		await frames(16)
		await walk(s,Vector3.RIGHT*side,36)
		check(absf(s.global_position.x-middle.x) < .65 and s.is_on_floor(),
			"the chasm hand line stops a sideways walk on side %d" % int(side))
	# Deliberate jumps may clear the same hand line.
	put(s,middle+Vector3.UP*.3)
	await frames(16)
	await run_jump(s,Vector3.RIGHT,false,false,29)
	check(s.global_position.x > middle.x+1.1,"a jump clears the chasm rope")
	var bog = lv.valley.bog
	for deck in bog.walks:
		check(deck.has_node("RopeLeft") and deck.has_node("RopeRight"),"both rope runs have guards")
	var ramp = bog.walks[0]
	var centre: Vector3 = ramp.to_global(Vector3.UP*.16)
	for side: float in [-1.,1.]:
		put(s,centre+Vector3.UP*.3)
		await frames(16)
		await walk(s,ramp.global_basis.z*side,36)
		check(absf(ramp.to_local(s.global_position).z) < .69 and s.is_on_floor(),
			"the bog rope stops a sideways walk on side %d" % int(side))
	put(s,centre+Vector3.UP*.3)
	await frames(16)
	var along: Vector3 = ramp.global_basis.x
	await walk(s,Vector3(along.x,0,along.z).normalized(),74)
	check(ramp.to_local(s.global_position).x > 4.5,"walks through the bend onto the next deck")


func test_the_mountain_path_climbs_to_a_perch() -> void:
	var t = lv.town_ext
	check(t.paths.size() >= 5, "mountain-side paths (%d)" % t.paths.size())
	park(l)
	var top := 0.0
	var legs := [[Vector3(-12.9, 2.7, -28.0), Vector3(0, 0, -1), 140], [null, Vector3(1, 0, 0), 20], [null, Vector3(0, 0, 1), 150]]
	put(s, legs[0][0], legs[0][1]); await frames(10)
	for leg in legs:
		await walk(s, leg[1], leg[2])
		await frames(20)                                   # (stop before turning, like a player would)
		top = maxf(top, s.global_position.y)
	check(top > lv.TERRACE_TOP + 8.0, "Stiffles climbs the steps up to the perch (%.1f m up)" % (top - lv.TERRACE_TOP))


func test_the_midnight_sun_and_the_very_next_day() -> void:
	var dc = main.day
	var low := 90.0
	var hi := 0.0
	var days0: int = dc.days
	for k in 100:
		dc.advance(0.01)
		low = minf(low, dc.elevation()); hi = maxf(hi, dc.elevation())
	check(low > 1.0 and low < 6.0, "the sun gets right down low (%.1f deg)... " % low)
	check(-main.sun.rotation_degrees.x > 0.5, "...but never sets")
	check(hi > 30.0, "and climbs high again (%.1f deg)" % hi)
	check(dc.days == days0 + 1, "a whole day: the very next day")
	check(dc.title.visible and main.narrator.said.has("nextday"), "says so across the top, and the narrator says it")


func test_townsfolk_have_their_own_fidgets() -> void:
	var f = main.folk
	var have := []
	for n in ["Carl", "Casey", "Alf", "Cheeks", "Gomez", "Granny Ram", "Rusty", "Belton", "Medusa", "Walter"]:
		var npc = f.by_name.get(n)
		if npc and npc.anim and npc.anim.has_animation("fidget"):
			have.append(n)
	check(have.size() >= 9, "everyone has their own little fidget (%s)" % [have])
	var gomez = f.by_name["Gomez"]
	gomez.next_fidget = 0.0
	gomez.clock = maxf(gomez.clock, 4.0)
	await frames(10)
	check(gomez.fidgets > 0 or gomez.state != "idle", "and does it now and then (Gomez scratches his ear)")


func test_a_host_on_the_network_pops_up_an_invite() -> void:
	var n = main.net
	check(n.finder != null, "always listening for games on the network")
	check(n.broadcast_addresses().size() >= 1, "announces to every broadcast address it has")
	n.host_found.emit("10.0.0.9", "Larry's game (Android)")
	await frames(5)
	check(main.invites == 1 and is_instance_valid(main.invite) and main.invite.visible, "a tap-to-join card pops up")


func test_starting_over_the_cats_take_everything() -> void:
	var g = root.get_node("/root/Game")
	g.add_gold(5); g.honey = 3
	var st = main.story
	put(s, st.pieces[0].global_position + Vector3(0, -0.3, 0)); await frames(15)
	check(st.found == 1, "(a map piece to lose)")
	park(s)
	await frames(5)
	main.start_over()
	var h = main.heist
	var peak := 0.0
	var robbed := false
	for i in 60 * 16:
		await physics_frame
		if is_instance_valid(h):
			peak = maxf(peak, main.env.fog_density)
			robbed = robbed or h.robbed
		else:
			break
	check(peak > 0.05, "a deep fog rolls in (%.3f)" % peak)
	check(robbed, "the cats get to you")
	check(g.gold == 0 and g.honey == 0 and st.found == 0 and st.pieces.size() == 3, "and take everything: back to the start")
	check(not is_instance_valid(h), "then they're gone into the fog")
	check(main.env.fog_density < 0.01, "and it lifts")


func test_the_terraces_climb_and_the_mountain_folk_live_there() -> void:
	var ter = lv.terraces
	check(ter.TIERS.size() == 5 and ter.falls.size() == 5 and ter.stairs.size() == 5, "five tiers, five waterfalls, stairs up each")
	var top: Array = ter.TIERS[4]
	put(s, Vector3((top[0] + top[2]) * 0.5, top[4] + 0.6, 30.0)); await frames(20)
	check(absf(s.global_position.y - top[4]) < 0.8, "the top tier's solid ground (y %.1f)" % s.global_position.y)
	park(s)
	var f = main.folk
	for n in ["Little Lin", "Auntie Mei", "Old Shu", "Brother Bo"]:
		var npc = f.by_name.get(n)
		check(npc != null and npc.global_position.y > 2.0, "%s lives up the terraces" % n)
	await frames(60)
	var bo = f.by_name["Brother Bo"]
	check(bo.global_position.y > top[4] - 1.0, "and they stay up there (Bo at %.1f)" % bo.global_position.y)


func test_a_rope_bridge_over_the_gorge_to_medusas_shrine() -> void:
	var br = lv.terraces.bridge
	check(br != null and br.planks.size() > 40, "a rope bridge from the top terrace (%d planks)" % (br.planks.size() if br else 0))
	var mid: Vector3 = br.point(0.5)
	check(lv.terrain.ground_y(mid.x, mid.z) < mid.y - 6.0, "slung over a deep gorge (deck %.1f, ground %.1f)" % [mid.y, lv.terrain.ground_y(mid.x, mid.z)])
	park(l)
	put(s, br.point(0.08) + Vector3(0, 0.6, 0)); await frames(10)
	var dir: Vector3 = (br.b - br.a); dir.y = 0
	var lowest := 99.0
	s.forced = {"move": dir.normalized()}
	for i in 60 * 9:
		await physics_frame
		lowest = minf(lowest, s.global_position.y)
		if s.global_position.distance_to(br.b) < 2.5:
			break
	s.forced = {}
	check(s.global_position.distance_to(br.b) < 3.5, "Stiffles walks across to the shrine (%.1f m off)" % s.global_position.distance_to(br.b))
	check(lowest > mid.y - 1.5, "without falling in (lowest %.1f)" % lowest)
	check(br.bounce > 0.0, "and it bounces under him")


func test_up_the_ridge_to_cloud_dock() -> void:
	var r = lv.ridge
	check(r != null and r.stairs.size() == r.LEDGES.size() + 1, "stairs up the ridge from the shrine, ledge to ledge, to the peak")
	var pk: Array = r.PEAK
	put(s, Vector3(52.0, pk[4] + 0.6, -58.0)); await frames(20)
	check(absf(s.global_position.y - pk[4]) < 0.8, "Cloud Dock's solid ground (y %.1f)" % s.global_position.y)
	check(r.tower != null and r.dock != null and r.crane != null, "a watchtower, a cargo dock and its crane")
	park(s)
	for n in ["Dockmaster Wu", "Porter Pak", "Lookout Lu"]:
		var npc = main.folk.by_name.get(n)
		check(npc != null and npc.global_position.y > pk[4] - 1.0, "%s works up at Cloud Dock" % n)
	var tam = main.folk.by_name.get("Porter Tam")
	check(tam != null and absf(tam.global_position.y - float(load("res://scripts/cloud_dock.gd").get_script_constant_map()["LOWER_Y"])) < 0.9
		and Vector2(tam.global_position.x, tam.global_position.z).distance_to(Vector2(49.2, -78.1)) < 5.0,
		"Porter Tam works on the lower cargo apron")


func test_the_dolphin_ferry_flies_you_to_west_switchback() -> void:
	var f = lv.ridge.ferry
	check(f != null and f.main != null, "a dolphin ferry waits off the end of the cargo dock")
	park(l)
	for i in 60*145:
		if f.at_stop==0 and f.flying<0.0:break
		await physics_frame
	var dock: Vector3 = f.dock_saddle(0)
	f.cooldown=0.2
	var before: int=f.rides
	put(s, dock + Vector3(0, 0.6, 0)); await frames(30)
	check(f.flying >= 0.0 and f.rides == before+1, "hop on its back and away it goes")
	var top := 0.0
	for i in 60 * 45:
		await physics_frame
		top = maxf(top, s.global_position.y)
		if f.flying < 0.0:
			break
	check(top > dock.y + 15.0, "up in a big arc over the mountain (%.0f m up)" % top)
	check(s.global_position.distance_to(f.lands[1]) < 2.5 and not s.frozen, "and sets Stiffles down on the West Switchback passenger pier")
	check(f.at_stop == 1, "where it waits before the next leg")
	check(lv.town_ext.dolphins.far.size() >= 5, "and more dolphins cruise the far sky (%d)" % lv.town_ext.dolphins.far.size())


func test_the_honey_bog_its_boardwalks_and_frogs() -> void:
	var v = lv.valley
	var t = lv.terrain
	var HB = load("res://scripts/honey_bog.gd")
	check(v.bog != null and v.bog.walks.size() == HB.WALKS.size(), "the honey bog's down in Jade Valley, with its boardwalks")
	var p0: Vector3 = HB.POOLS[0]
	check(t.ground_y(p0.x, p0.y) < v.Y - 0.6, "its pools sink into the valley floor (%.1f)" % t.ground_y(p0.x, p0.y))
	check(v.Y < -28.0, "the valley's way down below the town (%.1f)" % v.Y)
	var crescent: Vector3 = HB.POOLS[-1]
	check(crescent.x < -196.0 and crescent.z > 10.0 and HB.sticky(Vector3(crescent.x, v.Y - 0.4, crescent.y)),
		"the new western crescent is a real sticky honey basin")
	var frogs: Array = main.folk.all.filter(func(n): return n.role == "frog")
	check(frogs.size() >= 5, "frogs live in the bog (%d)" % frogs.size())
	park(l)
	var w: Vector2 = HB.WALKS[0][0].lerp(HB.WALKS[0][1], 0.5)             # the middle of a boardwalk, over a pool
	put(s, Vector3(w.x, v.Y + 1.0, w.y)); await frames(40)
	check(s.global_position.y > v.Y - 0.05, "the boardwalk holds you up over the honey (y %.2f)" % s.global_position.y)
	put(s, Vector3(p0.x + p0.z * 0.6, v.Y + 0.5, p0.y)); await frames(40)
	var Sp = load("res://scripts/specials.gd")
	check(HB.sticky(s.global_position) and Sp.effect(s)[0] < 0.5, "wade in and the honey's sticky: slow going (y %.2f)" % s.global_position.y)


func test_down_the_west_pass_to_jade_valley_and_the_bee_cave() -> void:
	var v = lv.valley
	var t = lv.terrain
	var top: Vector3 = v.TRAIL[0]; var bottom: Vector3 = v.TRAIL[-1]
	check(t.ground_y(bottom.x, bottom.y) < t.ground_y(top.x, top.y) - 12.0, "the valley's well below the plaza (%.1f)" % t.ground_y(bottom.x, bottom.y))
	var worst := 0.0                                                      # a walkable trail: no cliffs on it
	for i in 60:
		var k := i / 59.0
		var seg := int(k * (v.TRAIL.size() - 1)); seg = mini(seg, v.TRAIL.size() - 2)
		var f: float = k * (v.TRAIL.size() - 1) - seg
		var a: Vector3 = v.TRAIL[seg]; var b: Vector3 = v.TRAIL[seg + 1]
		var p := Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), f)
		var dy: float = absf(t.ground_y(p.x + 0.5, p.y) - t.ground_y(p.x - 0.5, p.y)) + absf(t.ground_y(p.x, p.y + 0.5) - t.ground_y(p.x, p.y - 0.5))
		worst = maxf(worst, dy)
	check(worst < 1.2, "the trail down is a slope, not a drop (worst %.2f per metre)" % worst)
	check(v.houses.size() >= 12, "a city of houses (%d)" % v.houses.size())
	var ct = v.tiers
	check(ct != null and ct.houses.size() >= 10 and ct.pagoda != null, "and it climbs the hill in walled terraces (%d more houses), a pagoda on top" % (ct.houses.size() if ct else 0))
	for tt in ct.TIERS:
		var tx: float = (tt[0] + tt[1]) * 0.5
		check(absf(t.ground_y(tx, ct.Z0 + 6.0) - (v.Y + tt[2])) < 0.6, "terrace at %.1f m is flat (%.1f)" % [tt[2], t.ground_y(tx, ct.Z0 + 6.0)])
	var sz: float = ct.STAIR_Z
	var stair_worst := 0.0
	for i in 40:
		var sx: float = lerpf(ct.TIERS[0][0] - 2.0, ct.TIERS[-1][0] + 6.0, i / 39.0)
		stair_worst = maxf(stair_worst, absf(t.ground_y(sx + 0.5, sz) - t.ground_y(sx - 0.5, sz)))
	check(stair_worst < 1.0, "and the stairs up are walkable (worst %.2f per metre)" % stair_worst)
	for n in ["Mayor Ping", "Captain Hu", "Forest Monk Jin"]:
		var npc = main.folk.by_name.get(n)
		check(npc != null and npc.global_position.y < -10.0, "%s lives down in Jade Valley" % n)
	var qb = main.folk.by_name["Queen Bee"]
	check(qb.home.distance_to(v.nest) < 0.5, "and the Queen Bee's at home in the bee cave, on the turtle")
	park(l)
	var route = load("res://scripts/bee_cave_passage.gd")
	var chart = load("res://scripts/exploration_map.gd").new()
	chart.observe(1, Vector3(-120.0, v.Y, -133.0), true)
	check(not chart.to_save().has("bee_cave"), "the old cave pin does not reveal at the former doorway")
	chart.observe(1, v.MOUTH + Vector3(0, 0, 1.2), true)
	check(chart.to_save().has("bee_cave"), "the actual mouth reveals Bee Cave")
	var open_air: Vector3 = v.MOUTH + Vector3(0, 0.12, 3.8)
	put(s, open_air)
	await frames(24)
	var wind = root.get_node("/root/Wind")
	check(wind.shelter_at(s.global_position) < 0.10, "normal exposed weather at the cave mouth")
	var path: Array = route.ROUTE.duplicate()
	check(await walk_bee_tunnel(s, path), "walk continuously from Honey Bog into the queen's cavern")
	check(v.visits >= 1 and s.global_position.y < -53, "real cavern discovery and supported floor")
	check(wind.shelter_at(s.global_position) > 0.85 and wind.shelter_at(l.global_position) < 0.10,
		"local shelter leaves the player who is outdoors unaffected")
	var cave_view = main.player(1).cam.cam
	var outdoor_view = main.player(2).cam.cam
	check(cave_view.environment != null and outdoor_view.environment == null,
		"only the cave player's view is shaded")
	if is_instance_valid(v.turtle):
		var before: Vector3 = v.turtle.position
		var movement := 0.0
		# Sample long enough to catch a slow breath even near its crest.
		for i in 330:
			await physics_frame
			movement = maxf(movement, v.turtle.position.distance_to(before))
		check(movement > 0.015 and movement <= 0.23 and v._turtle_ripple != null,
			"the turtle breathes slowly within its original clearance and the honey has a wake")
	path.reverse()
	path.append(open_air)
	check(await walk_bee_tunnel(s, path), "walk back out the same tunnel without a jump or fade")
	check(wind.shelter_at(s.global_position) < 0.10, "weather comes back outside")


func walk_bee_tunnel(p, goals: Array) -> bool:
	var previous: Vector3 = p.global_position
	for at: Vector3 in goals:
		var reached := false
		for i in 470:
			var curr: Vector3 = p.global_position
			if curr.distance_to(previous) > 0.6 or p.has_meta("passing"):
				p.forced = {}
				return false
			previous = curr
			var dir: Vector3 = at - curr
			dir.y = 0
			if dir.length() < 0.53 and absf(at.y - curr.y) < 0.9:
				reached = true
				break
			p.forced = {"move": dir.normalized() * 0.72}
			await physics_frame
		if not reached:
			p.forced = {}
			return false
	p.forced = {}
	return true
