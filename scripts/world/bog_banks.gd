extends RefCounted
## What's along the honey bog's banks (docs/refs/honey_bog.jpg): stone lanterns, some of them fat stone frogs with a light in their mouths and
## no manners; stepping stones from one little island to the next; flags let into the ground on the pagoda's island; and the old
## willows' roots, that go down over the bank and into the honey. And the cave's honey, coming off the edges of the walks.

const MAKER := preload("res://scripts/buildings/building_maker.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const LAND := preload("res://scripts/world/bog_land.gd")
const STONE := {"honey": Color("c8740c"), "trim_stone": Color("757b7c"), "flag": Color("7c8078"), "stone": Color("6f7574")}

## [what, where, which way it looks]
const LANTERNS := [
	["frog", Vector2(-166.9, -80.7), 70.0], ["pagoda", Vector2(-200.1, -92.7), 100.0], ["frog", Vector2(-190.0, -121.0), 150.0], ["pagoda", Vector2(-164.0, -118.4), 230.0],
	["pagoda", Vector2(-174.6, -99.4), 90.0], ["frog", Vector2(-179.2, -89.6), 10.0], ["pagoda", Vector2(-184.0, -102.9), 200.0], ["frog", Vector2(-188.9, -95.4), 270.0],
	["pagoda", Vector2(-172.6, -65.6), 180.0], ["pagoda", Vector2(-155.4, -95.0), 270.0], ["frog", Vector2(-155.6, -100.4), 280.0], ["pagoda", Vector2(-176.0, -129.4), 0.0], ["frog", Vector2(-191.0, -68.6), 20.0], ["pagoda", Vector2(-157.6, -80.6), 270.0]]
## Out of the honey, one stride apart: the west island to the pagoda's, the teahouse rock over the little island to the cave, and the north bank's.
const STEPS := [[Vector2(-196.4, -92.8), Vector2(-195.1, -93.5), Vector2(-193.7, -93.2), Vector2(-192.4, -93.9), Vector2(-191.0, -93.7), Vector2(-189.8, -94.3)],
	[Vector2(-191.4, -119.5), Vector2(-192.1, -118.5)], [Vector2(-187.6, -122.9), Vector2(-186.8, -124.1), Vector2(-185.6, -124.9), Vector2(-184.7, -126.0)], [Vector2(-163.3, -120.1), Vector2(-162.2, -120.9)]]
## Let into the ground, from the end of each walk to the pagoda's steps.
const FLAGS := [[Vector2(-174.4, -96.6), Vector2(-176.6, -96.0)], [Vector2(-181.1, -102.6), Vector2(-181.0, -100.4)], [Vector2(-181.9, -89.6), Vector2(-181.2, -91.8)], [Vector2(-189.2, -98.7), Vector2(-185.4, -96.9)]]
## [which tree, which way (degrees, 0 is +z), how wide a fan, how many, how far, how thick, and is it only a stump?]
const ROOTS := [[Vector2(-155.4, -84.2), 268.0, 80.0, 5, 4.6, 0.17], [Vector2(-155.0, -72.5), 262.0, 60.0, 4, 5.2, 0.15], [Vector2(-196.5, -71.5), 160.0, 80.0, 5, 5.0, 0.17], [Vector2(-168.5, -65.0), 190.0, 80.0, 5, 4.8, 0.16], [Vector2(-178.8, -65.6), 175.0, 80.0, 5, 5.0, 0.17],
	[Vector2(-155.0, -118.0), 292.0, 60.0, 4, 5.4, 0.15], [Vector2(-168.2, -78.5), 40.0, 330.0, 5, 2.4, 0.16, true], [Vector2(-190.4, -122.0), 230.0, 320.0, 5, 2.3, 0.15, true]]

## What the cave's sneezed on to the walks, and is still coming off them: [walk, how far along it, which side, how much of the edge, how far down]
const DRIPS := [["CaveWalk", 24.6, 1, 1.5, 0.75], ["CaveWalk", 21.0, -1, 2.0, 0.85], ["CaveWalk", 15.6, 1, 1.7, 0.70], ["CaveWalk", 9.0, -1, 1.2, 0.55], ["EastWalk", 7.4, 1, 1.4, 0.6], ["EastWalk", 13.2, -1, 1.1, 0.5], ["SouthWalk", 9.6, 1, 1.3, 0.55], ["TeaWalk", 3.2, -1, 1.0, 0.5]]


## Where nothing should grow: for bog_land.gd's "floors".
static func bare() -> Array:
	var out := LANTERNS.map(func(l): return [l[1], 0.6])
	for f in FLAGS: for k in 3: out.append([(f[0] as Vector2).lerp(f[1], k / 2.0), 1.0])
	return out


static func native_ids()->Array:
	var ids:Array=[]
	for i in LANTERNS.size():ids.append("%sLantern%d" % [LANTERNS[i][0].capitalize(),i])
	for i in STEPS.size():ids.append("Steps%d" % i)
	for i in FLAGS.size():ids.append("Flags%d" % i)
	for i in ROOTS.size():ids.append("Roots%d" % i)
	return ids

static func _native_bank(parent:Node3D,scene:PackedScene,id:String,at:Vector3,rotation_:Vector3=Vector3.ZERO)->Node3D:
	if scene==null:return null
	var n:Node3D=scene.instantiate()
	if n==null:return null
	if n.name!=id or not n.position.is_equal_approx(at) or not n.basis.is_equal_approx(Basis.from_euler(rotation_)):n.free();return null
	n.set_meta("qa_native_bog_bank",true)
	if id.begins_with("Roots"):n.set_meta("qa_native_bog_root",true)
	preload("res://scripts/buildings/stir.gd").register_native_scene(n);parent.add_child(n)
	return n

static func build(parent: Node3D, ground: Callable, native_scenes:Dictionary={}) -> Dictionary:
	var made := {"lanterns": [], "steps": [], "roots": [], "drips": []}; var all := Node3D.new(); all.name = "Banks"; parent.add_child(all)
	for i in LANTERNS.size():
		var l: Array = LANTERNS[i]; var at := Vector3(l[1].x, ground.call(l[1].x, l[1].y), l[1].y)
		var id:="%sLantern%d" % [l[0].capitalize(),i]
		var rot:=Vector3(0.03*sin(i*2.3),deg_to_rad(l[2]),0.04*sin(i*3.7))
		var n:=_native_bank(all,native_scenes.get(id),id,at-Vector3.UP*.05,rot)
		if n==null:
			n=MAKER.own("bog lantern " + l[0], _order(i % 3), _frog if l[0] == "frog" else _pagoda, 90.0); n.name=id; n.position=at-Vector3.UP*.05; n.rotation=rot; all.add_child(n)
		made.lanterns.append(n)
	for i in STEPS.size(): made.steps.append(_stones(all, "Steps%d" % i, STEPS[i], ground, i, true,native_scenes.get("Steps%d" % i)))
	for i in FLAGS.size():
		var a: Vector2 = FLAGS[i][0]; var b: Vector2 = FLAGS[i][1]; var line := []; var n := roundi(a.distance_to(b) / 0.82); var side := (b - a).normalized().orthogonal()
		for k in n + 1: for e in [-1.0, 1.0]: line.append(a.lerp(b, float(k) / n) + side * e * (0.42 + 0.10 * sin(k * 5.1 + e)) + (b - a).normalized() * e * 0.17)
		_stones(all, "Flags%d" % i, line, ground, i + 9, false,native_scenes.get("Flags%d" % i))
	for i in ROOTS.size():
		var id:="Roots%d" % i
		var q:Vector2=ROOTS[i][0]
		var at:=Vector3(q.x,ground.call(q.x,q.y),q.y)
		var n:=_native_bank(all,native_scenes.get(id),id,at)
		if n==null:n=_roots(all,i,ground)
		made.roots.append(n)
	for d in DRIPS: made.drips.append(_drips(all, d))
	return made


static func _drips(parent: Node3D, d: Array) -> Node3D:
	var way: Array = Array(load("res://scripts/world/bog_town.gd").way(d[0], 0.25)); var i := clampi(int(d[1] / 0.25), 3, way.size() - 4); var along: Vector3 = (way[i + 2] - way[i - 2]).normalized(); var out: Vector3 = along.cross(Vector3.UP).normalized() * d[2]; var edge: Vector3 = way[i] + out * 1.17
	var n := Node3D.new(); n.name = "Drips%s%d" % [d[0], i]; n.position = edge; parent.add_child(n); var half: Vector3 = along * d[3] * 0.5; var seed_ := int(d[1] * 10.0)
	n.add_child(LIQUID.ooze(-half, half, d[4], out, LAND.HONEY - edge.y, seed_, 0.07)); var wet := LIQUID.spill([[Vector3(0, 0, -0.40), d[3] * 0.25], [Vector3(d[3] * 0.36, 0, -0.62), d[3] * 0.17], [Vector3(-d[3] * 0.40, 0, -0.45), d[3] * 0.13], [Vector3(d[3] * 0.1, 0, -1.15), d[3] * 0.14]], seed_, 0.045)
	wet.basis = Basis(along, out.cross(along).normalized() * (1.0 if out.cross(along).y > 0.0 else -1.0), out).orthonormalized(); wet.position.y = 0.012; n.add_child(wet); return n


static func _order(seed_: int) -> Dictionary: return {"style": "frog", "seed": seed_ + 1, "place": "marsh", "finishes": STONE, "moss": 0.8, "mud": 0.12, "snow": 0.0}


# ---------------------------------------------------------------- stones

static func _stones(parent: Node3D, name_: String, spots: Array, ground: Callable, seed_: int, in_honey: bool,scene:PackedScene=null) -> Node3D:
	var mid := Vector2.ZERO; for q in spots: mid += q / spots.size()
	var base := Vector3(mid.x, LAND.HONEY, mid.y)
	var cached:=_native_bank(parent,scene,name_,base)
	if cached!=null:return cached
	var list := []
	for q in spots: list.append([q - mid, (maxf(LAND.HONEY + 0.20, ground.call(q.x, q.y) + 0.05) if in_honey else ground.call(q.x, q.y) + 0.035) - LAND.HONEY, minf(ground.call(q.x, q.y) - LAND.HONEY, 0.0) - 0.25])
	var n := MAKER.own("bog %s" % name_, _order(seed_), func(s, r, _look, _p): for q in list: _slab(s, r, q, 0.60 if in_honey else 0.44), 90.0); n.name = name_; n.position = base; parent.add_child(n); return n


## One: worn round at the edges, never the same shape as the next.
static func _slab(s, r, q: Array, size: float) -> void:
	var n := 9; var a: float = r.randf() * TAU; var rim := PackedVector2Array(); var long: float = r.randf_range(1.0, 1.22)
	for k in n: rim.append((Vector2.from_angle(TAU * k / n) * size * r.randf_range(0.88, 1.06) * Vector2(long, 1.0 / long)).rotated(a) + q[0])
	var tip: Vector2 = Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.0, 0.03); var top := func(p: Vector2) -> float: return q[1] + (p - q[0]).dot(tip)
	s.another(); var rows := []
	for l in [[1.0, INF], [1.03, -0.13], [1.0, -0.05], [0.93, -0.012], [0.82, 0.0], [0.45, 0.012], [0.01, 0.014]]:
		var row := PackedVector3Array()
		for k in n + 1: var p: Vector2 = q[0].lerp(rim[k % n], l[0]); row.append(Vector3(p.x, q[2] if l[1] == INF else top.call(p) + l[1], p.y))
		rows.append(row)
	s.sheet(rows, "flag", true)
	var hard := PackedVector3Array(); for p in rim: var c: Vector2 = q[0].lerp(p, 0.95); hard.append(Vector3(c.x, top.call(c), c.y)); hard.append(Vector3(c.x, top.call(c) - 0.35, c.y))
	s.hull(hard)


