extends RefCounted
## What's scattered about on the land: rocks, trees, bushes, logs, and (near whoever's looking) grass, flowers, pebbles and reeds.
## Real things, not pictures of them: rocks and trunks are solid, and everything that grows moves (shaders/land_plant.gdshader).
##
## Each kind says what sort of ground it likes, and the land decides where that is. To add one:
##
##   LandMaker.scatter("toadstool", {"make": func(seed, land): return my_mesh, "likes": {"green": [0.3, 0.7], "shade": [0.2, 0.6]},
##       "per": 0.02, "size": [0.6, 1.2], "near": true})
##
##   make    func(seed, land) -> Mesh, standing on y = 0         kinds  how many different ones to make (3)
##   likes   what has to be there: {layer: [none of it here, plenty here]}; [0.5, 0.2] the other way round means it keeps away. Layers:
##           the land's own (road wet snow green mud scree ash kept) and steep (rise over run), foot (below a cliff), brink (the top edge of a
##           drop), shore (by water), side (beside a road), high (0 bottom .. 1 top), clump (patches), shade (hollows), thaw (where the lower world's snow gives out)
##   per     at most this many to a square metre      apart  metres between two of them (about)      share  0..1, thin it out by hand
##   size    [least, most]      sink  how far it goes into the ground, times its size      lean  0 upright .. 1 square to the slope
##   foot    how far out it stands from its middle, times its size: on a slope it goes down till the low side's in the ground too
##   off     metres it keeps its middle from a road      wide  how far it reaches from its middle, times its size: none of that's on a road either
##   out     true: it faces out of the hill      solid  "" | "rock" (its own shape) | a number (a trunk that thick, metres)
##   far     metres at which it's dropped; "plain": func(seed, land) -> a simpler mesh for beyond [swap] metres
##   bits    what it breaks into when it goes, if it isn't snow: "ice"          material  something of your own to draw it with
##   loose   true: it's snow, and it gives way when somebody treads on it, brushes it or lands near it        white  3: snow all over
##   holds   how much snow stays on it (0.7: a good bit's come off, more off some than others)
##   near    true: small stuff, only there near the players       dry stiff mossy  0..1 how it's drawn
##   exclude_roots   exact authored world XZ root exclusions (2 cm tolerance), after original variant assignment; non-near scatter only
## An order's "scatter" changes any of it for one land: {"pine": {"share": 0.3}, "boulder": false, "fern": {"per": 0.4}}

const FINE := preload("res://scripts/visual/how_fine.gd")
const SUMMIT_TREADS:=preload("res://scripts/dungeons/weaver_summit_tread_source.gd")
const HIGHLAKE_TREAD:=preload("res://scripts/dungeons/dragon_highlake_tread_source.gd")
const CELL := 48.0
const CLIMATE := preload("res://scripts/land/climate.gd")
const SPECK := 140.0                       # where a tree turns into its outline
static var kinds := {}
# Share only original built-in seed-only mesh resources across lands.
# Each land still owns its original catalogue and every instance/shape;
# weak references never hold GPU/CPU resources after its last real owner.
static var _seed_factories:Dictionary={}
static var _shared_geometry:Dictionary={}
static var _shared_geometry_hits:=0
static func _geometry_key(land,k:Dictionary,mode:String)->String:
	var original:Dictionary=_seed_factories.get(k.get("name",""),{})
	if not original.has(mode) or original[mode]!=k.get(mode):return ""
	return "%s:%s:%s:%s:%s:%s" % [k.name,mode,land.seed_%5,k.get("kinds",3),FINE.lite,FINE.handheld]

static func _seed_geometry(land,k:Dictionary,mode:String)->Array:
	var key:=_geometry_key(land,k,mode)
	if key.is_empty() or "--qa-dress-no-mesh-sharing" in OS.get_cmdline_user_args():
		var local:=[];for i in k.get("kinds",3):local.append(k[mode].call(i+(land.seed_%5)*10,land))
		return local
	var refs:Array=_shared_geometry.get(key,[])
	var out:Array=[]
	var next:Array=[]
	for i in k.get("kinds",3):
		var mesh:Mesh=refs[i].get_ref() if i<refs.size() else null
		if mesh==null:mesh=k[mode].call(i+(land.seed_%5)*10,land)
		else:_shared_geometry_hits+=1
		out.append(mesh);next.append(weakref(mesh))
	_shared_geometry[key]=next
	return out


## The colour of a blade of grass, at its foot and at its tip: dark olive up on the mountain, fresher where it's warm and wet.
static func _blade(land, tip: int) -> Color: var lush := 1.0 if land.order.get("climate", false) else smoothstep(0.75, 1.1, float(land.place.get("green", 0.0)) + 0.4 * float(land.place.get("wet", 0.0))); return [Color(0.105, 0.125, 0.075).lerp(Color(0.20, 0.27, 0.10), lush), Color(0.36, 0.41, 0.22).lerp(Color(0.50, 0.60, 0.24), lush)][tip]


