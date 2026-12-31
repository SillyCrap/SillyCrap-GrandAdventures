extends RefCounted
## The checkpoint, as you see it: an old temple censer in cast bronze, brimming with honey, on three lion's feet; and over it, on a
## crook, a honeycomb lantern that's out until you've been. (What it does is in campfire.gd; the roll and its smoke in honey_tea_brazier.gd.)
##
##   CENSER.bowl()           the bowl and the crook
##   CENSER.light(true)      the lantern and the honey, lit; or false, cold. One's shown, the other's hidden.
##
## The bowl keeps inside the round thing you bump into (checkpoint_hitbox.gd): .40 across the middle, .54 to the top.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const TOP := 2.86                          # how high the crook goes: over the head of anybody who's jumped on the bowl
const HANG := Vector3(-0.02, 2.72, -0.02)  # where the lantern hangs from
const DEEP := 0.52                         # the honey, over the ground
const ORDER := {"seed": 7, "snow": 0.0, "finishes": {"bronze": Color("7d5a34"), "copper": Color("9a5f3a"), "gold": Color("d9a640"), "jade": Color("3f8f74"), "paper": Color("ffc85a"), "paper_dark": Color("8a6a40"), "dark": Color("2a2320")}}


static func dir(a: float) -> Vector3: return Vector3(sin(a), 0, cos(a))


static func bowl() -> Node3D:
	var n := MAKER.own("honey censer", ORDER, func(s, _r, _look, _p): _bowl(s), 34.0); n.name = "Censer"; return n


static func light(on: bool) -> Node3D:
	var n := MAKER.own("censer light %s" % on, ORDER, func(s, _r, _look, _p): _light(s, on), 34.0); n.name = "Lit" if on else "Cold"; return n