# ---------------------------------------------------------------- lanterns

static func _ring(n: int, more := 1) -> Array: return range(n * more + 1).map(func(k): return TAU * (k % (n * more)) / (n * more))


static func _pagoda(s, r, look, _p) -> void:
	s.prism(6, 0.46, -0.3, 0.13, "trim_stone", 0.44); s.prism(6, 0.37, 0.13, 0.24, "trim_stone", 0.28)
	s.turned(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.20, 0.05), Vector2(0.145, 0.10), Vector2(0.125, 0.26), Vector2(0.145, 0.42), Vector2(0.20, 0.47), Vector2(0.19, 0.52)]), Vector3(0, 0.24, 0), "trim_stone", 10)
	s.prism(6, 0.21, 0.74, 0.86, "trim_stone", 0.38); s.prism(6, 0.39, 0.86, 0.93, "trim_stone")
	s.prism(6, 0.205, 0.93, 1.23, look.lantern if look.lantern in ["lantern", "red_lantern"] else "lantern")
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0; var b := TAU * (k + 1.5) / 6.0; var u := Vector3(sin(a), 0, cos(a)) * 0.25; var v := Vector3(sin(b), 0, cos(b)) * 0.25
		s.beam(u + Vector3.UP * 0.92, u + Vector3.UP * 1.25, 0.07, 0.07, "trim_stone"); s.beam(u + Vector3.UP * 0.96, v + Vector3.UP * 0.96, 0.05, 0.06, "trim_stone"); s.beam(u + Vector3.UP * 1.20, v + Vector3.UP * 1.20, 0.05, 0.06, "trim_stone")
		if not s.low: s.beam(u.lerp(v, 0.5) * 0.98 + Vector3.UP * 0.96, u.lerp(v, 0.5) * 0.98 + Vector3.UP * 1.20, 0.022, 0.03, "trim_stone")
	var rows := []; var corner := func(a: float) -> float: return absf(fposmod(a / (TAU / 6.0) + 0.5, 1.0) - 0.5) * 2.0      # (1 on a corner, 0 half way along a side)
	for l in [[0.24, 1.235, 0.0], [0.52, 1.215, 0.55], [0.565, 1.245, 1.0], [0.55, 1.285, 1.0], [0.43, 1.315, 0.55], [0.30, 1.375, 0.2], [0.17, 1.455, 0.05], [0.075, 1.53, 0.0]]:
		var row := PackedVector3Array()
		for a in _ring(6, 2 if s.low else 4): var c: float = 1.0 - corner.call(a); var far: float = l[0] * lerpf(0.90, 1.05, c * c); row.append(Vector3(sin(a) * far, l[1] + 0.085 * l[2] * pow(c, 3.0), cos(a) * far))
		rows.append(row)
	s.another(); s.sheet(rows, "trim_stone")
	s.turned(PackedVector2Array([Vector2(0.08, 0.0), Vector2(0.12, 0.03), Vector2(0.07, 0.06), Vector2(0.10, 0.12), Vector2(0.085, 0.18), Vector2(0.02, 0.27), Vector2(0.0, 0.28)]), Vector3(0, 1.51, 0), "trim_stone", 10)
	if not s.low: for k in 3: _drip(s, r, Vector3(sin(TAU * (k * 2 + 0.6) / 6.0 + 0.2) * 0.535, 1.27, cos(TAU * (k * 2 + 0.6) / 6.0 + 0.2) * 0.535))
	s.lamp(Vector3(0, 1.08, 0)); s.solid(Vector3(0.62, 1.75, 0.62), Vector3(0, 0.85, 0))


