extends RefCounted
## The pieces a building's made of, by slot. Three ways in, all equal once they're there:
##  - drawn in code, below (PIECES);
##  - a model dropped in assets/building_parts/<slot>/: any .glb, .tscn or mesh. Beside it, if you like, a .json of the
##    same name: {"styles": ["shop"], "weight": 2, "fit": "stretch", "turn": 180, "dress": {"Tiles": "roof"}}
##  - register("door", "my_door", func(s, size, r, look): ..., {"weight": 3}) from any script.
##
## A piece is drawn standing at the origin, facing +Z, into the box [size] it's been given (metres; a wall panel's box is
## one bay wide, one storey high and about 0.2 deep). [r] is the building's own dice: use it for anything random, and the
## same seed always gives the same building. [look] is the building's plan so far (style, storey, snow...).

const FINE := preload("res://scripts/visual/how_fine.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const FOLDER := "res://assets/building_parts/"
const SLOTS := ["base", "steps", "post", "door", "window", "wall", "rail", "bracket", "ridge_end", "finial", "hanging", "sign", "awning", "chimney", "yard", "plant", "vine", "charm", "sill", "shingle", "street", "guard", "fence", "gate", "crop", "backyard", "bridge", "strung", "drape", "room"]
## Slots only some places fill (places.gd): from the steps out; from the eaves to the ground; against the walls; on the roof.
const MORE := ["path", "spout", "buttress", "roof_weight", "dock"]

## slot -> name -> {make, styles ([] = any), weight}
static var _all := {}
static var _looked := false
static var _bake_revision := 0 # invalidate the optional immutable assembly signature on registrations


static func register(slot: String, name: String, make: Callable, about := {}) -> void:
	if not _all.has(slot):
		_all[slot] = {}
	var p := {"name": name, "slot": slot, "make": make, "styles": [], "weight": 1.0}
	p.merge(about, true)
	_all[slot][name] = p
	_bake_revision += 1


## Every piece that'd do for [slot] in this [style].
static func options(slot: String, style := "", snow := 0.5) -> Array:
	_gather()
	var fits := []; var any := []
	for p: Dictionary in _all.get(slot, {}).values():
		if p.has("snow") and (snow < p.snow[0] or snow > p.snow[1]):            # (a snowy bush isn't for the sunny side)
			continue
		if style in p.styles:
			fits.append(p)
		elif p.styles.is_empty():
			any.append(p)
	return fits + any


## Pick one: [want] is a name, a list of names, {"name": how likely}, or null for whatever suits the style.
static func pick(slot: String, style: String, r: RandomNumberGenerator, want: Variant = null, snow := 0.5) -> Dictionary:
	_gather()
	var pool := {}
	if want is String:
		pool[want] = 1.0
	elif want is Array:
		for w in want:
			pool[w] = 1.0
	elif want is Dictionary:
		pool = want
	else:
		for p in options(slot, style, snow):
			pool[p.name] = float(p.weight)
	var total := 0.0
	for k in pool:
		total += pool[k]
	var at = r.randf() * total
	for k in pool:
		at -= pool[k]
		if at <= 0.0:
			if _all.get(slot, {}).has(k):
				return _all[slot][k]
			if k != "none":
				push_warning("Buildings: there's no %s called %s" % [slot, k])
			return {}
	return {}


static func draw(p: Dictionary, s, size: Vector3, r: RandomNumberGenerator, look: Dictionary) -> void:
	if p.is_empty():
		return
	var was: Dictionary = s.begin() if s.watch != null else {}; var place: int = s.watch.size() if s.watch != null else 0
	var about: Array = COMES_OFF.get(p.slot, [])
	var up: float = s.over() if p.slot == "hanging" and s.open else 0.0             # (from the roof over it, however far up that is)
	if not about.is_empty() and about[1] > 0.0: s.hang(up, 0.0, about[1])           # (what hangs, swings)
	if not about.is_empty() and about[0] != "": s.loosen(about[0] if not p.name in SOFT else "bush", {"rings": p.name} if p.name in RINGS else {})
	if up > 0.02 and not s.low: s.tube(PackedVector3Array([Vector3(0, up + 0.03, 0), Vector3(0, -0.01, 0)]), 0.018 if p.name == "rope_tassel" else 0.009, "rope" if p.name in ["rope_tassel", "chime"] else "dark", 4)
	var grew: bool = s.alive
	if p.slot in GROWS: s.alive = true; s.root = s._now.origin.y
	p.make.call(s, size, r, look)
	s.alive = grew
	if not about.is_empty(): s.fixed(); s.unhang()
	if s.watch != null: s.watch.insert(place, {"slot": p.slot, "name": p.name, "box": s.reach(was), "at": s._now, "own": s.reach(was, s._now), "tris": s.triangles() - _count(was)})


static func _count(was: Dictionary) -> int:
	var n := 0
	for f in was.f: n += was.f[f] / 3
	return n


## Slots whose pieces come off whole when they're hit, and swing: slot -> [made of, how much it gives for each metre down]
const COMES_OFF := {"hanging": ["lantern", 1.0], "sill": ["clay", 0.0], "strung": ["", 0.0], "drape": ["", 0.0], "plant": ["clay", 0.0]}
## What rings: in the wind, a little, and when it's knocked. (scripts/buildings/stir.gd)
const RINGS := ["bell", "chime"]
## Slots with something growing in them: it stirs, bends out of your way, and drops its snow.
const GROWS := ["plant", "vine", "sill", "crop"]
## And plants with no pot: they'll grow round a post, and there's nothing to break.
const SOFT := ["shrub", "snowy_bush", "grass_clump", "flowers", "ferns", "climber", "twining"]


static func _gather() -> void:
	if _looked:
		return
	_looked = true
	var here = load("res://scripts/buildings/pieces.gd")
	for slot: String in PIECES:
		for name: String in PIECES[slot]:
			var about: Array = PIECES[slot][name]
			if not _all.get(slot, {}).has(name):
				register(slot, name, Callable(here, "_%s_%s" % [slot, name]), {"weight": about[0], "styles": about.slice(1)})
	for slot: String in MODELS:
		for name: String in MODELS[slot]:
			var about: Dictionary = {"weight": 1.0, "styles": [], "fit": "keep"}; about.merge(MODELS[slot][name], true)
			if ResourceLoader.exists(about.path) and not _all.get(slot, {}).has(name):
				register(slot, name, _model.bind(about.path, about), about)
	load("res://scripts/buildings/place_pieces.gd").add(); load("res://scripts/buildings/rock.gd").add(); load("res://scripts/buildings/harbour.gd").add()
	for slot: String in SLOTS + MORE:
		for file: String in ResourceLoader.list_directory(FOLDER + slot):
			var kind := file.get_extension().to_lower()
			if not kind in ["glb", "gltf", "tscn", "scn", "mesh", "res", "obj"]:
				continue
			var about := {"weight": 1.0}
			var note := FOLDER + slot + "/" + file.get_basename() + ".json"
			if ResourceLoader.exists(note):
				var read = load(note)
				if read is JSON and read.data is Dictionary:
					about.merge(read.data, true)
			register(slot, file.get_basename(), _model.bind(FOLDER + slot + "/" + file, about), about)


## Somebody's model, made to fit: "stretch" fills the box exactly, "keep" keeps its proportions (the default for
## things that stand on their own), "as_is" leaves its size alone.
static func _model(s, size: Vector3, _r, _look: Dictionary, path: String, about: Dictionary) -> void:
	var res = load(path)
	var scene: Node
	if res is PackedScene:
		scene = res.instantiate()
	elif res is Mesh:
		scene = MeshInstance3D.new(); scene.mesh = res
	else:
		return
	var turn := Basis(Vector3.UP, deg_to_rad(float(about.get("turn", 0.0))))
	var bounds := AABB(); var first := true
	for m: MeshInstance3D in ([scene] if scene is MeshInstance3D else []) + scene.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			var b: AABB = Transform3D(turn, Vector3.ZERO) * s._within(m, scene) * m.mesh.get_aabb()
			bounds = b if first else bounds.merge(b); first = false
	if about.has("size"):
		size = Vector3(about.size[0], about.size[1], about.size[2])
	var k := Vector3.ONE
	match String(about.get("fit", "stretch")):
		"stretch": k = size / bounds.size.max(Vector3.ONE * 0.001)
		"keep": k = Vector3.ONE * minf(size.x / maxf(bounds.size.x, 0.001), size.y / maxf(bounds.size.y, 0.001))
	k *= float(about.get("scale", 1.0))
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	if not s.low:                                                 # (from far off nobody misses them)
		s.model(scene, Transform3D(Basis.from_scale(k), -foot * k) * Transform3D(turn, Vector3.ZERO), about.get("dress", {}))
		if about.get("solid", false):
			s.solid(bounds.size * k, Vector3(0, bounds.size.y * k.y * 0.5, 0))
	scene.free()


# --------------------------------------------------------------------- models the game already has
## [size]: the box to fit it in, proportions kept. [snow]: only when there's this much about (from, to).
const KIT := "res://assets/models/kit/"
const MODELS := {
	"yard": {
		"hand_cart": {"path": KIT + "hand_cart.glb", "size": [1.9, 1.2, 1.2], "solid": true, "styles": ["shop", "workshop", "dock", "house"]},
		"market_goods": {"path": KIT + "market_goods.glb", "size": [1.5, 1.1, 1.5], "solid": true, "weight": 2, "styles": ["shop", "dock"]},
		"log_pile": {"path": KIT + "firewood.glb", "size": [1.5, 0.9, 0.9], "solid": true, "styles": ["house", "workshop", "stilt"]},
		"wash_tub": {"path": KIT + "wash_tub.glb", "size": [0.9, 0.7, 0.9], "solid": true, "styles": ["house", "stilt"]},
	},
	"plant": {
		"grass_clump": {"path": KIT + "grass_patch.glb", "size": [1.5, 0.6, 1.5], "snow": [0.0, 0.15]},
		"flowers": {"path": KIT + "flower_patch.glb", "size": [1.4, 0.6, 1.4], "snow": [0.0, 0.15], "weight": 2},
		"rocks": {"path": KIT + "rocks_a.glb", "size": [1.5, 0.9, 1.5], "weight": 0.6},
	},
}


# --------------------------------------------------------------------- drawn in code: name -> [how likely, styles...]

const PIECES := {
	"base": {"dressed_stone": [3.0], "moulded": [2.0, "temple", "pagoda", "gatehouse"], "timber_deck": [3.0, "stilt", "dock"]},
	"steps": {"stone": [3.0], "timber": [3.0, "stilt", "dock"]},
	"post": {"round": [4.0], "square": [2.0, "house", "workshop", "stilt", "dock"]},
	"door": {"panelled": [3.0], "lattice": [3.0], "studded": [4.0, "temple", "gatehouse"], "moon": [0.7, "teahouse", "house"],
		"barn": [4.0, "workshop", "dock"], "stable": [3.0, "house", "workshop", "stilt", "roundhouse"], "counter": [4.0, "shop"], "curtain": [4.0, "shop", "teahouse", "dock"]},
	"window": {"grid": [2.0], "steps": [2.0], "lozenge": [2.0], "ice_crack": [1.5], "round": [0.7], "shuttered": [2.0, "house", "workshop", "stilt", "dock"]},
	"wall": {"plaster": [3.0], "half_timber": [2.0], "brick_foot": [2.0], "boards": [4.0, "workshop", "stilt", "dock"]},
	"rail": {"cross": [2.0], "bars": [2.0], "fretwork": [2.0, "teahouse", "temple", "pagoda"]},
	"bracket": {"simple": [3.0], "stacked": [3.0, "temple", "pagoda", "gatehouse", "teahouse"]},
	"ridge_end": {"curl": [3.0], "dragon": [3.0, "temple", "pagoda", "gatehouse"], "plain": [2.0, "workshop", "stilt", "dock"]},
	"finial": {"gourd": [3.0], "spire": [3.0, "pagoda"]},
	"hanging": {"round_lantern": [4.0], "long_lantern": [2.0], "bell": [2.0, "temple", "pagoda"], "rope_tassel": [1.5], "lantern_stack": [2.0], "chime": [0.0]},
	"sign": {"board": [3.0], "flag": [2.0, "shop", "teahouse", "workshop"]},
	"awning": {"cloth": [3.0], "tiled": [2.0]},
	"chimney": {"brick": [3.0], "pipe": [2.0, "workshop"]},
	"plant": {"bamboo_pot": [2.0], "bonsai": [2.0], "shrub": [3.0]},
	"vine": {"climber": [2.0], "twining": [0.0]},
	"charm": {"couplets": [3.0], "chillies": [2.0, "house", "shop", "stilt", "workshop", "dock"], "firecrackers": [1.5]},
	"sill": {"flower_box": [3.0], "herb_pots": [2.0], "bamboo_pots": [1.0]},
	"shingle": {"hung": [3.0], "banner_down": [2.0]},
	"street": {"vending": [1.5, "shop", "teahouse", "dock", "workshop"], "mahjong": [2.0, "teahouse", "house", "shop"], "pull_cart": [2.0, "shop", "house", "workshop", "teahouse"],
		"umbrella_hats": [2.5, "shop", "teahouse", "house"], "trough": [2.0], "scratching_post": [2.0], "hay_rack": [2.0, "house", "workshop", "roundhouse"], "koi_jar": [2.0, "teahouse", "temple", "house", "gatehouse", "pagoda"], "bun_steamer": [2.0, "shop", "teahouse"],
		"incense": [4.0, "temple", "pagoda"], "drum": [2.0, "temple", "gatehouse"], "seaweed_rack": [4.0, "dock", "stilt"]},
	"guard": {"lions": [1.5, "temple", "gatehouse", "pagoda"], "goats": [3.0, "temple", "gatehouse", "pagoda"], "drum_stones": [1.0, "house", "teahouse"]},
	"bridge": {"covered": [2.0], "arched": [2.0], "rope": [1.0], "plank": [0.0]},
	"strung": {"lanterns": [4.0], "flags": [2.0], "prayer_flags": [2.0, "temple", "house", "teahouse", "stilt"], "cloths": [1.0, "workshop", "house", "shop"], "ropes": [2.0], "washing": [0.6, "house"], "bells": [0.0]},
	"room": {"low_table": [3.0], "nest": [2.0, "house", "stilt", "roundhouse", "pagoda"], "stove": [2.0], "casks": [1.5], "trunks": [1.5], "scroll": [0.0]},
	"drape": {"blanket": [2.0], "banner": [2.0], "rope_coil": [1.0]},
	"fence": {"bamboo": [3.0, "house", "teahouse", "shop"], "woven": [2.0, "house", "roundhouse", "workshop", "stilt"], "rails": [2.0, "workshop", "house", "roundhouse", "stilt"], "drystone": [2.0, "house", "roundhouse", "workshop"],
		"tiled_wall": [2.0, "teahouse", "temple", "house", "shop"]},
	"gate": {"hurdle": [2.0], "lych": [2.0], "moon_gate": [2.0, "teahouse", "temple", "house"], "roofed": [1.5, "teahouse", "temple", "house"]},
	"crop": {"cabbages": [3.0], "carrots": [2.0], "leeks": [2.0], "pumpkins": [2.0], "bean_poles": [2.0], "tea_bushes": [2.0, "teahouse", "house"], "honey_melons": [2.0], "clover": [1.5], "chilli_plants": [1.0]},
	"backyard": {"beehives": [3.0], "washing_line": [3.0], "scarecrow": [2.0], "hay_bales": [2.0], "hot_tub": [1.5], "well": [2.0], "scratching_post": [1.5], "trough": [1.5], "roost": [1.5], "mushroom_logs": [1.5]},
	"yard": {"barrels": [2.0], "crates": [2.0], "bottle_crates": [2.0, "shop", "teahouse", "dock"], "firewood": [2.0], "jars": [2.0]},
}


static func _base_dressed_stone(s, size: Vector3, r, _look) -> void:
	s.stand(size, Vector3.ZERO, "stone")
	s.stand(Vector3(size.x + 0.14, 0.14, size.z + 0.14), Vector3(0, size.y - 0.14, 0), "trim_stone")
	if s.low:
		return
	for side in [-1.0, 1.0]:                                     # corner stones, a little proud
		for end in [-1.0, 1.0]:
			s.stand(Vector3(0.34, size.y - 0.14, 0.34), Vector3(side * (size.x * 0.5 - 0.13), 0, end * (size.z * 0.5 - 0.13)), "trim_stone")


static func _base_moulded(s, size: Vector3, _r, _look) -> void:
	var y := 0.0                                                 # a sumeru base: wide foot, narrow waist, wide lip
	for layer in [[0.16, 0.18], [0.06, 0.13], [-0.16, 0.38], [0.06, 0.13], [0.2, 0.18]]:
		var h: float = size.y * layer[1]
		s.stand(Vector3(size.x + layer[0], h, size.z + layer[0]), Vector3(0, y, 0), "stone" if layer[0] < 0.0 else "trim_stone")
		y += h
	if s.low:
		return
	var n := maxi(3, int(size.x / 1.3))
	for face in [1.0, -1.0]:
		for i in n:
			s.box(Vector3(0.12, size.y * 0.38, 0.12), Vector3((float(i) / (n - 1) - 0.5) * (size.x - 0.2), size.y * 0.5, face * (size.z * 0.5 - 0.06)), "trim_stone")


static func _base_timber_deck(s, size: Vector3, r, look) -> void:
	s.stand(Vector3(size.x, 0.16, size.z), Vector3(0, size.y - 0.16, 0), "wood")
	var deep: float = look.get("legs", size.y)
	for x in range(maxi(2, int(size.x / 2.4)) + 1):
		for z in [-1.0, 1.0]:
			var px: float = (float(x) / maxi(2, int(size.x / 2.4)) - 0.5) * (size.x - 0.4)
			s.stand(Vector3(0.24, deep, 0.24), Vector3(px, size.y - 0.16 - deep, z * (size.z * 0.5 - 0.3)), "wood")
	if not s.low:
		for x in [-1.0, 1.0]:
			s.beam(Vector3(x * (size.x * 0.5 - 0.2), size.y - deep, -size.z * 0.5 + 0.3), Vector3(x * (size.x * 0.5 - 0.2), size.y - 0.2, size.z * 0.5 - 0.3), 0.12, 0.16, "wood")


static func _steps_stone(s, size: Vector3, _r, _look) -> void:
	var n := maxi(1, int(ceil(size.y / 0.17)))
	for i in n:                                                  # from the ground (furthest out) up to the floor
		var h := size.y * (i + 1) / (n + 1)
		s.stand(Vector3(size.x, h, size.z / n), Vector3(0, 0, size.z * (1.0 - (i + 0.5) / n)), "trim_stone")
	if s.low:
		return
	for side in [-1.0, 1.0]:                                     # cheeks, sloping down
		var x: float = side * (size.x * 0.5 + 0.13)
		s.beam(Vector3(x, size.y * 0.97, 0.0), Vector3(x, 0.12, size.z), 0.24, 0.22, "trim_stone")
		s.cushion(Vector2(0.26, 0.5), Vector3(x, 0.20, size.z - 0.2), s.snow * 0.24)
	if s.snow > 0.15:                                           # trodden clear up the middle, piled at the sides
		for i in n:
			var h = size.y * (i + 1) / (n + 1); var z = size.z * (1.0 - (i + 0.5) / n)
			for side in [-1.0, 1.0]:
				var w: float = size.x * (0.16 + 0.10 * absf(s.lumps.get_noise_2d(i * 3.0 + side, 9.0)) * 2.0)
				s.cushion(Vector2(w, size.z / n), Vector3(side * (size.x - w) * 0.5, h - 0.01, z), s.snow * 0.17)


static func _steps_timber(s, size: Vector3, _r, _look) -> void:
	var n := maxi(1, int(ceil(size.y / 0.19)))
	for i in n:
		s.box(Vector3(size.x, 0.06, size.z / n + 0.05), Vector3(0, size.y * (i + 1) / (n + 1) - 0.03, size.z * (1.0 - (i + 0.5) / n)), "wood")
	for side in [-1.0, 1.0]:
		s.beam(Vector3(side * size.x * 0.48, size.y - 0.1, 0), Vector3(side * size.x * 0.48, 0.0, size.z), 0.08, 0.24, "wood")


static func _post_round(s, size: Vector3, _r, look) -> void:
	var rad := size.x * 0.5; var foot := 0.0
	if not s.low and look.get("storey", 0) == 0:                               # a drum of stone to stand on: a square plinth, a belly, a lip
		var b := rad * 1.62; foot = 0.27
		s.stand(Vector3(rad * 3.5, 0.06, rad * 3.5), Vector3.ZERO, "trim_stone")
		s.turned(PackedVector2Array([Vector2(b * 0.92, 0.06), Vector2(b * 1.02, 0.12), Vector2(b * 0.98, 0.18), Vector2(b * 0.80, 0.215), Vector2(b * 0.84, 0.245), Vector2(b * 0.80, foot), Vector2(rad * 0.9, foot)]), Vector3.ZERO, "trim_stone", 16)
	s.post(Vector3(0, foot, 0), size.y - foot, rad, "post", 18)


static func _post_square(s, size: Vector3, _r, _look) -> void:
	s.stand(Vector3(size.x, size.y, size.x), Vector3.ZERO, "post")
	if not s.low:
		s.stand(Vector3(size.x * 1.6, 0.14, size.x * 1.6), Vector3.ZERO, "trim_stone")


# the frame round a panel: sill, head and two jambs, leaving [size] minus the frame
static func _frame(s, size: Vector3, sill: float, head: float, finish := "wood") -> void:
	var z := size.z
	s.stand(Vector3(size.x, size.y - head, z), Vector3(0, head, 0), "wall")
	if sill > 0.0:
		s.stand(Vector3(size.x, sill, z), Vector3.ZERO, "wall")
		s.box(Vector3(size.x, 0.1, z + 0.12), Vector3(0, sill, 0), finish)
	s.box(Vector3(size.x, 0.14, z + 0.08), Vector3(0, head, 0), finish)


static func _door_panelled(s, size: Vector3, r, look) -> void:
	var way := _way(size, look); var head := way.y; var wide := way.x
	_doorway(s, size, wide, head)
	_leaves(s, size, wide, head, look, func(w: float, h: float):
		s.box(Vector3(w, h, 0.07), Vector3(w * 0.5, h * 0.5, 0), "door")
		if s.low: return
		for y in [0.2, 0.47, 0.78]:
			s.box(Vector3(w * 0.72, h * (0.18 if y != 0.78 else 0.3), 0.1), Vector3(w * 0.5, h * y, 0), "wood")
		s.box(Vector3(0.05, 0.16, 0.16), Vector3(w - 0.1, h * 0.46, 0), "gold"))


static func _door_lattice(s, size: Vector3, r, look) -> void:
	var way := _way(size, look); var head := way.y; var wide := way.x
	_doorway(s, size, wide, head)
	_leaves(s, size, wide, head, look, func(w: float, h: float):
		s.box(Vector3(w, h * 0.34, 0.07), Vector3(w * 0.5, h * 0.17, 0), "door")
		s.box(Vector3(w, h * 0.66, 0.025), Vector3(w * 0.5, h * 0.67, 0), "paper")
		for x in [0.035, w - 0.035]:
			s.box(Vector3(0.07, h, 0.09), Vector3(x, h * 0.5, 0), "wood")
		if s.low: return
		for k in range(1, 4):
			s.box(Vector3(0.03, h * 0.66, 0.05), Vector3(w * k / 4.0, h * 0.67, 0), "wood")
		for k in 6:
			s.box(Vector3(w, 0.03, 0.05), Vector3(w * 0.5, h * (0.36 + 0.122 * k), 0), "wood"))


static func _door_studded(s, size: Vector3, r, look) -> void:
	var way := _way(size, look); var head := way.y; var wide := way.x
	_doorway(s, size, wide, head)
	_leaves(s, size, wide, head, look, func(w: float, h: float):
		s.box(Vector3(w, h, 0.09), Vector3(w * 0.5, h * 0.5, 0), "post")
		if s.low: return
		for x in 4:
			for y in 5:
				s.box(Vector3(0.08, 0.08, 0.17), Vector3(w * (x + 0.7) / 4.4, h * (y + 0.7) / 5.4, 0), "gold", Basis(Vector3.BACK, PI * 0.25)))


static func _door_moon(s, size: Vector3, _r, look) -> void:
	var rad := minf(size.x * 0.5 - 0.12, size.y * 0.47); var mid := Vector2(0, rad * 0.92)
	_round_hole(s, size, mid, rad, "wall")
	_ring(s, Vector3(mid.x, mid.y, 0), rad, size.z + 0.12, "trim_stone")
	s.solid(Vector3(size.x * 0.5 - rad * 0.8, size.y, size.z), Vector3(-(size.x * 0.25 + rad * 0.4), size.y * 0.5, 0))
	s.solid(Vector3(size.x * 0.5 - rad * 0.8, size.y, size.z), Vector3(size.x * 0.25 + rad * 0.4, size.y * 0.5, 0))
	if not look.get("walk_in", false):
		s.box(Vector3(rad * 1.9, rad * 1.9, 0.03), Vector3(mid.x, mid.y, -size.z * 0.4), "dark"); s.solid(Vector3(rad * 1.7, size.y, size.z), Vector3(0, size.y * 0.5, 0))
	s.socket("door", Vector3(0, 0, 0.4))


static func _door_barn(s, size: Vector3, _r, look) -> void:
	var way := _way(size, look); var head := way.y; var wide := size.x - 0.35
	_doorway(s, size, wide, head)
	_leaves(s, size, wide, head, look, func(w: float, h: float):
		for k in 4:
			s.box(Vector3(w / 4.0 - 0.012, h, 0.06), Vector3(w * (k + 0.5) / 4.0, h * 0.5, 0), "door")
		if s.low: return
		for y in [0.12, 0.88]:
			s.box(Vector3(w, 0.16, 0.12), Vector3(w * 0.5, h * y, 0), "wood")
		s.beam(Vector3(0.08, h * 0.14, 0.02), Vector3(w - 0.08, h * 0.86, 0.02), 0.09, 0.14, "wood"))


static func _door_counter(s, size: Vector3, r, look) -> void:
	# an open shopfront: a counter across most of it, a way in at one side, dark shelves behind
	var inside: bool = look.get("walk_in", false); var head = size.y - 0.45; var way := 0.0 if inside else minf(1.05, size.x * 0.36); var side := -1.0 if r.randf() < 0.5 else 1.0
	s.stand(Vector3(size.x, size.y - head, size.z), Vector3(0, head, 0), "wall")
	s.box(Vector3(size.x, 0.16, size.z + 0.1), Vector3(0, head, 0), "wood")
	var w := size.x - way - (0.2 if way > 0.0 else 0.04); var x := -side * (size.x - w) * 0.5
	s.stand(Vector3(w, 0.92, 0.5), Vector3(x, 0, 0.1), "door")
	s.stand(Vector3(w + 0.14, 0.09, 0.68), Vector3(x, 0.92, 0.12), "wood")
	s.solid(Vector3(w, 1.0, 0.6), Vector3(x, 0.5, 0.1))
	if not look.get("walk_in", false):
		s.box(Vector3(size.x, head, 0.04), Vector3(0, head * 0.5, -0.9), "dark")
	var was: Transform3D = s.at
	if not look.get("walk_in", false):                           # shelves along the back, and a lamp to see them by
		s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.87))
		GOODS.shelves(s, look.get("trade", "general"), Vector2(size.x, head), r)
		s.at = was
		s.box(Vector3(size.x * 0.8, 0.03, 0.05), Vector3(0, head - 0.12, -0.3), "paper")
	if not s.low:
		var gx := x - w * 0.5 + 0.16
		while gx < x + w * 0.5 - 0.1:
			if r.randf() < 0.75:
				GOODS.put(s, look.get("trade", "general"), Vector3(gx, 1.01, 0.12 + r.randf_range(-0.12, 0.12)), r)
			gx += r.randf_range(0.26, 0.36)
	s.socket("counter", Vector3(x, 0, 0.9))
	if not inside:
		s.socket("door", Vector3(side * (size.x - way) * 0.5, 0, 0.5))