static func _start() -> void:
	if not kinds.is_empty(): return
	var P = load("res://scripts/land/plants.gd"); var R = load("res://scripts/land/rocks.gd")
	kinds = {
		# rock
		"crag": {"wide": 2.4, "foot": 1.6, "make": func(s, l): return R.crag(s), "plain": func(s, l): return R.crag(s, true), "speck": func(s, l): return R.crag(s, true, true), "kinds": 5, "swap": 45.0, "rock": true, "solid": "rock", "likes": {"steep": [0.55, 0.95], "sheer": [2.0, 1.25], "road": [0.15, 0.0], "kept": [0.4, 0.1], "wet": [0.5, 0.2], "clump": [0.36, 0.66]}, "per": 0.0075, "apart": 4.0, "size": [0.7, 3.4], "small": 1.7, "sink": 0.35, "out": true, "far": 420.0},
		"spire": {"wide": 1.6, "foot": 0.9, "make": func(s, l): return R.spire(s), "plain": func(s, l): return R.spire(s, true), "kinds": 4, "swap": 38.0, "rock": true, "solid": "rock", "likes": {"foot": [0.25, 0.7], "steep": [0.9, 0.5], "road": [0.1, 0.0], "kept": [0.3, 0.0], "wet": [0.5, 0.2], "clump": [0.40, 0.62]}, "per": 0.006, "apart": 6.0, "size": [0.5, 1.5], "lean": 0.15, "far": 260.0},
		"boulder": {"wide": 1.2, "foot": 0.7, "make": func(s, l): return R.boulder(s), "plain": func(s, l): return R.boulder(s, true), "kinds": 6, "swap": 26.0, "rock": true, "solid": "rock", "likes": {"foot": [0.0, 0.55], "steep": [0.9, 0.55], "road": [0.12, 0.0], "kept": [0.3, 0.0], "clump": [0.3, 0.6]}, "per": 0.020, "apart": 2.6, "size": [0.35, 2.0], "small": 2.2, "lean": 0.85, "sink": 0.04, "far": 170.0},
		"bank stone": {"wide": 0.9, "foot": 0.5, "make": func(s, l): return R.bank(s), "plain": func(s, l): return R.bank(s, true), "kinds": 4, "swap": 24.0, "rock": true, "solid": "rock", "likes": {"shore": [0.35, 0.8], "steep": [0.75, 0.40], "road": [0.1, 0.0]}, "per": 0.14, "apart": 1.5, "size": [0.3, 1.2], "small": 1.8, "lean": 0.85, "sink": 0.05, "far": 120.0, "wet": 0.6},
		"slab": {"wide": 1.6, "foot": 1.0, "make": func(s, l): return R.slab(s), "plain": func(s, l): return R.slab(s, true), "kinds": 4, "swap": 26.0, "rock": true, "solid": "rock", "likes": {"steep": [0.75, 0.35], "road": [0.12, 0.0], "kept": [0.3, 0.0], "brink": [0.05, 0.5]}, "per": 0.015, "apart": 3.0, "size": [0.6, 1.5], "lean": 0.9, "far": 140.0},
		# trees
		"pine": {"make": func(s, l): return P.pine(s), "plain": func(s, l): return P.pine(s, true), "speck": func(s, l): return P.pine(s, true, true), "kinds": 5, "swap": 55.0, "solid": 0.30, "likes": {"steep": [1.0, 0.6], "road": [0.06, 0.0], "kept": [0.15, 0.0], "wet": [0.4, 0.15], "clump": [0.38, 0.60], "high": [1.0, 0.72], "ash": [0.4, 0.1]}, "per": 0.024, "apart": 4.0, "size": [0.45, 1.15], "sink": 0.02, "far": 520.0, "stiff": 0.75, "trees": true},
		"tall pine": {"make": func(s, l): return P.tall_pine(s), "plain": func(s, l): return P.tall_pine(s, true), "speck": func(s, l): return P.tall_pine(s, true, true), "kinds": 5, "swap": 55.0, "solid": 0.42, "likes": {"steep": [0.9, 0.5], "road": [0.05, 0.0], "kept": [0.12, 0.0], "wet": [0.4, 0.15], "clump": [0.16, 0.42], "ash": [0.4, 0.1]}, "per": 0.0, "holds": 0.70, "apart": 5.0, "size": [0.75, 1.1], "sink": 0.01, "far": 520.0, "stiff": 0.9, "trees": true},      # (a wood you can walk about in: ask for it, "per" 0.012 or so)
		"leaning pine": {"make": func(s, l): return P.leaner(s), "plain": func(s, l): return P.leaner(s, true), "speck": func(s, l): return P.leaner(s, true, true), "kinds": 5, "swap": 45.0, "solid": 0.22, "likes": {"brink": [0.10, 0.45], "road": [0.1, 0.0], "kept": [0.3, 0.0], "wet": [0.4, 0.15], "ash": [0.4, 0.1]}, "per": 0.020, "apart": 5.0, "size": [0.7, 1.4], "out": true, "yaw": -PI * 0.5, "far": 260.0, "stiff": 0.8, "trees": true},
		"blossom": {"make": func(s, l): return P.spreading(s, P.BLOSSOM), "plain": func(s, l): return P.spreading(s, P.BLOSSOM, true), "kinds": 3, "swap": 40.0, "solid": 0.26, "likes": {"green": [0.35, 0.7], "side": [0.1, 0.6], "steep": [0.5, 0.25], "kept": [0.3, 0.0]}, "per": 0.007, "apart": 7.0, "size": [0.75, 1.15], "far": 240.0, "stiff": 0.6, "trees": true},
		"leafy": {"make": func(s, l): return P.spreading(s, P.LEAFY), "plain": func(s, l): return P.spreading(s, P.LEAFY, true), "kinds": 3, "swap": 40.0, "solid": 0.26, "likes": {"green": [0.45, 0.8], "steep": [0.6, 0.3], "road": [0.06, 0.0], "kept": [0.15, 0.0], "high": [0.6, 0.3], "clump": [0.62, 0.42]}, "per": 0.006, "apart": 6.0, "size": [0.8, 1.4], "far": 300.0, "stiff": 0.6, "trees": true},
		"willow": {"make": func(s, l): return P.willow(s), "plain": func(s, l): return P.willow(s, true), "kinds": 4, "swap": 40.0, "solid": 0.36, "likes": {"shore": [0.0, 0.35], "green": [0.2, 0.5], "steep": [0.5, 0.25], "road": [0.05, 0.0]}, "per": 0.0, "apart": 7.0, "size": [0.8, 1.2], "sink": 0.02, "far": 300.0, "stiff": 0.15, "trees": true},      # (by still water: ask for some)
		"bamboo": {"make": func(s, l): return P.bamboo(s), "plain": func(s, l): return P.bamboo(s, true), "kinds": 4, "swap": 34.0, "solid": 0.5, "likes": {"green": [0.4, 0.75], "steep": [0.7, 0.35], "road": [0.06, 0.0], "kept": [0.15, 0.0], "high": [0.45, 0.2], "clump": [0.66, 0.80]}, "per": 0.05, "apart": 2.4, "size": [0.75, 1.3], "far": 200.0, "stiff": 0.35, "trees": true},
		"snag": {"make": func(s, l): return P.snag(s), "kinds": 3, "solid": 0.2, "likes": {"steep": [0.8, 0.4], "road": [0.06, 0.0], "kept": [0.15, 0.0], "wet": [0.4, 0.15], "clump": [0.30, 0.42]}, "per": 0.0022, "apart": 8.0, "size": [0.7, 1.2], "far": 200.0, "stiff": 0.9, "trees": true},
		"log": {"wide": 1.6, "make": func(s, l): return P.log_(s), "kinds": 3, "solid": "rock", "likes": {"steep": [0.4, 0.15], "road": [0.05, 0.0], "kept": [0.1, 0.0], "wet": [0.4, 0.1], "clump": [0.42, 0.6]}, "per": 0.0025, "apart": 6.0, "size": [0.8, 1.2], "lean": 1.0, "far": 90.0, "stiff": 1.0},
		"stump": {"make": func(s, l): return P.stump(s), "kinds": 3, "solid": 0.42, "likes": {"steep": [0.5, 0.2], "road": [0.05, 0.0], "kept": [0.1, 0.0], "wet": [0.4, 0.1], "clump": [0.42, 0.6]}, "per": 0.0025, "apart": 5.0, "size": [0.8, 1.3], "lean": 0.3, "far": 80.0, "stiff": 1.0},
		"bush": {"make": func(s, l): return P.bush(s, P.BUSH if s % 3 else P.LEAFY), "kinds": 6, "likes": {"green": [0.15, 0.6], "steep": [0.9, 0.5], "road": [0.08, 0.0], "kept": [0.3, 0.0], "clump": [0.40, 0.56]}, "per": 0.035, "apart": 1.5, "size": [0.7, 1.7], "sink": 0.04, "far": 95.0, "stiff": 0.3, "bush": true},
		"dry bush": {"make": func(s, l): return P.bush(s, P.TWIGS), "kinds": 4, "likes": {"snow": [0.15, 0.5], "steep": [0.9, 0.5], "road": [0.08, 0.0], "kept": [0.3, 0.0], "clump": [0.40, 0.60]}, "per": 0.018, "apart": 1.8, "size": [0.6, 1.3], "far": 70.0, "stiff": 0.5, "bush": true},
		"vines": {"make": func(s, l): return P.vines(s), "kinds": 3, "likes": {"green": [0.0, 0.3], "brink": [0.35, 0.7], "road": [0.1, 0.0]}, "per": 0.03, "apart": 2.0, "size": [0.8, 1.5], "out": true, "far": 70.0, "stiff": 0.2},
		# snow that's only just holding on (things.gd lets it go)
		"cornice": {"make": func(s, l): return R.cornice(s), "plain": func(s, l): return R.cornice(s, true), "swap": 30.0, "kinds": 4, "rock": true, "white": 3.0, "likes": {"snow": [0.12, 0.45], "brink": [0.22, 0.55], "road": [0.6, 0.3], "wet": [0.5, 0.2]}, "per": 0.10, "apart": 1.6, "size": [0.8, 1.7], "out": true, "lean": 0.75, "sink": 0.02, "far": 130.0, "loose": true, "off": 1.3},
		"snow bank": {"foot": 0.12, "lies": 1.25, "make": func(s, l): return R.heap(s), "plain": func(s, l): return R.heap(s, true), "swap": 22.0, "kinds": 4, "rock": true, "white": 3.0, "likes": {"snow": [0.2, 0.5], "side": [0.45, 0.8], "steep": [0.8, 0.4]}, "per": 0.16, "apart": 1.4, "size": [0.6, 1.3], "lean": 1.0, "far": 80.0, "loose": true, "off": 1.3},
		"drift": {"foot": 0.15, "lies": 1.25, "make": func(s, l): return R.heap(s + 5), "plain": func(s, l): return R.heap(s + 5, true), "swap": 26.0, "kinds": 3, "rock": true, "white": 3.0, "likes": {"snow": [0.35, 0.7], "foot": [0.05, 0.4], "road": [0.12, 0.0], "steep": [0.8, 0.45]}, "per": 0.05, "apart": 2.0, "size": [0.8, 2.2], "lean": 1.0, "sink": 0.03, "far": 90.0, "loose": true, "off": 1.3},
		"icicles": {"make": func(s, l): return load("res://scripts/land/ice.gd").icicles(s), "kinds": 4, "material": load("res://scripts/land/ice.gd").paint(), "bits": "ice", "likes": {"snow": [0.10, 0.4], "brink": [0.30, 0.6], "road": [0.3, 0.0]}, "per": 0.09, "apart": 1.3, "size": [0.6, 1.6], "out": true, "far": 70.0, "loose": true, "off": 1.0, "hang": 0.75, "sink": 0.22},
		# where the snow gives out (only on a land with the lower world's own weather): what stands between the white woods and the green ones, so it's never a line
		"thaw pine": {"make": func(s, l): return P.pine(s + 3), "plain": func(s, l): return P.pine(s + 3, true), "speck": func(s, l): return P.pine(s + 3, true, true), "kinds": 5, "swap": 55.0, "solid": 0.26, "likes": {"thaw": [0.12, 0.55], "steep": [1.25, 0.8], "road": [0.06, 0.0], "kept": [0.15, 0.0], "wet": [0.5, 0.2], "clump": [0.30, 0.56]}, "per": 0.026, "apart": 3.0, "size": [0.32, 0.95], "sink": 0.02, "far": 420.0, "stiff": 0.8, "trees": true},
		"late leaf": {"make": func(s, l): return P.spreading(s, P.MAPLE), "plain": func(s, l): return P.spreading(s, P.MAPLE, true), "kinds": 3, "swap": 40.0, "solid": 0.24, "likes": {"thaw": [0.35, 0.8], "steep": [0.9, 0.5], "road": [0.06, 0.0], "kept": [0.15, 0.0], "clump": [0.50, 0.66]}, "per": 0.011, "apart": 5.0, "size": [0.6, 1.1], "far": 260.0, "stiff": 0.6, "dry": 0.78, "trees": true},
		"thaw bush": {"make": func(s, l): return P.bush(s, [P.TWIGS, P.BUSH, P.MAPLE][s % 3]), "kinds": 6, "likes": {"thaw": [0.15, 0.6], "steep": [1.1, 0.6], "road": [0.12, 0.0], "kept": [0.3, 0.0], "clump": [0.34, 0.54]}, "per": 0.055, "apart": 1.4, "size": [0.6, 1.5], "sink": 0.04, "far": 85.0, "stiff": 0.35, "dry": 0.6, "bush": true},
		"last snow": {"foot": 0.15, "lies": 1.1, "make": func(s, l): return R.heap(s + 11), "plain": func(s, l): return R.heap(s + 11, true), "swap": 22.0, "kinds": 3, "rock": true, "white": 3.0, "likes": {"thaw": [0.35, 0.75], "snow": [0.55, 0.30], "foot": [0.02, 0.25], "steep": [0.7, 0.4], "road": [0.10, 0.0]}, "per": 0.055, "apart": 2.0, "size": [0.45, 1.3], "lean": 1.0, "sink": 0.10, "far": 80.0, "loose": true, "off": 1.0},
		"old grass": {"make": func(s, l): return P.tuft(s + 21, 10, 3, 0.36, 0.030, Color(0.17, 0.15, 0.10), Color(0.50, 0.45, 0.28)), "plain": func(s, l): return P.tuft(s + 21, 5, 2, 0.36, 0.055, Color(0.17, 0.15, 0.10), Color(0.50, 0.45, 0.28)), "kinds": 1, "near": true, "swap": 15.0, "likes": {"thaw": [0.05, 0.45], "snow": [0.75, 0.35], "road": [0.66, 0.34], "wet": [0.75, 0.45], "steep": [1.3, 0.8], "clump": [0.12, 0.42]}, "per": 5.0, "size": [0.6, 1.4], "far": 44.0, "stiff": 0.0, "dry": 0.45},
		# small stuff, near by
		"grass": {"make": func(s, l): return P.tuft(s, 9, 3, 0.42, 0.032, _blade(l, 0), _blade(l, 1)), "plain": func(s, l): return P.tuft(s, 5, 2, 0.42, 0.055, _blade(l, 0), _blade(l, 1)), "kinds": 1, "near": true, "swap": 15.0, "likes": {"green": [0.12, 0.5], "road": [0.42, 0.12], "wet": [0.75, 0.45], "steep": [1.0, 0.6]}, "per": 6.0, "size": [0.6, 1.35], "far": 44.0, "stiff": 0.0},
		"winter grass": {"make": func(s, l): return P.tuft(s + 9, 14, 3, 0.44, 0.017, Color(0.24, 0.21, 0.16), Color(0.57, 0.51, 0.39)), "plain": func(s, l): return P.tuft(s + 9, 9, 1, 0.42, 0.030, Color(0.24, 0.21, 0.16), Color(0.55, 0.50, 0.39)), "kinds": 1, "near": true, "swap": 15.0, "likes": {"snow": [0.02, 0.18], "road": [0.4, 0.1], "wet": [0.6, 0.3], "steep": [0.9, 0.5], "clump": [0.44, 0.60]}, "per": 1.5, "size": [0.7, 1.5], "far": 40.0, "stiff": 0.1},
		"flowers": {"make": func(s, l): return P.stand(s, P.MEADOW, 0.62), "kinds": 3, "near": true, "likes": {"green": [0.4, 0.75], "road": [0.2, 0.0], "steep": [0.7, 0.3], "clump": [0.55, 0.72]}, "per": 0.35, "size": [0.7, 1.2], "far": 34.0, "stiff": 0.0},
		"plumes": {"make": func(s, l): return P.stand(s, P.PLUMES, 1.15), "kinds": 3, "near": true, "likes": {"green": [0.1, 0.5], "road": [0.15, 0.0], "steep": [0.9, 0.5], "clump": [0.34, 0.24]}, "per": 0.30, "size": [0.7, 1.3], "far": 42.0, "stiff": 0.0},
		"fern": {"make": func(s, l): return P.fern(s), "kinds": 3, "near": true, "likes": {"green": [0.25, 0.6], "shade": [0.02, 0.3], "road": [0.12, 0.0], "steep": [1.0, 0.6], "wet": [0.8, 0.5]}, "per": 0.22, "size": [0.6, 1.3], "far": 38.0, "stiff": 0.1},
		"reeds": {"make": func(s, l): return P.reeds(s), "kinds": 3, "near": true, "likes": {"shore": [0.45, 0.85], "steep": [0.6, 0.3], "snow": [0.6, 0.2], "clump": [0.42, 0.56]}, "per": 0.9, "sink": 0.14, "size": [0.7, 1.2], "far": 42.0, "stiff": 0.1},
		"stones": {"foot": 0.55, "make": func(s, l): return R.stones(s), "plain": func(s, l): return R.stones(s, true), "kinds": 4, "swap": 14.0, "near": true, "rock": true, "likes": {"scree": [0.05, 0.45], "steep": [0.85, 0.5], "road": [0.5, 0.1]}, "per": 0.55, "size": [0.5, 1.5], "lean": 1.0, "far": 44.0},
		"pebbles": {"foot": 0.55, "make": func(s, l): return R.stones(s + 7), "plain": func(s, l): return R.stones(s + 7, true), "kinds": 3, "swap": 12.0, "near": true, "rock": true, "likes": {"steep": [0.9, 0.5], "kept": [0.9, 0.3], "clump": [0.5, 0.75]}, "per": 0.10, "size": [0.35, 0.9], "lean": 1.0, "far": 36.0},
		"cobbles": {"foot": 0.60, "make": func(s, l): return R.cobbles(s), "plain": func(s, l): return R.cobbles(s, true), "kinds": 4, "swap": 14.0, "near": true, "rock": true, "likes": {"shore": [0.30, 0.65], "steep": [0.62, 0.35], "road": [0.5, 0.1]}, "per": 1.5, "size": [0.5, 1.3], "lean": 1.0, "sink": 0.02, "far": 44.0, "wet": 0.8},
		"litter": {"make": func(s, l): return P.flat(P.LITTER, 1.3), "kinds": 1, "near": true, "likes": {"green": [0.2, 0.5], "clump": [0.42, 0.58], "steep": [0.7, 0.3], "wet": [0.6, 0.2]}, "per": 0.22, "size": [0.7, 1.3], "lean": 1.0, "far": 26.0, "stiff": 1.0},
	}
	_seed_factories.clear()
	for name in kinds:
		if name=="grass":continue
		var callbacks:Dictionary={}
		for mode in ["make","plain","speck"]:
			if kinds[name].has(mode):callbacks[mode]=kinds[name][mode]
		_seed_factories[name]=callbacks


