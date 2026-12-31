extends RefCounted
class_name ExplorationMap
## The hand-drawn chart is a keepsake, not the three quest pieces and not a GPS.
## Shared discoveries are saved with the adventure; the "here" marker is per local player.
## UVs preserve the climb and branch order with extra room for the crowded foothills.

const SITES := [
	{"id": "lantern_town", "title": "Lantern Town", "kind": "town", "at": Vector3(0, 0, 3), "r": 19.0, "h": 6.0, "uv": Vector2(0.520, 0.798), "links": ["west_pass", "ice_canyon", "east_terraces"]},
	{"id": "west_pass", "title": "West Pass", "kind": "trail", "at": Vector3(-69, -25, -31), "r": 17.5, "h": 7.0, "uv": Vector2(0.348, 0.708), "links": ["jade_valley"]},
	{"id": "medusa_hollow", "title": "Medusa’s Hollow", "kind": "shrine", "at": Vector3(52, 23.6, -294), "r": 14.0, "h": 5.0, "uv": Vector2(0.628, 0.560), "links": []},
	{"id": "jade_valley", "title": "Jade Valley", "kind": "town", "at": Vector3(-120, -31.5, -82), "r": 30.0, "h": 8.0, "uv": Vector2(0.647, 0.545), "links": ["honey_bog"]},
	{"id": "honey_bog", "title": "Honey Bog", "kind": "bog", "at": Vector3(-177, -32, -90), "r": 33.0, "h": 8.0, "uv": Vector2(0.221, 0.838), "links": ["bee_cave"]},
	{"id": "bee_cave", "title": "Bee Cave", "kind": "cave", "at": Vector3(-181, -30.02, -134.8), "r": 5.2, "h": 5.3, "uv": Vector2(0.078, 0.736), "links": []},
	{"id": "east_terraces", "title": "East Terraces", "kind": "trail", "at": Vector3(70, 13, 32), "r": 34.0, "h": 16.0, "uv": Vector2(0.735, 0.646), "links": ["glacier_overlook", "cloud_dock"]},
	{"id": "glacier_overlook", "title": "Glacier Overlook", "kind": "lake", "at": Vector3(87.0, 33.1, -25.0), "r": 13.0, "h": 6.0, "uv": Vector2(0.878, 0.438), "links": []},
	{"id": "cloud_dock", "title": "Cloud Dock", "kind": "dock", "at": Vector3(55, 32, -58), "r": 19.0, "h": 8.0, "uv": Vector2(0.900, 0.609), "links": ["medusa_shrine"], "ferry_links": ["west_switchback_dock"]},
	{"id": "medusa_shrine", "title": "Hidden Shrine", "kind": "shrine", "at": Vector3(100.9, 36.2, -54), "r": 5.3, "h": 3.8, "uv": Vector2(0.936, 0.547), "links": []},
	{"id": "ice_canyon", "title": "Ice Canyon", "kind": "ice", "at": Vector3(0.6, 8.4, -84), "r": 19.0, "h": 5.0, "uv": Vector2(0.560, 0.463), "links": ["summit_camp"]},
	{"id": "summit_camp", "title": "Two Falls Camp", "kind": "camp", "at": Vector3(0, 13, -182), "r": 29.0, "h": 8.0, "uv": Vector2(0.579, 0.608), "links": ["lantern_pass", "medusa_hollow"]},
	{"id": "lantern_pass", "title": "Lantern Pass", "kind": "town", "at": Vector3(-101, 101, -572), "r": 35.0, "h": 10.0, "uv": Vector2(0.435, 0.449), "links": ["frost_spires","west_switchback_dock","wind_bell"]},
	{"id": "west_switchback_dock", "title": "West Switchback Harbor", "kind": "dock", "at": Vector3(-198,84,-500), "r": 15.0, "h": 5.0, "uv": Vector2(0.280,0.421), "links": ["lantern_pass"], "ferry_links": ["gloom_wharf"]},
	{"id": "wind_bell", "title": "Wind-Bell Fortress", "kind": "town", "at": Vector3(-99, 112, -522), "r": 20.0, "h": 6.0, "uv": Vector2(0.719, 0.309), "links": []},
	{"id": "frost_spires", "title": "The Spires", "kind": "peak", "at": Vector3(55, 105, -594), "r": 69.0, "h": 16.0, "uv": Vector2(0.416, 0.306), "links": ["monastery", "alfs_plateau"]},
	{"id": "alfs_plateau", "title": "Alf’s Plateau Farm", "kind": "trail", "at": Vector3(197, 115.53, -633.5), "r": 13.0, "h": 6.0, "uv": Vector2(0.837, 0.833), "links": []},
	{"id": "monastery", "title": "Frostbite Monastery", "kind": "town", "at": Vector3(-75, 185, -762), "r": 34.0, "h": 15.0, "uv": Vector2(0.654, 0.371), "links": ["jade_mine", "bears_peak"]},
	{"id": "jade_mine", "title": "Jadeite Mine", "kind": "cave", "at": Vector3(-174, 160, -800), "r": 14.0, "h": 8.0, "uv": Vector2(0.318, 0.518), "links": ["mount_gloom"]},
	{"id": "mount_gloom", "title": "Mount Gloom", "kind": "volcano", "at": Vector3(-205, 172, -905), "r": 34.0, "h": 14.0, "uv": Vector2(0.111, 0.213), "links": ["gloom_wharf"]},
	{"id": "gloom_wharf", "title": "Mount Gloom Wharf", "kind": "dock", "at": Vector3(-168.5, 172.84, -908.6), "r": 11.5, "h": 4.0, "uv": Vector2(0.174, 0.405), "links": [], "ferry_links": ["bear_wharf"]},
	{"id": "bear_wharf", "title": "Bear East Quay", "kind": "dock", "at": Vector3(65,205,-966), "r": 15.0, "h": 6.0, "uv": Vector2(0.681, 0.217), "links": ["bears_peak"], "ferry_links": ["cloud_dock"]},
	{"id": "bear_watch_terrace", "title": "Watch Terrace", "kind": "trail", "at": BearWharf.WATCH_TERRACE, "r": 3.7, "h": 1.70, "uv": Vector2(0.538, 0.382), "links": []},
	{"id": "bears_peak", "title": "Bear’s Peak", "kind": "peak", "at": Vector3(0, 192, -925), "r": 36.0, "h": 12.0, "uv": Vector2(0.586, 0.262), "links": []},
]
const START_ID := "lantern_town"
const ATLAS := preload("res://scripts/concept_atlas.gd")

