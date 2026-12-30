extends RefCounted
## Where a building stands, and what that does to it. A place is a handful of numbers, 0 (none) to 1 (as much as there is):
##
##   snow   lying about      cold   wind      rock   bare stone underfoot      mud   deep and sticky      wet   rain, all the time
##   water  it stands in it  slope  steep ground      ash   from a volcano     dark  in a cave             green  things grow well
##   jade   jadeite in the rock
##
##     BuildingMaker.make({"style": "teahouse", "seed": 7, "place": "crag"})            one of the places below
##     BuildingMaker.make({"style": "house", "place": {"mud": 0.8, "wind": 0.5}})        or your own numbers
##     BuildingMaker.make({"style": "house", "place": ["marsh", {"snow": 0.4}]})         or some of each (the larger number wins)
##     BuildingMaker.street(parent, path, 3, "", 0.5, {"place": func(at): return ...})   or worked out for each plot
##     BuildingMaker.put(level, at, yaw, {"seed": 7})                                    or let it look round for itself: here()
##
## A new place:        PLACES.register("orchard", {"green": 1.0, "wet": 0.2})
## A new rule:         PLACES.rule("green", func(p, k, r): p.pieces["street"] = {"fruit_stall": 1.0})
##   p is the plan, everything in it is open to change (see BuildingMaker.roll); k is how much of it there is here, 0..1;
##   r is the building's dice. Rules go in order, so a later one has the last word; and whatever the order itself asks for
##   beats them all.

const NUMBERS := ["snow", "cold", "wind", "rock", "mud", "wet", "water", "slope", "ash", "dark", "green", "jade"]

static var places := {
	"town": {"snow": 0.6, "cold": 0.3},
	"snowfield": {"snow": 1.0, "cold": 0.9, "wind": 0.4},
	"peak": {"snow": 0.8, "cold": 1.0, "wind": 1.0, "rock": 0.8, "slope": 0.6},
	"crag": {"rock": 1.0, "wind": 0.7, "snow": 0.3, "cold": 0.5, "slope": 0.6},
	"mire": {"mud": 1.0, "wet": 0.5, "green": 0.3},
	"marsh": {"mud": 0.5, "wet": 1.0, "water": 0.5, "green": 0.6},
	"river": {"water": 1.0, "wet": 0.5, "green": 0.6},
	"rainforest": {"wet": 1.0, "green": 1.0},
	"valley": {"green": 1.0, "wet": 0.2},
	"ashland": {"ash": 1.0, "rock": 0.6},
	"cave": {"dark": 1.0, "rock": 0.7, "wet": 0.3},
	"tunnel": {"dark": 1.0, "rock": 1.0},
	"mountainside": {"rock": 1.0, "slope": 0.5, "snow": 0.3, "cold": 0.4},
	"jade_mine": {"dark": 1.0, "rock": 1.0, "jade": 1.0},
}

static var _rules := []                       # [which number, what it does], in order


static func register(name: String, numbers: Dictionary) -> void:
	places[name] = numbers


## What people build there, for an order that doesn't say what style it wants (nothing, if they'd build the same as anywhere).
static func styles(place: Variant) -> Array:
	var here := of(place)
	if here.get("dark", 0.0) > 0.5: return ["cliff", "cliff", "stone_hut", "stone_hut", "workshop"]
	if here.get("rock", 0.0) > 0.6: return ["cliff", "stone_hut", "stone_hut", "house", "teahouse"]
	if here.get("water", 0.0) > 0.6: return ["dock", "dock", "stilt", "teahouse"]
	if here.get("mud", 0.0) > 0.6 or here.get("wet", 0.0) > 0.7: return ["stilt", "stilt", "house", "shop", "roundhouse"]
	if here.get("slope", 0.0) > 0.7: return ["stilt", "cliff", "house"]
	return []


