extends RefCounted
## Docks in the sky, for the flying dolphins: timber wharves hung off a cliff at a level or two, stairs between them, a gangway
## out to where each dolphin waits, cranes, cargo, lanterns, sheds and feed. Where a deck has ground in reach under it, it stands
## on braced legs; where it hasn't, it's strutted back into the cliff.
##
##   var DOCKS = preload("res://scripts/buildings/harbour.gd")
##   var made = DOCKS.harbour(parent, at, seed, {"snow": 0.6}, ground)   a whole dock. {"berths": 2} for room for two dolphins
##   DOCKS.berths(made)      [{"saddle": Vector3, "land": Vector3, "yaw": float}...]: just what DolphinFerry.build_circuit wants
##   DOCKS.clear(at, ground) is there air enough for a dolphin here? (it hangs 20 m down, and is 32 m across the flippers)
##   DOCKS.wharf(parent, at, Vector2(12, 7), seed, {}, ground)  one deck, with whatever its seed gives it
##   DOCKS.walk(parent, path, {}, ground)                       a boardwalk along any line of points; stairs where it's steep
##   MAKER.piece("dock", "crane")                               any of the bits: crane, lamp, bell_post, bollards, cargo, stall, feed, harness...
##
## [at]: where the back edge of the deck meets the land: origin in the middle of it, +Z out over the drop, y the deck.
## [ground]: (x, z) -> how high the ground is there, in the world; or just how many metres down it is.
## [order] is the same as for a building (snow, colours, place, seed...), and what's on a wharf can be asked for too:
##   {"dock": {"cranes": 2, "cargo": 1.0, "lamps": 3, "stall": true, "open": ["front", "left"], "rail": "rope"}}
## More things to stand about:  PIECES.register("dock", "anchor", func(s, size, r, look): ..., {"room": 1.2})   (or drop a model in
## assets/building_parts/dock/). They take their turn with the rest.
##
## How big a dolphin is, measured from the model, every frame of it flying (props/dolphin_ferry.gd, SIZE 20). Its saddle's in the
## middle at deck height, 6 m wide by 5; it waits nose out, and you walk on over its tail. Each: z from, z to, half as wide, y from, y to.
const DOLPHIN := [[-17.5, -7.0, 5.0, -21.0, -5.7], [-7.0, -4.0, 6.0, -17.0, -2.8], [-4.0, -2.55, 16.5, -17.0, -1.6], [-2.45, 4.0, 16.5, -17.0, 3.2], [4.0, 15.0, 6.0, -17.0, -2.0]]
const ABREAST := 35.0                       # from one dolphin to the next
const GANGWAY := 6.0                        # as wide as the saddle
const PIECES := preload("res://scripts/buildings/pieces.gd")
const REACH := 9.0                          # the longest leg
const BOARD := 0.29

static func _maker(): return load("res://scripts/buildings/building_maker.gd")


static func add() -> void:
	for q in [["crane", _crane, 1.5, 0.0], ["lamp", _lamp, 0.5, 0.0], ["signal", _signal, 0.5, 0.0], ["bell_post", _bell_post, 0.7, 1.0], ["bollards", _bollards, 0.8, 1.0], ["cargo", _cargo, 1.0, 5.0], ["honey", _honey, 0.9, 2.0], ["stall", _stall, 1.6, 0.0], ["net_rack", _net_rack, 1.1, 1.5], ["coil", _coil, 0.6, 1.5], ["feed", _feed, 1.1, 2.0], ["harness", _harness, 1.5, 1.6]]:
		PIECES.register("dock", q[0], q[1], {"room": q[2], "weight": q[3]})
	PIECES.register("bracket", "knee", _knee, {"weight": 0.0}); PIECES.register("roof_weight", "patches", _patches, {"weight": 0.0})


# ------------------------------------------------------------------------------------------------- whole ones

## A whole dock: the main wharf at the level of the land with sheds and a shop on it, a gangway out to each dolphin, a lower wharf
## down some stairs, cranes and cargo. Returns everything it put there.
static func harbour(parent: Node3D, at: Transform3D, seed_ := 0, order := {}, ground: Variant = 40.0) -> Array[Node3D]:
	var MAKER = _maker(); var r := RandomNumberGenerator.new(); r.seed = hash("harbour %d" % seed_); var out: Array[Node3D] = []; var o := order.duplicate(true); o.erase("dock"); o.erase("berths"); var many: int = clampi(order.get("berths", 1), 1, 4)
	var w := snappedf(r.randf_range(21.0, 26.0), 0.5) + ABREAST * (many - 1); var d := snappedf(r.randf_range(12.0, 14.0), 0.5); var hand := 1.0 if r.randf() < 0.5 else -1.0; var side := "right" if hand > 0.0 else "left"
	var first := -ABREAST * (many - 1) * 0.5 + r.randf_range(-2.5, 1.0) * hand; var ways := [[side, d - 2.1, 3.2]]
	for k in many: ways.append(["front", first + k * ABREAST, GANGWAY + 0.5])
	out.append(wharf(parent, at, Vector2(w, d), seed_, o.merged({"dock": {"cranes": mini(2, many + r.randi() % 2), "lamps": 2 + many, "cargo": 1.0, "keep": [Rect2(-w * 0.5, 0, w, 5.8)], "gaps": ways}}), ground))
	var x := -w * 0.5 + 0.8                                                    # what's on it: sheds and a shop, backs to the cliff
	while x < w * 0.5 - 4.6:
		var b: Dictionary = o.duplicate(true); b.merge({"style": "dock", "seed": r.randi() % 24, "base": 0.1, "garden": 0.0, "shape": "plain", "has": {"path": false, "bank": false, "yard": false, "street": false, "guard": false}}, true)
		if not b.has("bays"): b["bays"] = 2 if r.randf() < 0.5 or w * 0.5 - x < 9.0 else 3
		var p: Dictionary = MAKER.roll(b); var g: Rect2 = MAKER.plot(p)
		for k in 8:                                                          # (one that leaves the front half clear to work in)
			if g.size.y < d - 5.0: break
			b.seed += 1; p = MAKER.roll(b); g = MAKER.plot(p)
		if x + g.size.x > w * 0.5 - 0.3: break
		var m: Node3D = MAKER.make(p); m.transform = at * Transform3D(Basis.IDENTITY, Vector3(x - g.position.x, 0.02, 0.35 - g.position.y)); parent.add_child(m); out.append(m); x += g.size.x + r.randf_range(1.2, 3.0)
	for k in many:                                                            # the gangways, long enough for a tail to hang clear of the cliff
		var long := snappedf(maxf(r.randf_range(8.0, 10.0), 16.5 - d), 0.5); var root := at * Transform3D(Basis.IDENTITY, Vector3(first + k * ABREAST, 0, d)); var saddle := root * Vector3(0, 0, long + 2.7); var yaw := at.basis.get_euler().y
		var way := wharf(parent, root, Vector2(GANGWAY, long), seed_ + 1 + k, o.merged({"dock": {"cranes": 0, "lamps": 2, "cargo": 0.0, "stall": false, "open": [], "rail": "rope", "gaps": [["front", 0.0, 4.3]], "front_of": true, "signal": hand}}), ground); out.append(way)
		load("res://scripts/buildings/berth_signal.gd").on(way, Transform3D(Basis(Vector3.UP, 0.0 if hand > 0.0 else PI), Vector3(hand * (GANGWAY * 0.5 - 0.38), 0, long - 0.95)), Vector3(0, 0, long + 2.7), {}, false)      # (may you board?)
		if clear(Transform3D(at.basis, saddle), ground): way.set_meta("berth", {"saddle": saddle, "land": root * Vector3(0, 0, long - 3.5), "yaw": yaw})
		else: push_warning("Dock at %s: not enough air under its gangway for a dolphin (it needs 21 m)." % at.origin)
	var down := snappedf(r.randf_range(2.2, 3.4), 0.1); var lw := snappedf(r.randf_range(10.0, 13.0), 0.5); var ld := snappedf(r.randf_range(8.0, 10.0), 0.5)       # the lower wharf, past the side of the first, and the stairs down
	var low := at * Transform3D(Basis.IDENTITY, Vector3(hand * (w * 0.5 + down * 1.5 + lw * 0.5), -down, d - ld + 0.6))
	out.append(wharf(parent, low, Vector2(lw, ld), seed_ + 9, o.merged({"dock": {"cranes": 1, "lamps": 2, "cargo": 0.9, "gaps": [["left" if hand > 0.0 else "right", ld - 2.7, 3.2]], "open": ["front"]}}), ground))
	out.append_array(walk(parent, PackedVector3Array([at * Vector3(hand * w * 0.5, 0, d - 2.1), at * Vector3(hand * (w * 0.5 + down * 1.5), -down, d - 2.1)]), o.merged({"wide": 2.8}), ground))
	return out


