extends SceneTree
## Cloud Dock's crane (scripts/world/tread_crane.gd) with real pets in it, on a bare deck: about 40 seconds.
##   godot --headless --path . --fixed-fps 60 --script tests/tread_crane_qa.gd
## In over the sill, run it up either way, paid once and into the runner's own purse; let go and it comes down and throws you out; under it you're flattened and get up again;
## and the one who rides gets off at the boardwalk's height.

var bad := 0
var world: Node3D
var crane
var a
var b
func say(ok: bool, what: String) -> void: print("ok   " if ok else "BAD  ", what); if not ok: bad += 1
func frames(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void: run.call_deferred()


func slab(mid: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = size; c.shape = x; s.add_child(c); s.position = mid; world.add_child(s)


func pet(who: String, tag: String, at: Vector3):
	var p = load("res://scripts/pet.gd").new(); p.setup(who, tag); world.add_child(p); p.controlled = true; p.forced = {"move": Vector3.ZERO}; p.global_position = at; p.reset_physics_interpolation(); return p


func run() -> void:
	world = Node3D.new(); root.add_child(world); current_scene = world; slab(Vector3(63, 31.5, -78), Vector3(20, 1, 12)); slab(Vector3(84, 27.9, -80), Vector3(18, 1, 14)); slab(Vector3(84, 31.85, -75.3), Vector3(18, 0.3, 3.3))
	crane = load("res://scripts/world/tread_crane.gd").put(world); var hub: Vector3 = crane.HUB; say(crane.rat == null, "no townsfolk here, so no Ballast (dock_qa part=rest has him at work), and the crane runs all the same"); var game := root.get_node("Game")
	a = pet("stiffles", "p1_", hub + Vector3(0, -2.1, 3.2)); b = pet("larry", "p2_", Vector3(80.9, 28.75, -78.0)); await frames(30)
	var seat: int = game.wallet_owner(a); var gold: int = game.gold_for(seat); var other: int = game.gold_for(3 - seat) if seat in [1, 2] else 0
	a.forced = {"move": Vector3(0, 0, -1)}; await frames(45); a.forced = {"move": Vector3.ZERO}; await frames(20)
	say(absf(a.global_position.z - hub.z) < 0.9, "in over the sill (%s)" % (a.global_position - hub)); say(crane.height() < 0.01, "standing in it at the bottom does nothing")
	for way in [1.0, -1.0]:
		a.forced = {"move": Vector3(way, 0, 0)}; var t := 0; var far := 0.0
		while crane.held <= 0.0 and t < 1300: await physics_frame; t += 1; far = maxf(far, absf(a.global_position.x - hub.x))
		say(crane.height() > 0.99, "%s: all the way up after %.1f s" % ["running east" if way > 0.0 else "running west", t / 60.0]); say(far < 1.5, "never further up the side than %.2f m" % far)
		if way > 0.0:
			say(game.gold_for(seat) == gold + crane.WAGE, "paid %d" % (game.gold_for(seat) - gold)); await frames(20); say(absf(b.global_position.y - crane.HIGH) < 0.35, "Larry's up there with him (y %.2f)" % b.global_position.y)
			b.forced = {"move": Vector3(0, 0, 1)}; await frames(22); b.forced = {"move": Vector3.ZERO}; await frames(10); say(b.global_position.z > -77.0 and b.global_position.y > 31.9, "and off, onto the boardwalk (%s)" % b.global_position)
		else: say(game.gold_for(seat) == gold + crane.WAGE, "not paid twice in a row")
		a.forced = {"move": Vector3.ZERO}; t = 0; var thrown := false
		if way < 0.0: b.global_position = Vector3(80.6, 28.45, -78.0); b.reset_physics_interpolation()
		var flat := false
		while crane.height() > 0.0 and t < 1500: await physics_frame; t += 1; thrown = thrown or (a.rig and a.rig.ragdolling); flat = flat or b.pancake
		say(crane.height() <= 0.0, "down again %.1f s after they stopped" % (t / 60.0)); say(thrown, "thrown out of the wheel for stopping")
		if way < 0.0:
			say(flat, "Larry was under it, and he's flat"); await frames(200); say(not b.pancake and b.global_position.y > 28.3, "and up again (y %.2f)" % b.global_position.y)
			b.forced = {"move": Vector3(1, 0, 0)}; await frames(60); b.forced = {"move": Vector3.ZERO}; await frames(5); say(b.global_position.x > 82.0 and b.global_position.y > 28.3 and crane._under.is_empty(), "and out from under it (%s)" % b.global_position)
		await frames(200); a.rig.stop_now(); a.global_position = hub + Vector3(0, -1.6, 0); a.velocity = Vector3.ZERO; a.reset_physics_interpolation(); await frames(30)
	print("TREAD CRANE %s: %d trips, %d bad" % ["PASS" if bad == 0 else "FAIL", crane.trips, bad]); quit(0 if bad == 0 else 1)