## How big a door is: as wide as its bay allows, and tall enough for whoever has to get through it (order: "fits").
static func _way(size: Vector3, look: Dictionary) -> Vector2:
	return Vector2(minf(size.x - 0.36, 2.2), minf(look.get("fits", 2.25), size.y - 0.2))


## No door at all: a deep doorway with a split curtain across the top, high enough to miss your horns.
static func _door_curtain(s, size: Vector3, _r, look) -> void:
	var way := _way(size, look); var head := size.y - 0.2
	_doorway(s, size, way.x, head)
	if not look.get("walk_in", false):
		s.box(Vector3(way.x, head, 0.04), Vector3(0, head * 0.5, -0.5), "dark"); s.solid(Vector3(way.x, head, size.z), Vector3(0, head * 0.5, 0))
	var drop := maxf(0.34, head - way.y)
	for k in 4:
		s.hang(head - 0.06, 0.0, 0.9); s.box(Vector3(way.x / 4.0 - 0.035, drop, 0.02), Vector3((k - 1.5) * way.x / 4.0, head - 0.06 - drop * 0.5, 0.06 + 0.012 * (k % 2)), "cloth")
	s.unhang(); s.beam(Vector3(-way.x * 0.5, head - 0.05, 0.06), Vector3(way.x * 0.5, head - 0.05, 0.06), 0.035, 0.035, "wood")
	if s.low: return
	s.hang(head - 0.06, 0.0, 0.9)
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, head - 0.06 - drop * 0.52, 0.085))
	GOODS.picture(s, GOODS.TRADES[look.trade].sign if GOODS.TRADES.has(look.get("trade", "")) else "hoof", drop * 0.72)
	s.unhang(); s.at = was


static func _doorway(s, size: Vector3, wide: float, head: float) -> void:
	var side := (size.x - wide) * 0.5
	for k in [-1.0, 1.0]:
		s.stand(Vector3(side, head, size.z), Vector3(k * (size.x - side) * 0.5, 0, 0), "wall")
		s.solid(Vector3(side, size.y, size.z), Vector3(k * (size.x - side) * 0.5, size.y * 0.5, 0))
		s.stand(Vector3(0.12, head, size.z + 0.1), Vector3(k * wide * 0.5, 0, 0), "wood")
	s.stand(Vector3(size.x, size.y - head, size.z), Vector3(0, head, 0), "wall")
	s.box(Vector3(wide + 0.3, 0.18, size.z + 0.14), Vector3(0, head, 0), "wood")
	s.socket("door", Vector3(0, 0, 0.5))


# two leaves hung in a doorway: shut for good or (a building you can go into) on hinges: swing_door.gd
static func _leaves(s, size: Vector3, wide: float, head: float, look: Dictionary, leaf: Callable) -> void:
	var open: bool = look.get("walk_in", false)
	var was: Transform3D = s.at; var ajar: float = look.get("ajar", 0.0) if open else 0.0; var out: bool = s.open
	s.open = out and not open                                          # (no snow settles on a door that's in use)
	for k in [-1.0, 1.0]:
		var hinge := Transform3D(Basis(Vector3.UP, 0.0 if k < 0 else PI), Vector3(k * (wide * 0.5 - 0.06), 0.03, 0.0)); var rest: float = -k * ajar * (1.0 if k < 0 else 0.8)
		s.at = was * hinge * Transform3D(Basis(Vector3.UP, rest if s.low else 0.0), Vector3.ZERO); var drawn: Dictionary = s.begin()
		leaf.call(wide * 0.5 - 0.07, head - 0.13)
		if open and not s.low: s.door(drawn, wide * 0.5 - 0.07, head - 0.13, rest)
	s.at = was; s.open = out
	if open: s.take(AABB(Vector3(-wide * 0.5, 0, -wide * 0.5), Vector3(wide, head, wide)), "door")
	if not open:
		s.solid(Vector3(wide, head, size.z), Vector3(0, head * 0.5, 0))


# a window's opening: wall round it, paper (or dark) behind, a frame; the pattern goes on top
static func _opening(s, size: Vector3, r, look, pattern: Callable) -> void:
	var sill := 0.85 if look.get("storey", 0) == 0 else 0.7
	var head := minf(sill + 1.45, size.y - 0.3); var wide := size.x * (0.78 if size.x < 2.8 else 0.68); var side := (size.x - wide) * 0.5
	_frame(s, size, sill, head)
	for k in [-1.0, 1.0]:
		s.stand(Vector3(side, head - sill, size.z), Vector3(k * (size.x - side) * 0.5, sill, 0), "wall")
		s.stand(Vector3(0.1, head - sill, size.z + 0.08), Vector3(k * wide * 0.5, sill, 0), "wood")
	var glass: int = s.pane(Vector2(wide, head - sill), Vector3(0, (sill + head) * 0.5, -0.02), "paper" if r.randf() < look.get("lit", 0.7) else "paper_dark")
	_window_solid(s, size, look, Rect2(-wide * 0.5, sill - 0.10, wide, minf(head - sill + 0.26, size.y - sill)), s.loose.size() + 1 if glass > 0 else 0)
	if not s.low:
		var here: Transform3D = s.at; s.at = here * Transform3D(Basis.IDENTITY, Vector3(0, (sill + head) * 0.5, 0.03))
		s.loosen("bars", {"pane": glass}); pattern.call(wide, head - sill); s.fixed()
		s.at = here
	if look.get("sill") and not look.sill.is_empty() and s.spare.randf() < look.get("green", 0.5):      # something growing on it
		s.later.append([s.at * Transform3D(Basis.IDENTITY, Vector3(0, sill + 0.05, size.z * 0.5 + 0.13)), s.floor_y, s.storey, look.duplicate(), wide * 0.92])


## The boxes on the window sills, once all the doors are where they're going to be: not where one swings, or into the box round the corner.
static func sills(s) -> void:
	var was: Transform3D = s.at; var y: float = s.floor_y; var h: float = s.storey; var all: Array = s.later; s.later = []
	for q in all:
		var look: Dictionary = q[3]; s.at = q[0]; s.floor_y = q[1]; s.storey = q[2]; var from: Dictionary = s.begin(); var seen: int = s.watch.size() if s.watch != null else 0; draw(look.sill, s, Vector3(q[4], 0.2, 0.22), s.spare, look)
		if s.low: continue
		var box: AABB = s.reach(from)
		if s.meets(box, ["base", "way"] + (["wall"] if look.get("round", false) else []), 0.09) != "":
			s.undo(from)
			if s.watch != null: s.watch.resize(seen)
		else: s.taken.append([box, "sill"])
	s.at = was; s.floor_y = y; s.storey = h


## The wall round a window you can't walk through, and the window, which you can jump through once it's out ([bars]: what
## has to go first). Not if there's no room behind it.
static func _window_solid(s, size: Vector3, look: Dictionary, hole: Rect2, bars: int) -> void:
	s.block(size, Vector3(0, size.y * 0.5, 0))                                # (the panes are paper: till one's broken you can't see through)
	if bars == 0 or not look.get("walk_in", false):
		s.solid(size, Vector3(0, size.y * 0.5, 0))
		return
	var side := (size.x - hole.size.x) * 0.5; s.casts.append([s._now * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), size]); s.casting = false
	s.solid(Vector3(size.x, hole.position.y, size.z), Vector3(0, hole.position.y * 0.5, 0)); s.solid(Vector3(size.x, size.y - hole.end.y, size.z), Vector3(0, (size.y + hole.end.y) * 0.5, 0))
	for k in [-1.0, 1.0]: s.solid(Vector3(side, hole.size.y, size.z), Vector3(k * (size.x - side) * 0.5, hole.get_center().y, 0))
	s.solid(Vector3(hole.size.x, hole.size.y, size.z), Vector3(0, hole.get_center().y, 0), bars); s.casting = true


static func _bar(s, a: Vector2, b: Vector2, thick := 0.035) -> void:
	var d := b - a
	s.box(Vector3(d.length() + thick, thick, 0.05), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0), "wood", Basis(Vector3.BACK, d.angle()), 14)      # (its ends are in the frame, its back's on the paper)


static func _window_grid(s, size: Vector3, r, look) -> void:
	_opening(s, size, r, look, func(w: float, h: float):
		for k in range(1, 6): _bar(s, Vector2(w * (k / 6.0 - 0.5), -h * 0.5), Vector2(w * (k / 6.0 - 0.5), h * 0.5))
		for k in range(1, 5): _bar(s, Vector2(-w * 0.5, h * (k / 5.0 - 0.5)), Vector2(w * 0.5, h * (k / 5.0 - 0.5))))


## "Step by step": boxes in boxes, joined by short bars.
static func _window_steps(s, size: Vector3, r, look) -> void:
	_opening(s, size, r, look, func(w: float, h: float):
		_bar(s, Vector2(0, -h * 0.5), Vector2(0, h * 0.5), 0.06)
		for half in [-0.25, 0.25]:
			var c := Vector2(w * half, 0)
			for k in [0.42, 0.27, 0.12]:
				var e := Vector2(w * 0.5 * k, h * k)
				for q in [[-e.x, -e.y, e.x, -e.y], [e.x, -e.y, e.x, e.y], [e.x, e.y, -e.x, e.y], [-e.x, e.y, -e.x, -e.y]]:
					_bar(s, c + Vector2(q[0], q[1]), c + Vector2(q[2], q[3]), 0.03)
			for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				_bar(s, c + Vector2(q.x * w * 0.06, q.y * h * 0.12), c + Vector2(q.x * w * 0.25, q.y * h * 0.5), 0.03))


static func _window_lozenge(s, size: Vector3, r, look) -> void:
	_opening(s, size, r, look, func(w: float, h: float):
		var step := w / 5.0
		for lean in [1.0, -1.0]:
			var x := -w * 0.5 - h
			while x < w * 0.5 + h:                                  # diagonals, cut off at the frame
				var a := Vector2(x, -h * 0.5); var b := Vector2(x + h, h * 0.5)
				if a.x < -w * 0.5: a = Vector2(-w * 0.5, a.y + (-w * 0.5 - a.x))
				if b.x > w * 0.5: b = Vector2(w * 0.5, b.y - (b.x - w * 0.5))
				if b.x - a.x > 0.08:
					_bar(s, a * Vector2(lean, 1), b * Vector2(lean, 1), 0.03)
				x += step)


## Cracked ice: split the pane, then split the pieces.
static func _window_ice_crack(s, size: Vector3, r, look) -> void:
	_opening(s, size, r, look, func(w: float, h: float):
		var pieces := [PackedVector2Array([Vector2(-w, -h) * 0.5, Vector2(w, -h) * 0.5, Vector2(w, h) * 0.5, Vector2(-w, h) * 0.5])]
		for round_ in 11:
			var big := 0
			for i in pieces.size():
				if _area(pieces[i]) > _area(pieces[big]): big = i
			var p: PackedVector2Array = pieces[big]
			var i := 0; var far := 0.0
			for k in p.size():
				var d := p[k].distance_to(p[(k + 1) % p.size()])
				if d > far: far = d; i = k
			var j: int = (i + 1 + r.randi() % maxi(1, p.size() - 1)) % p.size()
			if j == i: j = (i + 2) % p.size()
			var a = p[i].lerp(p[(i + 1) % p.size()], r.randf_range(0.35, 0.65)); var b = p[j].lerp(p[(j + 1) % p.size()], r.randf_range(0.3, 0.7))
			_bar(s, a, b, 0.03)
			var one := PackedVector2Array([a]); var k := (i + 1) % p.size()
			while k != (j + 1) % p.size(): one.append(p[k]); k = (k + 1) % p.size()
			one.append(b)
			var two := PackedVector2Array([b]); k = (j + 1) % p.size()
			while k != (i + 1) % p.size(): two.append(p[k]); k = (k + 1) % p.size()
			two.append(a)
			pieces[big] = one; pieces.append(two))


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return absf(a) * 0.5


static func _window_round(s, size: Vector3, r, look) -> void:
	var rad := minf(size.x * 0.34, size.y * 0.27); var mid := Vector2(0, size.y * 0.56)
	_round_hole(s, size, mid, rad, "wall")
	_ring(s, Vector3(mid.x, mid.y, 0), rad, size.z + 0.1, "wood")
	var glass: int = s.pane(Vector2(rad, rad) * 1.96, Vector3(mid.x, mid.y, -size.z * 0.3), "paper" if r.randf() < look.get("lit", 0.7) else "paper_dark", true)
	_window_solid(s, size, look, Rect2(mid - Vector2(rad, rad) * 0.92, Vector2(rad, rad) * 1.9), s.loose.size() + 1 if glass > 0 else 0)
	if s.low:
		return
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis.IDENTITY, Vector3(mid.x, mid.y, 0)); s.loosen("bars", {"pane": glass})
	for k in range(-2, 3):
		var x: float = rad * k / 3.0; var e := sqrt(rad * rad - x * x)
		_bar(s, Vector2(x, -e), Vector2(x, e)); _bar(s, Vector2(-e, x), Vector2(e, x))
	s.fixed()
	s.at = was


static func _window_shuttered(s, size: Vector3, r, look) -> void:
	_opening(s, size, r, look, func(w: float, h: float):
		_bar(s, Vector2(0, -h * 0.5), Vector2(0, h * 0.5), 0.05)
		_bar(s, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), 0.05)
		for k in [-1.0, 1.0]:                                     # board shutters, folded back
			for b in 3:
				s.box(Vector3(w * 0.13, h, 0.05), Vector3(k * (w * 0.5 + 0.1 + w * 0.14 * (b + 0.5)), 0, 0.12), "door")
			for y in [-0.36, 0.36]:
				s.box(Vector3(w * 0.42, 0.08, 0.09), Vector3(k * (w * 0.5 + 0.1 + w * 0.21), h * y, 0.12), "wood"))


static func _round_hole(s, size: Vector3, mid: Vector2, rad: float, finish: String) -> void:
	var n := 12 if s.low else 28
	for face in [1.0, -1.0]:
		var z: float = face * size.z * 0.5
		for k in n:
			var a := TAU * k / n; var b := TAU * (k + 1) / n
			var pa := mid + Vector2(cos(a), sin(a)) * rad; var pb := mid + Vector2(cos(b), sin(b)) * rad
			var qa := _edge(mid, a, size); var qb := _edge(mid, b, size)
			for corner in [Vector2(size.x * 0.5, size.y), Vector2(-size.x * 0.5, size.y), Vector2(-size.x * 0.5, 0), Vector2(size.x * 0.5, 0)]:
				if qa.x != qb.x and qa.y != qb.y and (absf(corner.x - qa.x) < 0.001 or absf(corner.y - qa.y) < 0.001) and (absf(corner.x - qb.x) < 0.001 or absf(corner.y - qb.y) < 0.001):
					if face > 0: s.tri(Vector3(qa.x, qa.y, z), Vector3(corner.x, corner.y, z), Vector3(qb.x, qb.y, z), finish)
					else: s.tri(Vector3(qb.x, qb.y, z), Vector3(corner.x, corner.y, z), Vector3(qa.x, qa.y, z), finish)
			if face > 0: s.quad(Vector3(pa.x, pa.y, z), Vector3(qa.x, qa.y, z), Vector3(qb.x, qb.y, z), Vector3(pb.x, pb.y, z), finish)
			else: s.quad(Vector3(pb.x, pb.y, z), Vector3(qb.x, qb.y, z), Vector3(qa.x, qa.y, z), Vector3(pa.x, pa.y, z), finish)


static func _edge(mid: Vector2, a: float, size: Vector3) -> Vector2:
	var d := Vector2(cos(a), sin(a)); var t := INF
	if absf(d.x) > 1e-5: t = minf(t, ((size.x * 0.5 if d.x > 0 else -size.x * 0.5) - mid.x) / d.x)
	if absf(d.y) > 1e-5: t = minf(t, ((size.y if d.y > 0 else 0.0) - mid.y) / d.y)
	return mid + d * t


static func _ring(s, mid: Vector3, rad: float, deep: float, finish: String) -> void:
	var n := 12 if s.low else 24
	for k in n:
		var a := TAU * (k + 0.5) / n
		s.box(Vector3(TAU * (rad + 0.1) / n + 0.02, 0.14, deep), mid + Vector3(cos(a), sin(a), 0) * (rad + 0.05), finish, Basis(Vector3.BACK, a + PI * 0.5))


static func _wall_plaster(s, size: Vector3, _r, _look) -> void:
	s.stand(size, Vector3.ZERO, "wall")
	s.solid(size, Vector3(0, size.y * 0.5, 0)); s.block(size, Vector3(0, size.y * 0.5, 0))


static func _wall_half_timber(s, size: Vector3, r, look) -> void:
	_wall_plaster(s, size, r, look)
	if s.low:
		return
	for y in [size.y * 0.34, size.y * 0.7]:
		s.box(Vector3(size.x, 0.12, size.z + 0.07), Vector3(0, y, 0), "wood")
	s.stand(Vector3(0.12, size.y, size.z + 0.07), Vector3.ZERO, "wood")


static func _wall_brick_foot(s, size: Vector3, _r, _look) -> void:
	s.stand(size, Vector3.ZERO, "wall")
	s.stand(Vector3(size.x, size.y * 0.33, size.z + 0.1), Vector3.ZERO, "brick")
	s.box(Vector3(size.x, 0.08, size.z + 0.16), Vector3(0, size.y * 0.33, 0), "trim_stone")
	s.solid(size, Vector3(0, size.y * 0.5, 0)); s.block(size, Vector3(0, size.y * 0.5, 0))


static func _wall_boards(s, size: Vector3, r, _look) -> void:
	s.solid(size, Vector3(0, size.y * 0.5, 0)); s.block(size, Vector3(0, size.y * 0.5, 0))
	if s.low:
		s.stand(size, Vector3.ZERO, "door")
		return
	var n := maxi(3, int(size.x / 0.32)); var w := size.x / n
	for k in n:
		var z = r.randf_range(-0.012, 0.012)
		s.stand(Vector3(w - 0.012, size.y, size.z * 0.7), Vector3((k + 0.5) * w - size.x * 0.5, 0, z), "door")
	s.stand(Vector3(size.x, size.y, size.z * 0.4), Vector3.ZERO, "wood")


static func _rail_ends(s, size: Vector3) -> void:
	s.cushion(Vector2(size.x * 0.96, 0.15), Vector3(0, size.y + 0.04, 0), s.snow * 0.13)
	s.box(Vector3(size.x, 0.09, 0.12), Vector3(0, size.y, 0), "wood")
	s.box(Vector3(size.x, 0.07, 0.08), Vector3(0, 0.12, 0), "wood")
	s.solid(Vector3(size.x, size.y, 0.12), Vector3(0, size.y * 0.5, 0))