static func _bowl(s) -> void:
	s.open = false; var sides := 40
	s.turned(PackedVector2Array([Vector2(0.10, 0.125), Vector2(0.17, 0.118), Vector2(0.255, 0.140), Vector2(0.325, 0.190), Vector2(0.368, 0.255), Vector2(0.380, 0.315), Vector2(0.366, 0.370), Vector2(0.330, 0.415), Vector2(0.296, 0.440), Vector2(0.282, 0.458), Vector2(0.288, 0.474), Vector2(0.318, 0.486), Vector2(0.330, 0.500), Vector2(0.330, 0.524), Vector2(0.318, 0.538), Vector2(0.296, 0.541), Vector2(0.280, 0.530), Vector2(0.274, 0.480)]), Vector3.ZERO, "bronze", sides)
	for q in [[0.338, 0.200, 0.010], [0.376, 0.268, 0.008], [0.353, 0.400, 0.009]]: _ring(s, q[0], q[1], q[2], "gold", sides)
	_ring(s, 0.289, 0.458, 0.012, "jade", sides); _ring(s, 0.328, 0.512, 0.011, "gold", sides)
	if s.low: s.tube(PackedVector3Array([Vector3(-0.31, -0.1, -0.31), Vector3(-0.37, 1.4, -0.37), Vector3(-0.30, TOP - 0.08, -0.30), HANG]), 0.03, "bronze"); for i in 3: s.beam(dir(TAU * i / 3.0) * 0.28 + Vector3(0, 0.2, 0), dir(TAU * i / 3.0) * 0.36, 0.07, 0.07, "bronze"); return
	for i in 22:                                                                    # comb, cast into the belly, two rows of it; a cell here and there's jade
		var a := TAU * i / 22.0
		for row in 2:
			var b := a + (0.5 if row else 0.0) * TAU / 22.0; var y := 0.291 + 0.048 * row; var out := 0.3815 if row == 0 else 0.3800; var face := Vector3(sin(b), -0.18 + 0.42 * row, cos(b)).normalized(); var x := Vector3.UP.cross(face).normalized()
			s.at = Transform3D(Basis(x, face, x.cross(face)), Vector3(sin(b) * out, y, cos(b) * out)); var gem: bool = (i * 5 + row * 3) % 11 == 0
			s.turned(PackedVector2Array([Vector2(0.0285, -0.010), Vector2(0.0270, 0.006), Vector2(0.0205, 0.0075), Vector2(0.0180, 0.001), Vector2(0, 0.0005)] if not gem else [Vector2(0.0285, -0.010), Vector2(0.0270, 0.006), Vector2(0.0215, 0.0085), Vector2(0.012, 0.0135), Vector2(0, 0.0150)]), Vector3.ZERO, "jade" if gem else "copper", 6)
	s.at = Transform3D.IDENTITY
	for i in 3:                                                                     # a lion's leg: a face at the shoulder, a knee, and a paw with its toes spread
		s.at = Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + 0.25), Vector3.ZERO)
		s.tube(_curve([Vector3(0, 0.235, 0.255), Vector3(0, 0.212, 0.350), Vector3(0, 0.150, 0.366), Vector3(0, 0.095, 0.322), Vector3(0, 0.050, 0.338)], 5), _fat([0.050, 0.060, 0.042, 0.027, 0.036], 5), "bronze", 12)
		s.turned(PackedVector2Array([Vector2(0.058, 0.0), Vector2(0.064, 0.012), Vector2(0.052, 0.036), Vector2(0, 0.052)]), Vector3(0, 0.022, 0.342), "bronze", 14)
		for k in 4: var t := (k - 1.5) * 0.46; s.tube(PackedVector3Array([Vector3(sin(t) * 0.030, 0.060, 0.342 + cos(t) * 0.030), Vector3(sin(t) * 0.062, 0.054, 0.342 + cos(t) * 0.056), Vector3(sin(t) * 0.076, 0.030, 0.342 + cos(t) * 0.070), Vector3(sin(t) * 0.074, 0.020, 0.342 + cos(t) * 0.068)]), PackedFloat32Array([0.014, 0.021, 0.017, 0.008]), "bronze", 8); s.tube(PackedVector3Array([Vector3(sin(t) * 0.078, 0.040, 0.342 + cos(t) * 0.074), Vector3(sin(t) * 0.093, 0.022, 0.342 + cos(t) * 0.088)]), PackedFloat32Array([0.008, 0.002]), "gold", 6)
		for k in [-1.0, 1.0]: s.turned(PackedVector2Array([Vector2(0.012, 0), Vector2(0.010, 0.008), Vector2(0, 0.012)]), Vector3(k * 0.024, 0.208, 0.398), "gold", 8); s.tube(_curve([Vector3(k * 0.030, 0.240, 0.385), Vector3(k * 0.062, 0.236, 0.372), Vector3(k * 0.066, 0.200, 0.376), Vector3(k * 0.040, 0.186, 0.394)], 4), 0.010, "gold", 7)
	s.at = Transform3D.IDENTITY
	for side in [-1.0, 1.0]:                                                        # two ears to carry it by
		s.tube(_curve([Vector3(side * 0.335, 0.400, -0.085), Vector3(side * 0.392, 0.440, -0.098), Vector3(side * 0.402, 0.560, -0.094), Vector3(side * 0.404, 0.632, -0.060), Vector3(side * 0.404, 0.648, 0.0), Vector3(side * 0.404, 0.632, 0.060), Vector3(side * 0.402, 0.560, 0.094), Vector3(side * 0.392, 0.440, 0.098), Vector3(side * 0.335, 0.400, 0.085)], 4), 0.0215, "bronze", 11)
		for z in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(side * 0.400, 0.514, z * 0.0968), Vector3(side * 0.4004, 0.520, z * 0.0965), Vector3(side * 0.4016, 0.552, z * 0.0948), Vector3(side * 0.402, 0.558, z * 0.0945)]), PackedFloat32Array([0.018, 0.027, 0.027, 0.018]), "gold", 11)
		s.tube(PackedVector3Array([Vector3(side * 0.404, 0.646, -0.036), Vector3(side * 0.404, 0.648, -0.028), Vector3(side * 0.404, 0.648, 0.0), Vector3(side * 0.404, 0.648, 0.028), Vector3(side * 0.404, 0.646, 0.036)]), PackedFloat32Array([0.018, 0.028, 0.031, 0.028, 0.018]), "jade", 11)
	# the crook, and a vine cast round it
	var line := _curve([Vector3(-0.305, -0.12, -0.305), Vector3(-0.330, 0.40, -0.330), Vector3(-0.372, 1.15, -0.372), Vector3(-0.385, 1.95, -0.385), Vector3(-0.350, 2.52, -0.350), Vector3(-0.235, 2.80, -0.235), Vector3(-0.100, TOP, -0.100), Vector3(-0.005, 2.80, -0.005), Vector3(-0.030, 2.735, -0.030), Vector3(-0.070, 2.750, -0.070)], 6)
	var fat := PackedFloat32Array(); for i in line.size(): fat.append(lerpf(0.030, 0.016, float(i) / (line.size() - 1)))
	s.tube(line, fat, "bronze", 12)
	var vine := PackedVector3Array(); var last := 34
	for i in last * 3: var t := float(i) / 3.0; var p: Vector3 = line[int(t)].lerp(line[int(t) + 1], fposmod(t, 1.0)); var a := t * 1.05; vine.append(p + Vector3(sin(a), 0, cos(a)) * (0.036 - 0.00025 * t))
	s.tube(vine, 0.0068, "copper", 6)
	for k in 13: var t := 4 + k * 2.3; var p: Vector3 = vine[int(t * 3.0)]; var out := (p - line[int(t)]) * Vector3(1, 0, 1); out = out.normalized(); s.leaf(p, p + out * 0.085 + Vector3(0, 0.060, 0), 0.052, "copper"); s.leaf(p + out * 0.085 + Vector3(0, 0.060, 0), p, 0.052, "copper")
	for y in [[5, 0.040], [10, 0.036], [21, 0.031]]: var o_: Vector3 = (line[y[0] + 1] - line[y[0]]).normalized(); s.tube(PackedVector3Array([line[y[0]], line[y[0]] + o_ * 0.007, line[y[0]] + o_ * 0.030, line[y[0]] + o_ * 0.037]), PackedFloat32Array([0.022, y[1], y[1], 0.022]), "gold", 12)
	s.turned(PackedVector2Array([Vector2(0.085, -0.02), Vector2(0.080, 0.030), Vector2(0.060, 0.046), Vector2(0.042, 0.070), Vector2(0.030, 0.082)]), Vector3(-0.307, 0.0, -0.307), "bronze", 16)