## Where the dolphins wait, out of what harbour() made: the middle of the saddle, where you're set down, and which way it faces.
static func berths(made: Array) -> Array:
	return made.filter(func(n): return n.has_meta("berth")).map(func(n): return n.get_meta("berth"))


## Is there air enough for a dolphin with its saddle at [at] (nose along +Z)?
static func clear(at: Transform3D, ground: Variant) -> bool:
	for q in DOLPHIN:
		if not ground is Callable:
			if -q[3] > float(ground): return false
			continue
		for i in 5:
			for j in 3:
				var p := at * Vector3(lerpf(-q[2], q[2], i / 4.0), 0, lerpf(q[0], q[1], j / 2.0))
				if float(ground.call(p.x, p.z)) > at.origin.y + (q[3] if absf(i - 2.0) < 1.5 or q[2] < 10.0 else -5.0): return false
	return true


## One deck, [size].x along the land and [size].y out from it.
static func wharf(parent: Node3D, at: Transform3D, size: Vector2, seed_ := 0, order := {}, ground: Variant = 4.0) -> Node3D:
	var how: Dictionary = {"cranes": -1, "lamps": -1, "cargo": 0.7, "stall": null, "open": ["front"], "gaps": [], "keep": [], "rail": "", "front_of": false}; how.merge(order.get("dock", {}), true)
	var nx := maxi(1, roundi(size.x / 3.3)); var nz := maxi(1, roundi(size.y / 3.2)); var legs := []                              # how far down each leg goes; 0 if there's nothing in reach to stand on
	for j in nz + 1:
		var row := PackedFloat32Array()
		for i in nx + 1:
			var q := at * Vector3((float(i) / nx - 0.5) * (size.x - 0.5), 0, 0.25 + float(j) / nz * (size.y - 0.5)); var far: float = q.y - float(ground.call(q.x, q.z)) if ground is Callable else float(ground)
			row.append(snappedf(maxf(far, 0.35), 0.1) if far < REACH else 0.0)
		legs.append(row)
	var o := order.duplicate(true); o.erase("dock"); o.merge({"style": "dock", "seed": seed_})
	var root: Node3D = _maker().own("wharf %s %s %s" % [size, legs, var_to_str(how)], o, func(s, r, look, p): _wharf(s, r, look, size, legs, how), maxf(70.0, size.length() * 6.0))
	root.name = "Wharf"; root.transform = at; parent.add_child(root); var p: Dictionary = _maker().roll(o)
	if p.snow > 0.03: load("res://scripts/buildings/downdraft.gd").on(root, Transform3D.IDENTITY, size, p.snow, p.cover == "ash", root.get_node("Body"))
	return root


## Boards along [path]: level or sloping it's a walk, steeper than that it's a flight of stairs. order: {"wide": 2.4, "rail": "rope"/"poles"/"none"}
static func walk(parent: Node3D, path: PackedVector3Array, order := {}, ground: Variant = 4.0) -> Array[Node3D]:
	var out: Array[Node3D] = []; var o := order.duplicate(true); var wide: float = o.get("wide", 2.4); var rail: String = o.get("rail", "poles"); o.erase("wide"); o.erase("rail"); o.erase("dock"); o.merge({"style": "dock", "seed": 1})
	for i in path.size() - 1:
		var a := path[i]; var b := path[i + 1]; var flat := Vector3(b.x - a.x, 0, b.z - a.z); var all := flat.length(); var dir := flat.normalized(); var many := maxi(1, ceili(all / 12.0))
		for k in many:
			var from := a.lerp(b, float(k) / many); var to := a.lerp(b, float(k + 1) / many); var long := snappedf(all / many, 0.01); var fall := snappedf(to.y - from.y, 0.01); var legs := PackedFloat32Array(); var n := maxi(1, roundi(long / 3.0))
			for j in n + 1: var q := from.lerp(to, float(j) / n); var far: float = q.y - float(ground.call(q.x, q.z)) if ground is Callable else float(ground); legs.append(snappedf(maxf(far, 0.3), 0.1) if far < REACH else 0.0)
			var root: Node3D = _maker().own("walk %s %s %s %s %s" % [long, fall, wide, rail, legs], o, func(s, r, _look, _p): _walk(s, r, long, fall, wide, rail, legs), 70.0)
			root.name = "Walk"; root.transform = Transform3D(Basis(dir.cross(Vector3.UP) * -1.0, Vector3.UP, dir), from); parent.add_child(root); out.append(root)
	return out


# ------------------------------------------------------------------------------------------------- the deck