static func _rail_cross(s, size: Vector3, _r, _look) -> void:
	_rail_ends(s, size)
	if s.low:
		return
	var n := maxi(1, int(round(size.x / 1.1))); var w := size.x / n
	for k in n:
		var x := (k + 0.5) * w - size.x * 0.5
		s.beam(Vector3(x - w * 0.5, 0.14, 0), Vector3(x + w * 0.5, size.y, 0), 0.045, 0.05, "wood", 3)
		s.beam(Vector3(x + w * 0.5, 0.14, 0), Vector3(x - w * 0.5, size.y, 0), 0.045, 0.05, "wood", 3)
		s.stand(Vector3(0.09, size.y + 0.12, 0.09), Vector3(x - w * 0.5, 0, 0), "post")
	s.stand(Vector3(0.09, size.y + 0.12, 0.09), Vector3(size.x * 0.5, 0, 0), "post")


static func _rail_bars(s, size: Vector3, _r, _look) -> void:
	_rail_ends(s, size)
	if s.low:
		return
	var n := maxi(2, int(size.x / 0.24))
	for k in n:
		s.stand(Vector3(0.05, size.y, 0.05), Vector3((k + 0.5) * size.x / n - size.x * 0.5, 0, 0), "wood", 48)


static func _rail_fretwork(s, size: Vector3, _r, _look) -> void:
	_rail_ends(s, size)
	if s.low:
		return
	var n := maxi(1, int(round(size.x / 0.95))); var w := size.x / n
	var was: Transform3D = s.at
	for k in n:
		s.at = was * Transform3D(Basis.IDENTITY, Vector3((k + 0.5) * w - size.x * 0.5, 0.13 + (size.y - 0.13) * 0.5, 0))
		var a := w * 0.5; var b := (size.y - 0.13) * 0.5
		for q in [[-a, 0, -a * 0.45, 0], [a * 0.45, 0, a, 0], [0, b * 0.45, 0, b], [0, -b, 0, -b * 0.45], [-a * 0.45, -b * 0.45, a * 0.45, -b * 0.45], [-a * 0.45, b * 0.45, a * 0.45, b * 0.45], [-a * 0.45, -b * 0.45, -a * 0.45, b * 0.45], [a * 0.45, -b * 0.45, a * 0.45, b * 0.45]]:
			_bar(s, Vector2(q[0], q[1]), Vector2(q[2], q[3]))
		s.at = was
		s.stand(Vector3(0.1, size.y + 0.14, 0.1), Vector3(k * w - size.x * 0.5, 0, 0), "post")
	s.stand(Vector3(0.1, size.y + 0.14, 0.1), Vector3(size.x * 0.5, 0, 0), "post")


static func _bracket_simple(s, size: Vector3, _r, _look) -> void:
	if s.low:
		return
	s.beam(Vector3(0, size.y * 0.15, 0), Vector3(0, size.y * 0.8, size.z), 0.12, 0.14, "trim")
	s.box(Vector3(0.6, 0.12, 0.16), Vector3(0, size.y * 0.9, 0.04), "trim")


## Dougong: blocks and arms, each row reaching further out than the last.
static func _bracket_stacked(s, size: Vector3, _r, look) -> void:
	if s.low:
		return
	var rows := 3; var h := size.y / rows
	s.box(Vector3(0.24, h * 0.5, 0.24), Vector3(0, h * 0.25, 0), "gold" if look.get("rich", false) else "trim", Basis.IDENTITY, 18)
	for k in rows:
		var y := h * (k + 0.62); var out := size.z * (k + 1) / rows
		s.box(Vector3(0.11, h * 0.42, out + 0.16), Vector3(0, y, out * 0.5 - 0.04), "trim2" if k % 2 else "trim", Basis.IDENTITY, 18)
		var arm := 0.34 + 0.2 * k
		s.box(Vector3(arm, h * 0.38, 0.11), Vector3(0, y, out * 0.86), "trim" if k % 2 else "trim2", Basis.IDENTITY, 16)
		for e in [-1.0, 1.0]:
			s.box(Vector3(0.12, h * 0.32, 0.15), Vector3(e * arm * 0.44, y + h * 0.36, out * 0.86), "trim2", Basis.IDENTITY, 48 if k < rows - 1 else 32)


## At each end of the ridge, facing out along +X.
static func _ridge_end_curl(s, size: Vector3, _r, _look) -> void:
	var p := PackedVector3Array(); var w := []
	for k in 6:
		var t := k / 5.0
		p.append(Vector3(size.x * (0.1 + 0.62 * t), size.y * (0.1 + 0.95 * pow(t, 1.9)), 0)); w.append(lerpf(0.15, 0.035, t))
	s.tube(p, w, "ridge", 7)


static func _ridge_end_dragon(s, size: Vector3, _r, look) -> void:
	# a chiwen: jaws round the ridge, a body rising, the tail curling back over
	var f := "gold" if look.get("rich", false) else "ridge"
	s.box(Vector3(size.x * 0.7, size.y * 0.42, 0.3), Vector3(size.x * 0.1, size.y * 0.24, 0), f)
	var p := PackedVector3Array(); var w := []
	for k in 11:
		var t := k / 10.0; var a := -0.4 + t * 4.4
		p.append(Vector3(size.x * (0.22 + 0.36 * sin(a) * (1.0 - t * 0.45)), size.y * (0.42 + 0.66 * t - 0.14 * t * t) + 0.12 * sin(t * PI), 0)); w.append(lerpf(0.19, 0.03, t))
	s.tube(p, w, f, 7)
	if not s.low:
		for k in 3:
			s.box(Vector3(0.1, 0.24, 0.05), Vector3(size.x * (-0.16 + 0.17 * k), size.y * 0.52, 0), f, Basis(Vector3.BACK, -0.4))


static func _ridge_end_plain(s, size: Vector3, _r, _look) -> void:
	s.box(Vector3(0.26, 0.36, 0.38), Vector3(0.05, 0.14, 0), "cap")


static func _finial_gourd(s, size: Vector3, _r, _look) -> void:
	var h := size.y
	s.turned(PackedVector2Array([Vector2(0.36, 0), Vector2(0.4, h * 0.1), Vector2(0.16, h * 0.18), Vector2(0.3, h * 0.34), Vector2(0.27, h * 0.48), Vector2(0.1, h * 0.58),
		Vector2(0.18, h * 0.69), Vector2(0.15, h * 0.79), Vector2(0.04, h * 0.88), Vector2(0.0, h)]), Vector3.ZERO, "gold", 14)


static func _finial_spire(s, size: Vector3, _r, _look) -> void:
	var h := size.y * 1.9
	s.turned(PackedVector2Array([Vector2(0.45, 0), Vector2(0.5, h * 0.06), Vector2(0.14, h * 0.12), Vector2(0.09, h * 0.8), Vector2(0.17, h * 0.85), Vector2(0.12, h * 0.91), Vector2(0, h)]), Vector3.ZERO, "gold", 12)
	for k in (3 if s.low else 7):
		var w := lerpf(0.42, 0.18, k / 6.0)
		s.turned(PackedVector2Array([Vector2(0.09, 0), Vector2(w, 0.05), Vector2(w, 0.1), Vector2(0.09, 0.15)]), Vector3(0, h * (0.17 + 0.085 * k), 0), "gold", 12)


## Hung from the origin, downwards: a loop, a cap, paper stretched over split bamboo, a cap, a knot and a tassel.
static func _hanging_round_lantern(s, _size: Vector3, _r, look) -> void:
	_lantern(s, look, 0.24, PackedVector2Array([Vector2(0.115, 0), Vector2(0.175, 0.025), Vector2(0.232, 0.075), Vector2(0.262, 0.135), Vector2(0.272, 0.195), Vector2(0.262, 0.255), Vector2(0.232, 0.315), Vector2(0.175, 0.365), Vector2(0.115, 0.39)]), 20)


static func _hanging_long_lantern(s, _size: Vector3, _r, look) -> void:
	_lantern(s, look, 0.18, PackedVector2Array([Vector2(0.115, 0), Vector2(0.158, 0.018), Vector2(0.176, 0.06), Vector2(0.178, 0.32), Vector2(0.176, 0.58), Vector2(0.158, 0.622), Vector2(0.115, 0.64)]), 18)


static func _lantern(s, look: Dictionary, drop: float, side: PackedVector2Array, sides: int) -> void:
	var tall := side[-1].y; var foot := -drop - tall
	if s.low:
		s.turned(PackedVector2Array([side[0], side[side.size() / 2], side[-1]]), Vector3(0, foot, 0), look.get("lantern", "lantern"), 6)
		return
	s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), 0.007, "dark", 4)
	s.turned(side, Vector3(0, foot, 0), look.get("lantern", "lantern"), sides)
	for y in [-drop - 0.012, foot - 0.040]:                                   # the caps: a rim, a step, a knob
		s.turned(PackedVector2Array([Vector2(0.098, 0.0), Vector2(0.126, 0.004), Vector2(0.130, 0.018), Vector2(0.124, 0.040), Vector2(0.096, 0.052)]), Vector3(0, y, 0), "gold", 14)
	s.turned(PackedVector2Array([Vector2(0.10, 0.0), Vector2(0.035, 0.022), Vector2(0.016, 0.05)]), Vector3(0, -drop + 0.038, 0), "gold", 10)
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.012), Vector2(0.027, 0.028), Vector2(0.018, 0.046), Vector2(0, 0.055)]), Vector3(0, foot - 0.098, 0), "gold", 8)
	for k in 9:                                                               # the tassel: strands, not a stick
		var a := TAU * k / 9.0; var top := Vector3(0, foot - 0.09, 0)
		s.leaf(top, top + Vector3(sin(a) * 0.036, -0.24 - 0.02 * (k % 3), cos(a) * 0.036), 0.024, "red_paint")


static func _hanging_bell(s, _size: Vector3, _r, _look) -> void:
	s.box(Vector3(0.015, 0.12, 0.015), Vector3(0, -0.06, 0), "dark")
	s.turned(PackedVector2Array([Vector2(0.075, 0.015), Vector2(0.092, 0), Vector2(0.082, 0.03), Vector2(0.066, 0.07), Vector2(0.058, 0.13), Vector2(0.036, 0.165), Vector2(0, 0.175)]), Vector3(0, -0.29, 0), "gold", 9 if s.low else 14)
	if s.low: return
	s.tube(PackedVector3Array([Vector3(0, -0.20, 0), Vector3(0, -0.33, 0)]), 0.006, "dark", 4)                 # the clapper, and a leaf of brass on it to catch the wind
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.012), Vector2(0.018, 0.028), Vector2(0, 0.04)]), Vector3(0, -0.325, 0), "gold", 7)
	s.box(Vector3(0.085, 0.10, 0.006), Vector3(0, -0.40, 0), "gold", Basis(Vector3.BACK, PI * 0.25))


## Wind chimes: brass tubes round a wooden ring, a clapper in the middle, and a sail under it.
static func _hanging_chime(s, _size: Vector3, _r, look) -> void:
	var top := -0.20
	s.turned(PackedVector2Array([Vector2(0.03, 0), Vector2(0.125, 0.004), Vector2(0.125, 0.026), Vector2(0.03, 0.032)]), Vector3(0, top, 0), "wood", 8 if s.low else 16)
	for k in 3:
		var a := TAU * k / 3.0; s.tube(PackedVector3Array([Vector3.ZERO, Vector3(sin(a) * 0.10, top + 0.02, cos(a) * 0.10)]), 0.005, "rope", 3)
	for k in (3 if s.low else 7):
		var a := TAU * k / (3.0 if s.low else 7.0); var at := Vector3(sin(a) * 0.095, top - 0.06, cos(a) * 0.095); var long := 0.26 + 0.045 * k
		s.tube(PackedVector3Array([at + Vector3(0, 0.06, 0), at]), 0.004, "rope", 3); s.tube(PackedVector3Array([at, at - Vector3(0, long, 0)]), 0.017, "gold", 4 if s.low else 8)
	if s.low: return
	s.tube(PackedVector3Array([Vector3(0, top, 0), Vector3(0, top - 0.66, 0)]), 0.004, "rope", 3)
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.052, 0.006), Vector2(0.052, 0.026), Vector2(0, 0.032)]), Vector3(0, top - 0.24, 0), "wood", 12)
	s.box(Vector3(0.12, 0.17, 0.010), Vector3(0, top - 0.74, 0), look.get("bloom", "red_paint") if look.get("bloom", "") != "flower" else "red_paint", Basis(Vector3.BACK, PI * 0.25))


## Over the door: the box is the board's size.
static func _sign_board(s, size: Vector3, _r, look) -> void:
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3.ZERO)
	s.stand(Vector3(size.x, size.y, 0.07), Vector3.ZERO, "sign")
	if not s.low:
		for k in [-1.0, 1.0]:
			s.stand(Vector3(0.07, size.y + 0.1, 0.12), Vector3(k * size.x * 0.5, -0.05, 0), "gold")
			s.box(Vector3(size.x + 0.07, 0.07, 0.12), Vector3(0, size.y * (0.5 + 0.5 * k), 0), "gold")
	s.socket("sign", Vector3(0, size.y * 0.5, 0.06))
	if look.get("trade", "") == "honey": s.socket("drip_from", Vector3(-size.x * 0.47, 0.02, 0.055)); s.socket("drip_to", Vector3(size.x * 0.47, 0.02, 0.055))      # (it runs over the bottom of the board)
	s.at = was


static func _sign_flag(s, size: Vector3, _r, _look) -> void:
	s.beam(Vector3(-size.x * 0.5, size.y, -0.1), Vector3(-size.x * 0.5, size.y + 0.15, 1.0), 0.06, 0.06, "wood")
	s.hang(size.y + 0.08, 0.0, 0.4); s.box(Vector3(0.03, 1.25, 0.62), Vector3(-size.x * 0.5, size.y - 0.55, 0.62), "cloth"); s.unhang()
	s.box(Vector3(0.05, 0.06, 0.7), Vector3(-size.x * 0.5, size.y + 0.08, 0.62), "wood")
	s.socket("sign", Vector3(-size.x * 0.5, size.y - 0.55, 0.62))


static func _awning_cloth(s, size: Vector3, _r, _look) -> void:
	var rows := []
	for j in 5:
		var t := j / 4.0; var line := PackedVector3Array()
		for i in 9:
			var u := i / 8.0
			line.append(Vector3((u - 0.5) * size.x, size.y * t - 0.1 * sin(t * PI) - 0.05 * sin(u * PI) * (1.0 - t), size.z * (1.0 - t)))
		rows.append(line)
	s.sheet(rows, "cloth"); s.sheet(rows, "cloth", true)
	if s.snow > 0.1:
		for i in 3:
			s.cushion(Vector2(size.x * 0.32, size.z * 0.55), Vector3((i - 1) * size.x * 0.31, size.y * 0.36, size.z * 0.55), s.snow * 0.16, Basis(Vector3.RIGHT, 0.42))
	for k in [-1.0, 1.0]:
		s.beam(Vector3(k * size.x * 0.49, -1.0, 0.0), Vector3(k * size.x * 0.49, 0.0, size.z), 0.06, 0.06, "wood")
	s.box(Vector3(size.x, 0.05, 0.05), Vector3(0, 0, size.z), "wood")


static func _awning_tiled(s, size: Vector3, _r, _look) -> void:
	var rows := []
	for j in 4:
		var t := j / 3.0; var line := PackedVector3Array()
		for i in 7:
			line.append(Vector3((i / 6.0 - 0.5) * size.x, size.y * pow(t, 1.3), size.z * (1.0 - t)))
		rows.append(line)
	s.sheet(rows, "roof"); s.sheet(rows, "wood", true)
	s.box(Vector3(size.x, 0.1, 0.08), Vector3(0, 0, size.z), "cap")
	for k in [-1.0, 1.0]:
		s.beam(Vector3(k * size.x * 0.44, -0.9, 0.0), Vector3(k * size.x * 0.44, 0.0, size.z * 0.86), 0.1, 0.1, "wood")


static func _chimney_brick(s, size: Vector3, _r, _look) -> void:
	s.stand(size, Vector3.ZERO, "brick")
	s.stand(Vector3(size.x + 0.14, 0.12, size.z + 0.14), Vector3(0, size.y - 0.2, 0), "trim_stone")
	s.socket("chimney", Vector3(0, size.y + 0.1, 0))


static func _chimney_pipe(s, size: Vector3, _r, _look) -> void:
	s.post(Vector3.ZERO, size.y, size.x * 0.28, "dark", 10)
	s.turned(PackedVector2Array([Vector2(size.x * 0.5, 0), Vector2(0, 0.24)]), Vector3(0, size.y + 0.1, 0), "dark", 10)
	s.socket("chimney", Vector3(0, size.y + 0.1, 0))


static func _yard_barrels(s, _size: Vector3, r, _look) -> void:
	for k in 3:
		var foot = Vector3(k * 0.62 - 0.6, 0, r.randf_range(-0.15, 0.15)); s.loosen("wood")
		s.turned(PackedVector2Array([Vector2(0.23, 0), Vector2(0.29, 0.2), Vector2(0.3, 0.38), Vector2(0.24, 0.72), Vector2(0, 0.72)]), foot, "door", 12)
		if not s.low:
			for y in [0.14, 0.54]:
				s.turned(PackedVector2Array([Vector2(0.285, 0), Vector2(0.3, 0.05)]), foot + Vector3(0, y, 0), "dark", 12)
		s.cap(0.235, foot + Vector3(0, 0.70, 0), s.snow * 0.17); s.fixed()
	s.solid(Vector3(1.9, 0.75, 0.7), Vector3(0, 0.37, 0))


static func _yard_crates(s, _size: Vector3, r, _look) -> void:
	for q in [[-0.4, 0.0, 0.6], [0.3, 0.0, 0.5], [-0.3, 0.6, 0.42]]:
		var b: float = q[2]; var turn = Basis(Vector3.UP, r.randf_range(-0.3, 0.3)); s.loosen("wood")
		s.box(Vector3.ONE * b, Vector3(q[0], q[1] + b * 0.5, 0), "door", turn)
		if not s.low:
			for y in [0.1, 0.9]:
				s.box(Vector3(b + 0.05, b * 0.12, b + 0.05), Vector3(q[0], q[1] + b * y, 0), "wood", turn)
		s.cushion(Vector2(b, b) * 0.96, Vector3(q[0], q[1] + b * 0.96, 0), s.snow * 0.15, turn); s.fixed()
	s.solid(Vector3(1.4, 1.0, 0.65), Vector3(-0.05, 0.5, 0))


static func _yard_bottle_crates(s, _size: Vector3, r, look) -> void:
	for q in [[-0.42, 0.0], [0.24, 0.0], [-0.12, 0.33]]:
		var was: Transform3D = s.at
		s.at = was * Transform3D(Basis(Vector3.UP, r.randf_range(-0.15, 0.15)), Vector3(q[0], q[1], 0))
		s.stand(Vector3(0.58, 0.04, 0.42), Vector3.ZERO, "door")
		for k in [-1.0, 1.0]:
			s.stand(Vector3(0.58, 0.24, 0.025), Vector3(0, 0, k * 0.2), "door"); s.stand(Vector3(0.025, 0.24, 0.42), Vector3(k * 0.28, 0, 0), "door")
		if not s.low:
			for x in 4:
				for z in 3:
					if r.randf() < 0.85:
						GOODS.put(s, look.get("trade", "booze") if look.get("trade", "") in ["booze", "honey"] else "booze", Vector3((x - 1.5) * 0.135, 0.04, (z - 1) * 0.125), r)
		s.at = was
	s.solid(Vector3(1.3, 0.6, 0.5), Vector3(-0.05, 0.3, 0))


static func _yard_firewood(s, _size: Vector3, r, _look) -> void:
	for y in 4:
		for x in 7 - y:
			var rad = r.randf_range(0.075, 0.1); var was: Transform3D = s.at
			s.at = was * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3((x - (6 - y) * 0.5) * 0.19, 0.09 + y * 0.16, 0.35))
			s.turned(PackedVector2Array([Vector2(0, 0), Vector2(rad, 0), Vector2(rad, 0.7), Vector2(0, 0.7)]), Vector3.ZERO, "wood", 7)
			s.at = was
	if s.snow > 0.1:                                                # (on the top row, and what's caught on the steps down either side of it)
		s.cushion(Vector2(0.80, 0.76), Vector3(0, 0.64, 0), s.snow * 0.24)
		for q in [-1.0, 1.0]: for y in [2, 1, 0]: s.cushion(Vector2(0.13, r.randf_range(0.42, 0.66)), Vector3(q * (6 - y) * 0.095, 0.145 + y * 0.16, r.randf_range(-0.04, 0.04)), s.snow * 0.07)
	s.solid(Vector3(1.4, 0.7, 0.75), Vector3(0, 0.35, 0))


static func _yard_jars(s, _size: Vector3, r, _look) -> void:
	for k in 4:
		var j = r.randf_range(0.75, 1.25); s.loosen("clay")
		s.turned(PackedVector2Array([Vector2(0.14, 0) * j, Vector2(0.27, 0.2) * j, Vector2(0.26, 0.42) * j, Vector2(0.13, 0.56) * j, Vector2(0.16, 0.62) * j, Vector2(0, 0.62) * j]),
			Vector3(k * 0.5 - 0.75, 0, r.randf_range(-0.2, 0.2)), "jar", 12); s.fixed()
	s.solid(Vector3(2.0, 0.6, 0.6), Vector3(0, 0.3, 0))


# a pot, and what's growing in it
static func _pot(s, wide: float, tall: float) -> void:
	s.turned(PackedVector2Array([Vector2(wide * 0.32, 0), Vector2(wide * 0.46, tall * 0.55), Vector2(wide * 0.5, tall * 0.9), Vector2(wide * 0.54, tall * 0.92), Vector2(wide * 0.54, tall), Vector2(wide * 0.44, tall)]), Vector3.ZERO, "jar", 14)
	s.turned(PackedVector2Array([Vector2(wide * 0.44, 0), Vector2(0, 0.03)]), Vector3(0, tall * 0.9, 0), "earth", 10)
	s.cushion(Vector2(wide, wide) * 0.8, Vector3(0, tall * 0.92, 0), s.snow * 0.12)
	s.solid(Vector3(wide * 0.8, tall, wide * 0.8), Vector3(0, tall * 0.5, 0))


static func _plant_bamboo_pot(s, size: Vector3, r, _look) -> void:
	_pot(s, 0.62, 0.46)
	if s.low:
		s.turned(PackedVector2Array([Vector2(0.12, 0), Vector2(0.42, 0.7), Vector2(0.0, 1.5)]), Vector3(0, 0.46, 0), "leaf", 6)
		return
	for k in 7:
		var foot := Vector3(r.randf_range(-0.14, 0.14), 0.42, r.randf_range(-0.14, 0.14)); var lean := Vector3(r.randf_range(-0.4, 0.4), 0, r.randf_range(-0.4, 0.4))
		var tall: float = size.y * r.randf_range(0.8, 1.35); var pts := PackedVector3Array()
		for j in 6:
			var t := j / 5.0
			pts.append(foot + Vector3(0, tall * t, 0) + lean * t * t)
		s.grow(0.3); s.tube(pts, 0.017, "leaf2", 5); s.unhang()
		for j in 13:
			var t = r.randf_range(0.35, 1.0); var from: Vector3 = pts[int(t * 5.0)].lerp(pts[mini(5, int(t * 5.0) + 1)], fposmod(t * 5.0, 1.0)); var a = r.randf() * TAU
			s.leaf(from, from + Vector3(cos(a) * 0.24, r.randf_range(-0.16, 0.06), sin(a) * 0.24), 0.055)


