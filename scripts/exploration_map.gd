extends RefCounted
class_name ExplorationMap
## The hand-drawn chart is a keepsake, not the three quest pieces and not a GPS.
## Shared discoveries are saved with the adventure; the "here" marker is per local player.
## UVs preserve the climb and branch order with extra room for the crowded foothills.

const SITES := [
	{"id": "lantern_town", "title": "Lantern Town", "kind": "town", "at": Vector3(0, 0, 3), "r": 19.0, "h": 6.0, "uv": Vector2(0.47, 0.89), "links": ["west_pass", "ice_canyon", "east_terraces"]},
	{"id": "west_pass", "title": "West Pass", "kind": "trail", "at": Vector3(-69, -25, -31), "r": 17.5, "h": 7.0, "uv": Vector2(0.35, 0.81), "links": ["jade_valley", "medusa_hollow"]},
	{"id": "medusa_hollow", "title": "Medusa’s Hollow", "kind": "shrine", "at": Vector3(-50, -12, -33), "r": 7.2, "h": 4.5, "uv": Vector2(0.23, 0.87), "links": []},
	{"id": "jade_valley", "title": "Jade Valley", "kind": "town", "at": Vector3(-120, -32, -64), "r": 28.0, "h": 8.0, "uv": Vector2(0.22, 0.72), "links": ["honey_bog", "bee_cave"]},
	{"id": "honey_bog", "title": "Honey Bog", "kind": "bog", "at": Vector3(-171, -32, -89), "r": 27.0, "h": 8.0, "uv": Vector2(0.10, 0.65), "links": ["bee_cave"]},
	{"id": "bee_cave", "title": "Bee Cave", "kind": "cave", "at": Vector3(-120, -32, -133), "r": 10.0, "h": 5.5, "uv": Vector2(0.23, 0.56), "links": []},
	{"id": "east_terraces", "title": "East Terraces", "kind": "trail", "at": Vector3(57, 8.5, 32), "r": 26.0, "h": 13.0, "uv": Vector2(0.65, 0.85), "links": ["cloud_dock"]},
	{"id": "cloud_dock", "title": "Cloud Dock", "kind": "dock", "at": Vector3(55, 32, -58), "r": 19.0, "h": 8.0, "uv": Vector2(0.76, 0.73), "links": ["summit_camp", "medusa_shrine"]},
	{"id": "medusa_shrine", "title": "Hidden Shrine", "kind": "shrine", "at": Vector3(100.9, 36.2, -54), "r": 5.3, "h": 3.8, "uv": Vector2(0.89, 0.67), "links": []},
	{"id": "ice_canyon", "title": "Ice Canyon", "kind": "ice", "at": Vector3(0, 8.4, -87), "r": 19.0, "h": 5.0, "uv": Vector2(0.50, 0.72), "links": ["summit_camp"]},
	{"id": "summit_camp", "title": "Summit Camp", "kind": "camp", "at": Vector3(0, 13, -182), "r": 29.0, "h": 8.0, "uv": Vector2(0.52, 0.57), "links": ["lantern_pass"]},
	{"id": "lantern_pass", "title": "Lantern Pass", "kind": "town", "at": Vector3(-82, 69, -418), "r": 30.0, "h": 12.0, "uv": Vector2(0.42, 0.46), "links": ["frost_spires"]},
	{"id": "frost_spires", "title": "The Spires", "kind": "peak", "at": Vector3(55, 105, -594), "r": 69.0, "h": 16.0, "uv": Vector2(0.65, 0.35), "links": ["monastery", "alfs_plateau"]},
	{"id": "alfs_plateau", "title": "Alf’s Plateau Farm", "kind": "trail", "at": Vector3(197, 115.53, -633.5), "r": 13.0, "h": 6.0, "uv": Vector2(0.82, 0.30), "links": []},
	{"id": "monastery", "title": "Frostbite Monastery", "kind": "town", "at": Vector3(-75, 148, -762), "r": 34.0, "h": 15.0, "uv": Vector2(0.46, 0.26), "links": ["jade_mine", "bears_peak"]},
	{"id": "jade_mine", "title": "Jadeite Mine", "kind": "cave", "at": Vector3(-174, 160, -800), "r": 14.0, "h": 8.0, "uv": Vector2(0.27, 0.23), "links": ["mount_gloom"]},
	{"id": "mount_gloom", "title": "Mount Gloom", "kind": "volcano", "at": Vector3(-205, 172, -905), "r": 34.0, "h": 14.0, "uv": Vector2(0.15, 0.12), "links": ["gloom_wharf"]},
	{"id": "gloom_wharf", "title": "Mount Gloom Wharf", "kind": "dock", "at": Vector3(-168.5, 172.84, -908.6), "r": 11.5, "h": 4.0, "uv": Vector2(0.285, 0.158), "links": ["bears_peak"]},
	{"id": "bears_peak", "title": "Bear’s Peak", "kind": "peak", "at": Vector3(0, 192, -925), "r": 36.0, "h": 12.0, "uv": Vector2(0.55, 0.11), "links": []},
]
const START_ID := "lantern_town"

var _seen: Dictionary = {START_ID: true}
var _markers: Dictionary = {}
var _real_anchors: Dictionary = {}


func set_anchor(id: String, at: Vector3) -> void:
	if _known(id) and at.is_finite():
		_real_anchors[id] = at


func observe(slot: int, at: Vector3, footing: bool) -> bool:
	if not at.is_finite() or slot < 1:
		return false
	var best := INF
	var hit := ""
	for entry: Dictionary in SITES:
		var id: String = entry["id"]
		# Quest entrances can have a very different underground Y. Interior anchors share the
		# same chart pin, but the shrine only reveals from its little outdoor landing.
		var center: Vector3 = _real_anchors.get(id, entry["at"])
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
		_markers[slot] = hit
		return true
	if not hit.is_empty() and _seen.has(hit):
		_markers[slot] = hit
	else:
		_markers.erase(slot)
	return false


func snapshot(slot: int) -> Dictionary:
	var paper: Array[Dictionary] = []
	for site: Dictionary in SITES:
		# Never hand undiscovered labels/positions or hidden links to the renderer.
		var id: String = site["id"]
		if not _seen.has(id):
			continue
		var links: Array[String] = []
		for linked: String in site["links"]:
			if _seen.has(linked):
				links.append(linked)
		paper.append({"id": id, "title": site["title"], "uv": site["uv"], "kind": site["kind"], "links": links})
	return {"entries": paper, "visited": _seen.duplicate(), "marker_id": String(_markers.get(slot, "")),
		"discovered": paper.size()}


func to_save() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in SITES:
		var id: String = entry["id"]
		if _seen.has(id):
			ids.append(id)
	return ids


func restore(data: Variant) -> void:
	_seen = {START_ID: true}
	_markers.clear()
	if not data is Array:
		return
	for value in data:
		if value is String and _known(value):
			_seen[value] = true


static func _known(id: String) -> bool:
	for site: Dictionary in SITES:
		if site["id"] == id:
			return true
	return false
