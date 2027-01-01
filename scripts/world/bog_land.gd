extends RefCounted
## The honey bog's own ground, at the foot of the bee cave's cliff (docs/WORLD_ROUTE.md, stop 2; docs/refs/honey_bog.jpg). The cave
## has a cold (bog_sneeze.gd): what it sneezes out has filled the hollow in front of it, and that's the lake. In the middle of it the
## golden pagoda, on an island; a teahouse on a rock; walks on posts between them; the frogs' village on the south bank under the
## willows. It's the warm end of the mountain (the owner): never any snow, everything grows, and the honey steams. The dry way round goes up the east side, for the yak and anyone else who'd rather not get sticky.
##
## It's set into the old land (terrain.gd, SET_IN: it leaves a hole where covers() says) and meets it at its edges. All in the world's own metres.

const BOX := Rect2(-219.5, -138, 73.5, 112)
const FLOOR := -31.9                              # the valley's own floor
const HONEY := -32.35                             # the top of the lake
const DEEP := 0.95
const SHORE := [Vector2(-182.5, -127.2), Vector2(-176, -128), Vector2(-168, -125), Vector2(-160, -117), Vector2(-157, -106), Vector2(-159, -96), Vector2(-156, -86), Vector2(-158, -77), Vector2(-165, -70), Vector2(-174, -67.5),
	Vector2(-183, -69), Vector2(-192, -72), Vector2(-199, -79), Vector2(-203, -88), Vector2(-206, -98), Vector2(-206, -109), Vector2(-201, -118), Vector2(-195, -123.5), Vector2(-192.4, -127.5), Vector2(-190.4, -131.4), Vector2(-187.6, -134.2), Vector2(-185.7, -132.8), Vector2(-185.0, -129.6)]      # (an arm of it goes right into the cave)
const PAGODA := Vector2(-181, -96)
const TEAHOUSE := Vector2(-196.5, -110)
const ISLES := [{"at": PAGODA, "radius": 8.6, "high": 0.95, "slope": 1.6}, {"at": TEAHOUSE, "radius": 8.4, "high": 1.9, "slope": 3.4}, {"at": Vector2(-168.5, -79.5), "radius": 2.3, "high": 0.5}, {"at": Vector2(-199.5, -91), "radius": 2.6, "high": 0.9}, {"at": Vector2(-164.5, -119), "radius": 2.0, "high": 0.6}, {"at": Vector2(-189.5, -121.5), "radius": 1.8, "high": 0.5}]
const EAST := [Vector2(-147, -44.5), Vector2(-152.5, -50), Vector2(-152, -60), Vector2(-149.8, -72), Vector2(-149.5, -88), Vector2(-150.5, -101), Vector2(-152.5, -113), Vector2(-159.5, -124), Vector2(-168, -128.4), Vector2(-175.5, -130.6), Vector2(-181, -133.8)]      # the dry way: from the valley up to the cave
const LANE := [Vector2(-152.5, -50), Vector2(-160, -53.5), Vector2(-169, -56.5), Vector2(-178, -57), Vector2(-186.5, -59.5), Vector2(-192, -64)]      # the frogs' street
const WILLOWS := [[Vector2(-168.5, -65.0), 1.0], [Vector2(-178.8, -65.6), 1.1], [Vector2(-196.5, -71.5), 1.1], [Vector2(-155.0, -72.5), 0.95], [Vector2(-155.4, -84.2), 1.1], [Vector2(-155.0, -118.0), 1.0], [Vector2(-201.6, -113.5), 0.85]]
const THICKETS := [[Vector2(-201.2, -53.0), 3.0, 14], [Vector2(-203.5, -78.0), 3.0, 12], [Vector2(-154.4, -78.6), 1.5, 8], [Vector2(-186.5, -44.0), 3.0, 13], [Vector2(-158.0, -128.5), 3.0, 12], [Vector2(-204.0, -122.0), 3.0, 11]]      # bamboo: where, how far, how many
const MOUTH_Y := -30.16                           # how high the cave's doorstep is
const FIRE := Vector3(-154.3, -31.5, -92.4)       # the checkpoint, on a level bit between the dry way and the lake
# Deterministic original scatter roots inside two finished frog buildings.
# Keep the authored surrounding willows and thickets unchanged. Existing
# floor masking excludes these exact roots, not the rest of the forest.
const INDOOR_TREE_ROOTS := [[Vector2(-179.0572, -48.08858), 0.02], [Vector2(-181.7933, -47.71949), 0.02], [Vector2(-164.181, -47.88824), 0.02]]
# The two manually seeded bamboo clumps whose roots are inside WatchTower's
# actual first-storey footprint. Filter after the original variant assignment
# to preserve all other authored bamboo and willow placements verbatim.
const WATCHTOWER_INDOOR_BAMBOO_ROOTS := [Vector2(-158.7821, -127.7836), Vector2(-159.809, -128.8203)]
const STATION := Rect2(-167.5, -46, 17.5, 13)     # the two spoons stand here

