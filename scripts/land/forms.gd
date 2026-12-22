extends RefCounted
## The first rough shape of a land, before water's been at it. Each is a function from a spot to a height of about 0..1, and gets
## multiplied by how high the order says. [p] is metres from the middle; [half] half the land's size; [n] three kinds of noise.
##
##   FORMS.register("mesa", func(p, half, n): return smoothstep(0.7, 0.6, p.length() / half.x))

static var _all := {}
## How each one wears: "stands" is how steep its rock can be before it comes down, "rain" how much of the order's rain it gets.
static var wears := {"pillars": {"stands": 6.5, "rain": 0.35}, "cliff": {"stands": 4.5, "rain": 0.6}, "plateau": {"stands": 4.0, "rain": 0.7}, "peaks": {"stands": 2.2}, "range": {"stands": 2.2}}


static func register(name: String, how: Callable) -> void: _start(); _all[name] = how
static func names() -> Array: _start(); return _all.keys()


static func of(name: String) -> Callable:
	_start()
	if not _all.has(name): push_warning("Land: no form called %s; there's %s" % [name, ", ".join(_all.keys())]); return _all.hills
	return _all[name]


## The noises: broad, ridged (sharp crests), and cells (blocks and columns). They wander, so nothing lines up with the grid.
class Noises:
	var broad := FastNoiseLite.new(); var crest := FastNoiseLite.new(); var cell := FastNoiseLite.new(); var bend := FastNoiseLite.new(); var size := 100.0
	func _init(seed_: int, size_: float) -> void:
		size = size_
		for q in [[broad, 1.6, 4], [crest, 1.35, 5], [bend, 1.1, 2]]: q[0].seed = seed_ + q[2]; q[0].frequency = q[1] / size; q[0].fractal_octaves = q[2]; q[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		crest.fractal_type = FastNoiseLite.FRACTAL_RIDGED; crest.fractal_gain = 0.48; crest.fractal_weighted_strength = 0.35
		cell.seed = seed_ + 9; cell.noise_type = FastNoiseLite.TYPE_CELLULAR; cell.frequency = 1.0 / 34.0; cell.fractal_type = FastNoiseLite.FRACTAL_NONE; cell.cellular_jitter = 0.9
	func warp(p: Vector2, much: float) -> Vector2: return p + Vector2(bend.get_noise_2d(p.x, p.y), bend.get_noise_2d(p.y + 517.0, p.x - 233.0)) * much
	func soft(p: Vector2) -> float: return broad.get_noise_2d(p.x, p.y) * 0.5 + 0.5
	func ridge(p: Vector2) -> float: return clampf(crest.get_noise_2d(p.x, p.y) * 0.5 + 0.5, 0.0, 1.0)
	## 0 at the cracks between blocks, 1 in the middle of one; and a number that's its own.
	func block(p: Vector2) -> Vector2:
		cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB; var edge := cell.get_noise_2d(p.x, p.y) + 1.0
		cell.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE; return Vector2(clampf(edge * 1.5, 0.0, 1.0), cell.get_noise_2d(p.x, p.y) * 0.5 + 0.5)


static func _start() -> void:
	if not _all.is_empty(): return
	_all = {
		"hills": func(p, _half, n): return 0.10 + 0.55 * n.soft(n.warp(p, n.size * 0.15)) + 0.18 * n.ridge(p * 0.8),
		"peaks": func(p, half, n):
			var q: Vector2 = n.warp(p, n.size * 0.18); var out: float = 1.0 - smoothstep(0.35, 1.05, p.length() / minf(half.x, half.y))
			return (0.20 + 0.80 * pow(n.ridge(q), 1.15)) * lerpf(0.30, 1.0, out) * (0.55 + 0.65 * n.soft(p)),
		"range": func(p, half, n):                                             # a long crest from one side to the other
			var q: Vector2 = n.warp(p, n.size * 0.16); var off: float = absf(q.y) / half.y
			return (1.0 - smoothstep(0.0, 0.95, off + 0.45 * (n.soft(p * 1.4) - 0.5))) * (0.30 + 0.75 * n.ridge(q * Vector2(1.0, 0.7))) + 0.16 * n.soft(p),
		"pillars": func(p, half, n):                                           # Huangshan, Zhangjiajie: a massif split along its cracks into columns
			var q: Vector2 = n.warp(p, 14.0); var b: Vector2 = n.block(q * Vector2(1.0, 1.25)); var mass: float = (1.0 - smoothstep(0.30, 1.0, p.length() / minf(half.x, half.y))) * (0.55 + 0.6 * n.soft(p))
			var stands: float = smoothstep(0.10, 0.34, b.x) * smoothstep(0.18, 0.42, mass + 0.35 * (b.y - 0.5))
			return 0.18 * n.soft(q) + 0.28 * mass + stands * (0.22 + 0.42 * b.y) * (0.6 + 0.6 * mass),
		"valley": func(p, half, n):                                            # two flanks and a floor, running along z
			var q: Vector2 = n.warp(p, n.size * 0.10); var off: float = absf(q.x) / half.x
			return 0.04 + 0.05 * n.soft(p) + smoothstep(0.14, 0.95, off + 0.30 * (n.soft(q * 1.5) - 0.5)) * (0.25 + 0.80 * n.ridge(q)),
		"plateau": func(p, half, n):
			var q: Vector2 = n.warp(p, n.size * 0.12); var off: float = q.length() / minf(half.x, half.y)
			return 0.12 * n.soft(p) + 0.70 * smoothstep(0.80, 0.58, off + 0.34 * (n.ridge(q) - 0.5)) + 0.10 * n.soft(p * 2.0),
		"cliff": func(p, half, n):                                             # high ground at the back (-z), low in front
			var q: Vector2 = n.warp(p, n.size * 0.12); var line: float = q.y / half.y + 0.55 * (n.soft(q * Vector2(1.5, 0.6)) - 0.5) + 0.20 * (n.ridge(q * 1.4) - 0.5)
			return 0.10 * n.soft(p) + (0.42 + 0.30 * n.soft(q * 1.3)) * smoothstep(0.12, -0.10, line) + 0.34 * smoothstep(-0.05, -0.9, line) * n.ridge(q),
		"volcano": func(p, half, n):
			var q: Vector2 = n.warp(p, n.size * 0.06); var off: float = q.length() / minf(half.x, half.y); var cone: float = pow(maxf(1.0 - off, 0.0), 1.5)
			return maxf(0.05 * n.soft(p), cone * (0.95 + 0.12 * n.ridge(q)) - 0.55 * smoothstep(0.17, 0.05, off)),
		"flat": func(p, _half, n): return 0.10 * n.soft(p),
	}