static func _wharf(s, r, look: Dictionary, size: Vector2, legs: Array, how: Dictionary) -> void:
	var w := size.x; var d := size.y; var nz := legs.size() - 1; var nx: int = legs[0].size() - 1; var xs := []; var zs := []
	for i in nx + 1: xs.append((float(i) / nx - 0.5) * (w - 0.5))
	for j in nz + 1: zs.append(0.25 + float(j) / nz * (d - 0.5))
	_boards(s, r, Vector3(0, 0, d * 0.5), Vector2(w, d), 0.04 if how.front_of else 0.16); s.solid(Vector3(w, 0.34, d + (0.3 if how.front_of else 0.0)), Vector3(0, -0.17, d * 0.5 - (0.15 if how.front_of else 0.0)))
	for z in zs: s.tube(PackedVector3Array([Vector3(-w * 0.5 - r.randf_range(0.25, 0.5), -0.22, z), Vector3(w * 0.5 + r.randf_range(0.25, 0.5), -0.22, z)]), 0.125, "bark", 7)
	for x in xs: s.box(Vector3(0.17, 0.22, d + (0.0 if how.front_of else 0.3)), Vector3(x, -0.45, d * 0.5 + (0.0 if how.front_of else 0.1)), "wood")
	for j in nz + 1:
		for i in nx + 1:
			var far: float = legs[j][i]; var x: float = xs[i]; var z: float = zs[j]
			if far > 0.0:
				if far > 0.5: s.post(Vector3(x, -far - 0.35, z), far + 0.05, 0.15, "bark", 9)
				if i < nx and (j == nz or j == 0) and legs[j][i + 1] > 0.0: _brace(s, Vector3(x, 0, z), Vector3(xs[i + 1], 0, z), far, legs[j][i + 1])
				if j < nz and (i == 0 or i == nx) and legs[j + 1][i] > 0.0: _brace(s, Vector3(x, 0, z), Vector3(x, 0, zs[j + 1]), far, legs[j + 1][i])
			elif how.front_of: continue                                      # (a gangway off the front of another: see below)
			elif j > 0:                                                     # nothing under it: a strut, down and back into the rock
				var foot := Vector3(x, -minf(z * 0.95, 6.0) - 0.4, 0.05 if j == nz or nz < 3 else -0.1)
				s.tube(PackedVector3Array([Vector3(x, -0.40, z - 0.1), foot]), 0.13 if j == nz else 0.105, "bark", 8)
				if j == nz and not s.low: s.beam(Vector3(x, -0.5, z * 0.45), Vector3(x, lerpf(-0.4, foot.y, 0.52), z * 0.48), 0.12, 0.12, "wood")
				if j == nz and i < nx and not s.low: s.beam(Vector3(x, lerpf(-0.4, foot.y, 0.45), z * 0.55), Vector3(xs[i + 1], lerpf(-0.4, foot.y, 0.45), z * 0.55), 0.10, 0.14, "wood")
			elif not s.low: s.post(Vector3(x, -1.5, 0.12), 1.4, 0.13, "bark", 8)
	if how.front_of and legs[nz][0] <= 0.0:                                   # hung out over nothing: ropes from two tall posts at its root, and a truss under it
		for k in [-1.0, 1.0]:
			var x: float = k * (w * 0.5 + 0.12); var top := Vector3(x, 3.7, 0.15); s.post(Vector3(x, -1.0, 0.15), 4.7, 0.14, "bark", 9); s.solid(Vector3(0.28, 3.7, 0.28), Vector3(x, 1.85, 0.15)); s.cushion(Vector2(0.3, 0.3), top, s.snow * 0.16)
			for q in [0.55, 0.97]: s.tube(PackedVector3Array([top - Vector3(0, 0.15, 0), Vector3(x, -0.05, d * q)]), 0.032, "rope", 6)
			s.beam(Vector3(k * w * 0.36, -0.5, 0), Vector3(k * w * 0.36, -1.25, d * 0.45), 0.13, 0.17, "wood"); s.beam(Vector3(k * w * 0.36, -1.25, d * 0.45), Vector3(k * w * 0.36, -0.45, d - 0.1), 0.13, 0.17, "wood"); s.beam(Vector3(k * w * 0.36, -0.4, d * 0.45), Vector3(k * w * 0.36, -1.3, d * 0.45), 0.12, 0.12, "wood")
		s.beam(Vector3(-w * 0.5 - 0.35, 3.5, 0.15), Vector3(w * 0.5 + 0.35, 3.5, 0.15), 0.15, 0.17, "wood"); s.beam(Vector3(-w * 0.42, -1.25, d * 0.45), Vector3(w * 0.42, -1.25, d * 0.45), 0.13, 0.13, "wood")
	var taken: Array = how.keep.duplicate()
	for e in [["front", Vector3(-w * 0.5, 0, d), 0.0, w], ["left", Vector3(-w * 0.5, 0, 0), -PI * 0.5, d], ["right", Vector3(w * 0.5, 0, d), PI * 0.5, d]]:
		var gaps := []
		for g in how.gaps:
			if g[0] == e[0]:                                             # (measured from the middle of the front, or along a side from the land)
				var mid: float = g[1] + w * 0.5 if e[0] == "front" else g[1] if e[0] == "left" else d - g[1]
				gaps.append(Vector2(mid - g[2] * 0.5, mid + g[2] * 0.5))
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, e[2]), e[1])
		_edge(s, r, e[3], e[0] in how.open, gaps, how.rail if how.rail != "" else ("rope" if int(s.lumps.seed) % 3 == 0 else "poles")); s.at = was
	for g in how.gaps:                                                        # (and nothing in the way of the ways on)
		if how.front_of: break
		var in_: float = maxf(g[2] * 0.5, 2.8); var at_: Vector3 = Vector3(g[1], 0, d) if g[0] == "front" else Vector3(w * 0.5 * (1.0 if g[0] == "right" else -1.0), 0, g[1]); var half := Vector2(g[2] * 0.5 + 0.2, in_) if g[0] == "front" else Vector2(in_, g[2] * 0.5 + 0.2); taken.append(Rect2(at_.x - half.x, at_.z - half.y, half.x * 2.0, half.y * 2.0))
	var cranes: int = how.cranes if how.cranes >= 0 else (1 if w > 6.5 and r.randf() < 0.8 else 0); var e: float = 1.0 if r.randf() < 0.5 else -1.0
	for k in cranes: _stand(s, r, look, "crane", taken, [Vector3(e * (w * 0.5 - 1.2), 0, d - 1.0), Vector3(e * (w * 0.5 - 4.0), 0, d - 1.0), Vector3(-e * (w * 0.5 - 1.2), 0, d - 1.0), Vector3(-e * (w * 0.5 - 4.0), 0, d - 1.0)], 0.0); e = -e
	var lamps: int = how.lamps if how.lamps >= 0 else (1 if w * d > 30.0 else 0); var corners := [Vector3(-e * (w * 0.5 - 0.35), 0, d - 0.35), Vector3(e * (w * 0.5 - 0.35), 0, d * 0.52), Vector3(-e * (w * 0.5 - 0.35), 0, d * 0.45), Vector3(e * (w * 0.5 - 0.35), 0, d - 0.35)]
	if how.front_of:                                                          # rope bolsters for the saddle to nudge up against, and a light each side to steer by
		corners = [Vector3(-w * 0.5 + 0.38, 0, d - 0.95), Vector3(w * 0.5 - 0.38, 0, d - 0.95)]
		for i in (0 if s.low else 5): var bx := (i - 2) * w * 0.19; s.tube(PackedVector3Array([Vector3(bx, -0.12, d + 0.0), Vector3(bx, -0.28, d + 0.02), Vector3(bx, -0.80, d + 0.02), Vector3(bx, -0.94, d + 0.0)]), PackedFloat32Array([0.03, 0.13, 0.13, 0.03]), "rope", 8)
	if how.get("signal", 0.0) != 0.0:                                          # (its lights and its smoke: berth_signal.gd)
		var by: float = how.signal; _stand(s, r, look, "signal", taken, [Vector3(by * (w * 0.5 - 0.38), 0, d - 0.95)], 0.0 if by > 0.0 else PI); corners = [Vector3(-by * (w * 0.5 - 0.38), 0, d - 0.95)]; lamps = mini(lamps, 1)
	for k in lamps: _stand(s, r, look, "lamp", taken, corners.slice(k), (PI if corners[k].x > 0.0 else 0.0))
	if how.stall if how.stall != null else (w > 9.0 and how.keep.is_empty() and r.randf() < 0.6): _stand(s, r, look, "stall", taken, [Vector3(-w * 0.28, 0, 1.5), Vector3(w * 0.28, 0, 1.5)], 0.0)
	var spots := []                                                            # the rest wherever there's room round the edges, with a way through the middle
	for i in int(w / 1.5): spots.append([Vector3(-w * 0.5 + 1.0 + i * 1.5, 0, d - 0.95), 0.0]); spots.append([Vector3(-w * 0.5 + 1.0 + i * 1.5, 0, 0.95), 0.0])
	if w > 5.0:
		for i in int(d / 1.5): spots.append([Vector3(-w * 0.5 + 0.95, 0, 1.0 + i * 1.5), PI * 0.5]); spots.append([Vector3(w * 0.5 - 0.95, 0, 1.0 + i * 1.5), -PI * 0.5])
	if how.front_of: spots = spots.filter(func(q): return q[0].z > 2.0 and absf(q[0].x) > 0.4)
	for q in spots:
		if r.randf() > how.cargo * 0.62: r.randf(); continue
		var it: Dictionary = PIECES.pick("dock", "", r); _stand(s, r, look, it.get("name", "cargo"), taken, [q[0]], q[1] + r.randf_range(-0.12, 0.12), 0.8 if w < 5.0 else 1.0)


