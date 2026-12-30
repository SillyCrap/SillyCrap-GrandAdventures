extends RefCounted
## Land being worked on: the ground, what it's like there, and what's been done to it so far. Features get one of these.

const PACKAGE_CACHE := preload("res://scripts/land/cache/package_cache.gd")
const MAKER := "res://scripts/land/land_maker.gd"
const CLIMATE := preload("res://scripts/land/climate.gd")

var g                                     # the ground (ground.gd)
var place := {}                           # snow, mud, wet, green, ash... 0..1 (buildings/places.gd)
var grows := 1.0                          # how well things grow
var seed_ := 0
var dice := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()          # -1..1, lumps of about 25 m (times 3: 8 m)
var order := {}
var rivers := []
var lakes := []
var roads := []
var bridges := []
var caves := []
var mouths := []
var flats := []
var after_roads := []                      # side tracks the roads have asked for
var banks := {}                           # where the snow off a road is pushed
var _after: Array[Callable] = []
var _skins := {}
var floors := []                          # [[Vector2(x, z), radius], ...]: houses with their floor on the ground

func _init(ground, order_ := {}) -> void:
	g = ground; order = order_; floors = order.get("floors", []); place = load("res://scripts/buildings/places.gd").of(order.get("place", "valley")); seed_ = order.get("seed", 0); dice.seed = seed_ + 31; noise.seed = seed_ + 41; noise.frequency = 1.0 / 25.0; noise.fractal_octaves = 3
	grows = clampf(0.35 + 0.65 * place.get("green", 0.0) - 0.6 * place.get("snow", 0.0) - 0.8 * place.get("ash", 0.0) - 0.4 * place.get("dark", 0.0), 0.0, 1.0)


func lay(f: Dictionary) -> void: load(MAKER).lay(self, f)
## Something to add once there's ground: how(root).
func after(how: Callable) -> void: _after.append(how)


## The ground's points within [reach] metres of a line (or at least, a bit more than those).
func within(line: PackedVector2Array, reach: float) -> PackedInt32Array:
	var seen := PackedByteArray(); seen.resize(g.w * g.d); var last := Vector2.INF; var r := int(reach / g.step) + 1; var some := reach * 0.3
	for n in line.size():
		if n > 0 and n < line.size() - 1 and line[n].distance_to(last) < some: continue
		last = line[n]; var x := int((last.x - g.from.x) / g.step); var z := int((last.y - g.from.y) / g.step); var most := pow(reach / g.step * 1.18 + 1.5, 2.0)
		for j in range(maxi(z - r - 2, 0), mini(z + r + 3, g.d)):
			var room := most - pow(j - z, 2.0)
			if room < 0.0: continue
			var side := int(sqrt(room)); for i in range(maxi(x - side, 0), mini(x + side + 1, g.w)): seen[j * g.w + i] = 1
	var out := PackedInt32Array()
	for k in seen.size(): if seen[k]: out.append(k)
	return out


func height(x: float, z: float) -> float: return g.height(x, z)


