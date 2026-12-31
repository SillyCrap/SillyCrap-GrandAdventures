extends RefCounted
class_name BuildingMaker
## Chinese buildings, made to order or at random, on the fly.
##
##     add_child(BuildingMaker.make({"style": "teahouse", "seed": 7}))
##
## Everything in the order is optional; whatever's left out is rolled from the style (the same seed always gives the
## same building). See ORDER below for what can go in it, STYLES for the styles, and scripts/buildings/README.md.
## The pieces (doors, windows, roofs' ends, lanterns...) are swappable, and so are your own models: see pieces.gd.
##
## What comes back: one Node3D, its origin in the middle of the ground floor plan at ground level, front facing +Z, with
##   Near / Far     the building close to, and a plain one for a distance (one draw each, plus one for each dropped-in model)
##   Body           what you bump into, and the steps you walk up
##   metas          "size" (Vector3), "order" (every choice made: change one and make() it again), "sockets" (named spots)

const SHAPE := preload("res://scripts/buildings/shape.gd")
const HEAD := 1.95      # what everybody can walk under
const BAKE := preload("res://scripts/buildings/assembly_bake.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const STIR := preload("res://scripts/buildings/stir.gd")               # (who's brushing past what hangs)
const BODY := preload("res://scripts/buildings/building_body.gd")      # (what breaks, slides and gets knocked over)
const DOOR := preload("res://scripts/buildings/swing_door.gd")
const ROCK := preload("res://scripts/buildings/rock.gd")              # (what's built of it, or into it)
const FINE := preload("res://scripts/visual/how_fine.gd")             # (a PC's, or a phone's)
const PLACES := preload("res://scripts/buildings/places.gd")          # (what the ground and the weather do to it)

## What an order can say:
##   style, seed
##   bays (across the front: odd is proper), deep (bays front to back), storeys, bay (metres), high (a storey, metres)
##   shape: "plain" "stepped" (a lower part alongside) "winged" (both sides) "ell" "horseshoe" "courtyard" (walled, with a gate) "tee" (a part behind)
##   storeys: as many as you like up to 13, whatever the style      stairs: up the back to the first balcony      hung: ropes, flags and lanterns along the front
##   gaps: {"0:1": [0]} a way out onto a bridge: part 0, floor 1, face 0 front 1 right 2 back 3 left (join() works these out)
##   sides: 0 for an oblong; 6, 8, 12 for a many-sided one (a tower, a pavilion, a roundhouse)
##   garden: metres of fenced ground behind (0 none), with crops, a gate and whatever they keep out there      crops: ["cabbages", "honey_melons", ...]
##   roof: "gable" "hip" "hip_gable" "pyramid"      tiles: "grey" "green" "gold" "red" "slate" "thatch" "iron"
##   porch: metres the front wall's set back behind its posts (0 none)     shrink: how much narrower each storey is
##   base: how high the floor is        legs: how far a deck's legs reach down (for a slope or water)
##   place: where it stands: "snowfield" "crag" "mire" "marsh" "river"..., or numbers of your own: {"mud": 0.8, "wind": 0.5}. See places.gd
##   eaves: how far the roof reaches out, metres      pitch: how steep it is (1 is usual)      lift: how far its corners curl up
##   stone: true, and it's rock from the ground to the eaves      rocks: what sort: "granite" "basalt" "sandstone" "jade" (jadeite in every wall)
##   cliff: metres of mountain round it: only its front shows, set in a rock face. {"style": "cliff"}, or any style: {"style": "temple", "cliff": 3}.
##          A gatehouse with a cliff is the mouth of a tunnel. What has to be dug out of the hill behind it: bore().
##   sky: how much daylight gets to it, 0..1 (1; a house in a cave wants about 0.1, or it looks as if it stood outside)
##   snow: 0..1      age: 0 new .. 1 falling to bits (dirt, cracks, chipped paint)      lit: how many windows are lit, 0..1      rich: gilding       walk_in: rooms inside, with stairs between the floors
##   fits: how tall somebody you want to be able to get about in it, metres (2.25 does everyone who goes indoors, up to Casey in a hat; 2.6 for the yak)
##   honey_eaves: 0..1, how much honey comes over the edges of the roof (a brewery; a honey shop that's done well)
##   trade: "honey" "booze" "magazines" "tea" "noodles" "hats" "boots" "hay" "weed" "general" (what a shop sells: goods.gd)      name: over the door
##   green: how many windows have something growing on the ledge, 0..1
##   colours: {"wall": Color, "post": Color, "trim": Color, "trim2": Color, "door": Color, "cloth": Color}
##   finishes: {"wall": any Material, ...}      pieces: {"door": "moon", "window": ["grid", "round"], "awning": "none", ...}
const STYLES := {
	"house": {"walk_in": 0.7, "shapes": ["plain", "stepped", "stepped", "ell", "ell", "horseshoe", "courtyard"], "garden": [0.0, 7.0, 8.5, 10.0], "bays": [3, 3, 3], "deep": [2, 2], "storeys": [1, 1, 2], "roof": ["gable", "gable", "hip_gable"], "tiles": ["grey"], "porch": [0.0, 0.0, 1.1],
		"base": [0.35, 0.55], "hang": 0.5, "chimney": 0.8, "awning": 0.15, "yard": 0.7},
	"shop": {"walk_in": 1.0, "shapes": ["plain", "plain", "stepped", "stepped", "ell"], "garden": [0.0, 0.0, 6.0], "bays": [3, 3, 5], "deep": [2, 2, 3], "storeys": [1, 2, 2], "roof": ["gable", "hip_gable"], "tiles": ["grey", "grey", "green"], "porch": [0.0, 0.0, 1.3],
		"base": [0.2, 0.35], "trades": ["honey", "booze", "magazines", "tea", "noodles", "hats", "boots", "hay", "weed", "weed", "general"], "hang": 1.0, "sign": 1.0, "awning": 0.4, "chimney": 0.3, "yard": 0.8, "balcony": 0.6, "open_front": true},
	"teahouse": {"walk_in": 1.0, "shapes": ["plain", "stepped", "winged", "ell", "horseshoe"], "garden": [0.0, 0.0, 7.0], "bays": [3, 5], "deep": [2, 3], "storeys": [2, 2, 3], "roof": ["hip_gable", "hip_gable", "pyramid"], "tiles": ["grey", "green"], "porch": [1.3, 1.5],
		"base": [0.45, 0.7], "trades": ["tea", "booze", "noodles", "weed"], "hang": 1.0, "sign": 1.0, "balcony": 1.0, "airy": true, "rich": 0.3},
	"temple": {"walk_in": 1.0, "shapes": ["plain", "tee", "winged", "courtyard"], "bays": [5, 5, 7], "deep": [3, 3], "storeys": [1, 1, 2], "roof": ["hip_gable", "hip"], "tiles": ["green", "gold", "red"], "porch": [1.6, 1.9],
		"base": [0.9, 1.4], "hang": 0.7, "sign": 1.0, "rich": 1.0, "high": [3.4, 3.9], "airy": true},
	"pagoda": {"walk_in": 1.0, "sides": [0, 8, 8, 6], "bays": [3], "deep": [3], "storeys": [5, 5, 7], "roof": ["pyramid"], "tiles": ["grey", "green"], "porch": [0.0], "square": true, "shrink": [0.1, 0.12],
		"base": [0.8, 1.2], "hang": 1.0, "balcony": 0.5, "rich": 0.6, "bay": [2.3, 2.7], "high": [2.8, 3.0]},
	"gatehouse": {"shapes": ["plain", "winged"], "bays": [3, 5], "deep": [2], "storeys": [2], "roof": ["hip_gable", "hip"], "tiles": ["grey", "green"], "porch": [0.0], "base": [0.3, 0.5], "through": true,
		"hang": 1.0, "sign": 1.0, "rich": 0.7, "high": [3.3, 3.7], "balcony": 1.0},
	"workshop": {"walk_in": 0.8, "shapes": ["plain", "stepped", "ell"], "garden": [0.0, 7.0], "bays": [3, 3, 5], "deep": [2, 3], "storeys": [1], "roof": ["gable"], "tiles": ["grey"], "porch": [0.0, 1.4], "base": [0.15, 0.3], "hang": 0.3, "sign": 0.4,
		"chimney": 1.0, "awning": 0.5, "yard": 1.0, "high": [3.0, 3.6]},
	"stilt": {"walk_in": 0.6, "shapes": ["plain", "stepped"], "bays": [3], "deep": [2], "storeys": [1, 2], "roof": ["gable", "hip_gable"], "tiles": ["grey"], "porch": [1.2, 1.5], "base": [1.7, 2.6], "hang": 0.8, "yard": 0.3,
		"base_piece": "timber_deck", "steps_piece": "timber", "porch_rail": true},
	"dock": {"walk_in": 0.7, "shapes": ["plain", "plain", "ell", "stepped"], "bays": [2, 3, 3], "deep": [2], "storeys": [1, 1, 1, 2], "roof": ["gable", "gable", "hip_gable"], "tiles": ["grey", "slate", "grey"], "porch": [0.0, 0.0, 1.3], "base": [0.5, 0.9], "hang": 0.9, "yard": 1.0, "sign": 0.5,
		"base_piece": "timber_deck", "steps_piece": "timber", "awning": 0.8, "patched": 0.7, "bracket_piece": "knee", "plant_piece": {"bamboo_pot": 2.0, "shrub": 1.0},
		"finishes": {"wood": "8a6343", "floor": "9a7350", "bark": "7a5a3e", "under": "5c4230", "rope": "c2a26c"}},
	"pavilion": {"sides": [0, 6, 8], "bays": [1, 3], "deep": [1], "storeys": [1, 1, 2], "roof": ["pyramid", "pyramid", "hip_gable"], "tiles": ["grey", "green"], "porch": [0.0], "square": true, "open": true,
		"base": [0.4, 0.7], "hang": 1.0, "rich": 0.5, "bay": [3.0, 3.6]},
	"roundhouse": {"walk_in": 1.0, "bays": [3], "deep": [3], "storeys": [1, 2, 3], "roof": ["pyramid"], "tiles": ["grey"], "porch": [0.0], "square": true, "sides": [12, 12, 8], "shrink": [0.06, 0.12],
		"base": [0.4, 0.7], "hang": 0.7, "bay": [2.4, 3.1], "garden": [0.0, 8.0], "yard": 0.8},
	"stone_hut": {"walk_in": 0.9, "shapes": ["plain", "plain", "stepped", "ell"], "sides": [0, 0, 0, 0, 10], "bays": [2, 3, 3], "deep": [2], "storeys": [1, 1, 1, 2], "roof": ["slabs", "slabs", "flat"], "porch": [0.0],
		"base": [0.2, 0.4], "hang": 0.4, "chimney": 1.0, "yard": 0.8, "garden": [0.0, 0.0, 7.0], "stone": 1.0, "plant_piece": {"rocks": 2.0, "shrub": 2.0}},
	"frog": {"own": "res://scripts/buildings/frog_hut.gd", "walk_in": 1.0, "bays": [3], "deep": [3], "bay": [2.4, 2.6], "base": [0.42], "high": [2.7]},
	"cliff": {"walk_in": 0.6, "bays": [3, 3, 5], "deep": [2], "storeys": [1, 1, 2], "porch": [0.0, 1.3, 1.5], "base": [0.3, 0.6], "high": [3.15, 3.45], "hang": 0.9, "sign": 0.6, "rich": 0.3, "stone": 1.0, "cliff": [2.4, 3.0, 3.6],
		"plant_piece": {"rocks": 3.0, "shrub": 1.0, "bonsai": 1.0}},
}
## What it's cut from, or built of, where it's built of rock (order: "rocks").
const ROCKS := {
	"": {}, "granite": {},
	"basalt": {"stone": Color("55524f"), "trim_stone": Color("6a6562"), "rubble": Color("5a5552"), "cliff": Color("5a5552"), "hewn": Color("524d4a"), "flag": Color("4e4c4c"), "quoin": Color("625d59"), "brick": Color("5c504a"), "earth": Color("3a3432")},
	"sandstone": {"stone": Color("b08c62"), "trim_stone": Color("c8a87c"), "rubble": Color("b08a5e"), "cliff": Color("c09a6c"), "hewn": Color("b58e60"), "flag": Color("a08058"), "quoin": Color("c2a076"), "brick": Color("a06c4a"), "earth": Color("8a6844")},
	"jade": {"stone": Color("7f8a80"), "trim_stone": Color("98a696"), "rubble": Color("858c82"), "cliff": Color("8f978c"), "hewn": Color("858e84"), "flag": Color("6f7a74"), "quoin": Color("8d998c"), "earth": Color("4a4c40")},
}
## Colours a style's walls and woodwork are drawn from: [wall, post, trim, trim2, door, cloth]
const COLOURS := {
	"": [["ece3d2", "b8382a", "3a7486", "a8402e", "8a4230", "a83a2c"], ["e6d8bd", "a03a26", "4a856d", "b06a2c", "724530", "c08a34"], ["d9d5cc", "7d4430", "3f6890", "8f3a2c", "5c4031", "3f6a78"]],
	"workshop": [["cfc3ac", "4c3222", "5a4634", "6b5038", "5f4129", "8a4a2c"], ["bdb6a8", "3f2d22", "4c4238", "5f4a36", "4c3524", "5c6a4c"]],
	"stilt": [["d8c9a8", "5a3a26", "6b4a30", "7c5434", "6a4629", "9a4a30"], ["c9b48c", "4a3020", "5c3f2a", "6e4c30", "5a3a24", "3f6a6a"]],
	"dock": [["c4bba8", "4a3526", "3f5a66", "6a4a32", "5a4230", "2f5a70"], ["b8a888", "3f2c20", "5a4632", "4a5f66", "4e3624", "8f3a2a"]],
	"temple": [["c25a3c", "b52a1f", "33779a", "3a9470", "7a1a14", "b8862c"], ["d9a44a", "ad281e", "2f7090", "378b6b", "6e1712", "a83022"]],
	"pagoda": [["e2d6bf", "b22e22", "33779a", "a83c28", "6e2018", "b8862c"], ["c9b697", "93402a", "316555", "8f3f2a", "4e261a", "a8402e"]],
}

static var _kept := {}                    # finished buildings, by order: the second one's free
static var _finish := {}


## Make one. See ORDER above for what [order] can say.
# Optional original-author far-only assembly. The near body, sockets,
# doors, collision descriptors and all normal cache admission stay live.
# Bump when the authored far mesh assembly contract changes.
const AUTHORED_FAR_SCHEMA := 1
static func make(order := {}, authored_far:Callable=Callable()) -> Node3D:
	if STYLES.get(order.get("style", ""), {}).has("own"): return load(STYLES[order.style].own).make(order)      # (a style that draws itself)
	var plan := roll(order)
	var key := var_to_str(plan) if plan.finishes.is_empty() else ""
	if key == "" or not _kept.has(key):
		var bake_key:=""
		if key!="" and BAKE.active():
			bake_key=BAKE.key(plan,PIECES,FINE.lite,FINE.plain_materials())
			var cached:=BAKE.read(bake_key,_bake_materials)
			if not cached.is_empty():
				_kept[key]=cached.built
				return _node(cached.order,cached.built)
		var near = _put_together(plan, false)
		var far = null
		var far_mesh:ArrayMesh
		var far_triangles:=0
		# Never replace the existing signed assembly-cache or source bake path.
		if authored_far.is_valid() and not BAKE.active():
			var reuse=authored_far.call(plan,near.chosen)
			if reuse is Dictionary and reuse.get("mesh") is ArrayMesh and reuse.get("order") is Dictionary and reuse.get("triangles") is int and reuse.triangles>0:
				far_mesh=reuse.mesh;plan=reuse.order;far_triangles=reuse.triangles
		if far_mesh==null:far=_put_together(plan,true,null,near.chosen)
		var fin := finishes(plan)
		var built := {"near": near.mesh(fin, kinds(plan), surface(plan)), "far": far_mesh if far_mesh!=null else far.mesh(fin, kinds(plan), surface(plan)), "solids": near.solids, "springs": near.springs, "ramps": near.ramps, "lamps": near.lamps, "hulls": near.hulls, "levels": near.levels, "ties": near.ties, "route": near.route, "loose": _tinted(near.loose, fin),
			"doors": near.doors.map(func(d): return {"mesh": d.leaf.mesh(fin, kinds(plan), surface(plan)), "at": d.at, "size": d.size, "rest": d.rest}),
			"sockets": near.sockets, "triangles": near.triangles(), "far_triangles": far_triangles if far_mesh!=null else far.triangles(), "casts": near.casts_() if FINE.lite else PackedVector3Array(), "blocks": near.blocks}
		if key == "":
			return _node(plan, built)
		_kept[key] = built
		if not bake_key.is_empty() and BAKE.writing(): BAKE.store(bake_key,built,plan,_bake_materials(plan))
	return _node(plan, _kept[key])


## Resolve the current shared, animation-aware materials, never saved shader
## instances. Imported source materials are resolved separately by exact path.
static func _bake_materials(plan:Dictionary) -> Dictionary:
	return {"surface":surface(plan),"glass":glass(),"shade":shade(),"glassware":glassware()}


## Fill in everything an order leaves out. (Look at what comes back, change what you like, and make() that.)
static func roll(order := {}) -> Dictionary:
	var r := RandomNumberGenerator.new()
	var seed_: int = int(order.get("seed", 0))
	r.seed = hash("building %d" % seed_)
	var style: String = order.get("style", "")
	if not STYLES.has(style):
		if style != "":
			push_warning("Buildings: no style called %s; there's %s" % [style, ", ".join(STYLES.keys())])
		var pool: Array = PLACES.styles(order.get("place", {})) if not order.get("place", {}) is Callable else []
		style = pool[r.randi() % pool.size()] if not pool.is_empty() else ["house", "shop", "teahouse", "workshop"][r.randi() % 4]
	var st: Dictionary = STYLES[style]
	var one := func(k: String, other: Array): var a: Array = st.get(k, other); return a[r.randi() % a.size()]
	var span := func(k: String, a: float, b: float): var q: Array = st.get(k, [a, b]); return snappedf(r.randf_range(q[0], q[-1]), 0.01)
	var maybe := func(k: String): return r.randf() < float(st.get(k, 0.0))
	var p := {
		"ajar": [0.0, 0.0, 0.12, 0.5, 1.2][hash("door %d" % seed_) % 5],       # how the doors hang, if you can go in
		"style": style, "seed": seed_, "bays": one.call("bays", [3]), "deep": one.call("deep", [2]), "storeys": one.call("storeys", [1]),
		"bay": span.call("bay", 2.3, 2.9), "high": span.call("high", 2.75, 3.05), "roof": one.call("roof", ["gable"]), "tiles": one.call("tiles", ["grey"]),
		"porch": one.call("porch", [0.0]), "shrink": span.call("shrink", 0.1, 0.2), "base": span.call("base", 0.35, 0.5), "legs": 0.0, "snow": 0.6, "lit": snappedf(r.randf_range(0.45, 0.95), 0.01),
		"rich": maybe.call("rich"), "walk_in": maybe.call("walk_in"), "fits": 2.25, "lift": snappedf(r.randf_range(0.4, 0.75), 0.01), "pitch": snappedf(r.randf_range(0.9, 1.12), 0.01),
		"through": st.get("through", false), "open": st.get("open", false), "open_front": st.get("open_front", false), "airy": st.get("airy", false),
		"balcony": maybe.call("balcony"), "porch_rail": st.get("porch_rail", false), "age": snappedf(r.randf_range(0.1, 0.6), 0.1),
		"has": {"hanging": maybe.call("hang"), "sign": maybe.call("sign"), "awning": maybe.call("awning"), "chimney": maybe.call("chimney"), "yard": maybe.call("yard"),
			"plant": r.randf() < 0.75, "vine": r.randf() < 0.4, "street": r.randf() < 0.8, "guard": r.randf() < (0.95 if style in ["temple", "gatehouse"] else 0.35), "charm": r.randf() < 0.7, "bank": true},
		"colours": {}, "finishes": {}, "pieces": {}, "crops": [], "gaps": {}, "stair_foot": 0.0, "stairs": r.randf() < 0.6,
		"place": {}, "sky": 1.0, "eaves": 0.95, "cover": "snow", "mud": 0.0, "moss": 0.0, "rocks": "", "tipsy": 0.0, "dressed": false, "stone": hash("stone %d" % seed_) % 100 < 100.0 * st.get("stone", 0.0), "cliff": st.get("cliff", [0.0])[hash("cliff %d" % seed_) % st.get("cliff", [0.0]).size()],
	}
	p["shape"] = one.call("shapes", ["plain"]); p["sides"] = one.call("sides", [0]); p["garden"] = one.call("garden", [0.0]); p["hand"] = [-1, 1][r.randi() % 2]
	p["wing_bays"] = 2 + r.randi() % 2; p["wing_low"] = r.randf() < 0.7
	var trades: Array = st.get("trades", [])
	p["trade"] = order.get("trade", trades[r.randi() % trades.size()] if not trades.is_empty() else "")
	p["name"] = GOODS.pick_name(p.trade, r) if p.trade != "" else ""
	p["green"] = snappedf(r.randf_range(0.2, 0.9), 0.01)
	p["lanterns"] = ["lantern", "lantern", "red_lantern"][r.randi() % 3]
	p["bloom"] = ["flower", "gold", "blue_paint", "cream"][r.randi() % 4]
	p.has["shingle"] = p.trade != ""; p.has["hung"] = r.randf() < 0.55; p.has["drape"] = r.randf() < 0.6; p.has["chime"] = hash("chime %d" % seed_) % 5 < 2
	var palettes: Array = COLOURS.get(style, COLOURS[""])
	var c: Array = palettes[r.randi() % palettes.size()]
	for i in 6:
		p.colours[["wall", "post", "trim", "trim2", "door", "cloth"][i]] = Color(c[i])
	for slot in ["base", "steps", "plant", "bracket"]:
		if st.has(slot + "_piece"):
			p.pieces[slot] = st[slot + "_piece"]
	if st.get("square", false):
		p.deep = p.bays
	for what in ["path", "spout", "buttress", "roof_weight"]: p.has[what] = false
	if hash("patched %d" % seed_) % 100 < 100.0 * st.get("patched", 0.0): p.has.roof_weight = true; p.pieces["roof_weight"] = "patches"
	var place: Variant = order.get("place", {})
	if place is Callable: place = place.call(Vector3.ZERO)                  # (street() and lane() ask it about each plot)
	if not PLACES.of(place).is_empty(): PLACES.suit(p, place, seed_)
	for k in order:
		if k == "place": continue
		if k in ["colours", "pieces", "finishes", "has"]:
			p[k].merge(order[k], true)
		else:
			p[k] = order[k]
	for slot in order.get("pieces", {}):                               # asking for a piece by name means having one
		if p.has.has(slot):
			p.has[slot] = not (order.pieces[slot] is String and order.pieces[slot] == "none")
	p.bays = maxi(1, int(p.bays)); p.deep = maxi(1, int(p.deep)); p.storeys = clampi(int(p.storeys), 1, 13)
	p.high = maxf(p.high, p.fits + 0.32); p.bay = maxf(p.bay, 2.3)                       # (room for everybody)
	if p.walk_in and p.sides == 0:                                       # room for the stairs, all the way up
		p.shrink = minf(p.shrink, 0.045 if p.storeys > 2 else 0.12)
	if p.walk_in and p.sides > 0:
		p.shrink = minf(p.shrink, 0.10 if p.storeys < 4 else 0.055)
	p.shrink = minf(p.shrink, 1.0 - pow(0.52, 1.0 / maxi(1, p.storeys - 1)))          # (a tall one narrows a little at a time)
	if p.legs <= 0.0:
		p.legs = p.base
	if p.sides > 0:
		p.sides = maxi(5, int(p.sides)); p.shape = "plain"; p.porch = 0.0; p.roof = "pyramid"
	if p.cliff > 0.0:                                                    # in the side of a mountain: there's only a front to it
		p.sides = 0; p.shape = "plain"; p.garden = 0.0; p.airy = false; p.roof = "cliff"; p.porch = 0.0 if p.through else p.porch; p.stone = true; p.storeys = mini(p.storeys, 2); p.eaves = 0.75
		for what in ["chimney", "bank", "vine", "yard", "buttress", "roof_weight", "spout"]: p.has[what] = false
	if p.stone and p.cliff <= 0.0 and not p.roof in ["slabs", "flat"]: p.roof = "beehive" if p.sides > 0 else "slabs" if hash("roof %d" % seed_) % 3 < 2 else "flat"
	if p.stone:                                                           # it's rock, so none of what goes with timber: no curly roof, no brackets, no painted posts
		p.balcony = false; p.shrink = 0.0; p.has.awning = false; p.eaves = minf(p.eaves, 0.75 if p.cliff > 0.0 else 0.55); p.porch = p.porch if p.cliff > 0.0 else 0.0
		for q in [["wall", "hewn" if p.cliff > 0.0 else "rubble"], ["post", "pier" if p.cliff > 0.0 else "quoins"], ["window", "arched" if p.cliff > 0.0 and hash("arch %d" % seed_) % 3 < 2 else "deep"], ["door", "arch" if p.cliff > 0.0 or hash("arch %d" % seed_) % 3 == 0 else "stone"],
				["bracket", "none"], ["base", "boulders"], ["steps", "rough"], ["fence", "drystone"]]:
			if not order.get("pieces", {}).has(q[0]) and not (q[0] in ["base", "steps"] and p.pieces.get("base", "") is String and p.pieces.get("base", "") == "timber_deck"): p.pieces[q[0]] = q[1]
	return p


## A row of buildings along [path] (points on the ground, going left to right as you face the fronts): different
## widths, heights and styles, shoulder to shoulder. [styles] is a list of names, or {"shop": 3, "house": 1}.
## [ground] (x, z) -> height keeps each one on the land; its legs or footing reach down to the lowest corner.
static func street(parent: Node3D, path: PackedVector3Array, seed_: int, styles: Variant = ["shop", "shop", "house", "teahouse"], gap := 0.5, order := {}, ground := Callable()) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var r := RandomNumberGenerator.new(); r.seed = hash("street %d" % seed_)
	var curve := Curve3D.new()
	for q in path:
		curve.add_point(q)
	var bag := []
	for k in styles:
		for n in (int(styles[k]) if styles is Dictionary else 1):
			bag.append(k)
	var along := 0.0; var last := ""
	while along < curve.get_baked_length():
		var o: Dictionary = order.duplicate(true)
		o["style"] = bag[r.randi() % bag.size()]; o["seed"] = r.randi() % 24           # (few enough that they get reused)
		if order.get("place") is Callable: o.place = PLACES.of(order.place.call(parent.global_transform * curve.sample_baked(along) if parent.is_inside_tree() else curve.sample_baked(along)))
		var plan := roll(o); var size := footprint(plan)
		if last == var_to_str(plan) or along + size.x > curve.get_baked_length() + size.x * 0.25:
			if last == var_to_str(plan):
				continue
			break
		last = var_to_str(plan)
		var a := curve.sample_baked(along); var b := curve.sample_baked(minf(along + size.x, curve.get_baked_length()))
		var g := plot(plan)
		var mid := (a + b) * 0.5; var right := (b - a); right.y = 0.0; right = right.normalized()
		var back := Vector3.UP.cross(right)                                       # away from the street
		var at := Transform3D(Basis(right, Vector3.UP, -back), mid + back * g.end.y - right * g.get_center().x)
		if ground.is_valid():
			var lows := []
			for turn_ in 2:                                                       # (a garden needs flat ground: if there's none, do without)
				lows = []
				for q in [g.position, Vector2(g.end.x, g.position.y), Vector2(g.position.x, g.end.y), g.end]:
					var w: Vector3 = at * Vector3(q.x, 0, q.y); lows.append(ground.call(w.x, w.z))
				if plan.garden <= 0.0 or lows.max() - lows.min() < 0.35:
					break
				plan.garden = 0.0; g = plot(plan)
			at.origin.y = maxf(lows[2], lows[3])
			plan.legs = snappedf(plan.base + maxf(0.0, at.origin.y - lows.min()) + 0.15, 0.1)
		var made := make(plan)
		made.transform = at
		parent.add_child(made); out.append(made)
		along += size.x + gap * r.randf_range(0.6, 1.5)
	return out


## How much ground a plan covers (parts and garden in, eaves and steps out), and how high it stands. Where that ground is: plot().
static func footprint(plan: Dictionary) -> Vector3:
	var s := _spans(plan); var g := plot(plan)
	return Vector3(g.size.x, plan.base + plan.high * plan.storeys * 1.15 + s.d * 0.4, g.size.y)


# ------------------------------------------------------------------------------------------------- the plan

## The parts beside the main one: [where each stands, its own plan]. Each is a building in its own right, tucked into the first.
static func _wings(p: Dictionary) -> Array:
	var out := []
	if p.shape == "plain":
		return out
	var main := _spans(p); var W: float = main.w; var D: float = main.d
	var sub: Dictionary = p.duplicate(true)
	sub.merge({"shape": "plain", "garden": 0.0, "bays": p.wing_bays, "deep": 2, "bay": p.bay * 0.94, "depth": minf(D * 0.82, p.bay * 1.75), "storeys": 1 if p.wing_low else p.storeys, "porch": 0.0, "walk_in": false,
		"high": p.high * (0.9 if p.wing_low or p.storeys == 1 else 0.86), "roof": "gable" if not p.stone else p.roof, "through": false, "open_front": false, "balcony": false, "part": true}, true)
	sub.pieces["door"] = p.pieces.get("door", {"panelled": 2.0, "lattice": 2.0, "stable": 3.0})
	if p.style == "gatehouse":
		sub.open = false
	var one := _spans(sub); var w: float = one.w; var d: float = one.d
	sub.stairs = false; var into := func(deep: float): return 0.12 if p.walk_in else deep        # (not into somebody's front room)
	var hands: Array = [p.hand] if p.shape in ["stepped", "ell"] else [-1, 1]
	match p.shape:
		"stepped", "winged":                                          # alongside, set back a little
			for k in hands:
				out.append([Transform3D(Basis.IDENTITY, Vector3(k * (W * 0.5 + w * 0.5 - 0.15), 0, (d - D) * 0.5 * 0.4 - 0.25)), sub])
		"ell", "horseshoe", "courtyard":                              # reaching forward from the corners, facing in
			for k in hands:
				out.append([Transform3D(Basis(Vector3.UP, -k * PI * 0.5), Vector3(k * (W * 0.5 + d * 0.5 - into.call(0.9)), 0, D * 0.5 - 1.7 + w * 0.5)), sub])
		"tee":
			out.append([Transform3D(Basis(Vector3.UP, p.hand * PI * 0.5), Vector3(0, 0, -D * 0.5 - w * 0.5 + into.call(1.2))), sub])
	for i in out.size():
		out[i][1] = out[i][1].duplicate(); out[i][1]["index"] = i + 1
	return out


## The ground a plan takes up, seen from above: x across the front, y towards the street (+) and away from it (-).
static func plot(p: Dictionary) -> Rect2:
	var m := _spans(p); var out := Rect2(-m.w * 0.5 - 0.45, -m.d * 0.5 - 0.45, m.w + 0.9, m.d + 0.9)
	if p.balcony and p.storeys > 1:                                     # (room for the balconies to clear next door's)
		out = out.grow_individual(maxf(0.0, _deck(p) - m.w * p.shrink * 0.5 - 0.3), 0, maxf(0.0, _deck(p) - m.w * p.shrink * 0.5 - 0.3), 0)
	for q in _wings(p):
		var n := _spans(q[1]); var turned: bool = absf(q[0].basis.x.x) < 0.5
		var size := Vector2(n.d if turned else n.w, n.w if turned else n.d) + Vector2(0.9, 0.9)
		out = out.merge(Rect2(Vector2(q[0].origin.x, q[0].origin.z) - size * 0.5, size))
	if p.cliff > 0.0: out = out.grow_individual(p.cliff * 0.8, 0.0 if p.through else 0.6, p.cliff * 0.8, 0.0)
	if p.garden > 0.0:
		out = out.merge(Rect2(out.position.x, out.position.y - p.garden, out.size.x, p.garden))
	return out


## The room it needs inside the hill (its own space, y 0 at the foot of its steps): whatever ground is in there has to go.
static func bore(p: Dictionary) -> AABB:
	var m := _spans(p); return AABB(Vector3(-m.w * 0.5 - 0.3, minf(0.0, p.base - p.legs), -m.d * 0.5 - 0.3), Vector3(m.w + 0.6, p.legs + p.high * p.storeys * 1.12 + 1.1 * p.storeys, m.d + 4.0))


static func _spans(p: Dictionary) -> Dictionary:
	var xs := PackedFloat32Array(); var w := 0.0
	for i in p.bays:                                              # the middle bay's the widest
		w += p.bay * (1.16 if p.bays > 1 and i == p.bays / 2 else 1.0)
		xs.append(w)
	var d: float = p.deep * p.bay * (1.0 if p.style != "pagoda" else w / (p.bay * p.bays))
	return {"w": w, "d": p.get("depth", d)}


static func _lines(total: float, n: int, wide_middle: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array([-total * 0.5]); var unit := total / (n + (0.16 if wide_middle and n > 1 else 0.0)); var at := -total * 0.5
	for i in n:
		at += unit * (1.16 if wide_middle and n > 1 and i == n / 2 else 1.0)
		out.append(at)
	return out


static func _put_together(p: Dictionary, far: bool, watch = null, chosen := []):
	var s = SHAPE.new()
	s.low = far; s.watch = watch; s.chosen = chosen
	s.snow = p.snow; s.honeyed = p.get("honey_eaves", 0.0); s.cover = p.cover; s.roofing = p.tiles; s.lumps.seed = p.seed * 7 + 3; s.lumps.frequency = 0.42; s.lumps.fractal_octaves = 2
	s.spare.seed = hash("trimmings %d" % p.seed)
	var r := RandomNumberGenerator.new(); r.seed = hash("pieces %d %s" % [p.seed, p.style])
	var got := {}                                                  # one choice for the whole building, where it should match
	for slot in PIECES.SLOTS:
		got[slot] = PIECES.pick(slot, p.style, r, p.pieces.get(slot), p.snow)
	var r2 := RandomNumberGenerator.new(); r2.seed = r.seed + 1
	for slot in PIECES.MORE: got[slot] = PIECES.pick(slot, p.style, r2, p.pieces.get(slot), p.snow) if p.has.get(slot, false) else {}
	_claim(s, p, got)
	for q in _wings(p):
		s.home = q[0]; _claim(s, q[1], got)
		var deep: float = _spans(q[1]).d; var mid := _door_at(q[1]); s.take(AABB(Vector3(mid - 1.35, q[1].base, deep * 0.5 - 0.2), Vector3(2.7, q[1].high, 1.6)), "door"); s.take(AABB(Vector3(mid - 1.95, q[1].base, deep * 0.5 - 0.2), Vector3(3.9, q[1].high, 0.62)), "door")      # (its door may swing out)
	s.home = Transform3D.IDENTITY
	_claim_grounds(s, p)
	_one(s, p, got, r)
	if s.sockets.has("door") and p.sides == 0 and p.cliff <= 0.0: s.sockets.door = Vector3(_door_at(p), s.sockets.door.y, _spans(p).d * 0.5 - p.porch + 0.4)      # (the one at the top of the steps, whatever else stands open beside it)
	var way_in: Variant = s.sockets.get("door")
	var rooms: Array[AABB] = []
	if p.walk_in and p.shape != "plain" and not p.through and not p.open:
		for f in _floors(p, got):
			var porch: float = p.porch if rooms.is_empty() else 0.0
			rooms.append(AABB(Vector3(-f.w * 0.5 + 0.08, f.y - 0.2, -f.d * 0.5 + 0.08), Vector3(f.w - 0.16, f.h + f.rim + 0.2, f.d - 0.16 - porch)))
	for q in _wings(p):
		s.home = q[0]; s.mark()
		s.lumps.offset = q[0].origin * 3.0
		var mine: Dictionary = got.duplicate()
		mine.door = PIECES.pick("door", p.style, r, q[1].pieces.door, p.snow)
		_one(s, q[1], mine, r)
		s.keep_out(rooms)                                              # (its eaves stop at the wall)
	s.home = Transform3D.IDENTITY; s.lumps.offset = Vector3.ZERO
	if way_in != null: s.sockets.door = way_in                         # (and not a wing's)
	elif p.through: s.sockets.erase("door")
	if not far: s.block_roofs()
	_grounds(s, p, got, r)
	s.at = Transform3D.IDENTITY
	if p.tipsy > 0.0 and p.sides == 0 and p.shape == "plain" and p.cliff <= 0.0:                    # it's had a few too
		var last: Dictionary = _floors(p, got)[-1]; var side: float = p.get("leans", p.hand)
		s.lean(Vector2(side * 0.075, 0.03) * p.tipsy, p.base + 2.45, 0.42 * p.tipsy, last.w * 0.5 + 0.7, last.y + last.h)
	return s


## The room each part of the place needs for itself: its walls, its plinth, its steps and the way in and out of its doors.
static func _claim(s, p: Dictionary, got: Dictionary) -> void:
	var span := _spans(p); var W: float = span.w; var D: float = span.d; var run: float = maxf(0.5, p.base * 1.55) if p.base > 0.12 else 0.0; var high: float = p.base + p.high * p.storeys; var front := D * 0.5 + 0.45
	s.at = Transform3D.IDENTITY
	if p.sides > 0:
		for i in p.sides:                                                  # (near enough: a slice at a time)
			var a: float = TAU * i / p.sides; var q := Vector3(sin(a), 0, cos(a)) * D * 0.25; s.take(AABB(q - Vector3(D, 0, D) * 0.2, Vector3(D * 0.4, high, D * 0.4)), "wall")
	s.take(AABB(Vector3(-W * 0.5 - 0.45, -9.0, -front), Vector3(W + 0.9, 9.0 + p.base - 0.06, front * 2.0)) if p.sides == 0 else AABB(Vector3(-front * 0.8, -9.0, -front * 0.8), Vector3(front * 1.6, 9.0 + p.base - 0.06, front * 1.6)), "base")
	var mid := _door_at(p)
	if p.base <= 0.12: s.take(AABB(Vector3(mid - 1.0, 0, front), Vector3(2.0, 2.0, 1.3)), "way")
	var wide: float = minf(p.bay * 1.25, (W + 0.9) * 0.8) + 0.56
	for face in ([1.0, -1.0] if p.through else [1.0]):
		var z0: float = front - 0.45 - p.porch; var z1: float = front + run + 0.7
		s.take(AABB(Vector3(mid - wide * 0.5, 0, minf(z0 * face, z1 * face)), Vector3(wide, 2.1, z1 - z0)), "way")
	if p.sides == 0 and _ways(p, 1).has(2) and p.balcony:                     # the stairs up the back
		var up: float = p.base + p.high + 0.6; var z: float = -(D * 0.5 + p.eaves + _deck(p) - DECK + 0.5 + 0.95 + 0.25); s.take(AABB(Vector3(minf(-1.0 * p.hand, p.hand * (1.0 + up / 0.72)), 0, z - 1.0), Vector3(2.0 + up / 0.72, up, 2.0)), "way")
	if p.garden > 0.0 and not p.through:
		var bx := _back_door(p); s.take(AABB(Vector3(bx - 0.9, 0, -front - p.garden - 1.0), Vector3(1.8, 2.0, p.garden + 1.4)), "way")


	if p.cliff > 0.0:                                                       # the rock, both sides
		for e in [-1.0, 1.0]: s.take(AABB(Vector3(e * (W * 0.5 + 0.35 + p.cliff * 0.5) - p.cliff * 0.5, -9.0, -front), Vector3(p.cliff, 9.0 + high, front + D * 0.5 + 0.25)), "wall")
	var floors := _floors(p, got); var stout := _stout(p)                     # and, floor by floor, its posts and the rails of its balconies
	for k in floors.size():
		var f: Dictionary = floors[k]; var tall := Vector3(stout * 2.0, f.h, stout * 2.0); var spots := PackedVector2Array(); var under: float = 0.0 if k == 0 else f.y - 0.3
		if p.sides == 0 and not (p.open and k == 0): s.take(AABB(Vector3(-f.w * 0.5, under, -f.d * 0.5), Vector3(f.w, f.y + f.h - under, f.d - (p.porch if k == 0 else 0.0))), "wall")
		if p.sides > 0:
			for i in p.sides: var a: float = TAU * (i + 0.5) / p.sides; spots.append(Vector2(sin(a), cos(a)) * f.d * 0.5 / cos(PI / p.sides))
		else:
			var count := _bays(p, f, k); var xs := _lines(f.w, count.x, true); var zs := _lines(f.d, count.y, p.style == "pagoda")
			for x in xs: spots.append(Vector2(x, zs[0])); spots.append(Vector2(x, zs[-1]))
			for i in range(1, zs.size() - 1): spots.append(Vector2(xs[0], zs[i])); spots.append(Vector2(xs[-1], zs[i]))
			if k == 0 and p.porch > 0.0: spots.append(Vector2(xs[0], f.d * 0.5 - p.porch)); spots.append(Vector2(xs[-1], f.d * 0.5 - p.porch))
		for q in spots: s.take(AABB(Vector3(q.x - stout, f.y, q.y - stout), tall), "post")
		if k + 1 < floors.size() and p.balcony and got.rail and f.nw > 2.5:
			var hw: float = f.nw * 0.5 + _deck(p) - 0.1; var hd: float = f.nd * 0.5 + _deck(p) - 0.1; var y: float = f.next
			for e in [-1.0, 1.0]:
				s.take(AABB(Vector3(-hw, y, e * hd - 0.06), Vector3(hw * 2.0, 0.9, 0.12)), "rail"); s.take(AABB(Vector3(e * hw - 0.06, y, -hd), Vector3(0.12, 0.9, hd * 2.0)), "rail")


static func _stout(p: Dictionary) -> float:
	return 0.17 + 0.012 * p.storeys if p.sides > 0 else 0.17 + 0.022 * p.storeys + (0.05 if p.style in ["temple", "gatehouse"] else 0.0)


## The walls and gates of the yards, front and back.
static func _claim_grounds(s, p: Dictionary) -> void:
	var m := _spans(p); var W: float = m.w; var D: float = m.d
	if p.shape == "courtyard":
		var z: float = plot(p).end.y - 0.7; var half := 0.0
		for q in _wings(p): half = maxf(half, absf(q[0].origin.x))
		s.take(AABB(Vector3(-half, 0, z - 0.2), Vector3(half * 2.0, 2.6, 0.4)).grow(0.3), "fence"); s.take(AABB(Vector3(-2.1, 0, z - 0.7), Vector3(4.2, 3.4, 1.4)), "gate")
	if p.garden > 0.0:
		var bx := _back_door(p); var x0: float = -W * 0.5 - 0.3; var x1: float = W * 0.5 + 0.3; var back: float = -D * 0.5 - 0.45 - p.garden
		for x in [x0, x1]: s.take(AABB(Vector3(x - 0.18, 0, back), Vector3(0.36, 1.9, p.garden + 0.15)), "fence")
		s.take(AABB(Vector3(x0, 0, back - 0.18), Vector3(x1 - x0, 1.9, 0.36)), "fence"); s.take(AABB(Vector3(bx - 2.05, 0, back - 1.25), Vector3(4.1, 3.2, 3.25)), "gate")


## Stand a piece in the first of these [spots] where nothing's in its way ([but]: what it's allowed to touch). It's drawn
## and measured, so it works for any piece, your own models too; if there's no room for it anywhere it's left out.
## -1 if so, else which spot it got. (A spot's a Transform3D, or [a Transform3D, a size to try there].)
static func _place(s, piece: Dictionary, size: Vector3, spots: Array, look: Dictionary, but: Array = []) -> int:
	var n: int = s._next; s._next += 1; var noted: bool = s.open and not s.low       # (nobody sees indoors from far off)
	if not s.open: n += 1000; s._next -= 1; s._next_in += 1; n += s._next_in
	if piece.is_empty():
		if noted: s.chosen.append(-1)
		return -1
	var dice := RandomNumberGenerator.new(); var got := -1; var seed_ := hash("%d %d %s" % [s.lumps.seed, n, piece.name]); var soft: bool = piece.name in PIECES.SOFT
	if s.low:
		got = s.chosen[n] if n < s.chosen.size() else -1
		if got >= 0: dice.seed = seed_; s.at = spots[got][0] if spots[got] is Array else spots[got]; PIECES.draw(piece, s, spots[got][1] if spots[got] is Array else size, dice, look)
	else:
		for i in spots.size():
			dice.seed = seed_; s.at = spots[i][0] if spots[i] is Array else spots[i]; var was: Dictionary = s.begin(); var seen: int = s.watch.size() if s.watch != null else 0
			PIECES.draw(piece, s, spots[i][1] if spots[i] is Array else size, dice, look)
			if soft: s.wrap(was)
			var box: AABB = s.reach(was)
			if s.meets(box, but + (["post", "fence", "rail"] if soft else []), 0.03) == "":
				got = i; s.taken.append([box, piece.slot])
				break
			s.undo(was)
			if s.watch != null: s.watch.resize(seen)
		if noted: s.chosen.append(got)
	s.at = Transform3D.IDENTITY
	return got


## Spots at each of these x and z, facing [turn] round.
static func _spots(xs: Array, zs: Array, y := 0.0, turn := 0.0) -> Array:
	var out := []
	for z in zs:
		for x in xs: out.append(Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z)))
	return out


