extends RefCounted
## A low dock for whoever comes home by swimming: a slip of boards running down under the honey (or the water), cleats across it for
## webbed feet, a float to flop onto, posts to be tied up to by the toe, and a way up to whatever's behind.
##
##   const SWIM := preload("res://scripts/buildings/swim_dock.gd")
##   var d := SWIM.make({"up": 0.8, "seed": 3}); d.position = Vector3(x, honey_level, z); parent.add_child(d)
##
## Its origin is where it joins the shore or the porch, at the level of the honey; +Z is out into it.
##   up    how high the thing it joins is, over the honey, metres (0.7)     wide 2.8    long 2.6 (the flat part)
##   slip  how far under the slip goes, metres (0.85)      side -1, 0, 1   the slip goes off to that side instead of out at the end
##   lamp   true, false      deep   how far down its posts go (1.4)
## No boats: frogs are their own boats (the owner). Its sockets: "slip" (where they come out), "flop" (where they lie), "moor" (where one floats, tied up).

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const LOW := 0.24                                  # how far the float stands out of the honey


static func make(o := {}) -> Node3D:
	var q := {"up": 0.7, "wide": 2.8, "long": 2.6, "slip": 0.85, "side": 0, "lamp": true, "deep": 1.4}
	for k in q: q[k] = o.get(k, q[k])
	var root := MAKER.own("swim dock " + var_to_str(q), {"style": "frog", "seed": o.get("seed", 1), "place": o.get("place", "marsh"), "trade": "honey"}, _draw.bind(q), 80.0); root.name = "SwimDock"; return root


static func _draw(s, r: RandomNumberGenerator, _look: Dictionary, _p, q: Dictionary) -> void:
	var back: float = 0.0 if q.up < LOW + 0.1 else (q.up - LOW) * 2.1; var w: float = q.wide; var end: float = back + q.long; var run: float = (q.slip + LOW) * 2.7
	if back > 0.0: _slope(s, r, Vector3(0, LOW, back), Vector3(0, q.up, 0), w * 0.55, false)                          # down from the porch
	var z: float = back - 0.1; var up := LOW
	while z < end:                                                                  # the float
		var step: float = r.randf_range(0.19, 0.25); s.box(Vector3(w + r.randf_range(-0.12, 0.16), 0.055, step - 0.018), Vector3(r.randf_range(-0.05, 0.05), up - 0.03, z + step * 0.5), ["floor", "floor", "under"][r.randi() % 3], Basis(Vector3.UP, r.randf_range(-0.02, 0.02))); z += step
	s.solid(Vector3(w, 0.22, q.long + 0.1), Vector3(0, up - 0.11, back + q.long * 0.5))
	for x in [-0.36, 0.0, 0.36]: s.tube(PackedVector3Array([Vector3(x * w, up - 0.22, back - 0.05), Vector3(x * w, up - 0.22, end + 0.05)]), 0.16, "bark", 9)
	var from := Vector3(0, up, end - 0.05); var way := Vector3(0, 0, 1)                    # and the slip
	if q.side != 0: from = Vector3(q.side * (w * 0.5 - 0.05), up, back + q.long * 0.5); way = Vector3(q.side, 0, 0)
	_slope(s, r, from + way * run - Vector3(0, q.slip + LOW, 0), from, w * 0.72 if q.side == 0 else q.long * 0.8, true); s.socket("slip", from + way * run * 0.75 - Vector3(0, (q.slip + LOW) * 0.75, 0)); s.socket("flop", Vector3(0, up, back + q.long * 0.5)); s.socket("moor", Vector3(-w * 0.5 - 1.5, 0, back + q.long * 0.4))
	var n := 0
	for x in [-1.0, 1.0]:                                                           # posts, with somebody's rope on
		for at_: float in [back + 0.2, end - 0.15]:
			var high: float = [0.75, 1.0, 0.62, 2.35 if q.lamp else 0.9][n]; var foot := Vector3(x * (w * 0.5 + 0.08), -q.deep, at_); var top := foot + Vector3(r.randf_range(-0.06, 0.06), q.deep + high, r.randf_range(-0.06, 0.06)); n += 1
			s.tube(PackedVector3Array([foot, foot.lerp(top, 0.55) + Vector3(0.02, 0, 0), top]), PackedFloat32Array([0.13, 0.115, 0.10]), "bark", 9); s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.075, 0.03), Vector2(0, 0.045)]), top, "wood", 9); s.solid(Vector3(0.22, high + 0.3, 0.22), Vector3(foot.x, high * 0.5, foot.z))
			var coil := PackedVector3Array(); for a in 15: coil.append(foot.lerp(top, (q.deep + minf(high, 1.0) * 0.72) / (q.deep + high)) + Vector3(cos(a * 1.1), 0, sin(a * 1.1)) * 0.125 + Vector3.UP * (a - 7) * 0.013)
			s.tube(coil, 0.018, "rope", 5)
			if high > 2.0:
				var was: Transform3D = s.at; s.beam(top - Vector3(0.10, 0.12, 0), top + Vector3(-0.50, 0.02, 0), 0.06, 0.06, "wood"); s.at = was * Transform3D(Basis.IDENTITY, top + Vector3(-0.46, 0.0, 0)); load("res://scripts/buildings/frog_hut.gd")._paper_lamp(s, "eye"); s.at = was; s.lamp(top + Vector3(-0.46, -0.45, 0))
	if s.low: return
	for k in 4:                                                                     # honey they've dragged up with them
		var at := Vector3(r.randf_range(-0.32, 0.32) * w, up + 0.002, back + q.long * r.randf_range(0.25, 0.95)); var big: float = r.randf_range(0.14, 0.34); _smear(s, r, at, big)
	if q.side == 0:
		for x in [-1.0, 1.0]:                                                       # a rope to haul yourself up by
			var a := Vector3(x * (w * 0.5 + 0.08), 0.55, end - 0.15); var b := from + way * run * 0.8 + Vector3(x * w * 0.42, -0.25, 0); var rope := PackedVector3Array(); s.hang(a.y, 0.0, 0.5)
			for i in 11: var t := i / 10.0; rope.append(a.lerp(b, t) - Vector3(0, 0.55 * t * (1.0 - t), 0))
			s.tube(rope, 0.022, "rope", 6); for i in [2, 4, 6]: s.turned(PackedVector2Array([Vector2(0, -0.045), Vector2(0.042, -0.02), Vector2(0.042, 0.02), Vector2(0, 0.045)]), rope[i], "rope", 8)
			s.unhang()