var _seen: Dictionary = {START_ID: true}
var _markers: Dictionary = {}
var _real_anchors: Dictionary = {}
var _passenger_arrivals: Dictionary = {}
var _built: Dictionary = {}
var _active: Array = SITES.duplicate()
var _lower_bridge: Vector3
var _pending_plates: Dictionary = {}


## Use only from the location's assembled scene, after its real floor exists.
## Parent is an actual, walkable route origin. Pass "" when there is no playable
## connection yet; never draw a ferry link here for scenery traffic.
func register_atlas_site(id: String, at: Vector3, linked_from: String = "") -> bool:
	if not at.is_finite() or not ATLAS.RESERVED.has(id) or _built.has(id):
		return false
	if not linked_from.is_empty() and not _known(linked_from):
		return false
	var data: Dictionary = ATLAS.RESERVED[id].duplicate(true)
	data["id"] = id
	data["at"] = at
	data["links"] = [] if linked_from.is_empty() else [linked_from]
	_built[id] = data
	_active.append(data)
	return true


func _sites() -> Array:
	return _active


## Main calls this after the town, folk and mine floors are assembled, before
## restoring discoveries. A standalone chart has no access to these areas.
func register_landmarks(level: Node3D) -> void:
	_register_new_public_sites(level)
	var counter:=level.get_node_or_null("TwoSpoonsIceCream/LocalHoneyCounterService")
	if counter:
		_register_arrival("two_spoons",counter.counter_point())
	if is_instance_valid(level.passenger_network):
		var ferry=level.passenger_network
		for i in ferry.SITE_IDS.size():
			_passenger_arrivals[ferry.SITE_IDS[i]]=ferry.landings[i]
	# Offsets are in the buildings' own frames, including the angled porch.
	for row in [
		["granny_ram","GrannyRamCharmLane", Vector3(0,0,.72)],
		["gomez_stop","GomezWarmingStop", Vector3(0,0,.69)],
		["casey_tavern","LanternTown/TumbledownTavern/Deck", Vector3(1.0,.30,4.7)],
		["three_lantern_city","HighMountain/Three Lantern City/Arrival",Vector3.ZERO],
		["chick_camp","CheeksChickCamp", Vector3(0,0,12.0)],
		["chasm_settlements","IceCanyon", Vector3(-0.4,8.45,-123.6)],
		["pirate_docks","PirateCatDocks", Vector3(5,0,0)],
		["haunted_mansion","ScaryMansion",Vector3(0,0,16.0)],
		["boots_club","BootsAndPantsClub", Vector3(5.0,0,17.0)],
		["snowy_ridge_outpost","HighMountain/SnowyRidgeOutpost", Vector3(0,0,1.35)],
		["pit_coliseum","HighMountain/PitColiseum/Arrival",Vector3.ZERO],
		["carl_terrace","HighMountain/Saddle/WindBellFortress/CarlQuietTerrace", Vector3(-101.6,107.2,-496.4)],
		["brassworks","MountGloom/MountGloomWharf/OreTransferTrestle/BeltonsBrassworks", Vector3(-17.62,.84,36.34)],
	]:
		var place := level.get_node_or_null(row[1]) as Node3D
		if place:
			_register_arrival(row[0],place.to_global(row[2]))
	if _built.has("haunted_mansion"):
		_built.haunted_mansion.links=["frost_spires","monastery"]
	if _built.has("three_lantern_city"):
		_built.three_lantern_city.links=["summit_camp","lantern_pass"]
	if level.goat_shrine:
		_register_arrival("goat_shrine",level.goat_shrine.arrival())
	if _built.has("chasm_settlements"):
		_lower_bridge = Vector3(level.BRIDGE_X,level.SHELF_TOP,_built.chasm_settlements.at.z)
		_built.chasm_settlements.links = ["ice_canyon","summit_camp"]
	if not level.mine or not level.mine.line_hub:
		return
	var hub = level.mine.line_hub
	if hub.cliff:
		_register_arrival("cliffworks",hub.cliff.lower_board)
	if hub.lower:
		_register_arrival("honeyvein_lower",hub.lower.entry)
	if hub.ash and not hub.ash.track.is_empty():
		_register_arrival("ash_adit",hub.ash.track[0])
		_built.ash_adit.links = ["jade_mine","mount_gloom"]
	# Neither end of the secret branch leaves a rumor. A player arriving
	# from Gloom can find the chasm before the survey walk.
	var route = level.get_node_or_null("GoldenHoneyRoute")
	if route and route.survey and route.cavern and _built.has("cliffworks"):
		_register_arrival("old_survey_walk",route.survey.to_global(Vector3(3.2,2.56,-18)))
		_register_arrival("golden_chasm",route.cavern.to_global(route.cavern.ISLAND_SPUR[0]))
		_built.golden_chasm.links = ["old_survey_walk","mount_gloom"]