const DECK := 1.2                         # how far a balcony stands out: wide enough for Casey
const FLIGHT := 1.55                      # and the stairs
const SPARE := 0.20                       # and the hole they come up through is so much wider than they are (Larry's box doesn't turn with him, and a house may stand at any angle)

## Every floor of a part: its size, where it is, and the stairs up from it (none, if there's nowhere to put them).
static func _floors(p: Dictionary, got: Dictionary) -> Array:
	var span := _spans(p); var w: float = span.w; var d: float = span.d; var y: float = p.base; var out := []; var n: int = p.sides
	var rim := 0.62 if got.bracket.get("name", "") == "stacked" else 0.34; var angle := 0.75
	for k in int(p.storeys):
		var h: float = p.high * (1.0 if k == 0 else 0.92); var nw: float = w * (1.0 - p.shrink); var nd: float = maxf(d - (w - nw), d * 0.55) if n == 0 else d * (1.0 - p.shrink)
		var up: float = 0.45 + (w - nw) * 0.28 if n == 0 else 0.45 + (d - nd) * 0.28
		var f := {"w": w, "d": d, "y": y, "h": h, "rim": rim, "up": up, "nw": nw, "nd": nd, "next": y + h + rim + up, "stairs": {}, "open": false}
		f.open = p.walk_in and not p.through and not p.open and (k == 0 or not out[-1].stairs.is_empty())
		if f.open and k + 1 < int(p.storeys):
			var rise: float = f.next - y
			if n == 0:
				var dir: float = p.hand * (1 if k % 2 == 0 else -1); var side := -1.0 if k % 2 == 0 else 1.0
				var top: float = nw * 0.5 - 0.2 - 1.25; var low_: float = w * 0.5 - 0.2 - 1.3; var run := minf(rise / 0.74, top + low_); var wide := minf(FLIGHT, nd * 0.36)
				if rise / run < 1.0 and wide > 1.25:
					var z: float = side * (nd * 0.5 - 0.12 - wide * 0.5); var far_: float = side * (nd * 0.5 + 0.6)
					var x0: float = dir * (top - run) + dir * 0.5; var x1: float = dir * top
					f.stairs = {"path": PackedVector3Array([Vector3(dir * (top - run), y, z), Vector3(dir * top, f.next, z)]), "wide": wide, "dir": dir, "side": side,
						"hole": PackedVector2Array([Vector2(x0, far_), Vector2(x1, far_), Vector2(x1, z - side * (wide * 0.5 + SPARE)), Vector2(x0, z - side * (wide * 0.5 + SPARE))])}
			else:                                                        # round and round, for a tower
				var wide := minf(FLIGHT - 0.2, nd * 0.5 * 0.52); var mid: float = nd * 0.5 - 0.16 - wide * 0.5; var turn: float = rise / 0.76 / mid
				if wide > 1.1 and turn < 4.6:
					var path := PackedVector3Array(); var many := maxi(6, int(turn / 0.24)); var hole := PackedVector2Array()
					for i in many + 1:
						var t := float(i) / many; path.append(Vector3(sin(angle + turn * t) * mid, lerpf(y, f.next, t), cos(angle + turn * t) * mid))
					for i in many + 1:
						var t := lerpf(0.10, 1.0, float(i) / many); hole.append(Vector2(sin(angle + turn * t), cos(angle + turn * t)) * (nd * 0.5 / cos(PI / n) + 0.4))
					for i in many + 1:
						var t := lerpf(1.0, 0.10, float(i) / many); hole.append(Vector2(sin(angle + turn * t), cos(angle + turn * t)) * (mid - wide * 0.5))
					f.stairs = {"path": path, "wide": wide, "hole": hole, "end": angle + turn}
					angle += turn + 0.62
		out.append(f)
		w = nw; d = nd; y = f.next
	return out