## Put a piece in the first of [spots] that's free.
static func _stand(s, r, look: Dictionary, name: String, taken: Array, spots: Array, turn: float, squeeze := 1.0) -> void:
	var it: Dictionary = PIECES.pick("dock", "", r, name)
	if it.is_empty(): return
	var room: float = it.get("room", 1.0) * squeeze
	for at: Vector3 in spots:
		var box := Rect2(at.x - room * 0.5, at.z - room * 0.5, room, room)
		if taken.any(func(q): return q.intersects(box)): continue
		taken.append(box); var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, turn), at); PIECES.draw(it, s, Vector3(room, 1.4, room), r, look); s.at = was
		return


## Planks, running out from the land: no two the same length, width or colour, and not all of them flat.
static func _boards(s, r, mid: Vector3, size: Vector2, past := 0.16) -> void:
	if s.low:
		s.box(Vector3(size.x, 0.14, size.y), mid - Vector3(0, 0.07, 0), "wood")
		return
	s.box(Vector3(size.x - 0.1, 0.03, size.y - 0.1), mid - Vector3(0, 0.10, 0), "dark"); var n := int(size.x / BOARD); var each := size.x / n
	for i in n:
		var x := mid.x - size.x * 0.5 + (i + 0.5) * each; var z0: float = mid.z - size.y * 0.5 + r.randf_range(-0.05, 0.02); var end: float = mid.z + size.y * 0.5 + r.randf_range(-0.03, past); var cut: float = lerpf(z0, end, r.randf_range(0.3, 0.7)) if size.y > 4.0 else end
		for q in ([[z0, cut], [cut, end]] if cut < end else [[z0, end]]):
			var long: float = q[1] - q[0] - 0.012; s.box(Vector3(each - 0.016, 0.075, long), Vector3(x + r.randf_range(-0.004, 0.004), mid.y - 0.0375 + r.randf_range(-0.010, 0.010), (q[0] + q[1]) * 0.5), "wood" if r.randf() < 0.85 else "floor", Basis(Vector3.UP, r.randf_range(-0.004, 0.004)) * Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)))
	if s.snow > 0.05:                                                        # snow on it, where nobody's walked (till a dolphin blows it off)
		s.drift = true
		for i in int(size.x * size.y / 9.0):
			var b: float = r.randf_range(0.7, 1.5); s.cushion(Vector2(b * 1.4, b), mid + Vector3(r.randf_range(-0.5, 0.5) * (size.x - b * 1.4), 0.0, r.randf_range(-0.5, 0.5) * (size.y - b)), s.snow * 0.13)
		s.drift = false


## Crossed timbers between two legs, one lot to every 2.6 m of drop, with a rail between.
static func _brace(s, a: Vector3, b: Vector3, down_a: float, down_b: float) -> void:
	var far := minf(down_a, down_b)
	if far < 1.1: return
	var n := maxi(1, roundi(far / 2.8)); var each := (far - 0.35) / n
	for k in n:
		var y0 := -0.45 - k * each; var y1 := y0 - each + 0.1; s.beam(a + Vector3(0, y0, 0), b + Vector3(0, y1, 0), 0.07, 0.13, "wood"); s.beam(a + Vector3(0, y1, 0), b + Vector3(0, y0, 0), 0.07, 0.13, "wood")
		if not s.low or k == 0: s.beam(a + Vector3(0, y1 - 0.05, 0), b + Vector3(0, y1 - 0.05, 0), 0.10, 0.15, "wood")


## One edge of a deck, left to right along +X from here with the drop at +Z. Open: posts to tie up to, wide enough apart to
## get aboard between. Else a rail, but for the [gaps].
static func _edge(s, r, long: float, open: bool, gaps: Array, rail: String) -> void:
	var n := maxi(1, roundi(long / (2.9 if open else 1.9))); var posts := []
	for i in n + 1: posts.append(clampf(long * i / n, 0.13, long - 0.13))
	for g in gaps:
		posts = posts.filter(func(x): return x < g.x - 0.05 or x > g.y + 0.05)
		for x in [g.x, g.y]:
			if x > 0.1 and x < long - 0.1: posts.append(x)
	posts.sort()
	for i in posts.size():
		var x: float = posts[i]; _stub(s, r, Vector3(x, 0, -0.13), 0.62 if open else 1.02, open)
		if i == posts.size() - 1: continue
		var x1: float = posts[i + 1]; var mid := (x + x1) * 0.5
		if gaps.any(func(g): return mid > g.x and mid < g.y): continue
		if open:                                                             # a log along the edge, so nothing rolls off
			s.tube(PackedVector3Array([Vector3(x + 0.1, 0.08, -0.10), Vector3(x1 - 0.1, 0.08, -0.10)]), 0.075, "bark", 6)
		else:
			_rail(s, Vector3(x, 0, -0.13), Vector3(x1, 0, -0.13), rail)


static func _rail(s, a: Vector3, b: Vector3, kind: String) -> void:
	for y in [0.88, 0.48]:
		var line := PackedVector3Array(); var sag := 0.10 if kind == "rope" else 0.0
		for i in ((3 if s.low else 7) if kind == "rope" else 2): var t: float = i / (2.0 if s.low else 6.0) if kind == "rope" else float(i); line.append(a.lerp(b, t) + Vector3(0, y - sag * 4.0 * t * (1.0 - t), 0))
		s.tube(line, 0.028 if kind == "rope" else 0.052, "rope" if kind == "rope" else "bark", 6)
	var along := b - a; var flat := Vector3(along.x, 0, along.z); var pts := PackedVector3Array(); var out := flat.normalized().cross(Vector3.UP) * 0.07
	for q in [a, b]:
		for k in [-1.0, 1.0]: pts.append(q + out * k); pts.append(q + out * k + Vector3(0, 0.95, 0))
	s.hull(pts)


## The top of a pile: rope round it, snow on it.
static func _stub(s, r, at: Vector3, high: float, big := false) -> void:
	var fat := 0.15 if big else 0.10; var tall: float = high * r.randf_range(0.92, 1.12); s.post(at - Vector3(0, 0.55, 0), tall + 0.55, fat, "bark", 9); s.solid(Vector3(fat * 2.0, tall, fat * 2.0), at + Vector3(0, tall * 0.5, 0))
	if s.low: return
	s.turned(PackedVector2Array([Vector2(fat, 0), Vector2(fat * 0.86, 0.025), Vector2(0, 0.03)]), at + Vector3(0, tall, 0), "straw", 9); s.cushion(Vector2(fat, fat) * 2.3, at + Vector3(0, tall + 0.02, 0), s.snow * 0.16)
	for k in (4 if big else 2): s.turned(PackedVector2Array([Vector2(fat * 1.02, 0), Vector2(fat * 1.02 + 0.022, 0.016), Vector2(fat * 1.02, 0.034)]), at + Vector3(0, tall * (0.42 if big else 0.70) + k * 0.036, 0), "rope", 9)


