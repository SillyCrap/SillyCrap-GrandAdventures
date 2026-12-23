extends RefCounted
## Ivy, hanging down a rock face, or across a gap in one: it lies on whatever's behind it, and where there's nothing it hangs free,
## swings in the wind and lets you push through (every strand by itself: ivy_life.gd).
##   Ivy.hang("a name for this one", tops, face, {"foot": func(p) -> y of the ground there})      returns the node; everything's in the world's metres
##     tops   where each strand starts (PackedVector3Array)
##     face   func(p: Vector3) -> Vector3: the rock's surface at that height behind (or in front of) [p]; far behind it if there's none
##     more   "out" (Vector3.RIGHT) which way it faces · "snow" 0.1 · "leaf" 0.26 how big · "thick" 1.0 how many · "gap" how far short of the ground (a pair)

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const LIFE := preload("res://scripts/props/ivy_life.gd")


static func hang(name: String, tops: PackedVector3Array, face: Callable, more := {}) -> Node3D:
	var from := tops[tops.size() / 2]
	var root := MAKER.own("ivy " + name + str(hash(tops)), {"style": "house", "snow": more.get("snow", 0.1), "seed": hash(name) % 1000, "moss": 0.4}, func(s, r, _look, _p): _draw(s, r, tops, face, more, from), more.get("far", 60.0))
	root.name = "Ivy"; root.position = from; var those := []; var its: Dictionary = root.get_meta("sockets", {})
	for i in LIFE.MOST:
		if not its.has("strand %d" % i): break
		those.append([its["strand %d" % i], its["strand %d end" % i].x])
	LIFE.on(root, those); return root


static func _draw(s, r: RandomNumberGenerator, tops: PackedVector3Array, face: Callable, more: Dictionary, from: Vector3) -> void:
	var out: Vector3 = more.get("out", Vector3.RIGHT); var big: float = more.get("leaf", 0.26); var thick: float = more.get("thick", 1.0); var gap: Vector2 = more.get("gap", Vector2(0.05, 0.6)); var foot: Callable = more.get("foot", Callable()); s.open = true
	var free_ones := 0
	for n in tops.size():
		if s.low and n % 3: continue
		var top := tops[n]; var low: float = (foot.call(top) if foot.is_valid() else top.y - 4.0) + r.randf_range(gap.x, gap.y); var long := top.y - low; if long < 0.4: continue
		var bits := maxi(2, ceili(long / (0.45 if not s.low else 1.2))); var pts := PackedVector3Array(); var free := 0.0; var at := top; var sway: float = r.randf() * TAU; var loose := PackedFloat32Array()
		for i in bits + 1:
			var y := top.y - long * i / bits; at.y = y; var wall: Vector3 = face.call(at); var behind := (at - wall).dot(out)          # how far the rock is behind it
			if behind < -0.7 and i > 0: break                                                                                   # (there's a ledge coming: far enough)
			if behind < 0.10: at += out * (0.10 - behind); free = 0.0
			elif behind < 0.8 and free < 0.5: at -= out * minf(behind - 0.10, 0.35)                                             # (it goes back in under with the rock, if it can)
			else: free += long / bits
			loose.append(free); pts.append(at - from + out.cross(Vector3.UP) * 0.10 * sin(i * 0.9 + sway) + out * 0.03 * sin(i * 1.7 + sway))
		if pts.size() < 3: continue
		long *= float(pts.size() - 1) / bits; bits = pts.size() - 1; var hung := loose[bits] > 0.8
		var mine: bool = hung and not s.low and free_ones < LIFE.MOST
		var from_ := 0
		if mine:                                                                                                            # (this one's a rope, from where it leaves the rock)
			while from_ < bits - 1 and loose[from_ + 1] < 0.02: from_ += 1
			s.socket("strand %d" % free_ones, pts[from_]); s.socket("strand %d end" % free_ones, Vector3(pts[from_].y - pts[bits].y, 0, 0)); free_ones += 1; s._id = free_ones; s.hang(pts[from_].y, 0.0, 1.0 / maxf(pts[from_].y - pts[bits].y, 0.3))
		elif hung: s.hang(pts[0].y, 0.0, 0.16)
		s.tube(pts, 0.013 if not s.low else 0.03, "bark", 3)
		if not hung: s.hang(pts[0].y, 0.0, 0.0)                                                                             # (it lies on the rock: only its leaves move)
		var leaves := int(long * (11.0 if not s.low else 1.8) * thick)
		for i in leaves:
			var t: float = (i + r.randf()) / leaves * bits; var k := mini(int(t), bits - 1); var here := pts[k].lerp(pts[k + 1], t - k); var a: float = r.randf_range(-1.3, 1.3); var way := out * cos(a) * 0.55 + out.cross(Vector3.UP) * sin(a) + Vector3(0, r.randf_range(-1.1, -0.2), 0); var size: float = big * r.randf_range(0.65, 1.3) * (1.0 if not s.low else 2.0)
			if mine: s.hang(0.0, clampf((pts[from_].y - here.y) / maxf(pts[from_].y - pts[bits].y, 0.3), 0.0, 1.1), 0.0)      # (a leaf goes all in one piece)
			s.leaf(here, here + way.normalized() * size, size * 0.80, ["leaf_dark", "leaf", "leaf_dark", "moss", "leaf_dark", "leaf2", "leaf"][(i + n) % 7])
		s.unhang(); s._id = 0
