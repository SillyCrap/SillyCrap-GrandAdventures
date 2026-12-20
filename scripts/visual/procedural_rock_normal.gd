extends RefCounted
## Offline, seamless rock normal bake for Terrain's existing triplanar slot.
## Use as linear RGB and import as a +Y normal map. No runtime height/noise cost.

static func _rand(x: int, y: int, seed: int) -> float:
	var k := x * 374761393 + y * 668265263 + seed * 1274126177
	k = ((k ^ (k >> 13)) * 1274126177) & 0x7fffffff
	return float((k ^ (k >> 16)) & 65535) / 65535.0


static func _tile_noise(uv: Vector2, period: Vector2i, seed: int) -> float:
	var p := uv * Vector2(period)
	var lo := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(lo)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var x := posmod(lo.x, period.x)
	var y := posmod(lo.y, period.y)
	var nx := (x + 1) % period.x
	var ny := (y + 1) % period.y
	return lerpf(
		lerpf(_rand(x, y, seed), _rand(nx, y, seed), f.x),
		lerpf(_rand(x, ny, seed), _rand(nx, ny, seed), f.x), f.y)


static func height(uv: Vector2, seed: int = 28107) -> float:
	# Off-axis fractures and nearly horizontal bedding with lateral drift.
	# Integer shears keep both axes periodic even after the pattern rotates.
	var body := _tile_noise(uv, Vector2i(5, 6), seed)
	var bend := _tile_noise(uv + Vector2(0.19, 0.47), Vector2i(7, 5), seed + 1)
	var beds := Vector2(uv.x, uv.y + uv.x) + Vector2(0.0, (bend - .5) * .047)
	var breaks := Vector2(uv.x - uv.y, uv.y) + Vector2((body - .5) * .058, 0.0)
	var bed_phase := fposmod(beds.y * 6.0 + .28 * body, 1.0)
	var split_phase := fposmod(breaks.x * 5.0 + .33 * bend, 1.0)
	var recess := 1.0 - smoothstep(.024, .125, minf(bed_phase, 1.0 - bed_phase))
	var split := 1.0 - smoothstep(.021, .106, minf(split_phase, 1.0 - split_phase))
	var bed_weight := smoothstep(.27, .66, _tile_noise(beds, Vector2i(9, 6), seed + 2))
	var split_weight := smoothstep(.35, .73, _tile_noise(breaks, Vector2i(5, 9), seed + 3))
	var face := _tile_noise(beds, Vector2i(18, 29), seed + 4)
	var grit := _tile_noise(breaks, Vector2i(53, 71), seed + 5)
	return .024 * body + .013 * bend + .009 * face + .0024 * grit \
		- .015 * recess * bed_weight - .011 * split * split_weight


static func bake(size: int = 512, seed: int = 28107) -> Image:
	assert(size >= 128 and size <= 1024 and (size & (size - 1)) == 0)
	var elevation := PackedFloat32Array()
	elevation.resize(size * size)
	for y in size:
		for x in size:
			elevation[y * size + x] = height(Vector2(x + .5, y + .5) / float(size), seed)
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var slope_scale := .5 * float(size) * .59
	for y in size:
		var above := ((y + size - 1) % size) * size
		var below := ((y + 1) % size) * size
		for x in size:
			var row := y * size
			var dx := elevation[row + (x + 1) % size] - elevation[row + (x + size - 1) % size]
			var dv := elevation[below + x] - elevation[above + x]
			# Image V goes down; OpenGL normal Y goes up.
			var n := Vector3(-dx * slope_scale, dv * slope_scale, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * .5 + .5, n.y * .5 + .5, n.z * .5 + .5))
	return img