# Authoritative real floors, not arbitrary map coordinates. The three
# shoreline/forest anchors use the checkpoint installer's existing verified
# public standing surfaces. This does not unlock a checkpoint or a site.
func _register_new_public_sites(level:Node3D)->void:
	for fire in level.campfires:
		if not is_instance_valid(fire) or not fire.is_inside_tree():continue
		var id:=String(fire.get_meta("checkpoint_site",""))
		if id in ["monk_forest","great_wall_lakeshore","great_wall_play_shore"]:
			_register_arrival(id,fire.global_position)
	if not is_instance_valid(level.high):return
	var bridge:=level.high.get_node_or_null("HighLakeAdventure/LakeInletBridge") as Node3D
	if bridge==null:return
	var deck:=bridge.get_node_or_null("ContinuousStoneDeck") as StaticBody3D
	if deck==null:return
	# The center of the continuous native bridge deck is an authored
	# walkable landing; verify the ray actually hits its own collision.
	var at:=bridge.to_global(Vector3(0,0,0))
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.45,at-Vector3.UP*.45,1)
	var hit:=level.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider==deck and hit.normal.y>.75:
		_register_arrival("high_lake_bridge",hit.position)


func _register_arrival(id: String, at: Vector3) -> void:
	register_atlas_site(id,at,ATLAS.RESERVED[id].parent)