static func add(name: String, kind: Dictionary) -> void: _start(); kinds[name] = kind
static func names() -> Array: _start(); return kinds.keys()


## The kinds this land gets, with its own changes to them, and with everything they like turned into numbers to look up quickly.
static func chosen(land) -> Array:
	_start(); var out := []; var own: Dictionary = land.order.get("scatter", {}); var maps := look(land)
	for name in kinds:
		if own.has(name) and own[name] is bool and not own[name]: continue
		if kinds[name].likes.has("thaw") and not land.order.get("climate", false): continue
		var k: Dictionary = kinds[name].duplicate(); k["name"] = name
		if own.get(name) is Dictionary: k.merge(own[name], true)
		var wants := []; var likes: Dictionary = k.get("likes", {}).duplicate(); likes.merge(k.get("also", {}), true)
		for l in likes:
			if not maps.has(l): maps[l] = woods(land) if l == "wood" else land.g.layer(l)
			wants.append([maps[l], likes[l][0], likes[l][1]])
		k["wants"] = wants; k["n"] = hash(name) % 9973; out.append(k)
	return out


## The extra maps: how steep, the foot of a cliff, the brink of a drop, by the water, beside the road, how high, patches, hollows.
## The same clamped eight-neighbour stencil is reused for every grid row/column.
## Cache integer axis offsets (not heights or material values) per invocation, so
## the exact edge clamping, direction order and floating-point map math remain.
static func _axis_neighbours(n: int, reach: int, stride: int, across_x: bool) -> PackedInt32Array:
	var offsets := PackedInt32Array()
	offsets.resize(n * DIRS.size())
	for i in n:
		for j in DIRS.size():
			var direction: Vector2i = DIRS[j]
			offsets[i * DIRS.size() + j] = clampi(i + (direction.x if across_x else direction.y) * reach, 0, n - 1) * stride
	return offsets