static func _walk(s, r, long: float, fall: float, wide: float, rail: String, legs: PackedFloat32Array) -> void:
	var slope := absf(fall) / maxf(long, 0.01); var n := legs.size() - 1; var hw := wide * 0.5; var line := func(z: float) -> float: return fall * z / long
	for k in [-1.0, 1.0]: s.beam(Vector3(k * (hw - 0.14), -0.22, 0), Vector3(k * (hw - 0.14), fall - 0.22, long), 0.12, 0.26, "wood")
	if slope > 0.22:                                                         # stairs: treads you can see between
		var many := maxi(1, roundi(absf(fall) / 0.19)); var tread := long / many
		for i in many:
			var z := (i + 0.5) * tread; var y: float = line.call(z) - 0.02 + (absf(fall) / many * 0.5); s.box(Vector3(wide, 0.065, tread + 0.05), Vector3(r.randf_range(-0.02, 0.02), y - 0.03, z), "wood")
			if s.snow > 0.05 and not s.low:
				for k in [-1.0, 1.0]: s.cushion(Vector2(wide * r.randf_range(0.15, 0.3), tread), Vector3(k * wide * 0.38, y, z), s.snow * 0.12)
		var a := Vector3(0, minf(0.0, fall), long if fall < 0.0 else 0.0); var b := Vector3(0, maxf(0.0, fall), 0.0 if fall < 0.0 else long); s.ramp(a, b, wide)
	else:
		var many := 2 if s.low else int(long / BOARD)
		for i in many: var z := (i + 0.5) / many * long; s.box(Vector3(wide + r.randf_range(-0.05, 0.14), 0.07, long / many - 0.016), Vector3(r.randf_range(-0.03, 0.03), line.call(z) - 0.035 + r.randf_range(-0.008, 0.008), z), "wood" if r.randf() < 0.85 else "floor", Basis(Vector3.UP, r.randf_range(-0.02, 0.02)) * Basis(Vector3.RIGHT, -atan2(fall, long)))
		var pts := PackedVector3Array()
		for k in [-1.0, 1.0]:
			for y in [0.0, -0.3]: pts.append(Vector3(k * hw, y, 0)); pts.append(Vector3(k * hw, fall + y, long))
		s.hull(pts)
	for j in n + 1:
		var z := clampf(long * j / n, 0.12, long - 0.12); var y: float = line.call(z); s.tube(PackedVector3Array([Vector3(-hw - 0.22, y - 0.42, z), Vector3(hw + 0.22, y - 0.42, z)]), 0.09, "bark", 6)
		for k in [-1.0, 1.0]:
			var foot := Vector3(k * (hw - 0.06), y, z)
			if legs[j] > 0.5: s.post(foot - Vector3(0, legs[j] + 0.3, 0), legs[j], 0.11, "bark", 8)
			if rail != "none":
				_stub(s, r, foot, 1.0)
				if j < n: var z1 := clampf(long * (j + 1) / n, 0.12, long - 0.12); _rail(s, foot, Vector3(foot.x, line.call(z1), z1), rail)
		if legs[j] > 1.4: _brace(s, Vector3(-hw + 0.06, y, z), Vector3(hw - 0.06, y, z), legs[j], legs[j])


# ------------------------------------------------------------------------------------------------- what stands on it (+Z is the edge)

## A windlass crane: a mast, a jib out over the edge, a drum with a wheel you can lean on, and whatever's on the hook, swinging.
static func _crane(s, _size: Vector3, r, look: Dictionary) -> void:
	var up: float = r.randf_range(2.5, 3.0); var tip := Vector3(0, up + r.randf_range(0.7, 1.3), r.randf_range(2.7, 3.4)); var head := Vector3(0, up, 0)
	for q in [[Vector3(-0.65, 0.09, 0), Vector3(0.65, 0.09, 0)], [Vector3(0, 0.09, -0.85), Vector3(0, 0.09, 0.6)]]: s.beam(q[0], q[1], 0.24, 0.20, "wood")
	s.box(Vector3(0.27, up + 0.25, 0.27), Vector3(0, (up + 0.25) * 0.5, 0), "bark"); s.solid(Vector3(0.6, up, 0.7), Vector3(0, up * 0.5, -0.1))
	for q in [Vector3(-0.55, 0.2, 0), Vector3(0.55, 0.2, 0), Vector3(0, 0.2, -0.75)]: s.beam(q, Vector3(0, up * 0.46, 0), 0.12, 0.13, "wood")
	s.beam(Vector3(0, up * 0.52, 0.05), tip, 0.19, 0.22, "wood"); s.beam(Vector3(0, up * 0.52, 0.05).lerp(tip, 0.45) + Vector3(0, 0.05, 0), head + Vector3(0, 0.1, 0), 0.10, 0.10, "wood"); s.tube(PackedVector3Array([head + Vector3(0, 0.2, 0), tip + Vector3(0, 0.08, 0)]), 0.022, "rope", 5)
	var drum := Vector3(0, 0.95, -0.42); s.tube(PackedVector3Array([drum - Vector3(0.34, 0, 0), drum + Vector3(0.34, 0, 0)]), 0.13, "rope", 9)
	for k in [-1.0, 1.0]: s.beam(Vector3(k * 0.38, 0.15, -0.55), Vector3(k * 0.38, 1.15, -0.36), 0.09, 0.14, "wood")
	if not s.low:
		var hub := drum + Vector3(0.50, 0, 0)                                # the wheel: spokes with their ends poking out, to put your horns behind
		s.tube(PackedVector3Array([drum, hub + Vector3(0.08, 0, 0)]), 0.05, "dark", 6)
		for k in 8: var a := TAU * k / 8.0; var u := Vector3(0, cos(a), sin(a)); var b := a + TAU / 8.0; s.tube(PackedVector3Array([hub, hub + u * 0.62]), 0.026, "wood", 5); s.beam(hub + u * 0.45, hub + Vector3(0, cos(b), sin(b)) * 0.45, 0.06, 0.07, "wood")
	s.tube(PackedVector3Array([drum + Vector3(0, 0.12, 0), head + Vector3(0, 0.22, -0.05)]), 0.018, "rope", 4)
	var hangs := tip - Vector3(0, 0.12, 0); var drop: float = r.randf_range(1.3, 2.1); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0.03), Vector2(0.09, 0.13), Vector2(0, 0.16)]), hangs - Vector3(0, 0.16, 0), "dark", 9)
	s.hang(hangs.y, 0.0, 0.16); var hook := hangs - Vector3(0, drop, 0); s.tube(PackedVector3Array([hangs, hook]), 0.020, "rope", 4); s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.05, 0.10), Vector2(0, 0.14)]), hook - Vector3(0, 0.02, 0), "dark", 7)
	if r.randf() < 0.6: _net(s, r, hook)
	else:
		var b: float = r.randf_range(0.6, 0.8); _box(s, hook - Vector3(0, 0.55 + b * 0.5, 0), Vector3(b * 1.15, b * 0.8, b), r)
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]: s.tube(PackedVector3Array([hook, hook - Vector3(-x * b * 0.56, 0.55 + b * 0.1, -z * b * 0.49)]), 0.012, "rope", 3)
	s.unhang()