## Which place each part of the game's own mountain is (the ids are the chart's: exploration_map.gd). Add yours here, or
## PLACES.regions["my_new_site"] = "mire".
static var regions := {
	"lantern_town": "town", "west_pass": "mountainside", "medusa_hollow": {"dark": 1.0, "wet": 0.6, "green": 0.8}, "jade_valley": "valley", "honey_bog": "marsh", "bee_cave": "cave",
	"east_terraces": {"rock": 0.5, "slope": 0.4, "snow": 0.2, "green": 0.4}, "glacier_overlook": {"snow": 0.5, "cold": 0.8, "rock": 0.5}, "cloud_dock": {"rock": 0.7, "wind": 0.8, "snow": 0.4, "cold": 0.4}, "medusa_shrine": {"rock": 0.6, "green": 0.5},
	"ice_canyon": {"snow": 0.9, "cold": 1.0, "rock": 0.6}, "summit_camp": "snowfield", "lantern_pass": {"snow": 0.8, "cold": 0.7, "wind": 0.5, "rock": 0.4}, "west_switchback_dock": {"rock": 0.7, "wind": 0.8, "snow": 0.6, "cold": 0.6}, "wind_bell": {"wind": 1.0, "rock": 0.7, "snow": 0.6, "cold": 0.7},
	"frost_spires": "peak", "alfs_plateau": {"green": 0.8, "snow": 0.2, "wind": 0.3}, "monastery": {"snow": 0.9, "cold": 0.9, "rock": 0.5}, "jade_mine": "jade_mine", "mount_gloom": "ashland", "gloom_wharf": "ashland", "bear_wharf": "peak", "bear_watch_terrace": "peak", "bears_peak": "peak",
}

## What sort of place [at] is, in the game's own world: the nearest part of the chart, how steep the ground is, which side
## of the mountain it's on, and whether it's under it.
static func here(level: Node3D, at: Vector3) -> Dictionary:
	var best := ""; var least := INF; var second := ""; var next := INF
	for q in load("res://scripts/exploration_map.gd").SITES:
		var far: float = maxf(0.0, (at - q.at).length() - q.r * 0.6) / (20.0 + q.r)
		if far < least: second = best; next = least; best = q.id; least = far
		elif far < next: second = q.id; next = far
	var out := of(regions.get(best, "town")); var other := of(regions.get(second, "town")); var share := clampf(0.5 * least / maxf(next, 0.001), 0.0, 0.5) if least > 0.0 else 0.0      # (halfway between two it's half and half)
	for k in NUMBERS: out[k] = lerpf(out.get(k, 0.0), other.get(k, 0.0), share)
	var under: bool = load("res://scripts/weather.gd").underground(at) or regions.get(best) is String and regions[best] in ["cave", "tunnel", "jade_mine"] and least <= 0.0
	if under: out.dark = 1.0; out.rock = maxf(out.rock, 0.8); out.snow = 0.0; out.wind = 0.0; out.green = minf(out.green, 0.3)
	else:
		out.dark = 0.0; out.jade *= 0.5; out.snow *= 1.0 - 0.6 * load("res://scripts/weather.gd").sunniness(at)
		var a := ground(level, at + Vector3(3, 0, 0)); var b := ground(level, at - Vector3(3, 0, 0)); var c := ground(level, at + Vector3(0, 0, 3)); var d := ground(level, at - Vector3(0, 0, 3)); out.slope = clampf(Vector2(a - b, c - d).length() / 6.0 / 0.7, 0.0, 1.0)      # (0.7 up for 1 along is as steep as it gets)
	return of(out)


## How high the ground is there.
static func ground(level: Node3D, at: Vector3) -> float:
	var land = level.get("terrain"); var up = level.get("high")
	if land and (at.z > -240.0 or up == null): return land.ground_y(at.x, at.z)
	return up.ground_y(at.x, at.z) if up else at.y


static func rule(number: String, what: Callable) -> void:
	_start(); _rules.append([number, what])


