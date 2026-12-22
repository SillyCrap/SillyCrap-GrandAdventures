extends SceneTree
## Heaps of snow: none of it's lost, it can't stand too steep, you plough through it slower than bare ground, you can stand on a deep one,
## it fills in again; snowballs grow as they roll and break when they hit a wall.
##   godot --headless --path . --script res://tests/snow_heap_qa.gd

class Walker extends CharacterBody3D:
	var body_h := 1.2
	var go := Vector3.ZERO
	func _physics_process(dt: float) -> void: velocity.x = go.x * get_meta(&"snowed", 1.0); velocity.z = go.z * get_meta(&"snowed", 1.0); velocity.y -= 20.0 * dt; move_and_slide()

var bad := 0

func check(what: String, good: bool, more := "") -> void:
	print("  ok   " if good else "  BAD  ", what, "" if more == "" else "  (%s)" % more); if not good: bad += 1

func _initialize() -> void: _go.call_deferred()

func _wait(n: int) -> void: for i in n: await physics_frame

func _walker(at: Vector3, world: Node3D) -> Walker:
	var p := Walker.new(); var s := CollisionShape3D.new(); s.shape = CapsuleShape3D.new(); s.shape.radius = 0.25; s.shape.height = 1.2; s.position.y = 0.6; p.add_child(s); p.add_to_group("pet"); p.position = at; world.add_child(p); return p

func _steepest(q) -> float:
	var most := 0.0
	for j in range(2, q.long - 2): for i in range(2, q.wide - 2): var k: int = j * q.wide + i; most = maxf(most, maxf(absf(q.h[k] - q.h[k + 1]), absf(q.h[k] - q.h[k + q.wide])) / q.CELL)
	return most

func _go() -> void:
	var N = load("res://scripts/snow/snow.gd"); var world := Node3D.new(); root.add_child(world); var floor_ := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); floor_.add_child(c); world.add_child(floor_)
	var bank = N.bank({"size": Vector2(8, 2.4), "high": 0.6, "seed": 2}); world.add_child(bank); var had: float = bank.much(); check("a bank has snow in it", had > 2.0 and not bank.firm, "%.2f cubic metres" % had)
	var p := _walker(Vector3(-5.2, 0.1, 0), world); var bare := _walker(Vector3(-5.2, 0.1, 8), world); p.go = Vector3(3, 0, 0); bare.go = p.go; await _wait(100)
	check("you plough through, slower", p.position.x < bare.position.x - 0.8 and p.position.x > -4.0, "%.1f m against %.1f" % [p.position.x + 5.2, bare.position.x + 5.2]); check("and leave a way through", bank.depth(Vector3(p.position.x - 0.8, 0, 0)) < 0.35, "%.2f m deep behind" % bank.depth(Vector3(p.position.x - 0.8, 0, 0)))
	p.go = Vector3.ZERO; p.position = Vector3(0, 0.1, 20); await _wait(60); check("none of it's lost", absf(bank.much() - had) < had * 0.01, "%.3f before, %.3f after" % [had, bank.much()]); check("and it's settled", bank.busy.size == Vector2i.ZERO)
	bank.pour(Vector3(2, 1, 0), 0.8, 0.3); await _wait(120); check("tipped-on snow slumps till it can stand", _steepest(bank) < 1.75, "%.2f" % _steepest(bank)); check("and it's all there", absf(bank.much() - had - 0.8) < 0.03)
	bank.regrow = 1.0; for i in 40: bank._settle(0.1)
	var off := 0.0; for k in bank.h.size(): off = maxf(off, absf(bank.h[k] - bank.first[k]))
	check("in time it's as it was", off < 0.02, "%.3f" % off)
	var hill = N.heap({"radius": 1.8, "high": 1.6, "at": Vector3(30, 0, 0)}); world.add_child(hill); await _wait(3); p.position = Vector3(30, 3.2, 0); await _wait(120); var stood := p.position.y; await _wait(60); check("you can stand on a deep one", hill.firm and stood > 0.8 and absf(p.position.y - stood) < 0.05, "%.2f m up, then %.2f" % [stood, p.position.y])
	var fell = N.fall(world, Vector3(-30, 5, 0), 0.4); await _wait(60); check("snow that comes down lies in a heap", fell != null and absf(fell.much() - 0.4) < 0.05 and fell.depth(Vector3(-30, 0, 0)) > 0.2, "%.2f" % fell.much()); var again = N.fall(world, Vector3(-30, 5, 0), 0.2); check("more goes on the same one", again == fell)
	var field = N.bank({"size": Vector2(14, 5), "high": 0.35, "at": Vector3(0, 0, -30)}); world.add_child(field); var ball = N.ball(Vector3(-6, 0.6, -30), 0.22, Vector3(6, 0, 0)); world.add_child(ball)
	for i in 90: await physics_frame; if is_instance_valid(ball): ball.linear_velocity.x = 5.0
	check("a snowball grows as it rolls", is_instance_valid(ball) and ball.size > 0.27, "%.2f" % (ball.size if is_instance_valid(ball) else 0.0))
	var wall := StaticBody3D.new(); var b := CollisionShape3D.new(); b.shape = BoxShape3D.new(); b.shape.size = Vector3(1, 6, 6); wall.add_child(b); wall.position = Vector3(60, 0, 0); world.add_child(wall); var dart = N.ball(Vector3(55, 1.5, 0), 0.2, Vector3(14, 1, 0)); world.add_child(dart); await _wait(60); check("and goes to bits on a wall", not is_instance_valid(dart))
	print("SNOW ", "PASS" if bad == 0 else "%d BAD" % bad); quit(bad)