## The honey in the bowl, and running down the outside; and the lantern. Two kinds: before you've been, and after.
static func _light(s, on: bool) -> void:
	s.open = false; var honey := "syrup"
	s.turned(PackedVector2Array([Vector2(0.283, DEEP - 0.012), Vector2(0.270, DEEP - 0.002), Vector2(0.180, DEEP + 0.004), Vector2(0, DEEP + 0.007)]), Vector3.ZERO, honey, 32)
	if not s.low:
		for k in 5:                                                                 # over the lip, and down
			var a: float = [0.55, 1.75, 2.75, 4.05, 5.35][k]; var o := dir(a); var end: float = [0.235, 0.345, 0.175, 0.300, 0.395][k]; var side := func(r_: float, y: float) -> Vector3: return o * r_ + Vector3(0, y, 0)
			var points := [side.call(0.215, DEEP - 0.012), side.call(0.275, 0.526), side.call(0.316, 0.533), side.call(0.334, 0.505), side.call(0.312, 0.468)]; var fat := [0.012, 0.027, 0.023, 0.019, 0.015]
			for y in [0.430, 0.380, 0.330, 0.280, 0.235, 0.190]:
				if y > end + 0.02: points.append(side.call(_belly(y) + 0.008, y)); fat.append(0.0135)
			points.append(side.call(_belly(end) + 0.012, end)); fat.append(0.021); points.append(side.call(_belly(end - 0.018) + 0.009, end - 0.018)); fat.append(0.010)
			s.tube(_curve(points, 3), _fat(fat, 3), honey, 9)
	# the lantern: six panes of comb in a bronze frame, a roof with its corners turned up, a bell and a tassel
	var glass := "paper" if on else "paper_dark"; s.at = Transform3D(Basis(Vector3.UP, 0.35), HANG); s.hang(0.0, 0.0, 0.30)
	var high := -0.13; var low_ := -0.40; var wide := 0.150; var foot := 0.122
	var panes := [PackedVector3Array(), PackedVector3Array()]; for i in 7: panes[0].append(dir(TAU * i / 6.0) * (foot - 0.004) + Vector3(0, low_, 0)); panes[1].append(dir(TAU * i / 6.0) * (wide - 0.004) + Vector3(0, high, 0))
	for i in 6: s.sheet([PackedVector3Array([panes[0][i], panes[0][i + 1]]), PackedVector3Array([panes[1][i], panes[1][i + 1]])], glass)
	if s.low: s.prism(6, 0.21, high, high + 0.03, "jade", 0.05); s.unhang(); s.at = Transform3D.IDENTITY; return
	s.tube(PackedVector3Array([Vector3(0, 0.012, 0), Vector3(0, high + 0.075, 0)]), 0.006, "bronze", 6)
	var roof := []
	for q in [[0.012, 0.085], [0.045, 0.062], [0.105, 0.030], [0.185, 0.012]]:
		var line := PackedVector3Array(); for i in 37: var a := TAU * i / 36.0; var tip := pow(absf(cos(a * 3.0)), 5.0); line.append(dir(a) * q[0] * (1.0 + 0.20 * tip * q[0] / 0.185) + Vector3(0, high + q[1] + 0.045 * tip * pow(q[0] / 0.185, 3.0), 0))
		roof.append(line)
	s.sheet(roof, "jade"); var under: Array = roof.duplicate(); under.reverse(); s.sheet(under.map(func(l): var m := PackedVector3Array(); for p in l: m.append(p - Vector3(0, 0.005, 0)); return m), "bronze")
	s.turned(PackedVector2Array([Vector2(0.020, 0.0), Vector2(0.028, 0.012), Vector2(0.018, 0.026), Vector2(0.010, 0.040), Vector2(0, 0.046)]), Vector3(0, high + 0.075, 0), "gold", 12)
	for i in 6:
		var a := TAU * i / 6.0; var b := TAU * (i + 1) / 6.0; var p0 := dir(a) * wide + Vector3(0, high, 0); var p1 := dir(a) * foot + Vector3(0, low_, 0); var q0 := dir(b) * wide + Vector3(0, high, 0); var q1 := dir(b) * foot + Vector3(0, low_, 0)
		s.tube(PackedVector3Array([p0, p1]), 0.0085, "bronze", 6); s.tube(PackedVector3Array([p0, q0]), 0.0085, "bronze", 6); s.tube(PackedVector3Array([p1, q1]), 0.0085, "bronze", 6)
		var mid := (p0 + q0 + p1 + q1) * 0.25; var x := (q0 - p0).normalized(); var y := ((p0 + q0) - (p1 + q1)).normalized(); var z := x.cross(y).normalized(); if z.dot(mid * Vector3(1, 0, 1)) < 0.0: z = -z
		for c: Vector2 in [Vector2(0, 0), Vector2(0, 0.076), Vector2(0, -0.076), Vector2(0.046, 0.038), Vector2(-0.046, 0.038), Vector2(0.046, -0.038), Vector2(-0.046, -0.038)]:       # the cells
			var ring := PackedVector3Array()
			for k in 7: var g := TAU * k / 6.0; var u := c + Vector2(cos(g), sin(g)) * 0.0265; ring.append(mid + x * u.x + y * u.y + z * 0.0035)
			s.tube(ring, 0.0030, "bronze", 4)
		s.tube(PackedVector3Array([dir(a) * 0.226 + Vector3(0, high + 0.052, 0), dir(a) * 0.226 + Vector3(0, high + 0.018, 0)]), 0.0022, "gold", 4); s.turned(PackedVector2Array([Vector2(0.013, -0.018), Vector2(0.011, -0.004), Vector2(0.006, 0.004), Vector2(0, 0.006)]), dir(a) * 0.226 + Vector3(0, high + 0.014, 0), "gold", 8)
	s.turned(PackedVector2Array([Vector2(0, -0.030), Vector2(0.030, -0.022), Vector2(0.105, -0.008), Vector2(0.124, 0.0)]), Vector3(0, low_, 0), "jade", 18)
	s.turned(PackedVector2Array([Vector2(0.004, -0.026), Vector2(0.016, -0.018), Vector2(0.016, -0.004), Vector2(0.004, 0.004)]), Vector3(0, low_ - 0.034, 0), "gold", 10)
	for k in 14: var a := k * 2.39996; var out := 0.016 * sqrt((k + 0.5) / 14.0); s.tube(PackedVector3Array([Vector3(cos(a) * out * 0.6, low_ - 0.058, sin(a) * out * 0.6), Vector3(cos(a) * out * 1.3, low_ - 0.115, sin(a) * out * 1.3), Vector3(cos(a) * out * 1.5, low_ - 0.185 - 0.008 * sin(k * 2.0), sin(a) * out * 1.5)]), 0.0032, "cloth", 4)
	s.unhang(); s.at = Transform3D.IDENTITY


