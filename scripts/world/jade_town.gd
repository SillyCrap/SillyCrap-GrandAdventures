extends RefCounted
## Jade Valley, the first town (docs/WORLD_ROUTE.md, stop 3): a walled city with the river round it. You come over the bridge and in by the East Gate; Gate Street
## goes straight through to the West Gate and the bog; the market goes up from the middle of it to a square paved like a honeycomb, in front of the golden hall.
## A playground halfway, a garden with a pagoda behind the hall, a quay outside the Water Gate, and houses up the hill across the river. jade_land.gd is the ground.

const LAND := preload("res://scripts/world/jade_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FAR_HOUSES := preload("res://scripts/world/jade_bog_house_far_bake.gd")
const RAMPART := preload("res://scripts/buildings/rampart.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const PLACE := "valley"
const STONE := {"flag": Color("8f918c"), "quoin": Color("a09c90")}

## name, where the middle is, which way it faces (degrees: 0 looks south, 90 east, 180 north), what it is
const STREAM_HOUSES := ["HillHouse1", "HillHouse2", "HillHouse3", "HillTeahouse", "LanternWorkshop"]
const HOUSES := [
	["GoldenHall", Vector2(-119.6, -111.6), 0.0, {"style": "temple", "shape": "plain", "seed": 5, "bays": 7, "deep": 3, "bay": 2.75, "storeys": 2, "high": 3.8, "tiles": "gold", "roof": "hip", "porch": 1.9, "base": 1.5, "rich": 1.0, "lit": 0.9, "age": 0.25, "yard": 0.0, "name": "THE GOLDEN HALL"}],
	["PeachPagoda", LAND.PAGODA, 20.0, {"style": "pagoda", "seed": 8, "sides": 8, "storeys": 7, "tiles": "green", "bay": 2.0, "high": 2.7, "shrink": 0.09, "base": 0.8, "lit": 0.8, "rich": 0.8, "age": 0.3}],
	# round the square
	["TravellersGuild", Vector2(-133.9, -97.2), 90.0, {"style": "teahouse", "shape": "plain", "seed": 12, "trade": "booze", "bays": 5, "deep": 2, "bay": 2.2, "storeys": 2, "tiles": "green", "roof": "hip_gable", "garden": 0.0, "name": "TRAVELLERS' GUILD"}],
	["TownHall", Vector2(-105.4, -97.0), 270.0, {"style": "teahouse", "shape": "plain", "seed": 21, "trade": "tea", "bays": 5, "deep": 2, "bay": 2.2, "storeys": 2, "tiles": "green", "roof": "hip_gable", "garden": 0.0, "name": "HOT HONEY TEA"}],
	# the market, going up it
	["NoodleShop", Vector2(-111.8, -65.4), 270.0, {"style": "shop", "shape": "plain", "seed": 4, "trade": "noodles", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "garden": 0.0, "name": "FU'S NOODLES"}],
	["HoneyShop", Vector2(-112.0, -74.6), 264.0, {"style": "shop", "shape": "plain", "seed": 9, "trade": "honey", "bays": 3, "deep": 2, "bay": 2.5, "storeys": 2, "tiles": "green", "garden": 0.0, "name": "THE FULL POT"}],
	["HatShop", Vector2(-112.4, -83.6), 272.0, {"style": "shop", "shape": "plain", "seed": 14, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "HATS WITH EAR HOLES"}],
	["Bakery", Vector2(-126.6, -65.4), 90.0, {"style": "shop", "shape": "plain", "seed": 7, "trade": "general", "bays": 3, "deep": 2, "bay": 2.6, "storeys": 2, "garden": 0.0, "name": "HONEY FIRST BAKERY"}],
	["WeedShop", Vector2(-126.4, -85.6), 84.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "weed", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "HIGHER GROUND"}],
	# Gate Street
	["GateHouse", Vector2(-134.4, -65.6), 0.0, {"style": "house", "shape": "plain", "seed": 6, "bays": 3, "deep": 2, "bay": 2.2, "storeys": 2, "garden": 0.0}],
	["FixAHoof", Vector2(-132.6, -50.0), 180.0, {"style": "workshop", "shape": "plain", "seed": 5, "bays": 3, "deep": 2, "bay": 2.5, "storeys": 1, "garden": 0.0, "name": "FIX-A-HOOF"}],
	["Bookstall", Vector2(-124.0, -50.2), 184.0, {"style": "shop", "shape": "plain", "seed": 19, "trade": "magazines", "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "garden": 0.0, "name": "OLD NEWS"}],
	["BootShop", Vector2(-116.6, -50.0), 178.0, {"style": "shop", "shape": "plain", "seed": 23, "trade": "boots", "bays": 2, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "FOUR OF A KIND"}],
	# up the hill
	["HillHouse1", Vector2(-75.8, -68.6), 270.0, {"style": "house", "shape": "plain", "seed": 31, "bays": 3, "deep": 2, "storeys": 1, "walk_in": true, "garden": 0.0}],
	["HillHouse2", Vector2(-75.0, -88.6), 268.0, {"style": "house", "shape": "plain", "balcony": true, "seed": 32, "bays": 3, "deep": 2, "storeys": 2, "walk_in": true, "garden": 0.0}],
	["LanternWorkshop", Vector2(-65.8, -68.0), 270.0, {"style": "workshop", "shape": "plain", "seed": 33, "bays": 3, "deep": 2, "storeys": 1, "garden": 0.0, "name": "LANTERN LETTERS"}],
	["HillTeahouse", Vector2(-64.8, -87.6), 268.0, {"style": "teahouse", "shape": "plain", "seed": 34, "trade": "tea", "bays": 3, "deep": 2, "storeys": 2, "garden": 0.0, "name": "MIN'S TEA, SLOWLY"}],
	["HillHouse3", Vector2(-75.6, -60.6), 272.0, {"style": "house", "shape": "plain", "seed": 35, "bays": 3, "deep": 2, "storeys": 2, "walk_in": true, "garden": 0.0}],
	["HillPavilion", Vector2(-58.9, -79.2), 270.0, {"style": "pavilion", "sides": 0, "bays": 1, "deep": 1, "bay": 3.4, "seed": 37, "storeys": 1, "roof": "pyramid", "tiles": "green", "walk_in": false, "garden": 0.0}],
]
const GATES := [
	{"at": Vector2(-100.6, -57.5), "name": "EAST GATE", "hall": {"storeys": 2, "tiles": "green"}},
	{"at": Vector2(-139.5, -57.5), "name": "WEST GATE", "rise": 0.8, "hall": {"tiles": "grey"}},
	{"at": Vector2(-117.0, -132.4), "name": "NORTH GATE", "rise": 0.8, "wide": 4.2, "hall": {"tiles": "grey"}},
	{"at": Vector2(-110.6, -44.0), "name": "WATER GATE", "rise": 0.0, "wide": 3.4, "hall": {"tiles": "grey", "bays": 3, "deep": 1, "bay": 2.4, "roof": "gable", "style": "pavilion", "sides": 0, "open": true, "ways": [0, 1, 2, 3]}},
]
## The tower they keep a lookout from, on the corner of the wall you see first as you come down the pass. You can go up it.
const LOOKOUT := {"at": Vector2(-100.4, -44.5), "turn": 225.0, "over": 0.75, "order": {"style": "pagoda", "seed": 3, "sides": 8, "storeys": 4, "tiles": "grey", "bays": 2, "deep": 2, "bay": 2.75, "high": 2.9, "shrink": 0.05, "base": 0.28, "lit": 0.6, "rich": 0.2, "balcony": 1.0, "age": 0.5, "name": "THE LOOKOUT"}}
const GATE_STREET := [Vector2(-100.8, -57.5), Vector2(-109, -57.8), Vector2(-119, -58.3), Vector2(-130, -58.0), Vector2(-139.3, -57.5)]
const MARKET := [Vector2(-119.4, -61.3), Vector2(-118.8, -70), Vector2(-119.6, -80), Vector2(-119.6, -89.4)]
const WATER_LANE := [Vector2(-110.6, -54.7), Vector2(-110.5, -48), Vector2(-110.6, -40.0)]
const SQUARE := [Vector2(-130.2, -89.2), Vector2(-109.0, -89.2), Vector2(-108.8, -105.4), Vector2(-130.4, -105.4)]
const PLAY := [Vector2(-136.8, -90.6), Vector2(-123.4, -81.2), Vector2(-123.2, -70.6), Vector2(-137.2, -70.8)]


## The yards dug out for the houses up the hill: as big as the house, and room to walk past the front of it. (jade_land.gd puts them in the ground.)
static func yards() -> Array:
	var out := []
	for h in HOUSES:
		if h[1].x < -99.0: continue
		var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; var plot := MAKER.plot(MAKER.roll(o)); var turn := deg_to_rad(h[2]); var front := Vector2(sin(turn), cos(turn)); var side := Vector2(cos(turn), -sin(turn)); var mid := plot.get_center()
		out.append({"add": "flat", "at": h[1] + side * mid.x + front * (mid.y + 0.5), "size": plot.size + Vector2(2.4, 3.6), "turn": turn, "level": LAND.HILL[0 if h[1].x < -71.0 else 1 if h[1].x < -62.0 else 2], "trodden": 0.3, "cut": 4.5, "fill": 4.5, "turn_at": 45})
	return out


## Where nothing should grow: under the houses, on the streets, along the walls. [[where, how far round it], ...]
static func plots() -> Array:
	var out := []
	for h in HOUSES:
		var box := MAKER.plot(MAKER.roll(h[3])); var turn := deg_to_rad(h[2])
		for i in 3: for j in 3: out.append([h[1] + (box.position + box.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)).rotated(-turn), maxf(box.size.x, box.size.y) / 6.0 + 1.2])
	for q in [[GATE_STREET, 4.0], [MARKET, 4.4], [WATER_LANE, 2.4]]: var line: PackedVector2Array = PAVING.bend(q[0]); for i in range(0, line.size(), 2): out.append([line[i], q[1]])
	for a in [SQUARE, PLAY]: for i in 6: for j in 5: out.append([(a[0] as Vector2).lerp(a[1], (i + 0.5) / 6.0).lerp((a[3] as Vector2).lerp(a[2], (i + 0.5) / 6.0), (j + 0.5) / 5.0), 2.6])
	for i in LAND.WALL.size(): var a: Vector2 = LAND.WALL[i]; var b: Vector2 = LAND.WALL[(i + 1) % LAND.WALL.size()]; var n := ceili(a.distance_to(b) / 2.5); for k in n: out.append([a.lerp(b, float(k) / n), 3.6])
	for g in GATES: out.append([g.at, 8.5])
	out.append_array(load("res://scripts/world/jade_yard.gd").bare()); return out


static func house_order(h:Array, ground:Callable)->Dictionary:
	var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; if h[1].x < -99.0: o["pieces"] = {"path": "none"}.merged(o.get("pieces", {}), true)      # (the street comes right up to the door)
	var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var p := MAKER.roll(o); var span := _span(MAKER.plot(p), at, turn, ground)
	var y := lerpf(span.x, span.y, 0.7); if y - span.x > 0.1: o["legs"] = maxf(p.legs, p.base + y - span.x + 0.3)
	return {"order":o,"at":at,"turn":turn,"y":y,"plan":p}


const HOME_DEFER_HOUSES := ["TravellersGuild","TownHall","HoneyShop","HatShop","WeedShop","PeachPagoda","HillHouse1","HillHouse2","LanternWorkshop","HillTeahouse","HillHouse3","HillPavilion"]

static func build(parent: Node3D, ground: Callable, stream_options:Dictionary={}, defer_detail:=false, pending:Array=[]) -> Dictionary:
	var made := {}
	_wall(parent,ground,made)
	for h in HOUSES:
		if defer_detail and h[0] in HOME_DEFER_HOUSES: pending.append(_house.bind(parent,ground,stream_options,made,h))
		else: _house(parent,ground,stream_options,made,h)
	made.Streets = pave(parent,ground)
	load("res://scripts/world/jade_yard.gd").build(parent, ground, made,defer_detail); return made


## A native preloaded PackedScene is supplied only by a validated owner.
## On absence, retain the exact original authored construction.
static func _wall(parent:Node3D,ground:Callable,made:Dictionary,prebuilt:PackedScene=null)->void:
	if prebuilt!=null:
		var baked:=prebuilt.instantiate() as Node3D
		if baked!=null and baked.name=="CityWall":
			preload("res://scripts/buildings/stir.gd").register_native_scene(baked);parent.add_child(baked);made.Walls=baked;return
		if baked!=null:baked.free()
	var corners := []; for p in LAND.WALL: corners.append(Vector3(p.x, LAND.TOWN, p.y))
	made.Walls = RAMPART.put(parent, corners, {"high": 5.4, "bed": ground, "gates": GATES, "tops": [LOOKOUT], "place": PLACE, "seed": 2, "stairs": [{"at": Vector2(-101.0, -72.0), "way": 1}, {"at": Vector2(-139.4, -116.0), "way": 1}, {"at": Vector2(-100.3, -117.6), "way": -1}]}); made.Walls.name = "CityWall"

static func _house(parent:Node3D,ground:Callable,stream_options:Dictionary,made:Dictionary,h:Array,prebuilt:PackedScene=null)->void:
	var placement:=house_order(h,ground);var o:Dictionary=placement.order;var at:Vector2=placement.at;var turn:float=placement.turn;var y:float=placement.y
	# Source pilot receives only a verified original fully resident house.
	# Never replace a streaming proxy, authoring operation or ordinary fallback.
	if prebuilt!=null and not h[0] in STREAM_HOUSES:
		var baked:=prebuilt.instantiate() as Node3D
		# The original native generator annotates its completed single-part
		# plan with the first roof-slope index. All eight tested houses start
		# at zero. Compare the full final metadata, not the earlier recipe.
		var expected:=MAKER.roll(o);expected["slopes_from"]=0
		if baked!=null and baked.name==h[0] and baked.position.is_equal_approx(Vector3(at.x,y,at.y)) and baked.basis.is_equal_approx(Basis(Vector3.UP,turn)) and baked.get_meta("order",{})==expected:
			baked.set_meta("qa_native_house_scene",true);preload("res://scripts/buildings/stir.gd").register_native_scene(baked);parent.add_child(baked);made[h[0]]=baked;return
		if baked!=null:baked.free()
	var candidate:bool=h[0] in STREAM_HOUSES
	var author:bool=candidate and "--building-stream-proxy-write" in OS.get_cmdline_user_args() and "--building-stream-proxy-write-jade" in OS.get_cmdline_user_args()
	var enabled:bool=candidate and stream_options.get("runtime_admission",false) and stream_options.get("jade_admission",false)
	var stream=load("res://scripts/world/building_stream_owner.gd") if author or enabled else null
	var b:Node3D
	if enabled:b=stream.create(o,true,stream_options.get("verified_proxy_provider",Callable()),stream_options.get("verified_full_provider",Callable()))
	else:
		b=MAKER.make(o,FAR_HOUSES.for_house("jade",h[0]))
		if author:
			var built:Dictionary=MAKER._kept.get(var_to_str(MAKER.roll(o)),{})
			if not built.is_empty() and stream._eligible(b.get_meta("order"),built):
				if stream.write_proxy(o,b.get_meta("order"),built):print("BUILDING_PROXY_WRITTEN ",h[0]," ",stream._key_for(o))
				else:push_warning("Eligible building proxy could not be authored: "+str(h[0]))
	b.name=h[0];b.position=Vector3(at.x,y,at.y);b.rotation.y=turn;parent.add_child(b);made[h[0]]=b


## Authored street joins share a single visible stone layer. This does not
## alter the road/collider or any house, route, stall or checkpoint.
static func pave(parent:Node3D,ground:Callable)->Node3D:
	var streets:=Node3D.new();streets.name="Streets";parent.add_child(streets)
	var gate:=PAVING.street_outline(GATE_STREET,6.4);var square:=PackedVector2Array(SQUARE)
	PAVING.street(streets,GATE_STREET,6.4,ground,{"name":"GateStreet","seed":1,"size":1.25,"place":PLACE,"visual_clearance":.065,"far_visual_clearance":.095})
	PAVING.street(streets,MARKET,7.2,ground,{"name":"MarketStreet","seed":2,"place":PLACE,"visual_clearance":.065,"exclusive_to":[gate,square]})
	PAVING.street(streets,WATER_LANE,3.0,ground,{"name":"WaterLane","seed":3,"size":.8,"place":PLACE,"visual_clearance":.065,"exclusive_to":[gate]})
	PAVING.square(streets,square,ground,{"name":"HoneycombSquare","seed":4,"stones":"comb","size":1.35,"rings":[2.6,6.2],"ring":Vector2(-119.6,-95.8),"place":PLACE,"visual_clearance":.065,"exclusive_kerb":true})
	return streets


## The lowest and the highest the ground is under a plot.
static func _span(plot: Rect2, at: Vector2, turn: float, ground: Callable) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in [Vector2.ZERO, plot.position, plot.end, Vector2(plot.position.x, plot.end.y), Vector2(plot.end.x, plot.position.y)]: var w: Vector2 = at + q.rotated(-turn); var g: float = ground.call(w.x, w.y); out = Vector2(minf(out.x, g), maxf(out.y, g))
	return out
