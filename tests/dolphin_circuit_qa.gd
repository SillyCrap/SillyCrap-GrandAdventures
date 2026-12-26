extends SceneTree
## Scoped native world with a real ferry, physical port decks and real Pets.
## Run with a disposable XDG_DATA_HOME: godot --headless --fixed-fps 60 --script tests/dolphin_circuit_qa.gd
class PortWorld extends Node3D:
	var pets: Array = []
	var narrator = null
	# Explicit fare consent from the isolated test seat, not production auto-pay.
	func ferry_offer(boat,pet):return boat.accept_fare(pet)
	func ferry_close_offer(_boat,_pet):pass
	func all_pets() -> Array:
		return pets


const SADDLES: Array[Vector3] = [
	Vector3(0, 8, 0), Vector3(72, 16, -11), Vector3(105, 30, -178), Vector3(-36, 18, -104)]
const YAW := [0.0, PI * .5, -PI * .25, PI]
const ARC := [18.0, 29.0, 43.0, 21.0]
const MID: Array[Vector3] = [Vector3.ZERO, Vector3(12, 0, -6), Vector3(-8, 0, -12), Vector3.ZERO]
var world: PortWorld
var lands := PackedVector3Array()
var ferry
var failure_count := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label_: String) -> void:
	checks += 1
	if not ok:
		failure_count += 1
	print("PASS " if ok else "FAIL ", label_)


func add_pet(slot: int, point: Vector3):
	var roster = load("res://scripts/characters.gd")
	var actor = load("res://scripts/pet.gd").new()
	actor.setup(roster.of(slot), "p%d_" % slot)
	actor.position = point
	actor.controlled = true
	actor.forced = {"move": Vector3.ZERO}
	world.add_child(actor)
	world.pets.append(actor)
	return actor


func place(actor, point: Vector3) -> void:
	actor.global_position = point
	actor.velocity = Vector3.ZERO
	actor.forced = {"move": Vector3.ZERO}


func add_port(i: int) -> void:
	var deck := StaticBody3D.new()
	deck.name = "PhysicalPort%d" % i
	deck.position = lands[i] - Vector3.UP * .30
	deck.rotation.y = YAW[i]
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(9, .60, 7.6)
	collision.shape = box
	deck.add_child(collision)
	world.add_child(deck)


func wait_air() -> bool:
	for i in 365:
		await physics_frame
		if ferry.flying >= 0.0:
			return true
	return false


func wait_landing(destination: int) -> bool:
	var last: Vector3 = ferry.position
	for i in 2200:
		await physics_frame
		if ferry.position.distance_to(last) > 3.5:
			check(false, "ferry motion continuous")
			return false
		if ferry.flying < 0.0 and ferry.at_stop == destination:
			return true
		last = ferry.position
	return false


func walk_to_saddle(actor, berth: int) -> bool:
	for i in 150:
		await physics_frame
		var d: Vector3 = SADDLES[berth] - actor.position
		d.y = 0.0
		if d.length() < 1.25:
			actor.forced = {"move": Vector3.ZERO}
			var good: bool = actor.position.y >= SADDLES[berth].y - .2
			if not good:
				print("Walk reached xz but missed saddle floor: ", actor.position, " expected ", SADDLES[berth], " ferry ", ferry.position)
			return good
		actor.forced = {"move": d.normalized()}
	actor.forced = {"move": Vector3.ZERO}
	var contacts: Array[String] = []
	for i in actor.get_slide_collision_count():
		contacts.append(str(actor.get_slide_collision(i).get_collider()))
	print("WALK diagnostic: berth=", berth, " pos=", actor.position, " floor=", actor.is_on_floor(),
		" cooldown=", ferry.cooldown, " contact=", contacts)
	return false


func landed_on(actor, berth: int) -> bool:
	return not actor.frozen and not actor.has_meta("dolphin_ride") \
		and actor.is_on_floor() and actor.position.distance_to(lands[berth]) < 2.8