static func _plant_bonsai(s, size: Vector3, r, _look) -> void:
	_pot(s, 0.78, 0.34)
	var pts := PackedVector3Array(); var bend: float = r.randf() * TAU
	for j in 7:
		var t := j / 6.0
		pts.append(Vector3(sin(bend + t * 5.0) * 0.17 * t, 0.3 + size.y * 0.72 * t, cos(bend + t * 4.2) * 0.15 * t))
	s.tube(pts, PackedFloat32Array([0.10, 0.075, 0.062, 0.052, 0.042, 0.03, 0.015]), "bark", 7)
	for k in 5:                                                    # pads of needles, each with its cap of snow
		var from := pts[3 + mini(k, 3)]; var a: float = bend + k * 2.4; var out: float = [0.42, 0.40, 0.33, 0.24, 0.0][k]
		var mid := from + Vector3(cos(a) * out, 0.06, sin(a) * out); var wide: float = [0.32, 0.30, 0.27, 0.23, 0.24][k]
		s.tube(PackedVector3Array([from, from.lerp(mid, 0.6) + Vector3(0, 0.03, 0), mid]), 0.018, "bark", 5)
		_foliage(s, mid, Vector3(wide, wide * 0.42, wide), 8 if s.low else 46, 0.13, r)
		s.cushion(Vector2(wide, wide) * 1.5, mid + Vector3(0, wide * 0.36, 0), s.snow * 0.15)


static func _plant_shrub(s, size: Vector3, r, _look) -> void:
	for k in 4:
		var wide: float = size.x * [0.40, 0.31, 0.27, 0.23][k]; var mid := Vector3([0.0, 0.40, -0.37, 0.10][k] * size.x, wide * [0.80, 0.70, 0.72, 0.66][k], [0.0, 0.15, 0.18, 0.40][k] * size.x)
		_foliage(s, mid, Vector3(wide, wide * [0.92, 0.80, 0.85, 0.75][k], wide), 14 if s.low else 74 - k * 8, 0.13, r, 0.0 if s.snow > 0.05 else 0.09)
		s.cushion(Vector2(wide, wide) * 1.42, mid + Vector3(0, wide * [0.74, 0.62, 0.66, 0.58][k], 0), s.snow * 0.24)


# leaves all over an egg-shaped clump: dark in the middle, a spray of two or three at the end of every twig
static func _foliage(s, mid: Vector3, size: Vector3, many: int, long: float, r, flowers := 0.0) -> void:
	var few: bool = FINE.lite and not s.low                                # (on a phone every other twig, and bigger leaves; the rest are only measured: shape.gd, full)
	if s.low:
		long *= 2.6
	else:
		s.grow(); s.turned(PackedVector2Array([Vector2(size.x * 0.32, -size.y * 0.66), Vector2(size.x * 0.66, -size.y * 0.1), Vector2(size.x * 0.58, size.y * 0.35), Vector2(size.x * 0.32, size.y * 0.62), Vector2(0, size.y * 0.70)]), mid, "leaf_dark", 9); s.unhang()
	for k in many:
		var h: float = -0.75 + 1.72 * (k + r.randf()) / many; var a: float = k * 2.39996 + r.randf_range(-0.35, 0.35); var ring := sqrt(maxf(0.0, 1.0 - h * h * 0.96))      # (spread evenly, not in clots)
		var out := Vector3(cos(a) * ring, h, sin(a) * ring); var deep: float = r.randf_range(0.70, 0.98); var from := mid + out * size * deep; var c: String = "flower" if r.randf() < flowers else "leaf2" if r.randf() < 0.22 else "leaf"
		var tip := (out + Vector3(r.randf_range(-0.5, 0.5), 0.30, r.randf_range(-0.5, 0.5))).normalized(); var across := tip.cross(Vector3.UP).normalized() * 0.62
		for e in ([0.0] if s.low else [-1.0, 0.0, 1.0]):
			var way: Vector3 = tip + across * e - Vector3(0, 0.16 * absf(e), 0); var end: Vector3 = from + way * long * (1.0 if e == 0.0 else 0.78)
			s.leaf(from, end, long * 0.46, c, not few)
			if few and k % 2 == 0: s.told = true; s.leaf(from, from.lerp(end, 1.28), long * 0.62, c); s.told = false


## Round and round a post, from the ground up: the box is the post's.
static func _vine_twining(s, size: Vector3, r, look) -> void:
	var rad := size.x * 0.5 + 0.02; var turns := 2.6; var from: float = r.randf() * TAU; var n := 10 if s.low else 44; var white: bool = look.get("snow", 0.0) > 0.05
	for stem in (1 if s.low else 2):
		var pts := PackedVector3Array(); var top: float = size.y * (0.92 if stem == 0 else r.randf_range(0.45, 0.7))
		for i in n + 1:
			var t := float(i) / n; var a: float = from + stem * 2.6 + (turns * TAU * t) * (1.0 if stem == 0 else -0.8); pts.append(Vector3(sin(a) * rad, top * t, cos(a) * rad))
		s.tube(pts, 0.020, "bark", 4)
		for i in (n * 1 if s.low else n * 3):
			var at: Vector3 = pts[mini(n, i * n / (n * 1 if s.low else n * 3))]; var out := Vector3(at.x, 0, at.z).normalized(); var big: float = (0.12 if not s.low else 0.3) * r.randf_range(0.7, 1.25); var side: Vector3 = out.cross(Vector3.UP) * r.randf_range(-0.8, 0.8)
			var base := at + out * 0.015 + Vector3(0, r.randf_range(-0.06, 0.06), 0)
			s.leaf(base, base + (out * r.randf_range(0.45, 0.9) + side + Vector3(0, r.randf_range(-0.5, 0.35), 0)).normalized() * big, big * 0.62, ("leaf" if i % 4 else "leaf2") if i % 9 or white else look.get("bloom", "flower"))


## Up the wall and along under the eaves. The box is the bit of wall it has, facing +Z.
static func _vine_climber(s, size: Vector3, r, look) -> void:
	for stem in (1 if s.low else 4):
		var x: float = r.randf_range(-0.3, 0.3) * size.x; var pts := PackedVector3Array([Vector3(x, 0.0, 0.03)]); var lean: float = r.randf_range(-0.5, 0.5)
		for j in 11:
			lean = clampf(lean + r.randf_range(-0.45, 0.45), -1.1, 1.1)
			var last := pts[-1]
			pts.append(Vector3(clampf(last.x + lean * 0.24, -size.x * 0.5, size.x * 0.5), minf(size.y * 0.97, last.y + size.y / 10.0 * r.randf_range(0.6, 1.2)), 0.03))
		s.tube(pts, 0.022, "bark", 4)
		for j in range(1, pts.size()):
			for k in (3 if s.low else 13):
				var from: Vector3 = pts[j - 1].lerp(pts[j], r.randf()) + Vector3(r.randfn(0.0, 0.13), r.randfn(0.0, 0.11), 0.02)
				var big: float = 0.10 * (2.6 if s.low else 1.0) * r.randf_range(0.7, 1.3)
				var way := Vector3(r.randf_range(-0.6, 0.6) * big, -big, big * r.randf_range(0.25, 0.7)); var of: String = "leaf" if r.randf() < 0.7 else ("leaf2" if look.get("snow", 0.0) < 0.05 else "chilli")
				var few: bool = FINE.lite and not s.low; s.leaf(from, from + way, big * 0.85, of, not few)
				if few and k % 2 == 0: s.told = true; s.leaf(from, from + way * 1.35, big * 1.15, of); s.told = false


## Red paper down both sides of the door and over the top, brushed in gold. The box is the door's bay.
static func _charm_couplets(s, size: Vector3, _r, _look) -> void:
	var x := size.x * 0.5 - 0.16
	for k in [-1.0, 1.0]:
		s.box(Vector3(0.19, 1.35, 0.015), Vector3(k * x, 1.45, 0), "banner")
		if not s.low:
			for j in 5:
				s.box(Vector3(0.085, 0.02, 0.022), Vector3(k * x - 0.005, 1.98 - j * 0.25, 0), "gold"); s.box(Vector3(0.02, 0.10, 0.022), Vector3(k * x + 0.012 * (j % 3 - 1), 1.93 - j * 0.25, 0), "gold")
				s.box(Vector3(0.06, 0.016, 0.022), Vector3(k * x + 0.01, 1.90 - j * 0.25, 0), "gold", Basis(Vector3.BACK, 0.5 - 0.35 * (j % 3)))


## Strings of chillies and corn, drying by the door.
static func _charm_chillies(s, size: Vector3, r, _look) -> void:
	for k in [-1.0, 1.0]:
		var x: float = k * (size.x * 0.5 - 0.13); var top := minf(size.y - 0.45, 2.25)
		s.box(Vector3(0.012, 0.95, 0.012), Vector3(x, top - 0.45, 0.04), "wood")
		for j in (4 if s.low else 26):
			var a: float = r.randf() * TAU; var y: float = top - 0.9 * j / (4.0 if s.low else 26.0)
			var from := Vector3(x, y, 0.05); var big := 0.13 if not s.low else 0.3
			s.leaf(from, from + Vector3(cos(a) * 0.10, -big, 0.03 + absf(sin(a)) * 0.07), 0.045 if not s.low else 0.16, "chilli" if k < 0 or j % 7 else "gold")


## On a window ledge: the box is as wide as the window, facing out.
static func _sill_flower_box(s, size: Vector3, r, look) -> void:
	s.stand(Vector3(size.x, 0.17, size.z), Vector3(0, -0.06, 0), "door")
	s.box(Vector3(size.x * 0.96, 0.02, size.z * 0.8), Vector3(0, 0.10, 0), "earth")
	for k in [-0.4, 0.4]:
		s.beam(Vector3(k * size.x, -0.06, size.z * 0.3), Vector3(k * size.x, -0.30, -size.z * 0.55), 0.05, 0.05, "wood")
	var n := int(size.x / 0.2)
	for k in n:
		var mid := Vector3((float(k) + 0.5) / n * size.x - size.x * 0.5, 0.16, r.randf_range(-0.02, 0.05))
		for j in (2 if s.low else 9):
			var a: float = r.randf() * TAU; var tall: float = r.randf_range(0.08, 0.24); var out := Vector3(cos(a) * 0.09, 0, sin(a) * 0.08 + 0.03)
			s.leaf(mid, mid + out + Vector3(0, tall * (0.8 if j % 3 else -0.7), 0.02 if j % 3 else 0.09), 0.05 if not s.low else 0.16, "leaf")
			if j % 3 == 0 and not s.low:                                    # (winter pansies: they put up with anything)
				var top := mid + out + Vector3(0, tall * 0.9, 0.02)
				for q in 3:
					s.leaf(top, top + Vector3(cos(a + q * 2.1), 0.5, sin(a + q * 2.1)) * 0.05, 0.045, look.get("bloom", "flower"))
	s.cushion(Vector2(size.x * 0.9, size.z * 0.7), Vector3(0, 0.12, 0), s.snow * 0.08)


static func _sill_herb_pots(s, size: Vector3, r, _look) -> void:
	for k in maxi(2, int(size.x / 0.34)):
		var x: float = (float(k) + 0.5) / maxi(2, int(size.x / 0.34)) * size.x - size.x * 0.5 + r.randf_range(-0.04, 0.04); var b: float = r.randf_range(0.8, 1.15)
		s.turned(PackedVector2Array([Vector2(0.055, 0) * b, Vector2(0.085, 0.13) * b, Vector2(0.095, 0.13) * b, Vector2(0.095, 0.16) * b, Vector2(0.0, 0.14) * b]), Vector3(x, 0, 0), "jar" if r.randf() < 0.6 else "blue_paint", 9)
		for j in (3 if s.low else 14):
			var a: float = r.randf() * TAU; var foot := Vector3(x, 0.14 * b, 0)
			s.leaf(foot, foot + Vector3(cos(a) * 0.11, r.randf_range(0.03, 0.26), sin(a) * 0.09) * b, 0.045 if not s.low else 0.12, "leaf" if j % 4 else "leaf2")
	s.box(Vector3(size.x, 0.03, size.z), Vector3(0, -0.015, 0), "wood")


static func _sill_bamboo_pots(s, size: Vector3, r, _look) -> void:
	s.box(Vector3(size.x, 0.03, size.z), Vector3(0, -0.015, 0), "wood")
	for k in [-1.0, 1.0]:
		var foot := Vector3(k * size.x * 0.38, 0, 0)
		s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.16), Vector2(0, 0.14)]), foot, "blue_paint", 9)
		for j in (2 if s.low else 5):
			var tip: Vector3 = foot + Vector3(r.randf_range(-0.12, 0.12), r.randf_range(0.35, 0.6), r.randf_range(0.0, 0.1))
			s.beam(foot + Vector3(0, 0.12, 0), tip, 0.012, 0.012, "leaf2")
			for q in (1 if s.low else 5):
				var from: Vector3 = foot.lerp(tip, r.randf_range(0.5, 1.0)); var a: float = r.randf() * TAU
				s.leaf(from, from + Vector3(cos(a) * 0.13, r.randf_range(-0.08, 0.05), sin(a) * 0.13), 0.035 if not s.low else 0.11, "leaf")


## Sticking out over the street, at right angles to the front, with a picture of what they do.
static func _shingle_hung(s, size: Vector3, _r, look) -> void:
	s.beam(Vector3(0, size.y, 0), Vector3(0, size.y, 0.98), 0.05, 0.05, "wood")
	s.beam(Vector3(0, size.y - 0.32, 0.02), Vector3(0, size.y, 0.4), 0.035, 0.035, "wood")
	var was: Transform3D = s.at; var mid := Vector3(0, size.y - 0.45, 0.58); s.hang(size.y, 0.0, 0.22)
	for k in [-0.22, 0.22]:
		s.box(Vector3(0.012, 0.14, 0.012), mid + Vector3(0, 0.38, k), "dark")
	s.box(Vector3(0.05, 0.66, 0.66), mid, "sign")
	for k in [-1.0, 1.0]:
		s.at = was
		s.box(Vector3(0.065, 0.04, 0.70), mid + Vector3(0, k * 0.33, 0), "gold"); s.box(Vector3(0.065, 0.66, 0.04), mid + Vector3(0, 0, k * 0.33), "gold")
		s.at = was * Transform3D(Basis(Vector3.UP, k * PI * 0.5), mid + Vector3(k * 0.026, 0, 0))
		GOODS.picture(s, GOODS.TRADES.get(look.get("trade", "general"), GOODS.TRADES.general).sign, 0.58)
	s.unhang(); s.at = was
	s.cushion(Vector2(0.10, 0.66), mid + Vector3(0, 0.35, 0), s.snow * 0.14)


static func _shingle_banner_down(s, size: Vector3, _r, look) -> void:
	s.beam(Vector3(0, size.y, 0), Vector3(0, size.y + 0.05, 0.92), 0.045, 0.045, "wood")
	s.hang(size.y, 0.0, 0.35); s.box(Vector3(0.02, 1.35, 0.52), Vector3(0, size.y - 0.70, 0.55), "cloth")
	s.box(Vector3(0.035, 0.04, 0.58), Vector3(0, size.y - 1.38, 0.55), "wood")
	var was: Transform3D = s.at
	for k in [-1.0, 1.0]:
		for y in [0.38, 0.98]:
			s.at = was * Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3(k * 0.012, size.y - y, 0.55))
			if y < 0.5 or not s.low:
				GOODS.picture(s, GOODS.TRADES.get(look.get("trade", "general"), GOODS.TRADES.general).sign, 0.42)
	s.unhang(); s.at = was


# ------------------------------------------------------------------ out on the street. Each about [size] big, facing +Z

static func _street_koi_jar(s, _size: Vector3, r, look) -> void:
	s.turned(PackedVector2Array([Vector2(0.34, 0), Vector2(0.52, 0.30), Vector2(0.55, 0.55), Vector2(0.48, 0.68), Vector2(0.55, 0.72), Vector2(0.55, 0.77), Vector2(0.47, 0.77), Vector2(0.45, 0.66)]), Vector3.ZERO, "blue_paint" if r.randf() < 0.5 else "jar", 18)
	s.turned(PackedVector2Array([Vector2(0.46, 0), Vector2(0, 0.004)]), Vector3(0, 0.67, 0), "ice" if look.get("snow", 0.0) > 0.3 else "green_glass", 14)
	s.solid(Vector3(0.95, 0.77, 0.95), Vector3(0, 0.38, 0))
	if s.low:
		return
	for k in 3:                                                    # lily pads, and who lives under them
		var a: float = r.randf() * TAU; var at := Vector3(cos(a) * 0.24, 0.68, sin(a) * 0.24)
		s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.12, 0.012), Vector2(0, 0.004)]), at, "leaf", 10)
		var b: float = a + 1.0; var nose := Vector3(cos(b) * 0.28, 0.676, sin(b) * 0.28); var tail := Vector3(cos(b + 0.8) * 0.26, 0.676, sin(b + 0.8) * 0.26)
		s.tube(PackedVector3Array([nose, nose.lerp(tail, 0.35), nose.lerp(tail, 0.8), tail]), PackedFloat32Array([0.012, 0.034, 0.016, 0.03]), "red_lantern" if k else "cream", 6)
	for q in 8:
		var a := TAU * q / 8.0
		s.leaf(Vector3(0.05, 0.69, 0.02), Vector3(0.05 + cos(a) * 0.10, 0.80, 0.02 + sin(a) * 0.10), 0.07, "pink_paint")


static func _street_bun_steamer(s, _size: Vector3, r, _look) -> void:
	s.stand(Vector3(1.15, 0.62, 0.72), Vector3.ZERO, "brick"); s.stand(Vector3(1.25, 0.07, 0.80), Vector3(0, 0.62, 0), "trim_stone")
	s.box(Vector3(0.34, 0.24, 0.03), Vector3(0.0, 0.26, 0.36), "red_lantern"); s.box(Vector3(0.40, 0.05, 0.05), Vector3(0.0, 0.40, 0.37), "dark")       # the fire
	for x in [-0.30, 0.30]:
		var tall: int = 3 + r.randi() % 4
		for k in (1 if s.low else tall):
			var h := 0.13 if not s.low else tall * 0.13
			s.turned(PackedVector2Array([Vector2(0.26, 0), Vector2(0.26, h - 0.012), Vector2(0.245, h - 0.012), Vector2(0.245, h)]), Vector3(x, 0.69 + k * 0.13, 0), "bamboo", 14)
		if x < 0:
			s.turned(PackedVector2Array([Vector2(0.27, 0), Vector2(0.20, 0.07), Vector2(0.05, 0.10), Vector2(0, 0.10)]), Vector3(x, 0.69 + tall * 0.13, 0), "bamboo", 14)
		elif not s.low:
			for q in 5:
				var a := TAU * q / 4.0; var out := 0.13 if q < 4 else 0.0
				s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.03), Vector2(0.05, 0.075), Vector2(0.012, 0.09), Vector2(0, 0.085)]), Vector3(x + cos(a) * out, 0.67 + tall * 0.13, sin(a) * out), "cream", 9)
	s.socket("steam", Vector3(0, 1.4, 0)); s.solid(Vector3(1.2, 1.2, 0.8), Vector3(0, 0.6, 0))


static func _street_incense(s, _size: Vector3, r, _look) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + 0.5; s.tube(PackedVector3Array([Vector3(sin(a) * 0.40, 0, cos(a) * 0.40), Vector3(sin(a) * 0.30, 0.18, cos(a) * 0.30), Vector3(sin(a) * 0.36, 0.42, cos(a) * 0.36)]), PackedFloat32Array([0.09, 0.06, 0.09]), "bronze", 7)
	s.turned(PackedVector2Array([Vector2(0.2, 0.32), Vector2(0.46, 0.45), Vector2(0.50, 0.68), Vector2(0.42, 0.80), Vector2(0.52, 0.86), Vector2(0.52, 0.92), Vector2(0.44, 0.92), Vector2(0.42, 0.82)]), Vector3.ZERO, "bronze", 16)
	s.turned(PackedVector2Array([Vector2(0.43, 0), Vector2(0, 0.05)]), Vector3(0, 0.83, 0), "cream", 12)
	for k in [-1.0, 1.0]:
		s.tube(PackedVector3Array([Vector3(k * 0.48, 0.72, 0), Vector3(k * 0.66, 0.84, 0), Vector3(k * 0.62, 1.10, 0), Vector3(k * 0.50, 0.94, 0)]), 0.035, "bronze", 6)
	s.solid(Vector3(1.0, 0.95, 1.0), Vector3(0, 0.47, 0)); s.socket("smoke", Vector3(0, 1.3, 0))
	if s.low:
		return
	for k in 14:
		var foot := Vector3(r.randf_range(-0.28, 0.28), 0.84, r.randf_range(-0.28, 0.28)); var tip: Vector3 = foot + Vector3(r.randf_range(-0.06, 0.06), r.randf_range(0.28, 0.46), r.randf_range(-0.06, 0.06))
		s.beam(foot, tip, 0.011, 0.011, "red_paint"); s.box(Vector3.ONE * 0.017, tip, "red_lantern")


static func _street_drum(s, _size: Vector3, _r, _look) -> void:
	var was: Transform3D = s.at
	for k in [-1.0, 1.0]:
		s.beam(Vector3(k * 0.46, 0, 0.30), Vector3(k * 0.38, 0.72, 0), 0.08, 0.08, "post"); s.beam(Vector3(k * 0.46, 0, -0.30), Vector3(k * 0.38, 0.72, 0), 0.08, 0.08, "post")
	s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.95, -0.38))
	s.turned(PackedVector2Array([Vector2(0.42, 0), Vector2(0.50, 0.2), Vector2(0.52, 0.38), Vector2(0.50, 0.56), Vector2(0.42, 0.76)]), Vector3.ZERO, "red_paint", 18)
	s.turned(PackedVector2Array([Vector2(0.42, 0.75), Vector2(0.38, 0.765), Vector2(0, 0.765)]), Vector3.ZERO, "cream", 18)
	if not s.low:
		for q in 18:
			var a := TAU * q / 18.0; s.box(Vector3.ONE * 0.04, Vector3(sin(a) * 0.435, 0.70, cos(a) * 0.435), "gold")
	s.at = was; s.cushion(Vector2(0.7, 0.66), Vector3(0, 1.41, 0), s.snow * 0.16); s.solid(Vector3(1.0, 1.4, 0.8), Vector3(0, 0.7, 0))