## The middle of the bay a door goes in, along a face of a floor.
static func _middle(p: Dictionary, f: Dictionary, k: int, face: int) -> float:
	var n := _bays(p, f, k); var across := face % 2 == 0
	var xs := _lines(f.w if across else f.d, n.x if across else n.y, across or p.style == "pagoda"); var i := (xs.size() - 1) / 2
	return (xs[i] + xs[i + 1]) * 0.5


## And the front door on the ground: 0, or to one side with an even number of bays.
static func _door_at(p: Dictionary) -> float:
	if p.sides > 0 or p.bays % 2 == 1: return 0.0
	var span := _spans(p); return _middle(p, {"w": span.w, "d": span.d}, 0, 0)


static func _bays(p: Dictionary, f: Dictionary, k: int) -> Vector2i:
	if k > 0 and f.w / p.bays < 1.35:
		return Vector2i(maxi(1, p.bays - 2), maxi(1, p.deep - (2 if p.style == "pagoda" else 1)))
	return Vector2i(p.bays, p.deep)


static func _outline(w: float, d: float, sides := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	if sides == 0:
		return PackedVector2Array([Vector2(-w, -d) * 0.5, Vector2(w, -d) * 0.5, Vector2(w, d) * 0.5, Vector2(-w, d) * 0.5])
	for i in sides: out.append(Vector2(sin(TAU * (i + 0.5) / sides), cos(TAU * (i + 0.5) / sides)) * d * 0.5 / cos(PI / sides))
	return out


## Where a floor lets you out onto its balcony. (-1: nowhere)
static func _way_out(p: Dictionary, floors: Array, k: int) -> int:
	if p.shape != "plain" and p.shape != "tee" and k > 0 and floors[k].open and p.balcony:       # (there's a roof in the way at the sides)
		return -1 if not floors[k].stairs.is_empty() else 0 if k % 2 == 1 else 2
	if p.cliff > 0.0 and k > 0 and not p.through: return 0                 # (out onto the walk)
	if k == 0 or not floors[k].open or not p.balcony:
		return -1
	if p.sides > 0:
		return posmod(roundi((floors[k - 1].stairs.end + 0.35) / (TAU / p.sides)), p.sides)
	return 0 if floors[k].stairs.is_empty() and k % 2 == 1 else (1 if p.hand * (1 if k % 2 == 1 else -1) > 0 else 3)


## The stairs themselves, the hole they come up through, and a rail round it.
static func _flight(s, p, got, r, look, f: Dictionary, k: int) -> void:
	var st: Dictionary = f.stairs; var path: PackedVector3Array = st.path; var wide: float = st.wide; s.at = Transform3D.IDENTITY
	s.open = false; s.floor_y = -50.0; s.storey = 100.0
	for i in path.size() - 1:
		var a := path[i]; var b := path[i + 1]; var on := (b - a) * (0.04 if path.size() > 2 else 0.0)
		s.ramp(a - on, b + on, wide)
		var flat := Vector3(b.x - a.x, 0, b.z - a.z); var dir := flat.normalized(); var n := maxi(1, int((b.y - a.y) / (0.7 if s.low else 0.19)))
		var turn := Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
		for j in n:
			var q := a.lerp(b, (j + 0.55) / n); s.box(Vector3(flat.length() / n + 0.06 + (0.14 if path.size() > 2 else 0.0), 0.06, wide), q - Vector3(0, 0.05, 0), "floor", turn)
		for e in [-1.0, 1.0]:
			var out: Vector3 = turn.z * e * (wide * 0.5 - 0.04); s.beam(a + out - Vector3(0, 0.14, 0), b + out - Vector3(0, 0.14, 0), 0.07, 0.24, "wood")
	if path.size() == 2: _cupboard(s, p, st, k); _keep_to(s, f)
	if s.low: return
	if path.size() == 2:                                                     # a rail on the open side, from where your head's level with it
		var in_ := Vector3(0, 0, -st.side * (wide * 0.5 + 0.02)); var a := path[0].lerp(path[1], 0.12); var b := path[1]
		s.beam(a + in_ + Vector3(0, 0.85, 0), b + in_ + Vector3(0, 0.85, 0), 0.08, 0.08, "wood")
		for i in 5: s.stand(Vector3(0.07, 0.85, 0.07), a.lerp(b, i / 4.0) + in_, "wood")
	# upstairs, a rail along the edge of the hole
	var h: PackedVector2Array = st.hole; var y: float = f.next
	var inner := [[h[3], h[2]], [h[0], h[3]]] if path.size() == 2 else []
	if path.size() > 2:
		for i in range(h.size() / 2, h.size() - 1): inner.append([h[i], h[i + 1]])
		inner.append([h[-1], h[0].limit_length(f.nd * 0.5 - 0.1)])
	else:
		inner[1][0].y = st.side * (f.nd * 0.5 - 0.1)
	for q in inner:
		var a := Vector3(q[0].x, y, q[0].y); var b := Vector3(q[1].x, y, q[1].y); var dir := (b - a).normalized()
		s.at = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), (a + b) * 0.5)
		if a.distance_to(b) > 0.7: PIECES.draw(got.rail, s, Vector3(a.distance_to(b), 0.8, 0.08), r, look)
		else:
			s.box(Vector3(a.distance_to(b) + 0.04, 0.07, 0.07), Vector3(0, 0.8, 0), "wood"); s.stand(Vector3(0.05, 0.8, 0.05), Vector3.ZERO, "wood")
		s.solid(Vector3(a.distance_to(b), 0.8, 0.08), Vector3(0, 0.4, 0))
	s.at = Transform3D.IDENTITY; s.open = true


## Downstairs: the middle of what's left between the stairs and the front of the house.
static func _lane(p: Dictionary, f: Dictionary) -> float: return (f.stairs.path[0].z - f.stairs.side * f.stairs.wide * 0.5 + f.d * 0.5 - p.porch - 0.12) * 0.5


## Boarded in under the stairs, as far along as there's no room for a llama's head: otherwise that's where it gets stuck.
static func _cupboard(s, p, st: Dictionary, k: int) -> void:
	var a: Vector3 = st.path[0]; var b: Vector3 = st.path[1]; var rise := b.y - a.y; var run := b.x - a.x; var till := minf((HEAD + 0.26) / rise, 0.86); var in_: float = -st.side * (st.wide * 0.5 - 0.06)
	if k == 0 and p.garden > 0.0 and p.sides == 0 and st.side < 0.0:                    # (not across the way out at the back)
		var bx := (_back_door(p) - signf(run) * 0.95 - a.x) / run; if bx > 0.0: till = minf(till, bx)
	var from := 0.32 / rise; if till < from + 0.1: return
	var many := maxi(2, roundi(absf(run) * (till - from) / (0.46 if s.low else 0.23))); var wide := absf(run) * (till - from) / many
	for i in many:
		var u := from + (till - from) * (i + 0.5) / many; var high := rise * (u - (till - from) * 0.5 / many) - 0.18
		if high > 0.06: s.stand(Vector3(wide - (0.0 if s.low else 0.012), high, 0.05), Vector3(a.x + run * u, a.y, a.z + in_ - signf(in_) * (0.0 if i % 2 else 0.008)), "wood")
	var x := a.x + run * till; var top := rise * till - 0.18; s.stand(Vector3(0.05, top, st.wide - 0.1), Vector3(x, a.y, a.z), "wood")
	if not s.low: s.stand(Vector3(0.09, top, 0.09), Vector3(x, a.y, a.z + in_), "wood"); s.egg(Vector3(x - run * 0.05, a.y + 0.92, a.z + in_ - signf(st.side) * 0.05), Vector3(0.035, 0.035, 0.035), "gold")
	var ring := PackedVector3Array()
	for z in [a.z - st.wide * 0.5, a.z + st.wide * 0.5]: ring.append_array([Vector3(a.x + run * from, a.y, z), Vector3(x, a.y, z), Vector3(x, a.y + top + 0.1, z)])
	s.hull(ring)


## What keeps you on the stairs, so you don't come up with your head under the edge of the hole: the rail, that you can lean on (and jump over), and on the other side the bit between the stairs and the wall, where
## the wall upstairs stands further in than the one down here.
static func _keep_to(s, f: Dictionary) -> void:
	var st: Dictionary = f.stairs; var a: Vector3 = st.path[0]; var b: Vector3 = st.path[1]; var out: float = st.side; var half: float = st.wide * 0.5; var ring := PackedVector3Array()
	var from := minf((HEAD + 0.05) / (b.y - a.y), 0.7)                      # (from where whoever's down there can walk under it, and it starts a bit wide, or it'd stop them instead)
	for part in [[from, SPARE + 0.30, from + 0.16, SPARE], [from + 0.16, SPARE, 1.0, SPARE]]:
		ring = PackedVector3Array()
		for e in 2: for z: float in [-0.04, 0.02]: for y: float in [-0.05, 0.85]: ring.append(a.lerp(b, part[e * 2]) + Vector3(0, y, -out * (half + part[e * 2 + 1] + z)))
		s.hull(ring)
	var wall: float = f.d * 0.5 - 0.12; var edge: float = absf(a.z) + half
	if wall - edge < 0.04: return
	ring = PackedVector3Array()
	for y: float in [a.y, b.y - 0.12]: ring.append_array([Vector3(a.x, y, out * (wall + 0.05)), Vector3(lerpf(a.x, b.x, 0.28), y, out * edge), Vector3(b.x, y, out * edge), Vector3(b.x, y, out * (wall + 0.05))])
	s.hull(ring)


## What's in a room: goods on the wall, something to sit round or sleep in, a rug, a lamp. Kept clear of the stairs, the ways through and each other.
static func _room(s, p, got, r, look, f: Dictionary, k: int, before: Dictionary) -> void:
	s.open = false; s.floor_y = f.y; s.storey = f.h
	var hx: float = f.w * 0.5 - 0.12; var hz: float = f.d * 0.5 - 0.12; var porch: float = p.porch if k == 0 else 0.0; var hand: float = p.hand * (1.0 if k % 2 == 1 else -1.0); var y: float = f.y      # (hand: the end the stairs come up and go on from. Keep it clear)
	if k == 0:
		s.lamp(Vector3(0, y + f.h - 0.7, -porch * 0.5))
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + f.h - 0.06, -porch * 0.5)); PIECES.draw(PIECES.pick("hanging", p.style, r, "round_lantern"), s, Vector3.ONE, r, look)
	if s.low:
		s.at = Transform3D.IDENTITY; s.open = true
		return
	look = look.merged({"ceiling": f.h}, true); var trade: String = p.trade; var outside: Array = s.taken; var hush := []; var things := func(want: Variant) -> Dictionary: return PIECES.pick("room", p.style, r, want)
	s.taken = outside.filter(func(t): return t[1] in ["post", "door"]).map(func(t): return [t[0].grow((0.3 if p.stone else 0.12) if t[1] == "post" else 0.0), t[1]]); s.at = Transform3D.IDENTITY                              # (indoors is its own world: the walls, the ways through, the stairs)
	var tall: float = f.h; var far_: float = 40.0
	for q in [Vector3(hx + far_, 0, 0), Vector3(-hx - far_, 0, 0), Vector3(0, 0, hz - porch + far_), Vector3(0, 0, -hz - far_)]: s.take(AABB(q + Vector3(-far_, y, -far_), Vector3(far_ * 2.0, tall, far_ * 2.0)), "wall")
	if p.sides > 0:                                                        # (its corners are cut off)
		for i in p.sides:
			var a: float = TAU * i / p.sides; var u := Vector3(sin(a), 0, cos(a)) * (hz + 1.0); s.take(AABB(u + Vector3(-0.9, y, -0.9), Vector3(1.8, tall, 1.8)), "wall")
	else:
		for x in _lines(f.w, _bays(p, f, k).x, true):
			var stout := _stout(p) * (1.75 if k == 0 else 1.1)
			for z in [f.d * 0.5 - porch, -f.d * 0.5]: s.take(AABB(Vector3(x - stout, y, z - stout), Vector3(stout * 2.0, tall, stout * 2.0)), "post")
		for z in _lines(f.d, _bays(p, f, k).y, p.style == "pagoda"):
			var stout := _stout(p) * (1.75 if k == 0 else 1.1)
			for x in [f.w * 0.5, -f.w * 0.5]: s.take(AABB(Vector3(x - stout, y, z - stout), Vector3(stout * 2.0, tall, stout * 2.0)), "post")
		if k == 0 and p.open_front: s.take(AABB(Vector3(-hx, y, hz - porch - 0.6), Vector3(hx * 2.0, tall, 0.7)), "way")
	if k == 0 and p.garden > 0.0 and p.sides == 0: var bx := _back_door(p); s.take(AABB(Vector3(bx - 0.8, y, -hz), Vector3(1.6, 2.0, 1.5)), "way")
	if k == 0: s.take(AABB(Vector3(-0.85, y, -0.9), Vector3(1.7, 2.0, hz - porch + 0.9)), "way")
	else:
		for face in 4:
			var out: float = hz if face % 2 == 0 else hx; s.at = Transform3D(Basis(Vector3.UP, PI * 0.5 * face), Vector3(0, y, 0))
			if _ways(p, k).has(face) or p.balcony: s.take(AABB(Vector3(-0.8, 0, out - 1.4), Vector3(1.6, 2.0, 1.4)), "way")
	s.at = Transform3D.IDENTITY
	for st in [f.stairs, before]:                                          # the stairs up, and the hole the last ones came up through
		if st.is_empty(): continue
		var lo: Vector3 = st.path[0]; var hi_: Vector3 = st.path[-1]; var box := AABB(Vector3(lo.x, y, lo.z), Vector3.ZERO)
		for q in st.path: box = box.expand(Vector3(q.x, y, q.z))
		box = box.grow(st.wide * 0.5 + 0.05); box.position.y = y; box.size.y = 2.0; s.take(box, "stairs")
		var end: Vector3 = lo if st == f.stairs else hi_; var on := Vector3(hi_.x - lo.x, 0, hi_.z - lo.z).normalized() * (-1.0 if st == f.stairs else 1.0)
		if st.path.size() == 2: s.take(AABB(Vector3(end.x + on.x * 0.75 - 0.75, y, end.z - 0.75), Vector3(1.5, 2.0, 1.5)), "way")
	if p.sides == 0:
		var back := Transform3D(Basis.IDENTITY, Vector3(0, y, -hz)); var ends := []; var small := Vector3(1.6, 1.0, 0.9)
		for e in [-hand, hand]:
			for z in [(hz - porch) * 0.38, 0.0, -hz * 0.4]: ends.append(Transform3D(Basis(Vector3.UP, -e * PI * 0.5), Vector3(e * hx, y, z)))
		if f.stairs.is_empty() and before.is_empty() and not p.garden > 0.0:           # one floor: shelves right along the back
			_shelf(s, trade if trade != "" else "general", Vector2(minf(hx * 1.5, 5.0), 2.4), [back], r)
		if trade != "":                                                                   # and on the end wall, away from the foot of the stairs
			_shelf(s, trade, Vector2(minf(hz * 0.95, 2.2), 2.3), ends, r)
		else:
			_place(s, things.call({"stove": 2.0, "trunks": 2.0, "casks": 1.0}), small, ends.map(func(t: Transform3D): return t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.42))), look)
		if not f.stairs.is_empty() and f.stairs.path.size() == 2:                         # what's kept under the stairs, at the tall end
			var st: Dictionary = f.stairs; var spots := []; var kept: Dictionary = things.call({"trunks": 1.0, "casks": 2.0} if p.trade in ["booze", "honey", "tea"] else {"trunks": 2.0, "casks": 1.0})
			for in_ in [0.62, 0.8, 1.0, 1.2]: spots.append(Transform3D(Basis(Vector3.UP, 0.0 if st.side < 0.0 else PI), Vector3(st.path[1].x - st.dir * in_, y, st.side * (hz - (0.62 if kept.get("name", "") == "casks" else 0.40)))))
			_place(s, kept, small, spots, look, ["stairs"])
		var corners := []
		for x in [-hand, hand]:
			for z in [hz - porch - 0.95, -hz + 0.95]:
				for in_ in [1.15, 1.45, 1.8]: corners.append(Transform3D(Basis(Vector3.UP, 0.0 if z > 0.0 else PI), Vector3(x * (hx - in_), y, z)))
		var many := 0 if hx < 2.4 or p.open_front and k == 0 and hx < 4.0 else 1 if hx < 4.4 else 2
		for i in many:
			_place(s, things.call({"low_table": 3.0, "stove": 1.0} if trade != "" and i > 0 else {"low_table": 1.0} if trade != "" else {"low_table": 2.0, "nest": 2.0}), Vector3(1.8, 1.0, 1.6), corners, look)
		var side_z: float = signf(f.stairs.side) if not f.stairs.is_empty() else -1.0                              # pictures along the wall with the stairs or the one behind
		for e in [-1.0, 0.0, 1.0]:
			if r.randf() < 0.6 and k > 0 or k == 0 and e == 0.0:
				_place(s, things.call("scroll"), Vector3(0.7, 1.3, 0.05), [Transform3D(Basis(Vector3.UP, 0.0 if side_z < 0.0 else PI), Vector3(e * hx * 0.62, y + f.h * 0.60, side_z * (hz + 0.02)))], look, ["wall", "stairs", "way"])
		s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + 0.055, -porch * 0.5))
		s.box(Vector3(1.9, 0.012, 1.25), Vector3.ZERO, "cloth"); s.box(Vector3(1.7, 0.016, 1.05), Vector3.ZERO, "straw"); s.box(Vector3(1.5, 0.020, 0.85), Vector3.ZERO, "cloth_blue")
	else:
		s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + 0.055, 0)); s.turned(PackedVector2Array([Vector2(0.9, 0), Vector2(0.9, 0.012), Vector2(0, 0.012)]), Vector3.ZERO, "cloth", 20); s.turned(PackedVector2Array([Vector2(0.7, 0.012), Vector2(0.7, 0.018), Vector2(0, 0.018)]), Vector3.ZERO, "straw", 20)
		if f.d > 6.5 and k == 0:
			var spots := []
			for a in [-0.75, 0.75, -2.3, 2.3]: spots.append(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * hz * 0.60 + Vector3(0, y, 0)))
			_place(s, things.call({"nest": 2.0, "low_table": 1.0}), Vector3(1.6, 1.0, 1.4), spots, look)
	s.taken = outside
	s.at = Transform3D.IDENTITY; s.open = true
	if k == 0: s.socket("inside", Vector3(0, y, -porch * 0.5))


