extends RefCounted
## The saddle between the two mountains (docs/WORLD_ROUTE.md, stop 9; docs/lantern-pass.md): the ground under Lantern Pass and Wind-Bell Fortress.
##
## The road from the monks' forest comes over it (ROAD) on its way to the Spires. North of the road the mountain makes a bowl, out of the wind: that's where the town is, on three
## terraces (the street, UPPER, TOP). South of it a crag stands right in the gap, and all the wind there is goes past it on both sides: that's where the cow folk hung their bells (CRAG). The only way
## up is round it (HOOF): a ramp, because a cow doesn't do stairs.
##
## The snow on the north wall melts a little at noon and freezes again by one. What runs off comes down over the ice fall and through the town (BROOK), frozen, and goes into the ground
## under the crag. It comes out again on the other side, hot, in the monks' forest. They say they don't know why.
##
## It's cut out of the high mountain (tools/land/open_mountain.gd leaves it open for us) and comes to meet it at its edges.

const BOX := Rect2(-138, -614, 78, 134)
const EDGE := [Vector2(-128.6, -551.4), Vector2(-127.0, -542.0), Vector2(-128.4, -535.0), Vector2(-132.0, -526.4), Vector2(-134.0, -515.0), Vector2(-131.0, -502.6), Vector2(-122.0, -491.6), Vector2(-112.0, -484.0), Vector2(-96.0, -482.6), Vector2(-86.0, -488.4), Vector2(-78.6, -498.6), Vector2(-73.8, -511.0), Vector2(-74.4, -525.0), Vector2(-71.0, -537.0), Vector2(-69.6, -547.6),
	Vector2(-72.0, -556.6), Vector2(-64.6, -561.4), Vector2(-64.6, -572.4), Vector2(-70.0, -580.0), Vector2(-75.0, -590.0), Vector2(-80.0, -599.0), Vector2(-87.4, -607.4), Vector2(-104.0, -610.4), Vector2(-120.0, -608.4), Vector2(-129.0, -599.0), Vector2(-131.8, -584.0), Vector2(-130.4, -568.0), Vector2(-130.4, -557.0)]