## The weather's turn, once everything's dug: snow lies where it's sheltered and level enough, mud gathers in the wet and the
## hollows, grass takes what's left. Snow and mud have depth, so the ground changes shape again, a bit.
func settle() -> void:
	var snow: PackedFloat32Array = g.layer("snow"); var mud: PackedFloat32Array = g.layer("mud"); var green: PackedFloat32Array = g.layer("green"); var scree: PackedFloat32Array = g.layer("scree"); var road: PackedFloat32Array = g.layer("road"); var wet: PackedFloat32Array = g.layer("wet"); var flow: PackedFloat32Array = g.layer("flow"); var ash: PackedFloat32Array = g.layer("ash"); var kept: PackedFloat32Array = g.layer("kept")
	var w: int = g.w; var d: int = g.d; var h: PackedFloat32Array = g.h; var was := h.duplicate(); var snows: float = place.get("snow", 0.0); var muds: float = place.get("mud", 0.0); var wets: float = place.get("wet", 0.0); var ashes: float = place.get("ash", 0.0); var wind := Vector2(0.8, 0.6); var lo := INF; var hi := -INF
	for v in h: lo = minf(lo, v); hi = maxf(hi, v)
	var tall := maxf(hi - lo, 1.0); var line: float = order.get("snow_line", 1.1 - snows * 1.3)      # (as a share of the way up)
	var weather: bool = order.get("climate", false)      # (the lower world's own: climate.gd says how cold it is at each spot, so it's no different on the other side of a border)
	if weather: snows = 0.74
	var roof: Callable = order.get("roof", Callable()); var over: PackedFloat32Array = g.layer("roof")      # (what's under the rock: no snow gets in, and no frost)
	for j in d:
		for i in w:
			var k := j * w + i; var i0 := maxi(i - 1, 0); var i1 := mini(i + 1, w - 1); var j0 := maxi(j - 1, 0); var j1 := mini(j + 1, d - 1); var dx: float = (was[j * w + i1] - was[j * w + i0]) / (g.step * 2.0); var dz: float = (was[j1 * w + i] - was[j0 * w + i]) / (g.step * 2.0); var steep: float = sqrt(dx * dx + dz * dz)
			var far0 := maxi(i - 3, 0); var far1 := mini(i + 3, w - 1); var farj0 := maxi(j - 3, 0); var farj1 := mini(j + 3, d - 1); var hollow: float = clampf(((was[j * w + far0] + was[j * w + far1] + was[farj0 * w + i] + was[farj1 * w + i]) * 0.25 - was[k]) / (g.step * 1.6), -1.0, 1.0)
			var x: float = g.from.x + i * g.step; var z: float = g.from.y + j * g.step; var rough := noise.get_noise_2d(x * 1.6, z * 1.6); var lee := clampf((dx * wind.x + dz * wind.y) * -0.6, -0.4, 0.5); var up := (was[k] - lo) / tall
			var cold := 0.0; var muddy := muds; var soaked := wets; var grow := grows; var off_road := 0.80
			if weather: cold = CLIMATE.cold(x, z, was[k] + CLIMATE.PATCHY * (1.7 * rough + 0.8 * hollow + 0.7 * clampf(dz, -1.0, 1.0))); var thaw := 4.0 * cold * (1.0 - cold); muddy = maxf(muds, 0.20 * thaw); soaked = maxf(wets, 0.22 * thaw); grow = lerpf(0.95, 0.11, smoothstep(0.38, 1.0, cold)); off_road = lerpf(0.90, 0.50, cold)
			elif snows > 0.02: cold = smoothstep(line - 0.18, line + 0.18, up + 0.22 * rough)
			if roof.is_valid(): over[k] = roof.call(Vector2(x, z)); cold *= 1.0 - over[k]; if over[k] > 0.0: grow = lerpf(grow, 0.5 + 0.5 * rough, over[k])
			var lies := cold * (1.0 - smoothstep(0.75, 1.25, steep + 0.35 * rough - 0.3 * hollow - 0.25 * lee)) * (1.0 - smoothstep(0.55, 0.95, wet[k]))
			var deep := lies * (0.35 + 0.65 * snows) * (0.75 + 0.7 * maxf(hollow, -0.6) + 0.5 * lee + 0.4 * rough); var bank: float = banks.get(k, 0.0) * cold; deep = maxf(deep * (1.0 - off_road * road[k]), bank * 0.9 * snows); snow[k] = clampf(deep * 1.3, 0.0, 1.0)
			h[k] += clampf(deep, 0.0, 1.0) * (0.55 if kept[k] < 0.9 else 0.12) + bank * 0.45 * snows
			var low := clampf(0.5 * hollow + 0.7 * flow[k] + 0.35 * rough, 0.0, 1.0) * (1.0 - smoothstep(0.25, 0.6, steep)); mud[k] = clampf(maxf(mud[k], low * (muddy * 1.4 + soaked * 0.35)) * (1.0 - 0.85 * snow[k]), 0.0, 1.0)
			if kept[k] < 0.5: h[k] -= mud[k] * (0.16 + 0.18 * absf(rough)); wet[k] = maxf(wet[k], mud[k] * 0.55 * (muddy + soaked) + soaked * 0.25)
			ash[k] = maxf(ash[k], ashes * (1.0 - smoothstep(0.8, 1.4, steep)) * (0.7 + 0.5 * rough))
			var crumbs := smoothstep(0.45, 0.75, steep) * (1.0 - smoothstep(0.95, 1.3, steep)) * clampf(0.35 + hollow + 0.5 * rough, 0.0, 1.0); scree[k] = clampf(maxf(scree[k], crumbs), 0.0, 1.0)
			var soil := (1.0 - smoothstep(0.55, 0.95, steep + 0.3 * rough)) * (1.0 - road[k]) * (1.0 - minf(snow[k] * 1.6, 1.0)) * (1.0 - scree[k] * 0.8) * (1.0 - 0.75 * mud[k]) * (1.0 - smoothstep(0.7, 1.0, wet[k])) * (1.0 - ash[k]); green[k] = clampf(maxf(green[k], grow * (0.8 + 0.5 * rough)) * soil, 0.0, 1.0)
	if order.has("meets"):
		for k in h.size():
			var next: Vector2 = order.meets.call(g.spot(k))
			if next.x == INF: h[k] -= next.y                                 # (as it is, only so much lower)
			elif next.y > 0.0: h[k] = lerpf(h[k], next.x, next.y); kept[k] = maxf(kept[k], smoothstep(0.35, 0.8, next.y))
		g.lies["kept"] = kept
	g.h = h; g.lies.merge({"snow": snow, "mud": mud, "green": green, "scree": scree, "wet": wet, "ash": ash, "roof": over}, true)


