extends SceneTree
## What happens to a made-up building when it's knocked about: the snow slides and comes back, panes crack before they
## go, pots break, the bits end up on the ground, and what you stand on up there is where the roof's drawn.
##   godot --headless --path . --fixed-fps 60 --script res://tests/buildings_knock_qa.gd
var failed := 0
var MAKER
var world: Node3D


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	_go.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok: failed += 1


func frames(n: int) -> void:
	for i in n: await physics_frame


func _go() -> void:
	MAKER = load("res://scripts/buildings/building_maker.gd")
	world = Node3D.new(); root.add_child(world)
	var ground := StaticBody3D.new(); var g := CollisionShape3D.new(); g.shape = WorldBoundaryShape3D.new(); ground.add_child(g); world.add_child(ground)
	await _snow()
	await _breaking()
	await _footing()
	print("KNOCKED ABOUT %s" % ("PASS" if failed == 0 else "FAIL"))
	quit(1 if failed else 0)


func _built(order: Dictionary) -> Node3D:
	var n: Node3D = MAKER.make(order); world.add_child(n)
	return n


func _snow() -> void:
	var n := _built({"style": "house", "seed": 2, "shape": "plain", "snow": 0.9}); var body = n.get_node("Body"); await frames(3)
	var top := {}; var before := 0.0
	for q in body.loose:
		if q.kind == "snow":
			before += body.load_on(q)
			if q.row == 1 and q.down.z > 0.4 and (top.is_empty() or q.deep > top.deep): top = q
	check(not top.is_empty() and top.deep > 0.12, "there's snow on the roof (%.2f m at the deepest)" % top.get("deep", 0.0))
	body.landed(n.to_global(top.at), 2.6)
	await frames(30)
	check(body.slides == 0, "a little hop doesn't shift it")
	body.landed(n.to_global(top.at), 11.0)
	await frames(45)
	top = body.loose[top.id - 1]
	check(body.slides >= 2 and body.state[top.id] > 0.9, "landing on it does: %d patches went" % body.slides)
	var bits = Bits.of(n); check(bits.bits.size() > 8, "in %d lumps" % bits.bits.size())
	await frames(240)
	var low := 0; var under := 0
	for b in bits.bits:
		if b.at.y < 1.0: low += 1
		if b.at.y < -0.2: under += 1
	check(low > bits.bits.size() * 0.6 and under == 0, "which end up on the ground (%d of %d, %d gone through it)" % [low, bits.bits.size(), under])
	for i in 200: body._settle(1.0)
	check(body.state[top.id] < 0.6, "it whitens over again while it snows (%.0f%% back after 200 s)" % ((1.0 - body.state[top.id]) * 100.0))
	for i in 1500: body._settle(1.0)
	var after := 0.0
	for q in body.loose:
		if q.kind == "snow": after += body.load_on(q)
	check(after > before, "and in time there's more than there was (%.1f, from %.1f)" % [after, before])
	check(not body.ready_to_go().is_empty(), "enough to go by itself")
	var was: int = body.slides; body.slide(body.ready_to_go()); await frames(40)
	check(body.slides == was + 1, "and it does")
	n.free()


func _breaking() -> void:
	var n := _built({"style": "shop", "seed": 3, "walk_in": true}); var body = n.get_node("Body"); await frames(3)
	var pane := {}; var pot := {}; var other = _built({"style": "shop", "seed": 3, "walk_in": true}).get_node("Body")
	other.get_parent().position.x = 60.0
	for q in body.loose:
		if q.kind == "glass" and pane.is_empty(): pane = q
		if q.kind == "clay" and pot.is_empty(): pot = q
	check(not pane.is_empty() and not pot.is_empty(), "a shop has panes and pots to break (%d loose things)" % body.loose.size())
	var at: Vector3 = n.to_global(pane.box.get_center()); body.smash_at(false, at, pane.out); await frames(3)
	check(body.state[pane.id] > 0.1 and body.state[pane.id] < 0.9, "a bump cracks the glass")
	for i in 3: body.smash_at(false, at, pane.out)
	await frames(3)
	check(body.state[pane.id] > 0.9, "and another few, it's out")
	body.smash_at(true, n.to_global(pot.box.get_center()), pot.out); await frames(3)
	check(body.state[pot.id] > 0.9, "a charge breaks the pots")
	check(other.broken == 0 and other._mat == null, "the same shop down the street isn't touched")
	for i in 60: body._process(4.0)
	check(body.state[pane.id] < 0.1 and body.state[pot.id] < 0.1, "with nobody about it's all mended again")
	n.free(); other.get_parent().free()


## Drop a line on to every roof: what it lands on should be where the tiles are drawn.
func _footing() -> void:
	for style in ["house", "teahouse", "pagoda", "roundhouse", "temple"]:
		var n := _built({"style": style, "seed": 5, "snow": 0.0, "shape": "plain", "has": {"chimney": false}}); await frames(2)
		var size: Vector3 = n.get_meta("size"); var drawn: TriangleMesh = n.get_node("Near").mesh.generate_triangle_mesh(); var worst := 0.0; var sum := 0.0; var many := 0; var space := world.get_world_3d().direct_space_state; var where := Vector3.ZERO
		for i in 24:
			for j in 24:
				var from := Vector3((i / 23.0 - 0.5) * size.x * 0.8, size.y + 4.0, (j / 23.0 - 0.5) * size.z * 0.8)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, size.y + 3.0, 0))); var seen := drawn.intersect_ray(from, Vector3.DOWN)
				if hit.is_empty() or seen.is_empty() or hit.normal.y > 0.97 or hit.position.y < 2.5: continue
				var gap: float = hit.position.y - seen.position.y; many += 1; sum += absf(gap)
				if gap > worst: worst = gap; where = hit.position
		check(many > 40 and sum / many < 0.12 and worst < 0.35, "%s: you stand on the tiles (%.2f m out on average, %.2f m above them at worst, %s)" % [style, sum / maxi(1, many), worst, str(where.snappedf(0.1))])
		n.free()