## A bundle in a net.
static func _net(s, r, top: Vector3) -> void:
	var b := 0.48; var mid := top - Vector3(0, 0.52 + b, 0); var rows := PackedVector2Array([Vector2(0, -b), Vector2(b * 0.62, -b * 0.80), Vector2(b, -b * 0.18), Vector2(b * 0.90, b * 0.38), Vector2(b * 0.44, b * 0.86), Vector2(0, b)])
	s.turned(rows, mid, "straw", 10)
	if s.low: return
	for k in 10:
		for turn in [0.5, -0.5]:
			var line := PackedVector3Array()
			for i in rows.size(): var a: float = TAU * k / 10.0 + turn * i * 0.55; line.append(mid + Vector3(sin(a) * (rows[i].x + 0.012), rows[i].y, cos(a) * (rows[i].x + 0.012)))
			line.append(top); s.tube(line, 0.011, "rope", 3)


static func _box(s, mid: Vector3, size: Vector3, r) -> void:
	s.box(size, mid, "wood" if r.randf() < 0.6 else "door")
	if s.low: return
	for k in [-1.0, 1.0]:
		for y in [-0.42, 0.42]: s.box(Vector3(size.x * 1.03, 0.07, 0.03), mid + Vector3(0, size.y * y, k * size.z * 0.5), "bark"); s.box(Vector3(0.03, 0.07, size.z * 1.03), mid + Vector3(k * size.x * 0.5, size.y * y, 0), "bark")
		s.beam(mid + Vector3(-size.x * 0.44, -size.y * 0.4, k * size.z * 0.5), mid + Vector3(size.x * 0.44, size.y * 0.4, k * size.z * 0.5), 0.03, 0.07, "bark")


## Boxes on boxes, sacks thrown on top.
static func _cargo(s, size: Vector3, r, _look: Dictionary) -> void:
	var b: float = r.randf_range(0.52, 0.72); var y := 0.0; var high: int = 1 + r.randi() % 3
	for k in high:
		var each: float = b * (1.0 - 0.10 * k); var turn := Basis(Vector3.UP, r.randf_range(-0.25, 0.25)); var was: Transform3D = s.at; s.at = was * Transform3D(turn, Vector3(r.randf_range(-0.06, 0.06) * k, y, r.randf_range(-0.05, 0.05) * k)); s.loosen("wood", {"size": Vector3(each, each, each)}); _box(s, Vector3(0, each * 0.42, 0), Vector3(each * 1.15, each * 0.84, each), r); s.fixed(); s.at = was; y += each * 0.84
	s.cushion(Vector2(b * 0.9, b * 0.8), Vector3(0, y - 0.01, 0), s.snow * 0.18); s.solid(Vector3(b * 1.15, y, b), Vector3(0, y * 0.5, 0))
	if size.x > 0.9 and high < 3:
		for k in 1 + r.randi() % 2: var at := Vector3((k * 2 - 1) * b * 0.95, 0, r.randf_range(-0.1, 0.2)); s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.25, 0.05), Vector2(0.27, 0.22), Vector2(0.17, 0.42), Vector2(0.05, 0.48), Vector2(0.09, 0.56)]), at, "cream", 10); s.turned(PackedVector2Array([Vector2(0.066, 0), Vector2(0.074, 0.03)]), at + Vector3(0, 0.465, 0), "rope", 8)


## Honey, waiting to go: pots with cloths tied over them and one that's been got at.
static func _honey(s, _size: Vector3, r, _look: Dictionary) -> void:
	for k in 4:
		var a: float = TAU * k / 4.0 + r.randf() * 0.5; var at := Vector3(sin(a), 0, cos(a)) * 0.27; var b: float = r.randf_range(0.19, 0.24); var open: bool = k == 0
		s.loosen("clay", {"size": Vector3.ONE * b * 2.0}); s.turned(PackedVector2Array([Vector2(b * 0.62, 0), Vector2(b, b * 0.7), Vector2(b * 0.94, b * 1.5), Vector2(b * 0.62, b * 1.95), Vector2(b * 0.70, b * 2.1), Vector2(b * 0.52, b * 2.1)]), at, "jar", 12)
		if open: s.turned(PackedVector2Array([Vector2(b * 0.60, 0), Vector2(0, 0.03)]), at + Vector3(0, b * 2.02, 0), "honey_lit", 10); s.turned(PackedVector2Array([Vector2(0.02, 0), Vector2(0.045, 0.05), Vector2(0.03, b * 0.8)]), at + Vector3(sin(a) * b * 0.82, b * 1.25, cos(a) * b * 0.82), "honey_lit", 6)
		else: s.turned(PackedVector2Array([Vector2(b * 0.82, 0), Vector2(b * 0.74, 0.05), Vector2(0, 0.10)]), at + Vector3(0, b * 2.05, 0), "cloth", 10)
		s.fixed()
	s.solid(Vector3(0.9, 0.45, 0.9), Vector3(0, 0.22, 0))


## A post with an arm each side and a lantern on each. (Not red ones: on a dock red means wait. See _signal.)
static func _lamp(s, _size: Vector3, r, look: Dictionary) -> void:
	var up := 3.1; s.post(Vector3(0, -0.4, 0), up + 0.4, 0.075, "bark", 8); s.solid(Vector3(0.2, up, 0.2), Vector3(0, up * 0.5, 0)); s.beam(Vector3(-0.62, up - 0.18, 0), Vector3(0.62, up - 0.18, 0), 0.07, 0.09, "wood"); s.cushion(Vector2(1.2, 0.12), Vector3(0, up - 0.13, 0), s.snow * 0.12)
	for k in [-1.0, 1.0]:
		if not s.low: s.beam(Vector3(0, up - 0.62, 0), Vector3(k * 0.42, up - 0.22, 0), 0.05, 0.06, "wood")
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(k * 0.54, up - 0.22, 0)); PIECES.draw(PIECES.pick("hanging", "", r, "round_lantern"), s, Vector3(0.5, 0.7, 0.5), r, look.merged({"lantern": "lantern"}, true)); s.at = was
	s.lamp(Vector3(0, up - 0.75, 0))