## Honey that's run over an edge at [at] and thought better of it.
static func _drip(s, r, at: Vector3) -> void:
	var long: float = r.randf_range(0.07, 0.2); var out := Vector3(at.x, 0, at.z).normalized()
	s.tube(PackedVector3Array([at - out * 0.10 + Vector3.UP * 0.035, at - out * 0.03 + Vector3.UP * 0.02, at + out * 0.012 - Vector3.UP * 0.02, at + out * 0.012 - Vector3.UP * long, at + out * 0.012 - Vector3.UP * (long + 0.045), at + out * 0.012 - Vector3.UP * (long + 0.07)]), PackedFloat32Array([0.012, 0.030, 0.024, 0.014, 0.024, 0.003]), "honey", 7)


## Fat, pleased with itself, a light in its mouth. One in three has something to say.
static func _frog(s, r, look, p) -> void:
	var T := "trim_stone"; var rude: bool = p.seed % 3 != 1
	s.prism(8, 0.56, -0.3, 0.11, T, 0.54); s.prism(8, 0.48, 0.11, 0.18, T, 0.45)
	s.egg(Vector3(0, 0.50, -0.08), Vector3(0.36, 0.36, 0.36), T, Basis(Vector3.RIGHT, -0.25), 16, 10); s.egg(Vector3(0, 0.44, 0.10), Vector3(0.29, 0.27, 0.27), T, Basis.IDENTITY, 14, 8)
	for e in [-1.0, 1.0]:
		s.egg(Vector3(e * 0.31, 0.36, -0.03), Vector3(0.15, 0.20, 0.27), T, Basis(Vector3.RIGHT, 0.35), 12, 8); s.egg(Vector3(e * 0.35, 0.225, 0.22), Vector3(0.10, 0.055, 0.17), T, Basis(Vector3.UP, e * 0.3), 10, 6)
		for k in 3: var way := Vector3(sin(e * 0.3 + (k - 1) * 0.42), 0, cos(e * 0.3 + (k - 1) * 0.42)); s.egg(Vector3(e * 0.35, 0.205, 0.22) + way * 0.18, Vector3(0.028, 0.028, 0.065), T, Basis(Vector3.UP, e * 0.3 + (k - 1) * 0.42), 7, 5)
		s.egg(Vector3(e * 0.215, 1.225, 0.0), Vector3(0.118, 0.118, 0.118), T, Basis.IDENTITY, 14, 10); s.egg(Vector3(e * 0.225, 1.212, 0.088), Vector3(0.066, 0.034, 0.040), "dark", Basis.IDENTITY, 12, 6)
		s.egg(Vector3(e * 0.215, 1.272, 0.012), Vector3(0.132, 0.058, 0.136), T, Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, e * -0.12), 14, 8)      # (half asleep)
		if e > 0.0 and rude: continue
		s.tube(PackedVector3Array([Vector3(e * 0.25, 0.60, 0.13), Vector3(e * 0.29, 0.44, 0.29), Vector3(e * 0.20, 0.23, 0.36)]), PackedFloat32Array([0.085, 0.062, 0.05]), T, 9)
		for k in 3: s.egg(Vector3(e * 0.20 + (k - 1) * 0.05, 0.205, 0.42), Vector3(0.024, 0.024, 0.055), T, Basis(Vector3.UP, (k - 1) * 0.35), 7, 5)
	# the head: two halves, and what's between them
	s.egg(Vector3(0, 0.815, 0.03), Vector3(0.375, 0.115, 0.31), T, Basis(Vector3.RIGHT, 0.20), 20, 10); s.egg(Vector3(0, 1.025, -0.035), Vector3(0.385, 0.135, 0.33), T, Basis(Vector3.RIGHT, -0.24), 20, 10); s.egg(Vector3(0, 0.92, -0.11), Vector3(0.345, 0.16, 0.20), T, Basis.IDENTITY, 16, 8)
	s.egg(Vector3(0, 0.915, 0.10), Vector3(0.20, 0.085, 0.13), "lantern", Basis.IDENTITY, 14, 8)
	for e in [-1.0, 1.0]: s.egg(Vector3(e * 0.055, 1.125, 0.245), Vector3(0.016, 0.012, 0.012), "dark", Basis.IDENTITY, 7, 5)
	if not s.low:
		for q in [[-0.045, 0.13, 0.078], [0.045, 0.185, 0.060], [0.125, 0.07, 0.040]]:      # (it dribbles)
			var z: float = 0.03 + 0.31 * sqrt(1.0 - pow(q[0] / 0.375, 2.0)); var x: float = q[0]; var wide: float = q[2]
			s.tube(PackedVector3Array([Vector3(x, 0.875, z - 0.13), Vector3(x, 0.850, z - 0.06), Vector3(x + 0.004, 0.795, z + 0.0), Vector3(x + 0.006, 0.725, z - 0.035), Vector3(x + 0.004, 0.70 - q[1] * 0.45, z - 0.045 - q[1] * 0.02), Vector3(x + 0.008, 0.70 - q[1], z + 0.01 + q[1] * 0.05), Vector3(x + 0.008, 0.665 - q[1], z + 0.015 + q[1] * 0.05)]), PackedFloat32Array([0.02, wide * 0.8, wide * 0.62, wide * 0.42, wide * 0.34, wide * 0.48, 0.004]), "honey", 9)
	if rude:
		s.tube(PackedVector3Array([Vector3(0.25, 0.60, 0.13), Vector3(0.41, 0.60, 0.24), Vector3(0.44, 0.76, 0.29)]), PackedFloat32Array([0.085, 0.062, 0.05]), T, 9); s.egg(Vector3(0.44, 0.82, 0.295), Vector3(0.082, 0.072, 0.065), T, Basis.IDENTITY, 10, 7)
		s.tube(PackedVector3Array([Vector3(0.44, 0.86, 0.30), Vector3(0.442, 0.97, 0.305), Vector3(0.445, 1.05, 0.30), Vector3(0.445, 1.085, 0.298)]), PackedFloat32Array([0.031, 0.027, 0.029, 0.008]), T, 8)
		for x in [-0.052, 0.052]: s.egg(Vector3(0.44 + x, 0.875, 0.325), Vector3(0.026, 0.034, 0.038), T, Basis.IDENTITY, 7, 5)
	if p.seed % 3 == 0:                                                         # a hat: a lily pad, naturally
		var rows := []; for l in [[0.42, 1.315], [0.44, 1.335], [0.25, 1.395], [0.02, 1.435]]: rows.append(PackedVector3Array(_ring(9, 1 if s.low else 2).map(func(a): return Vector3(sin(a) * l[0], l[1] + 0.02 * sin(a * 3.0), cos(a) * l[0] - 0.05))))
		s.another(); s.sheet(rows, T)
	s.lamp(Vector3(0, 0.95, 0.42)); s.solid(Vector3(0.86, 1.25, 0.80), Vector3(0, 0.60, 0))