static func look(land) -> Dictionary:
	if land.has_meta("maps"): return land.get_meta("maps")
	var g = land.g; var w: int = g.w; var d: int = g.d; var h: PackedFloat32Array = g.h; var step: float = g.step; var out := {}; var lo := INF; var hi := -INF; var wet: PackedFloat32Array = g.layer("wet"); var road: PackedFloat32Array = g.layer("road")
	for n in ["steep", "foot", "brink", "shore", "side", "high", "clump", "shade", "thaw"]: var a := PackedFloat32Array(); a.resize(w * d); out[n] = a
	for v in h: lo = minf(lo, v); hi = maxf(hi, v)
	var steep: PackedFloat32Array = out.steep; var foot: PackedFloat32Array = out.foot; var brink: PackedFloat32Array = out.brink; var shore: PackedFloat32Array = out.shore; var side: PackedFloat32Array = out.side; var high: PackedFloat32Array = out.high; var clump: PackedFloat32Array = out.clump; var shade: PackedFloat32Array = out.shade; var reach := maxi(2, roundi(5.0 / step)); var tall := maxf(hi - lo, 1.0); var thaw: PackedFloat32Array = out.thaw; var weather: bool = land.order.get("climate", false)
	var origin: Vector2 = g.from; var noise = land.noise; var stride := DIRS.size(); var rise_step := reach * step
	var x_far := _axis_neighbours(w, reach, 1, true); var z_far := _axis_neighbours(d, reach, w, false)
	var x_near := _axis_neighbours(w, reach - 1, 1, true); var z_near := _axis_neighbours(d, reach - 1, w, false)
	for j in d:
		var z_row := j * stride; var z: float = origin.y + j * step
		for i in w:
			var x_col := i * stride
			var k := j * w + i; var x: float = origin.x + i * step; var y := h[k]; steep[k] = Vector2(h[j * w + mini(i + 1, w - 1)] - h[j * w + maxi(i - 1, 0)], h[mini(j + 1, d - 1) * w + i] - h[maxi(j - 1, 0) * w + i]).length() / (step * 2.0)
			var up := 0.0; var down := 0.0; var sum := 0.0; var most_wet := 0.0; var most_road := 0.0
			for q in stride:
				var e := z_far[z_row + q] + x_far[x_col + q]; var rise := (h[e] - y) / rise_step; up = maxf(up, rise); down = maxf(down, -rise); sum += rise; var e2 := z_near[z_row + q] + x_near[x_col + q]; most_wet = maxf(most_wet, maxf(wet[e] * 0.7, wet[e2])); most_road = maxf(most_road, maxf(road[e] * 0.8, road[e2]))
			foot[k] = clampf(up * 0.9 - 0.2, 0.0, 1.0); brink[k] = clampf(down * 1.1 - 0.45, 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.1, steep[k])); shore[k] = clampf(most_wet * 1.25 - 0.15, 0.0, 1.0) * (1.0 - smoothstep(0.75, 0.95, wet[k])); side[k] = most_road * (1.0 - smoothstep(0.03, 0.2, road[k])); high[k] = (y - lo) / tall; shade[k] = clampf(sum * 0.35, 0.0, 1.0)
			clump[k] = 0.5 + 0.62 * noise.get_noise_2d(x * 1.1 + 311.0, z * 1.1 - 97.0)
			if weather: var cold := CLIMATE.cold(x, z, y); thaw[k] = 4.0 * cold * (1.0 - cold)
	out["sheer"] = steep                     # (the same again, for things that like it steep, but not a wall: they'd only be stuck on it)
	land.set_meta("maps", out); return out


