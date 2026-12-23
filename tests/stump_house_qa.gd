extends SceneTree
## Stiffles and Larry's house (scripts/world/stump_house.gd): the door lets you in, the bed and the hay throw you back up,
## the floor doesn't, the curtains know when somebody's there, and the panes break.
##   godot --headless --path . --fixed-fps 60 --script res://tests/stump_house_qa.gd
var failed := 0
var pet: CharacterBody3D
var house: Node3D
const UP := Vector3(0, 0.02, 0)


func _initialize() -> void:
	create_timer(80.0).timeout.connect(quit.bind(2)); _go.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok: failed += 1


func frames(n: int) -> void:
	for i in n: await physics_frame


func put(at: Vector3) -> void:
	pet.global_position = at; pet.velocity = Vector3.ZERO; pet.forced = {"move": Vector3.ZERO}


## Drop on to [at] and say how high they've come back up. [holding]: with jump held.
func drop(at: Vector3, from := 1.7, holding := false) -> float:
	put(at + Vector3.UP * from); var down := false; var low := 99.0; var best := 0.0
	for i in 110:
		pet.forced = {"move": Vector3.ZERO, "hold": holding}; await physics_frame
		low = minf(low, pet.global_position.y)
		if not down and pet.velocity.y >= 0.0 and i > 5: down = true
		if down: best = maxf(best, pet.global_position.y - low)
		if down and pet.is_on_floor() and i > 60: break
	return best


func _go() -> void:
	var world := Node3D.new(); root.add_child(world)
	var ground := StaticBody3D.new(); var g := CollisionShape3D.new(); g.shape = WorldBoundaryShape3D.new(); ground.add_child(g); world.add_child(ground)
	house = load("res://scripts/world/stump_house.gd").house(); world.add_child(house); house.position = UP
	pet = load("res://scripts/pet.gd").new(); pet.setup("stiffles", "p1_"); pet.controlled = true; world.add_child(pet)
	var at: Dictionary = house.get_meta("sockets"); var stir = load("res://scripts/buildings/stir.gd")
	await frames(6)

	var floor_ := await drop(house.to_global(at.up)); check(floor_ < 0.25, "the floor's a floor (%.2f m)" % floor_)
	var hay := await drop(house.to_global(at.bed)); check(hay > 0.35, "the hay throws you up (%.2f m)" % hay)
	var bed := await drop(house.to_global(at.bed_2)); check(bed > hay + 0.2, "the bed throws you higher (%.2f m)" % bed)
	var held := await drop(house.to_global(at.bed_2), 1.7, true); check(held > bed + 0.2, "and higher still with jump held (%.2f m)" % held)
	var top := 0.0
	put(house.to_global(at.bed_2) + Vector3.UP)
	for i in 420:
		pet.forced = {"move": Vector3.ZERO, "hold": true}; await physics_frame; top = maxf(top, pet.global_position.y)
	check(top < 4.3 and Vector2(pet.global_position.x, pet.global_position.z).length() < 4.6, "bouncing on and on doesn't put you through the roof (%.2f m up)" % top)
	put(house.to_global(at.bed_2) + Vector3.UP); await frames(240); check(pet.is_on_floor() and pet.velocity.length() < 0.6, "and it settles when you stop")

	await frames(60); put(house.to_global(at.bed_2) + Vector3.UP * 1.4); await frames(26)
	var most := 0.0
	for k in 20: await physics_frame; most = maxf(most, stir._me.off[0].length() if is_instance_valid(stir._me) else 0.0)
	for i in 8: most = maxf(most, absf(stir._me.off[i].y))
	check(most > 0.05, "the mattress moves when they land (%.2f m)" % most)

	# in by the door, from outside, on their own feet
	put(Vector3(0, 0.6, 9.0)); await frames(40)
	for i in 260:
		pet.forced = {"move": Vector3(0, 0, -1)}; await physics_frame
		if pet.global_position.z < 2.0: break
	check(pet.global_position.z < 2.2 and pet.global_position.y > 0.05, "in through the front door (%.1v)" % pet.global_position)

	# a pane
	var body = house.get_node("Body"); check(not body.panes.is_empty(), "%d windows to go through" % body.panes.size())
	for k in body.panes:
		var hole: Node3D = body.panes[k]; var was: int = body.broken
		body.smash_at(true, hole.global_position, hole.global_basis.z); body.smash_at(true, hole.global_position, hole.global_basis.z); await frames(4)
		check(body.broken > was and body._glass != null, "a pane breaks, and it's the see-through sort"); break
	print("STUMP HOUSE %s" % ("PASS" if failed == 0 else "FAIL")); quit(1 if failed else 0)