const SNOW := 0.36                    # (as deep as it lies on the level: works.gd puts it on top afterwards)
## The road, from the ridge to the Spires; the lane over it; the one over that; and how high each of them is.
const ROAD := [Vector3(-132.0, 92.42, -538.0), Vector3(-130.0, 92.78, -540.5), Vector3(-125.5, 93.5, -545.5), Vector3(-119.0, 94.6, -550.0), Vector3(-110.0, 95.7, -553.4), Vector3(-101.0, 96.5, -554.8), Vector3(-92.0, 97.3, -557.4), Vector3(-83.0, 98.3, -561.4), Vector3(-75.0, 99.35, -564.6), Vector3(-68.0, 100.2, -566.0), Vector3(-60.0, 101.0, -567.5)]
const UPPER := [Vector3(-124.0, 102.6, -577.0), Vector3(-117.0, 102.9, -577.6), Vector3(-108.0, 103.2, -579.4), Vector3(-99.0, 103.4, -580.0), Vector3(-90.0, 103.7, -581.4), Vector3(-82.4, 104.0, -584.4)]
const TOP := [Vector3(-121.0, 109.0, -593.6), Vector3(-112.0, 109.0, -594.6), Vector3(-102.0, 109.1, -595.4), Vector3(-92.0, 109.3, -595.8)]
const STAIRS := [Vector3(-92.0, 97.35, -559.6), Vector3(-91.8, 97.5, -563.4), Vector3(-93.0, 100.4, -570.4), Vector3(-93.6, 103.5, -577.4), Vector3(-93.6, 103.6, -580.6)]
const TOP_STAIRS := [Vector3(-105.6, 103.3, -580.8), Vector3(-105.8, 103.6, -583.6), Vector3(-105.4, 108.9, -593.0), Vector3(-105.4, 109.0, -596.0)]
## Up to the fort: as wide as two cows who aren't speaking.
const HOOF := [Vector3(-116.4, 95.0, -551.2), Vector3(-116.6, 95.6, -545.0), Vector3(-118.4, 97.3, -536.0), Vector3(-120.8, 99.6, -525.6), Vector3(-119.4, 102.2, -514.0), Vector3(-112.6, 104.9, -504.8), Vector3(-101.6, 107.4, -500.6), Vector3(-91.0, 109.6, -502.8), Vector3(-83.8, 111.2, -510.0), Vector3(-81.8, 111.9, -517.6), Vector3(-83.6, 112.0, -523.0), Vector3(-88.0, 112.0, -523.6)]
## Carl's Quiet Terrace: outside the last bend, right under five hundred bells.
const QUIET := [Vector3(-110.0, 107.0, -495.6), Vector3(-94.0, 107.2, -495.6)]
const CRAG := 112.0
const CROWN := [Vector2(-107.0, -538.6), Vector2(-112.6, -533.0), Vector2(-114.8, -524.0), Vector2(-113.8, -515.0), Vector2(-109.6, -508.6), Vector2(-101.6, -505.6), Vector2(-93.0, -507.2), Vector2(-87.6, -512.6), Vector2(-86.0, -521.0), Vector2(-87.0, -530.6), Vector2(-91.6, -537.0), Vector2(-99.0, -539.4)]
## The brook: how high the ice lies along it.
const BROOK := [Vector3(-114.6, 108.5, -600.0), Vector3(-113.6, 108.4, -594.0), Vector3(-113.0, 108.3, -590.0), Vector3(-112.6, 102.2, -587.0), Vector3(-112.8, 102.1, -580.0), Vector3(-113.6, 102.0, -574.6), Vector3(-113.8, 95.2, -571.0), Vector3(-113.0, 94.9, -563.0), Vector3(-111.6, 94.4, -554.0), Vector3(-109.0, 93.9, -546.6), Vector3(-106.4, 93.7, -543.6)]
const POOL := [Vector2(-119.0, -600.4), Vector2(-117.8, -604.0), Vector2(-113.4, -605.4), Vector2(-109.6, -603.4), Vector2(-109.0, -599.8), Vector2(-112.0, -597.8), Vector2(-116.6, -597.8)]
const POOL_Y := 108.55
## What's level: [the way it's as high as, its outline, how it goes up at the back: "wall" (somebody's built one) or "rock"]
const FLOORS := [
	[ROAD, [Vector2(-127.0, -551.0), Vector2(-124.4, -560.0), Vector2(-120.6, -568.0), Vector2(-110.0, -570.6), Vector2(-98.0, -571.4), Vector2(-86.0, -574.4), Vector2(-76.0, -576.0), Vector2(-68.0, -574.8), Vector2(-63.0, -572.6), Vector2(-62.0, -563.4), Vector2(-70.0, -561.6), Vector2(-78.0, -557.0), Vector2(-83.0, -550.4), Vector2(-83.6, -545.0), Vector2(-89.0, -541.6), Vector2(-100.0, -543.4), Vector2(-112.0, -542.6), Vector2(-121.0, -541.0), Vector2(-126.0, -543.0)], "wall"],
	[UPPER, [Vector2(-126.6, -573.4), Vector2(-120.0, -573.4), Vector2(-110.0, -574.6), Vector2(-98.0, -575.4), Vector2(-86.0, -578.4), Vector2(-79.0, -580.4), Vector2(-77.8, -586.4), Vector2(-83.0, -591.6), Vector2(-94.0, -590.0), Vector2(-108.0, -589.0), Vector2(-120.0, -588.4), Vector2(-127.6, -586.0)], "wall"],
	[TOP, [Vector2(-126.4, -590.4), Vector2(-120.0, -592.2), Vector2(-108.0, -592.8), Vector2(-94.0, -593.8), Vector2(-85.6, -595.6), Vector2(-86.0, -601.6), Vector2(-96.0, -604.0), Vector2(-108.0, -605.0), Vector2(-120.0, -604.4), Vector2(-126.0, -599.0)], "rock"],
	[QUIET, [Vector2(-109.4, -499.8), Vector2(-109.6, -494.6), Vector2(-105.6, -491.4), Vector2(-99.0, -491.2), Vector2(-95.0, -494.4), Vector2(-94.8, -499.8)], "rock"],
]
## A way out behind Auntie Ginger's that nobody's trodden, or nobody who came back that way. (It isn't on any sign.)
const BEHIND := [Vector3(-85.6, 98.0, -558.0), Vector3(-82.4, 98.9, -552.8), Vector3(-80.2, 99.5, -547.6), Vector3(-78.6, 97.3, -543.0), Vector3(-76.4, 93.7, -537.4), Vector3(-74.6, 92.2, -535.1)]
## And the gully behind the inn, up to a ledge with a view. (That isn't on any sign either.)
const GULLY := [Vector3(-89.0, 109.4, -596.0), Vector3(-88.0, 109.9, -599.4), Vector3(-88.6, 111.3, -602.0), Vector3(-89.6, 113.0, -604.6), Vector3(-90.5, 114.0, -607.0)]
const THROUGH := [[ROAD, 4.4], [BEHIND, 1.5], [GULLY, 1.2]]
## What's trodden or paved: [the way, half as wide].
static var STREETS := [[ROAD, 3.0], [UPPER, 2.2], [TOP, 2.2]]
const HOW := {"snow": 0.95, "cold": 1.0, "green": 0.04, "wet": 0.0, "mud": 0.0, "water": 0.0}