## Where a wood stands on a big slope: groves of thirty to eighty metres along the ribs, open snow between them and down the gullies, where
## it slides every winter. An order asks for it with "scatter": {"pine": {"also": {"wood": [0.45, 0.62]}, "share": 2.0}}.
static func woods(land) -> PackedFloat32Array:
	var g = land.g; var w: int = g.w; var d: int = g.d; var h: PackedFloat32Array = g.h; var step: float = g.step; var out := PackedFloat32Array(); out.resize(w * d); var reach := maxi(2, roundi(18.0 / step))
	var origin: Vector2 = g.from; var noise = land.noise; var stride := DIRS.size()
	var x_far := _axis_neighbours(w, reach, 1, true); var z_far := _axis_neighbours(d, reach, w, false)
	for j in d:
		var z_row := j * stride; var z: float = origin.y + j * step
		for i in w:
			var x_col := i * stride
			var k := j * w + i; var x: float = origin.x + i * step; var sum := 0.0
			for q in stride: sum += h[z_far[z_row + q] + x_far[x_col + q]] - h[k]
			out[k] = 0.5 + 0.55 * noise.get_noise_2d(x * 0.33 - 71.0, z * 0.33 + 19.0) + 0.22 * noise.get_noise_2d(x * 1.9 + 7.0, z * 1.9 - 43.0) - clampf(sum / (8.0 * reach * step) * 1.1, -0.18, 0.35)
	return out


const ALL_ROUND := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


## Where the [k]s go in [box]: a buffer for a MultiMesh (20 numbers each: how it stands, a colour, then dice, snow, dry or wet, stiff or mossy).
## The same box always gets the same ones. Safe on any thread. [plants]: also says where, for the things you can bump into.
static func strew(land, k: Dictionary, box: Rect2, where := [], thin := 1.0) -> PackedFloat32Array:
	var out := PackedFloat32Array(); var g = land.g; var area := box.get_area(); var per: float = k.per * k.get("share", 1.0) * thin; var want := area * per
	if want < 0.02: return out
	var gone: PackedByteArray = land.get_meta("open") if land.has_meta("open") else PackedByteArray()
	var floors: Array = land.floors.filter(func(f): return box.grow(f[1]).has_point(f[0]))          # (houses: nothing grows up through the boards)
	var r := RandomNumberGenerator.new(); r.seed = hash(Vector3i(roundi(box.position.x * 4.0), roundi(box.position.y * 4.0), k.n + land.seed_ * 7)); var side := maxi(1, ceili(sqrt(want))); var gap := box.size / side; var chance := want / (side * side); var w: int = g.w; var step: float = g.step; var from: Vector2 = g.from; var lo: float = k.size[0]; var hi: float = k.size[1]; var small: float = k.get("small", 1.0); var lean: float = k.get("lean", 0.0); var sink: float = k.get("sink", 0.0); var rock: bool = k.get("rock", false); var faces: bool = k.get("out", false); var hang: float = k.get("hang", 0.0); var tree: bool = k.get("trees", false); var lies: float = k.get("lies", 0.0); var wide: float = k.get("wide", 0.0); var snows: PackedFloat32Array = g.layer("snow"); var wets: PackedFloat32Array = g.layer("wet"); var greens: PackedFloat32Array = g.layer("green"); var cold: float = land.place.get("snow", 0.0); var weather: bool = land.order.get("climate", false); var freeze := 0.0; var room := Rect2(from, Vector2(g.w - 1, g.d - 1) * step).grow(-0.5); var wants: Array = k.wants; var off: float = k.get("off", 0.0); var foot: float = k.get("foot", 0.0); var roads: PackedFloat32Array = g.layer("road"); var aim := maxf(maxf(gap.x, gap.y) * 0.5 - float(k.get("apart", 0.0)) * 0.5, minf(gap.x, gap.y) * 0.22)
	for j in side:
		for i in side:
			var luck := r.randf(); var u := r.randf_range(-1.0, 1.0); var v := r.randf_range(-1.0, 1.0); var dice := r.randf(); var turn := r.randf() * TAU; var big := r.randf()
			if luck > chance: continue
			var x := box.position.x + (i + 0.5) * gap.x + u * minf(aim, gap.x * 0.5); var z := box.position.y + (j + 0.5) * gap.y + v * minf(aim, gap.y * 0.5)
			if not room.has_point(Vector2(x, z)): continue
			if not gone.is_empty() and gone[int((z - from.y) / step) * w + int((x - from.x) / step)] == 3: continue      # (there's no ground of ours there)
			if floors.any(func(f): return Vector2(x, z).distance_squared_to(f[0]) < f[1] * f[1]): continue
			var at := roundi((z - from.y) / step) * w + roundi((x - from.x) / step); var good := luck / chance; var like := 1.0
			for q in wants:
				like *= smoothstep(q[1], q[2], q[0][at]) if q[2] > q[1] else 1.0 - smoothstep(q[2], q[1], q[0][at])
				if like <= good: break
			if like <= good: continue
			if hang > 0.0:                                                             # (only off an edge: out to where the ground drops away, or not at all)
				var down: Vector3 = g.normal(x, z); var out_ := Vector2(down.x, down.z).normalized() * 0.3; var found := false
				for q in 10:
					var here: float = g.height(x, z)
					if here - g.height(x + out_.x * 1.6, z + out_.y * 1.6) > hang and g.height(x - out_.x * 2.0, z - out_.y * 2.0) - here < 0.45: found = true; break
					x += out_.x; z += out_.y
				if not found or not room.has_point(Vector2(x, z)): continue
			var s := lerpf(lo, hi, pow(big, small)) * lerpf(0.75, 1.0, like); var clear := off + wide * s      # (none of it on the road)
			if clear > 0.0:
				var on_road := false
				for way: Vector2 in ALL_ROUND:
					if maxf(g.read(roads, x + way.x * clear, z + way.y * clear), g.read(roads, x + way.x * clear * 0.5, z + way.y * clear * 0.5)) > 0.35: on_road = true; break
				if on_road: continue
			var y: float = g.height(x, z); var up := Vector3.UP; var n := Vector3.UP
			if lean > 0.0 or faces: n = g.normal(x, z); up = Vector3.UP.lerp(n, lean).normalized()
			if faces: turn = atan2(n.x, n.z) + k.get("yaw", 0.0) + (dice - 0.5) * 0.7
			if lies > 0.0:                                                             # (snow that lies needs something to lie on all the way out: not half over an edge)
				var bare := false
				for way: Vector2 in ALL_ROUND:
					var d := way * lies * s; var q := Vector2(x, z) + d
					if not room.has_point(q) or (not gone.is_empty() and gone[int((q.y - from.y) / step) * w + int((q.x - from.x) / step)] == 3) or g.height(q.x, q.y) - (y - (up.x * d.x + up.z * d.y) / maxf(up.y, 0.2)) < -0.45 * s: bare = true; break
				if bare: continue
			if foot > 0.0:                                                             # (no daylight under it: down till every side of its foot's in the ground)
				var f := foot * s; var air := 0.0
				for d: Vector2 in [Vector2(f, 0), Vector2(-f, 0), Vector2(0, f), Vector2(0, -f)]: air = minf(air, g.height(x + d.x, z + d.y) - (y - (up.x * d.x + up.z * d.y) / maxf(up.y, 0.2)))
				y += air * 0.55
			if weather: freeze = CLIMATE.cold(x, z, y); cold = 0.72 * freeze
			var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn) if lean > 0.0 else Basis(Vector3.UP, turn); b = b.scaled(Vector3.ONE * s); y -= sink * s; var snow := clampf(maxf(snows[at] * 1.1, cold * 0.55 * smoothstep(0.05, 0.4, snows[at] + cold * 0.35)), 0.0, 1.0) * (1.0 - smoothstep(0.85, 0.97, wets[at]))
			if weather and tree: snow = clampf(smoothstep(0.42, 0.98, freeze + 0.10 * (dice - 0.5)) * 0.95 + 0.12 * (snows[at] - 0.5) * freeze, 0.0, 1.0)      # (it slides off a tree before it's gone from the ground)
			out.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, z, 1.0, 1.0, 1.0, 1.0, dice, k.get("white", snow * k.holds * lerpf(0.72, 1.18, dice) if k.has("holds") else snow), clampf(wets[at] * k.get("wet", 0.3), 0.0, 1.0) if rock else k.get("dry", clampf((0.10 + 0.75 * freeze if weather else 0.55 - greens[at] * 0.6) + 0.3 * (dice - 0.5), 0.0, 1.0)), clampf(greens[at] * 0.8 + 0.25 * (1.0 - 0.75 * freeze if weather else float(land.place.get("green", 0.0))), 0.0, 1.0) * (1.0 - snow) if rock else k.get("stiff", 0.4)]))
			where.append([Transform3D(b, Vector3(x, y, z)), snow])
	return out