# ---------------------------------------------------------------- roots

static func _roots(parent: Node3D, i: int, ground: Callable) -> Node3D:
	var o: Array = ROOTS[i]; var from: Vector2 = o[0]; var base := Vector3(from.x, ground.call(from.x, from.y), from.y)
	var high := func(q: Vector2) -> float: return ground.call(from.x + q.x, from.y + q.y) - base.y
	var n := MAKER.own("bog roots %d" % i, {"style": "frog", "seed": i + 1, "place": "marsh", "moss": 0.7, "finishes": {"bark": Color("5d4a38")}}, func(s, r, _look, _p):
		for k in o[3]: _root(s, r, high, Vector2.ZERO, deg_to_rad(o[1] + o[2] * ((k + r.randf_range(0.3, 0.7)) / o[3] - 0.5)), o[4] * r.randf_range(0.8, 1.15), o[5] * r.randf_range(0.75, 1.15), LAND.HONEY - base.y, 1 if o.size() > 6 else 0)
		if o.size() > 6: _stump(s, r, o[5] * 1.75), 80.0)
	n.name = "Roots%d" % i; n.position = base; parent.add_child(n); return n


## What's left of one: hollow, and grown over.
static func _stump(s, r, wide: float) -> void:
	var tall: float = r.randf_range(0.5, 0.72); var lean := Vector3(r.randf_range(-0.14, 0.14), 0, r.randf_range(-0.14, 0.14)); var n := 7 if s.low else 16; var rows := []; var a0: float = r.randf() * TAU
	for l in [[-0.25, 1.7], [0.0, 1.45], [0.10, 1.15], [0.24, 0.98], [0.55, 0.92], [1.0, 0.90], [1.0, 0.70], [0.62, 0.60], [0.55, 0.05]]:
		var row := PackedVector3Array()
		for k in n + 1: var a := TAU * (k % n) / n; var bulge := 1.0 + 0.13 * sin(a * 5.0 + a0) + 0.06 * sin(a * 3.0 - a0); var jag := 0.13 * sin(a * 4.0 + a0 * 2.0) + 0.07 * sin(a * 7.0) if l[0] >= 1.0 else 0.0; row.append(lean * maxf(l[0], 0.0) + Vector3(cos(a) * wide * l[1] * bulge, l[0] * tall + jag, sin(a) * wide * l[1] * bulge))
		rows.append(row)
	s.another(); s.sheet(rows, "bark", true); s.solid(Vector3(wide * 1.9, tall, wide * 1.9), lean * 0.5 + Vector3.UP * tall * 0.5)


