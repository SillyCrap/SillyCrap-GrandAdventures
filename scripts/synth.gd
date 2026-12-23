extends RefCounted
class_name Synth
## Little sounds made from maths at start-up (no recordings needed): Alf's whistle, his guitar plucks,
## the ram's wind-chime tings, Casey's hiccup and a chick's peep. Cached, so each is made once.

const RATE := 22050
static var _cache := {}


static func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w


## A whistled note (a sine with a wobble and a breathy edge), [hz] at [secs].
static func whistle(hz: float, secs := 0.32) -> AudioStreamWAV:
	var key := "w%d_%d" % [int(hz), int(secs * 100)]
	if _cache.has(key):
		return _cache[key]
	var n := int(RATE * secs)
	var d := PackedFloat32Array(); d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t * 30.0) * minf(1.0, (secs - t) * 12.0)
		var f := hz * (1.0 + 0.012 * sin(t * TAU * 6.0)) * (1.0 + 0.04 * maxf(0.0, 0.06 - t) / 0.06)
		ph += TAU * f / RATE
		d[i] = (sin(ph) * 0.5 + (randf() - 0.5) * 0.03) * env
	_cache[key] = _wav(d)
	return _cache[key]


## Leaves being pushed aside: a run of little dry brushes, each its own length. [which] of four.
static func rustle(which := 0) -> AudioStreamWAV:
	var key := "rustle%d" % which
	if _cache.has(key): return _cache[key]
	var r := RandomNumberGenerator.new(); r.seed = 77 + which; var n := int(RATE * 0.46); var d := PackedFloat32Array(); d.resize(n)
	for b in 11:
		var from := int(r.randf() * 0.30 * RATE); var long := int(r.randf_range(0.03, 0.13) * RATE); var loud := r.randf_range(0.10, 0.34) * (1.0 - 0.6 * from / n); var bright := r.randf_range(0.25, 0.7); var low := 0.0; var lower := 0.0
		for i in long:
			if from + i >= n: break
			var u := float(i) / long; low += (r.randf_range(-1, 1) - low) * bright; lower += (low - lower) * 0.12; d[from + i] += (low - lower) * loud * sin(PI * pow(u, 0.6)) * (0.6 + 0.4 * sin(u * 40.0 * bright))
	_cache[key] = _wav(d)
	return _cache[key]


## A plucked string (Karplus-Strong): a burst of noise round a delay line that dulls as it rings.
static func pluck(hz: float, secs := 1.4) -> AudioStreamWAV:
	var key := "p%d" % int(hz)
	if _cache.has(key):
		return _cache[key]
	var n := int(RATE * secs)
	var period := maxi(2, int(RATE / hz))
	var buf := PackedFloat32Array(); buf.resize(period)
	for i in period:
		buf[i] = randf() * 2.0 - 1.0
	var d := PackedFloat32Array(); d.resize(n)
	var k := 0
	for i in n:
		var a := buf[k]; var b := buf[(k + 1) % period]
		buf[k] = (a + b) * 0.5 * 0.996
		d[i] = a * 0.45 * minf(1.0, (secs - float(i) / RATE) * 4.0)
		k = (k + 1) % period
	_cache[key] = _wav(d)
	return _cache[key]


## A board that's been let go of at one end: a ruler on the edge of a desk. It slaps, wobbles, and quickens as it settles.
static func twang(hz: float, secs := 0.75) -> AudioStreamWAV:
	var key := "tw%d" % int(hz)
	if _cache.has(key):
		return _cache[key]
	var n := int(RATE * secs); var d := PackedFloat32Array(); d.resize(n); var turn := 0.0
	for i in n:
		var t := float(i) / RATE; var k := t / secs; var f := hz * (1.0 + 0.55 * k * k); turn += TAU * f / RATE
		var s := sin(turn); var slap := s * absf(s) * 0.55 + 0.30 * sin(turn * 2.0 + 0.4) + 0.16 * sin(turn * 5.0) * exp(-t * 9.0)
		slap *= 0.62 + 0.38 * sin(TAU * (9.0 + 9.0 * k) * t); slap += (randf() * 2.0 - 1.0) * exp(-t * 90.0) * 0.5
		d[i] = slap * 0.5 * exp(-t * 4.6) * minf(1.0, (secs - t) * 12.0)
	_cache[key] = _wav(d)
	return _cache[key]


## A bar of wood, hit with something soft: round, short, and a knock at the front of it.
static func marimba(hz: float, secs := 1.1) -> AudioStreamWAV:
	var key := "m%d" % int(hz)
	if _cache.has(key):
		return _cache[key]
	var n := int(RATE * secs)
	var d := PackedFloat32Array(); d.resize(n)
	var parts := [[1.0, 0.62, 4.6], [3.93, 0.20, 13.0], [9.2, 0.07, 30.0]]
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		for p in parts:
			s += sin(TAU * hz * p[0] * t) * p[1] * exp(-t * p[2])
		s += (randf() * 2.0 - 1.0) * 0.16 * exp(-t * 240.0)
		d[i] = s * minf(1.0, t * 900.0) * minf(1.0, (secs - t) * 12.0) * 0.72
	_cache[key] = _wav(d)
	return _cache[key]