## The ones somebody wants in one particular spot: the order's "put", {"boulder": [{"at": Vector2(3, 8), "size": 1.4, "turn": 0.5, "up": 0.0, "lean": Vector2.ZERO}]}.
static func placed(land, k: Dictionary, list: Array, box: Rect2, where: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array(); var g = land.g
	for i in list.size():
		var q: Dictionary = list[i]; var p: Vector2 = q.at; if not box.has_point(p): continue
		var s: float = q.get("size", 1.0); var tip: Vector2 = q.get("lean", Vector2.ZERO); var b := (Basis(Vector3.RIGHT, tip.y) * Basis(Vector3.BACK, -tip.x) * Basis(Vector3.UP, q.get("turn", i * 2.4))).scaled(Vector3.ONE * s); var y: float = g.height(p.x, p.y) + q.get("up", 0.0) - float(k.get("sink", 0.0)) * s
		var dice := fposmod(i * 0.618 + 0.3, 1.0); var snow: float = clampf(g.read(g.layer("snow"), p.x, p.y) * 1.1, 0.0, 1.0) * q.get("snow", 1.0); var wet: float = g.read(g.layer("wet"), p.x, p.y); var green: float = g.read(g.layer("green"), p.x, p.y); var rock: bool = k.get("rock", false)
		if k.get("trees", false) and land.order.get("climate", false): snow = clampf(smoothstep(0.42, 0.98, CLIMATE.cold(p.x, p.y, y) + 0.10 * (dice - 0.5)) * 0.95 * q.get("snow", 1.0), 0.0, 1.0)
		out.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, p.y, 1.0, 1.0, 1.0, 1.0, dice, snow, clampf(wet * k.get("wet", 0.3), 0.0, 1.0) if rock else k.get("dry", 0.4), clampf(green * 0.8 + 0.25 * land.place.get("green", 0.0) + q.get("moss", 0.0), 0.0, 1.0) * (1.0 - snow) if rock else k.get("stiff", 0.4)]))
		where.append([Transform3D(b, Vector3(p.x, y, p.y)), snow])
	return out


static func meshes(land, k: Dictionary, plain := false, how := "") -> Array:
	var kept: Dictionary = land.get_meta("meshes") if land.has_meta("meshes") else {}; var key := "%s %s" % [k.name, how if how != "" else str(plain)]
	if not kept.has(key):
		var out:=_seed_geometry(land,k,how if how!="" else "plain" if plain else "make")
		kept[key] = out; land.set_meta("meshes", kept)
	return kept[key]


static func many(mesh: Mesh, buffer: PackedFloat32Array) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = buffer.size() / 20;      # (without a colour the Compatibility renderer makes one up)
	m.buffer = buffer; return m


static func material(land, k: Dictionary) -> Material:
	if k.get("white", 0.0) > 2.0: return load("res://scripts/land/rocks.gd").white()      # (nothing but snow)
	# Native crags/boulders are closed rock shade geometry but can have collision;
	# their conservative material gets POM only. Never cut these silhouettes.
	var relief:=1 if str(k.get("name","")) in ["crag","spire","boulder","bank stone","slab","stones","pebbles","cobbles"] else 0
	return load("res://scripts/land/rocks.gd").paint(land.place, land.order.get("stone", Color.WHITE), land.order.get("climate", false),relief) if k.get("rock", false) else k.get("material", load("res://scripts/land/plants.gd").paint())


