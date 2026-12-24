extends RefCounted
## The plainer jobs: a level yard, a hill or a hole, a gorge, a cliff, terraces.
##
##   {"add": "flat", "at": Vector2(10, 5), "size": Vector2(16, 12), "turn": 0.4}     somewhere to build (level: as high as it is there)
##       fill 0.9, cut 2.2: how steep it falls away below the yard, and goes up behind it (4 or so is a terrace wall: for houses one above the other)
##       "building": {"style": "teahouse"}  and it's built on (an order for BuildingMaker; the place is this land's)
##   {"add": "hill", "at": Vector2(0, 0), "radius": 30.0, "high": 14.0}              (high -8 is a hollow)
##   {"add": "gorge", "through": [...], "wide": 14.0, "deep": 25.0}                  straight-sided; roads cross it on a bridge
##   {"add": "terraces", "at": Vector2(0, 0), "radius": 40.0, "step": 1.7}           a hillside in steps, for crops
##   {"add": "fields", "hill": func(p) -> how high, "share": func(p) -> 0..1, "box": Rect2, "step": 1.5}      the same for a farm you walk about on: level
##       fields with a dry stone wall under each (scripts/land/field_walls.gd). hill is how the smooth hill lies there, share where there's to be fields

const PATH := preload("res://scripts/land/path.gd")


static func flat(land, f: Dictionary) -> void:
	var g = land.g; var at: Vector2 = f.at; var size: Vector2 = f.get("size", Vector2.ONE * f.get("radius", 8.0) * 2.0); var turn: float = f.get("turn", 0.0); var plan := {}; var maker
	if f.has("building"):
		maker = load("res://scripts/buildings/building_maker.gd"); var order: Dictionary = {"place": land.place, "seed": land.dice.randi() % 1000}; order.merge(f.building, true); plan = maker.roll(order); var plot: Rect2 = maker.plot(plan)
		if not f.has("size"): size = plot.size + Vector2.ONE * 3.0
		var stands := at - plot.get_center().rotated(-turn)                   # (its plot goes in the middle, whatever sticks out at the back)
		land.after(func(root): var b: Node3D = maker.make(order); b.position = Vector3(stands.x, land.flats[f._n].y + 0.02, stands.y); b.rotation.y = turn; root.add_child(b))
	var y: float = f.get("level", _mean(g, at, size, turn)); var round_: bool = f.has("radius") and not f.has("size"); var line := PackedVector2Array([at]); var reach := size.length() * 0.5; f._n = land.flats.size(); land.flats.append({"at": at, "size": size, "turn": turn, "y": y, "reach": reach, "order": f})
	var kept: PackedFloat32Array = g.layer("kept"); var scree: PackedFloat32Array = g.layer("scree"); var road: PackedFloat32Array = g.layer("road"); var mud: PackedFloat32Array = g.layer("mud"); var trod: float = f.get("trodden", 0.55); var fill: float = f.get("fill", 0.9); var cut: float = f.get("cut", 2.2)
	var late: bool = f.get("turn_at", 0) > 40
	for k in land.within(line, reach + 22.0):
		if late and road[k] > 0.2: continue                                       # (what's already a road stays one)
		var p: Vector2 = (g.spot(k) - at).rotated(turn); var rough: float = land.noise.get_noise_2d(p.x * 3.0, p.y * 3.0); var q := (p.abs() - size * 0.5).max(Vector2.ZERO); var t := (p.length() - size.x * 0.5 if round_ else q.length()) - 0.4
		if late and t > 0.0 and kept[k] > 0.99: continue                          # (nor does its bank spill over a yard that's there already)
		if t <= 0.0: g.h[k] = y + rough * 0.05; kept[k] = 1.0; road[k] = maxf(road[k], trod * (0.7 + 0.7 * rough)); mud[k] = maxf(mud[k], land.place.get("mud", 0.0) * 0.7); continue
		var was: float = g.h[k]; g.h[k] = clampf(was, y - t * (fill + 0.4 * rough), y + t * (cut + rough)); scree[k] = maxf(scree[k], smoothstep(0.3, 2.5, absf(g.h[k] - was)) * 0.8); kept[k] = maxf(kept[k], 1.0 - smoothstep(0.2, 1.4, t))


static func _mean(g, at: Vector2, size: Vector2, turn: float) -> float:
	var sum := 0.0
	for i in 5: for j in 5: var p := at + (Vector2(i - 2, j - 2) * 0.25 * size).rotated(-turn); sum += g.height(p.x, p.y)
	return sum / 25.0