## Shelves of something, against the first of these walls that has room.
static func _shelf(s, trade: String, size: Vector2, spots: Array, r) -> void:
	for spot in spots:
		s.at = spot
		if s.meets(s._now * AABB(Vector3(-size.x * 0.5, 0, 0.02), Vector3(size.x, size.y, 0.42)), ["post"]) != "": continue
		s.take(AABB(Vector3(-size.x * 0.5, 0, 0), Vector3(size.x, size.y, 0.42)), "shelf"); GOODS.shelves(s, trade, size, r); s.solid(Vector3(size.x, size.y, 0.34), Vector3(0, size.y * 0.5, 0.17))
		break
	s.at = Transform3D.IDENTITY


## One part of the place: its footing, its storeys and its roof.
static func _one(s, p: Dictionary, got: Dictionary, r: RandomNumberGenerator) -> void:
	var span := _spans(p)
	var look := {"style": p.style, "storey": 0, "lit": p.lit, "walk_in": p.walk_in, "rich": p.rich, "legs": p.legs, "snow": p.snow,
		"trade": p.trade if p.trade != "" else "general", "sill": got.sill, "green": p.green, "fits": p.fits, "ajar": p.ajar, "bloom": p.bloom, "lantern": p.lanterns, "drape": got.drape if p.has.drape else {}}
	var W: float = span.w; var D: float = span.d; p["slopes_from"] = s.slopes.size()
	var y: float = p.base
	# the ground it stands on
	s.at = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var foot := Vector3(W + 0.9, p.base, D + 0.9)
	s.floor_y = -maxf(0.0, p.legs - p.base); s.storey = maxf(1.2, p.legs * 3.2)
	var under: float = p.legs - p.base                              # (on a slope: down to the low corner)
	if p.sides > 0:
		var far_: float = foot.z * 0.5 / cos(PI / p.sides)
		s.prism(p.sides, far_ - 0.06, -under, p.base - 0.12, "stone"); s.prism(p.sides, far_ + 0.03, p.base - 0.14, p.base, "trim_stone")
		_round_solid(s, p.sides, foot.z * 0.5, -under, p.base)
	else:
		if under > 0.01 and not got.base.name in ["timber_deck", "staddles"]:
			s.stand(Vector3(foot.x - 0.06, under, foot.z - 0.06), Vector3(0, -under, 0), "stone")
		PIECES.draw(got.base, s, foot, r, look)
		if not got.base.name in ["timber_deck", "staddles"]: s.block_foot(Vector3(foot.x - 0.36, foot.y + maxf(under, 0.0), foot.z - 0.36), Vector3(0, -maxf(under, 0.0), 0))
		s.solid(Vector3(foot.x, p.base + under, foot.z), Vector3(0, (p.base - under) * 0.5, 0))
	if p.base > 0.12 and not (p.pieces.get("steps", "") is String and p.pieces.get("steps", "") == "none"):      # (none: a walk comes right up to it)
		var run: float = maxf(0.5, p.base * 1.55); var off := _door_at(p); var wide: float = minf(p.bay * (1.25 if off == 0.0 else 0.96), foot.x * 0.8)
		for face in ([1.0, -1.0] if p.through else [1.0]):
			s.at = Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI), Vector3(off, 0, face * foot.z * 0.5))
			PIECES.draw(got.steps, s, Vector3(wide, p.base, run), r, look)
			s.ramp(Vector3(0, 0.0, run + 0.12), Vector3(0, p.base, 0.0), wide)
	s.at = Transform3D.IDENTITY
	if not p.get("part", false):
		s.socket("steps", Vector3(_door_at(p), 0, foot.z * 0.5 + p.base * 1.55 + 0.6))
	if p.has.bank and not got.base.name in ["timber_deck", "staddles"]:
		_bank(s, p, foot)
	if p.sides > 0:
		_round(s, p, got, r, look, D)
		_extras(s, p, got, r, look, D, D)
		s.at = Transform3D.IDENTITY
		return
	# storey by storey
	var floors := _floors(p, got); var none := PackedVector2Array(); var hole := none
	if not p.get("part", false):
		s.go(Vector3(0, 0, foot.z * 0.5 + p.base * 1.55 + 1.2))
	for k in floors.size():
		var f: Dictionary = floors[k]; var w: float = f.w; var d: float = f.d; var h: float = f.h; var nw: float = f.nw; var nd: float = f.nd
		look.storey = k; look.walk_in = f.open; y = f.y
		var way := _way_out(p, floors, k)
		s.floor_y = y; s.storey = h
		if f.open and not s.low: s.mark()
		_storey(s, p, got, r, look, f, k, hole, way)
		if f.open and not s.low:
			var back: float = p.porch if k == 0 else 0.0; s.indoors(AABB(Vector3(-w * 0.5 + 0.04, y - 0.1, -d * 0.5 + 0.04), Vector3(w - 0.08, h + 0.2, d - 0.08 - back)))
		for q in [Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
			s.tie(Vector3(q.x * (w + 0.5), y + h - 0.12, q.y * (d + 0.5)))
		if f.open:
			_room(s, p, got, r, look, f, k, floors[k - 1].stairs if k > 0 else {})
			if k == 0:
				var mid := _door_at(p); s.go(Vector3(mid, y, d * 0.5 - p.porch + 0.9)); s.go(Vector3(mid, y, _lane(p, f) if not f.stairs.is_empty() else d * 0.5 - p.porch - 1.1))
			if not f.stairs.is_empty():
				var st: Dictionary = f.stairs; var a: Vector3 = st.path[0]; var b: Vector3 = st.path[1]
				s.go(Vector3(a.x - st.dir * 0.7, y, _lane(p, f) if k == 0 else 0.0)); s.go(a - Vector3(st.dir * 0.7, 0, 0)); s.go(b + Vector3(st.dir * 0.7, 0, 0))
		y += h
		s.floor_y = y - 50.0; s.storey = 100.0
		hole = f.stairs.get("hole", none)
		_eaves(s, p, got, r, look, w, d, y, f.rim, hole)
		y += f.rim
		if k == floors.size() - 1:
			_roof(s, p, got, r, look, w, d, y)
		else:
			var deck: bool = p.balcony and not got.rail.is_empty() and nw > 2.5; var ways := _ways(p, k + 1)
			if p.stone:                                                  # straight up: a band of the wall, and (in a cliff) a walk along the front of the next floor
				for e in [-1.0, 1.0]: s.box(Vector3(w + 0.2, f.up + 0.1, 0.2), Vector3(0, y + f.up * 0.5, e * d * 0.5), "masonry"); s.box(Vector3(0.2, f.up + 0.1, d - 0.2), Vector3(e * w * 0.5, y + f.up * 0.5, 0), "masonry")
				if p.cliff > 0.0:
					if p.porch > 0.0: s.box(Vector3(w, f.up + f.rim + 0.1, p.porch + 0.1), Vector3(0, y + (f.up - f.rim) * 0.5, d * 0.5 - p.porch * 0.5), "masonry")
					if not p.through: ROCK.gallery(s, got.rail, w - 0.1, d * 0.5 + 0.08, f.next, r, look)
			elif deck and p.get("bare_decks", []).has(k + 1):           # no roof under this balcony (somebody walks on to it from the hill behind): a band of wood, and struts
				s.ring(_outline(w + 0.24, d + 0.24), _outline(w - 0.3, d - 0.3), y, f.next - 0.14, "bark"); var out_ := Vector2(nw * 0.5 + _deck(p) - 0.2, nd * 0.5 + _deck(p) - 0.2)
				for face in 4:
					var n: int = p.bays + 1 if face % 2 == 0 else p.deep + 1; var long: float = w if face % 2 == 0 else d; var half: float = (d if face % 2 == 0 else w) * 0.5; var far: float = out_.y if face % 2 == 0 else out_.x; s.at = Transform3D(Basis(Vector3.UP, PI * 0.5 * face), Vector3.ZERO)
					for i in n: var x: float = (float(i) / (n - 1) - 0.5) * (long - 0.3); s.beam(Vector3(x, f.next - 1.25, half + 0.12), Vector3(x, f.next - 0.20, far), 0.12, 0.14, "bark"); s.beam(Vector3(x, f.next - 0.20, half), Vector3(x, f.next - 0.20, far), 0.12, 0.13, "bark")
			else:                                                        # (under a balcony it ends a hand lower, or its ribs come up through the floor)
				_skirt(s, p, got, w, d, nw, nd, y, f.up - (0.26 if deck else 0.0), p.eaves + (_deck(p) - 0.7 if deck else 0.0))
				if deck: s.ring(_outline(nw + 0.16, nd + 0.16), _outline(nw - 0.1, nd - 0.1), f.next - 0.42, f.next - 0.13, "bark")
			y = f.next
			s.at = Transform3D.IDENTITY
			s.slab(_outline(nw + 0.3, nd + 0.3), y - 0.16, y, "wood", hole, true)
			if not hole.is_empty():
				_flight(s, p, got, r, look, f, k)
				for i in hole.size():                                   # the sides of the shaft, up through the roof space
					var q0 := hole[i]; var q1 := hole[(i + 1) % hole.size()]; var a := Vector3(q0.x, y - f.up - f.rim, q0.y); var b := Vector3(q1.x, y - f.up - f.rim, q1.y); var up_ := Vector3(0, f.up + f.rim - 0.1, 0)
					s.quad(b, a, a + up_, b + up_, "door"); s.quad(a, b, b + up_, a + up_, "door")
			if deck:
				_railing(s, got, r, look, nw + _deck(p) * 2.0 - 0.2, nd + _deck(p) * 2.0 - 0.2, y - 0.02, 0.85, 2.2, ways)
				s.ring(_outline(nw + _deck(p) * 2.0, nd + _deck(p) * 2.0), _outline(nw - 0.1, nd - 0.1), y - 0.14, y - 0.02, "floor", true)
				for e in ([] if s.low else [-1.0, 1.0]):                      # brackets under it
					for i in p.bays + 1:
						var x: float = (float(i) / p.bays - 0.5) * nw; s.beam(Vector3(x, y - 0.55, e * nd * 0.5), Vector3(x, y - 0.18, e * (nd * 0.5 + _deck(p) - 0.15)), 0.09, 0.12, "wood")
				if k == 0 and ways.has(2) and _ways(p.merged({"gaps": {}}, true), 1).has(2):
					_stairs(s, p, d, nd, y)
			if nw > 2.2 and not p.through and p.cliff <= 0.0:
				s.levels.append({"floor": k + 1, "part": p.get("index", 0), "at": s.home * Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), "half": Vector2(nw, nd) * 0.5 + Vector2.ONE * (_deck(p) if deck else 0.14), "sides": 0, "deck": deck, "inside": floors[k + 1].open})
				if floors[k + 1].open and deck:
					var face := _way_out(p, floors, k + 1); var turn := Basis(Vector3.UP, PI * 0.5 * face)
					if face >= 0:                                          # just inside the door, and outside it
						var mid := _middle(p, floors[k + 1], k + 1, face); var half: float = (nd if face % 2 == 0 else nw) * 0.5
						s.sockets["landing_%d" % (k + 1)] = s.home * (turn * Vector3(mid, 0, half - 0.8) + Vector3(0, y, 0))
						s.sockets["balcony_%d" % (k + 1)] = s.home * (turn * Vector3(mid, 0, half + _deck(p) * 0.5) + Vector3(0, y, 0))
	_extras(s, p, got, r, look, W, D)
	s.at = Transform3D.IDENTITY


## A many-sided one: the same pieces, a side at a time. [across] is flat side to flat side.
static func _round(s, p, got, r, look, _across: float) -> void:
	var n: int = p.sides; var stout := _stout(p); var floors := _floors(p, got); var none := PackedVector2Array(); var hole := none
	s.go(Vector3(0, 0, floors[0].d * 0.5 + 0.45 + p.base * 1.55 + 1.2))
	for k in floors.size():
		var f: Dictionary = floors[k]; var y: float = f.y; var h: float = f.h; var flat: float = f.d * 0.5; var side := 2.0 * flat * tan(PI / n); var far_ := flat / cos(PI / n)
		look.round = true; look.storey = k; look.walk_in = f.open; s.floor_y = y; s.storey = h
		var bays := maxi(1, int(side / 3.4)); var ways := _ways(p, k); var way := _way_out(p, floors, k)
		for i in n:
			var turn := Basis(Vector3.UP, TAU * i / n); var corner := TAU * (i + 0.5) / n
			s.at = Transform3D(Basis(Vector3.UP, corner), Vector3(sin(corner) * far_, y, cos(corner) * far_))
			PIECES.draw(got.post, s, Vector3(stout * 2.0, h, stout * 2.0), r, look)
			if p.open and k == 0:
				s.solid(Vector3(stout * 1.8, h, stout * 1.8), Vector3(0, h * 0.5, 0))
				if not p.get("ways", [0]).has(i) and got.rail:
					s.at = Transform3D(turn, turn * Vector3(0, 0, flat) + Vector3(0, y, 0))
					PIECES.draw(got.rail, s, Vector3(side - stout, 0.55, 0.1), r, look)
				continue
			for j in bays:
				s.at = Transform3D(turn, turn * Vector3((j - (bays - 1) * 0.5) * side / bays, 0, flat) + Vector3(0, y, 0))
				var size := Vector3(side / bays - (stout * 1.2 if bays == 1 else 0.0), h, 0.2)
				if (k == 0 and i == 0 or k > 0 and (ways.has(i) or way == i)) and j == bays / 2:
					var was: Dictionary = s.begin(); PIECES.draw(got.door if not got.door.get("name", "") in ["counter", "moon"] else PIECES.pick("door", p.style, r, "lattice"), s, size, r, look)
					if not s.low: s.taken.append([s.reach(was), "door"])
				elif (i % 2 == 0 or k > 0 or n < 9) and size.x > 0.9:
					PIECES.draw(got.window, s, size, r, look)
				else:
					PIECES.draw(got.wall, s, size, r, look)
			s.at = Transform3D.IDENTITY; s.tie(Vector3(sin(corner), 0, cos(corner)) * (far_ + 0.2) + Vector3(0, y + h - 0.12, 0))
		s.at = Transform3D.IDENTITY; s.open = false
		s.slab(_outline(0, f.d - 0.1, n), y, y + 0.05, "floor", hole)
		if not f.open and not (p.open and k == 0):
			s.prism(n, far_ * 0.5, y + 0.05, y + h, "dark")
			_round_solid(s, n, flat, y, y + h)
		if f.open:
			_room(s, p, got, r, look, f, k, floors[k - 1].stairs if k > 0 else {})
			if k == 0:
				s.go(Vector3(0, y, flat + 0.9)); s.go(Vector3(0, y, flat - 1.2))
			if not f.stairs.is_empty():
				var path: PackedVector3Array = f.stairs.path; var before := path[0] - (path[1] - path[0]).normalized() * 0.7; s.go(Vector3(before.x * 0.62, y, before.z * 0.62)); s.go(Vector3(before.x, y, before.z))
				for q in path: s.go(q)
				var on := (path[-1] - path[-2]).normalized() * 0.6; s.go(path[-1] + Vector3(on.x, 0, on.z))
		y += h; s.floor_y = y - 50.0; s.storey = 100.0; s.open = false
		hole = f.stairs.get("hole", none); var rim: float = f.rim
		s.slab(_outline(0, f.d - 0.1, n), y - 0.05, y + rim + 0.05, "post", hole)
		for i in n:
			var turn := Basis(Vector3.UP, TAU * i / n)
			s.at = Transform3D(turn, turn * Vector3(0, 0, flat) + Vector3(0, y, 0))
			if p.stone: s.box(Vector3(side + 0.1, 0.3 + rim + (0.0 if k == floors.size() - 1 else f.up), 0.2), Vector3(0, -0.1 + (rim + (0.0 if k == floors.size() - 1 else f.up)) * 0.5, 0), "masonry"); continue
			s.box(Vector3(side + 0.1, 0.3, 0.24), Vector3(0, -0.1, 0), "trim" if not s.low else "post")
			if not s.low and got.bracket:
				for u in ([] if p.stone else [-0.5, 0.0] if side > 1.6 else [-0.5]):
					s.at = Transform3D(turn, turn * Vector3(u * side, 0, flat) + Vector3(0, y + 0.02, 0))
					PIECES.draw(got.bracket, s, Vector3(0.5, rim, 0.55), r, look)
		s.at = Transform3D.IDENTITY; s.open = true
		y += rim
		var top: bool = k == floors.size() - 1; var next: float = 0.02 if top else f.nd * 0.5; var deck: bool = not top and p.balcony and not got.rail.is_empty() and next > 1.6
		var out: float = p.eaves + (0.5 if deck else 0.0); var up: float = (flat + p.eaves) * 0.62 * p.pitch * 1.25 if top else f.up
		if p.stone and top:
			ROCK.beehive(s, n, far_, y, r)
			continue
		var o := []; var inner := []
		for i in (0 if p.stone else n):
			var a := TAU * (i - 0.5) / n; var u := Vector3(sin(a), 0, cos(a)) / cos(PI / n)
			o.append(u * (flat + out) + Vector3(0, y, 0)); inner.append(u * (next + 0.06) + Vector3(0, y + up, 0))
		for i in o.size():
			var j := (i + 1) % n
			_slope(s, o[i], o[j], inner[j], inner[i], p.lift * 0.7, Vector2.ONE, 5)
		for i in o.size():
			_hip(s, o[i], inner[i], p.lift * 0.7, false)
		if top:
			if got.finial:
				s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + up - 0.12, 0))
				PIECES.draw(got.finial, s, Vector3(0.8, clampf(flat * 0.48, 1.0, 2.2), 0.8), r, look)
				s.at = Transform3D.IDENTITY
			continue
		y = f.next
		s.slab(_outline(0, f.nd + 0.3, n), y - 0.16, y, "wood", hole, true)
		if not hole.is_empty():
			_flight(s, p, got, r, look, f, k)
			for i in hole.size():
				var q0 := hole[i]; var q1 := hole[(i + 1) % hole.size()]; var a := Vector3(q0.x, y - f.up - rim, q0.y); var b := Vector3(q1.x, y - f.up - rim, q1.y); var up_ := Vector3(0, f.up + rim - 0.1, 0)
				s.quad(b, a, a + up_, b + up_, "door"); s.quad(a, b, b + up_, a + up_, "door")
		if next > 1.1:
			s.levels.append({"floor": k + 1, "part": 0, "at": Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), "half": Vector2.ONE * (next + (_deck(p) if deck else 0.12)), "sides": n, "deck": deck, "inside": floors[k + 1].open})
		if deck:
			var gone := _ways(p, k + 1); var wide: float = (next + _deck(p) - 0.1) * 2.0 * tan(PI / n)
			s.ring(_outline(0, f.nd + _deck(p) * 2.0, n), _outline(0, f.nd - 0.1, n), y - 0.14, y - 0.02, "floor", true)
			for i in n:
				var turn := Basis(Vector3.UP, TAU * i / n)
				s.at = Transform3D(turn, turn * Vector3(0, 0, next + _deck(p) - 0.1) + Vector3(0, y - 0.02, 0))
				if not gone.has(i):
					PIECES.draw(got.rail, s, Vector3(wide, 0.85, 0.1), r, look)
			s.at = Transform3D.IDENTITY


static func _round_solid(s, n: int, flat: float, y0: float, y1: float) -> void:
	for i in (n + 1) / 2 if n % 2 == 0 else n:
		s.at = Transform3D(Basis(Vector3.UP, TAU * i / n), Vector3.ZERO)
		s.solid(Vector3(2.0 * flat * tan(PI / n), y1 - y0, flat * 2.0), Vector3(0, (y0 + y1) * 0.5, 0))
	s.at = Transform3D.IDENTITY