## How far out the bowl is at this height.
static func _belly(y: float) -> float:
	var all := [Vector2(0.255, 0.140), Vector2(0.325, 0.190), Vector2(0.368, 0.255), Vector2(0.380, 0.315), Vector2(0.366, 0.370), Vector2(0.330, 0.415), Vector2(0.296, 0.440)]
	for i in all.size() - 1:
		if y <= all[i + 1].y: return lerpf(all[i].x, all[i + 1].x, clampf(inverse_lerp(all[i].y, all[i + 1].y, y), 0.0, 1.0))
	return 0.296


static func _ring(s, rad: float, y: float, fat: float, finish: String, sides: int) -> void:
	s.turned(PackedVector2Array([Vector2(rad - fat, y - fat), Vector2(rad + fat * 0.4, y - fat * 0.8), Vector2(rad + fat, y), Vector2(rad + fat * 0.4, y + fat * 0.8), Vector2(rad - fat, y + fat)]), Vector3.ZERO, finish, sides)


static func _curve(points: Array, each: int) -> PackedVector3Array:
	var out := PackedVector3Array(); var n := points.size()
	for i in n - 1:
		for k in each: out.append((points[i] as Vector3).cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, n - 1)], float(k) / each))
	out.append(points[-1]); return out


static func _fat(all: Array, each: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in all.size() - 1:
		for k in each: out.append(lerpf(all[i], all[i + 1], float(k) / each))
	out.append(all[-1]); return out