static func hill(land, f: Dictionary) -> void:
	var g = land.g; var at: Vector2 = f.at; var radius: float = f.get("radius", 25.0); var high: float = f.get("high", 10.0)
	for k in land.within(PackedVector2Array([at]), radius * 1.3):
		var p: Vector2 = g.spot(k); var t: float = p.distance_to(at) / radius + 0.35 * land.noise.get_noise_2d(p.x * 1.2, p.y * 1.2); g.h[k] += high * pow(1.0 - smoothstep(0.0, 1.0, t), 1.2) * (1.0 + 0.25 * land.noise.get_noise_2d(p.x * 2.5, p.y * 2.5))


static func gorge(land, f: Dictionary) -> void:
	var g = land.g; var line = PATH.through(f.through, f.get("wander", 4.0), land.dice.randi()); var wide: float = f.get("wide", 14.0); var deep: float = f.get("deep", 22.0); var reach := wide * 0.75 + 5.0; line.ready(reach); var scree: PackedFloat32Array = g.layer("scree"); var ends: bool = f.get("closed", false)
	for i in line.at.size(): line.y[i] = g.height(line.at[i].x, line.at[i].y) - deep * (minf(smoothstep(0.0, wide, line.run[i]), smoothstep(0.0, wide, line.long() - line.run[i])) if ends else 1.0)
	var was: PackedFloat32Array = line.y.duplicate(); line.grade(was, 0.3)
	for k in land.within(line.at, reach):
		var p: Vector2 = g.spot(k); var q: Vector3 = line.near(p)
		if q.x == INF: continue
		var rough: float = land.noise.get_noise_2d(p.x * 2.2, p.y * 2.2); var t := q.x - wide * 0.5 * (0.72 + 0.5 * rough); var floor_: float = line.level(q.y) + rough * 1.2; g.h[k] = minf(g.h[k], floor_ + maxf(t, 0.0) * 4.5)
		if t < 1.0: scree[k] = maxf(scree[k], 0.8)


static func terraces(land, f: Dictionary) -> void:
	var g = land.g; var at: Vector2 = f.at; var radius: float = f.get("radius", 35.0); var step: float = f.get("step", 1.7); var green: PackedFloat32Array = g.layer("green"); var mud: PackedFloat32Array = g.layer("mud"); var fields: PackedFloat32Array = g.layer("field"); var kept: PackedFloat32Array = g.layer("kept")
	for k in land.within(PackedVector2Array([at]), radius):
		var p: Vector2 = g.spot(k); var share: float = (1.0 - smoothstep(0.72, 1.0, p.distance_to(at) / radius + 0.2 * land.noise.get_noise_2d(p.x, p.y))) * (1.0 - kept[k])
		if share <= 0.0: continue
		var s: float = g.h[k] / step; var part := s - floorf(s); g.h[k] = lerpf(g.h[k], (floorf(s) + smoothstep(0.80, 0.97, part)) * step, share); var top := share * (1.0 - smoothstep(0.72, 0.85, part)); fields[k] = maxf(fields[k], top); green[k] = maxf(green[k], top * 0.8 * land.grows); mud[k] = maxf(mud[k], top * 0.35)


static func fields(land, f: Dictionary) -> void:
	var g = land.g; var step: float = f.get("step", 1.5); var box: Rect2 = f.box; var kept: PackedFloat32Array = g.layer("kept"); var green: PackedFloat32Array = g.layer("green"); var fields_: PackedFloat32Array = g.layer("field"); var road: PackedFloat32Array = g.layer("road"); var e := 0.4
	for k in g.h.size():
		var p: Vector2 = g.spot(k); if not box.has_point(p): continue
		var share: float = f.share.call(p); if share <= 0.0: continue
		var y: float = f.hill.call(p); var fall := Vector2(f.hill.call(p + Vector2(e, 0)) - y, f.hill.call(p + Vector2(0, e)) - y).length() / e; var level := floorf(y / step); var behind := (y - level * step) / maxf(fall, 0.10)
		g.h[k] = lerpf(g.h[k], (level - 1.0 + smoothstep(0.45, 1.55, behind)) * step, share); kept[k] = maxf(kept[k], smoothstep(0.0, 0.5, share)); green[k] = maxf(green[k], share * 0.9 * land.grows)      # (it comes up behind the wall, under the bank on top of it)
	f.lines = load("res://scripts/land/field_walls.gd").lines(f.hill, f.share, box, step); land.after(func(root): load("res://scripts/land/field_walls.gd").build(land, f, root))