## One floor: posts on the lines, and something between each pair.
static func _storey(s, p, got, r, look, f: Dictionary, k: int, hole: PackedVector2Array, way: int) -> void:
	var w: float = f.w; var d: float = f.d; var y: float = f.y; var h: float = f.h
	var count := _bays(p, f, k); var bays := count.x; var deep := count.y
	var xs := _lines(w, bays, true); var zs := _lines(d, deep, p.style == "pagoda")
	var thick := 0.2; var stout := _stout(p)
	var porch: float = p.porch if k == 0 else 0.0; var ways := _ways(p, k)
	s.at = Transform3D.IDENTITY
	if got.post.get("name", "") == "quoins":                            # (stone: only its corners are different)
		for x in [xs[0], xs[-1]]:
			for z in [zs[0], zs[-1]]: s.at = Transform3D(Basis.IDENTITY, Vector3(x, y, z)); PIECES.draw(got.post, s, Vector3(stout * 2.0, h, stout * 2.0), r, look)
		s.at = Transform3D.IDENTITY
		for x in xs.slice(1, -1):
			for e in [-1.0, 1.0]: s.stand(Vector3(stout * 1.3, h, thick), Vector3(x, y, e * d * 0.5), "masonry")
		for z in zs.slice(1, -1):
			for e in [-1.0, 1.0]: s.stand(Vector3(thick, h, stout * 1.3), Vector3(e * w * 0.5, y, z), "masonry")
	for x in (xs if got.post.get("name", "") != "quoins" else PackedFloat32Array()):      # the posts: all round, and the porch's own front row
		for z in ([zs[0], zs[-1]] if x != xs[0] and x != xs[-1] else Array(zs)):
			s.at = Transform3D(Basis.IDENTITY, Vector3(x, y, z))
			PIECES.draw(got.post, s, Vector3(stout * 2.0, h, stout * 2.0), r, look)
			if porch > 0.0 or p.open or p.through:
				s.solid(Vector3(stout * 1.8, h, stout * 1.8), Vector3(0, h * 0.5, 0))
	s.at = Transform3D.IDENTITY; s.past = Vector2(stout * 0.64, 0.04)
	if p.open and k == 0:                                            # a pavilion: posts, a rail round it, and the view
		if got.rail:
			_railing(s, got, r, look, w, d, y, 0.55, w / maxi(1, bays) * 0.9, p.get("ways", [0]))
		s.stand(Vector3(w, 0.04, d), Vector3(0, y, 0), "floor")
		return
	if p.garden > 0.0 and k == 0 and not p.through and not s.low:      # (a step down to the garden)
		var bx := _back_door(p); s.box(Vector3(2.3, y * 0.5, 0.8), Vector3(bx, y * 0.25, -d * 0.5 - 1.2), "trim_stone"); s.ramp(Vector3(bx, 0, -d * 0.5 - 1.9), Vector3(bx, y, -d * 0.5 - 0.4), 2.3)
	for face in 4:
		var front := face == 0; var back := face == 2
		var lines := xs if front or back else zs
		var n := lines.size() - 1
		var out: float = (d if front or back else w) * 0.5 - (porch if front else 0.0)
		var turn := Basis(Vector3.UP, [0.0, PI * 0.5, PI, -PI * 0.5][face])
		var side_kind: float = r.randf()
		var order_ := range(n); order_.sort_custom(func(i, j): return absi(i - n / 2) < absi(j - n / 2))      # (from the middle out: doors first)
		for i in order_:
			var a: float = lines[i]; var b: float = lines[i + 1]; var was: Dictionary = s.begin() if not s.low else {}; var door := false
			if not (front or back) and porch > 0.0:                      # the side walls stop at the porch
				if face == 1 and i == 0: a += porch if b - a > porch + 0.4 else 0.0
				if face == 3 and i == n - 1: b -= porch if b - a > porch + 0.4 else 0.0
			var size := Vector3(b - a - stout * 1.2, h, thick)
			s.at = Transform3D(turn, turn * Vector3((a + b) * 0.5, 0, out) + Vector3(0, y, 0))
			var middle: bool = i == n / 2 and n % 2 == 1 or n == 1 or (n % 2 == 0 and i == n / 2)
			if k > 0 and middle and ways.has(face):
				door = true; PIECES.draw(PIECES.pick("door", p.style, r, "lattice"), s, size, r, look)
			elif k > 0 and middle and way == face:
				door = true; PIECES.draw(PIECES.pick("door", p.style, r, {"lattice": 2.0, "panelled": 1.0}) if not p.stone else got.door, s, size, r, look)
			elif k == 0 and back and p.garden > 0.0 and not p.through and i == (n / 2 if absf(_back_door(p)) < 0.1 else (0 if p.hand > 0 else n - 1)):
				door = true; PIECES.draw(PIECES.pick("door", p.style, r, {"panelled": 1.0, "stable": 2.0} if not p.stone else "stone"), s, size, r, look)
			elif k == 0 and middle and (front or (back and p.through)):
				if p.through:
					s.stand(Vector3(size.x, 0.4, thick), Vector3(0, h - 0.4, 0), "post")   # a way through, no doors
				else:
					door = true; PIECES.draw(got.door if got.door.name != "counter" else PIECES.pick("door", p.style, r, {"curtain": 3.0, "lattice": 1.0} if look.walk_in else {"counter": 1.0}), s, size, r, look)
			elif p.through and k == 0 and (front or back):
				PIECES.draw(got.wall, s, size, r, look)
			elif front and k == 0 and p.open_front and size.x > 1.6:
				door = p.pieces.get("door") == null; PIECES.draw(PIECES.pick("door", p.style, r, {"counter": 3.0, "lattice": 1.0}) if p.pieces.get("door") == null else got.window, s, size, r, look)
			elif front or (p.airy and not back) or (k > 0 and not back) or p.style == "pagoda" or p.get("all_round", false):
				PIECES.draw(got.window, s, size, r, look) if size.x > 0.9 else PIECES.draw(got.wall, s, size, r, look)
			elif not back and side_kind < 0.55 and i == n / 2 and size.x > 1.2:
				PIECES.draw(got.window, s, size, r, look)
			else:
				PIECES.draw(got.wall, s, size, r, look)
			if door and not s.low: s.taken.append([s.reach(was), "door"])
	s.at = Transform3D.IDENTITY; s.past = Vector2(-0.02, -0.02)
	s.open = false
	s.slab(_outline(w - 0.1, d - 0.1), y, y + 0.05, "floor", hole)
	s.open = true
	if porch > 0.0 and p.porch_rail and got.rail:                      # the porch rail, open at the steps
		for i in xs.size() - 1:
			if i == (xs.size() - 1) / 2:
				continue
			s.at = Transform3D(Basis.IDENTITY, Vector3((xs[i] + xs[i + 1]) * 0.5, y, d * 0.5))
			PIECES.draw(got.rail, s, Vector3(xs[i + 1] - xs[i] - stout, 0.85, 0.1), r, look)
		s.at = Transform3D.IDENTITY
	if p.through and k == 0:                                           # the passage's own walls
		var mid := xs.size() / 2
		for x in [xs[mid - 1], xs[mid]]:
			s.stand(Vector3(thick, h, d - 0.3), Vector3(x, y, 0), "wall"); s.solid(Vector3(thick, h, d - 0.3), Vector3(x, y + h * 0.5, 0))
		s.box(Vector3(w - 0.2, 0.1, d - 0.2), Vector3(0, y + h - 0.05, 0), "wood")
	if porch > 0.0 and not p.open and not p.through:                   # the corners behind the porch
		for x in [xs[0], xs[-1]]:
			s.at = Transform3D(Basis.IDENTITY, Vector3(x, y, d * 0.5 - porch)); PIECES.draw(got.post, s, Vector3(stout * 1.6, h, stout * 1.6), r, look)
		for i in range(1, xs.size() - 1):                                     # (and between the panels, where they'd leave a gap)
			s.at = Transform3D(Basis.IDENTITY, Vector3(xs[i], y, d * 0.5 - porch)); s.stand(Vector3(stout * 2.0 + 0.04, h, thick + 0.1), Vector3.ZERO, "post")
		s.at = Transform3D.IDENTITY
	if not f.open and not p.open and not p.through and k == 0 and not s.low:
		s.box(Vector3(w - 0.5, h - 0.1, 0.05), Vector3(0, y + h * 0.5, -d * 0.12), "dark")  # (nothing to see through a doorway)


## Where the back door is, across the back: the middle, or past the top of the stairs if they're in the way.
static func _back_door(p: Dictionary) -> float:
	if not p.walk_in or p.storeys < 2 or p.sides > 0 or p.shape == "tee":
		return 0.0
	var xs := _lines(_spans(p).w, p.bays, true)
	return p.hand * absf(xs[0] + xs[1]) * 0.5


## How far out this one's balconies go: "balcony_wide" in the order, if somebody ought to be able to walk round them past the posts (1.7).
static func _deck(p: Dictionary) -> float: return p.get("balcony_wide", DECK)


## The stretches [[from, to], ...] without what's between [a] and [b].
static func _less(parts: Array, a: float, b: float) -> Array:
	var out := []
	for q in parts:
		if b <= q[0] or a >= q[1]: out.append(q); continue
		if a > q[0]: out.append([q[0], a])
		if b < q[1]: out.append([b, q[1]])
	return out


static func _railing(s, got, r, look, w: float, d: float, y: float, h: float, gap := 0.0, gaps: Array = [0]) -> void:
	for face in 4:
		var long := w if face % 2 == 0 else d; var out := (d if face % 2 == 0 else w) * 0.5
		var turn := Basis(Vector3.UP, PI * 0.5 * face)
		var parts := [[-long * 0.5, long * 0.5]] if not gaps.has(face) or gap <= 0.0 else [[-long * 0.5, -gap * 0.5], [gap * 0.5, long * 0.5]]
		for g in gaps:
			if g is Array and g[0] == face: parts = _less(parts, g[1], g[2])
		for q in parts:
			if q[1] - q[0] > 0.35:
				s.at = Transform3D(turn, turn * Vector3((q[0] + q[1]) * 0.5, 0, out) + Vector3(0, y, 0))
				PIECES.draw(got.rail, s, Vector3(q[1] - q[0], h, 0.1), r, look)
				if look.get("drape") and h > 0.7 and s.spare.randf() < 0.45:       # something hung over it to air
					PIECES.draw(look.drape, s, Vector3(minf(q[1] - q[0], 1.6), h, 0.1), s.spare, look)
	s.at = Transform3D.IDENTITY


## Which faces of a floor have a way out.
static func _ways(p: Dictionary, k: int) -> Array:
	var out: Array = p.gaps.get("%d:%d" % [p.get("index", 0), k], []).duplicate()
	if k == 1 and p.stairs and p.balcony and p.sides == 0 and p.shape != "tee" and not p.through and not p.get("part", false) and p.garden <= 0.0:
		out.append(2)
	return out


## Up the back, to the first balcony.
static func _stairs(s, p, d: float, nd: float, y: float) -> void:
	var wide := 1.9; var half := wide * 0.5
	var k: float = p.hand; var z: float = -(d * 0.5 + p.eaves + _deck(p) - DECK + 0.5 + half + 0.25); var edge := -(nd * 0.5 + _deck(p) - 0.1); var low: float = p.stair_foot; var run := (y - low) / 0.72; var foot := Vector3(k * (half + run), low, z); var head := Vector3(k * half, y - 0.02, z)
	var deep: float = edge - z + half + 0.05; var mid := Vector3(0, y - 0.08, z - half + deep * 0.5)
	s.box(Vector3(wide + 0.3, 0.12, deep), mid, "floor"); s.solid(Vector3(wide + 0.15, 0.12, deep), mid - Vector3(k * 0.075, 0, 0))      # (not out over the top step, or there'd be a lip)
	s.ramp(foot, head, wide)
	for x in [-half, half]:
		s.stand(Vector3(0.15, y - 0.1, 0.15), Vector3(x, 0, z - half + 0.08), "post"); s.beam(Vector3(x, y - 1.0, z - half + 0.08), Vector3(x, y - 0.2, z + half), 0.1, 0.1, "wood")
	for side in [-half + 0.05, half - 0.05]:
		s.beam(foot + Vector3(0, 0.0, side), head + Vector3(0, -0.12, side), 0.09, 0.28, "wood")
	var n := 7 if s.low else int((y - low) / 0.18)
	for i in n:
		s.box(Vector3(run / n + 0.05, 0.06, wide - 0.1), foot.lerp(head, (i + 0.6) / n) - Vector3(0, 0.03, 0), "floor")
	var out := Vector3(0, 0, -half); var up := Vector3(0, 0.9, 0); var end := Vector3(-k * half, y - 0.02, z) + out; var top := head + out
	for i in 5: s.stand(Vector3(0.10, 0.92, 0.10), foot.lerp(head, i / 4.0) + out, "post")
	s.stand(Vector3(0.10, 0.92, 0.10), end, "post"); s.stand(Vector3(0.10, 0.92, 0.10), Vector3(-k * half, y - 0.02, edge), "post")
	for q in [[foot + out, top], [top, end], [end, Vector3(-k * half, y - 0.02, edge)]]:
		s.beam(q[0] + up, q[1] + up, 0.08, 0.08, "wood"); s.beam(q[0] + up * 0.5, q[1] + up * 0.5, 0.05, 0.05, "wood")
	s.solid(Vector3(wide, 0.9, 0.1), Vector3(0, y + 0.43, z - half)); s.solid(Vector3(0.1, 0.9, deep), Vector3(-k * (half + 0.05), y + 0.43, mid.z))
	s.socket("stairs", foot + Vector3(k * 1.0, 0, 0)); s.socket("stairs_top", Vector3(0, y, z))


## The ring beam, and the brackets that carry the eaves.
static func _eaves(s, p, got, r, look, w: float, d: float, y: float, rim: float, hole := PackedVector2Array()) -> void:
	s.at = Transform3D.IDENTITY
	s.open = false
	_under_eaves(s, p, got, r, look, w, d, y, rim, hole)
	s.open = true


static func _under_eaves(s, p, got, r, look, w: float, d: float, y: float, rim: float, hole: PackedVector2Array) -> void:
	if p.stone:                                                          # (a course of the wall, up to the roof or the next floor)
		for face in [-1.0, 1.0]: s.box(Vector3(w + 0.2, rim + 0.30, 0.2), Vector3(0, y + rim * 0.5 - 0.10, face * d * 0.5), "masonry"); s.box(Vector3(0.2, rim + 0.30, d - 0.2), Vector3(face * w * 0.5, y + rim * 0.5 - 0.10, 0), "masonry")
	for face in ([-1.0, 1.0] if not p.stone else []):
		s.box(Vector3(w + 0.3, 0.3, 0.24), Vector3(0, y - 0.1, face * d * 0.5), "trim" if not s.low else "post")
		s.box(Vector3(0.24, 0.3, d + 0.3), Vector3(face * w * 0.5, y - 0.1, 0), "trim" if not s.low else "post")
	s.slab(_outline(w - 0.1, d - 0.1), y - 0.05, y + rim + 0.05, "under", hole)
	s.casts.append([s._now * Transform3D(Basis.IDENTITY, Vector3(0, y + rim * 0.5, 0)), Vector3(w - 0.1, rim + 0.3, d - 0.1) * (Vector3(0.86, 1, 0.86) if p.sides > 0 else Vector3.ONE)])      # (or the sun shines right through between the walls and the next floor)
	if p.walk_in and not s.low and hole.is_empty():                  # beams across the ceiling
		for i in int(w / 1.3): s.box(Vector3(0.14, 0.16, d - 0.2), Vector3((i + 0.5 - int(w / 1.3) * 0.5) * 1.3, y - 0.1, 0), "wood")
	if s.low or got.bracket.is_empty():
		return
	var many := 2 if got.bracket.name == "stacked" else 1
	for face in 4:
		var long := w if face % 2 == 0 else d; var out := (d if face % 2 == 0 else w) * 0.5; var turn := Basis(Vector3.UP, PI * 0.5 * face)
		var n: int = maxi(1, (p.bays if face % 2 == 0 else p.deep)) * many
		for i in n + 1:
			s.at = Transform3D(turn, turn * Vector3((float(i) / n - 0.5) * long, 0, out) + Vector3(0, y + 0.02, 0))
			PIECES.draw(got.bracket, s, Vector3(0.5, rim, 0.55), r, look)
	s.at = Transform3D.IDENTITY


# ------------------------------------------------------------------------------------------------- roofs

const OUT := 0.95                        # how far the eaves reach, usually (p.eaves)
const STRAIGHT := Vector2(-1, 0)         # (as [curl]: a slope that doesn't, and isn't curved either)
static func _curve(t: float) -> float:
	return 0.55 * t + 0.45 * t * t       # a hanging curve: shallow at the eaves, steep at the ridge


## One slope of a roof: from its eave ([a] to [b], left to right as you look at it) up to [c]-[d] ([d] over [a]). The
## corners named in [curl] (left, right) sweep up and out.
static func _slope(s, a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift: float, curl := Vector2.ONE, rows := 7) -> void:
	var few: bool = FINE.lite and not s.low; var across := 4 if s.low else 8 if few else 14; var up := 2 if s.low else 4 if few else rows; var whole: bool = s.fine; s.fine = true
	var cuts := []; for i in across + 1: cuts.append([0.0, 0.06, 0.14, 0.24, 0.5, 0.76, 0.86, 0.94, 1.0][i] if few else float(i) / across)      # (a phone: close together where it turns up at the corners, and up it where the rows of tiles have theirs)
	var wide := (b - a).length(); var ribs := maxi(1, int(wide / 0.36)); var long := ((c + d) * 0.5).distance_to((a + b) * 0.5) * 1.06
	var grid := []; var lay := []
	for j in up + 1:
		var t := float(j) / up; var line := PackedVector3Array(); var on := PackedVector2Array()
		for i in across + 1:
			line.append(_on_slope(a, b, c, d, lift, curl, cuts[i], t)); on.append(Vector2(cuts[i] * ribs, t * long))
		grid.append(line); lay.append(on)
	s.sheet(grid, "roof", false, lay)
	var here: Transform3D = s._now; s.slopes.append([here * a, here * b, here * c, here * d, func(u: float, t: float) -> Vector3: return here * _on_slope(a, b, c, d, lift, curl, u, t)])
	if not s.low: _footing(s, a, b, c, d, lift, curl, wide, long)
	var out := (b - a).cross(Vector3.UP).normalized()                       # the edge of the eaves
	s.open = false
	var below := []
	for line: PackedVector3Array in grid:
		var l := PackedVector3Array()
		for q in line: l.append(q - Vector3(0, s.thick(), 0))
		below.append(l)
	s.sheet(below, "under", true)
	for i in across:
		s.quad(below[0][i], below[0][i + 1], grid[0][i + 1], grid[0][i], "cap")
	s.open = true
	if s.snow > 0.05:
		_blanket(s, a, b, c, d, lift, curl, wide, long)
	if s.low:
		s.fine = whole; return
	for i in (ribs if s.tiled() else 0):                                     # rows of round tiles, ending in little discs
		var u := (i + 0.5) / ribs
		var pts := PackedVector3Array()
		for j in 5:
			pts.append(_on_slope(a, b, c, d, lift, curl, u, j / 4.0))
		if pts[0].distance_to(pts[4]) < 0.4:
			continue
		_rib(s, pts, (b - a).normalized(), 0.055, i + 0.5, long)
		s.box(Vector3(0.13, 0.13, 0.04), pts[0] + out * 0.02 - Vector3(0, 0.02, 0), "cap", Basis((b - a).normalized(), Vector3.UP, out) * Basis(Vector3.BACK, PI * 0.25), 62)
	s.open = false
	var n := int(wide / (0.55 if few else 0.42))
	for i in n:                                                              # rafters under them
		var u := (i + 0.5) / n
		var e := _on_slope(a, b, c, d, lift, curl, u, 0.02) - Vector3(0, s.thick() + 0.04, 0); var f := _on_slope(a, b, c, d, lift, curl, u, 0.34) - Vector3(0, s.thick() + 0.04, 0)
		s.beam(f, e, 0.075, 0.09, "wood", 17)                               # (you don't see its top, nor the end in the wall)
	s.open = true; s.fine = whole


## What you stand on up there: slabs that follow the curve, and lift at the corners with it.
static func _footing(s, a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift: float, curl: Vector2, wide: float, long: float) -> void:
	var ts := [0.0, 1.0] if long < 1.9 else [0.0, 0.5, 1.0] if long < 3.0 else [0.0, 0.36, 0.7, 1.0]
	for j in ts.size() - 1:
		var us := [0.0, 0.26, 0.74, 1.0] if j == 0 and wide > 5.0 else [0.0, 1.0]
		for i in us.size() - 1:
			var pts := PackedVector3Array(); var bent := curl if us.size() > 2 or curl.x < 0.0 else Vector2.ZERO
			for q in [[us[i], ts[j]], [us[i + 1], ts[j]], [us[i + 1], ts[j + 1]], [us[i], ts[j + 1]]]:
				var on := _on_slope(a, b, c, d, lift, bent, q[0], q[1]); pts.append(on); pts.append(on - Vector3(0, 0.24, 0))
			s.hull(pts)


