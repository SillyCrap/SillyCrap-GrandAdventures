extends RefCounted
## A town's streets, all in one go: level across, a little higher in the middle, and what's beside them is dug or filled to suit. Where two of them meet they agree on something in between.
## (A "road" finds its own way over a hill and has things standing along it. A street goes exactly where it's told and somebody sweeps it.)
##
##   {"add": "streets", "ways": [[line, half as wide], ...], "lanes": [[line, half as wide(, how trodden: 0 = nobody can tell)], ...]}
##     line    [Vector3, ...]: where it goes, and how high it is there, in the world's metres
##     lanes   the narrow ones, for whatever hasn't room beside it: level across and no wider than they have to be


static func features() -> Dictionary: return {"streets": [streets, 45]}


static func streets(land, f: Dictionary) -> void:
	var g = land.g; var road: PackedFloat32Array = g.layer("road"); var kept: PackedFloat32Array = g.layer("kept"); var green: PackedFloat32Array = g.layer("green"); var wet: PackedFloat32Array = g.layer("wet"); var ways: Array = f.get("ways", []); var boxes := ways.map(func(q): return box(q[0]).grow(q[1] + 4.0))
	for k in g.h.size():
		var p: Vector2 = g.spot(k); var near := INF; var y := 0.0; var half := 0.0; var on := 0.0; var sum := 0.0
		for i in ways.size():
			if not boxes[i].has_point(p): continue
			var by := beside(ways[i][0], p); var off: float = by.x - ways[i][1]; if off < near: near = off; half = ways[i][1]; on = by.x
			if off < 1.5: var much := smoothstep(1.5, -1.0, off) + 0.001; y += by.y * much; sum += much
		if sum <= 0.0 or wet[k] > 0.9: continue
		y /= sum; var t := maxf(near - 0.3, 0.0); road[k] = maxf(road[k], smoothstep(0.5, -0.5, near)); kept[k] = maxf(kept[k], smoothstep(1.4, 0.5, near)); if near < 0.0: green[k] = 0.0
		g.h[k] = y + 0.06 * maxf(1.0 - on / half, 0.0) if t <= 0.0 else lerpf(clampf(g.h[k], y - 4.0 * t, y + 4.0 * t), g.h[k], smoothstep(0.8, 1.5, near))
	for way: Array in f.get("lanes", []):
		var line: Array = way[0]; var half: float = way[1]; var seen: float = way[2] if way.size() > 2 else 1.0; var about := box(line).grow(half + 2.5)
		for k in g.h.size():
			var p: Vector2 = g.spot(k); if not about.has_point(p): continue
			var by := beside(line, p); var off: float = by.x - half; if off < 0.6: g.h[k] = lerpf(by.y, g.h[k], smoothstep(-0.1, 0.6, off))
			kept[k] = maxf(kept[k], smoothstep(1.0, 0.0, off) * seen); road[k] = maxf(road[k], smoothstep(0.4, -0.4, off) * seen)


## How far it is from here to the way, and how high the way is there.
static func beside(line: Array, p: Vector2) -> Vector2:
	var near := INF; var y := 0.0
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z); var b := Vector2(line[i + 1].x, line[i + 1].z); var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0); var d := p.distance_squared_to(a.lerp(b, t)); if d < near: near = d; y = lerpf(line[i].y, line[i + 1].y, t)
	return Vector2(sqrt(near), y)


static func box(line: Array) -> Rect2:
	var out := Rect2(line[0].x, line[0].z, 0, 0); for q in line: out = out.expand(Vector2(q.x, q.z))
	return out