## A pair of these, one each side of the steps. The box is for one.
static func _guard_lions(s, _size: Vector3, _r, look) -> void:
	var f := "gold" if look.get("rich", false) and look.style == "temple" else "trim_stone"
	s.stand(Vector3(0.78, 0.14, 1.02), Vector3.ZERO, "trim_stone"); s.stand(Vector3(0.66, 0.44, 0.90), Vector3(0, 0.14, 0), "stone"); s.stand(Vector3(0.76, 0.10, 1.0), Vector3(0, 0.58, 0), "trim_stone")
	s.solid(Vector3(0.78, 1.6, 1.0), Vector3(0, 0.8, 0))
	var y := 0.68
	s.tube(PackedVector3Array([Vector3(0, y + 0.16, -0.32), Vector3(0, y + 0.34, -0.12), Vector3(0, y + 0.62, 0.10), Vector3(0, y + 0.80, 0.17)]), PackedFloat32Array([0.23, 0.24, 0.20, 0.14]), f, 10)          # sat up, chest out
	s.turned(PackedVector2Array([Vector2(0, -0.22), Vector2(0.19, -0.15), Vector2(0.255, 0), Vector2(0.21, 0.15), Vector2(0, 0.23)]), Vector3(0, y + 0.92, 0.18), f, 11)
	s.box(Vector3(0.25, 0.10, 0.18), Vector3(0, y + 0.91, 0.39), f); s.box(Vector3(0.22, 0.06, 0.16), Vector3(0, y + 0.79, 0.37), f, Basis(Vector3.RIGHT, 0.25)); s.box(Vector3(0.20, 0.06, 0.13), Vector3(0, y + 0.845, 0.37), "dark")
	s.cushion(Vector2(0.36, 0.36), Vector3(0, y + 1.10, 0.15), s.snow * 0.24)
	for k in [-1.0, 1.0]:
		s.post(Vector3(k * 0.15, y, 0.28), 0.56, 0.072, f, 8); s.box(Vector3(0.17, 0.10, 0.24), Vector3(k * 0.15, y + 0.05, 0.36), f)
		s.tube(PackedVector3Array([Vector3(k * 0.2, y + 0.27, -0.20), Vector3(k * 0.25, y + 0.20, 0.02), Vector3(k * 0.24, y + 0.05, -0.05)]), PackedFloat32Array([0.15, 0.12, 0.08]), f, 7)
		if s.low: continue
		s.box(Vector3(0.05, 0.05, 0.04), Vector3(k * 0.09, y + 1.0, 0.385), "dark"); s.box(Vector3(0.12, 0.04, 0.07), Vector3(k * 0.10, y + 1.055, 0.36), f, Basis(Vector3.BACK, k * 0.35))
	if s.low:
		return
	for row in 3:                                                   # the mane, in curls
		for k in 9:
			var a := PI * (0.10 + 0.80 * k / 8.0) + PI; var b := 0.235 + row * 0.012
			s.turned(PackedVector2Array([Vector2(0, -0.055), Vector2(0.06, 0), Vector2(0, 0.055)]), Vector3(cos(a) * b, y + 0.80 + row * 0.13, 0.13 + sin(a) * b), f, 6)
	s.turned(PackedVector2Array([Vector2(0, -0.10), Vector2(0.075, -0.05), Vector2(0.10, 0), Vector2(0.075, 0.05), Vector2(0, 0.10)]), Vector3(0.15, y + 0.14, 0.44), "gold", 10)                                # a paw on the ball
	s.tube(PackedVector3Array([Vector3(0, y + 0.2, -0.42), Vector3(0, y + 0.52, -0.52), Vector3(0, y + 0.72, -0.38)]), PackedFloat32Array([0.05, 0.09, 0.03]), f, 7)


static func _guard_drum_stones(s, _size: Vector3, _r, _look) -> void:
	s.stand(Vector3(0.34, 0.26, 0.62), Vector3.ZERO, "trim_stone")
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.11, 0.56, 0))
	s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.25, 0), Vector2(0.30, 0.03), Vector2(0.30, 0.19), Vector2(0.25, 0.22), Vector2(0, 0.22)]), Vector3.ZERO, "trim_stone", 16)
	s.at = was; s.cushion(Vector2(0.24, 0.3), Vector3(0, 0.84, 0), s.snow * 0.16); s.solid(Vector3(0.34, 0.86, 0.62), Vector3(0, 0.43, 0))


static func _charm_firecrackers(s, size: Vector3, r, _look) -> void:
	for k in [-1.0, 1.0]:
		var x: float = k * (size.x * 0.5 - 0.1); var top := minf(size.y - 0.35, 2.4); s.hang(top, 0.0, 0.3)
		s.box(Vector3(0.16, 0.10, 0.10), Vector3(x, top, 0.07), "gold")
		for j in (3 if s.low else 22):
			var y: float = top - 0.09 - 1.15 * j / (3.0 if s.low else 22.0); var side := -1.0 if j % 2 else 1.0
			s.beam(Vector3(x, y, 0.07), Vector3(x + side * 0.085, y - 0.055, 0.07 + r.randf_range(-0.02, 0.05)), 0.032 if not s.low else 0.12, 0.032 if not s.low else 0.3, "red_paint")
			if j % 6 == 0 and not s.low:
				s.box(Vector3(0.03, 0.03, 0.03), Vector3(x, y, 0.09), "gold")
		s.box(Vector3(0.09, 0.09, 0.05), Vector3(x, top - 1.32, 0.07), "red_paint", Basis(Vector3.BACK, PI * 0.25)); s.unhang()


# ------------------------------------------------------------------ made for hooves, paws, horns and tails
# (Everyone here's an animal. If it needs fingers, it doesn't belong: handles are loops, buttons are hoof-sized, chairs
# are cushions, trousers have four legs and hats have holes for the ears.)

## Machines sell what animals want. Big round buttons at nose height, and a tray low enough to get your face in.
static func _street_vending(s, _size: Vector3, r, look) -> void:
	var body: String = ["red_paint", "blue_paint", "green_glass"][r.randi() % 3]
	s.stand(Vector3(1.10, 1.86, 0.74), Vector3(0, 0.05, 0), body); s.stand(Vector3(1.0, 0.06, 0.66), Vector3.ZERO, "dark")
	for k in [-1.0, 1.0]:                                          # ears, naturally
		s.turned(PackedVector2Array([Vector2(0.13, 0), Vector2(0.10, 0.16), Vector2(0.0, 0.30)]), Vector3(k * 0.36, 1.9, 0), body, 8)
		if not s.low: s.leaf(Vector3(k * 0.36, 1.92, 0.12), Vector3(k * 0.36, 2.13, 0.05), 0.09, "pink_paint")
	s.box(Vector3(0.98, 0.24, 0.03), Vector3(0, 1.75, 0.37), "red_lantern"); s.box(Vector3(0.70, 0.94, 0.02), Vector3(-0.13, 1.12, 0.365), "paper")
	s.box(Vector3(0.80, 0.26, 0.30), Vector3(-0.08, 0.36, 0.36), "dark"); s.box(Vector3(0.86, 0.06, 0.36), Vector3(-0.08, 0.20, 0.40), "bronze")      # the trough it drops into
	s.cushion(Vector2(1.0, 0.72), Vector3(0, 1.9, 0), s.snow * 0.26); s.solid(Vector3(1.1, 1.95, 0.8), Vector3(0, 0.97, 0))
	if s.low:
		return
	var was: Transform3D = s.at
	for k in 3:
		s.at = was * Transform3D(Basis.IDENTITY, Vector3((k - 1) * 0.28, 1.75, 0.386)); GOODS.picture(s, ["jar", "hoof", "bale"][k], 0.20)
	s.at = was
	for y in 3:
		s.box(Vector3(0.70, 0.025, 0.06), Vector3(-0.13, 0.69 + y * 0.30, 0.385), "cream")
		for x in 4:
			var at := Vector3(-0.38 + x * 0.166, 0.705 + y * 0.30, 0.40)
			match (x + y * 2) % 4:
				0: s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.058, 0.02), Vector2(0.058, 0.11), Vector2(0.04, 0.13), Vector2(0.045, 0.16), Vector2(0, 0.17)]), at, "honey_lit", 9)
				1: s.box(Vector3(0.12, 0.10, 0.05), at + Vector3(0, 0.05, 0), "straw"); s.box(Vector3(0.125, 0.03, 0.055), at + Vector3(0, 0.05, 0), "red_paint")
				2: s.turned(PackedVector2Array([Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.05, 0.14), Vector2(0.036, 0.155), Vector2(0, 0.155)]), at, ["green_glass", "blue_paint", "pink_paint"][y], 9)
				3: s.turned(PackedVector2Array([Vector2(0.0, 0), Vector2(0.055, 0.03), Vector2(0.06, 0.07), Vector2(0.03, 0.11), Vector2(0, 0.10)]), at, "red_paint", 9)      # (an apple)
	for k in 3:
		s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.40, 0.78 + k * 0.24, 0.36))
		s.turned(PackedVector2Array([Vector2(0.085, 0), Vector2(0.085, 0.05), Vector2(0.06, 0.07), Vector2(0, 0.07)]), Vector3.ZERO, ["honey_lit", "red_lantern", "cream"][k], 12)
	s.at = was


## Mahjong, on the floor, with tiles you can push about with a hoof. A cushion each.
static func _street_mahjong(s, _size: Vector3, r, _look) -> void:
	s.box(Vector3(1.10, 0.07, 1.10), Vector3(0, 0.36, 0), "door"); s.box(Vector3(0.98, 0.012, 0.98), Vector3(0, 0.40, 0), "green_glass")
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			s.stand(Vector3(0.10, 0.34, 0.10), Vector3(x * 0.46, 0, z * 0.46), "wood")
	s.solid(Vector3(1.1, 0.42, 1.1), Vector3(0, 0.21, 0))
	var was: Transform3D = s.at
	for k in 4:
		s.at = was * Transform3D(Basis(Vector3.UP, PI * 0.5 * k + r.randf_range(-0.12, 0.12)), Vector3.ZERO)
		s.turned(PackedVector2Array([Vector2(0.30, 0), Vector2(0.36, 0.06), Vector2(0.33, 0.13), Vector2(0.10, 0.15), Vector2(0, 0.13)]), Vector3(0, 0, 0.98 + r.randf_range(0.0, 0.1)), ["red_paint", "blue_paint", "gold", "pink_paint"][k], 14)
		if s.low: continue
		for j in 6:
			s.box(Vector3(0.085, 0.13, 0.05), Vector3((j - 2.5) * 0.095, 0.47, 0.38), "cream"); s.box(Vector3(0.085, 0.13, 0.016), Vector3((j - 2.5) * 0.095, 0.47, 0.412), "green_glass")
		for j in 4:
			s.box(Vector3(0.085, 0.05, 0.12), Vector3(r.randf_range(-0.16, 0.16), 0.43, r.randf_range(0.04, 0.24)), "cream", Basis(Vector3.UP, r.randf() * 3.0))
	s.at = was
	if not s.low:
		GOODS._trough_bowl(s, Vector3(0.42, 0.406, -0.42), r); GOODS._honey_crock(s, Vector3(-0.42, 0.406, 0.42), r)


## Two wheels, two shafts and a padded collar: somebody's own cart, waiting for them to back into it.
static func _street_pull_cart(s, _size: Vector3, r, look) -> void:
	var c: String = ["blue_paint", "red_paint", "green_glass"][r.randi() % 3]
	s.box(Vector3(1.05, 0.07, 0.78), Vector3(-0.35, 0.58, 0), "door"); s.solid(Vector3(1.2, 1.0, 1.0), Vector3(-0.35, 0.5, 0))
	for k in [-1.0, 1.0]:
		s.box(Vector3(1.05, 0.26, 0.05), Vector3(-0.35, 0.74, k * 0.38), c); s.box(Vector3(0.05, 0.26, 0.78), Vector3(-0.35 + k * 0.52, 0.74, 0), c)
		var hub := Vector3(-0.40, 0.42, k * 0.50); var ring := PackedVector3Array()
		for j in (9 if s.low else 19):
			var a := TAU * j / (8.0 if s.low else 18.0); ring.append(hub + Vector3(cos(a), sin(a), 0) * 0.40)
		s.tube(ring, 0.035, "wood", 5)
		for j in (2 if s.low else 4):
			var a := PI * j / (2.0 if s.low else 4.0); s.beam(hub - Vector3(cos(a), sin(a), 0) * 0.4, hub + Vector3(cos(a), sin(a), 0) * 0.4, 0.04, 0.04, "wood")
		s.beam(Vector3(0.1, 0.56, k * 0.30), Vector3(1.35, 0.30, k * 0.30), 0.06, 0.06, "wood")
		if not s.low: s.box(Vector3(0.05, 0.05, 0.05), Vector3(1.33, 0.33, k * 0.30), "gold")
	if s.low:
		return
	var loop := PackedVector3Array()                                 # the collar, hung over the end of a shaft
	for j in 15:
		var a := TAU * j / 14.0; loop.append(Vector3(1.12 + sin(a) * 0.05, 0.42 + sin(a) * 0.30, 0.30 + cos(a) * 0.22))
	s.tube(loop, 0.065, "red_paint", 7); s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.045, 0.07), Vector2(0.02, 0.10), Vector2(0, 0.10)]), Vector3(1.17, 0.03, 0.30), "gold", 9)
	for k in 5:
		GOODS.put(s, look.get("trade", "general"), Vector3(-0.72 + k * 0.19, 0.62, r.randf_range(-0.2, 0.2)), r)


## Umbrella hats, on pegs: a strap for under the chin, and holes for your ears.
static func _street_umbrella_hats(s, _size: Vector3, r, _look) -> void:
	s.post(Vector3.ZERO, 1.75, 0.045, "wood", 8); s.turned(PackedVector2Array([Vector2(0.34, 0), Vector2(0.30, 0.06), Vector2(0.06, 0.12), Vector2(0, 0.12)]), Vector3.ZERO, "wood", 12)
	s.solid(Vector3(0.6, 1.7, 0.6), Vector3(0, 0.85, 0))
	for k in (3 if s.low else 5):
		var a := TAU * k / (3.0 if s.low else 5.0) + 0.4; var y: float = [1.62, 0.92, 1.36, 0.78, 1.14][k]; var to := Vector3(sin(a), 0, cos(a))
		s.beam(Vector3(0, y, 0), Vector3(0, y + 0.07, 0) + to * 0.34, 0.035, 0.035, "wood")
		GOODS.umbrella_hat(s, Vector3(0, y + 0.05, 0) + to * 0.40, r, r.randf_range(0.85, 1.1), k)


## Kelp and mushrooms, drying in the wind.
static func _street_seaweed_rack(s, _size: Vector3, r, _look) -> void:
	for x in [-0.95, 0.95]:
		s.beam(Vector3(x, 0, 0.28), Vector3(x, 1.75, 0), 0.06, 0.06, "wood"); s.beam(Vector3(x, 0, -0.28), Vector3(x, 1.75, 0), 0.06, 0.06, "wood")
	for y in [1.0, 1.7]:
		s.beam(Vector3(-1.1, y, 0), Vector3(1.1, y, 0), 0.05, 0.05, "wood")
		for k in (4 if s.low else 11):
			var x: float = (float(k) + 0.5) / (4 if s.low else 11) * 1.8 - 0.9; var tall: float = r.randf_range(0.42, 0.62)
			if y < 1.5 and k % 3 == 0:
				for j in (1 if s.low else 4):
					s.turned(PackedVector2Array([Vector2(0.02, 0), Vector2(0.07, 0.01), Vector2(0.05, 0.05), Vector2(0, 0.065)]), Vector3(x, y - 0.14 - j * 0.12, 0), "jar", 8)
			else:
				for j in (1 if s.low else 3):
					s.leaf(Vector3(x + j * 0.02, y, 0.02), Vector3(x + r.randf_range(-0.06, 0.06), y - tall, r.randf_range(-0.05, 0.05)), 0.09 if not s.low else 0.2, "leaf" if j else "leaf2")
	s.solid(Vector3(2.1, 1.75, 0.5), Vector3(0, 0.87, 0))


## A trough, iced over, with somebody's nose-hole in it.
static func _street_trough(s, _size: Vector3, _r, look) -> void:
	for k in [-1.0, 1.0]:
		s.stand(Vector3(1.6, 0.46, 0.12), Vector3(0, 0, k * 0.30), "trim_stone"); s.stand(Vector3(0.12, 0.46, 0.5), Vector3(k * 0.74, 0, 0), "trim_stone")
	s.box(Vector3(1.4, 0.05, 0.5), Vector3(0, 0.36, 0), "ice" if look.get("snow", 0.0) > 0.3 else "blue_paint"); s.solid(Vector3(1.6, 0.46, 0.7), Vector3(0, 0.23, 0))
	if s.low:
		return
	s.turned(PackedVector2Array([Vector2(0.15, 0), Vector2(0.10, 0.012), Vector2(0, 0.012)]), Vector3(0.32, 0.385, 0.03), "dark", 9)
	s.tube(PackedVector3Array([Vector3(-0.60, 0, -0.42), Vector3(-0.60, 0.78, -0.42), Vector3(-0.60, 0.84, -0.30), Vector3(-0.60, 0.76, -0.16)]), 0.045, "bamboo", 7)
	s.cushion(Vector2(1.5, 0.14), Vector3(0, 0.46, -0.30), s.snow * 0.18)


static func _backyard_trough(s, size: Vector3, r, look) -> void:
	_street_trough(s, size, r, look)


## For the itch you can't reach.
static func _street_scratching_post(s, _size: Vector3, r, _look) -> void:
	s.turned(PackedVector2Array([Vector2(0.42, 0), Vector2(0.38, 0.09), Vector2(0, 0.10)]), Vector3.ZERO, "wood", 12); s.post(Vector3(0, 0.08, 0), 1.35, 0.10, "straw", 10)
	s.solid(Vector3(0.4, 1.4, 0.4), Vector3(0, 0.7, 0))
	if not s.low:
		var wound := PackedVector3Array()
		for k in 90:
			wound.append(Vector3(sin(k * 0.7) * 0.112, 0.16 + k * 0.0115, cos(k * 0.7) * 0.112))
		s.tube(wound, 0.017, "straw", 4)
	s.beam(Vector3(0, 1.40, 0), Vector3(0.52, 1.40, 0), 0.08, 0.08, "wood"); s.box(Vector3(0.36, 0.07, 0.16), Vector3(0.34, 1.33, 0), "door")
	if not s.low:
		for k in 40:                                                  # (a brush, at back height)
			var at := Vector3(0.18 + (k % 10) * 0.036, 1.30, -0.06 + (k / 10) * 0.04); s.leaf(at, at + Vector3(r.randf_range(-0.02, 0.02), -0.11, r.randf_range(-0.02, 0.02)), 0.012, "straw")
	s.cushion(Vector2(0.5, 0.14), Vector3(0.26, 1.44, 0), s.snow * 0.2)


static func _backyard_scratching_post(s, size: Vector3, r, look) -> void:
	_street_scratching_post(s, size, r, look)


static func _hay(s, mid: Vector3, wide: float, r, many: int) -> void:
	for k in (many / 5 if s.low else many):
		var at: Vector3 = mid + Vector3(r.randf_range(-0.5, 0.5) * wide, r.randf_range(-0.10, 0.10), r.randf_range(-0.14, 0.14))
		s.leaf(at, at + Vector3(r.randf_range(-0.2, 0.2), r.randf_range(-0.16, 0.2), r.randf_range(-0.14, 0.2)), 0.02 if not s.low else 0.09, "straw")


static func _street_hay_rack(s, _size: Vector3, r, _look) -> void:
	for x in [-0.7, 0.7]:
		s.beam(Vector3(x, 0, -0.3), Vector3(x, 1.25, -0.3), 0.07, 0.07, "wood"); s.beam(Vector3(x, 0, 0.32), Vector3(x, 0.75, -0.05), 0.07, 0.07, "wood"); s.beam(Vector3(x, 0.62, -0.10), Vector3(x, 1.2, 0.30), 0.06, 0.06, "wood")
	s.beam(Vector3(-0.8, 1.2, 0.30), Vector3(0.8, 1.2, 0.30), 0.06, 0.06, "wood"); s.beam(Vector3(-0.8, 0.62, -0.10), Vector3(0.8, 0.62, -0.10), 0.06, 0.06, "wood"); s.beam(Vector3(-0.8, 1.2, -0.3), Vector3(0.8, 1.2, -0.3), 0.06, 0.06, "wood")
	for k in (3 if s.low else 8):
		var x := (float(k) + 0.5) / (3 if s.low else 8) * 1.4 - 0.7; s.beam(Vector3(x, 0.62, -0.10), Vector3(x, 1.2, 0.30), 0.03, 0.03, "wood")
	s.box(Vector3(1.3, 0.34, 0.24), Vector3(0, 0.98, -0.04), "hay", Basis(Vector3.RIGHT, 0.5)); _hay(s, Vector3(0, 1.12, 0.0), 1.3, r, 90)
	s.solid(Vector3(1.6, 1.2, 0.7), Vector3(0, 0.6, 0)); s.cushion(Vector2(1.2, 0.35), Vector3(0, 1.2, -0.05), s.snow * 0.22)


## The bottom half stays shut and the top half's open, so you can put your head out.
static func _door_stable(s, size: Vector3, r, look) -> void:
	var way := _way(size, look); var wide := way.x; var tall := way.y
	for k in [-1.0, 1.0]:
		s.stand(Vector3((size.x - wide) * 0.5, size.y, size.z), Vector3(k * (size.x + wide) * 0.25, 0, 0), "wall"); s.stand(Vector3(0.11, tall, size.z + 0.08), Vector3(k * wide * 0.5, 0, 0), "wood")
	s.stand(Vector3(wide, size.y - tall, size.z), Vector3(0, tall, 0), "wall"); s.box(Vector3(wide + 0.24, 0.14, size.z + 0.1), Vector3(0, tall, 0), "wood")
	s.socket("door", Vector3(0, 0, 0.8))
	var was: Transform3D = s.at; var inside: bool = look.get("walk_in", false)
	var ajar: float = look.get("ajar", 0.0); var leaf := Transform3D.IDENTITY; var drawn := {}; var out: bool = s.open; s.open = out and not inside
	if inside:                                                         # a top half and a bottom half, on the same hinges
		for k in [-1.0, 1.0]: s.solid(Vector3((size.x - wide) * 0.5, size.y, size.z), Vector3(k * (size.x + wide) * 0.25, size.y * 0.5, 0))
		s.take(AABB(Vector3(-wide * 0.5, 0, -wide), Vector3(wide, tall, wide * 2.0)), "door")
		leaf = Transform3D(Basis.IDENTITY, Vector3(-wide * 0.5 + 0.05, 0.02, 0)); s.at = was * leaf * Transform3D(Basis(Vector3.UP, ajar if s.low else 0.0), Vector3(0, 0, 0)); drawn = s.begin()
		s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(wide * 0.5 - 0.05, 0, 0))
	else:
		s.stand(Vector3(wide - 0.1, tall * 0.52, 0.03), Vector3(0, tall * 0.47, -0.30), "dark"); s.solid(size, Vector3(0, size.y * 0.5, 0))
	s.stand(Vector3(wide - 0.1, tall * 0.46, 0.08), Vector3(0, 0, 0.0 if inside else 0.02), "door"); s.box(Vector3(wide - (0.1 if inside else 0.0), 0.06, 0.16), Vector3(0, tall * 0.47, 0.0 if inside else 0.04), "wood")
	if s.low:
		s.at = was; s.open = out
		return
	for k in [-1.0, 1.0]:
		s.beam(Vector3(k * (wide * 0.5 - 0.1), 0.06, 0.07), Vector3(0, tall * 0.42, 0.07), 0.07, 0.03, "wood")
	if inside:
		s.at = was * leaf; s.door(drawn, wide - 0.1, tall * 0.5, ajar)
		s.at = was * leaf * Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.51, 0)); drawn = s.begin(); s.stand(Vector3(wide - 0.1, tall * 0.46, 0.06), Vector3(wide * 0.5 - 0.05, 0, 0), "door")
		for y in [0.10, 0.82]: s.box(Vector3(wide - 0.12, 0.08, 0.10), Vector3(wide * 0.5 - 0.05, tall * 0.46 * y, 0), "wood")
		s.door(drawn, wide - 0.1, tall * 0.46, 1.1 if ajar < 0.6 else ajar)
	else:                                                              # the top half, folded back against the wall
		s.at = was * Transform3D(Basis(Vector3.UP, -0.22), Vector3(wide * 0.5 + 0.06, tall * 0.50, 0.14))
		s.stand(Vector3(wide * 0.5, tall * 0.47, 0.05), Vector3(wide * 0.25, 0, 0), "door")
	s.at = was; s.open = out
	for k in (0 if inside else 5):                                                        # chewed, along the top. Everybody does it
		s.box(Vector3(0.05 + 0.04 * r.randf(), 0.03, 0.17), Vector3(r.randf_range(-0.4, 0.4) * wide, tall * 0.505, 0.04), "straw", Basis(Vector3.UP, r.randf() - 0.5))
	var horn := PackedVector3Array()                                   # a horseshoe, the right way up
	for k in 9:
		var a := -0.6 + (PI + 1.2) * k / 8.0; horn.append(Vector3(cos(a) * 0.10, tall + 0.26 - sin(a) * 0.12, size.z * 0.5 + 0.02))
	s.tube(horn, 0.020, "bronze", 5)