## The snow on it: deep where it's gathered, worn through to the tiles where it's slid, and hanging over the eaves in a lip.
static func _blanket(s, a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift: float, curl: Vector2, wide: float, long: float) -> void:
	var nu := clampi(int(wide / 0.4), 5, 36); var nv := clampi(int(long / 0.36), 4, 14)
	if s.low:
		nu = 5; nv = 3
	var out := (b - a).cross(Vector3.UP).normalized(); var face := (out * 0.45 + Vector3.UP).normalized()
	var warm := [] if s.honeyed <= 0.0 or s.low else _honeyed(s, a, b, c, d, lift, curl, wide)
	var grid := []; var lip := PackedVector3Array(); var deep_at := PackedFloat32Array(); var under := []; var ids := []; var patches := {}; var tuck := PackedVector2Array()
	var each := maxi(1, roundi(nu / maxf(1.0, wide / 1.5))); var down := (((a + b) - (c + d)) * 0.5).normalized()
	for j in nv + 1:
		var t := float(j) / nv; var line := PackedVector3Array()
		for i in nu + 1:
			var u := float(i) / nu; var q := _on_slope(a, b, c, d, lift, curl, u, t)
			var k: float = s.lumps.get_noise_3dv(q) * 0.5 + 0.5; var small: float = s.lumps.get_noise_3dv(q * 4.0 + Vector3(31, 7, 5))
			var deep: float = s.snow * (0.02 + 0.46 * smoothstep(0.28, 0.78, k) + 0.07 * small + 0.16 * pow(1.0 - t, 3.0)) - 0.035
			deep = lerpf(-0.05, deep, 1.0 if s.joined else clampf(minf(u, 1.0 - u) * wide / 0.3, 0.0, 1.0))
			for w in warm: deep = lerpf(deep, -0.10, smoothstep(-0.22, 0.05, minf(u - w[0], w[1] - u) * wide) * smoothstep(0.50, 0.30, t + 0.16 * small))      # (it's warm: no snow above it)
			if deep < 0.0:
				deep = -0.10
			if s.joined: out = Vector3(q.x, 0, q.z).normalized(); face = (out * 0.45 + Vector3.UP).normalized()
			line.append(q + face * deep + (out * maxf(deep, 0.0) * 0.55 if j == 0 else Vector3.ZERO))
			if not s.low:                                                 # which patch it's in: when that goes, this sinks out of sight
				if i == 0: under.append(PackedVector2Array()); ids.append(PackedInt32Array())
				var where := Vector2i(mini(i / each, maxi(0, nu / each - 1)), 0 if t < 0.5 else 1)
				if not patches.has(where):
					patches[where] = {"kind": "snow", "at": Vector3.ZERO, "n": 0, "deep": 0.0, "down": s._now.basis * down, "eave": s._now * _on_slope(a, b, c, d, lift, curl, clampf((where.x + 0.5) * each / nu, 0.0, 1.0), 0.0), "size": Vector2(wide * each / nu, long * 0.5), "row": where.y}
					patches[where]["id"] = s.patch(patches[where])
				var pt: Dictionary = patches[where]; pt.at += s._now * q; pt.n += 1; pt.deep += maxf(deep, 0.0)
				under[-1].append(s.away(line[-1], _on_slope(a, b, c, d, lift, curl, u, maxf(t, 0.05)) - Vector3(0, 0.065, 0), out)); ids[-1].append(pt.id)
			if j == 0:
				deep_at.append(deep)
				lip.append(q + (out * (0.02 + deep * 0.30) - Vector3(0, 0.07 + deep * 0.25, 0) if deep > 0.0 else -face * 0.12))
				if not s.low: tuck.append(s.away(lip[-1], _on_slope(a, b, c, d, lift, curl, u, 0.05) - Vector3(0, 0.075, 0), out))
		grid.append(line)
	grid.push_front(lip)
	for q in patches.values(): q.at /= q.n; q.deep /= q.n
	if not s.low: under.push_front(tuck); ids.push_front(ids[0].duplicate())
	if FINE.lite and not s.low:                                            # (a phone: every other column; and every other row, but for the two that make the lip)
		var keep := [0, 1]; for j in range(2, grid.size() - 1, 2): keep.append(j)
		keep.append(grid.size() - 1); var thin := func(all: Array) -> Array: return keep.map(func(j): return all[j])
		grid = thin.call(grid).map(func(line): return PackedVector3Array(s._half(line))); under = thin.call(under).map(func(line): return PackedVector2Array(s._half(line))); ids = thin.call(ids).map(func(line): return PackedInt32Array(s._half(line)))
	s.sheet(grid, "snow", false, under, ids)
	if s.low or s.snow < 0.3 or s.cover != "snow":
		return
	var over := -1
	for i in int(wide / 0.34):                                                # icicles, where there's snow above to feed them
		var col := mini(int((i + 0.5) / int(wide / 0.34) * nu) / each, maxi(0, nu / each - 1))       # (they come down with the patch they hang from)
		if col != over:
			if over >= 0: s.fixed()
			over = col; s.loosen("ice"); var its: Dictionary = patches[Vector2i(col, 0)]
			if s._id > 0: its["ice"] = s._id
		var u: float = clampf((i + s.spare.randf()) / int(wide / 0.34), 0.03, 0.97); var k := deep_at[int(u * nu)]
		if k > 0.09 and s.spare.randf() < 0.55 and not warm.any(func(w): return u > w[0] - 0.02 and u < w[1] + 0.02):
			var tall: float = s.spare.randf_range(0.10, 0.42) * (0.6 + k * 2.0); var q := _on_slope(a, b, c, d, lift, curl, u, 0.0)
			s.turned(PackedVector2Array([Vector2(0.002, 0), Vector2(0.012, tall * 0.5), Vector2(0.03, tall)]), q + out * 0.01 - Vector3(0, 0.10 + tall, 0), "ice", 4)
	if over >= 0: s.fixed()


## Where honey comes over these eaves ("honey_eaves" in the order): [[from, to], ...] as shares of its length, on the straight of it, and a pair of sockets for each: _node() pours it.
static func _honeyed(s, a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift: float, curl: Vector2, wide: float) -> Array:
	var dice := RandomNumberGenerator.new(); dice.seed = hash([s.lumps.seed, a.snappedf(0.1), b.snappedf(0.1)]); var out := (b - a).cross(Vector3.UP).normalized(); var got := []
	var at: float = wide * (0.32 if curl.x > 0.0 else 0.05) + dice.randf() * 0.9; var end: float = wide * (0.68 if curl.y > 0.0 else 0.95)
	while at < end - 0.7:
		var long := minf(dice.randf_range(0.9, 2.3), end - at)
		if dice.randf() < s.honeyed:
			var n := 0; while s.sockets.has("honey_%d_a" % n): n += 1
			got.append([at / wide, (at + long) / wide]); for e in 2: s.socket("honey_%d_%s" % [n, "ab"[e]], _on_slope(a, b, c, d, lift, curl, got[-1][e], 0.0) + out * 0.03 + Vector3.UP * 0.02)
			for e in 3: s.socket("honey_%d_%s" % [n, "cde"[e]], _on_slope(a, b, c, d, lift, curl, (got[-1][0] + got[-1][1]) * 0.5, [0.13, 0.26, 0.40][e]) + Vector3.UP * 0.05)      # (and where it's come from, up the tiles)
		at += long + dice.randf_range(0.7, 2.2)
	return got


static func _on_slope(a: Vector3, b: Vector3, c: Vector3, d: Vector3, lift: float, curl: Vector2, u: float, t: float) -> Vector3:
	var low := a.lerp(b, u); var high := d.lerp(c, u)
	var p := low.lerp(high, t); p.y = lerpf(low.y, high.y, _curve(t) if curl.x >= 0.0 else t)
	if curl.x < 0.0:
		p.y += (high.y - low.y) * curl.y * t * (1.0 - t); return p               # (straight; or round-shouldered, like a haystack)
	var k := pow(maxf(0.0, 1.0 - u * 2.6), 2.2) * curl.x + pow(maxf(0.0, 1.0 - (1.0 - u) * 2.6), 2.2) * curl.y
	k *= (1.0 - t) * (1.0 - t)
	var out := (b - a).cross(Vector3.UP).normalized()
	return p + Vector3(0, lift * k, 0) + out * lift * 0.35 * k


static func _rib(s, pts: PackedVector3Array, side: Vector3, r: float, column: float, long: float) -> void:
	var rows := []; var lay := []
	for j in pts.size():
		var q := pts[j]; var on := Vector2(column, long * j / (pts.size() - 1.0) + 0.11)
		if FINE.lite: rows.append(PackedVector3Array([q - side * r, q + Vector3(0, r * 1.35, 0), q + side * r])); lay.append(PackedVector2Array([on - Vector2(0.2, 0), on, on + Vector2(0.2, 0)])); continue
		rows.append(PackedVector3Array([q - side * r, q + Vector3(0, r * 1.25, 0) - side * r * 0.55, q + Vector3(0, r * 1.25, 0) + side * r * 0.55, q + side * r]))
		lay.append(PackedVector2Array([on - Vector2(0.2, 0), on, on, on + Vector2(0.2, 0)]))
	s.sheet(rows, "roof", false, lay)


## A hip: the line where two slopes meet, running down to a corner and kicking up at the end.
static func _hip(s, corner: Vector3, top: Vector3, lift: float, square := true) -> void:
	var flat := Vector3(corner.x - top.x, 0, corner.z - top.z).normalized()
	var pts := PackedVector3Array(); var w := []
	for j in (4 if s.low else 9):
		var t := j / (3.0 if s.low else 8.0)
		var p := corner.lerp(top, t); p.y = lerpf(corner.y, top.y, _curve(t)) + lift * (1.0 - t) * (1.0 - t) * 1.0 + 0.07
		p += (Vector3(signf(flat.x), 0, signf(flat.z)) if square else flat * 1.05) * lift * 0.35 * (1.0 - t) * (1.0 - t)
		pts.append(p); w.append(0.1)
	pts.reverse(); w.reverse()
	var tip := pts[-1]
	pts.append(tip + flat * 0.24 + Vector3(0, 0.16, 0)); w.append(0.07)
	pts.append(tip + flat * 0.38 + Vector3(0, 0.42, 0)); w.append(0.025)
	s.tube(pts, w, "ridge", 6)
	if s.snow > 0.05:
		_ridge_snow(s, pts.slice(0, pts.size() - 2), 0.05)


static func _ridge_snow(s, line: PackedVector3Array, over: float) -> void:
	var pts := PackedVector3Array(); var w := []; var ids := PackedInt32Array(); var long := 0.0; var gone := 0.0
	for i in line.size() - 1: long += line[i].distance_to(line[i + 1])
	var many := maxi(1, roundi(long / 2.4)); var bits := []
	for i in line.size() - 1:                                                 # (twice as many points: lumpier)
		for half in ([0.0] if s.low else [0.0, 0.5]):
			var q := line[i].lerp(line[i + 1], half); var k: float = s.lumps.get_noise_3dv(q * 3.1) * 0.5 + 0.5
			var r: float = s.snow * (0.05 + 0.18 * k)
			pts.append(q + Vector3(0, over + r * 0.35 if r > 0.055 else -0.05, 0)); w.append(maxf(0.02, r))
			if s.low: continue
			var which := mini(many - 1, int((gone + line[i].distance_to(line[i + 1]) * half) / long * many))
			if which >= bits.size():
				var along: Vector3 = (line[-1] - line[0]).normalized(); var side := Vector3(along.z, 0, -along.x).normalized() * (1.0 if which % 2 else -1.0)
				bits.append({"kind": "snow", "ridge": true, "at": s._now * q, "deep": 0.0, "n": 0, "down": (s._now.basis * (side - Vector3(0, 0.6, 0))).normalized(), "eave": s._now * q, "size": Vector2(long / many, 0.4), "row": 2})
				bits[-1]["id"] = s.patch(bits[-1])
			bits[which].deep += r * 0.7; bits[which].n += 1; bits[which].at += (s._now * q - bits[which].at) / bits[which].n; ids.append(bits[which].id)
		gone += line[i].distance_to(line[i + 1])
	for q in bits: q.deep /= q.n
	pts.append(line[-1]); w.append(0.02)
	if not s.low: ids.append(ids[-1])
	s.tube(pts, w, "snow", 7, ids, 0.06)


static func _corners(w: float, d: float, y: float) -> Array[Vector3]:
	return [Vector3(-w * 0.5, y, d * 0.5), Vector3(w * 0.5, y, d * 0.5), Vector3(w * 0.5, y, -d * 0.5), Vector3(-w * 0.5, y, -d * 0.5)]


## Four slopes from the eaves (w x d, plus the overhang) up to an inner oblong.
static func _hipped(s, w: float, d: float, y: float, iw: float, id: float, up: float, lift: float, out := OUT) -> void:
	var o := _corners(w + out * 2.0, d + out * 2.0, y); var i := _corners(iw, id, y + up)
	for k in 4:
		var n := (k + 1) % 4
		_slope(s, o[k], o[n], i[n], i[k], lift)
	for k in 4:
		_hip(s, o[k], i[k], lift)


static func _skirt(s, p, _got, w: float, d: float, nw: float, nd: float, y: float, up: float, out := OUT) -> void:
	s.at = Transform3D.IDENTITY
	_hipped(s, w, d, y, nw + 0.12, nd + 0.12, up, p.lift * 0.85, out)


static func _roof(s, p, got, r, look, w: float, d: float, y: float) -> void:
	s.at = Transform3D.IDENTITY
	var lift: float = p.lift; var up: float = (d * 0.5 + p.eaves) * 0.62 * p.pitch
	var kind: String = p.roof
	var ridge := 0.0
	match kind:
		"cliff":
			if p.porch > 0.0 and p.storeys == 1: s.box(Vector3(w, 0.4, p.porch + 0.1), Vector3(0, y - 0.1, d * 0.5 - p.porch * 0.5), "masonry")
			ROCK.crag(s, p, w, d, y + 0.02)
			return
		"flat":
			ROCK.flat(s, w, d, y, r)
			return
		"beehive":
			ROCK.beehive(s, p.sides, d * 0.5 / cos(PI / p.sides) + 0.1, y, r)
			return
		"slabs":
			for q in ROCK.slabs(s, w, d, y, d * 0.5 * 0.52 * p.pitch, 0.34, p.eaves, r):
				var wide: float = q[0].distance_to(q[1]); var long: float = q[0].distance_to(q[3]); var here: Transform3D = s._now
				s.slopes.append([here * q[0], here * q[1], here * q[2], here * q[3], func(u: float, t: float) -> Vector3: return here * _on_slope(q[0], q[1], q[2], q[3], 0.0, STRAIGHT, u, t)])
				if s.snow > 0.05: _blanket(s, q[0], q[1], q[2], q[3], 0.0, STRAIGHT, wide, long)
			return
		"pyramid":
			up *= 1.25
			_hipped(s, w, d, y, 0.02, maxf(0.02, d - w), up, lift, p.eaves)
			if got.finial:
				s.at = Transform3D(Basis.IDENTITY, Vector3(0, y + up - 0.12, 0))
				PIECES.draw(got.finial, s, Vector3(0.8, clampf(w * 0.24, 1.0, 2.2), 0.8), r, look)
				s.at = Transform3D.IDENTITY
			return
		"hip":
			ridge = maxf(w - d * 0.7, w * 0.3)
			_hipped(s, w, d, y, ridge, 0.02, up, lift, p.eaves)
		"hip_gable":
			var iw := w * 0.84; var id := d * 0.62; var part := up * 0.36
			_hipped(s, w, d, y, iw, id, part, lift, p.eaves)
			_gable(s, iw, id, y + part, up - part, 0.12, 0.0)
			ridge = iw + 0.24
		_:
			_gable(s, w, d + p.eaves * 1.7, y, up, 0.55 if p.eaves > 0.8 else 0.38, lift * 0.5)
			ridge = w + 1.1
	# the ridge: a course of tiles, a cap, and something at each end
	var top := y + up + 0.1; var n := 3 if s.low else 9
	var rows := PackedVector3Array()
	for i in n:
		var t := float(i) / (n - 1) * 2.0 - 1.0
		rows.append(Vector3(t * ridge * 0.5, top + 0.16 * t * t, 0))
	for i in n - 1:
		s.beam(rows[i], rows[i + 1], 0.24, 0.34, "cap")
	var crest := PackedVector3Array(Array(rows).map(func(q): return q + Vector3(0, 0.2, 0)))
	s.tube(crest, 0.1, "ridge", 6)
	if s.snow > 0.05:
		_ridge_snow(s, crest, 0.07)
	for e in [-1.0, 1.0]:
		s.at = Transform3D(Basis(Vector3.UP, 0.0 if e > 0 else PI), Vector3(e * ridge * 0.5, top + 0.16, 0))
		var big := clampf(w * 0.075, 0.5, 1.15) * (1.5 if got.ridge_end.get("name", "") == "dragon" else 1.0)
		PIECES.draw(got.ridge_end, s, Vector3(big, big, 0.3), r, look)
	s.at = Transform3D.IDENTITY


## Two slopes and the walls under their ends. [over] is how far the roof runs past those walls.
static func _gable(s, w: float, d: float, y: float, up: float, over: float, lift: float) -> void:
	var hw := w * 0.5 + over; var hd := d * 0.5; var top := y + up
	_slope(s, Vector3(-hw, y, hd), Vector3(hw, y, hd), Vector3(hw, top, 0), Vector3(-hw, top, 0), lift)
	_slope(s, Vector3(hw, y, -hd), Vector3(-hw, y, -hd), Vector3(-hw, top, 0), Vector3(hw, top, 0), lift)
	for e in [-1.0, 1.0]:                                                    # (the walls under its ends)
		var x: float = e * w * 0.5
		s.hull(PackedVector3Array([Vector3(x, y, hd * 0.96), Vector3(x, y, -hd * 0.96), Vector3(x, y + up * 0.42, hd * 0.44), Vector3(x, y + up * 0.42, -hd * 0.44), Vector3(x, top - 0.1, 0), Vector3(x - e * 0.2, y, hd * 0.96), Vector3(x - e * 0.2, y, -hd * 0.96), Vector3(x - e * 0.2, y + up * 0.42, hd * 0.44), Vector3(x - e * 0.2, y + up * 0.42, -hd * 0.44), Vector3(x - e * 0.2, top - 0.1, 0)]))
	var steps := 3 if s.low else 8
	for e in [-1.0, 1.0]:
		var x: float = e * w * 0.5
		var last := Vector3(x, y - 0.1, hd * 0.98)
		var edge := PackedVector3Array()
		for j in steps + 1:
			var t := float(j) / steps
			var q := Vector3(x, lerpf(y, top, _curve(t)) - 0.1, hd * (1.0 - t))
			if j > 0:                                                    # the wall, in upright strips, both halves
				for m in [1.0, -1.0]:
					var a := Vector3(x, y - 0.12, last.z * m); var b := Vector3(x, y - 0.12, q.z * m); var c := Vector3(x, q.y, q.z * m); var f := Vector3(x, last.y, last.z * m)
					if e * m > 0: s.quad(a, b, c, f, "wall")
					else: s.quad(b, a, f, c, "wall")
			last = q
			edge.append(_on_slope(Vector3(-hw, y, hd), Vector3(hw, y, hd), Vector3(hw, top, 0), Vector3(-hw, top, 0), lift, Vector2.ONE, 0.0 if e < 0 else 1.0, t))
		for m in [1.0, -1.0]:                                             # verge: a board under the edge, a roll of tiles on it
			for j in steps:
				var a := edge[j] * Vector3(1, 1, m); var b := edge[j + 1] * Vector3(1, 1, m)
				s.beam(a - Vector3(0, 0.14, 0), b - Vector3(0, 0.14, 0), 0.07, 0.3, "post")
			var roll := PackedVector3Array(Array(edge).map(func(q): return Vector3(q.x, q.y + 0.05, q.z * m)))
			s.tube(roll, 0.085, "ridge", 6)
			if s.snow > 0.05:
				_ridge_snow(s, roll, 0.05)


# ------------------------------------------------------------------------------------------------- the rest

## Snow drifted (or, with none about, earth and grass banked) against the foot of the place, so it sits in the ground.
static func _bank(s, p, foot: Vector3) -> void:
	var white: bool = p.snow > 0.05; var steps: float = minf(p.bay * 1.25, foot.x * 0.8) * 0.5 + 0.35
	var step := 1.4 if s.low else 0.42
	s.at = Transform3D.IDENTITY
	var loop := PackedVector3Array(); var outward := PackedVector3Array(); var sides: int = p.sides if p.sides > 0 else 4
	for face in sides:
		var turn := Basis(Vector3.UP, TAU * face / sides); var long: float = foot.x if face % 2 == 0 else foot.z; var out: float = (foot.z if face % 2 == 0 else foot.x) * 0.5
		if p.sides > 0:
			out = foot.z * 0.5; long = 2.0 * out * tan(PI / sides)
		var n := maxi(2, int(long / step))
		for i in n:
			loop.append(turn * Vector3((float(i) / n - 0.5) * long, 0, out)); outward.append(turn * (Vector3.BACK.rotated(Vector3.UP, -PI / sides) if i == 0 else Vector3.BACK))
	loop.append(loop[0]); outward.append(outward[0])
	var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for i in loop.size():
		var q := loop[i]; var k: float = s.lumps.get_noise_3dv(q * 1.3 + Vector3(0, 40, 0)) * 0.5 + 0.5; var o := outward[i]
		var tall: float = (p.snow * (0.10 + 0.62 * k) if white else 0.05 + 0.13 * k); var wide: float = 0.45 + 0.75 * k
		if (q.z > 0.0 or p.through) and absf(q.x) < steps and absf(absf(q.z) - foot.z * 0.5) < 0.01:      # (not across the steps)
			tall = 0.0; wide = 0.1
		tall = minf(tall, p.base + 0.05)
		rows[3].append(q - o * 0.05 + Vector3(0, tall, 0)); rows[2].append(q + o * wide * 0.28 + Vector3(0, tall * 0.72, 0))
		rows[1].append(q + o * wide * 0.66 + Vector3(0, tall * 0.24, 0)); rows[0].append(q + o * wide - Vector3(0, 0.06, 0))
		if not s.low and tall > 0.0:                                             # tufts, poking through
			for g in (2 if not white else int(s.spare.randf() < 0.3)):
				var root_: Vector3 = q + o * s.spare.randf_range(0.1, wide) + outward[i].cross(Vector3.UP) * s.spare.randf_range(-0.2, 0.2)
				for blade in 5:
					var lean := Vector3(s.spare.randf_range(-1, 1), 0, s.spare.randf_range(-1, 1)) * 0.12
					s.leaf(root_, root_ + lean + Vector3(0, s.spare.randf_range(0.16, 0.36), 0), 0.025, "leaf2" if white or g else "leaf")
	s.sheet(rows, "snow" if white else "earth")
	if white and not (p.get("part", false) and s.low):                                                                # trodden hard where people come and go, and what was shovelled off it
		var from: float = foot.z * 0.5 + (p.base * 1.55 if p.base > 0.12 else 0.0) - 0.1; var wide := steps + 0.3; var flat := []
		for j in 6:
			var line := PackedVector3Array(); var t := j / 5.0
			for i in 9:
				var u := i / 4.0 - 1.0; var k: float = s.lumps.get_noise_2d(u * 3.0, t * 2.0 + 60.0)
				var edge := maxf(pow(absf(u), 4.0), pow(t, 4.0))
				line.append(Vector3(u * (wide + 0.25 * t + 0.2 * k), 0.045 * (1.0 - edge) - 0.03 * edge + 0.012 * k, from + (1.0 - t) * 0.0 + t * (1.7 + 0.5 * k)))
			flat.append(line)
		flat.reverse()
		s.sheet(flat, "packed")


