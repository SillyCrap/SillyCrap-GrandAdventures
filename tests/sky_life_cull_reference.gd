extends "res://scripts/sky_life.gd"
## Scope reference: original _step loop preserved verbatim. Inherited build
## is identical; this override leaves the original coarse custom AABB.
func _step(dt: float) -> void:
	t += dt
	var k := 0
	for f in flocks:
		f.a += f.speed * dt
		var lead := _loop(f, f.a)
		var ahead := _loop(f, f.a + signf(f.speed) * 0.02)
		var fwd := (ahead - lead).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var bank := -signf(f.speed) * 0.25                               # leaning into the turn
		for i in f.n:
			var row: int = (i + 1) / 2
			var side: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			var at: Vector3 = lead - fwd * row * 2.6 + right * side * row * 2.2
			at.y += sin(t * 0.7 + i * 1.3) * 0.4 - row * 0.3
			var b := Basis.looking_at(fwd, Vector3.UP).rotated(fwd, bank)
			var size := 0.0 if k == out_k else 2.2
			penguins.multimesh.set_instance_transform(k, Transform3D(b.scaled(Vector3.ONE * size), at))
			if birds.size() <= k:
				birds.append(at)
			birds[k] = at
			k += 1
	_straggler(dt)
	var w = get_node_or_null("/root/Wind") if is_inside_tree() else null
	var drift := Vector3(1.2, 0, 0.4)
	if w != null:
		var v: Vector3 = w.at(Vector3(0, 10, 120))
		drift = Vector3(v.x, 0, v.z) * 0.25
	for i in LANTERNS:
		var l: Dictionary = lights[i]
		l.pos += (Vector3(0, l.rise, 0) + drift) * dt
		if l.pos.y > LANTERN_TOP:
			_release(i, -18.0)
			l = lights[i]
		var sway := Vector3(sin(t * 0.9 + l.phase) * 0.35, 0, cos(t * 0.7 + l.phase) * 0.35)
		var fade := clampf((LANTERN_TOP - l.pos.y) / 25.0, 0.0, 1.0)
		var xf := Transform3D(Basis(Vector3(0, 0, 1), sin(t + l.phase) * 0.08).scaled(Vector3.ONE * 1.6), l.pos + sway)
		lanterns.multimesh.set_instance_transform(i, xf)
		lanterns.multimesh.set_instance_custom_data(i, Color(fade, l.phase, 0, 0))