## The guards at the gate are goats. (It's their town.)
static func _guard_goats(s, _size: Vector3, _r, look) -> void:
	var f := "gold" if look.get("rich", false) and look.style == "temple" else "trim_stone"
	s.stand(Vector3(0.78, 0.14, 1.02), Vector3.ZERO, "trim_stone"); s.stand(Vector3(0.66, 0.44, 0.90), Vector3(0, 0.14, 0), "stone"); s.stand(Vector3(0.76, 0.10, 1.0), Vector3(0, 0.58, 0), "trim_stone")
	s.solid(Vector3(0.78, 1.7, 1.0), Vector3(0, 0.85, 0))
	var y := 0.68
	s.tube(PackedVector3Array([Vector3(0, y + 0.16, -0.32), Vector3(0, y + 0.32, -0.14), Vector3(0, y + 0.60, 0.06), Vector3(0, y + 0.86, 0.10)]), PackedFloat32Array([0.22, 0.235, 0.18, 0.12]), f, 10)
	s.tube(PackedVector3Array([Vector3(0, y + 1.06, 0.0), Vector3(0, y + 1.02, 0.14), Vector3(0, y + 0.90, 0.36), Vector3(0, y + 0.86, 0.44)]), PackedFloat32Array([0.13, 0.17, 0.115, 0.08]), f, 10)      # head, long in the face
	s.tube(PackedVector3Array([Vector3(0, y + 0.82, 0.36), Vector3(0, y + 0.68, 0.40), Vector3(0, y + 0.56, 0.37)]), PackedFloat32Array([0.055, 0.045, 0.008]), f, 6)                                       # the beard
	for k in [-1.0, 1.0]:
		var horn := PackedVector3Array(); var w := PackedFloat32Array()
		for j in (4 if s.low else 9):
			var t := j / (3.0 if s.low else 8.0); var a := 1.9 - t * 4.4
			horn.append(Vector3(k * (0.07 + 0.17 * t), y + 1.13 + sin(a) * 0.19 - 0.04, -0.12 - cos(a) * -0.19)); w.append(lerpf(0.062, 0.014, t))
		s.tube(horn, w, "gold" if f != "gold" else "bronze", 7)
		s.leaf(Vector3(k * 0.13, y + 1.05, 0.05), Vector3(k * 0.34, y + 0.98, 0.10), 0.11, f)
		s.post(Vector3(k * 0.13, y, 0.24), 0.56, 0.062, f, 8); s.box(Vector3(0.14, 0.10, 0.17), Vector3(k * 0.13, y + 0.05, 0.27), "gold" if f != "gold" else "bronze")
		s.tube(PackedVector3Array([Vector3(k * 0.18, y + 0.27, -0.20), Vector3(k * 0.23, y + 0.20, 0.02), Vector3(k * 0.22, y + 0.05, -0.04)]), PackedFloat32Array([0.14, 0.11, 0.07]), f, 7)
		if not s.low: s.box(Vector3(0.035, 0.035, 0.05), Vector3(k * 0.125, y + 0.99, 0.22), "dark")
	s.tube(PackedVector3Array([Vector3(-0.15, y + 0.68, 0.10), Vector3(0, y + 0.60, 0.24), Vector3(0.15, y + 0.68, 0.10)]), 0.028, "red_paint", 5)
	s.turned(PackedVector2Array([Vector2(0.085, 0), Vector2(0.065, 0.09), Vector2(0.025, 0.13), Vector2(0, 0.13)]), Vector3(0, y + 0.47, 0.25), "gold", 9)
	s.cushion(Vector2(0.24, 0.30), Vector3(0, y + 1.15, 0.03), s.snow * 0.2)


# ------------------------------------------------------------------ fences: [size.x] long, [size.y] high, outside is +Z

static func _fence_bamboo(s, size: Vector3, r, _look) -> void:
	var n := 5 if s.low else int(size.x / 0.11)
	for k in n:
		var tall: float = size.y * r.randf_range(0.9, 1.1); s.post(Vector3((float(k) + 0.5) / n * size.x - size.x * 0.5, -0.1, 0), tall + 0.1, 0.045 if not s.low else size.x * 0.09, "bamboo", 6 if not s.low else 4)
	for y in [0.28, 0.78]:
		for z in [-0.055, 0.055]:
			s.beam(Vector3(-size.x * 0.5, size.y * y, z), Vector3(size.x * 0.5, size.y * y, z), 0.045, 0.045, "wood")
	s.cushion(Vector2(size.x * 0.96, 0.13), Vector3(0, size.y * 0.97, 0), s.snow * 0.16)


static func _fence_woven(s, size: Vector3, r, _look) -> void:
	for k in 4:
		s.post(Vector3((k / 3.0 - 0.5) * size.x, -0.1, 0), size.y * r.randf_range(1.05, 1.2) + 0.1, 0.045, "bark", 6)
	if s.low:
		s.stand(Vector3(size.x, size.y * 0.95, 0.06), Vector3.ZERO, "bark")
		return
	for j in int(size.y / 0.085):                                      # willow, in and out
		var pts := PackedVector3Array(); var y := 0.05 + j * 0.085
		for i in 13:
			pts.append(Vector3((i / 12.0 - 0.5) * size.x, y + r.randf_range(-0.012, 0.012), cos(i / 12.0 * TAU * 1.5 + (PI if j % 2 else 0.0)) * 0.06))
		s.tube(pts, 0.036, "bark" if j % 3 else "wood", 4)
	s.cushion(Vector2(size.x * 0.98, 0.14), Vector3(0, size.y * 0.97, 0), s.snow * 0.2)


static func _fence_rails(s, size: Vector3, r, _look) -> void:
	for k in [-0.5, 0.5]:
		s.stand(Vector3(0.12, size.y * 1.08, 0.12), Vector3(k * size.x, 0, 0), "wood"); s.cushion(Vector2(0.16, 0.16), Vector3(k * size.x, size.y * 1.08, 0), s.snow * 0.24)
	for y in [0.30, 0.62, 0.92]:
		s.beam(Vector3(-size.x * 0.5, size.y * y + r.randf_range(-0.05, 0.05), 0.02), Vector3(size.x * 0.5, size.y * y + r.randf_range(-0.05, 0.05), 0.02), 0.05, 0.12, "wood")
	s.cushion(Vector2(size.x * 0.9, 0.09), Vector3(0, size.y * 0.97, 0.02), s.snow * 0.18)


static func _fence_drystone(s, size: Vector3, r, _look) -> void:
	s.stand(Vector3(size.x, size.y * 0.86, 0.36), Vector3.ZERO, "stone")
	for k in (0 if s.low else int(size.x / 0.24)):                       # cope stones on edge
		s.box(Vector3(r.randf_range(0.13, 0.22), r.randf_range(0.20, 0.32), 0.40), Vector3((k + 0.5) * 0.24 - size.x * 0.5, size.y * 0.92, 0), "trim_stone", Basis(Vector3.BACK, r.randf_range(-0.22, 0.22)))
	s.cushion(Vector2(size.x, 0.40), Vector3(0, size.y * 0.98, 0), s.snow * 0.30)


static func _fence_tiled_wall(s, size: Vector3, _r, _look) -> void:
	s.stand(Vector3(size.x + 0.02, 0.32, 0.36), Vector3(0, -0.06, 0), "stone"); s.stand(Vector3(size.x + 0.02, size.y - 0.42, 0.24), Vector3(0, 0.24, 0), "wall")
	var top := size.y - 0.18
	for k in [-1.0, 1.0]:
		s.quad(Vector3(-size.x * 0.5 * k, top - 0.02, 0.34 * k), Vector3(size.x * 0.5 * k, top - 0.02, 0.34 * k), Vector3(size.x * 0.5 * k, top + 0.24, 0), Vector3(-size.x * 0.5 * k, top + 0.24, 0), "roof")
		s.quad(Vector3(size.x * 0.5 * k, top - 0.05, 0.34 * k), Vector3(-size.x * 0.5 * k, top - 0.05, 0.34 * k), Vector3(-size.x * 0.5 * k, top - 0.04, 0.0), Vector3(size.x * 0.5 * k, top - 0.04, 0.0), "under")
		s.box(Vector3(size.x, 0.06, 0.03), Vector3(0, top - 0.02, 0.34 * k), "cap")
		if not s.low:
			for i in int(size.x / 0.30):
				var x := (i + 0.5) * 0.30 - size.x * 0.5; s.tube(PackedVector3Array([Vector3(x, top + 0.01, 0.35 * k), Vector3(x, top + 0.26, 0.02 * k)]), 0.045, "roof", 5)
	s.tube(PackedVector3Array([Vector3(-size.x * 0.5, top + 0.29, 0), Vector3(size.x * 0.5, top + 0.29, 0)]), 0.075, "ridge", 6)
	s.cushion(Vector2(size.x, 0.56), Vector3(0, top + 0.17, 0), s.snow * 0.34)


# ------------------------------------------------------------------ gates: the way through is [size.x] wide; stood open

static func _gate_hurdle(s, size: Vector3, _r, _look) -> void:
	for k in [-1.0, 1.0]:
		s.stand(Vector3(0.14, size.y * 1.3, 0.14), Vector3(k * size.x * 0.5, 0, 0), "wood"); s.cushion(Vector2(0.18, 0.18), Vector3(k * size.x * 0.5, size.y * 1.3, 0), s.snow * 0.26)
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.UP, 1.95), Vector3(-size.x * 0.5, 0, 0))
	for y in [0.2, 0.5, 0.8]:
		s.box(Vector3(size.x * 0.92, 0.09, 0.04), Vector3(size.x * 0.48, size.y * y + 0.05, 0), "wood")
	s.beam(Vector3(0.06, size.y * 0.2, 0.03), Vector3(size.x * 0.92, size.y * 0.85, 0.03), 0.07, 0.035, "wood")
	for x in [0.05, 0.92]:
		s.stand(Vector3(0.07, size.y * 0.8, 0.05), Vector3(size.x * x, 0.12, 0), "wood")
	s.at = was
	if not s.low:                                                      # a bell to say you're home, low enough to nose
		s.turned(PackedVector2Array([Vector2(0.075, 0), Vector2(0.055, 0.08), Vector2(0.02, 0.12), Vector2(0, 0.12)]), Vector3(size.x * 0.5 - 0.16, size.y * 0.72, 0.10), "gold", 9); s.beam(Vector3(size.x * 0.5, size.y * 0.88, 0.06), Vector3(size.x * 0.5 - 0.18, size.y * 0.88, 0.11), 0.03, 0.03, "bronze")


static func _gate_lych(s, size: Vector3, r, look) -> void:
	_gate_hurdle(s, size, r, look)
	var top := 2.95
	for k in [-1.0, 1.0]:
		s.stand(Vector3(0.13, top, 0.13), Vector3(k * size.x * 0.5, 0, 0), "post")
	s.beam(Vector3(-size.x * 0.5 - 0.35, top - 0.06, 0), Vector3(size.x * 0.5 + 0.35, top - 0.06, 0), 0.13, 0.15, "post"); s.beam(Vector3(-size.x * 0.5, top - 0.36, 0), Vector3(size.x * 0.5, top - 0.36, 0), 0.08, 0.10, "post")
	_little_roof(s, size.x + 1.0, 1.0, top)


static func _little_roof(s, long: float, deep: float, y: float) -> void:
	for k in [-1.0, 1.0]:
		var rows := []; var lay := []; var below := []
		for j in 4:
			var t := j / 3.0; var line := PackedVector3Array(); var on := PackedVector2Array(); var low_ := PackedVector3Array()
			for i in 7:
				var u := i / 3.0 - 1.0; var q := Vector3(u * long * 0.5 * k, y + 0.5 * (0.6 * t + 0.4 * t * t) + 0.14 * pow(absf(u), 4.0) * (1.0 - t * 0.6), deep * 0.5 * (1.0 - t) * k)
				line.append(q); on.append(Vector2(u * long * 1.4, t * deep * 0.6)); low_.append(q - Vector3(0, 0.08, 0))
			rows.append(line); lay.append(on); below.append(low_)
		s.sheet(rows, "roof", false, lay); s.sheet(below, "under", true)
		for i in 6: s.quad(below[0][i], below[0][i + 1], rows[0][i + 1], rows[0][i], "cap")
		if not s.low:
			for i in int(long / 0.32):
				var x := ((i + 0.5) * 0.32 - long * 0.5); var u := x / (long * 0.5)
				s.tube(PackedVector3Array([Vector3(x, y + 0.02 + 0.14 * pow(absf(u), 4.0), deep * 0.5 * k), Vector3(x, y + 0.20, deep * 0.27 * k), Vector3(x, y + 0.52, 0.02 * k)]), 0.045, "roof", 5)
	var crest := PackedVector3Array()
	for i in 7:
		var u := i / 3.0 - 1.0; crest.append(Vector3(u * long * 0.5, y + 0.57 + 0.12 * pow(absf(u), 3.0), 0))
	s.tube(crest, 0.09, "ridge", 6); s.cushion(Vector2(long * 0.94, deep * 0.86), Vector3(0, y + 0.30, 0), s.snow * 0.46)


static func _gate_roofed(s, size: Vector3, _r, look) -> void:
	var top := 3.4
	for k in [-1.0, 1.0]:
		s.stand(Vector3(0.24, top, 0.24), Vector3(k * size.x * 0.5, 0, 0), "post"); s.stand(Vector3(0.40, 0.22, 0.40), Vector3(k * size.x * 0.5, 0, 0), "trim_stone"); s.solid(Vector3(0.24, top, 0.24), Vector3(k * size.x * 0.5, top * 0.5, 0))
		var was: Transform3D = s.at
		s.at = was * Transform3D(Basis(Vector3.UP, k * -1.25 + (PI if k > 0 else 0.0)), Vector3(k * (size.x * 0.5 - 0.12), 0.06, -0.06))
		s.stand(Vector3(size.x * 0.44, top - 0.62, 0.07), Vector3(size.x * 0.22, 0, 0), "door")
		if not s.low:
			for y in 4:
				for x in 3: s.turned(PackedVector2Array([Vector2(0.03, -0.055), Vector2(0.03, 0.055)]), Vector3(size.x * (0.09 + x * 0.13), 0.4 + y * 0.45, 0), "gold", 6)
		s.at = was
	s.beam(Vector3(-size.x * 0.5 - 0.3, top - 0.14, 0), Vector3(size.x * 0.5 + 0.3, top - 0.14, 0), 0.2, 0.26, "trim"); s.beam(Vector3(-size.x * 0.5, top - 0.50, 0), Vector3(size.x * 0.5, top - 0.50, 0), 0.14, 0.18, "trim2")
	_little_roof(s, size.x + 1.5, 1.5, top)
	for k in [-1.0, 1.0]:
		var was: Transform3D = s.at
		s.at = was * Transform3D(Basis.IDENTITY, Vector3(k * (size.x * 0.5 + 0.35), top + 0.02, 0.62)); _hanging_round_lantern(s, Vector3.ONE, null, look); s.at = was


## A round way through a white wall.
static func _gate_moon_gate(s, size: Vector3, _r, _look) -> void:
	var tall := 3.25; var wide := size.x + 0.7; var big := size.x * 0.5 - 0.05; var mid := Vector3(0, big * 0.86, 0); var n := 10 if s.low else 26
	for k in n:                                                         # the wall round the hole, both faces and the rim
		var a := TAU * k / n - PI * 0.5; var b := TAU * (k + 1) / n - PI * 0.5
		var u := Vector3(cos(a), sin(a), 0); var v := Vector3(cos(b), sin(b), 0)
		var p := mid + u * big; var q := mid + v * big; p.y = maxf(p.y, 0.02); q.y = maxf(q.y, 0.02)
		var far_ := func(o: Vector3) -> Vector3:
			var t := minf(wide * 0.5 / maxf(absf(o.x), 0.001), (tall - mid.y) / maxf(o.y, 0.001) if o.y > 0.0 else mid.y / maxf(-o.y, 0.001)); return mid + o * t
		var pp: Vector3 = far_.call(u); var qq: Vector3 = far_.call(v)
		for z in [0.16, -0.16]:
			var o := Vector3(0, 0, z)
			if z > 0: s.quad(p + o, pp + o, qq + o, q + o, "wall")
			else: s.quad(pp + o, p + o, q + o, qq + o, "wall")
		s.beam(p, q, 0.44, 0.12, "trim_stone")
	for k in [-1.0, 1.0]:
		s.box(Vector3(0.02, tall, 0.32), Vector3(k * wide * 0.5, tall * 0.5, 0), "wall"); s.solid(Vector3(0.5, tall, 0.32), Vector3(k * (wide * 0.5 - 0.1), tall * 0.5, 0))
	s.box(Vector3(wide, 0.02, 0.32), Vector3(0, tall, 0), "wall")
	_little_roof(s, wide + 0.5, 1.0, tall)


# ------------------------------------------------------------------ crops: a bed [size.x] by [size.z], in rows

static func _rows(s, size: Vector3, r, many: int, gap: float, each: Callable) -> void:
	var white: bool = s.snow > 0.3
	for j in many:
		var z := ((j + 0.5) / many - 0.5) * size.z
		var ridge := PackedVector3Array()
		for i in 5: ridge.append(Vector3((i / 4.0 - 0.5) * size.x, -0.03 + r.randf_range(-0.015, 0.015), z))
		s.tube(ridge, PackedFloat32Array([0.05, 0.15, 0.16, 0.15, 0.05]), "earth", 6)
		if white and not s.low:
			for i in int(size.x / 0.5):
				if r.randf() < 0.65: s.cushion(Vector2(r.randf_range(0.25, 0.5), 0.26), Vector3((i + 0.5) * 0.5 - size.x * 0.5, 0.05, z), s.snow * 0.13)
		var x := -size.x * 0.5 + gap * 0.5
		while x < size.x * 0.5:
			if r.randf() < 0.9: each.call(Vector3(x + r.randf_range(-0.04, 0.04), 0.08, z + r.randf_range(-0.03, 0.03)), r.randf_range(0.8, 1.2))
			x += gap * (2.0 if s.low else 1.0)


static func _crop_cabbages(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 3, 0.42, func(at: Vector3, b: float):
		s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.13, 0.05), Vector2(0.135, 0.12), Vector2(0.07, 0.19), Vector2(0, 0.20)]), at, "leaf2", 8)
		for k in (0 if s.low else 7):
			var a := TAU * k / 7.0 + b; s.leaf(at + Vector3(sin(a), 0.1, cos(a)) * 0.08, at + Vector3(sin(a) * 0.24, 0.12, cos(a) * 0.24) * b, 0.17, "leaf" if k % 2 else "leaf2"))


static func _crop_carrots(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 4, 0.24, func(at: Vector3, b: float):
		s.turned(PackedVector2Array([Vector2(0.03, -0.05), Vector2(0.042, 0.02), Vector2(0.03, 0.045), Vector2(0, 0.05)]), at, "honey_lit", 6)
		for k in (2 if s.low else 6):
			var a := TAU * k / 6.0 + b; s.leaf(at + Vector3(0, 0.03, 0), at + Vector3(sin(a) * 0.12, 0.24 * b, cos(a) * 0.12), 0.05, "leaf"))


static func _crop_leeks(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 4, 0.20, func(at: Vector3, b: float):
		s.post(at, 0.15, 0.022, "cream", 5)
		for k in (2 if s.low else 4):
			var a := PI * k + 0.3; var out := Vector3(sin(a), 0, cos(a)) * (0.06 + 0.03 * k)
			s.leaf(at + Vector3(0, 0.12, 0), at + out + Vector3(0, (0.42 - 0.05 * k) * b, 0), 0.05, "leaf2" if k % 2 else "leaf"))


static func _crop_pumpkins(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 2, 0.62, func(at: Vector3, b: float):
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, b * 9.0).scaled(Vector3.ONE * b), at + Vector3(0, -0.04, 0))
		for k in (1 if s.low else 7):
			var a := TAU * k / 7.0; s.turned(PackedVector2Array([Vector2(0.0, 0), Vector2(0.09, 0.05), Vector2(0.105, 0.14), Vector2(0.07, 0.23), Vector2(0, 0.25)]) if not s.low else PackedVector2Array([Vector2(0.1, 0), Vector2(0.21, 0.12), Vector2(0, 0.25)]), Vector3(sin(a), 0, cos(a)) * (0.10 if not s.low else 0.0), "honey", 7)
		if not s.low:
			s.tube(PackedVector3Array([Vector3(0, 0.21, 0), Vector3(0.02, 0.29, 0.01), Vector3(0.07, 0.33, 0.02)]), PackedFloat32Array([0.03, 0.022, 0.016]), "leaf", 5)
			for k in 4: var a := TAU * k / 4.0 + 0.4; s.leaf(Vector3(sin(a), 0, cos(a)) * 0.22, Vector3(sin(a) * 0.46, 0.10, cos(a) * 0.46), 0.22, "leaf")
		s.at = was)


static func _crop_bean_poles(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 1, 0.55, func(at: Vector3, b: float):
		var top := at + Vector3(0, 1.55 * b, 0)
		for k in [-1.0, 1.0]:
			var foot := at + Vector3(0, -0.1, k * 0.34); s.beam(foot, top + (top - foot).normalized() * 0.2, 0.026, 0.026, "bamboo")
			for j in (3 if s.low else 14):
				var q := foot.lerp(top, r.randf_range(0.1, 1.0)); var a: float = r.randf() * TAU
				s.leaf(q, q + Vector3(sin(a) * 0.15, r.randf_range(-0.08, 0.05), cos(a) * 0.15), 0.12 if not s.low else 0.3, "leaf" if j % 3 else "leaf2")
				if j % 4 == 0 and not s.low: s.leaf(q, q + Vector3(0.02, -0.17, 0.02), 0.022, "leaf2"))
	s.beam(Vector3(-size.x * 0.5, 1.52, 0), Vector3(size.x * 0.5, 1.52, 0), 0.03, 0.03, "bamboo"); s.cushion(Vector2(size.x * 0.9, 0.10), Vector3(0, 1.54, 0), s.snow * 0.12)


static func _crop_tea_bushes(s, size: Vector3, r, _look) -> void:
	for j in 2:
		var z := (j - 0.5) * size.z * 0.55; var n := maxi(2, int(size.x / 0.55))
		for i in n:
			var at := Vector3(((i + 0.5) / n - 0.5) * size.x, 0, z + r.randf_range(-0.05, 0.05)); var b: float = r.randf_range(0.9, 1.15)
			s.turned(PackedVector2Array([Vector2(0.14, 0), Vector2(0.32, 0.16), Vector2(0.34, 0.34), Vector2(0.22, 0.48), Vector2(0, 0.52)]), at, "leaf", 8)
			for k in (0 if s.low else 34):
				var a: float = r.randf() * TAU; var up: float = r.randf_range(0.1, 1.0); var q := at + Vector3(sin(a) * 0.33 * sqrt(1.0 - up * up * 0.8), up * 0.50, cos(a) * 0.33 * sqrt(1.0 - up * up * 0.8)) * b
				s.leaf(q, q + Vector3(sin(a) * 0.08, 0.10, cos(a) * 0.08), 0.06, "leaf2" if up > 0.6 else "leaf")
			s.cushion(Vector2(0.5, 0.5), at + Vector3(0, 0.44, 0), s.snow * 0.22 * b)


