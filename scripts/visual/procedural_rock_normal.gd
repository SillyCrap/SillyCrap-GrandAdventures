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


# Wrapped cell IDs let neighboring tiles share every chip and break.
static func _chiseled_height(uv: Vector2, seed: int) -> float:
	return _chiseled_fields(uv, seed).x


# Ranges: height, cavity fraction, underlying mineral field.
static func _chiseled_fields(uv: Vector2, seed: int) -> Vector3:
	var macro := _tile_noise(uv, Vector2i(5, 7), seed + 19)
	var terrace := _tile_noise(uv, Vector2i(11, 13), seed + 24)
	var bend := _tile_noise(uv, Vector2i(7, 9), seed + 31)
	# Nearly horizontal bedding; shear twists it without breaking the repeat.
	var v := (uv.y + uv.x) * 7.0 + (bend - .50) * .77 + (macro - .5) * .27
	var bed_index := floori(v)
	var bid := posmod(bed_index, 7)
	var vf := fposmod(v, 1.0)
	var ledge := 1.0 - smoothstep(.017, .116, vf)
	var inset := 1.0 - smoothstep(.022, .095, 1.0 - vf)
	var bed_open := smoothstep(.24, .69, _tile_noise(uv, Vector2i(9, 6), seed + 25))
	var band_height := (_rand(0, bid, seed + 24) - .48) * .023
	var next_height := (_rand(0, (bid + 1) % 7, seed + 24) - .48) * .023
	var bed := lerpf(band_height, next_height, smoothstep(.90, 1.0, vf))
	bed -= (ledge * .019 + inset * .007) * bed_open
	# Stagger the steep joints from bed to bed. Fade them out at the bed
	# boundaries so the stagger doesn't introduce a rectangular seam.
	var shift := (_rand(bid, 1, seed + 45) - .5) * .82
	var u := (uv.x - uv.y) * 5.0 + shift + (terrace - .5) * .67
	var xid := posmod(floori(u), 5)
	var uf := fposmod(u, 1.0)
	var along_bed := smoothstep(.04, .24, vf) * (1.0 - smoothstep(.77, .98, vf))
	var broken := smoothstep(.22, .69, _tile_noise(uv, Vector2i(13, 11), seed + 47))
	var bevel := (1.0 - smoothstep(.009, .106, uf)) * .027
	bevel += (1.0 - smoothstep(.015, .087, 1.0 - uf)) * .012
	var tooth := (_rand(xid, bid, seed + 65) - .5) * .025
	var next_tooth := (_rand((xid + 1) % 5, bid, seed + 65) - .5) * .025
	var ledge_chip := lerpf(tooth, next_tooth, smoothstep(.90, 1.0, uf))
	var joints := (ledge_chip - bevel * broken) * along_bed
	# Add chips on shoulders, not uniform high-frequency bumps everywhere.
	var flake := _tile_noise(Vector2(uv.x + uv.y, uv.y), Vector2i(27, 39), seed + 6)
	var chips := maxf(flake - .54, 0.0) * (.016 + .029 * maxf(ledge, bevel * 28.0))
	var cavity := clampf((ledge * .74 + inset * .23) * bed_open
		+ bevel * 21.0 * broken * along_bed, 0.0, 1.0)
	return Vector3(bed + joints + chips + .017 * macro + .011 * terrace, cavity,
		macro * .64 + terrace * .36)


static func bake_albedo(size: int = 512, seed: int = 28107) -> Image:
	assert(size >= 128 and size <= 1024 and (size & (size - 1)) == 0)
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var uv := Vector2(x + .5, y + .5) / float(size)
			var fields := _chiseled_fields(uv, seed)
			var grain := _tile_noise(uv, Vector2i(39, 47), seed + 72)
			var mineral := smoothstep(.17, .83, fields.z)
			var base := Color("#737b80").lerp(Color("#a09585"), mineral)
			var tone := (.88 + .23 * grain) * (1.0 - fields.y * .22)
			img.set_pixel(x, y, Color(base.r * tone, base.g * tone, base.b * tone))
	return img


static func bake(size: int = 512, seed: int = 28107, chiseled: bool = false) -> Image:
	assert(size >= 128 and size <= 1024 and (size & (size - 1)) == 0)
	var elevation := PackedFloat32Array()
	elevation.resize(size * size)
	for y in size:
		for x in size:
			var uv := Vector2(x + .5, y + .5) / float(size)
			elevation[y * size + x] = _chiseled_height(uv, seed) if chiseled else height(uv, seed)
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
			var g := Vector2(-dx, dv) * slope_scale
			if chiseled:
				g = g.limit_length(2.15)
			var n := Vector3(g.x, g.y, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * .5 + .5, n.y * .5 + .5, n.z * .5 + .5))
	return img