## Explicitly-invoked planning overlay. Draft markers are not gameplay
## locations, not counted on the chart, and don't expose an artwork key.
func planning_snapshot() -> Array[Dictionary]:
	var draft:Array[Dictionary]=[]
	for id:String in ATLAS.RESERVED:
		if id in ["monk_forest","high_lake_bridge","great_wall_lakeshore","great_wall_play_shore"]:continue
		if _built.has(id):
			continue
		var entry:Dictionary=ATLAS.RESERVED[id]
		var title:=String(entry["title"]) if id!="grand_bee_latis" else "Sealed postgame district"
		draft.append({"title":title,"uv":entry["uv"]})
	return draft


func take_atlas_reveal(slot: int) -> String:
	var id := String(_pending_plates.get(slot, ""))
	_pending_plates.erase(slot)
	return id


func set_anchor(id: String, at: Vector3) -> void:
	if _known(id) and at.is_finite():
		_real_anchors[id] = at


## A physical major-settlement arrival query independent of discoveries/markers.
## Atlas "town" also labels small businesses and the manor/arena; they do not
## qualify as separate towns for an enemy cooldown. The bog is a settlement.
const SNOW_TRAVEL_TOWNS := ["lantern_town", "jade_valley", "honey_bog", "lantern_pass",
	"wind_bell", "monastery", "three_lantern_city", "chasm_settlements", "grand_bee_latis"]

func snow_travel_town(at: Vector3, only := "", margin := 0.0) -> String:
	if not at.is_finite(): return ""
	var best := INF
	var result := ""
	for entry: Dictionary in _sites():
		var id: String = entry.id
		if not id in SNOW_TRAVEL_TOWNS or (not only.is_empty() and id != only):
			continue
		var center: Vector3 = _real_anchors.get(id,entry.at)
		var dxz := Vector2(at.x-center.x,at.z-center.z).length()
		var dy := absf(at.y-center.y)
		var radius: float = entry.r
		var height: float = entry.h
		if dxz > radius+margin or dy > height+margin: continue
		var score := dxz/radius+dy/height*0.35
		if score < best:
			best=score; result=id
	return result


func observe(slot: int, at: Vector3, footing: bool) -> bool:
	if not at.is_finite() or slot < 1:
		return false
	var best := INF
	var hit := ""
	for entry: Dictionary in _sites():
		var id: String = entry["id"]
		# Quest entrances can have a very different underground Y. Interior anchors share the
		# same chart pin, but the shrine only reveals from its little outdoor landing.
		var center: Vector3 = _mine_center(at) if id == "jade_mine" else _real_anchors.get(id, entry["at"])
		if _passenger_arrivals.has(id):
			var berth:Vector3=_passenger_arrivals[id]
			if at.distance_squared_to(berth)<at.distance_squared_to(center):center=berth
		var limit: float = entry["r"]
		var dy := absf(at.y - center.y)
		var dxz := Vector2(at.x - center.x, at.z - center.z).length()
		if dy > float(entry["h"]) or dxz > limit:
			continue
		var score := dxz / limit + dy / float(entry["h"]) * 0.35
		if score < best:
			best = score
			hit = id
	if footing and not hit.is_empty() and not _seen.has(hit):
		_seen[hit] = true
		if ATLAS.PLATES.has(hit):
			_pending_plates[slot] = hit
		_markers[slot] = hit
		return true
	if not hit.is_empty() and _seen.has(hit):
		_markers[slot] = hit
	else:
		_markers.erase(slot)
	return false