## Melons with honey in. They split when they're ready.
static func _crop_honey_melons(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 2, 0.55, func(at: Vector3, b: float):
		var big := 0.17 * b
		s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.75, 0.25) * big, Vector2(1.0, 0.85) * big, Vector2(0.8, 1.45) * big, Vector2(0, 1.75) * big]), at + Vector3(0, -0.05, 0), "green_glass", 10)
		if b > 1.0:
			s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.115, 0.012), Vector2(0.07, 0.05), Vector2(0, 0.06)]), at + Vector3(0, big * 1.62 - 0.05, 0), "honey_lit", 8)
			if not s.low: s.tube(PackedVector3Array([at + Vector3(0.06, big * 1.7 - 0.05, 0.05), at + Vector3(0.12, big * 1.1, 0.12), at + Vector3(0.13, 0.02, 0.14)]), PackedFloat32Array([0.02, 0.022, 0.035]), "honey_lit", 5)
		for k in (0 if s.low else 4):
			var a := TAU * k / 4.0 + b * 3.0; s.leaf(at + Vector3(sin(a), 0, cos(a)) * 0.16, at + Vector3(sin(a) * 0.40, 0.11, cos(a) * 0.40), 0.18, "leaf"))


static func _crop_clover(s, size: Vector3, r, look) -> void:
	for k in (24 if s.low else int(size.x * size.z * 60.0)):
		var at := Vector3(r.randf_range(-0.5, 0.5) * size.x, 0.02, r.randf_range(-0.5, 0.5) * size.z); var a: float = r.randf() * TAU; var tall: float = r.randf_range(0.10, 0.24)
		for j in (1 if s.low else 3):
			var b := a + j * 2.09; s.leaf(at + Vector3(0, tall * 0.7, 0), at + Vector3(sin(b) * 0.09, tall, cos(b) * 0.09), 0.09 if not s.low else 0.4, "leaf2" if k % 3 else "leaf")
		if k % 7 == 0 and not s.low:
			s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.015), Vector2(0.028, 0.04), Vector2(0, 0.055)]), at + Vector3(0, tall + 0.02, 0), look.get("bloom", "flower"), 6)


static func _crop_chilli_plants(s, size: Vector3, r, _look) -> void:
	_rows(s, size, r, 3, 0.40, func(at: Vector3, b: float):
		for k in (3 if s.low else 12):
			var a: float = r.randf() * TAU; var q := at + Vector3(sin(a) * 0.13, r.randf_range(0.12, 0.40) * b, cos(a) * 0.13)
			s.leaf(at + Vector3(0, 0.1, 0), q, 0.08 if not s.low else 0.2, "leaf")
			if k % 2 == 0: s.leaf(q, q + Vector3(sin(a) * 0.03, -0.12, cos(a) * 0.03), 0.032, "chilli"))


# ------------------------------------------------------------------ what's kept out the back

static func _backyard_beehives(s, size: Vector3, r, _look) -> void:
	s.box(Vector3(minf(size.x, 2.2), 0.07, 0.6), Vector3(0, 0.42, 0), "wood")
	for k in [-1.0, 1.0]:
		s.stand(Vector3(0.10, 0.40, 0.5), Vector3(k * minf(size.x, 2.2) * 0.4, 0, 0), "wood")
	for k in 3:
		var at := Vector3((k - 1) * 0.66, 0.455, 0); var b: float = r.randf_range(0.9, 1.12)
		if s.low:
			s.turned(PackedVector2Array([Vector2(0.27, 0), Vector2(0.24, 0.3), Vector2(0, 0.52)]), at, "straw", 7)
			continue
		for j in 7:                                                    # coils of straw
			var y := j * 0.075 * b; var big := 0.26 * sqrt(maxf(0.02, 1.0 - pow(j / 7.0, 2.2))) * b
			s.turned(PackedVector2Array([Vector2(big - 0.03, y), Vector2(big + 0.012, y + 0.037), Vector2(big - 0.03, y + 0.075)]), at, "straw", 14)
		s.turned(PackedVector2Array([Vector2(0.05, 0.5), Vector2(0.03, 0.56), Vector2(0, 0.57)]), at, "straw", 8); s.box(Vector3(0.12, 0.07, 0.05), at + Vector3(0, 0.06, 0.25 * b), "dark")
		s.tube(PackedVector3Array([at + Vector3(0.03, 0.05, 0.27), at + Vector3(0.05, -0.03, 0.31), at + Vector3(0.05, -0.20, 0.31), at + Vector3(0.05, -0.30, 0.31)]), PackedFloat32Array([0.03, 0.03, 0.02, 0.032]), "honey_lit", 6)
		s.cushion(Vector2(0.36, 0.36), at + Vector3(0, 0.46 * b, 0), s.snow * 0.26)
	s.solid(Vector3(minf(size.x, 2.2), 1.0, 0.6), Vector3(0, 0.5, 0)); s.socket("bees", Vector3(0, 1.1, 0.3))


## Four-legged long johns, a saddle blanket, and one very long scarf.
static func _backyard_washing_line(s, size: Vector3, r, _look) -> void:
	var long := minf(size.x, 2.8); var top := 1.75; var line := PackedVector3Array()
	for k in [-0.5, 0.5]:
		s.post(Vector3(k * long, -0.1, 0), top + 0.2, 0.045, "wood", 7)
	for i in 9:
		var u := i / 4.0 - 1.0; line.append(Vector3(u * long * 0.5, top - 0.13 * (1.0 - u * u), 0))
	s.tube(line, 0.010, "straw", 4)
	var y := top - 0.13
	var c: String = ["red_paint", "cream", "blue_paint"][r.randi() % 3]
	s.box(Vector3(0.80, 0.26, 0.035), Vector3(-long * 0.20, y - 0.13, 0), c)
	for x in [-0.36, -0.22, 0.22, 0.36]:                                 # (count them)
		s.box(Vector3(0.12, 0.42, 0.035), Vector3(-long * 0.20 + x, y - 0.44, 0.0), c, Basis(Vector3.BACK, x * 0.16))
		if not s.low: s.box(Vector3(0.13, 0.05, 0.042), Vector3(-long * 0.20 + x * 1.08, y - 0.64, 0), "cream" if c != "cream" else "red_paint")
	s.box(Vector3(0.44, 0.50, 0.03), Vector3(long * 0.19, y - 0.25, 0), "gold")
	if not s.low:
		for k in 3: s.box(Vector3(0.445, 0.05, 0.036), Vector3(long * 0.19, y - 0.12 - k * 0.13, 0), ["red_paint", "blue_paint", "red_paint"][k])
		s.box(Vector3(0.12, 1.0, 0.03), Vector3(long * 0.38, y - 0.46, 0), "pink_paint")
		for k in 6: s.box(Vector3(0.125, 0.06, 0.036), Vector3(long * 0.38, y - 0.10 - k * 0.15, 0), "cream")
		for x in [-0.44, 0.02, 0.10, 0.31, 0.42]: s.box(Vector3(0.025, 0.09, 0.05), Vector3(long * x, y + 0.03, 0), "wood")


## It's meant to be a wolf. Nobody's fooled.
static func _backyard_scarecrow(s, _size: Vector3, r, _look) -> void:
	s.post(Vector3(0, -0.1, 0), 1.75, 0.045, "wood", 7); s.beam(Vector3(-0.62, 1.22, 0), Vector3(0.62, 1.26, 0), 0.06, 0.06, "wood")
	s.turned(PackedVector2Array([Vector2(0.30, 0.62), Vector2(0.24, 0.9), Vector2(0.20, 1.24), Vector2(0.08, 1.34)]), Vector3.ZERO, "cloth", 10)
	for k in [-1.0, 1.0]:
		s.tube(PackedVector3Array([Vector3(k * 0.16, 1.24, 0), Vector3(k * 0.52, 1.24, 0)]), PackedFloat32Array([0.11, 0.13]), "cloth", 7); _hay(s, Vector3(k * 0.60, 1.24, 0), 0.14, r, 18)
		s.turned(PackedVector2Array([Vector2(0.085, 0), Vector2(0.05, 0.12), Vector2(0, 0.22)]), Vector3(k * 0.12, 1.66, -0.02), "wool", 6)
		if not s.low: s.turned(PackedVector2Array([Vector2(0.042, 0), Vector2(0.03, 0.012), Vector2(0, 0.012)]), Vector3(k * 0.075, 1.58, 0.185), "dark", 8)
	s.turned(PackedVector2Array([Vector2(0.06, 0), Vector2(0.19, 0.08), Vector2(0.20, 0.24), Vector2(0.10, 0.36), Vector2(0, 0.38)]), Vector3(0, 1.36, 0), "wool", 10)
	s.tube(PackedVector3Array([Vector3(0, 1.49, 0.12), Vector3(0, 1.47, 0.40)]), PackedFloat32Array([0.10, 0.06]), "wool", 8); s.box(Vector3(0.07, 0.05, 0.05), Vector3(0, 1.50, 0.42), "dark")
	_hay(s, Vector3(0, 0.62, 0), 0.4, r, 30); s.cushion(Vector2(0.3, 0.3), Vector3(0, 1.72, 0), s.snow * 0.18); s.solid(Vector3(0.4, 1.6, 0.4), Vector3(0, 0.8, 0))


static func _backyard_hay_bales(s, _size: Vector3, r, _look) -> void:
	for q in [[-0.46, 0.0, 0.1], [0.50, 0.0, -0.12], [0.02, 0.46, 0.25]]:
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], q[1], 0))
		s.stand(Vector3(0.92, 0.46, 0.52), Vector3.ZERO, "hay")
		for x in [-0.22, 0.22]: s.box(Vector3(0.025, 0.475, 0.535), Vector3(x, 0.23, 0), "red_paint")
		_hay(s, Vector3(0, 0.44, 0.0), 0.85, r, 26); _hay(s, Vector3(0, 0.12, 0.24), 0.85, r, 20)
		s.springy(Vector3(0.98, 0.5, 0.6), Vector3(0, 0.5, 0), 0.55, "hay", Color("c79c48")); s.cushion(Vector2(0.86, 0.48), Vector3(0, 0.46, 0), s.snow * (0.3 if q[1] > 0.1 else 0.12)); s.at = was
	s.solid(Vector3(1.9, 0.7, 0.6), Vector3(0, 0.35, 0))


## Big enough for a goat and a llama.
static func _backyard_hot_tub(s, _size: Vector3, r, _look) -> void:
	var big := 0.82; var n := 10 if s.low else 22
	for k in n:
		var a := TAU * k / n; s.box(Vector3(TAU * big / n * 0.98, 0.72, 0.07), Vector3(sin(a) * big, 0.36, cos(a) * big), "door", Basis(Vector3.UP, a))
	for y in [0.16, 0.56]:
		s.turned(PackedVector2Array([Vector2(big + 0.045, y - 0.03), Vector2(big + 0.055, y), Vector2(big + 0.045, y + 0.03)]), Vector3.ZERO, "bronze", n)
	s.turned(PackedVector2Array([Vector2(big, 0), Vector2(0, 0.01)]), Vector3(0, 0.60, 0), "ice", n); s.solid(Vector3(1.6, 0.72, 1.6), Vector3(0, 0.36, 0)); s.socket("steam", Vector3(0, 0.8, 0))
	s.box(Vector3(0.7, 0.22, 0.36), Vector3(0, 0.11, big + 0.24), "wood")
	if not s.low:
		s.turned(PackedVector2Array([Vector2(0, -0.02), Vector2(0.06, 0.0), Vector2(0.07, 0.04), Vector2(0.03, 0.08), Vector2(0, 0.08)]), Vector3(0.25, 0.63, 0.1), "honey_lit", 9)                 # (a duck. Rubber.)
		s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0.02), Vector2(0.034, 0.055), Vector2(0, 0.075)]), Vector3(0.25, 0.69, 0.14), "honey_lit", 8); s.leaf(Vector3(0.25, 0.725, 0.17), Vector3(0.25, 0.72, 0.215), 0.035, "red_paint")
		s.box(Vector3(0.40, 0.03, 0.24), Vector3(-0.45, 0.735, 0.68), "pink_paint", Basis(Vector3.UP, 0.6))


static func _backyard_well(s, _size: Vector3, _r, _look) -> void:
	s.prism(8, 0.62, 0.0, 0.66, "stone"); s.prism(8, 0.70, 0.62, 0.74, "trim_stone"); s.turned(PackedVector2Array([Vector2(0.46, 0), Vector2(0, 0.0)]), Vector3(0, 0.745, 0), "dark", 10); s.solid(Vector3(1.2, 0.74, 1.2), Vector3(0, 0.37, 0))
	for k in [-1.0, 1.0]: s.stand(Vector3(0.11, 1.95, 0.11), Vector3(k * 0.58, 0, 0), "wood")
	var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.55, 1.42, 0)); s.turned(PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 1.1)]), Vector3.ZERO, "wood", 8); s.at = was
	if not s.low:
		s.tube(PackedVector3Array([Vector3(0.62, 1.42, 0), Vector3(0.74, 1.42, 0), Vector3(0.74, 1.10, 0.0), Vector3(0.90, 1.10, 0)]), 0.028, "bronze", 5)      # (you turn it with your teeth)
		s.box(Vector3(0.02, 0.42, 0.02), Vector3(0.1, 1.18, 0), "straw"); s.turned(PackedVector2Array([Vector2(0.11, 0), Vector2(0.15, 0.24), Vector2(0.13, 0.24), Vector2(0.12, 0.2), Vector2(0, 0.2)]), Vector3(0.1, 0.76, 0), "door", 11)
	_little_roof(s, 1.8, 1.3, 1.95)


## Boxes for whoever roosts, with a ramp up.
static func _backyard_roost(s, _size: Vector3, r, _look) -> void:
	for x in [-0.6, 0.6]:
		for z in [-0.35, 0.35]: s.stand(Vector3(0.09, 0.62, 0.09), Vector3(x, 0, z), "wood")
	s.stand(Vector3(1.4, 0.82, 0.86), Vector3(0, 0.60, 0), "door"); s.solid(Vector3(1.4, 1.5, 0.9), Vector3(0, 0.75, 0))
	for k in 3:
		s.box(Vector3(0.30, 0.38, 0.03), Vector3((k - 1) * 0.43, 0.92, 0.43), "dark"); s.box(Vector3(0.34, 0.05, 0.10), Vector3((k - 1) * 0.43, 0.72, 0.46), "wood"); _hay(s, Vector3((k - 1) * 0.43, 0.78, 0.42), 0.24, r, 12)
	s.beam(Vector3(0, 0.02, 1.2), Vector3(0, 0.66, 0.48), 0.32, 0.04, "wood")
	for k in (0 if s.low else 6): s.box(Vector3(0.32, 0.03, 0.04), Vector3(0, 0.10 + k * 0.095, 1.14 - k * 0.108), "wood")
	_little_roof(s, 1.75, 1.35, 1.40)


static func _backyard_mushroom_logs(s, _size: Vector3, r, _look) -> void:
	for k in 5:
		var x := (k - 2) * 0.42; var foot := Vector3(x, 0, 0.42 if k % 2 else -0.42); var top := Vector3(x + 0.03, 1.02, 0.0)
		s.tube(PackedVector3Array([foot, foot.lerp(top, 0.5), top + (top - foot) * 0.16]), 0.10, "bark", 8)
		for j in (1 if s.low else 7):
			var at := foot.lerp(top, r.randf_range(0.15, 1.0)) + Vector3(r.randf_range(-0.06, 0.06), 0.03, signf(foot.z) * 0.11); var b: float = r.randf_range(0.7, 1.3)
			s.turned(PackedVector2Array([Vector2(0.02, 0), Vector2(0.022, 0.04), Vector2(0.075, 0.045), Vector2(0.06, 0.085), Vector2(0, 0.10)]), at, "jar" if j % 3 else "honey", 8)
		s.cushion(Vector2(0.18, 0.30), top, s.snow * 0.2)
	s.beam(Vector3(-1.05, 0.98, 0), Vector3(1.05, 0.98, 0), 0.06, 0.06, "wood"); s.solid(Vector3(2.0, 1.0, 0.7), Vector3(0, 0.5, 0))


# ------------------------------------------------------------------ between buildings: [size] is the length, how much higher the far end is, and the width

static func _deck(s, size: Vector3, arch: float, boards: String) -> Callable:
	var at := func(u: float) -> Vector3: return Vector3((u - 0.5) * size.x, (u - 0.5) * size.y + arch * 4.0 * u * (1.0 - u), 0)
	var n := maxi(3, int(size.x / (0.9 if s.low else 0.24)))
	for i in n:
		var p: Vector3 = at.call(float(i) / n); var q: Vector3 = at.call((i + 1.0) / n); var tilt := atan2(q.y - p.y, q.x - p.x)
		s.box(Vector3(size.x / n * 0.95, 0.06, size.z), (p + q) * 0.5 - Vector3(0, 0.03, 0), boards, Basis(Vector3.BACK, tilt))
	var m := maxi(2, int(size.x / 1.6))
	for i in m:
		var p: Vector3 = at.call(float(i) / m); var q: Vector3 = at.call((i + 1.0) / m); s.ramp(p, q + (q - p) * 0.04, size.z)
		var was: Transform3D = s.at
		s.at = was * Transform3D(Basis(Vector3.BACK, atan2(q.y - p.y, q.x - p.x)), (p + q) * 0.5)
		for k in [-1.0, 1.0]: s.solid(Vector3(p.distance_to(q), 0.95, 0.10), Vector3(0, 0.46, k * size.z * 0.5))
		s.at = was
	return at


static func _bridge_arched(s, size: Vector3, r, look) -> void:
	var at := _deck(s, size, 0.12 + size.x * 0.035, "floor"); var n := maxi(1, roundi(size.x / 1.5)); var white: float = s.snow
	for k in [-1.0, 1.0]:
		for i in (3 if s.low else 9):
			var m := 3.0 if s.low else 9.0; var p: Vector3 = at.call(i / m); var q: Vector3 = at.call((i + 1) / m); var z := Vector3(0, 0, k * size.z * 0.5)
			s.beam(p + z - Vector3(0, 0.15, 0), q + z - Vector3(0, 0.15, 0), 0.13, 0.26, "post"); s.beam(p + z + Vector3(0, 0.88, 0), q + z + Vector3(0, 0.88, 0), 0.08, 0.08, "post")
			if not s.low: s.beam(p + z + Vector3(0, 0.45, 0), q + z + Vector3(0, 0.45, 0), 0.045, 0.045, "wood")
		for i in n + 1:
			var p: Vector3 = at.call(float(i) / n) + Vector3(0, 0, k * size.z * 0.5)
			s.stand(Vector3(0.12, 1.05, 0.12), p, "post"); s.turned(PackedVector2Array([Vector2(0.05, 0), Vector2(0.085, 0.05), Vector2(0.06, 0.11), Vector2(0, 0.17)]), p + Vector3(0, 1.05, 0), "gold", 8); s.cushion(Vector2(0.15, 0.15), p + Vector3(0, 1.12, 0), white * 0.1)
		for e in [-1.0, 1.0]:                                        # held up from the wall below
			s.beam(Vector3(e * size.x * 0.5, e * size.y * 0.5 - 1.15, k * size.z * 0.36), Vector3(e * (size.x * 0.5 - minf(1.1, size.x * 0.4)), e * size.y * 0.42 - 0.12, k * size.z * 0.36), 0.12, 0.14, "wood")
	for i in (0 if s.low else maxi(1, n - 1)):                       # lanterns underneath, for whoever's in the street
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, at.call((i + 1.0) / n if n > 1 else 0.5) - Vector3(0, 0.25, 0)); _hanging_round_lantern(s, Vector3.ONE, r, look); s.at = was


static func _bridge_covered(s, size: Vector3, r, look) -> void:
	_bridge_arched(s, size, r, look)
	var arch := 0.12 + size.x * 0.035; var n := maxi(1, roundi(size.x / 2.2)); var top := 2.85 + arch; var was: Transform3D = s.at
	s.at = was * Transform3D(Basis(Vector3.BACK, atan2(size.y, size.x)), Vector3.ZERO)
	for k in [-1.0, 1.0]:
		for i in n + 1:
			var x := (float(i) / n - 0.5) * (size.x - 0.2); s.stand(Vector3(0.14, top, 0.14), Vector3(x, 0, k * size.z * 0.5), "post")
		s.beam(Vector3(-size.x * 0.5, top - 0.10, k * size.z * 0.5), Vector3(size.x * 0.5, top - 0.10, k * size.z * 0.5), 0.12, 0.2, "trim")
		for i in (0 if s.low else n):                                 # fretwork under the beam, and a cloth or two
			var x := ((i + 0.5) / n - 0.5) * (size.x - 0.2); var w := (size.x - 0.2) / n - 0.16
			for y in [0.27, 0.45]: s.box(Vector3(w, 0.035, 0.04), Vector3(x, top - y, k * size.z * 0.5), "trim2")
			for j in 7: s.box(Vector3(0.03, 0.2, 0.04), Vector3(x + (j / 6.0 - 0.5) * w, top - 0.36, k * size.z * 0.5), "trim2")
			if r.randf() < 0.4: s.box(Vector3(w * 0.9, 0.55, 0.03), Vector3(x, top - 0.74, k * size.z * 0.5), "cloth")
	_little_roof(s, size.x + 0.5, size.z + 1.1, top)
	s.at = was


## Balconies close enough to step across: a few boards.
static func _bridge_plank(s, size: Vector3, _r, _look) -> void:
	var long := size.x + 0.3; s.box(Vector3(long, 0.07, size.z), Vector3(0, -0.02, 0), "floor", Basis(Vector3.BACK, atan2(size.y, size.x))); s.ramp(Vector3(-long * 0.5, -size.y * 0.5, 0), Vector3(long * 0.5, size.y * 0.5, 0), size.z)
	for k in [-1.0, 1.0]:
		s.beam(Vector3(-long * 0.5, -size.y * 0.5 + 0.86, k * size.z * 0.5), Vector3(long * 0.5, size.y * 0.5 + 0.86, k * size.z * 0.5), 0.07, 0.07, "wood"); s.solid(Vector3(long, 0.9, 0.08), Vector3(0, 0.45, k * size.z * 0.5))


static func _bridge_rope(s, size: Vector3, r, _look) -> void:
	var sag := -(0.10 + size.x * 0.055); var at := _deck(s, size, sag, "wood"); var n := 5 if s.low else maxi(6, int(size.x / 0.6))
	for k in [-1.0, 1.0]:
		var z := Vector3(0, 0, k * size.z * 0.5)
		for y in [0.02, 0.98]:
			var line := PackedVector3Array()
			for i in n + 1: line.append(at.call(float(i) / n) + z + Vector3(0, y, 0))
			s.tube(line, 0.035, "rope", 5)
		for i in range(1, n):
			var p: Vector3 = at.call(float(i) / n) + z; s.tube(PackedVector3Array([p, p + Vector3(0, 0.98, 0)]), 0.018, "rope", 4)
			if not s.low and r.randf() < 0.4:                            # an end left dangling
				s.tube(PackedVector3Array([p, p + Vector3(0.02, -0.25, k * 0.03), p + Vector3(-0.02, -r.randf_range(0.4, 0.9), k * 0.04)]), 0.014, "rope", 4)
		for e in [-1.0, 1.0]: s.stand(Vector3(0.16, 1.35, 0.16), Vector3(e * size.x * 0.5, e * size.y * 0.5 - 0.1, k * size.z * 0.5), "post")