## A thin metal chime: a few inharmonic partials that ring and fade.
static func chime(hz: float, secs := 2.2) -> AudioStreamWAV:
	var key := "c%d" % int(hz)
	if _cache.has(key):
		return _cache[key]
	var n := int(RATE * secs)
	var d := PackedFloat32Array(); d.resize(n)
	var parts := [[1.0, 0.5, 1.6], [2.76, 0.25, 2.6], [5.4, 0.14, 4.0], [8.93, 0.06, 6.0]]
	for i in n:
		var t := float(i) / RATE
		var s := 0.0
		for p in parts:
			s += sin(TAU * hz * p[0] * t) * p[1] * exp(-t * p[2])
		d[i] = s * minf(1.0, t * 400.0) * 0.6
	_cache[key] = _wav(d)
	return _cache[key]


## Casey's hiccup: a quick upward squeak with a gulp under it.
static func hic() -> AudioStreamWAV:
	if _cache.has("hic"):
		return _cache["hic"]
	var n := int(RATE * 0.22)
	var d := PackedFloat32Array(); d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(180.0, 520.0, minf(1.0, t / 0.08))
		ph += TAU * f / RATE
		var env := minf(1.0, t * 80.0) * exp(-t * 14.0)
		d[i] = (sin(ph) + 0.4 * sin(ph * 2.0) + (randf() - 0.5) * 0.3) * env * 0.5
	_cache["hic"] = _wav(d)
	return _cache["hic"]


## A chick's peep (two quick chirps).
static func peep() -> AudioStreamWAV:
	if _cache.has("peep"):
		return _cache["peep"]
	var n := int(RATE * 0.2)
	var d := PackedFloat32Array(); d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := fmod(t, 0.1) / 0.1
		var f := lerpf(3400.0, 2600.0, u)
		ph += TAU * f / RATE
		d[i] = sin(ph) * sin(u * PI) * 0.4
	_cache["peep"] = _wav(d)
	return _cache["peep"]


## Ralph's chuckle: "heh-heh-heh", little throaty bursts dropping in pitch.
static func chuckle() -> AudioStreamWAV:
	if _cache.has("chuckle"):
		return _cache["chuckle"]
	var n := int(RATE * 0.75)
	var d := PackedFloat32Array(); d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := floori(t / 0.17)
		var u := fmod(t, 0.17) / 0.17
		var f := 150.0 - k * 12.0 + 40.0 * (1.0 - u)
		ph += TAU * f / RATE
		var env := sin(minf(u / 0.7, 1.0) * PI) if u < 0.7 else 0.0
		d[i] = (sin(ph) * 0.5 + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.15 + (randf() - 0.5) * 0.35) * env * 0.6
	_cache["chuckle"] = _wav(d)
	return _cache["chuckle"]


## A glug: a low bubble bursting in a bottle.
static func glug() -> AudioStreamWAV:
	if _cache.has("glug"):
		return _cache["glug"]
	var n := int(RATE * 0.22)
	var d := PackedFloat32Array(); d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(110.0, 260.0, minf(1.0, t / 0.12))
		ph += TAU * f / RATE
		d[i] = (sin(ph) * 0.7 + (randf() - 0.5) * 0.15) * minf(1.0, t * 60.0) * exp(-t * 12.0)
	_cache["glug"] = _wav(d)
	return _cache["glug"]


## Notes of the pentatonic scale from [root], [step] steps up.
static func note(root: float, step: int) -> float:
	var pent := [0, 2, 4, 7, 9]
	return root * pow(2.0, (pent[posmod(step, 5)] + 12 * floori(step / 5.0)) / 12.0)


## Old wood under somebody: it sticks, gives, sticks, gives, faster and then slower. (Little knocks, close together, in a hollow board.)
static func creak() -> AudioStreamWAV:
	if _cache.has("creak"):
		return _cache["creak"]
	var n := int(RATE * 0.42)
	var d := PackedFloat32Array(); d.resize(n)
	var next := 0.0; var y1 := 0.0; var y2 := 0.0; var z1 := 0.0; var z2 := 0.0
	for i in n:
		var t := float(i) / RATE; var k := t / 0.42; var hit := 0.0
		if t >= next:
			hit = randf_range(0.7, 1.0); next = t + 1.0 / (lerpf(70.0, 165.0, sin(PI * pow(k, 0.7))) * randf_range(0.93, 1.07))
		# Two hollows it rings in: one low, one higher that climbs a little.
		var f := 430.0 + 160.0 * sin(PI * k); var r := 0.985; var y := hit + 2.0 * r * cos(TAU * f / RATE) * y1 - r * r * y2; y2 = y1; y1 = y
		f = 1180.0 + 260.0 * k; r = 0.975; var z := hit + 2.0 * r * cos(TAU * f / RATE) * z1 - r * r * z2; z2 = z1; z1 = z
		d[i] = (y * 0.075 + z * 0.05) * sin(PI * minf(1.0, k * 1.02)) * (0.8 + 0.2 * randf())
	_cache["creak"] = _wav(d)
	return _cache["creak"]