## What sort of place that is: a name, numbers, or a list of either. Rounded off to tenths, so that buildings next door to
## each other can share what's been worked out.
static func of(place: Variant) -> Dictionary:
	var out := {}
	for q in (place if place is Array else [place]):
		if q is String and not places.has(q) and q != "":
			push_warning("Buildings: no place called %s; there's %s" % [q, ", ".join(places.keys())])
		var here: Dictionary = q if q is Dictionary else places.get(q, {})
		for k in here: out[k] = maxf(out.get(k, 0.0), snappedf(clampf(here[k], 0.0, 1.0), 0.1))
	return out


## Change the plan [p] to suit the place. (BuildingMaker.roll calls this, before what the order asks for goes in.)
static func suit(p: Dictionary, place: Variant, seed_: int) -> void:
	_start()
	var here := of(place); var r := RandomNumberGenerator.new(); r.seed = hash("place %d" % seed_)
	p.place = here
	p.snow = 0.0                                     # (unless it says so)
	for q in _rules:
		if here.get(q[0], 0.0) > 0.0: q[1].call(p, float(here[q[0]]), r)
	p.snow = snappedf(p.snow, 0.05); p.base = snappedf(p.base, 0.01); p.eaves = snappedf(clampf(p.eaves, 0.7, 1.4), 0.01); p.pitch = snappedf(clampf(p.pitch, 0.8, 1.45), 0.01); p.lift = snappedf(p.lift, 0.01)
	p.legs = snappedf(maxf(p.legs, 0.0), 0.05); p.green = snappedf(p.green, 0.01); p.high = snappedf(p.high, 0.01)


static func _start() -> void:
	if _rules.is_empty():
		_rules = [["snow", _snow], ["cold", _cold], ["green", _green], ["rock", _rock], ["wet", _wet], ["mud", _mud], ["wind", _wind], ["slope", _slope], ["ash", _ash], ["dark", _dark], ["water", _water], ["jade", _jade]]


## Of these, this many times as likely as each other.
static func like(p: Dictionary, slot: String, what: Dictionary) -> void:
	p.pieces[slot] = what
	if p.has.has(slot): p.has[slot] = true


## Paint it more like [colour], by [k].
static func tone(p: Dictionary, parts: Array, colour: String, k: float) -> void:
	for part in parts: p.colours[part] = (p.colours[part] as Color).lerp(Color(colour), k)


# ------------------------------------------------------------------------------------------------- the rules

## Deep snow: a steep roof to shed it, the floor up out of the drifts, shutters, a stove, and something to dig yourself out with.
static func _snow(p: Dictionary, k: float, r: RandomNumberGenerator) -> void:
	p.snow = k
	if k < 0.7: return
	p.pitch += 0.35 * (k - 0.4); p.base = minf(p.base + 0.25 * k, maxf(p.base, 0.95)); p.eaves += 0.12
	p.has.awning = false; p.green *= 0.2; p.airy = false
	if r.randf() < 0.6: p.garden = 0.0
	like(p, "window", {"shuttered": 3.0, "grid": 1.0, "steps": 1.0}); like(p, "yard", {"firewood": 3.0, "log_pile": 1.0})
	like(p, "street", {"sledge": 3.0, "snow_shovels": 2.0, "hay_rack": 1.0, "scratching_post": 1.0})