## Where all the big things go: {kind: [[which make of it, buffer, [[Transform3D, snow], ...]], ...]}. It's most of the work.
# This group is a blocking construction step. In Godot's default worker
# pool, low-priority work is limited to 30% of workers (often only two on
# an eight-thread handheld). These tasks compute only independent scatter
# buffers, then the owner thread publishes GPU/physics resources in order.
# Scale with logical CPUs on every platform, reserving at least two (or
# one eighth of larger machines) for the game/rendering/OS. Never schedule
# more workers than there are independent cells. The engine pool can also
# restrict actual concurrency on a particular device.
static func critical_worker_budget(cells:int, logical:int)->int:
	return preload("res://scripts/performance/hardware_worker_budget.gd").build_workers(cells,logical)

static func critical_worker_count(cells:int)->int:
	return critical_worker_budget(cells,OS.get_processor_count())

static func sow(land, critical:=true) -> Dictionary:
	var out := {}; var box: Rect2 = land.g.box(); var mine: Dictionary = land.order.get("put", {}); var all := chosen(land).filter(func(k): return not k.get("near", false)); var cells := []
	for cz in ceili(box.size.y / CELL): for cx in ceili(box.size.x / CELL): cells.append(Vector2i(cx, cz))
	for k in all: out[k.name] = []
	# strew() / placed() read these channels. Create missing maps once on
	# the calling owner before workers begin, never from concurrent cells.
	if cells.is_empty():return out
	for channel in ["road","green","snow","wet"]:land.g.layer(channel)
	var made := []; made.resize(cells.size()); var work := func(n: int) -> void:
		var c: Vector2i = cells[n]; var cell := Rect2(box.position + Vector2(c) * CELL, Vector2.ONE * CELL); var here := []
		for k in all:
			var where := []; var buffer := strew(land, k, cell, where); var kinds_: int = k.get("kinds", 3)
			if mine.has(k.name): buffer.append_array(placed(land, k, mine[k.name], cell, where))
			if where.is_empty(): continue
			var sorts := clampi(ceili(where.size() / 2.0), 1, mini(kinds_, 3)); var first := (c.x * 3 + c.y * 5 + int(k.n)) % kinds_
			# Author exclusions happen after the original seed/index/variant
			# assignment. A single misplaced plant must not reshuffle a thicket.
			var excluded: Array = k.get("exclude_roots", [])
			for q in sorts:
				var some := PackedFloat32Array(); var them := []
				if excluded.is_empty():
					for i in range(q, where.size(), sorts): some.append_array(buffer.slice(i * 20, i * 20 + 20)); them.append(where[i])
				else:
					for i in range(q, where.size(), sorts):
						var at: Vector3 = where[i][0].origin
						if excluded.any(func(p): return Vector2(at.x, at.z).distance_squared_to(p) < 0.0004): continue
						some.append_array(buffer.slice(i * 20, i * 20 + 20)); them.append(where[i])
				if not them.is_empty(): here.append([k.name, (first + q) % kinds_, some, them])
		made[n] = here
	var workers:=critical_worker_count(cells.size()) if critical else -1
	var job := WorkerThreadPool.add_group_task(work, cells.size(),workers,critical,"Land scatter buffers")
	WorkerThreadPool.wait_for_group_task_completion(job)
	for here in made: for q in here: out[q[0]].append([q[1], q[2], q[3]])
	return out


## The big things, all over the land, and a keeper for the small ones. [sown]: where they go, if that's been worked out already.
static func dress(land, root: Node3D, sown := {}, original_full_high:=false) -> void:
	var all := chosen(land); var things := make_things(land,root)
	if sown.is_empty(): sown = sow(land)
	var summit_treads:Dictionary={}
	if original_full_high:
		summit_treads=SUMMIT_TREADS.plan(all,sown,func(k:Dictionary,variant:int,plain:bool):return meshes(land,k,plain)[variant])
		root.set_meta("weaver_summit_treads_exact",summit_treads.size()==3)
		var highlake_tread:=HIGHLAKE_TREAD.plan(all,sown,func(k:Dictionary,variant:int,plain:bool):return meshes(land,k,plain)[variant])
		root.set_meta("dragon_highlake_tread_exact",highlake_tread.size()==4)
		for original_pose in highlake_tread:summit_treads[original_pose]=highlake_tread[original_pose]
	for k in all:
		if k.get("near", false) or not sown.has(k.name): continue
		var paint := material(land,k)
		for q in sown[k.name]: put_batch(land,root,things,k,q,paint,AABB(),summit_treads)
	make_lawn(land,root,all)


static func make_things(land,root:Node3D)->Node3D:
	var things = load("res://scripts/land/things.gd").new()
	things.name = "Things"; things.land=land;root.add_child(things)
	return things


static func make_lawn(land,root:Node3D,all:Array,stream:Node3D=null)->Node3D:
	var lawn = load("res://scripts/land/lawn.gd").new()
	lawn.name="Lawn";lawn.land=land;lawn.kinds=all.filter(func(k):return k.get("near",false))
	lawn.cell_stream=stream
	root.add_child(lawn)
	return lawn


# Exact ordinary scatter publication body, shared by full and candidate
# builds. q = [original variant index, exact 20-float buffer, original transforms/snow].
# Never call sow here or change the per-instance index within its batch.
## Heaps of snow, told how the ground goes under them (in the middle, and out to both ends and both sides, in their own measure), so the shader can lay
## them down on it: land_snow.gdshader. In a batch's numbers that goes where the colour and the last two of the others are.
static func settled(g, some: PackedFloat32Array) -> PackedFloat32Array:
	var out := some.duplicate()
	for o in range(0, out.size(), 20):
		var x := out[o + 3]; var y := out[o + 7]; var z := out[o + 11]; var ux := out[o + 1]; var uy := out[o + 5]; var uz := out[o + 9]; var k := uy / maxf(ux * ux + uy * uy + uz * uz, 0.0001)
		out[o + 12] = 10.0 + clampf((g.height(x, z) - y) * k, -3.0, 3.0)
		out[o + 14] = clampf((g.height(x + out[o] * 1.4, z + out[o + 8] * 1.4) - y - out[o + 4] * 1.4) * k, -3.0, 3.0)
		out[o + 15] = clampf((g.height(x - out[o] * 1.4, z - out[o + 8] * 1.4) - y + out[o + 4] * 1.4) * k, -3.0, 3.0)
		out[o + 18] = clampf((g.height(x + out[o + 2] * 0.9, z + out[o + 10] * 0.9) - y - out[o + 6] * 0.9) * k, -3.0, 3.0)
		out[o + 19] = clampf((g.height(x - out[o + 2] * 0.9, z - out[o + 10] * 0.9) - y + out[o + 6] * 0.9) * k, -3.0, 3.0)
	return out


