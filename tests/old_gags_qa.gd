extends SceneTree
## The owner's running gags have to outlive every rebuild of the land they happen on. Each part puts a hero next to one and
## waits for the punchline: raid (the cats and Alf's honeyweed), patrol (the wagon and the snowman), kids (the rat kids' own
## snowman), thief (a cat has your honey). Run it after moving a farm, a street or a town: -- part=raid
var main; var bad := 0
func _initialize() -> void: run.call_deferred()
func ok(yes: bool, what: String) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what]); if not yes: bad += 1
func secs(n: float) -> void:
	for i in int(n * 60.0): await physics_frame
func put(at: Vector3) -> void: var p = main.players[0].pet; p.global_position = at; p.velocity = Vector3.ZERO; p.reset_physics_interpolation()
func run() -> void:
	var part := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.substr(5)
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	await process_frame; await process_frame; main.start(0); await secs(1.0)
	for name in ["raid", "patrol", "kids", "thief"]: if part in ["all", name]: await call(name)
	print("OLD GAGS %s" % ("PASS" if bad == 0 else "FAIL %d" % bad)); quit(0 if bad == 0 else 1)


func raid() -> void:
	var folk = main.folk; var high = main.level.high
	ok(folk.farm_cats.size() == 2 and is_instance_valid(folk.farm_alf), "Alf and two cats are at the farm")
	if folk.farm_cats.size() < 2: return
	var seen := [{}, {}]; var worst := 0.0; var sprig := false
	for i in 90 * 60:
		if i % 120 == 0: put(Vector3(196.5, high.ground_y(196.5, -640.5) + 0.3, -640.5))
		await physics_frame
		for k in 2:
			var cat = folk.farm_cats[k]; var phase: String = cat.extra.get("farm_phase", "wait"); seen[k][phase] = true
			if phase in ["sneak", "grab", "flee", "climb"]: worst = maxf(worst, absf(cat.global_position.y - high.ground_y(cat.global_position.x, cat.global_position.z)))
			if cat.find_child("StolenHoneyweedSprig", true, false) != null: sprig = true
		if folk.farm_cats.all(func(c): return int(c.extra.get("farm_returns", 0)) >= 1): break
	for k in 2:
		var x: Dictionary = folk.farm_cats[k].extra
		ok(int(x.get("farm_takes", 0)) >= 1, "%s steals a sprig of honeyweed" % folk.farm_cats[k].char_name)
		ok(int(x.get("farm_jumps", 0)) >= 1 and seen[k].has("drop"), "and leaps off the edge, and falls out of the sky (%s)" % ", ".join(seen[k].keys()))
		ok(int(x.get("farm_returns", 0)) >= 1, "and is back for more")
	ok(sprig, "you can see what they've taken")
	ok(int(folk.farm_alf.extra.get("farm_chases", 0)) >= 1, "Alf runs after them, shouting")
	ok(worst < 1.2, "they keep their feet on the ground (%.2f m off it at worst)" % worst)


func patrol() -> void:
	var yard = main.level.find_child("RidgeSnowYard", true, false); ok(yard != null, "there's a snow yard at the ridge outpost")
	if yard == null: return
	var at: Vector3 = yard._seat(yard.CENTER); var lane = yard.patrol_lane; var rebuilt := false; var flat := false
	for i in 75 * 60:
		if i % 60 == 0: put(at + Vector3(4.6, 0.4, -4.4))
		await physics_frame
		if lane.crushes >= 1 and yard.snowman and yard.snowman.progress < 0.5: flat = true
		if flat and yard.snowman.progress >= 0.99: rebuilt = true
		if rebuilt: break
	ok(yard.snowman != null, "the kids are at it when you walk up"); ok(lane.driver != null, "the constable's on his wagon")
	ok(lane.crushes >= 1 and flat, "he runs the snowman over (%d)" % lane.crushes); ok(rebuilt, "and they build it again"); ok(lane.refills >= 1, "and he stops for honey milk")


func kids() -> void:
	var man = main.level.town.snowman; ok(man != null, "Lantern Town has its snowman")
	if man == null: return
	var crew: Array = main.folk.all.filter(func(n): return n.extra.get("job", "") == "snowman"); ok(crew.size() >= 2, "%d rat kids are on the job" % crew.size())
	var before: float = man.progress; var most: float = before
	for i in 45 * 60:
		if i % 60 == 0: put(man.global_position + Vector3(3.0, 0.4, 2.0))
		await physics_frame; most = maxf(most, man.progress)
	var near := crew.filter(func(n): return n.global_position.distance_to(man.global_position) < 2.5).size()
	ok(near >= 1, "%d of them are round it" % near); ok(most > before or most >= 1.0, "and it grows (%.2f to %.2f)" % [before, most])


func thief() -> void:
	var cats: Array = main.folk.all.filter(func(n): return n.role == "cat"); ok(cats.size() >= 1, "%d honey thieves are about" % cats.size())
	if cats.is_empty(): return
	var pots: Array = get_nodes_in_group("honeypot")
	for c in cats:
		var den: Vector3 = c.extra.get("den", c.home); var near := pots.filter(func(p): return p.global_position.distance_to(den) < 35.0 and absf(p.global_position.y - den.y) < 2.0)
		ok(near.size() >= 1, "%s has %d honey pots within reach of the den at %s" % [c.char_name, near.size(), den.round()])
	var pet = main.players[0].pet; var game = root.get_node("Game"); for i in 9: game.add_honey(game.wallet_owner(pet))
	for who in cats:
		var got := false; who.extra["next_steal"] = who.clock + 1.0; who.extra["outings"] = 0
		for i in 80 * 60:
			if i % 60 == 0 and pet.global_position.distance_to(who.global_position) > 9.0: put(who.global_position + Vector3(5.0, 0.8, 0.0))
			who.extra["outings"] = 0; who.extra.erase("seek"); if float(who.extra.get("next_steal", 0.0)) > who.clock + 2.0: who.extra["next_steal"] = who.clock + 1.0      # (honey, not berries: none to steal, none to run after, and no long wait between tries)
			await physics_frame
			if who.extra.get("carrying", false): got = true; break
		ok(got, "%s makes off with honey (%s)" % [who.char_name, "your own" if who.extra.get("stolen_from_pouch", false) else ("a pot" if got else "he's at %s, wants %s, gave up on %s" % [who.global_position.snappedf(0.1), who.extra["mark"].global_position.snappedf(0.1) if is_instance_valid(who.extra.get("mark")) else "nothing", who.extra.get("out_of_reach", []).map(func(i): return instance_from_id(i).global_position.snappedf(0.1) if is_instance_id_valid(i) else i)])])
