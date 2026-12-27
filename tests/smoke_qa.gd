extends SceneTree
## Does smoke behave (scripts/props/smoke_plume.gd)?  godot --headless --path . --fixed-fps 60 --script res://tests/smoke_qa.gd
const PLUME := "res://scripts/props/smoke_plume.gd"
var bad := 0


func _initialize() -> void: _go.call_deferred()


func _go() -> void:
	var P = load(PLUME); var wind = root.get_node_or_null("Wind"); if wind: wind.set_process(false); wind.current = Vector3.ZERO
	var world := Node3D.new(); root.add_child(world); var pet := CharacterBody3D.new(); pet.add_to_group("pet"); world.add_child(pet); pet.global_position = Vector3(0, 0, 6)
	# Still air: up it goes, wider and thinner as it climbs.
	var p = P.new().build(Vector3.ZERO, "chimney"); p._r.seed = 4; world.add_child(p); await _wait(120); var hi := _top(p); var c := _middle(p, 2.5, 99.0)
	_say(p._alive > 25, "there's a plume (%d puffs)" % p._alive); _say(hi > 4.0 and Vector2(c.x, c.z).length() < 1.2, "in still air it goes up (%.1f m, %.2f to the side)" % [hi, Vector2(c.x, c.z).length()]); _say(_wide(p, 0.0, 1.0) * 1.8 < _wide(p, 3.0, 99.0), "and swells (%.2f to %.2f)" % [_wide(p, 0.0, 1.0), _wide(p, 3.0, 99.0)])
	# A wind: it leans, more the higher it is.
	# The origin is now a sheltered area. Set the actual test breeze at
	# the chimney to 4 m/s, keeping the same displacement assertion.
	if wind:
		wind.current = Vector3.RIGHT
		var local_speed: float = wind.at(p.global_position).x
		_say(local_speed > 0.0, "wind reaches the test chimney")
		wind.current = Vector3.RIGHT * (4.0/maxf(.001,local_speed))
	await _wait(260); var low := _middle(p, 0.0, 1.0); var high := _middle(p, 1.6, 99.0); _say(high.x > 3.0 and high.x > low.x * 2.0, "the wind leans on it (%.1f m low down, %.1f m high up)" % [low.x, high.x])
	if wind: wind.current = Vector3.ZERO
	p.queue_free()
	# Under a ceiling: it doesn't go through, it spreads.
	var roof := StaticBody3D.new(); var shape := CollisionShape3D.new(); var slab := BoxShape3D.new(); slab.size = Vector3(14, 0.4, 14); shape.shape = slab; roof.add_child(shape); roof.position = Vector3(0, 3.2, 0); world.add_child(roof)
	p = P.new().build(Vector3.ZERO, "chimney"); p._r.seed = 4; p.warm = false; world.add_child(p); await _wait(420); hi = _top(p); _say(hi < 3.3, "it stays under a ceiling at 3 m (%.2f)" % hi); _say(_spread(p) > 1.0, "and spreads along it (%.1f m)" % _spread(p)); roof.free(); p.queue_free()
	# A colour change starts at the bottom.
	p = P.new().build(Vector3.ZERO, "signal"); p._r.seed = 4; world.add_child(p); await _wait(60); p.tint = Color.GREEN; await _wait(75); var green := 0.0; var red := INF; var g := 0; var r := 0
	for i in p._pos.size():
		if p._age[i] == INF: continue
		if p._col[i] == Color.GREEN: green = maxf(green, p._pos[i].y); g += 1
		else: red = minf(red, p._pos[i].y); r += 1
	_say(g > 3 and r > 3 and red > 0.8 and green < 4.5, "new colour comes up from below (green to %.1f m, red from %.1f m)" % [green, red])
	# Somebody runs through it; then a bang.
	await _wait(200); var before := _middle(p, 0.3, 1.6); pet.velocity = Vector3(7, 0, 0)
	for k in 40: pet.global_position = Vector3(-2.3 + k * 7.0 / 60.0, 0.0, 0.0); await physics_frame
	var after := _middle(p, 0.3, 1.6); _say(after.x - before.x > 0.25, "running through it drags it along (%.2f m)" % (after.x - before.x)); pet.velocity = Vector3.ZERO; pet.global_position = Vector3(0, 0, 6); await _wait(150)
	before = _middle(p, 0.5, 3.0); P.disturb(Vector3(0, 1.5, 0), Vector3(0, 0, -8), 2.5, 0.3); await _wait(24); after = _middle(p, 0.5, 3.0); _say(before.z - after.z > 0.4, "a bang shoves it (%.2f m)" % (before.z - after.z))
	# Turned off, it drifts away. Nobody about: nothing to do. A breath's gone when it's gone.
	p.running = false; await _wait(420); _say(p._alive == 0, "turned off, it goes (%d left)" % p._alive); p.running = true; pet.global_position = Vector3(400, 0, 0); await _wait(30); var was: int = p.steps; await _wait(60); _say(p.steps == was, "nobody near: it rests"); pet.global_position = Vector3(0, 0, 6)
	var breath = P.new().build(Vector3(0, 1, 2), "exhale"); world.add_child(breath); await _wait(30); _say(breath._alive > 3, "a breath shows"); await _wait(170); _say(not is_instance_valid(breath), "and clears up after itself")
	print("SMOKE %s: %d problems" % ["FAIL" if bad else "PASS", bad]); quit(1 if bad else 0)


func _wait(n: int) -> void:
	for i in n: await physics_frame


func _top(p) -> float:
	var y := 0.0
	for i in p._pos.size(): if p._age[i] < INF: y = maxf(y, p._pos[i].y)
	return y


func _middle(p, lo: float, hi: float) -> Vector3:
	var s := Vector3.ZERO; var n := 0
	for i in p._pos.size(): if p._age[i] < INF and p._pos[i].y >= lo and p._pos[i].y < hi: s += p._pos[i]; n += 1
	return s / maxi(n, 1)


func _wide(p, lo: float, hi: float) -> float:
	var s := 0.0; var n := 0
	for i in p._pos.size(): if p._age[i] < INF and p._pos[i].y >= lo and p._pos[i].y < hi: s += p._rad[i]; n += 1
	return s / maxi(n, 1)


func _spread(p) -> float:
	var s := 0.0
	for i in p._pos.size(): if p._age[i] < INF: s = maxf(s, Vector2(p._pos[i].x, p._pos[i].z).length())
	return s


func _say(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok" if ok else "NO", what]); if not ok: bad += 1