static func put_batch(land,root:Node3D,things:Node3D,k:Dictionary,q:Array,paint:Material,shared_bounds:=AABB(),summit_treads:Dictionary={})->void:
	var heap: bool = FINE.lite and k.has("white") and k.has("plain")
	var far: float = k.get("far",120.0)*(0.65 if heap else 1.0);var swap:float=FINE.swap(k.get("swap",0.0)) if k.has("plain") and not heap else 0.0
	var kind:int=q[0];var some:PackedFloat32Array=q[1];var where:Array=q[2]
	var edits:Dictionary={}
	if k.get("loose",false) and not summit_treads.is_empty():
		var split:=SUMMIT_TREADS.batch(k.name,some,where,summit_treads)
		if not split.is_empty():some=split.buffer;edits=split.edits
	if k.has("lies"): some = settled(land.g, some)
	var mm := many(meshes(land,k,heap)[kind],some);var a:=_show(mm,paint,root,k.name)
	a.visibility_range_end=swap+CELL*.7 if swap>0.0 else far+CELL*.7
	if heap:a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var other:MultiMesh=null
	var lods:Array=[a]
	if swap>0.0:
		other=many(meshes(land,k,true)[kind],some);var b:=_show(other,paint,root,k.name);lods.append(b)
		b.visibility_range_begin=swap+CELL*.7;b.visibility_range_end=far+CELL*.7
		if far<300.0:b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k.has("speck") and SPECK<far:
			b.visibility_range_end=FINE.swap(SPECK,70.0)+CELL*.7
			var c:=_show(many(meshes(land,k,true,"speck")[kind],some),paint,root,k.name+" speck");lods.append(c)
			c.visibility_range_begin=b.visibility_range_end;c.visibility_range_end=far+CELL*.7;c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade:=FINE.shade(a,null if k.has("loose") else other) if other else null
	if shade:root.add_child(shade);lods.append(shade)
	if lods.size()>1 or not edits.is_empty():
		if not shared_bounds.has_volume():
			var source_meshes:Array=lods.map(func(node):return node.multimesh.mesh)
			shared_bounds=FINE.multimesh_lod_bounds(source_meshes,q[1])
		FINE.align_lod_bounds(lods,shared_bounds)
	for i in where.size():
		var physical:Mesh=meshes(land,k,k.get("rock",false) and k.has("plain"))[kind]
		if not edits.has(i):things.add(k,mm,other,i,where[i][0],where[i][1],physical);continue
		var edit:Dictionary=edits[i]
		var near:=SUMMIT_TREADS.copy_visual(root,a,edit.plain if heap else edit.high,edit.original,edit.id)
		var low:MultiMesh=null
		if other:low=SUMMIT_TREADS.copy_visual(root,lods[1],edit.plain,edit.original,edit.id)
		# Same list position, original exact source transform/snow and
		# original loose-snow physical source semantics. Only the draw
		# references/index for this specific original record change.
		things.add(k,near,low,0,where[i][0],where[i][1],physical)
	if k.get("trees",false) and k.get("solid",0.0) is float:_feet(land,root,k,where)


## What gathers round the foot of a tree, so that none of them just sticks out of the ground: needles and leaves, a few blades of grass, and where there's
## snow the ring it's drifted into. It lies the way the ground does there.
static func _feet(land,root:Node3D,k:Dictionary,where:Array)->void:
	var some:=[PackedFloat32Array(),PackedFloat32Array()];var weather:bool=land.order.get("climate",false);var g=land.g
	for q in where:
		var p:Vector3=q[0].origin;var lies:=_lies(g,p,q[0].basis.x.length()*clampf(float(k.solid)/0.34,0.75,1.5));var n:=Vector3(lies.x,lies.y,lies.z);var s:=lies.w
		if n.y<0.70:continue
		var dice:=fposmod(p.x*3.17+p.z*5.31,1.0);var white:float=g.read(g.layer("snow"),p.x,p.z)
		var freeze:float=CLIMATE.cold(p.x,p.z,p.y) if weather else clampf(white*1.3,0.0,1.0);var b:=(Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,dice*TAU)).scaled(Vector3.ONE*s);var y:float=g.height(p.x,p.z)
		some[0 if dice<0.5 else 1].append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,y,b.x.z,b.y.z,b.z.z,p.z,1.0,1.0,1.0,1.0,dice,clampf(white*1.15,0.0,1.0),clampf(0.15+0.75*freeze,0.0,1.0),0.9]))
	for i in 2:
		if some[i].is_empty():continue
		var a:=_show(many(meshes(land,{"name":"tree foot","kinds":2,"make":func(s,_l):return load("res://scripts/land/plants.gd").foot(s)},false)[i],some[i]),load("res://scripts/land/plants.gd").paint(),root,"Tree feet")
		a.visibility_range_end=FINE.swap(46.0,12.0)+CELL*.7;a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How the ground lies round [p] (its normal), and how wide that ring may be there ([s], or less) to lie flat on it all round and off the road.
static func _lies(g,p:Vector3,s:float)->Vector4:
	var road:PackedFloat32Array=g.layer("road");var out:=Vector4(0,1,0,s)
	for less in [1.0,0.74,0.54,0.38]:
		var r:float=1.35*s*less;var all:PackedFloat32Array=[];var worst:=0.0;var mid:float=g.height(p.x,p.z);var trodden:=0.0
		for i in 8:var o:=Vector2.from_angle(TAU*i/8.0)*r;all.append(g.height(p.x+o.x,p.z+o.y)-mid);trodden=maxf(trodden,g.read(road,p.x+o.x,p.z+o.y))
		var lean:=Vector2.ZERO
		for i in 8:lean+=Vector2.from_angle(TAU*i/8.0)*all[i]/(4.0*r)
		for i in 8:worst=maxf(worst,absf(all[i]-lean.dot(Vector2.from_angle(TAU*i/8.0))*r))
		var n:=Vector3(-lean.x,1.0,-lean.y).normalized();out=Vector4(n.x,n.y,n.z,s*less)
		if worst<0.05+0.07*s*less and trodden<0.35:break
	return out


# Visual-only original distant LOD for a genuinely uninstantiated batch.
# No Things.add, no collision, no sow, no changed variant/buffer.
static func put_far_proxy(land,root:Node3D,k:Dictionary,q:Array,paint:Material,shared_bounds:=AABB())->void:
	var far:float=k.get("far",120.0);var kind:int=q[0]
	var plain:=k.has("plain")
	var proxy:=_show(many(meshes(land,k,plain)[kind],q[1]),paint,root,k.name+" stream proxy")
	proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	proxy.visibility_range_end=far+CELL*.7
	var lods:Array=[proxy]
	if plain and k.has("speck") and SPECK<far:
		proxy.visibility_range_end=FINE.swap(SPECK,70.0)+CELL*.7
		var speck:=_show(many(meshes(land,k,true,"speck")[kind],q[1]),paint,root,k.name+" stream speck proxy")
		speck.visibility_range_begin=proxy.visibility_range_end
		speck.visibility_range_end=far+CELL*.7
		speck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lods.append(speck)
	if plain:
		if not shared_bounds.has_volume():
			var source_meshes:Array=[meshes(land,k)[kind],meshes(land,k,true)[kind]]
			if k.has("speck") and SPECK<far:source_meshes.append(meshes(land,k,true,"speck")[kind])
			shared_bounds=FINE.multimesh_lod_bounds(source_meshes,q[1])
		FINE.align_lod_bounds(lods,shared_bounds)


static func _show(mm: MultiMesh, paint: Material, root: Node3D, name: String) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = paint; i.name = name.capitalize(); i.set_meta(&"kind", name.capitalize()); root.add_child(i); return i