# The shaft is at a separate vertical layer. Show the same mine pin in
# the exchange hall, rather than losing the player's map marker underground.
func _mine_center(x: Vector3) -> Vector3:
	if x.y >= -100.0:
		return _real_anchors.get("jade_mine", JadeMine.MOUTH)
	# The portal is at the near wall, 22 m short of the hall center. A
	# single 14 m pin there misses the Exchange and most of the shaft.
	var entry := JadeMine.INSIDE
	var edge := entry.z - JadeMine.SHAFT
	var half := JadeMine.HALL
	if x.z <= edge and x.z >= edge-2.0*half and absf(x.x-entry.x) <= half:
		return Vector3(x.x,entry.y,x.z)
	return Vector3(entry.x,entry.y,clampf(x.z,edge,entry.z))


## Where [slot] is on the chart ("" for nowhere in particular).
func marker(slot: int) -> String:
	return String(_markers.get(slot, ""))


## Decorative journal material only. Uses the player's already charted
## region, widening the tiny atlas arrival pins over actual authored
## interiors. Never discovers, labels or stores a new place.
func decorative_site(slot: int, at: Vector3) -> String:
	if not at.is_finite():
		return ""
	if _seen.has("haunted_mansion") and _built.has("haunted_mansion"):
		var estate := preload("res://scripts/scary_mansion_plan.gd")
		if estate.FOOT.grow(6.).has_point(Vector2(at.x,at.z)) and at.y >= estate.CENTER.y-10. and at.y <= estate.CENTER.y+estate.FLOOR_H*5.:
			return "haunted_mansion"
	if _seen.has("bee_cave") and (BeeCavePassage.protects_fall(at) or preload("res://scripts/bee_latis_path.gd").inside(at)):
		return "bee_cave"
	if _seen.has("honey_bog") and HoneyBog.vapor_zone(at) > .08:
		return "honey_bog"
	if _seen.has("jade_mine") and at.y < -150.:
		var center := _mine_center(at)
		if absf(at.y-center.y) < 18. and Vector2(at.x-center.x,at.z-center.z).length() < 16.:
			return "jade_mine"
	return marker(slot)


func snapshot(slot: int) -> Dictionary:
	var paper: Array[Dictionary] = []
	var rumors: Array[Vector2] = []
	for site: Dictionary in _sites():
		# Only deliberately foreshadowed, anonymous survey marks may predate discovery.
		var id: String = site["id"]
		if not _seen.has(id):
			var parent := String(ATLAS.RUMOR_FROM.get(id, site.get("parent", "")))
			if not site.get("secret", false) and not parent.is_empty() and _seen.has(parent):
				rumors.append((site["uv"] as Vector2) + Vector2(.012,-.009))
			continue
		var links: Array[String] = []
		for linked: String in site["links"]:
			# Replace the old shortcut on paper only once the intermediate
			# stop has been visited. Keep routes intact for returning saves.
			if id == "ice_canyon" and linked == "summit_camp" and _seen.has("chasm_settlements"):
				continue
			if id == "jade_mine" and linked == "mount_gloom" and _seen.has("ash_adit"):
				continue
			if _seen.has(linked):
				links.append(linked)
		var ferries: Array[String] = []
		for linked: String in site.get("ferry_links", []):
			if _seen.has(linked):
				ferries.append(linked)
		paper.append({"id": id, "title": site["title"], "uv": site["uv"], "kind": site["kind"],
			"links": links, "ferry_links": ferries, "plate": ATLAS.plate(id),
			"at": _real_anchors.get(id, _passenger_arrivals.get(id,site["at"])), "radius": site["r"]})
	return {"entries": paper, "visited": _seen.duplicate(), "marker_id": String(_markers.get(slot, "")),
		"discovered": paper.size(), "rumors": rumors, "total": _sites().size()}


func to_save() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _sites():
		var id: String = entry["id"]
		if _seen.has(id):
			ids.append(id)
	return ids


## A new story starts at home, which isn't on the map; so there's nothing on it yet, not even Lantern Town.
func from_home() -> void:
	_seen.clear(); _markers.clear(); _pending_plates.clear()


func restore(data: Variant) -> void:
	_seen = {} if data is Array else {START_ID: true}                 # (older saves always have the town in them)
	_markers.clear()
	_pending_plates.clear()
	if not data is Array:
		return
	for value in data:
		if value is String and _known(value):
			_seen[value] = true


func _known(id: String) -> bool:
	for site: Dictionary in _sites():
		if site["id"] == id:
			return true
	return false