const FILE := "res://assets/land/saddle.res"
static var _land
static var _peak := PackedFloat32Array()
const CITY := preload("res://scripts/world/city_land.gd")


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 109, "step": 1.0, "frozen": 1.0, "wear": 0.0, "blocky": 0.6, "meets": _meets,
		"place": HOW, "climate": true, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.005}, "tall pine": {"per": 0.002}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": false, "fern": false, "reeds": false},
		"floors": bare(), "clear": [],
		"with": [
			{"add": "lake", "shore": POOL, "level": POOL_Y, "deep": 1.2, "ragged": 0.4, "shelf": 1.6, "lip": 1.4},
			{"add": "river", "through": _flat(BROOK), "levels": BROOK.map(func(q): return [Vector2(q.x, q.z), q.y]), "wander": 0.0, "wide": 2.6, "deep": 0.6, "source": 0.8, "frozen": 1.0, "sheets": 0, "step": 0.5, "lip": 1.2, "walls": 9.0, "pool": 0.6},
			_road(STAIRS, 3.0, CUT, "stairs"), _road(TOP_STAIRS, 2.6, CUT, "stairs"),
			_road(HOOF, 4.6, {"lamps": 9.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 0, "banks": 0, "kerb": 0.0}, "road", 9.0),
			{"add": "streets", "ways": STREETS, "lanes": small_ways()},
		] + load("res://scripts/world/lantern_pass.gd").yards()}


const CUT := {"lamps": 0.0, "rail": true, "flags": 0, "shrines": 0, "cairns": 0, "banks": 0, "kerb": 0.0}      # (stairs: real steps, and a rope where there's a drop)


static func _road(line: Array, wide: float, beside_: Variant, kind := "track", sheer := 4.0) -> Dictionary:
	return {"add": "road", "kind": kind, "through": _flat(line), "find": false, "wide": wide, "edge": "", "beside": beside_, "levels": line.map(func(q): return [Vector2(q.x, q.z), q.y]), "ends": [line[0].y, line[-1].y], "steep": 0.62 if kind == "stairs" else 0.32, "fills": sheer, "walls": sheer, "most_fill": 30.0, "most_cut": 30.0}
static func _flat(line: Array) -> Array: return line.map(func(p): return Vector2(p.x, p.z))


## The narrow ones: [[line, half as wide], ...]
static func small_ways() -> Array: return [[BEHIND.slice(2), 0.95, 0.3]]      # (level across, so that Larry gets back up it; you'd hardly know it was there)


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for q in [[ROAD, 4.6], [UPPER, 3.4], [TOP, 3.4], [STAIRS, 2.6], [TOP_STAIRS, 2.6], [HOOF, 3.4], [BROOK, 2.4], [QUIET, 5.0]] + small_ways():
		for i in q[0].size() - 1:
			for k in 4: out.append([Vector2(q[0][i].x, q[0][i].z).lerp(Vector2(q[0][i + 1].x, q[0][i + 1].z), k / 4.0), q[1]])
	for i in 7: for j in 9: var p := Vector2(-114.0 + i * 4.4, -538.0 + j * 4.0); if _farm()._in(CROWN, p) > -2.0: out.append([p, 3.4])
	for i in 9: for j in 4: out.append([Vector2(-108.0 + i * 3.0, -551.6 + j * 2.6), 2.6])
	return out + load("res://scripts/world/lantern_pass.gd").plots()


static func land():
	if _land == null: _land = load(FILE).land() if ResourceLoader.exists(FILE) else planned()
	return _land


## The same, worked out from scratch (tools/land/bake_saddle.gd does it, and keeps it in FILE).
static func planned(): return load("res://scripts/land/land_maker.gd").plan(order())


## The rock, the ice, the snow and the trees, ready to be put up.
static func put_up() -> Node3D:
	var root: Node3D = load(FILE).build() if ResourceLoader.exists(FILE) else land().build(); root.name = "SaddleLand"; return root


## What the file was made from: if this has changed since, it's out of date.
static func made_of() -> String: return (FileAccess.get_file_as_string("res://scripts/world/saddle_land.gd") + str(bare()) + str(load("res://scripts/world/lantern_pass.gd").yards())).md5_text()