static func _cold(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	if k < 0.5: return
	p.has.chimney = true; p.has.drape = true; p.lit = minf(1.0, p.lit + 0.25 * k); p.airy = p.airy and k < 0.8
	p.pieces["drape"] = {"blanket": 3.0, "banner": 1.0}


## Bare rock: build with what there is. Often it's stone from the ground to the eaves; if not, the end walls are, on a footing
## of boulders, with slates on the roof and a wall round the yard. (Loose rocks lie on the ground, by the door.)
static func _rock(p: Dictionary, k: float, r: RandomNumberGenerator) -> void:
	if k < 0.4: return
	if not p.style in ["temple", "pagoda", "gatehouse", "pavilion", "stilt", "dock"]:
		p.stone = p.stone or k > 0.6 and p.style != "teahouse" and r.randf() < 0.7 * k
		like(p, "wall", {"rubble": 5.0, "half_timber": 1.0 if k < 0.9 and not p.stone else 0.0}); like(p, "post", {"square": 2.0, "round": 1.0})
		tone(p, ["post", "trim", "trim2", "door"], "5a4636", 0.45 * k)
	if not (p.pieces.get("base", "") is String and p.pieces.get("base", "") == "timber_deck") and p.cliff <= 0.0:
		like(p, "base", {"boulders": 1.0}); like(p, "steps", {"rough": 1.0})
	if not p.tiles in ["gold", "red"]: p.tiles = "slate"
	like(p, "fence", {"drystone": 1.0}); like(p, "plant", {"rocks": 3.0, "bonsai": 1.0, "shrub": 0.5})
	p.has.buttress = k > 0.6 and p.sides == 0 and r.randf() < 0.75
	p.garden *= 1.0 if r.randf() > 0.5 * k else 0.0


## Wind: low, tight to the ground, everything tied down, and only bells are left out in it. (Stones roped to the roof are what
## you'd really see up there, but they look like a mistake: they're only there if the order says {"has": {"roof_weight": true}}.)
static func _wind(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	if k < 0.5: return
	p.lift *= 1.0 - 0.55 * k; p.eaves = lerpf(p.eaves, 0.7, k); p.pitch = lerpf(p.pitch, 0.95, 0.5 * k); p.has.awning = false
	if not p.style in ["pagoda", "gatehouse"]: p.storeys = mini(p.storeys, 2 if k < 0.9 else 1); p.high = 2.6
	like(p, "window", {"shuttered": 4.0, "steps": 1.0}); like(p, "hanging", {"bell": 3.0, "rope_tassel": 1.0}); like(p, "strung", {"prayer_flags": 3.0, "ropes": 1.0})
	p.has.sign = p.has.sign and p.style != "workshop"; p.has.chime = true
	if k > 0.8: p.balcony = false


## Mud: the floor well off the ground, boards to walk on, brick where it splashes, and somewhere to scrape your hooves.
static func _mud(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	p.mud = snappedf(k, 0.1)
	if k < 0.4: return
	p.base = maxf(p.base, 0.45 + 0.45 * k); like(p, "base", {"staddles": 1.0}); like(p, "steps", {"timber": 1.0}); like(p, "path", {"duckboards": 1.0})
	if p.style in ["house", "shop", "teahouse", "workshop"]: like(p, "wall", {"brick_foot": 3.0, "boards": 2.0})
	like(p, "street", {"hoof_scraper": 4.0, "trough": 1.0, "pull_cart": 1.0}); p.crops = ["leeks", "cabbages", "bean_poles"]; tone(p, ["wall"], "a8987c", 0.4 * k)


## Rain: wide eaves over a porch, thatch or mossy tiles, and somewhere for it all to go.
static func _wet(p: Dictionary, k: float, r: RandomNumberGenerator) -> void:
	p.moss = snappedf(k, 0.1)
	if k < 0.4: return
	p.eaves += 0.32 * k; p.pitch += 0.12 * k; p.base = maxf(p.base, 0.35 + 0.3 * k); p.age = minf(0.9, p.age + 0.2); p.has.spout = true
	if p.porch <= 0.0 and p.sides == 0 and not p.through and not p.open and p.style != "pagoda": p.porch = 1.2
	if p.tiles == "grey" and r.randf() < 0.75 * k: p.tiles = "thatch"
	like(p, "plant", {"shrub": 2.0, "reeds": 2.0, "bamboo_pot": 1.0}); like(p, "path", {"stepping_stones": 1.0})


## Standing in it: legs, a landing, nets and weed to dry.
static func _water(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	if k < 0.4: return
	if p.style in ["pagoda", "temple", "gatehouse"]:
		p.base = maxf(p.base, 1.0); p.legs = p.base + 1.2 * k                                          # (too heavy for legs: a stone footing, down into the bed)
	else:
		p.base = maxf(p.base, 0.6 + 0.5 * k); p.legs = p.base + 1.6 * k; like(p, "base", {"timber_deck": 1.0}); like(p, "steps", {"timber": 1.0})
	like(p, "path", {"jetty": 1.0} if k > 0.7 else {"duckboards": 1.0}); like(p, "rail", {"cross": 1.0, "bars": 1.0}); p.porch_rail = p.porch > 0.0
	if k > 0.7:                                                                # (nothing out front, or behind, but water)
		p.garden = 0.0; p.mud = 0.0
		for what in ["street", "yard", "guard", "plant"]: p.has[what] = false
		if p.shape == "courtyard": p.shape = "plain"


static func _slope(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	p.legs = maxf(p.legs, p.base + 1.4 * k)                                                             # (its footing goes down to the low side)
	if k > 0.4:
		p.garden = 0.0
		if p.shape == "courtyard": p.shape = "stepped"


## Everything grows: a garden, blossom on every ledge, something up every wall.
static func _green(p: Dictionary, k: float, r: RandomNumberGenerator) -> void:
	p.green = lerpf(p.green, 0.95, k)
	if k < 0.5: return
	p.has.vine = true; p.has.plant = true; p.airy = p.airy or r.randf() < 0.4 * k
	if p.garden <= 0.0 and p.style in ["house", "teahouse", "workshop", "roundhouse"]: p.garden = [7.0, 8.5, 10.0][r.randi() % 3]
	like(p, "plant", {"shrub": 3.0, "flowers": 2.0, "bamboo_pot": 1.0, "bonsai": 1.0}); like(p, "path", {"stepping_stones": 1.0}); like(p, "sill", {"flower_box": 3.0, "herb_pots": 1.0})


## Under a volcano: dark stone, iron on the roof, grey dust over everything, and sand to put yourself out with.
static func _ash(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	p.cover = "ash"; p.snow = 0.45 * k; p.rocks = "basalt"; p.green = 0.0; p.garden = 0.0; p.lit = 1.0; p.lanterns = "red_lantern"
	p.tiles = "iron"; tone(p, ["wall"], "6a625c", 0.6 * k); tone(p, ["post", "trim2", "door"], "4a2018", 0.5 * k); tone(p, ["trim"], "33302e", 0.6 * k)
	p.has.vine = false; p.has.plant = false; p.has.awning = false; p.has.chimney = true; like(p, "street", {"fire_buckets": 3.0, "drum": 1.0}); p.has.bank = true


## In a jadeite mine: it's what everything's made of.
static func _jade(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	if k < 0.4: return
	p.rocks = "jade"; p.stone = p.stone or not p.style in ["temple", "pagoda", "gatehouse", "pavilion", "stilt", "dock"]; tone(p, ["trim", "trim2", "door"], "2c5c48", 0.5 * k)


## In a cave: no weather, and no daylight. Lanterns, mushrooms and a cart for the ore.
static func _dark(p: Dictionary, k: float, _r: RandomNumberGenerator) -> void:
	if k < 0.5: return
	p.snow = 0.0; p.lit = 1.0; p.garden = 0.0; p.has.chimney = false; p.has.vine = false; p.has.awning = false; p.green = 0.0; p.has.spout = false
	p.pitch = minf(p.pitch, 0.95); p.storeys = mini(p.storeys, 2) if p.style != "pagoda" else p.storeys
	like(p, "strung", {"lanterns": 1.0}); p.has.hung = true; like(p, "hanging", {"round_lantern": 2.0, "lantern_stack": 1.0, "long_lantern": 1.0}); like(p, "plant", {"glow_shrooms": 4.0, "rocks": 1.0}); like(p, "street", {"ore_cart": 3.0, "bun_steamer": 1.0})
