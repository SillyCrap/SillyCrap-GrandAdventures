extends RefCounted
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
static func old_look(land) -> Dictionary:
	if land.has_meta("maps"): return land.get_meta("maps")
	var g = land.g; var w: int = g.w; var d: int = g.d; var h: PackedFloat32Array = g.h; var step: float = g.step; var out := {}; var lo := INF; var hi := -INF; var wet: PackedFloat32Array = g.layer("wet"); var road: PackedFloat32Array = g.layer("road")
	for n in ["steep", "foot", "brink", "shore", "side", "high", "clump", "shade"]: var a := PackedFloat32Array(); a.resize(w * d); out[n] = a
	for v in h: lo = minf(lo, v); hi = maxf(hi, v)
	var steep: PackedFloat32Array = out.steep; var foot: PackedFloat32Array = out.foot; var brink: PackedFloat32Array = out.brink; var shore: PackedFloat32Array = out.shore; var side: PackedFloat32Array = out.side; var high: PackedFloat32Array = out.high; var clump: PackedFloat32Array = out.clump; var shade: PackedFloat32Array = out.shade; var reach := maxi(2, roundi(5.0 / step)); var tall := maxf(hi - lo, 1.0)
	for j in d:
		for i in w:
			var k := j * w + i; var x: float = g.from.x + i * step; var z: float = g.from.y + j * step; var y := h[k]; steep[k] = Vector2(h[j * w + mini(i + 1, w - 1)] - h[j * w + maxi(i - 1, 0)], h[mini(j + 1, d - 1) * w + i] - h[maxi(j - 1, 0) * w + i]).length() / (step * 2.0)
			var up := 0.0; var down := 0.0; var sum := 0.0; var most_wet := 0.0; var most_road := 0.0
			for q in DIRS:
				var e := clampi(j + q.y * reach, 0, d - 1) * w + clampi(i + q.x * reach, 0, w - 1); var rise := (h[e] - y) / (reach * step); up = maxf(up, rise); down = maxf(down, -rise); sum += rise; var e2 := clampi(j + q.y * (reach - 1), 0, d - 1) * w + clampi(i + q.x * (reach - 1), 0, w - 1); most_wet = maxf(most_wet, maxf(wet[e] * 0.7, wet[e2])); most_road = maxf(most_road, maxf(road[e] * 0.8, road[e2]))
			foot[k] = clampf(up * 0.9 - 0.2, 0.0, 1.0); brink[k] = clampf(down * 1.1 - 0.45, 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.1, steep[k])); shore[k] = clampf(most_wet * 1.25 - 0.15, 0.0, 1.0) * (1.0 - smoothstep(0.75, 0.95, wet[k])); side[k] = most_road * (1.0 - smoothstep(0.03, 0.2, road[k])); high[k] = (y - lo) / tall; shade[k] = clampf(sum * 0.35, 0.0, 1.0)
			clump[k] = 0.5 + 0.62 * land.noise.get_noise_2d(x * 1.1 + 311.0, z * 1.1 - 97.0)
	out["sheer"] = steep                     # (the same again, for things that like it steep, but not a wall: they'd only be stuck on it)
	land.set_meta("maps", out); return out



static func old_woods(land) -> PackedFloat32Array:
	var g = land.g; var w: int = g.w; var d: int = g.d; var h: PackedFloat32Array = g.h; var step: float = g.step; var out := PackedFloat32Array(); out.resize(w * d); var reach := maxi(2, roundi(18.0 / step))
	for j in d:
		for i in w:
			var k := j * w + i; var x: float = g.from.x + i * step; var z: float = g.from.y + j * step; var sum := 0.0
			for q in DIRS: sum += h[clampi(j + q.y * reach, 0, d - 1) * w + clampi(i + q.x * reach, 0, w - 1)] - h[k]
			out[k] = 0.5 + 0.55 * land.noise.get_noise_2d(x * 0.33 - 71.0, z * 0.33 + 19.0) + 0.22 * land.noise.get_noise_2d(x * 1.9 + 7.0, z * 1.9 - 43.0) - clampf(sum / (8.0 * reach * step) * 1.1, -0.18, 0.35)
	return out