## Boards on a slope from [low] up to [high], with cleats on if feet are wet.
static func _slope(s, r, low: Vector3, high: Vector3, wide: float, cleats: bool) -> void:
	var along := (high - low).normalized(); var side := along.cross(Vector3.UP).normalized(); var up := side.cross(along); var long := low.distance_to(high); s.ramp(low, high, wide)
	var many := maxi(3, int(wide / 0.27))
	for k in many: var x := ((k + 0.5) / many - 0.5) * wide; s.beam(low + side * x - up * 0.03 - along * r.randf_range(0.0, 0.18), high + side * x - up * 0.03 + along * 0.03, wide / many - 0.02, 0.05, ["floor", "floor", "under"][r.randi() % 3])
	for k in [-0.4, 0.4]: s.tube(PackedVector3Array([low + side * k * wide - up * 0.13, high + side * k * wide - up * 0.13]), 0.075, "bark", 7)
	if cleats: for k in int(long / 0.34): s.beam(low + along * (0.15 + 0.34 * k) - side * wide * 0.46 + up * 0.012, low + along * (0.15 + 0.34 * k + r.randf_range(-0.02, 0.02)) + side * wide * 0.46 + up * 0.012, 0.055, 0.035, "wood")


static func _smear(s, r, at: Vector3, big: float) -> void:
	var rows := []; var n := 16; var turn: float = r.randf() * 6.0
	for j in [1.0, 0.8, 0.45, 0.0]:
		var line := PackedVector3Array()
		for i in n + 1: var a := TAU * i / n; var out: float = big * j * (0.8 + 0.22 * sin(a * 2.0 + turn) + 0.12 * sin(a * 5.0 + turn * 2.0)); line.append(at + Vector3(sin(a) * out, 0.022 * sqrt(1.0 - j * j) - 0.002, cos(a) * out * 1.5))
		rows.append(line)
	s.sheet(rows, "honey_lit")
