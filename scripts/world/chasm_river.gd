extends Node3D
## Where the Ice Canyon's water goes. The stream up there is frozen right through, and so are its falls; but further down the chasm it thaws, and
## what drips off the end of them runs off in the bottom: round the foot of the needle, past the pillar, and out east under Cloud Dock to the
## clouds, from pool to pool. The bed's cut in canyon_land.gd (RUN) and tools/land/sculpt_lower.py (GORGE): this only lays the water in it, and
## the boulders it falls over. Nobody gets down there on their feet, so there's nothing to bump into.

const CANYON := preload("res://scripts/world/canyon_land.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")
const FALLS := preload("res://scripts/world/falls_land.gd")
const PATH := preload("res://scripts/land/path.gd")
const WATER := preload("res://scripts/land/features/water.gd")
const ROCKS := preload("res://scripts/land/rocks.gd")
const ON := [Vector2(54.0, -119.0), Vector2(70.0, -121.0), Vector2(100.0, -127.0), Vector2(135.0, -126.0), Vector2(165.0, -120.0), Vector2(215.0, -118.0)]      # (the same as GORGE)
const SIDE := [Vector2(52.4, -98.0), Vector2(52.6, -100.4), Vector2(53.4, -105.4), Vector2(55.0, -110.6), Vector2(57.5, -118.5), Vector2(58.0, -119.6)]      # (Cloud Dock's stream, after its last fall, down into this one)
const DOWN := [Vector2(52.0, -163.6), Vector2(52.0, -157.0), Vector2(52.0, -150.0), Vector2(53.5, -138.0), Vector2(56.5, -127.0), Vector2(58.0, -120.5)]      # (and the river from under Two Falls Camp, falls_land.gd: that's the big one)
const LIP := Vector3(51.8, -2.75, -96.1)    # where Cloud Dock's stream comes over its edge
const TIP := Vector3(2.2, -7.0, -112.5)   # where the melt comes out of the end of the ice


## Both lands as one, for the water to ask how far it may run in under its bank.
class Whole extends RefCounted:
	var g := Lie.new()
class Lie extends RefCounted:
	func height(x: float, z: float) -> float: return load("res://scripts/world/chasm_river.gd").ground(x, z)


static func ground(x: float, z: float) -> float: return CANYON.ground_y(x, z) if CANYON.covers(x, z) else FALLS.ground_y(x, z) if z < -160.0 and FALLS.covers(x, z) else LOWER.ground_y(x, z)


## The line it takes and how high it is all along that. It looks for the lowest ground to either side by itself, for a bed that's been sculpted
## wanders a little. Then it's one pool after another, each as long as its bed lets it be (a metre's drop, or two and a half), and over a lip.
static func course(points := [], drops := Vector2(1.2, 3.3), short := 6) -> RefCounted:
	if points.is_empty(): points = CANYON.RUN + (ON if LOWER.there() else [])
	var line = PATH.through(points, 0.0, 1); var n: int = line.at.size(); var at := PackedVector2Array(line.at)
	for i in n:
		var side: Vector2 = line.way(i).orthogonal(); var low := INF; var best := 0.0
		for k in 17:
			var off := (k - 8) * 0.6; var p: Vector2 = line.at[i] + side * off; var y := ground(p.x, p.y) + 0.035 * off * off
			if y < low: low = y; best = off
		at[i] = line.at[i] + side * best
	for k in 6:
		var was := at.duplicate(); for i in range(1, n - 1): at[i] = was[i] * 0.4 + (was[i - 1] + was[i + 1]) * 0.3
	line.at = at; line.even(); n = line.at.size(); line.y.resize(n); var bed := PackedFloat32Array(); var r := RandomNumberGenerator.new(); r.seed = 7
	var rim := PackedFloat32Array()                                                    # (how high it can stand before it's over the bank)
	for i in n:
		var p: Vector2 = line.at[i]; bed.append(ground(p.x, p.y)); var least := INF
		for e in [-1.0, 1.0]:
			var most := -INF
			for k in range(1, 14): var q: Vector2 = p + line.way(i).orthogonal() * e * k * 0.5; most = maxf(most, ground(q.x, q.y))
			least = minf(least, most)
		rim.append(least)
	var from := 0; var before := INF
	while from < n:
		var drop := lerpf(drops.x, drops.y, pow(r.randf(), 1.2)); var to := from + 1; var top := bed[from]
		while to < n and (bed[from] - bed[to] < drop or to - from < short) and minf(top + 0.45, before - 0.25) < rim[to] - 0.05: top = maxf(top, bed[to]); to += 1
		var y := minf(top + 0.45, before - 0.25)
		for i in range(from, to): line.y[i] = maxf(y - 0.012 * (i - from), bed[i] + 0.12) if from > 0 else lerpf(bed[i] + 0.05, y, smoothstep(0.0, 5.0, i))      # (it wells up from under the stones)
		if from > 0 and before - y > 1.3 and r.randf() < 0.6: line.y[from] = lerpf(y, before, r.randf_range(0.35, 0.65))      # (over the lip in two)
		from = to; before = line.y[to - 1]
	for i in range(1, n): line.y[i] = minf(line.y[i], line.y[i - 1] - 0.001)
	return line