static var _land
static var old: Callable                          # how high the old land is (world x, z)


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 23, "step": 1.25, "wear": 0.12, "blocky": 0.65, "mend": _mend, "meets": _meets,
		"climate": true, "place": {"mud": 0.30, "wet": 0.40, "green": 1.0, "water": 0.3},
		"scatter": {"pine": {"per": 0.004}, "flowers": {"per": 0.6}, "bamboo": {"per": 0.09, "size": [0.8, 1.45], "exclude_roots": WATCHTOWER_INDOOR_BAMBOO_ROOTS}, "blossom": {"per": 0.004}, "reeds": {"per": 1.5}, "leafy": {"per": 0.004}, "leaning pine": {"per": 0.03}, "bank stone": {"per": 0.05}, "cobbles": {"per": 0.35}, "fern": {"per": 0.5}},
		"put": {"willow": WILLOWS.map(func(w): return {"at": w[0], "size": w[1], "turn": w[0].x * 1.7}), "bamboo": _thickets()},
		"floors": [[PAGODA, 4.4], [TEAHOUSE + Vector2(-0.6, -0.8), 3.6], [Vector2(-167.2, -109.2), 3.0], [Vector2(-176.2, -83.4), 2.2], [Vector2(-187.5, -132.0), 5.0], [Vector2(-181.0, -132.8), 5.0], [Vector2(-175.0, -132.8), 4.2]] + load("res://scripts/world/bog_banks.gd").bare() + INDOOR_TREE_ROOTS,
		"with": [
			{"add": "lake", "kind": "honey", "shore": SHORE, "islands": ISLES, "level": HONEY, "deep": DEEP, "shelf": 5.0, "ragged": 1.3},
			{"add": "flat", "at": STATION.get_center(), "size": STATION.size, "level": FLOOR, "trodden": 0.4},
			{"add": "flat", "at": Vector2(FIRE.x, FIRE.z + 0.6), "size": Vector2(5.0, 5.2), "level": FIRE.y, "trodden": 0.5},
			{"add": "flat", "at": PAGODA, "size": Vector2(11, 11), "level": HONEY + 1.0, "trodden": 0.5},
			{"add": "flat", "at": TEAHOUSE, "size": Vector2(9, 8), "level": HONEY + 2.0, "trodden": 0.3},
			{"add": "road", "kind": "track", "through": EAST, "find": false, "wide": 3.0, "ends": [FLOOR, MOUTH_Y], "edge": "", "steep": 0.2},
			{"add": "road", "kind": "track", "through": LANE, "find": false, "wide": 2.6, "edge": "", "steep": 0.2},
			{"add": "road", "kind": "track", "through": [Vector2(-152, -60), Vector2(-147, -60.3)], "find": false, "wide": 2.6, "edge": "", "beside": false, "steep": 0.2},
			{"add": "road", "kind": "track", "through": [Vector2(-150.5, -101), Vector2(-147, -102.5)], "find": false, "wide": 2.6, "edge": "", "beside": false, "steep": 0.2},
			{"add": "flat", "at": Vector2(-179.9, -134.6), "size": Vector2(10.8, 5.0), "level": MOUTH_Y, "trodden": 0.6},
		]}


static func _thickets() -> Array:
	var out := []; var r := RandomNumberGenerator.new(); r.seed = 8
	for t in THICKETS: for i in t[2]: out.append({"at": t[0] + Vector2.from_angle(i * 2.4) * t[1] * sqrt((i + 0.5) / t[2]), "size": r.randf_range(0.85, 1.4), "turn": r.randf() * TAU})
	return out


## The land, worked out once.
static func land():
	if _land == null: _land = load("res://scripts/land/land_maker.gd").plan(order())
	return _land


static func ground_y(x: float, z: float) -> float:
	# Explicit source QA only: exact original native ground interpolation.
	# The header never constructs/authorizes a physical owner.
	var cached:float=load("res://scripts/world/cold_region_query_qa.gd").height("bog",x,z)
	if is_finite(cached):return cached
	return land().height(x,z)