## One, from [at] towards [way]: in and out of the ground, over the edge, and under the honey at the end. It forks.
static func _root(s, r, high: Callable, at: Vector2, way: float, far: float, thick: float, level: float, forks: int) -> void:
	var steps := 7 if s.low else 14; var pts := PackedVector3Array(); var fat := PackedFloat32Array(); var p := at; var turn := 0.0; var up: float = r.randf_range(0.0, TAU); var fork: Array = []
	for i in steps + 1:
		var t := float(i) / steps; var thin: float = thick * (1.0 - 0.78 * t) * (1.0 + 0.14 * sin(i * 2.7 + up)); var g: float = high.call(p); var arch := 0.13 * sin(t * 9.0 + up) + 0.05
		var y: float = maxf(g + thin * 0.35 + arch * smoothstep(0.0, 0.2, t), level + 0.09 - thin * 0.5 - 0.5 * pow(smoothstep(0.42, 1.0, t), 1.6)); pts.append(Vector3(p.x, y, p.y)); fat.append(maxf(thin, 0.02))
		if i in [int(steps * 0.35), int(steps * 0.6)] and forks < 2: fork.append([p, way + turn + r.randf_range(0.45, 0.85) * (1.0 if fork.size() % 2 == 0 else -1.0), far * (1.0 - t) * 0.85, thin * 0.72])
		turn = clampf(turn + r.randf_range(-0.30, 0.30), -0.6, 0.6); p += Vector2(sin(way + turn), cos(way + turn)) * far / steps
	s.another(); s.tube(pts, fat, "bark", 9)
	if thick > 0.09: for i in range(0, steps - 2, 2): s.ramp(pts[i] + Vector3.UP * fat[i] * 0.9, pts[i + 2] + Vector3.UP * fat[i + 2] * 0.9, fat[i] * 1.7)
	for f in fork: _root(s, r, high, f[0], f[1], f[2], f[3], level, forks + 1)
