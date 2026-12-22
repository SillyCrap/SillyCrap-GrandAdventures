extends RefCounted
## What a few hundred thousand years of rain do to a mountain. Water runs downhill, gathers, and cuts deeper the more of it there
## is: that alone makes the branching valleys and sharp spurs that make land look real (the "stream power" law). What's too
## steep to stand slides down and lies at the foot. It's worked out on a coarse grid, which is quick, then drawn on a fine one.
##
##   WEAR.rain(ground, 0.6)      0 as it was .. 1 deeply cut

const ROUNDS := 26


static func rain(g, much: float, seed_ := 0, stands_ := 0.0) -> void:
	if much <= 0.0: return
	var w: int = g.w; var d: int = g.d; var n := w * d; var step: float = g.step; var r := RandomNumberGenerator.new(); r.seed = seed_ + 77
	# It's worked out at scattered points, one to a square, not at the corners: water on a neat grid digs neat, straight valleys.
	var off := PackedVector2Array(); off.resize(n); var h := PackedFloat32Array(); h.resize(n); var hard := PackedFloat32Array(); hard.resize(n); var beds := FastNoiseLite.new(); beds.seed = seed_ + 5; beds.frequency = 0.02
	for k in n:
		off[k] = Vector2(r.randf_range(-0.46, 0.46), r.randf_range(-0.46, 0.46)) * step; var p: Vector2 = g.spot(k) + off[k]
		h[k] = g.read(g.h, p.x, p.y) + r.randf() * 0.05 * step; hard[k] = (0.65 + 0.7 * (beds.get_noise_2d(p.x, p.y) * 0.5 + 0.5)) * r.randf_range(0.8, 1.2)
	var ring := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]; var to := PackedInt32Array(); to.resize(n * 8); to.fill(-1); var gaps := PackedFloat32Array(); gaps.resize(n * 8)
	for j in d:
		for i in w:
			for q in 8:
				var a := i + int(ring[q].x); var b := j + int(ring[q].y)
				if a < 0 or b < 0 or a >= w or b >= d: continue
				var k := j * w + i; var o := b * w + a; to[k * 8 + q] = o; gaps[k * 8 + q] = maxf((Vector2(ring[q]) * step + off[o] - off[k]).length(), step * 0.3)
	var down := PackedInt32Array(); down.resize(n); var gap := PackedFloat32Array(); gap.resize(n); var area := PackedFloat32Array(); area.resize(n); var order := PackedInt64Array(); order.resize(n)
	var lift := h.duplicate(); var cut := 0.034 * much * sqrt(step / 5.0); var stands := stands_ if stands_ > 0.0 else 1.5 + 0.6 * (1.0 - much)
	for turn in ROUNDS:
		for k in n: order[k] = (int((h[k] + 1000.0) * 1000.0) << 24) | k
		order.sort(); area.fill(step * step)
		for k in n:                                                          # which way is down?
			var here := h[k]; var best := 0.0; down[k] = -1; var i := k % w; var j := k / w
			if i == 0 or j == 0 or i == w - 1 or j == d - 1: continue           # (it runs off the edge)
			for q in range(k * 8, k * 8 + 8):
				var fall := (here - h[to[q]]) / gaps[q]
				if fall > best: best = fall; down[k] = to[q]; gap[k] = gaps[q]
		for a in range(n - 1, -1, -1): var k := int(order[a] & 0xFFFFFF); if down[k] >= 0: area[down[k]] += area[k]      # it gathers, from the top down
		for a in n:                                                          # and cuts, from the bottom up
			var k := int(order[a] & 0xFFFFFF); var o := down[k]
			if o < 0:
				var i := k % w; var j := k / w
				if i > 0 and j > 0 and i < w - 1 and j < d - 1:                 # a hollow: it silts up till the water finds a way out
					var lip := INF
					for q in range(k * 8, k * 8 + 8): lip = minf(lip, h[to[q]])
					h[k] = lip + 0.02
				continue
			var f: float = cut * hard[k] * sqrt(area[k]) / gap[k] * 6.0; h[k] = (h[k] + f * h[o]) / (1.0 + f)
		for q in 2:                                                          # too steep to stand: it slides down and lies at the foot
			for a in range(n - 1, -1, -1):
				var k := int(order[a] & 0xFFFFFF); var o := down[k]
				if o < 0: continue
				var over := h[k] - h[o] - stands * hard[k] * gap[k]
				if over > 0.0: h[k] -= over * 0.42; h[o] += over * 0.22
		if turn < ROUNDS - 7:
			for k in n: h[k] += (lift[k] - h[k]) * 0.05                         # (while the mountain's still being pushed up underneath)
	# Back to the grid: each corner takes from the scattered points round it, the nearer the more.
	var flow: PackedFloat32Array = g.layer("flow"); var most := log(float(n)); var out: PackedFloat32Array = g.h; var near := 1.0 / (step * step * 0.30)
	for k in n:
		var sum := 0.0; var y := 0.0; var wet := 0.0; var i := k % w; var j := k / w
		for b in range(maxi(j - 1, 0), mini(j + 2, d)):
			for a in range(maxi(i - 1, 0), mini(i + 2, w)):
				var o := b * w + a; var share := exp(-(Vector2(a - i, b - j) * step + off[o]).length_squared() * near); sum += share; y += share * h[o]; wet += share * area[o]
		out[k] = y / sum; flow[k] = clampf(log(wet / sum / (step * step)) / most * 1.5, 0.0, 1.0)
	g.h = out; g.lies.flow = flow