static func _extras(s, p, got, r, look, W: float, D: float) -> void:
	PIECES.sills(s)
	var porch: float = p.porch; var h: float = p.high; var front := D * 0.5; var part: bool = p.get("part", false); var foot := front + 0.45
	var rng := RandomNumberGenerator.new(); rng.seed = hash("extras %d %d" % [p.seed, p.get("index", 0)])        # (its own dice: the far-off version throws the same)
	if part:                                                         # a part of a bigger place: a chimney, perhaps, and something by its door
		if p.has.chimney and got.chimney and rng.randf() < 0.6:
			_place(s, got.chimney, Vector3(0.62, D * 0.36 + 1.3, 0.62), _spots([W * 0.2], [-D * 0.2], p.base + (h + 0.4) * p.storeys), look, ["wall"])
		if got.plant and rng.randf() < 0.6:
			s.floor_y = -1.0; _place(s, got.plant, Vector3(0.9, 1.3, 0.9), _spots([-W * 0.3, W * 0.3, -W * 0.45, W * 0.45], [foot + 0.55, foot + 0.9]), look)
		return
	var reach := minf(0.62, p.eaves - 0.2); var hi := ["wall", "post", "base"]; var clear := ["base", "way"]; var eave: float = p.base + h
	# up under the eaves: a line of something from end to end, or lanterns, one at a time
	var line: bool = p.has.hung and got.strung and p.sides == 0 and not p.has.awning and not p.through
	if line:
		line = _place(s, got.strung, Vector3(W + 0.6, 0.42, 0), _spots([0.0], [front + reach - 0.07, front + reach + 0.13], eave - 0.05) + _spots([0.0], [front + reach + 0.13], eave + 0.10), look.merged({"short": true}), clear) >= 0
	if p.has.hanging and got.hanging and p.sides > 0:
		for i in p.sides:
			if p.sides < 9 or i % 2 == 0:
				var a: float = TAU * (i + 0.5) / p.sides; var far_: float = (front + reach - 0.02 + (0.32 if p.stone else 0.0)) / cos(PI / p.sides)
				_place(s, got.hanging, Vector3(0.5, 0.7, 0.5), [Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * far_, eave + 0.12, cos(a) * far_))], look, clear + ["wall"])
	elif p.has.hanging and got.hanging and (not line or got.hanging.name == "bell"):
		for x in ([-0.5, 0.5] if p.bays < 3 else [-0.5, -0.17, 0.17, 0.5]):
			_place(s, got.hanging, Vector3(0.5, 0.7, 0.5), _spots([x * (W + (0.8 if p.stone else 0.5))], [front + reach + (0.30 if p.stone else 0.0), front + reach + 0.16 + (0.26 if p.stone else 0.0)], eave + 0.12, rng.randf() * 0.6), look, clear)
		if got.hanging.name != "bell":
			s.lamp(Vector3(0, eave - 0.5, front + 0.7))
	elif line and got.strung.name == "lanterns":
		s.lamp(Vector3(0, eave - 0.5, front + 0.7))
	if p.has.chime and p.sides == 0:                                  # wind chimes, at one end of the eaves
		var k: float = rng.randi() % 2 * 2 - 1
		_place(s, PIECES.pick("hanging", p.style, rng, "chime"), Vector3(0.3, 0.9, 0.3), _spots([k * W * 0.40, -k * W * 0.40, k * W * 0.5, -k * W * 0.5, k * W * 0.27, -k * W * 0.27], [front + reach, front + reach - 0.17, front + reach + 0.18], eave + 0.10), look, clear)
	if p.has.sign and got.sign:
		_place(s, got.sign, Vector3(p.bay * 0.82, 0.55, 0.1) if got.sign.name != "flag" else Vector3(W * 0.96, 0.4, 0.1), _spots([0.0], [front + 0.3, front + 0.26], eave - 0.42) + _spots([0.0], [front + 0.3], eave - 0.12), look, clear + ["door", "post"])
	if p.has.awning and got.awning and porch < 0.5 and p.storeys < 4 and not p.through:
		var k: float = rng.randi() % 2 * 2 - 1
		_place(s, got.awning, Vector3(W * 0.31, 0.55, 1.25), _spots([k * W * 0.33, -k * W * 0.33], [front + 0.22], p.base + h * 0.72), look, hi)
	if p.has.chimney and got.chimney and p.storeys < 3 and p.roof != "pyramid" and p.shape != "winged":
		var top: float = p.base + (h + 0.4) * p.storeys
		if _place(s, got.chimney, Vector3(0.62, D * 0.36 + 1.3, 0.62), _spots([W * 0.27, -W * 0.27], [-D * 0.2], top), look, ["wall"]) == 0 and got.chimney.name == "brick":
			s.at = Transform3D(Basis.IDENTITY, Vector3(W * 0.27, top, -D * 0.2)); s.cushion(Vector2(0.74, 0.74), Vector3(0, D * 0.36 + 1.3 - 0.08, 0), p.snow * 0.22); s.at = Transform3D.IDENTITY
	s.floor_y = p.base; s.storey = h
	if p.has.shingle and got.shingle:
		var k: float = rng.randi() % 2 * 2 - 1 if p.shape in ["plain", "winged"] else -p.hand; var x: float = W * (0.5 if p.bays < 4 else 0.31)
		_place(s, got.shingle, Vector3(0.1, 0.0, 1.0), _spots([k * x, -k * x, k * W * 0.42, -k * W * 0.42], [front + 0.24], eave - 0.35) + _spots([k * x, -k * x], [front + 0.24], eave - 0.75), look, hi)
	if p.trade != "" and p.storeys > 2:                              # somebody else's business on every floor
		var up_y: float = p.base; var ww: float = W; var dd: float = D
		for k in range(1, int(p.storeys) - 1):
			ww *= 1.0 - p.shrink; dd = maxf(dd - W * p.shrink, dd * 0.55); up_y += h * (1.0 if k == 1 else 0.92) + 0.34 + 0.55 + ww * p.shrink * 0.28 + (0.28 if got.bracket.get("name", "") == "stacked" else 0.0)
			var other: Dictionary = look.merged({"trade": GOODS.TRADES.keys()[rng.randi() % GOODS.TRADES.size()]}, true)
			s.at = Transform3D(Basis.IDENTITY, Vector3((1 if k % 2 else -1) * ww * 0.5, up_y + h * 0.92 - 0.3, dd * 0.5 + 0.2)); s.floor_y = up_y; PIECES.draw(got.shingle, s, Vector3(0.1, 0.0, 1.0), rng, other)
	# on the ground out front, biggest first
	s.floor_y = -3.0; s.storey = 12.0
	var run: float = p.base * 1.55 if p.base > 0.12 else 0.0; var steps: float = minf(p.bay * 1.25, (W + 0.9) * 0.8) * 0.5 + 0.28
	if p.has.guard and got.guard and p.base < 1.6:
		for k in [-1.0, 1.0]:
			_place(s, got.guard, Vector3(0.8, 1.7, 1.0), _spots([k * (steps + 0.62), k * (steps + 0.85), k * (steps + 1.3)], [foot + maxf(0.7, run * 0.6), foot + run + 0.5]), look)
	var side: float = rng.randi() % 2 * 2 - 1 if p.shape in ["plain", "winged"] else -p.hand
	if p.has.street and got.street and p.bays > 1 and p.base < 1.6:
		var xs := [side * W * 0.36, -side * W * 0.36, side * W * 0.44, -side * W * 0.44, side * (steps + 1.2), side * (W * 0.5 + 0.6), -side * (W * 0.5 + 0.6)]
		_place(s, got.street, Vector3(1.4, 1.8, 1.0), _spots(xs, [foot + 0.6, foot + 0.85, foot + 1.15], 0.0, rng.randf_range(-0.10, 0.10)), look)
	if p.has.yard and got.yard and p.base < 1.0:                      # round the side, if there's something out front already
		var round_ := _spots([side * (W * 0.5 + 1.05)], [D * 0.12, -D * 0.1, D * 0.3], 0.0, side * PI * 0.5) + _spots([-side * (W * 0.5 + 1.05)], [D * 0.12, -D * 0.1], 0.0, -side * PI * 0.5); var out := _spots([side * W * 0.36, -side * W * 0.36, side * W * 0.44], [foot + 0.55, foot + 0.85], 0.0, rng.randf_range(-0.12, 0.12))
		_place(s, got.yard, Vector3(1.8, 0.8, 0.8), round_ + out if p.has.street and got.street else out + round_, look)
	s.floor_y = p.base; s.storey = h
	if p.has.charm and got.charm and not p.through and not p.open and p.sides == 0:
		_place(s, got.charm, Vector3(p.bay * 1.16, h, 0.05), _spots([0.0], [front - porch + 0.13], p.base), look, hi + ["way", "door"])
	if p.has.vine and got.vine and not p.open and p.sides == 0:
		var k: float = rng.randi() % 2 * 2 - 1 if p.shape == "plain" else -p.hand
		if p.shape == "plain":
			_place(s, got.vine, Vector3(minf(D * 0.5, 2.6), h, 0.1), [Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3(k * (W * 0.5 + 0.13), p.base, rng.randf_range(-0.2, 0.2) * D))], look, hi)
		if porch > 0.9 and got.post.get("name", "") == "round":           # and up a post of the porch, round and round
			var stout := _stout(p); s.floor_y = -1.0
			_place(s, PIECES.pick("vine", p.style, rng, "twining"), Vector3(stout * 2.0, h, stout * 2.0), _spots([k * W * 0.5, -k * W * 0.5], [front], p.base), look, hi + ["way"])
	if p.has.plant and p.base < 1.5:
		for k in ([-1.0, 1.0] if p.bays > 1 else [-1.0]):                        # a pair, one each side of the way in
			s.floor_y = -1.0; var on := porch > 0.9; var turn := rng.randf() * TAU; var out := _spots([k * (steps + 0.6), k * (steps + 0.95), k * W * 0.36, k * W * 0.46, k * (W * 0.5 + 0.7)], [foot + 0.6, foot + 0.85], 0.0, turn)
			_place(s, got.plant, Vector3(0.9, 1.3, 0.9), (_spots([k * p.bay * 0.88, k * p.bay * 1.05, k * p.bay * 1.3, k * p.bay * 1.6, k * W * 0.42], [front - porch * 0.5, front - porch + 0.55], p.base, turn) if on else []) + out, look)
	# what the place calls for (places.gd): stones on the roof, piers against the walls, a chain for the rain, boards over the mud
	s.floor_y = 0.0; s.storey = maxf(2.0, eave)
	if got.roof_weight:
		s.floor_y = -9.0; PIECES.draw(got.roof_weight, s, Vector3.ONE, rng, look.merged({"slopes": s.slopes.slice(p.get("slopes_from", 0))}))
	if got.buttress and not p.open and not p.through:
		for q in [[Vector3(-W * 0.5 - 0.10, 0, 0), -PI * 0.5, D], [Vector3(W * 0.5 + 0.10, 0, 0), PI * 0.5, D], [Vector3(0, 0, -front - 0.10), PI, W]]:
			for k in [-0.30, 0.30]:
				var turn := Basis(Vector3.UP, q[1]); _place(s, got.buttress, Vector3(0.66, eave * 0.74, 0.86), [Transform3D(turn, q[0] + turn * Vector3(k * q[2], 0, 0)), Transform3D(turn, q[0] + turn * Vector3(k * q[2] * 0.6, 0, 0))], look, ["wall", "base", "post"])
	if got.spout and p.sides == 0:
		var x: float = W * 0.5 + maxf(0.82, p.eaves * 0.82) if p.roof != "gable" else W * 0.5 + 0.42; var z: float = front + maxf(0.82, p.eaves * 0.80)
		_place(s, got.spout, Vector3(0.6, eave + 0.1, 0.6), _spots([side * x, -side * x], [z, z - 0.12], eave + 0.1), look, ["base"])
	if got.path:
		var from: float = foot + run + 0.06
		s.at = Transform3D(Basis.IDENTITY, Vector3(_door_at(p), 0, from)); PIECES.draw(got.path, s, Vector3(steps * 1.5, 0.1, 2.9), rng, look)
	if p.has.bank and p.snow > 0.05 and not got.base.name in ["timber_deck", "staddles"]: _heaps(s, p, foot, run, steps)
	s.at = Transform3D.IDENTITY


## What was shovelled off the way in: heaps, a shovelful at a time, wherever there's room beside it.
static func _heaps(s, p, foot: float, run: float, steps: float) -> void:
	if s.low:
		return
	s.floor_y = -3.0; s.storey = 12.0; s.at = Transform3D.IDENTITY
	for k in [-1.0, 1.0]:
		for j in 3:
			var big: float = p.snow * s.spare.randf_range(0.35, 0.62); var at := Vector3(k * (steps + 0.42 + 0.22 * s.spare.randf()), 0, foot + run + 0.05 + j * 0.55)
			if s.meets(AABB(at - Vector3(big, 0, big), Vector3(big * 2.0, big * 0.6, big * 2.0)), ["way", "base"], 0.1) != "": continue
			s.turned(PackedVector2Array([Vector2(big * 1.25, -0.08), Vector2(big * 1.17, big * 0.07), Vector2(big * 1.0, big * 0.21), Vector2(big * 0.76, big * 0.39), Vector2(big * 0.46, big * 0.54), Vector2(big * 0.18, big * 0.61), Vector2(0, big * 0.63)]), at, "snow", 13)


## What's round it: a courtyard's wall and gate, and the garden behind.
static func _grounds(s, p, got, r) -> void:
	var look := {"style": p.style, "snow": p.snow, "trade": p.trade, "bloom": p.bloom, "lantern": p.lanterns}
	var m := _spans(p); var g := plot(p); var W: float = m.w; var D: float = m.d
	s.at = Transform3D.IDENTITY; s.floor_y = -3.0; s.storey = 12.0
	if p.shape == "courtyard":
		var ends := []
		for q in _wings(p):
			ends.append(absf(q[0].origin.x))
		var half: float = ends[0]; var z: float = g.end.y - 0.7
		_fence(s, PIECES.pick("fence", p.style, r, p.pieces.get("wall_round", "tiled_wall")), PIECES.pick("gate", p.style, r, p.pieces.get("court_gate", {"moon_gate": 1.0} if p.stone else {"moon_gate": 2.0, "roofed": 2.0})), Vector3(-half, 0, z), Vector3(half, 0, z), 2.3, r, look, true)
		s.socket("gate", Vector3(0, 0, z + 1.0))
	if p.garden <= 0.0:
		return
	var bx := _back_door(p); var x0: float = -W * 0.5 - 0.3; var x1: float = W * 0.5 + 0.3; var near: float = -D * 0.5 - 0.3; var back: float = -D * 0.5 - 0.45 - p.garden
	var fence: Dictionary = got.fence; var gate: Dictionary = got.gate if not (got.gate.get("name", "") in ["moon_gate", "roofed"] and fence.get("name", "") != "tiled_wall") else PIECES.pick("gate", p.style, r, {"hurdle": 1.0, "lych": 1.0})
	var high: float = {"tiled_wall": 1.75, "drystone": 0.95}.get(fence.get("name", ""), 1.15)
	_fence(s, fence, {}, Vector3(x1, 0, near), Vector3(x1, 0, back), high, r, look)
	_fence(s, fence, gate, Vector3(x1, 0, back), Vector3(x0, 0, back), high, r, look, true, (x1 - bx) / (x1 - x0))
	_fence(s, fence, {}, Vector3(x0, 0, back), Vector3(x0, 0, near), high, r, look)
	s.socket("garden", Vector3(bx, 0, (near + back) * 0.5)); s.socket("garden_gate", Vector3(bx, 0, back - 1.0))
	# the ground: snow with a trodden path, or turned earth and grass
	var white: bool = p.snow > 0.05; var rows := []
	for j in (3 if s.low else 9):
		var line := PackedVector3Array(); var z := lerpf(back + 0.1, near, j / (2.0 if s.low else 8.0))
		for i in (3 if s.low else 13):
			var x := lerpf(x0 + 0.1, x1 - 0.1, i / (2.0 if s.low else 12.0)); var k: float = s.lumps.get_noise_2d(x * 1.7 + 90.0, z * 1.7)
			line.append(Vector3(x, (0.05 + 0.07 * p.snow * (k + 0.6)) * smoothstep(0.8, 1.5, absf(x - bx)) + 0.012, z))
		rows.append(line)
	s.sheet(rows, "snow" if white else "earth", true)
	if not s.low:
		var path := []
		for j in 9:
			var line := PackedVector3Array(); var z := lerpf(back - 0.9, near, j / 8.0)
			for i in 5:
				var u := i / 2.0 - 1.0; line.append(Vector3(bx + u * (0.95 + 0.1 * s.lumps.get_noise_2d(z * 2.0, 3.0)) + 0.12 * s.lumps.get_noise_2d(z, 50.0), 0.06 - 0.05 * u * u * u * u, z))
			path.append(line)
		s.sheet(path, "packed" if white else "gravel", true)
	# beds either side of it, and something at the far end or by the house
	var many := maxi(1, int((p.garden - 3.0) / 2.0)); var kept: int = r.randi() % 2
	for side in [-1.0, 1.0]:
		var wide: float = (x1 - bx if side > 0 else bx - x0) - 1.85; var mid: float = bx + side * (1.3 + wide * 0.5)
		if wide < 0.9:
			continue
		var spare: int = 0 if (side > 0) == (kept == 0) or wide < 2.0 else many - 1
		for k in many:
			var z: float = near - 1.6 - (k + 0.5) * (p.garden - 3.0) / many
			var spots := []
			for w_ in [wide, wide * 0.8, wide * 0.6]:
				for dz in [0.0, 0.25, 0.5, -0.25]: spots.append([Transform3D(Basis.IDENTITY, Vector3(mid + side * (wide - w_) * 0.4, 0.03, z + dz)), Vector3(w_, 0.5, 1.5)])
			if k == spare and got.backyard:
				var what := PIECES.pick("backyard", p.style, r, p.pieces.get("backyard"), p.snow)
				for q in spots: q[1] = Vector3(minf(q[1].x, 2.6), 1.8, 1.7)
				_place(s, what, Vector3.ONE, spots, look)
			else:
				var crop := PIECES.pick("crop", p.style, r, p.crops if not p.crops.is_empty() else null, p.snow)
				_place(s, crop, Vector3.ONE, spots, look)
	s.at = Transform3D.IDENTITY


## Fence from [a] to [b] (outside on the right as you go), in lengths of about 2 m, with a gate in the middle if there's one.
static func _fence(s, fence: Dictionary, gate: Dictionary, a: Vector3, b: Vector3, high: float, r, look, gap := false, where := 0.5) -> void:
	var dir := (b - a).normalized(); var turn := Basis(dir, Vector3.UP, dir.cross(Vector3.UP)); var long := a.distance_to(b)
	var way := (3.2 if gate.get("name", "") == "moon_gate" else 2.6 if gate.get("name", "") == "roofed" else 2.2) if gap else 0.0; var mid := long * where
	for q in ([[0.0, mid - way * 0.5], [mid + way * 0.5, long]] if gap else [[0.0, long]]):
		var n := maxi(1, roundi((q[1] - q[0]) / 2.1)); var each: float = (q[1] - q[0]) / n
		for i in n:
			s.at = Transform3D(turn, a + dir * (q[0] + (i + 0.5) * each))
			PIECES.draw(fence, s, Vector3(each, high, 0.2), r, look)
			s.solid(Vector3(each, high, 0.24), Vector3(0, high * 0.5, 0))
	if gap and gate:
		s.at = Transform3D(turn, a + dir * mid)
		PIECES.draw(gate, s, Vector3(way, high, 0.3), r, look)
	s.at = Transform3D.IDENTITY


# ------------------------------------------------------------------------------------------------- what it's made of

## What sort of stuff each finish is; the numbers are building.gdshader's. A new finish: a name here, and a colour below.
const KIND := {"post": 0, "trim": 0, "trim2": 0, "door": 1, "wood": 1, "floor": 1, "under": 1, "bark": 1, "wall": 2, "stone": 3, "roof": 4, "ridge": 4, "brick": 5, "gold": 6,
	"snow": 7, "paper": 8, "lantern": 8, "ice": 9, "trim_stone": 10, "cap": 10, "bronze": 6, "leaf": 11, "leaf_dark": 11, "leaf2": 11, "moss": 11, "flower": 11, "cloth": 12, "banner": 12, "paper_dark": 16,
	"sign": 13, "dark": 13, "jar": 13.15, "honey": 13, "chilli": 13, "earth": 14, "packed": 15, "gravel": 15, "straw": 25, "rope": 25, "cloth_blue": 12, "cloth_green": 12, "bud": 11, "label": 13, "mat": 12, "smoke": 9, "wool": 25, "quilt": 24, "knit": 21, "knit_blue": 21, "knit_green": 21, "knit_cream": 21, "knit_gold": 21, "knit_brown": 21, "honey_lit": 8, "red_lantern": 8,
	"red_paint": 13, "blue_paint": 13, "pink_paint": 12, "green_glass": 13, "brown_glass": 13, "cream": 12, "fur": 25, "bamboo": 25, "hay": 26, "glass": 27,
	"rubble": 19, "cliff": 22, "flag": 22, "quoin": 22, "amber": 22, "hewn": 23, "glow": 8, "glow2": 8, "jade": 13, "water": 13, "pad": 28, "pad2": 28, "toad": 29, "toad_dark": 29, "tongue": 30, "lip": 29, "eye": 8, "petal": 12, "copper": 6, "syrup": 31, "brew": 31, "wine": 31, "cork": 14}