## How far it is to the bank on that side.
static func _bank(p: Vector2, side: Vector2, y: float) -> float:
	for k in range(1, 20):
		var q := p + side * k * 0.4
		if ground(q.x, q.y) > y: return k * 0.4
	return 7.6


func build() -> Node3D:
	name = "ChasmRiver"; var line = _run(course(), "River"); var falls = load("res://scripts/land/long_fall.gd")
	if LOWER.there():
		_run(course(DOWN, Vector2(1.5, 3.0), 3), "GorgeRiver", 5.0, 0.30)
		var side = _run(course(SIDE, Vector2(1.6, 2.2), 2), "DockStream", 2.3, 0.15)
		var over: Node3D = falls.make(LIP, side.y[1], Vector2(0.35, -0.94), 2.2, 1.8); over.name = "DockFall"; add_child(over)
	var n: int = line.at.size(); var foot := 0; var under := Vector2(TIP.x, TIP.z - 3.6)
	for i in n: if line.at[i].distance_squared_to(under) < line.at[foot].distance_squared_to(under): foot = i
	var fall: Node3D = falls.make(TIP, line.y[foot], Vector2(0.0, -1.0), 0.8, 3.4); fall.name = "Thaw"; add_child(fall); return self


func _run(line, called: String, most := 7.6, ragged := 0.42) -> RefCounted:
	var n: int = line.at.size(); var half := PackedFloat32Array(); half.resize(n)
	for i in n: var side: Vector2 = line.way(i).orthogonal(); half[i] = maxf(_bank(line.at[i], side, line.y[i]), _bank(line.at[i], -side, line.y[i])); half[i] = minf(half[i], most)
	for k in 2:
		var was := half.duplicate(); for i in range(1, n - 1): half[i] = maxf(was[i], (was[i - 1] + was[i + 1]) * 0.5)
	var water: MeshInstance3D = WATER._node(WATER._ribbon({"line": line, "half": half, "haste": 0.10, "ragged": ragged}, Whole.new()), called, 0.2); water.visibility_range_end = 420.0; add_child(water)
	_stones(line, half); return line


## Boulders where it goes over a lip and where it comes out from under them, and what it's washed up along both sides.
func _stones(line, half: PackedFloat32Array) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11; var all := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]; var n: int = line.at.size()
	for i in n:
		var side: Vector2 = line.way(i).orthogonal(); var way: Vector2 = line.way(i); var drop: float = line.y[i] - line.y[mini(i + 1, n - 1)]
		if drop > 0.35 or i < 3:
			for k in r.randi_range(3, 5): _stone(all, r, line.at[i] + way * r.randf_range(0.9, 2.2) + side * r.randf_range(-1.0, 1.0) * half[i], line.y[mini(i + 1, n - 1)], r.randf_range(0.55, 0.8 + 0.35 * minf(drop, 2.4)), r.randi() % 3)
		if drop > 0.35:                                                                # (one at either end of the lip, or you'd see where the water stops)
			for e in [-1.0, 1.0]: for k in 2: _stone(all, r, line.at[i] + way * (0.5 + 0.9 * k) + side * e * (half[i] + r.randf_range(-0.7, 0.3)), line.y[i] + 1.0, r.randf_range(0.95, 1.25) + 0.42 * minf(drop, 2.6) - 0.3 * k, r.randi() % 3, 1.9)
		for e in [-1.0, 1.0]: if r.randf() < 0.55: _stone(all, r, line.at[i] + side * e * (half[i] + r.randf_range(-0.5, 0.9)), line.y[i], r.randf_range(0.3, 1.0), 3 + r.randi() % 2)
	var paint := ROCKS.paint({}, LOWER.ORDER.stone, true)
	for k in all.size():
		if all[k].is_empty(): continue
		var it := MultiMeshInstance3D.new(); it.name = "Stones"
		it.multimesh = load("res://scripts/land/dress.gd").many(_rock(k), all[k]); it.material_override = paint
		it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; it.visibility_range_end = 260.0; add_child(it)


## (Not on the walls: it wouldn't lie there.)
static func _stone(all: Array, r: RandomNumberGenerator, p: Vector2, water: float, size: float, kind: int, steep := 0.85) -> void:
	var here := ground(p.x, p.y); if here > water + 0.7 or maxf(absf(ground(p.x + 0.5, p.y) - ground(p.x - 0.5, p.y)), absf(ground(p.x, p.y + 0.5) - ground(p.x, p.y - 0.5))) > steep: return
	var b := Basis.from_euler(Vector3(r.randf_range(-0.25, 0.25), r.randf() * TAU, r.randf_range(-0.25, 0.25))).scaled(Vector3.ONE * size); var y := here - 0.10 * size
	all[kind].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, p.y, 1, 1, 1, 1, r.randf(), 0.0, 0.7, r.randf_range(0.1, 0.6)]))


## One stone, made for being looked at from up on a bridge: never closer than 25 m. The last two have been in the water longer.
static func _rock(k: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = 90 + k; var big := Vector3(r.randf_range(1.4, 2.0), r.randf_range(0.9, 1.4), r.randf_range(1.1, 1.6))
	return ROCKS.mesh([[ROCKS.lump(r, big, 11, 3, 0.45, 0.07, Vector2(0.62, 0.92), 0.0 if k < 3 else 0.6), Transform3D(Basis(), Vector3(0, big.y * 0.18, 0)), 0.4]], 0.12 if k < 3 else 0.35)