## What it's covered with. [inside]: for the walls of a cave.
func skin(kind := "", inside := false) -> Material:
	var key := "%s %s" % [kind, inside]
	if not _skins.has(key): _skins[key] = load("res://scripts/land/skin.gd").material(place, kind, inside, order)
	return _skins[key]


func build() -> Node3D:
	var root := Node3D.new(); root.name = "Land"
	var proof = null; var cached := {}
	if PACKAGE_CACHE.requested() or OS.is_debug_build() and OS.get_environment("GAD_REGION_CACHE_PROOF") == "1":
		proof = load("res://scripts/land/region_cache_runtime.gd").new()
		cached = proof.lookup(self)
	if cached.is_empty() or not proof.cover(self,root,cached): load("res://scripts/land/skin.gd").cover(self,root)
	else: root.set_meta("region_cache_geometry",true)
	load("res://scripts/land/features/water.gd").surface(self, root)
	for b in bridges: load("res://scripts/land/bridge.gd").build(self, b, root)
	if order.get("dress", true):
		var sown := {}
		if not cached.is_empty() and root.has_meta("region_cache_geometry"):
			sown = proof.scatter(self,cached)
			if not sown.is_empty():root.set_meta("region_cache_scatter",true)
		load("res://scripts/land/dress.gd").dress(self,root,sown); load("res://scripts/land/wayside.gd").build(self,root)
		load("res://scripts/land/mist.gd").build(self, root, order.get("mist", {"pillars": 0.24, "peaks": 0.20, "range": 0.20}.get(order.get("form", ""), 0.0) if order.get("form", "") is String else 0.0))
	for how in _after: how.call(root)
	root.set_meta("land", self)
	if not caves.is_empty() or order.has("roof"): var weather = load("res://scripts/weather.gd"); root.tree_entered.connect(func(): weather.caves.append(root)); root.tree_exiting.connect(func(): weather.caves.erase(root))      # (it doesn't snow in there)
	return root


## Is that (in the land's own metres) in one of its caves?
func under(at: Vector3) -> bool:
	for c in caves: if load("res://scripts/land/features/cave.gd").inside(c, at): return true
	var roof: Callable = order.get("roof", Callable()); if not roof.is_valid() or not g.box().has_point(Vector2(at.x, at.z)): return false
	var up: float = at.y - g.height(at.x, at.z); return up > -2.0 and up < 9.0 and roof.call(Vector2(at.x, at.z)) > 0.5      # (or under a roof that isn't its own: falls_land.gd)