## Where ours is the ground, and the old land's gone. The corner with the hidden crack in it stays as it was.
static func covers(x: float, z: float) -> bool:
	return x > BOX.position.x + 1.6 and x < BOX.end.x - 1.6 and z > BOX.position.y + 1.6 and z < BOX.end.y - 1.6 and not (x < -202.5 and z > -54.0)


## The bare land: a hollow, soft banks round it, and the mountain standing up behind on the west and the south.
static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var y := FLOOR + 0.35 + lumps(p * 0.05) * 0.8 + lumps(p * 0.14) * 0.35
	y += 1.3 * smoothstep(-66.0, -58.0, p.y) * smoothstep(-40.0, -50.0, p.y) * smoothstep(-146.0, -156.0, p.x)      # (the village's bank)
	y = lerpf(y, MOUTH_Y - 0.03 + lumps(p * 0.3) * 0.12, _in_cave(p))
	var west: float = (-206.5 + lumps(p * 0.035 + Vector2(3, 50)) * 6.0) - p.x; var south: float = p.y - (-37.5 + lumps(p * 0.04 + Vector2(70, 3)) * 4.0)
	west += rib(p.y) * smoothstep(-66.0, -74.0, p.y)
	return y + cliff(west, p, 74.0, 11.5) + cliff(south, p, 21.0, 11.0)


## What stands out of the big west wall and what's cut into it, along its foot: pillars with clefts between them.
static func rib(along: float) -> float:
	var broad := 1.0 - absf(lumps(Vector2(along * 0.045, 61.0))) * 2.6; var fine := 1.0 - absf(lumps(Vector2(along * 0.13, 17.0))) * 2.6
	return clampf(broad, -1.0, 1.0) * 2.8 + clampf(fine, -1.0, 1.0) * 1.5 - 1.6


static func _in_cave(p: Vector2) -> float: return smoothstep(-128.0, -131.5, p.y) * smoothstep(-194.5, -191.5, p.x) * smoothstep(-169.3, -171.5, p.x)


## A rock face [far] metres in from its foot: ledges with something growing on them, and never the same height twice.
static func cliff(far: float, p: Vector2, tall: float, deep: float) -> float:
	if far <= 0.0: return 0.0
	var up := pow(clampf(far / deep, 0.0, 1.0), 0.8); var step := 0.17 + 0.05 * lumps(p * 0.03 + Vector2(20, 9)); var k := floorf(up / step); var f := up / step - k
	return tall * (1.0 + 0.22 * lumps(p * 0.05 + Vector2(9, 90))) * lerpf(up, (k + smoothstep(0.35, 0.95, f)) * step, 0.7)


static var _noise: FastNoiseLite
static func lumps(p: Vector2) -> float:
	if _noise == null: _noise = FastNoiseLite.new(); _noise.seed = 88; _noise.frequency = 1.0; _noise.fractal_octaves = 3
	return _noise.get_noise_2dv(p)


static func _mend(p: Vector2, h: float) -> float:
	if p.y < -125.0 and p.x > -186.5 and p.x < -169.0:      # (up to the cave's doorstep, level with it)
		var k := smoothstep(-126.0, -128.5, p.y) * smoothstep(-186.0, -184.2, p.x) * smoothstep(-170.0, -173.5, p.x); h = lerpf(h, lerpf(-31.75, MOUTH_Y, smoothstep(-126.5, -132.6, p.y)) + lumps(p * 0.35) * 0.07, k)
	if p.x < -190.0 and p.y > -56.0: h = minf(h, load("res://scripts/world/stump_wood.gd").notch(p.x, p.y, h))      # (the crack's kept clear)
	return h


## Level with the old land all round, and in underneath it at the very edge.
static func _meets(p: Vector2) -> Vector2:
	if not old.is_valid(): return Vector2.ZERO
	var rim := minf(minf(p.x - BOX.position.x, BOX.end.x - p.x), minf(p.y - BOX.position.y, BOX.end.y - p.y)); var crack := maxf(smoothstep(-198.0, -203.0, p.x) * smoothstep(-58.6, -54.6, p.y), 0.0)
	var share := maxf((1.0 - smoothstep(2.2, 7.0, rim)) * (1.0 - _in_cave(p)), crack)
	if share <= 0.0: return Vector2.ZERO
	return Vector2(old.call(p.x, p.y) + lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, rim)) - 0.9 * smoothstep(-203.4, -204.8, p.x) * smoothstep(-53.0, -51.6, p.y), share)      # (under the way home it goes down out of sight, but not before it's past its own border)