## Red smoke or green: a fire bowl on a post, two lantern cages on an arm, and the jars the powder comes out of. What's alight is
## berth_signal.gd's business, so TOP and LAMPS there have to agree with this.
static func _signal(s, _size: Vector3, r, _look: Dictionary) -> void:
	var up := 3.42; s.post(Vector3(0, -0.4, 0), up + 0.4, 0.10, "bark", 9); s.solid(Vector3(0.26, up, 0.26), Vector3(0, up * 0.5, 0))
	for y in [0.45, 1.75, 3.05]: s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.122, 0.015), Vector2(0.122, 0.075), Vector2(0.10, 0.09)]), Vector3(0, y, 0), "bronze", 9)
	s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.09, 0.03), Vector2(0.07, 0.08), Vector2(0.24, 0.17), Vector2(0.34, 0.33), Vector2(0.36, 0.36), Vector2(0.31, 0.36), Vector2(0.27, 0.27), Vector2(0.0, 0.25)]), Vector3(0, up - 0.04, 0), "bronze", 12)
	for i in (3 if s.low else 9): var a: float = i * 2.4; var far: float = 0.17 * sqrt(i / 9.0); s.box(Vector3(0.10, 0.07, 0.09), Vector3(cos(a) * far, up + 0.24 + 0.03 * r.randf(), sin(a) * far), "dark")
	s.beam(Vector3(0, up - 0.10, 0), Vector3(0.62, up - 0.06, 0), 0.07, 0.09, "wood"); s.cushion(Vector2(0.6, 0.10), Vector3(0.34, up - 0.02, 0), s.snow * 0.08)
	if not s.low: s.beam(Vector3(0, up - 0.62, 0), Vector3(0.40, up - 0.12, 0), 0.05, 0.06, "wood"); s.tube(PackedVector3Array([Vector3(0.52, up - 0.10, 0), Vector3(0.52, 2.16, 0)]), 0.012, "rope", 4)
	for y in [3.02, 2.46]:
		for k in [0.155, -0.185]: s.turned(PackedVector2Array([Vector2(0.0, 0), Vector2(0.115, 0), Vector2(0.13, 0.03) if k < 0.0 else Vector2(0.10, 0.03), Vector2(0.0, 0.045)]), Vector3(0.52, y + k, 0), "dark", 9)
		for i in (0 if s.low else 5): var a := TAU * i / 5.0; var out := Vector3(cos(a), 0, sin(a)); s.tube(PackedVector3Array([Vector3(0.52, y - 0.155, 0) + out * 0.11, Vector3(0.52, y, 0) + out * 0.172, Vector3(0.52, y + 0.165, 0) + out * 0.11]), 0.009, "dark", 4)
	for k in ([] if s.low else [["red_paint", -0.10], ["cloth_green", 0.17]]):          # the powder
		var at := Vector3(0.10 + absf(k[1]) * 0.3, 0, k[1] * 1.5 + 0.02); s.turned(PackedVector2Array([Vector2(0.07, 0), Vector2(0.115, 0.10), Vector2(0.10, 0.19), Vector2(0.075, 0.22), Vector2(0.09, 0.24)]), at, "jar", 9); s.turned(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.085, 0.045), Vector2(0.0, 0.06)]), at + Vector3(0, 0.235, 0), k[0], 9)


## For fog, and for dinner: a guyed post with a bell to pull, and a windsock to see what the wind's up to.
static func _bell_post(s, _size: Vector3, r, look: Dictionary) -> void:
	var up := 2.9; s.post(Vector3(0, -0.3, 0), up + 0.3, 0.11, "bark", 9); s.solid(Vector3(0.3, up, 0.3), Vector3(0, up * 0.5, 0)); s.post(Vector3(0, up, 0), 0.7, 0.035, "bamboo", 6)
	for y in [0.5, 1.5, 2.4]: s.turned(PackedVector2Array([Vector2(0.115, 0), Vector2(0.135, 0.02), Vector2(0.135, 0.08), Vector2(0.115, 0.10)]), Vector3(0, y, 0), "blue_paint", 9)
	if not s.low:
		for k in 4: var a := TAU * (k + 0.5) / 4.0; s.tube(PackedVector3Array([Vector3(0, up * 0.72, 0), Vector3(sin(a) * 0.62, 0.02, cos(a) * 0.62)]), 0.014, "rope", 4)
	s.beam(Vector3(0, up - 0.35, 0), Vector3(0.55, up - 0.30, 0), 0.07, 0.09, "wood"); var was: Transform3D = s.at; s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.7), Vector3(0.46, up - 0.36, 0)); PIECES.draw(PIECES.pick("hanging", "", r, "bell"), s, Vector3.ONE, r, look); s.at = was
	s.hang(up + 0.7, 0.4, 0.5); s.turned(PackedVector2Array([Vector2(0.07, 0), Vector2(0.10, 0.45), Vector2(0.13, 0.9), Vector2(0.12, 0.92)]), Vector3(0.05, up - 0.25, 0.10), "banner", 8); s.unhang()


static func _bollards(s, _size: Vector3, r, _look: Dictionary) -> void:
	_stub(s, r, Vector3(-0.22, 0, 0), 0.72, true); _stub(s, r, Vector3(0.24, 0, 0.05), 0.52, true)
	if s.low: return
	var line := PackedVector3Array()
	for i in 13: var t := i / 12.0; line.append(Vector3(lerpf(-0.22, 0.24, t), lerpf(0.42, 0.32, t) - 0.35 * t * (1.0 - t), 0.19 + 0.10 * sin(t * PI)))
	s.tube(line, 0.026, "rope", 5)


## Rope, put away properly.
static func _coil(s, _size: Vector3, _r, _look: Dictionary) -> void:
	for k in 5: s.turned(PackedVector2Array([Vector2(0.20, 0.0), Vector2(0.33 - 0.010 * k, 0.012), Vector2(0.35 - 0.010 * k, 0.042), Vector2(0.33 - 0.010 * k, 0.072), Vector2(0.20, 0.080)]), Vector3(0.01 * (k % 2), k * 0.068, 0), "rope", 14)
	s.solid(Vector3(0.6, 0.36, 0.6), Vector3(0, 0.18, 0)); s.cushion(Vector2(0.5, 0.5), Vector3(0, 0.33, 0), s.snow * 0.14)


## A net drying on poles, with its floats.
static func _net_rack(s, _size: Vector3, r, _look: Dictionary) -> void:
	for x in [-0.85, 0.85]: s.beam(Vector3(x, 0, -0.25), Vector3(x, 1.65, 0), 0.07, 0.07, "bark"); s.beam(Vector3(x, 0, 0.25), Vector3(x, 1.65, 0), 0.07, 0.07, "bark")
	s.tube(PackedVector3Array([Vector3(-1.05, 1.62, 0), Vector3(1.05, 1.62, 0)]), 0.045, "bamboo", 6); s.solid(Vector3(1.8, 1.5, 0.4), Vector3(0, 0.75, 0)); s.hang(1.62, 0.0, 0.35); var n := 3 if s.low else 13
	for i in n:
		for lean in [1.0, -1.0]:
			var line := PackedVector3Array(); var x := (float(i) / (n - 1) - 0.5) * 1.7
			for j in 5: var t := j / 4.0; line.append(Vector3(clampf(x + lean * t * 0.32, -0.92, 0.92), 1.60 - t * (1.05 + 0.16 * sin(x * 4.0)), 0.06 + 0.05 * sin(x * 5.0 + t * 3.0)))
			s.tube(line, 0.009, "rope", 3)
	for i in (0 if s.low else 6): s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.04), Vector2(0.055, 0.08), Vector2(0, 0.12)]), Vector3((i / 5.0 - 0.5) * 1.7, 0.46 + 0.1 * sin(i * 2.0), 0.08), "red_paint" if i % 2 else "cream", 7)
	s.unhang()