# ------------------------------------------------------------------ strung up: [size] is the length, how far it sags, how much higher the far end is

static func _line(s, size: Vector3, thick: float, finish := "rope") -> Callable:
	var at := func(u: float) -> Vector3: return Vector3((u - 0.5) * size.x, (u - 0.5) * size.z - size.y * 4.0 * u * (1.0 - u), 0)
	var n := 5 if s.low else maxi(8, int(size.x / 0.5)); var line := PackedVector3Array()
	for i in n + 1: line.append(at.call(float(i) / n))
	for i in n:
		s.hang(line[i].y, 2.0 * (float(i) + 0.5) / n * (1.0 - (float(i) + 0.5) / n), 0.01)
		s.tube(PackedVector3Array([line[i], line[i + 1]]), thick, finish, 4)
	return at


static func _give(s, at: Vector3, u: float, more := 0.5) -> void:
	s.hang(at.y, 2.0 * u * (1.0 - u), more)


static func _strung_lanterns(s, size: Vector3, r, look) -> void:
	var at := _line(s, size, 0.014); var n := maxi(1, int(size.x / (0.85 if look.get("short", false) else 1.15))); var was: Transform3D = s.at
	for i in n:
		var u := (i + 0.5) / n; var p: Vector3 = at.call(u); _give(s, p, u, 0.4); var b: float = r.randf_range(0.5, 0.72) if i % 3 else r.randf_range(0.75, 0.95)
		s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * b), p)
		s.loosen("lantern"); _hanging_round_lantern(s, Vector3.ONE, r, look.merged({"lantern": "red_lantern" if (i + r.randi() % 2) % 3 else "lantern"}, true)); s.fixed()
	s.at = was


## Bells, big and small, and now and then a cow's. (Only where somebody asks for them: wind_bell.gd.)
static func _strung_bells(s, size: Vector3, r, look) -> void:
	var at := _line(s, size, 0.013); var n := maxi(2, int(size.x / (1.5 if s.low else 0.72))); var was: Transform3D = s.at
	for i in n:
		var u := (i + 0.5) / n; var p: Vector3 = at.call(u); _give(s, p, u, 0.5); var b: float = r.randf_range(0.85, 1.25) if i % 4 else r.randf_range(1.6, 2.0); s.at = was * Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * b), p); s.loosen("wood", {"rings": "bell"})
		if i % 5 == 2:                                        # (somebody's grandmother's)
			s.box(Vector3(0.02, 0.10, 0.02), Vector3(0, -0.05, 0), "rope"); s.turned(PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.104, 0.012), Vector2(0.066, 0.17), Vector2(0.045, 0.20), Vector2(0, 0.205)]), Vector3(0, -0.30, 0), "bronze", 5 if s.low else 8); s.box(Vector3(0.014, 0.10, 0.014), Vector3(0, -0.32, 0), "dark")
		else: _hanging_bell(s, Vector3.ONE, r, look)
		s.fixed()
	s.at = was


static func _strung_flags(s, size: Vector3, r, look) -> void:
	var at := _line(s, size, 0.010); var n := maxi(2, int(size.x / (0.9 if s.low else 0.36))); var from: int = r.randi() % 5
	for i in n:
		var u := (i + 0.5) / n; var p: Vector3 = at.call(u); _give(s, p, u, 0.7); var w := size.x / n * 0.42; var long: float = r.randf_range(0.30, 0.38)
		var c: String = ["cloth", "straw", "cloth_blue", "pink_paint", "cloth_green"][(i + from) % 5]
		for k in [1.0, -1.0]:
			s.tri(p + Vector3(-w * k, 0, 0.004 * k), p + Vector3(0, -long, 0.03 + 0.004 * k), p + Vector3(w * k, 0, 0.004 * k), c)


static func _strung_prayer_flags(s, size: Vector3, r, _look) -> void:
	var at := _line(s, size, 0.010); var n := maxi(2, int(size.x / (1.0 if s.low else 0.42)))
	for i in n:
		var u := (i + 0.5) / n; var p: Vector3 = at.call(u); _give(s, p, u, 0.8); var w := size.x / n * 0.88; var tall: float = r.randf_range(0.36, 0.44); var c: String = ["cloth_blue", "cream", "cloth", "cloth_green", "straw"][i % 5]
		s.box(Vector3(w, tall, 0.012), p + Vector3(0, -tall * 0.5, 0), c)
		if not s.low:                                                     # printed: a hoof, in a ring
			s.box(Vector3(w * 0.10, tall * 0.34, 0.016), p + Vector3(-w * 0.09, -tall * 0.5, 0), "dark"); s.box(Vector3(w * 0.10, tall * 0.34, 0.016), p + Vector3(w * 0.09, -tall * 0.5, 0), "dark")


## Lengths fresh out of the dye, hung to dry over the street.
static func _strung_cloths(s, size: Vector3, r, look) -> void:
	var at := _line(s, size, 0.022, "bamboo" if size.x < 4.0 else "rope"); var u := 0.08; var short := 0.45 if look.get("short", false) else 1.0; var i: int = r.randi() % 5
	while u < 0.9:
		var w: float = minf(r.randf_range(0.5, 0.95), size.x * 0.4); var mid := u + w * 0.5 / size.x
		if mid > 0.94: break
		var long: float = r.randf_range(0.9, 1.9) * short; var c: String = ["cloth", "cloth_blue", "straw", "cloth_green", "pink_paint", "cream"][i % 6]
		for side in [1.0, -1.0]:                                          # over the line, and down both sides
			var rows := []; var drop: float = long * (1.0 if side > 0 else r.randf_range(0.4, 0.95))
			for j in (3 if s.low else 7):
				var t := j / (2.0 if s.low else 6.0); var row := PackedVector3Array()
				for k in (3 if s.low else 7):
					var q := k / (2.0 if s.low else 6.0) - 0.5; row.append(at.call(mid + q * w / size.x) + Vector3(0, 0.03 - drop * (1.0 - t), side * (0.03 + 0.05 * sin(q * 14.0 + i) * (1.0 - t) + 0.05 * (1.0 - t))))
				rows.append(row)
			_give(s, at.call(mid), mid, 0.45); s.sheet(rows, c, side < 0.0); s.sheet(rows, c, side > 0.0)
		u += w / size.x + r.randf_range(0.02, 0.10); i += 1


## An old hawser with ends hanging off it: knots, bells, tassels, somebody's bucket.
static func _strung_ropes(s, size: Vector3, r, look) -> void:
	var at := _line(s, size, 0.035); var n := maxi(2, int(size.x / 0.55))
	for i in n:
		if s.low and i % 3: continue
		var u: float = (i + r.randf_range(0.25, 0.75)) / n; var p: Vector3 = at.call(u); var long: float = r.randf_range(0.35, 1.3) * (0.5 if look.get("short", false) else 1.0); _give(s, p, u, 0.55)
		var end := p + Vector3(r.randf_range(-0.05, 0.05), -long, 0)
		s.tube(PackedVector3Array([p, p.lerp(end, 0.5) + Vector3(0.015, 0, 0), end]), 0.017, "rope", 4)
		if s.low: continue
		s.turned(PackedVector2Array([Vector2(0, -0.04), Vector2(0.042, 0), Vector2(0, 0.04)]), p + Vector3(0, 0.0, 0), "rope", 6)
		match r.randi() % 5:
			0: s.turned(PackedVector2Array([Vector2(0.07, 0), Vector2(0.055, 0.08), Vector2(0.02, 0.12), Vector2(0, 0.12)]), end - Vector3(0, 0.10, 0), "gold", 9)
			1, 2:
				s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.015), Vector2(0.032, 0.05), Vector2(0, 0.07)]), end - Vector3(0, 0.05, 0), "gold", 7)
				for k in 9: var a := TAU * k / 9.0; s.leaf(end - Vector3(0, 0.03, 0), end + Vector3(sin(a) * 0.045, -0.27, cos(a) * 0.045), 0.022, "cloth")
			3:
				for k in 3: s.turned(PackedVector2Array([Vector2(0, -0.035), Vector2(0.036, 0), Vector2(0, 0.035)]), end + Vector3(0, k * 0.16, 0), "rope", 6)
			4: s.turned(PackedVector2Array([Vector2(0.075, 0), Vector2(0.10, 0.17), Vector2(0.085, 0.17), Vector2(0, 0.12)]), end - Vector3(0, 0.17, 0), "door", 9)


static func _strung_washing(s, size: Vector3, r, _look) -> void:
	var at := _line(s, size, 0.012); var u := 0.1
	while u < 0.86:
		var kind: int = r.randi() % 3; var w: float = [0.80, 0.5, 0.16][kind]; var mid := u + w * 0.5 / size.x
		if mid > 0.92: break
		var p: Vector3 = at.call(mid); _give(s, p, mid, 0.55); var c: String = ["cloth", "cream", "cloth_blue", "pink_paint", "cloth_green"][r.randi() % 5]
		match kind:
			0:                                                            # long johns, all four legs of them
				s.box(Vector3(0.78, 0.24, 0.03), p - Vector3(0, 0.14, 0), c)
				for x in [-0.34, -0.21, 0.21, 0.34]: s.box(Vector3(0.115, 0.38, 0.03), p + Vector3(x, -0.42, 0), c, Basis(Vector3.BACK, x * 0.2))
			1:
				s.box(Vector3(w, 0.55, 0.025), p - Vector3(0, 0.28, 0), c)
				for k in 3: s.box(Vector3(w + 0.004, 0.05, 0.03), p - Vector3(0, 0.14 + 0.14 * k, 0), "straw")
			2: s.box(Vector3(w, 1.05, 0.025), p - Vector3(0, 0.52, 0), c)
		u += w / size.x + r.randf_range(0.03, 0.08)


# ------------------------------------------------------------------ hung over a rail: the rail's [size] long, its top at [size.y], out is +Z

static func _drape_blanket(s, size: Vector3, r, _look) -> void:
	var w: float = minf(size.x * 0.8, r.randf_range(0.7, 1.2)); var c: String = ["cloth", "cloth_blue", "straw", "pink_paint", "cloth_green"][r.randi() % 5]; var long: float = r.randf_range(0.6, 0.95)
	s.hang(size.y, 0.0, 0.3); s.box(Vector3(w, long, 0.03), Vector3(0, size.y + 0.05 - long * 0.5, 0.10), c); s.box(Vector3(w, 0.03, 0.2), Vector3(0, size.y + 0.05, 0), c); s.box(Vector3(w, long * 0.4, 0.03), Vector3(0, size.y + 0.05 - long * 0.2, -0.10), c)
	for k in (0 if s.low else 3): s.box(Vector3(w + 0.004, 0.05, 0.036), Vector3(0, size.y - long * (0.25 + 0.27 * k), 0.10), "cream" if k % 2 else "dark")
	for k in (0 if s.low else 8): s.leaf(Vector3((k / 7.0 - 0.5) * w * 0.96, size.y + 0.05 - long, 0.10), Vector3((k / 7.0 - 0.5) * w * 0.96, size.y - 0.04 - long, 0.10), 0.02, "cream")


static func _drape_banner(s, size: Vector3, r, look) -> void:
	var w := minf(size.x * 0.6, 0.62); var long: float = r.randf_range(1.4, 2.1); var c: String = ["cloth", "cloth_blue", "cloth_green"][r.randi() % 3]
	s.box(Vector3(w + 0.12, 0.05, 0.05), Vector3(0, size.y, 0.12), "wood"); s.hang(size.y, 0.0, 0.35); s.box(Vector3(w, long, 0.02), Vector3(0, size.y - long * 0.5, 0.13), c)
	for k in [1.0, -1.0]: s.tri(Vector3(-w * 0.5 * k, size.y - long, 0.13), Vector3(0, size.y - long - 0.22, 0.13), Vector3(w * 0.5 * k, size.y - long, 0.13), c)
	if s.low: return
	for x in [-0.45, 0.45]: s.box(Vector3(0.03, long, 0.026), Vector3(x * w, size.y - long * 0.5, 0.13), "gold")
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(0, size.y - long * 0.45, 0.143))
	GOODS.picture(s, GOODS.TRADES[look.trade].sign if look.get("trade", "") != "" else "hoof", w * 0.8); s.at = was


static func _drape_rope_coil(s, size: Vector3, r, _look) -> void:
	for j in (1 if s.low else 4):
		var loop := PackedVector3Array(); var big: float = r.randf_range(0.17, 0.22)
		for k in 13: var a := TAU * k / 12.0; loop.append(Vector3(sin(a) * big * 0.7, size.y - big * 1.3 + cos(a) * big * 1.4, 0.10 + j * 0.03))
		s.tube(loop, 0.02 if not s.low else 0.05, "rope", 5)
	s.hang(size.y - 0.3, 0.0, 0.4); s.tube(PackedVector3Array([Vector3(0.1, size.y - 0.3, 0.12), Vector3(0.13, size.y - 0.9, 0.11), Vector3(0.10, size.y - 1.4, 0.12)]), 0.018, "rope", 4)


static func _hanging_rope_tassel(s, _size: Vector3, r, _look) -> void:
	var long: float = r.randf_range(0.5, 0.8); s.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, -long, 0)]), 0.018, "rope", 5)
	for k in (1 if s.low else 3): s.turned(PackedVector2Array([Vector2(0, -0.05), Vector2(0.055, 0), Vector2(0, 0.05)]), Vector3(0, -0.12 - k * long * 0.3, 0), "red_paint" if k % 2 else "gold", 7)
	for k in (4 if s.low else 14): var a := TAU * k / (4.0 if s.low else 14.0); s.leaf(Vector3(0, -long, 0), Vector3(sin(a) * 0.07, -long - 0.42, cos(a) * 0.07), 0.03 if not s.low else 0.08, "cloth")


static func _hanging_lantern_stack(s, _size: Vector3, r, look) -> void:
	var was: Transform3D = s.at
	for k in 3:
		s.at = was * Transform3D(Basis.from_scale(Vector3.ONE * [0.78, 0.66, 0.54][k]), Vector3(0, [0.0, -0.56, -1.04][k], 0)); _hanging_round_lantern(s, Vector3.ONE, r, look)
	s.at = was


# ------------------------------------------------------------------ indoors: about [size.x] by [size.z] of floor, back to the wall behind (-Z)

static func _room_low_table(s, _size: Vector3, r, look) -> void:
	s.shade(Vector2(1.05, 0.75), Vector3.ZERO, 0.22); s.box(Vector3(1.05, 0.07, 0.75), Vector3(0, 0.40, 0), "door"); s.solid(Vector3(1.05, 0.44, 0.75), Vector3(0, 0.22, 0))
	for x in [-0.44, 0.44]:
		for z in [-0.29, 0.29]: s.stand(Vector3(0.09, 0.37, 0.09), Vector3(x, 0, z), "wood")
	if s.low: return
	var n := 0
	for q in [[-0.80, 0.0], [0.80, 0.0], [0.0, 0.66]]:
		s.shade(Vector2(0.45, 0.45), Vector3(q[0], 0.001, q[1]), 0.20); s.cushion_of(Vector2(0.62, 0.62), Vector3(q[0], 0.0, q[1]), 0.17, ["knit", "straw", "knit_blue"][n], Basis(Vector3.UP, n * 0.9))
		s.socket("seat_%d" % n, Vector3(q[0], 0.1, q[1])); n += 1
	for k in 3: GOODS.put(s, look.get("trade", "general"), Vector3((k - 1) * 0.32, 0.44, r.randf_range(-0.15, 0.15)), r)


## Hay, a blanket, and a dent in the middle.
static func _nest_high(s, x: float, z: float) -> float:
	var a := atan2(x, z); var q := Vector2(x, z).length() / (1.0 + 0.08 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 7.0)); var lump: float = s.lumps.get_noise_3d(x * 6.0, 2.0, z * 6.0)
	return maxf(0.0, (0.11 + 0.24 * smoothstep(0.34, 0.70, q)) * (1.0 - smoothstep(0.74, 1.06, q)) + lump * 0.07 * smoothstep(1.05, 0.8, q))


static func _room_nest(s, _size: Vector3, r, look) -> void:
	s.soft(0.0, 0.34); s.springy(Vector3(2.0, 0.9, 2.0), Vector3(0, 0.25, 0), 0.62, "hay", Color("c79c48")); s.solid(Vector3(1.15, 0.12, 1.15), Vector3(0, 0.06, 0))
	var rows := []; var lay := []; var n := 10 if s.low else 34; var m := 4 if s.low else 13
	for j in m + 1:
		var line := PackedVector3Array(); var on := PackedVector2Array(); var out := 1.10 * (1.0 - float(j) / m)
		for i in n + 1: var a := TAU * i / n; var p := Vector3(sin(a) * out, 0, cos(a) * out); p.y = _nest_high(s, p.x, p.z) - (0.02 if j == 0 else 0.0); line.append(p); on.append(Vector2(p.x, p.z))
		rows.append(line); lay.append(on)
	s.sheet(rows, "hay", false, lay)
	if s.low:
		s.firm(); return
	for k in 480:                                                          # and it won't stay in it
		var a: float = r.randf() * TAU; var out: float = 1.02 * pow(r.randf(), 0.45) if k % 6 else r.randf_range(0.95, 1.45); var p := Vector3(sin(a) * out, 0, cos(a) * out); p.y = _nest_high(s, p.x, p.z) + 0.008; var way: float = a + PI * 0.5 + r.randf_range(-0.9, 0.9); var long: float = r.randf_range(0.10, 0.30)
		var go := Vector3(sin(way), 0, cos(way)) * long; var tip := p + go; tip.y = _nest_high(s, tip.x, tip.z) + 0.010 + (r.randf_range(0.0, 0.11) if out < 1.0 else 0.0); s.leaf(p - go * 0.4 + Vector3(0, 0.0, 0), tip, r.randf_range(0.008, 0.016), "straw")
	s.firm(); s.shade(Vector2(1.7, 1.7), Vector3.ZERO, 0.45); s.soft(0.0, 0.34)
	if not look.get("bare", false):
		var over: String = ["knit", "knit_blue", "quilt"][r.randi() % 3]; s.dropped(Vector2(1.15, 0.95), Vector3(0.14, 0.03, 0.12), func(x: float, z: float) -> float: return _nest_high(s, x + 0.14, z + 0.12), over, 0.4)
	s.firm(); s.socket("bed", Vector3(0, 0.3, 0))


static func _room_stove(s, _size: Vector3, _r, look) -> void:
	s.shade(Vector2(1.28, 0.78), Vector3.ZERO); s.stand(Vector3(1.2, 0.66, 0.7), Vector3.ZERO, "brick"); s.stand(Vector3(1.28, 0.07, 0.78), Vector3(0, 0.66, 0), "trim_stone"); s.box(Vector3(0.36, 0.28, 0.03), Vector3(0, 0.28, 0.35), "red_lantern"); s.solid(Vector3(1.28, 0.8, 0.78), Vector3(0, 0.4, 0))
	for x in [-0.36, 0.06]: s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.19, 0.10), Vector2(0.21, 0.20), Vector2(0.17, 0.20), Vector2(0.15, 0.14), Vector2(0, 0.14)]), Vector3(x, 0.72, 0), "dark", 12)
	s.stand(Vector3(0.30, look.get("ceiling", 2.8) - 0.74, 0.30), Vector3(0.44, 0.7, -0.10), "brick"); s.socket("cook", Vector3(0, 0, 0.9))


static func _room_casks(s, _size: Vector3, _r, _look) -> void:
	s.shade(Vector2(1.5, 0.8), Vector3.ZERO)
	for q in [[-0.42, 0.0], [0.42, 0.0], [0.0, 0.72]]:                    # on their sides, with a tap at nose height
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(q[0], q[1] + 0.42, -0.4))
		s.turned(PackedVector2Array([Vector2(0, 0), Vector2(0.32, 0), Vector2(0.39, 0.4), Vector2(0.32, 0.8), Vector2(0, 0.8)]), Vector3.ZERO, "door", 14)
		for y in [0.14, 0.62]: s.turned(PackedVector2Array([Vector2(0.36, y), Vector2(0.385, y + 0.03), Vector2(0.365, y + 0.06)]), Vector3.ZERO, "bronze", 14)
		s.at = was; s.beam(Vector3(q[0], q[1] + 0.24, 0.38), Vector3(q[0], q[1] + 0.22, 0.52), 0.05, 0.05, "gold"); s.box(Vector3(0.10, 0.03, 0.03), Vector3(q[0], q[1] + 0.28, 0.47), "gold")
	s.solid(Vector3(1.6, 1.4, 0.85), Vector3(0, 0.7, 0))


static func _room_trunks(s, _size: Vector3, r, look) -> void:
	s.shade(Vector2(1.7, 0.6), Vector3.ZERO)
	for q in [[-0.36, 0.0, 0.95, 0.5], [0.52, 0.0, 0.62, 0.42], [-0.30, 0.5, 0.7, 0.36]]:
		var c: String = ["red_paint", "blue_paint", "door"][r.randi() % 3]; s.stand(Vector3(q[2], q[3], 0.52), Vector3(q[0], q[1], 0), c)
		for x in [-0.36, 0.36]: s.box(Vector3(0.05, q[3] + 0.02, 0.54), Vector3(q[0] + x * q[2], q[1] + q[3] * 0.5, 0), "bronze")
		s.box(Vector3(0.12, 0.12, 0.04), Vector3(q[0], q[1] + q[3] * 0.72, 0.27), "gold")
	GOODS.put(s, look.get("trade", "general"), Vector3(0.5, 0.42, 0), r); s.solid(Vector3(1.6, 0.85, 0.55), Vector3(0, 0.42, 0))


## A painting to hang on the wall: the hills, a sun or a moon, a stalk of something, and somebody's hoof print for a signature.
static func _room_scroll(s, size: Vector3, r, _look) -> void:
	var w := size.x; var h := size.y; s.box(Vector3(w, h, 0.012), Vector3(0, 0, 0.012), ["cloth_blue", "cloth", "cloth_green"][r.randi() % 3]); s.box(Vector3(w * 0.82, h * 0.74, 0.008), Vector3(0, 0, 0.022), "cream")
	for y in [-0.5, 0.5]: s.beam(Vector3(-w * 0.56, y * h, 0.02), Vector3(w * 0.56, y * h, 0.02), 0.045, 0.045, "wood")
	if s.low: return
	var sun := Vector3(r.randf_range(-0.2, 0.2) * w, h * 0.2, 0.029); var turned := PackedVector3Array()
	for i in 13: turned.append(sun + Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * w * 0.12)
	for i in 12: s.tri(sun, turned[i], turned[i + 1], "red_paint")
	for q in [[-0.16, 0.30, "smoke"], [0.14, 0.22, "blue_paint"], [-0.02, 0.13, "dark"]]:
		var x: float = q[0] * w; var up: float = q[1] * h; s.tri(Vector3(x - w * 0.24, -h * 0.30, 0.030), Vector3(x + w * 0.24, -h * 0.30, 0.030), Vector3(x, -h * 0.30 + up, 0.030), q[2])
	for e in [-0.012, 0.012]: s.box(Vector3(0.014, 0.05, 0.004), Vector3(w * 0.30 + e, -h * 0.33, 0.028), "red_paint")
