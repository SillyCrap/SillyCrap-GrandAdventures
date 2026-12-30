class_name LandMaker extends RefCounted
## Makes land while the game runs: mountains worn by rain, with rivers, roads, bridges, caves and yards that reshape the ground
## they're in. You give it an order and get a Node3D: ground to walk on, water, trees, rocks, grass that moves.
##
##   add_child(LandMaker.make({"form": "peaks", "seed": 5}))
##   add_child(LandMaker.make({"form": "valley", "size": Vector2(240, 240), "high": 80.0, "place": "snowfield", "with": [
##       {"add": "river", "from": Vector2(10, -100)},
##       {"add": "flat", "at": Vector2(-30, 20), "building": {"style": "teahouse"}},
##       {"add": "road", "through": [Vector2(-110, 90), Vector2(-30, 28), Vector2(90, -80)]},
##       {"add": "cave", "at": Vector2(60, 10)}]}))
##
## An order:
##   form    pillars peaks range hills valley plateau cliff volcano flat (forms.gd), or func(p, half, noises) -> 0..1       seed 0
##   size    Vector2(200, 200) metres      high 60.0      step 2.0 (metres between points)      wear 0.65 (how much rain it's had)
##   blocky  0.5 (how much the rock breaks in ledges)      edge 0.0 (metres over which the rim comes down to nothing)
##   place   what it's like there: the same places and numbers the building maker has (buildings/places.gd): snow, mud, wet, green, ash...
##   with    what's done to it, in any order (see register, and the top of each file in features/)
##   at      Vector2.ZERO: the middle of it. Give it where it is in the world, and everything in the order is in the world's metres too.
##   mend    func(p: Vector2, h: float) -> float: a last word on how high the bare land is, after the rain and before anything's built
##   roof    func(p: Vector2) -> float: how far in under rock it is there (0 open sky .. 1 inside): no snow, no frost, less light
##   gloom   how dark a player's own view gets in there, under a roof or in a cave (1: as dark as the mine, and what you get if you don't say; less if daylight comes in)
##   meets   func(p: Vector2) -> Vector2: how high the land next door is there, and how much of that to use (0 none .. 1 just that).
##           Round the edges, so two pieces of land join up. It has the last word of all
##   dress   true (rocks, trees, grass, what stands beside the roads)      mist 0.0 .. 1.0 (how far up the sea of cloud comes)      frozen 0.0 .. 1.0
## Say nothing and you get the snow mountains of China: split granite pillars, pines on the ledges, cloud between them.
##
## To do the same to land that's already there: on(ground, features). To add a kind of feature: register(). README.md says more.

const GROUND := preload("res://scripts/land/ground.gd")
const FORMS := preload("res://scripts/land/forms.gd")
const WEAR := preload("res://scripts/land/wear.gd")
const PLACES := preload("res://scripts/buildings/places.gd")

static var _features := {}


## A new kind of feature. [how] is func(land, f): change land.g.h (heights) and land.g.layer("mud") and so on; land.within(line, reach)
## says which points are near; land.after(func(root)) adds things once the ground's there. [turn]: when its go comes (hills 0, gorges
## and lakes 10, rivers 20, yards 30, roads 40, caves 50). One job can have a "turn_at" of its own: a yard at 45 fits itself in beside the
## roads that are there, and doesn't pull them up to it.
static func register(name: String, how: Callable, turn := 35) -> void: _start(); _features[name] = [how, turn]
static func features() -> Array: _start(); return _features.keys()


## Something new to scatter about, or a change to something that is (dress.gd says what goes in [kind]).
static func scatter(name: String, kind: Dictionary) -> void: load("res://scripts/land/dress.gd").add(name, kind)
static func scattered() -> Array: return load("res://scripts/land/dress.gd").names()


static func _start() -> void:
	if not _features.is_empty(): return
	var water = load("res://scripts/land/features/water.gd"); var road = load("res://scripts/land/features/road.gd"); var cave = load("res://scripts/land/features/cave.gd"); var work = load("res://scripts/land/features/ground_work.gd"); var streets = load("res://scripts/land/features/streets.gd")
	_features = {"hill": [work.hill, 0], "terraces": [work.terraces, 5], "fields": [work.fields, 6], "gorge": [work.gorge, 10], "lake": [water.lake, 12], "river": [water.river, 20], "flat": [work.flat, 30], "road": [road.road, 40], "cave": [cave.cave, 50]}
	_features.merge(streets.features())


static func make(order := {}) -> Node3D:
	return plan(order).build()


## Everything but the scenery itself: the ground's numbers, where the water, roads and mouths are.
static func plan(order := {}) -> RefCounted:
	order = {"form": "pillars", "place": "snowfield"}.merged(order, true); var size: Vector2 = order.get("size", Vector2(200, 200)); var seed_: int = order.get("seed", 0); var high: float = order.get("high", 60.0); var step: float = order.get("step", 2.0); var half := size * 0.5
	var coarse: float = maxf(step, sqrt(size.x * size.y / 5000.0)); var mid: Vector2 = order.get("at", Vector2.ZERO); var g = GROUND.new(mid - half, size, coarse); var n = FORMS.Noises.new(seed_, minf(size.x, size.y)); var form: Variant = order.get("form", "pillars"); var how: Callable = form if form is Callable else FORMS.of(form); var edge: float = order.get("edge", 0.0)
	for i in g.h.size():
		var p: Vector2 = g.spot(i) - mid; g.h[i] = how.call(p, half, n) * high
		if edge > 0.0: g.h[i] *= smoothstep(0.0, edge, minf(half.x - absf(p.x), half.y - absf(p.y)))
	var worn: Dictionary = FORMS.wears.get(form, {}) if form is String else {}; WEAR.rain(g, order.get("wear", 0.65) * worn.get("rain", 1.0), seed_, order.get("stands", worn.get("stands", 0.0))); g = g.again(step); WEAR.weather(g, minf(1.0, high / 40.0), seed_, order.get("blocky", 0.5))
	if order.has("mend"): for i in g.h.size(): g.h[i] = order.mend.call(g.spot(i), g.h[i])
	return on(g, order.get("with", []), order)


## The same features, worked into any ground you've got.
static func on(g, with: Array, order := {}) -> RefCounted:
	_start(); var land = load("res://scripts/land/works.gd").new(g, order)
	var jobs := with.duplicate(); var turns := {}; for i in jobs.size(): turns[i] = jobs[i].get("turn_at", _features.get(jobs[i].get("add", ""), [null, 35])[1])
	var first := range(jobs.size()); first.sort_custom(func(a, b): return turns[a] < turns[b] or turns[a] == turns[b] and a < b)
	for i in first: land.lay(jobs[i].duplicate())
	while not land.after_roads.is_empty(): var q: Array = land.after_roads.pop_front(); load("res://scripts/land/features/road.gd").side_track(land, q[0], q[1], q[2])
	land.settle(); return land


static func lay(land, f: Dictionary) -> void:
	if not _features.has(f.get("add", "")): push_warning("Land: no feature called %s; there's %s" % [f.get("add", ""), ", ".join(_features.keys())]); return
	_features[f.add][0].call(land, f)