const ROOFS := {"thatch": 17, "slate": 18, "iron": 20}              # what's on the roof, if it isn't tiles

static func kinds(p: Dictionary) -> Dictionary:
	if not ROOFS.has(p.tiles) and not p.stone: return KIND
	var out := KIND.duplicate()
	if ROOFS.has(p.tiles): out.roof = ROOFS[p.tiles]; out.ridge = 17 if p.tiles == "thatch" else 3 if p.tiles == "slate" else 13
	if p.stone: out.masonry = 23 if p.cliff > 0.0 else 3 if p.dressed else 19; out.brick = out.masonry
	return out



## Every finish a piece can ask for, for this plan: a Color, or a Material of your own (order: "finishes").
static func finishes(p: Dictionary) -> Dictionary:
	var out := {
		"roof": {"grey": Color("6f7787"), "green": Color("4c8a70"), "gold": Color("c9963a"), "red": Color("a9543f"), "slate": Color("5c6672"), "thatch": Color("a08a5c"), "iron": Color("6e5348")}[p.tiles],
		"ridge": {"grey": Color("626a7a"), "green": Color("3f7560"), "gold": Color("a97a2c"), "red": Color("8a4233"), "slate": Color("7c8088"), "thatch": Color("8c7446"), "iron": Color("4a3a34")}[p.tiles], "cap": Color("6a7080"),
		"floor": Color("80593a"), "wood": Color("5f4330"), "under": Color("47331f"), "bark": Color("5a4636"),
		"stone": Color("9a9a9c"), "trim_stone": Color("b3aea3"), "brick": Color("80828a"), "earth": Color("6a543c"),
		"paper": Color("ffdca6"), "paper_dark": Color("6e6250"), "lantern": Color("ff9a4c"), "gold": Color("dba83f"), "honey": Color("d98a1e"),
		"snow": Color.WHITE, "ice": Color("cfe6f5"), "leaf": Color("56803c"), "leaf_dark": Color("2a4422"), "leaf2": Color("8a9440"), "moss": Color("56602c"), "flower": Color("d9607c"), "chilli": Color("c22a1a"),
		"sign": Color("2f1d15"), "dark": Color("17120f"), "jar": Color("80553a"), "banner": Color("b8261e"), "packed": Color.WHITE, "gravel": Color("9a8a6c"), "straw": Color("d9b45c"), "rope": Color("a98a58"), "cloth_blue": Color("3a6d92"), "cloth_green": Color("5c8a52"), "bud": Color("7fa045"), "smoke": Color("bcd8cf"), "wool": Color("e8ddca"),
		"honey_lit": Color("f2a01e"), "red_lantern": Color("ff4a30"), "red_paint": Color("b8322a"), "blue_paint": Color("2f6a9a"), "pink_paint": Color("e07a9a"),
		"green_glass": Color("3f8a55"), "brown_glass": Color("7a4a22"), "cream": Color("f2e6cc"), "fur": Color("cfa57a"), "bamboo": Color("d0b070"), "bronze": Color("7d6a3e"),
		"quilt": Color("4a6a86"), "knit": Color("a8382c"), "knit_blue": Color("4a6f90"), "knit_green": Color("5f7a48"), "knit_cream": Color("e6d6b8"), "knit_gold": Color("cf9a3c"), "knit_brown": Color("8a6246"),
		"hay": Color("c79c48"), "glass": glass(), "shade": shade(),
		"rubble": Color("9a958c"), "cliff": Color("c9c5bb"), "hewn": Color("beb8ab"), "flag": Color("a3a5a8"), "quoin": Color("b9b5ab"), "amber": Color("b07a34"), "glow": Color("58ffd0"), "glow2": Color("9a8cff"), "jade": Color("4aa877"), "water": Color("2c4a52"),
		"pad": Color("5d8a38"), "pad2": Color("86973a"), "toad": Color("8a9a4a"), "toad_dark": Color("5f7434"), "tongue": Color("c4586a"), "lip": Color("6d7a34"), "eye": Color("ffb43c"), "petal": Color("e8a0b4"), "copper": Color("b5653a"), "syrup": Color("e8961c"), "brew": Color("d9b45a"), "wine": Color("a8483a"), "cork": Color("b98a58"), "label": Color("efe2c4"), "mat": Color("b59658"), "glassware": glassware(), "glass_green": glassware(), "glass_brown": glassware(), "glass_blue": glassware(),
	}
	out.merge(ROCKS.get(p.rocks, {}), true)
	if p.cover == "ash": out.merge({"snow": Color("4a4643"), "packed": Color("4a4643")}, true)
	for k in STYLES.get(p.style, {}).get("finishes", {}): out[k] = Color(STYLES[p.style].finishes[k])
	out.merge(p.colours, true)
	if p.stone: out.masonry = out.hewn if p.cliff > 0.0 else out.quoin if p.dressed else out.rubble; out.brick = out.masonry
	out.merge(p.finishes, true)
	return out


static var _glass: ShaderMaterial
static var _shade: ShaderMaterial
## Glass you can see through: s.pane(size, mid, "glass").
static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new(); _glass.shader = load("res://shaders/building_glass.gdshader"); _glass.set_shader_parameter("weather", load("res://assets/textures/weather/weather.png")); _glass.set_shader_parameter("plain", FINE.plain_materials()); _glass.set_meta("coded", true)
	return _glass


## Jars and bottles: four finishes, all the one glass, so a shelf of them is one draw.
static var _ware: ShaderMaterial
static func glassware() -> ShaderMaterial:
	if _ware == null:
		_ware = ShaderMaterial.new(); _ware.shader = load("res://shaders/glassware.gdshader"); _ware.set_shader_parameter("weather", load("res://assets/textures/weather/weather.png")); _ware.set_meta("coded", true); _ware.set_meta("hurts", true); _ware.set_meta("tints", {"glass_green": Color("3f9a5c"), "glass_brown": Color("8a4a1c"), "glass_blue": Color("3a78b8")})
	return _ware


## The dark under things: s.shade(size, mid).
static func shade() -> ShaderMaterial:
	if _shade == null: _shade = ShaderMaterial.new(); _shade.shader = load("res://shaders/contact_shade.gdshader")
	return _shade


static func surface(p: Dictionary) -> Material:
	var key := "%.1f %.1f %.1f %.1f %s %s %.1f" % [p.snow, p.age, p.mud, p.moss, p.cover, p.rocks == "jade", p.sky]
	if not _finish.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/building.gdshader")
		m.set_shader_parameter("weather", load("res://assets/textures/weather/weather.png"))
		m.set_shader_parameter("snow", snappedf(p.snow, 0.1)); m.set_shader_parameter("age", snappedf(p.age, 0.1))
		m.set_shader_parameter("mud", p.mud); m.set_shader_parameter("mossy", p.moss); m.set_shader_parameter("jade", 1.0 if p.rocks == "jade" else 0.0); m.set_shader_parameter("ash", 1.0 if p.cover == "ash" else 0.0)
		m.set_shader_parameter("plain", FINE.plain_materials()); m.set_shader_parameter("daylight", snappedf(p.sky, 0.1))
		_finish[key] = m; STIR.materials.append(m)
	return _finish[key]


static func _lights(root: Node3D, lamps: Array) -> void:
	for lamp in lamps:                                                              # (a place; or [a place, how strong, how far] for one that's got a room to light)
		var l := OmniLight3D.new(); var its: Array = lamp if lamp is Array else [lamp, 1.1, 5.6]; l.light_color = Color(1.0, 0.62, 0.32); l.light_energy = its[1]; l.omni_range = its[2]; l.position = its[0]
		l.distance_fade_enabled = true; l.distance_fade_begin = 32.0; l.distance_fade_length = 10.0
		root.add_child(l)


## (What colour the bits are.)
static func _tinted(loose: Array, fin: Dictionary) -> Array:
	for q in loose:
		var c: Variant = fin.get(q.get("finish", "snow"), Color.WHITE); q["tint"] = c if c is Color else Color("cfe4ea") if str(q.get("finish")).begins_with("glass") else Color("8a7a66")
	return loose


static func _body(root: Node3D, built: Dictionary, near: MeshInstance3D = null, hides: OccluderInstance3D = null) -> void:
	if built.solids.is_empty() and built.ramps.is_empty() and built.hulls.is_empty():
		return
	var body: StaticBody3D = BODY.new(); body.name = "Body"
	body.near = near; body.hides = hides; body.loose = built.get("loose", []); body.springs = built.get("springs", [])
	for q in built.solids + built.ramps:
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = q[1]; c.shape = b; c.transform = q[0]
		body.add_child(c)
		if q.size() > 2: body.panes[q[2]] = c                                # (a window: solid until it's broken)
	for q in built.get("hulls", []):
		var c := CollisionShape3D.new(); var b := ConvexPolygonShape3D.new(); b.points = q[1]; c.shape = b; c.transform = q[0]
		body.add_child(c)
	root.add_child(body)


## Make one where it's to stand in the game's world, and it suits itself to what's there: snow, rock, mud, a slope, a cave...
## (places.gd, here). [level] is the game's level; [at] the middle of its plot; its front faces [yaw]. What style, if you
## don't say, is whatever they'd build there. On a slope it's set at the height of the ground at its door, with legs below.
static func put(level: Node3D, at: Vector3, yaw := 0.0, order := {}) -> Node3D:
	var o: Dictionary = order.duplicate(true); var seed_: int = o.get("seed", hash(at.snappedf(0.1)) % 10000); o["seed"] = seed_
	if not o.has("place"): o["place"] = PLACES.here(level, at)
	if not o.has("style"):
		var those := PLACES.styles(o.place)
		if those.is_empty(): those = ["shop", "house", "house", "teahouse"]
		o["style"] = those[seed_ % those.size()]
	var p := roll(o); var g := plot(p); var turn := Transform3D(Basis(Vector3.UP, yaw), at); var level_ := at.y; var under: bool = PLACES.of(o.place).get("dark", 0.0) > 0.5
	if not under and not o.get("keep_height", false):
		level_ = PLACES.ground(level, turn * Vector3(0, 0, g.end.y - 0.5)); var least := level_
		for x in [g.position.x, 0.0, g.end.x]:
			for z in [g.position.y, 0.0, g.end.y]: least = minf(least, PLACES.ground(level, turn * Vector3(x, 0, z)))
		if level_ - least > 0.25: o["legs"] = maxf(p.legs, snappedf(p.base + level_ - least + 0.4, 0.1)); p = roll(o)
	var it := make(p); it.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, level_, at.z)); level.add_child(it)
	return it


## Any piece on its own, to stand wherever you like: piece("street", "vending"), piece("gate", "moon_gate", Vector3(2.4, 2, 0.3)),
## piece("crop", "cabbages", Vector3(6, 0.5, 3)). An empty name takes one at random. [order] sets colours, trade, snow and seed.
static func piece(slot: String, name := "", size := Vector3(1.4, 1.8, 1.0), order := {}, far_off := 60.0) -> Node3D:
	var root := own("%s %s %s" % [slot, name, size], order, func(s, r, look: Dictionary, p: Dictionary): PIECES.draw(PIECES.pick(slot, p.style, r, name if name != "" else null, p.snow), s, size, r, look), far_off)
	root.name = "%s_%s" % [slot.capitalize(), name]
	return root


## Anything else you'd like made of the same stuff: [draw](s, r, look, plan) draws it with shape.gd's tools, and it comes back
## with its far-off version, what you bump into, what breaks and what sways all seen to. [key] says what makes it different
## from the next one (two with the same key and order share a mesh). The docks are made this way: harbour.gd.
static func own(key: String, order: Dictionary, draw: Callable, far_off := 60.0) -> Node3D:
	var p := roll(order); key += " " + var_to_str(p)
	if not _kept.has(key):
		var built := {}
		for far in [false, true]:
			var s = SHAPE.new(); s.low = far; s.snow = p.snow; s.lumps.seed = p.seed * 7 + 3; s.lumps.frequency = 0.42; s.spare.seed = p.seed + 5; s.floor_y = -3.0; s.storey = 12.0
			var r := RandomNumberGenerator.new(); r.seed = hash("%s %d" % [key.left(24), p.seed])
			var look := {"style": p.style, "storey": 0, "lit": 1.0, "walk_in": false, "rich": p.rich, "legs": p.legs, "snow": p.snow, "trade": p.trade if p.trade != "" else "general", "sill": {}, "green": p.green, "bloom": p.bloom, "lantern": p.lanterns}
			look.merge(order.get("look", {}), true)
			draw.call(s, r, look, p)
			built["far" if far else "near"] = s.mesh(finishes(p), kinds(p), surface(p))
			if not far:
				built.merge({"solids": s.solids, "springs": s.springs, "ramps": s.ramps, "hulls": s.hulls, "lamps": s.lamps, "triangles": s.triangles(), "sockets": s.sockets, "loose": _tinted(s.loose, finishes(p)), "doors": s.doors.map(func(d): return {"mesh": d.leaf.mesh(finishes(p), kinds(p), surface(p)), "at": d.at, "size": d.size, "rest": d.rest})})
		_kept[key] = built
	var b: Dictionary = _kept[key]; var root := Node3D.new(); var gone := FINE.swap(far_off * 0.4, 14.0)
	for far in [false, true]:
		var m := MeshInstance3D.new(); m.name = "Far" if far else "Near"; m.mesh = b.far if far else b.near
		m.visibility_range_begin = gone if far else 0.0; m.visibility_range_end = far_off * 2.4 if far else gone
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(m)
	var near := root.get_node("Near") as MeshInstance3D
	var far := root.get_node("Far") as MeshInstance3D
	FINE.align_lod_bounds([near, far])
	var shade := FINE.shade(near, b.far)
	if shade: root.add_child(shade); FINE.align_lod_bounds([shade],near.custom_aabb)
	_body(root, b, root.get_node("Near"))
	for d in b.doors: DOOR.hang(root, d.mesh, d.at, d.size, d.rest, gone)
	_lights(root, b.lamps); root.set_meta("sockets", b.sockets); root.set_meta("triangles", b.triangles)
	return root


## Tie places together: covered or rope bridges between the upper floors of neighbours tall enough to have them, and
## strings of lanterns, flags, cloths and ropes across what's left. [made] is any buildings under [parent]; the ones a
## bridge meets are made again with a door and a gap in the rail where it lands.
##   how: bridges, strings (how likely, 0..1), reach (metres), seed, bridge ("covered", "arched", "rope"), what (["lanterns", "flags", ...])
static func join(parent: Node3D, made: Array, how := {}) -> Array[Node3D]:
	return load("res://scripts/buildings/joins.gd").join(parent, made, how)


## Two rows of buildings facing each other across a street [wide] metres, joined up overhead.
static func lane(parent: Node3D, path: PackedVector3Array, seed_: int, styles: Variant = ["shop", "shop", "house", "teahouse"], wide := 7.0, order := {}, ground := Callable(), how := {}) -> Array[Node3D]:
	var rows := [PackedVector3Array(), PackedVector3Array()]
	for i in path.size():
		var along := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]; along.y = 0.0
		var away := Vector3.UP.cross(along.normalized()) * wide * 0.5
		rows[0].append(path[i] + away); rows[1].append(path[i] - away)
	rows[1].reverse()
	var out := street(parent, rows[0], seed_, styles, 0.6, order, ground); out.append_array(street(parent, rows[1], seed_ + 101, styles, 0.6, order, ground))
	out.append_array(join(parent, out, {"seed": seed_}.merged(how, true)))
	return out


## A fence along [path] (points on the ground; outside is on your right as you go), with a gate halfway if you name one.
static func fence(parent: Node3D, path: PackedVector3Array, name := "bamboo", gate := "", high := 1.15, order := {}) -> void:
	for i in path.size() - 1:
		var a := path[i]; var b := path[i + 1]; var flat := Vector3(b.x - a.x, 0, b.z - a.z); var long := flat.length(); var dir := flat.normalized()
		var way := (3.2 if gate == "moon_gate" else 2.6 if gate == "roofed" else 2.2) if gate != "" and i == (path.size() - 1) / 2 else 0.0
		for q in ([[0.0, (long - way) * 0.5], [(long + way) * 0.5, long]] if way > 0.0 else [[0.0, long]]):
			var n := maxi(1, roundi((q[1] - q[0]) / 2.1)); var each: float = (q[1] - q[0]) / n
			for j in n:
				var u: float = (q[0] + (j + 0.5) * each) / long; var f := piece("fence", name, Vector3(snappedf(each, 0.01), high, 0.2), order.merged({"seed": j % 4}, true))
				f.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)) * Basis(Vector3.BACK, atan2(b.y - a.y, long)), a.lerp(b, u)); parent.add_child(f)
				var c := StaticBody3D.new(); var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(each, high, 0.24); cs.shape = box; cs.position.y = high * 0.5; c.add_child(cs); f.add_child(c)
		if way > 0.0:
			var g := piece("gate", gate, Vector3(way, high, 0.3), order); g.transform = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), (a + b) * 0.5); parent.add_child(g)


## The renderer leaves out whatever a house stands in front of (every player's view has occlusion culling on: main.gd). It goes when a window does (building_body.gd). It hangs on
## the near mesh, so that whoever puts a house away puts this away with it.
static func _hides(built: Dictionary, near: Node3D) -> OccluderInstance3D:
	var those: PackedVector3Array = built.get("blocks", PackedVector3Array())
	if those.is_empty(): return null
	if not built.has("hides"):
		var o := ArrayOccluder3D.new(); var k := PackedInt32Array(); k.resize(those.size()); for i in k.size(): k[i] = i
		o.set_arrays(those, k); built["hides"] = o
	var it := OccluderInstance3D.new(); it.name = "Hides"; it.occluder = built.hides; near.add_child(it); return it


## What throws a house's shadow on a phone: its walls and roofs as plain slabs (shape.gd, casts_()). The far-off version if there's something about it those don't tell.
static var _cast_of: StandardMaterial3D
static func _cast(built: Dictionary) -> ArrayMesh:
	var those: PackedVector3Array = built.get("casts", PackedVector3Array())
	if not FINE.lite or those.is_empty(): return built.far
	if not built.has("cast"):
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = those; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var a := m.get_aabb().size; var b: Vector3 = built.far.get_aabb().size; built["cast"] = m if minf(a.x / b.x, minf(a.y / b.y, a.z / b.z)) > 0.62 else built.far
		if _cast_of == null: _cast_of = StandardMaterial3D.new(); _cast_of.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _cast_of.cull_mode = BaseMaterial3D.CULL_DISABLED
	return built.cast


static func _node(p: Dictionary, built: Dictionary) -> Node3D:
	var root := Node3D.new(); root.name = "Building_%s_%d" % [p.style, p.seed]
	if p.name != "" and built.sockets.has("sign"):
		var l := Label3D.new(); l.name = "Name"; l.text = p.name; l.font_size = 60; l.outline_size = 10; l.modulate = Color("ffd98a"); l.outline_modulate = Color("2a130a")
		l.pixel_size = minf(0.0062, p.bay * 0.66 / maxf(ThemeDB.fallback_font.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x, 1.0)); l.position = built.sockets.sign + Vector3(0, 0.0, 0.03); l.rotation.x = 0.16      # (as wide as the letters really are)
		l.visibility_range_end = 45.0; l.visibility_range_end_margin = 4.0; l.shaded = true; l.double_sided = false
		root.add_child(l)
	if p.trade == "honey" and built.sockets.has("drip_from"): root.add_child(Liquid.ooze(built.sockets.drip_from, built.sockets.drip_to, 0.42, Vector3.BACK, p.base, p.seed + 1, 0.045))
	var pours := 0
	while built.sockets.has("honey_%d_a" % pours):                                 # what comes over the eaves; down to the street from the lowest ones
		var way := []; for e in 5: way.append(built.sockets["honey_%d_%s" % [pours, "abcde"[e]]])
		pours += 1; root.add_child(Liquid.eaves(way, 0.05 if way[0].y < p.base + p.high * 1.5 else INF, p.seed * 31 + pours))
	var size := footprint(p); var swap := FINE.swap(clampf(size.length() * 3.4, 38.0, 90.0), size.length() * 0.7 + 14.0)
	var near := MeshInstance3D.new(); near.name = "Near"; near.mesh = built.near
	near.visibility_range_end = swap            # (no margins: with one, a thing first seen from just that far off isn't drawn at all)
	root.add_child(near)
	var far := MeshInstance3D.new(); far.name = "Far"; far.mesh = built.far
	far.visibility_range_begin = swap
	far.visibility_range_end = maxf(420.0, size.length() * 60.0)
	root.add_child(far)
	FINE.align_lod_bounds([near, far])
	var cast := _cast(built); var shade := FINE.shade(near, cast)
	if shade:
		root.add_child(shade); FINE.align_lod_bounds([shade],near.custom_aabb)
		if cast != built.far: shade.material_override = _cast_of; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shade.visibility_range_end = size.length() + 48.0      # (as far as a phone's shadows go: near or far, it's the same one)
	_body(root, built, near, _hides(built, near))
	var middle: Vector3 = built.near.get_aabb().get_center()
	for d in built.doors: DOOR.hang(root, d.mesh, d.at, d.size, d.rest, swap + (d.at.origin as Vector3).distance_to(middle))      # (it measures from itself: without that the ones at the back were gone before the house was)
	_lights(root, built.lamps)
	root.set_meta("size", size); root.set_meta("order", p); root.set_meta("sockets", built.sockets); root.set_meta("levels", built.levels); root.set_meta("bore", bore(p)); root.set_meta("ties", built.ties); root.set_meta("route", built.route)
	root.set_meta("triangles", Vector2i(built.triangles, built.far_triangles))
	return root