func run() -> void:
	for slot in range(1,6):root.get_node("Game").add_gold(36,slot)
	world = PortWorld.new()
	world.name = "ShuttleQAFixture"
	root.add_child(world)
	for i in SADDLES.size():
		lands.append(SADDLES[i] + Vector3(0, 0, 6.15).rotated(Vector3.UP, YAW[i]))
		add_port(i)
	var ferry_type = load("res://scripts/props/dolphin_ferry.gd")
	ferry = ferry_type.new().build_circuit(world, PackedVector3Array(SADDLES), lands, {
		"dwell": 4.0, "cruise_speed": 24.0, "arc_heights": ARC,
		"mid_offsets": MID, "berth_yaws": YAW,
		"can_board": func(pet, from: int, to: int) -> bool:
			return not (from == 2 and to == 3 and pet.has_meta("closed_story_gate"))
	})
	if not is_instance_valid(ferry):
		check(false, "valid authored circuit constructor")
		quit(1)
		return
	world.add_child(ferry)
	for i in SADDLES.size():
		var target: int = (i + 1) % SADDLES.size()
		var mid: Vector3 = SADDLES[i].lerp(SADDLES[target], .5) + Vector3.UP * ARC[i] + MID[i]
		check(ferry.circuit_point(i, 0.0).is_equal_approx(SADDLES[i]) and
			ferry.circuit_point(i, .5).is_equal_approx(mid) and
			ferry.circuit_point(i, 1.0).is_equal_approx(SADDLES[target]), "leg %d exact spatial survey samples" % i)
	var seats: Array[Vector3] = [Vector3(-1.6,.4,0), Vector3(1.6,.4,0),
		Vector3(0,.4,-1.5), Vector3(-1.4,.4,1.5), Vector3(1.4,.4,1.5)]
	var riders: Array = []
	for i in seats.size():
		riders.append(add_pet(i + 1, SADDLES[0] + seats[i]))
	check(await wait_air() and ferry.riders.size() == 5, "five actual pets board the first port in one departure")
	var seat_offsets: Dictionary = {}
	for r: Array in ferry.riders:
		seat_offsets[r[1]] = true
	check(seat_offsets.size() == 5 and riders.all(func(p):return p.frozen and p.get_meta("dolphin_ride", null) == ferry),
		"five separate poses and one owner per rider")
	# Attacks and deferred effects can fire from unrelated scenery during flight.
	# A genuine leave still takes the separate faint/release pathway below.
	for p in riders:
		p.knocked(Vector3.FORWARD * 3.0, true)
		if p.rig:
			p.rig.ragdoll(Vector3.DOWN * 3.0)
	check(riders.all(func(p):return p.rig == null or not p.rig.ragdolling), "seated passengers cannot detach into falling ragdolls")
	var short_duration: float = ferry.get("_ride_duration")
	check(await wait_landing(1), "physical first leg flight")
	for i in 35:
		await physics_frame
	check(riders.all(func(p):return landed_on(p, 1)), "all five pets dismount and stand on physical port one")

	# Real walk onto port one's open saddle and right around the closed loop.
	var protagonist = riders[0]
	var leaving = riders[1]
	for p in riders.slice(2):
		world.pets.erase(p)
		p.queue_free()
	var saddle_floor := world.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(SADDLES[1] + Vector3.UP * 2., SADDLES[1] - Vector3.UP * 2.))
	check(saddle_floor.get("collider") == ferry.get_node("Saddle"), "physics saddle has moved to the new berth")
	check(await walk_to_saddle(protagonist, 1), "real controlled pet walks from port one to boarding saddle")
	place(leaving, SADDLES[1] + Vector3(-1.1,.4,0).rotated(Vector3.UP, YAW[1]))
	check(await wait_air() and ferry.riders.size() == 2, "physical boarding works at a destination, not just port zero")
	check(float(ferry.get("_ride_duration")) > short_duration * 1.35, "longer authored flight takes longer")
	leaving.faint()
	await physics_frame
	await physics_frame
	check(not leaving.has_meta("dolphin_ride") and not leaving.frozen and ferry.riders.size() == 1,
		"mid-flight leave releases old rider without disturbing passenger")
	world.pets.erase(leaving)
	leaving.queue_free()
	check(await wait_landing(2), "physical second leg flight")
	for i in 33:
		await physics_frame
	check(landed_on(protagonist, 2), "remaining rider lands after co-op leave")
	var rejoined = add_pet(2, lands[2] + Vector3.UP * .6)
	rejoined.set_meta("closed_story_gate", true)
	check(await walk_to_saddle(protagonist, 2), "physical walk-on at port two")
	place(rejoined, SADDLES[2] + Vector3(-1.1,.4,0).rotated(Vector3.UP, YAW[2]))
	check(await wait_air() and ferry.riders.size() == 1, "story-locked rider stays behind while route continues")
	for i in 38:
		await physics_frame
	check(landed_on(rejoined, 2), "story-locked rider safely leaves saddle at same port")
	check(await wait_landing(3), "physical third leg flight")
	for i in 32:
		await physics_frame
	check(landed_on(protagonist, 3) and await walk_to_saddle(protagonist, 3), "physical walk-on at port three")
	check(await wait_air() and ferry.riders.size() == 1 and await wait_landing(0), "fourth leg closes the circle")
	for i in 32:
		await physics_frame
	check(landed_on(protagonist, 0), "loop rider can stand on the original dock again")
	check(ferry.rides == 4, "four consecutive occupied legs counted")
	check(await wait_air() and ferry.riders.is_empty() and await wait_landing(1), "empty scheduled service keeps ports reachable")
	check(ferry.rides == 4, "empty reposition does not count as a rider trip")
	check(rotation_near(ferry.rotation.y, YAW[1]), "the physical saddle stays angled to the booked berth")
	check(await wait_air() and await wait_landing(2), "empty service visits the waiting replacement player")
	rejoined.remove_meta("closed_story_gate")
	check(await walk_to_saddle(rejoined, 2) and await wait_air(), "replacement co-op player can board normally after unlock")
	check(await wait_landing(3), "replacement co-op player flies the next leg")
	for i in 32:
		await physics_frame
	check(landed_on(rejoined, 3), "replacement co-op player unfrozen on the far platform")

	ferry.free()
	var legacy_docks := PackedVector3Array([SADDLES[0], SADDLES[1]])
	ferry = ferry_type.new().build(world, legacy_docks[0], legacy_docks[1], lands[0], lands[1])
	world.add_child(ferry)
	place(protagonist, legacy_docks[0] + Vector3(-1.0, .45, 0))
	place(rejoined, legacy_docks[0] + Vector3(1.0, .45, 0))
	check(await wait_air() and ferry.riders.size() == 2 and is_equal_approx(ferry.get("_ride_duration"), 11.0),
		"legacy two-stop shuttle preserves two-person boarding and eleven-second outbound flight")
	check(await wait_landing(1), "legacy arrives at its original second stop")
	for i in 32:
		await physics_frame
	check(landed_on(protagonist, 1) and landed_on(rejoined, 1), "legacy drop-off releases both riders")
	check(await wait_air() and ferry.riders.is_empty() and await wait_landing(0), "legacy shuttle automatically returns empty")
	world.queue_free()
	await process_frame
	await process_frame
	print("DOLPHIN CIRCUIT QA checks=", checks, " failures=", failure_count)
	quit(0 if failure_count == 0 else 1)


func rotation_near(a: float, b: float) -> bool:
	return is_zero_approx(angle_difference(a, b))
