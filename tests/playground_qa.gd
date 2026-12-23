extends SceneTree
## The playground's things (scripts/props/play), with a real Stiffles and a real Larry on them: up the steps and down the slide, sent up by the seesaw,
## round on the roundabout and off it, and on a swing.
##   godot --headless --path . --fixed-fps 60 --script res://tests/playground_qa.gd
const D := "res://scripts/props/play/"
var bad := 0
var world: Node3D
var a
var b


func _initialize() -> void: create_timer(100.0).timeout.connect(quit.bind(2)); _go.call_deferred()
func check(what: String, ok: bool, about := "") -> void: print("PLAY %s %s %s" % ["ok  " if ok else "FAIL", what, about]); bad += 0 if ok else 1
func wait(secs: float) -> void: for i in int(secs * 60.0): await physics_frame
func put(p, at: Vector3) -> void: p.global_position = at; p.velocity = Vector3.ZERO; p.forced = {"move": Vector3.ZERO}


func pet(kind: String, seat: String) -> Node3D:
	var p = load("res://scripts/pet.gd").new(); p.setup(kind, seat); world.add_child(p); p.forced = {"move": Vector3.ZERO}; return p


## Walk [p] to [at], and say how long it took, or -1.
func to(p, at: Vector3, secs: float, near := 0.35) -> float:
	for i in int(secs * 60.0):
		var way: Vector3 = (at - p.global_position) * Vector3(1, 0, 1); if way.length() < near: p.forced = {"move": Vector3.ZERO}; return i / 60.0
		p.forced = {"move": way.normalized() * 0.8}; await physics_frame
	p.forced = {"move": Vector3.ZERO}; return -1.0


func _go() -> void:
	world = Node3D.new(); root.add_child(world); var ground := StaticBody3D.new(); var g := CollisionShape3D.new(); g.shape = WorldBoundaryShape3D.new(); ground.add_child(g); world.add_child(ground)
	var cam := Camera3D.new(); world.add_child(cam); cam.position = Vector3(0, 6, 12); cam.current = true
	var slide = load(D + "honey_slide.gd").put(world, Transform3D.IDENTITY); var saw = load(D + "seesaw.gd").put(world, Transform3D(Basis.IDENTITY, Vector3(12, 0, 0)))
	var round_ = load(D + "roundabout.gd").put(world, Transform3D(Basis.IDENTITY, Vector3(-10, 0, 0))); var swings = load(D + "swings.gd").put(world, Transform3D(Basis.IDENTITY, Vector3(0, 0, 18)))
	a = pet("stiffles", "p1_"); b = pet("larry", "p2_"); put(b, Vector3(4, 0.1, 4))
	for who in [a, b]:
		put(who, Vector3(0, 0.1, -7.6)); await wait(0.4); var up: float = await to(who, Vector3(0, 0, -2.4), 8.0); check("%s gets up the steps" % who.who, up > 0.0 and who.global_position.y > 2.2, "(%.1f s, at %.2v)" % [up, who.global_position])
		await to(who, Vector3(0, 0, 1.0), 5.0); var fast := 0.0; var most := 0.0; var sat := false; var was: int = slide.slid
		who.forced = {"move": Vector3(0, 0, 0.6)}
		for i in 300: await physics_frame; fast = maxf(fast, who.velocity.z); most = maxf(most, absf(who.global_position.x)); sat = sat or who.cur_anim == "sit"; if slide.slid > was: break
		check("%s comes down the slide" % who.who, slide.slid > was and fast > 5.0 and most < 0.8 and sat, "(up to %.1f m/s, %.2f m off the middle, on their bottom: %s)" % [fast, most, sat]); who.forced = {"move": Vector3.ZERO}; await wait(1.2); check("%s lands in the straw" % who.who, who.global_position.z > 7.0 and who.global_position.y < 1.0, "%.2v" % who.global_position); put(who, Vector3(4, 0.1, 4))
	# the seesaw: Larry sits on the end that's down, Stiffles jumps on to the one that's up
	put(b, Vector3(12, 0.9, 2.0)); await wait(1.0); check("the seesaw's down on Larry's side", saw.tip > 0.2 and b.global_position.y < 0.75, "(%.2f, %.2v)" % [saw.tip, b.global_position])
	put(a, Vector3(12, 3.4, -2.0)); var top := 0.0; for i in 150: await physics_frame; top = maxf(top, b.global_position.y)
	check("Larry goes up when Stiffles lands", saw.launched >= 1 and top > 2.0, "(%.1f m)" % top); await wait(1.5); put(a, Vector3(4, 0.1, 4)); put(b, Vector3(6, 0.1, 4))
	# the roundabout
	var r := Vector3(-10, 0, 0); put(b, r + Vector3(1.2, 0.35, 0)); put(a, r + Vector3(2.6, 0.1, 0)); await wait(0.3); var quick := 0.0; var carried := 0.0; var off := 0.0
	for i in 900:
		var q: Vector3 = (a.global_position - r) * Vector3(1, 0, 1); a.forced = {"move": (Vector3.UP.cross(q.normalized()) + q.normalized() * (2.55 - q.length()) * 0.8).normalized()}; await physics_frame; quick = maxf(quick, absf(round_.speed))
		if i == 100: carried = b.global_position.distance_to(r + Vector3(1.2, 0.30, 0))
		if round_.flung > 0 and off == 0.0: off = i / 60.0; break
	check("whoever's on it goes round with it", carried > 0.8, "(%.1f m from where they got on, a second and a half later)" % carried)
	check("running round the roundabout turns it", quick > 1.5, "(%.1f radians a second)" % quick); check("whoever's on it gets thrown off in the end", round_.flung > 0, "(after %.1f s)" % off)
	put(a, Vector3(4, 0.1, 4)); await wait(2.0); check("Larry's off it", ((b.global_position - r) * Vector3(1, 0, 1)).length() > 1.9, "%.2v" % b.global_position)
	# a swing
	var one = swings.seats[0]; put(a, one.global_position + Vector3(0, 0.9, 0)); var high := 0.0; var on := 0
	for i in 720: await physics_frame; high = maxf(high, absf(one.swing)); on += 1 if one.rider == a else 0
	check("Stiffles swings", high > 0.35 and on > 600, "(%.2f radians, on it for %.1f s of 12)" % [high, on / 60.0])
	put(b, Vector3(4, 0.1, 4)); var two = swings.seats[1]; put(b, two.home.origin + Vector3(0, 0.1, -3.0)); b.forced = {"move": Vector3(0, 0, 1)}; await wait(1.2); b.forced = {"move": Vector3.ZERO}; check("Larry runs into the other one, and it swings", absf(two.swing) + absf(two.speed) > 0.05, "(%.2f, %.2f)" % [two.swing, two.speed])
	print("PLAYGROUND %s: %d bad" % ["PASS" if bad == 0 else "FAIL", bad]); quit(1 if bad else 0)