static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func mountain(x: float, z: float) -> float:
	if CITY._peak.is_empty() and not _peak.is_empty(): CITY._peak = _peak
	return CITY.mountain(x, z)
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(1900, 2700))
static func beside(line: Array, p: Vector2) -> Vector3: return load("res://scripts/world/canyon_land.gd").beside(line, p)


## The mountain without its small bumps: what it was before anybody lived here.
static func massif(p: Vector2) -> float:
	var sum := mountain(p.x, p.y) * 2.0; for k in 8: var a := p + Vector2(5.0, 0).rotated(k * PI / 4.0); sum += mountain(a.x, a.y)
	return sum / 10.0 + 1.6 * lumps(p * 0.06) + 0.9 * lumps(p * 0.15)


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var farm = _farm(); var y := massif(p); var soft := lumps(p * 0.055) * 0.6 + lumps(p * 0.15) * 0.3; var on := []
	# the crag: as if somebody had left it standing there. Its crown, and round that the shoulder the ramp's cut into; ribs, ledges, and at its foot what's come off it
	if p.y > -549.0:
		var rib := 3.0 * lumps(p * 0.085) + 1.3 * lumps(p * 0.21) + 0.5 * lumps(p * 0.5); var out: float = -farm._in(CROWN, p); var by := beside(HOOF, p); var side := by.x - 3.3 + rib * 0.75 + (2.0 if by.y < 98.0 else 0.0)
		y -= 4.0 * smoothstep(24.0, 8.0, out) * smoothstep(-545.0, -531.0, p.y)
		if side < 24.0:
			var top := by.y - SNOW + 0.7 * smoothstep(2.6, 3.4, by.x) * smoothstep(0.1, 0.5, lumps(p * 0.24 + Vector2(9, 5))) * smoothstep(97.0, 101.0, by.y); y = maxf(y, top - (0.0 if side <= 0.0 else _face(side, p, 24.0)))
		if out < 20.0: y = maxf(y, CRAG - SNOW + 0.1 * soft - (0.0 if out <= 0.0 else _face(out + minf(rib * 0.55, out), p, 24.0)))
	for i in FLOORS.size():                                                 # first everything's filled up to where it has to be, and drops off round that,
		var far: float = -farm._in(FLOORS[i][1], p) + (0.0 if FLOORS[i][2] == "wall" else 1.3 * lumps(p * 0.11 + Vector2(i * 9.0, 4.0)) + 0.5 * lumps(p * 0.31)); if far > 20.0: continue
		var top: float = beside(FLOORS[i][0], p).y - SNOW + 0.10 * soft; on.append([far, top, FLOORS[i][2]]); y = maxf(y, top - (0.0 if far <= 0.0 else crag(far + 0.6, p, 30.0, 11.0) + 0.5 * far))
	for o in on:                                                            # and then it's cut down to it, and goes up behind
		y = minf(y, o[1] + (14.0 * smoothstep(0.1, 1.3, o[0]) + 26.0 * smoothstep(3.0, 12.0, o[0]) if o[2] == "wall" else crag(o[0], p, 26.0, 6.5) + maxf(o[0], 0.0) * 0.4) if o[0] > 0.0 else o[1])
	for w in THROUGH: var by := beside(w[0], p); if by.x < w[1] + 3.0: y = lerpf(by.y - SNOW, y, smoothstep(w[1], w[1] + (3.0 if w[0] == ROAD else 1.6), by.x))
	return y


## How far down a rock face it is, this far out from its edge: sheer, a ledge with snow on it, sheer again, and so on, never at the same height twice; and rubble at the bottom.
static func _face(far: float, p: Vector2, tall: float) -> float:
	var down := 0.0; var at := 0.0; var k := 0
	while k < 5:
		var high := 4.6 + 2.4 * lumps(p * 0.045 + Vector2(k * 17.0, 3.0)); var ledge := 0.35 + 1.5 * maxf(lumps(p * 0.07 + Vector2(5.0, k * 23.0)) + 0.25, 0.0); var steep := high / 5.2      # (how far out it comes as it goes down)
		down += high * clampf((far - at) / steep, 0.0, 1.0) + 0.35 * clampf(far - at - steep, 0.0, ledge); at += steep + ledge; k += 1
	return minf(down, tall) + 0.55 * far


## Level with the high mountain all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p); if far > 6.0: return Vector2.ZERO
	return Vector2(mountain(p.x, p.y) + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)), 1.0 - smoothstep(2.6, 6.0, far))
