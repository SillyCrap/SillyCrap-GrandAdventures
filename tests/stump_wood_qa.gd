extends SceneTree
## Stiffles and Larry's wood (scripts/world/stump_wood.gd, stump_home.gd), in the whole world: nobody out in the bog, the valley or the
## town can see the house, and you can walk from its door to the bog and back.
##   godot --headless --path . --fixed-fps 60 --script res://tests/stump_wood_qa.gd            (all of it)   -- hidden | -- out | -- back
const LOOKS := {"the bog walk": Vector3(-160, -29, -110), "the bog by the crack": Vector3(-190, -29.4, -40), "right at the ivy": Vector3(-199, -30, -36.5), "the village lane": Vector3(-190.7, -29.5, -58), "Jade Valley": Vector3(-105, -29, -60),
	"Lantern Town": Vector3(0, 2.5, 4), "the camp on the pass": Vector3(-52, -9, -8), "the canyon shelf": Vector3(6, 11, -60), "the summit camp": Vector3(0, 15, -178), "Cloud Dock": Vector3(62, 33.5, -50)}
var failed := 0
var level: Node3D
var W


func _initialize() -> void:
	create_timer(230.0).timeout.connect(quit.bind(2)); _go.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok: failed += 1


func _go() -> void:
	var only := OS.get_cmdline_user_args(); W = load("res://scripts/world/stump_wood.gd")
	level = load("res://scripts/level.gd").new(); level.build(); root.add_child(level); load("res://scripts/after_build.gd").run()
	for i in 5: await physics_frame
	if only.is_empty() or "hidden" in only: _hidden()
	if only.is_empty() or "out" in only: await _walk(false)
	if only.is_empty() or "back" in only: await _walk(true)
	print("STUMP WOOD %s" % ("PASS" if failed == 0 else "FAIL")); quit(1 if failed else 0)


## From each place, a look at the house's corners, its chimney, its lamps, the outhouse and the sign.
func _hidden() -> void:
	var space := level.get_world_3d().direct_space_state; var them := []
	for q in [Vector3(0, 1.5, 0), Vector3(6, 2, 0), Vector3(-6, 2, 0), Vector3(0, 2, 6), Vector3(0, 2, -6), Vector3(0, 7.5, 0), Vector3(2.5, 7.0, -2.0)]: them.append(W.HOUSE + q)
	them.append(W.PRIVY + Vector3(0, 2.5, 0)); them.append(level.home.sign_.position + Vector3(0, 2, 0))
	for name in LOOKS:
		var from: Vector3 = LOOKS[name]; var seen := 0
		for to in them:
			var q := PhysicsRayQueryParameters3D.create(from, to); q.collide_with_areas = false; var hit := space.intersect_ray(q); var tries := 0
			while not hit.is_empty() and hit.collider is StaticBody3D and _unseen(hit.collider) and tries < 12:              # (glass walls at the edge of the world hide nothing)
				q.exclude = q.exclude + [hit.rid]; hit = space.intersect_ray(q); tries += 1
			if hit.is_empty() or hit.position.distance_to(to) < 3.0: seen += 1
		check(seen == 0, "can't see it from %s (%d of %d bits)" % [name, seen, them.size()])
	var map = load("res://scripts/exploration_map.gd"); var found := false
	for c in ["stump", "home", "Stiffles and Larry"]: found = found or FileAccess.get_file_as_string("res://scripts/exploration_map.gd").to_lower().contains(c.to_lower() + "\"")
	check(map != null and not found, "and it's not on the map")


func _unseen(body: Node) -> bool: return body.is_in_group("invisible_traversal_wall")


func _bumps(p: CharacterBody3D) -> String:
	var out := "state %s, on floor %s" % [p.get("state"), p.is_on_floor()]
	for i in p.get_slide_collision_count():
		var c := p.get_slide_collision(i); out += "; %s %s at %.1v facing %.1v" % [c.get_collider().get_parent().name, c.get_collider().name, c.get_position(), c.get_normal()]
	return out


func _walk(back: bool) -> void:
	var pets := []
	for j in 2:
		var p = load("res://scripts/pet.gd").new(); p.setup(["stiffles", "larry"][j], "p%d_" % (j + 1)); level.add_child(p); p.controlled = true; p.forced = {"move": Vector3.ZERO}; pets.append(p)
	var way := [Vector2(-278, -16)]; way.append_array(W.TRACK); way.append_array([Vector2(-193.5, -38.5), Vector2(-195.4, -45), Vector2(-195.2, -53), Vector2(-191.5, -61.5)])          # (round the rolling works)
	if back: way.reverse()
	for j in 2: var at: Vector2 = way[0].lerp(way[1], 0.3 - 0.3 * j); pets[j].global_position = Vector3(at.x, level.drawn_ground_y(at.x, at.y) + 0.5, at.y); pets[j].velocity = Vector3.ZERO
	for i in 20: await physics_frame
	var next := [1, 1]; var stuck := [0, 0]; var best := [INF, INF]; var low := INF; var most := 0
	for i in 60 * 45:
		for j in 2:
			var p = pets[j]
			if next[j] >= way.size():
				p.forced = {"move": Vector3.ZERO}; continue
			var here := Vector2(p.global_position.x, p.global_position.z); var to: Vector2 = way[next[j]]; var d := here.distance_to(to); low = minf(low, p.global_position.y)
			if d < 1.6: next[j] += 1; best[j] = INF; stuck[j] = 0; continue
			if d < best[j] - 0.05: best[j] = d; stuck[j] = 0
			else: stuck[j] += 1; most = maxi(most, stuck[j])
			var go := (to - here).normalized(); var turn: int = stuck[j] % 120
			if turn > 50: go = go.rotated((2.0 if (stuck[j] / 120 + j) % 2 else -2.0) * (1.0 if turn < 85 else 0.4))          # (round it, whatever it is, the way anyone would)
			p.forced = {"move": Vector3(go.x, 0, go.y), "jump": turn == 45 or turn == 90}
			if stuck[j] == 240: print("  %s is stuck at %.1v on the way to %s: %s" % [["Stiffles", "Larry"][j], p.global_position, to, _bumps(p)])
		await physics_frame
		if next[0] >= way.size() and next[1] >= way.size() or stuck.max() > 480: break
	check(next[0] >= way.size() and next[1] >= way.size(), "%s, both of them (stops %s of %d; Stiffles at %.0v, Larry at %.0v; longest without getting anywhere %.1f s)" % ["from the bog back to the front door" if back else "from the front door to the village", next, way.size(), pets[0].global_position, pets[1].global_position, most / 60.0])
	check(low > -36.0, "and nobody fell through anything")
	for p in pets: p.queue_free()