## The small stuff, once it's on the fine grid: gullies down the slopes, steps along the beds where it's steep, lumps where it's not.
static func weather(g, much: float, seed_ := 0, blocky := 0.5) -> void:
	var fine := FastNoiseLite.new(); fine.seed = seed_ + 21; fine.frequency = 1.0 / 26.0; fine.fractal_octaves = 4; var rib := FastNoiseLite.new(); rib.seed = seed_ + 22; rib.frequency = 1.0 / 15.0; rib.fractal_type = FastNoiseLite.FRACTAL_RIDGED; rib.fractal_octaves = 3
	var bed := FastNoiseLite.new(); bed.seed = seed_ + 23; bed.frequency = 1.0 / 70.0; var was: PackedFloat32Array = g.h.duplicate(); var out: PackedFloat32Array = g.h; var w: int = g.w; var d: int = g.d; var step: float = g.step; var dip := Vector2(cos(seed_ * 1.7), sin(seed_ * 1.7)) * 0.16
	for j in d:
		for i in w:
			var k := j * w + i; var a := was[maxi(k - 1, j * w)] - was[mini(k + 1, j * w + w - 1)]; var b := was[maxi(k - w, i)] - was[mini(k + w, (d - 1) * w + i)]; var slope := Vector2(a, b) / (step * 2.0); var hard := slope.length(); var p: Vector2 = g.spot(k)
			var fall := slope / maxf(hard, 0.001); var along := Vector2(p.dot(fall) * 0.30, p.dot(fall.orthogonal())); var how := smoothstep(0.25, 1.1, hard)
			var y := was[k] + fine.get_noise_2d(p.x, p.y) * (0.6 + 1.6 * how) * much + rib.get_noise_2d(along.x + bed.get_noise_2d(p.x, p.y) * 30.0, along.y) * 2.4 * how * much
			if blocky > 0.0 and how > 0.0:                                      # beds: ledges and faces, tilted, no two the same height
				var tall := 5.0 + 3.0 * bed.get_noise_2d(p.x + 900.0, p.y); var lean := y + p.dot(dip) + 4.0 * bed.get_noise_2d(p.x, p.y - 400.0); var s := lean / tall; var part := s - floorf(s)
				y += (smoothstep(0.30, 0.78, part) - part) * tall * 0.75 * how * blocky
			out[k] = y
	g.h = out