## A counter with a patched cloth over it on four crooked poles.
static func _stall(s, _size: Vector3, r, look: Dictionary) -> void:
	var w := 1.35; var d := 0.85; var tops := []
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]: var up: float = (2.55 if z < 0.0 else 2.15) + r.randf_range(-0.08, 0.08); s.post(Vector3(x * w, 0, z * d), up, 0.05, "bark", 7); s.solid(Vector3(0.12, up, 0.12), Vector3(x * w, up * 0.5, z * d)); tops.append(up)
	var rows := []; var n := 2 if s.low else 8
	for j in n + 1:
		var line := PackedVector3Array(); var v := float(j) / n
		for i in n + 1: var u := float(i) / n; var y := lerpf(lerpf(tops[1], tops[0], v), lerpf(tops[3], tops[2], v), u); line.append(Vector3(lerpf(-w - 0.25, w + 0.25, u), y + 0.02 - 0.30 * sin(u * PI) * sin(v * PI), lerpf(d + 0.45, -d - 0.2, v)))
		rows.append(line)
	s.sheet(rows, "cloth"); s.sheet(rows.map(func(l): return PackedVector3Array(Array(l).map(func(q): return q - Vector3(0, 0.012, 0)))), "cloth", true)
	s.stand(Vector3(w * 1.8, 0.82, 0.55), Vector3(0, 0, d * 0.35), "wood"); s.box(Vector3(w * 1.9, 0.06, 0.68), Vector3(0, 0.84, d * 0.35), "floor"); s.solid(Vector3(w * 1.8, 0.86, 0.6), Vector3(0, 0.43, d * 0.35)); var was: Transform3D = s.at
	for k in (0 if s.low else 3): s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3((k - 1) * 0.72, 0.87, d * 0.35)); [_honey, _coil, _honey][k].call(s, Vector3.ONE, r, look)
	s.at = was


# a brace from each post up to the end of the eaves
static func _knee(s, size: Vector3, _r, _look) -> void:
	s.box(Vector3(0.13, 0.15, 0.95), Vector3(0, size.y - 0.09, 0.42), "wood"); s.beam(Vector3(0, -0.62, 0.10), Vector3(0, size.y - 0.14, 0.74), 0.09, 0.12, "wood")


## Boards and a bit of old sail nailed over the holes in a roof.
static func _patches(s, _size: Vector3, r, look: Dictionary) -> void:
	for q in look.get("slopes", []):
		var wide: float = (q[0] as Vector3).distance_to(q[1]); var long: float = (q[0] as Vector3).distance_to(q[3])
		if wide < 2.4 or s.low: continue
		for k in maxi(1, int(wide * long / 7.0)):
			var u: float = r.randf_range(0.14, 0.80); var t: float = r.randf_range(0.12, 0.70); var n: int = 2 + r.randi() % 3; var finish: String = ["wood", "floor", "door", "wood"][r.randi() % 4]; var size := Vector2(r.randf_range(0.7, 1.15), 0.19)
			for i in n:
				var a: Vector3 = q[4].call(u - size.x * 0.5 / wide, t + i * size.y / long); var b: Vector3 = q[4].call(u + size.x * 0.5 / wide, t + i * size.y / long); var c: Vector3 = q[4].call(u, t + (i + 0.5) * size.y / long); var along := (b - a).normalized(); var up := (c - (a + b) * 0.5).normalized(); var out := along.cross(up)
				s.box(Vector3(size.x + r.randf_range(-0.12, 0.12), size.y - 0.015, 0.035), (a + b) * 0.5 + out * 0.085, finish, Basis(along, up, out) * Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)))


## What a dolphin eats: tubs of fish, tails up, and a bucket on a pole to reach the front end with.
static func _feed(s, _size: Vector3, r, _look: Dictionary) -> void:
	for q in [[Vector3(-0.26, 0, 0), 0.40, 0.62], [Vector3(0.42, 0, 0.12), 0.29, 0.46]]:
		var b: float = q[1]; var high: float = q[2]; var at: Vector3 = q[0]; s.loosen("wood", {"size": Vector3(b * 2.0, high, b * 2.0)}); s.turned(PackedVector2Array([Vector2(b * 0.84, 0), Vector2(b * 0.98, high * 0.55), Vector2(b, high), Vector2(b * 0.88, high), Vector2(b * 0.84, high * 0.8), Vector2(0, high * 0.82)]), at, "wood", 14)
		for y in [0.18, 0.74]: s.turned(PackedVector2Array([Vector2(b * (0.90 + y * 0.1), 0), Vector2(b * (0.92 + y * 0.1) + 0.012, 0.02), Vector2(b * (0.92 + y * 0.1) + 0.012, 0.06), Vector2(b * (0.90 + y * 0.1), 0.08)]), at + Vector3(0, high * y, 0), "bronze", 14)
		for k in (0 if s.low else int(b * 24.0)):
			var a: float = r.randf() * TAU; var out: float = b * 0.72 * sqrt(r.randf()); var foot := at + Vector3(sin(a) * out, high * 0.78, cos(a) * out); var tip := foot + Vector3(sin(a) * 0.10, r.randf_range(0.20, 0.30), cos(a) * 0.10); var turn: float = r.randf() * TAU; var wide := Vector3(sin(turn), 0, cos(turn)) * 0.075
			s.tube(PackedVector3Array([foot, foot.lerp(tip, 0.5), tip]), PackedFloat32Array([0.055, 0.045, 0.014]), "slate" if k % 3 else "cream", 6); s.tri(tip - Vector3(0, 0.02, 0), tip + wide + Vector3(0, 0.10, 0), tip + Vector3(0, 0.055, 0), "slate"); s.tri(tip - Vector3(0, 0.02, 0), tip + Vector3(0, 0.055, 0), tip - wide + Vector3(0, 0.10, 0), "slate"); s.tri(tip + Vector3(0, 0.055, 0), tip + wide + Vector3(0, 0.10, 0), tip - Vector3(0, 0.02, 0), "slate"); s.tri(tip - wide + Vector3(0, 0.10, 0), tip + Vector3(0, 0.055, 0), tip - Vector3(0, 0.02, 0), "slate")
		s.fixed()
	s.solid(Vector3(1.25, 0.6, 0.8), Vector3(0.05, 0.3, 0.05))


## Dolphin tack on a trestle: a padded saddle frame, girths hanging, a bag each side.
static func _harness(s, _size: Vector3, r, _look: Dictionary) -> void:
	for x in [-0.55, 0.55]:
		for z in [-1.0, 1.0]: s.beam(Vector3(x, 0, z * 0.38), Vector3(x, 0.95, 0), 0.07, 0.08, "wood")
	s.tube(PackedVector3Array([Vector3(-0.75, 0.98, 0), Vector3(0.75, 0.98, 0)]), 0.06, "bark", 7); s.solid(Vector3(1.4, 1.15, 0.8), Vector3(0, 0.57, 0)); var rows := []
	for i in 7:
		var x := (i - 3) * 0.17; var line := PackedVector3Array(); for j in 7: var a := lerpf(-1.25, 1.25, j / 6.0); line.append(Vector3(x, 1.02 + 0.34 * cos(a) - 0.22, sin(a) * 0.40))
		rows.append(line)
	s.sheet(rows, "cloth"); s.sheet(rows, "cloth", true)
	for x in [-0.36, 0.0, 0.36]:
		for k in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(x, 1.16, 0), Vector3(x, 1.05, k * 0.28), Vector3(x, 0.86, k * 0.41), Vector3(x + 0.02, 0.40, k * 0.42)]), 0.024, "rope", 5)
	for k in [-1.0, 1.0]: var b: float = r.randf_range(0.42, 0.50); s.box(Vector3(b * 1.3, b, 0.24), Vector3(0, 0.62, k * 0.50), "door"); s.box(Vector3(b * 1.36, b * 0.42, 0.27), Vector3(0, 0.62 + b * 0.34, k * 0.51), "bark"); s.box(Vector3(0.09, 0.11, 0.03), Vector3(0, 0.62 + b * 0.10, k * 0.655), "bronze")
	s.cushion(Vector2(0.95, 0.5), Vector3(0, 1.14, 0), s.snow * 0.14)
