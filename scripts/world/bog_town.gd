extends RefCounted
## What's built on the honey bog: the walks from the shores to the golden pagoda and up to the cave, the pavilions they smoke in, the
## teahouse on its rock, the huts and docks of the frogs who've moved in, and their village on the south bank. bog_land.gd is the ground under it, frogs.gd who lives here.

const LAND := preload("res://scripts/world/bog_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FAR_HOUSES := preload("res://scripts/world/jade_bog_house_far_bake.gd")
const BOARDWALK := preload("res://scripts/buildings/boardwalk.gd")
const FROG := preload("res://scripts/buildings/frog_hut.gd")
const SWIM := preload("res://scripts/buildings/swim_dock.gd")
const DECK := LAND.HONEY + 1.05
const ISLE := LAND.HONEY + 1.0                    # the pagoda's yard
const ROCK := LAND.HONEY + 2.0                    # the teahouse's
const PLACE := {"mud": 0.4, "wet": 0.9, "water": 0.5, "green": 0.9}

## The walks: name, where they go (a third number is how high; otherwise it's the usual), what else.
const WALKS := {
	"EastWalk": [[Vector2(-154.6, -97.2), Vector2(-159, -98.6), Vector2(-165.5, -98.0), Vector2(-173.2, -96.4)], {}],
	"SpurWalk": [[Vector2(-164.4, -99.0), Vector2(-164.8, -102.5), Vector2(-166.0, -105.4)], {"lamps": 0.0}],
	"CaveWalk": [[Vector2(-181, -103.6), Vector2(-178.6, -110), Vector2(-181.4, -117.5), Vector2(-180.4, -124.5), Vector2(-178.6, -131.0)], {}],
	"SouthWalk": [[Vector2(-181.4, -88.4), Vector2(-183.4, -82), Vector2(-180.6, -75), Vector2(-176.2, -69.5), Vector2(-174.8, -64.0)], {}],
	"TeaWalk": [[Vector2(-188.6, -98.4), Vector2(-190.4, -101.4), Vector2(-192.0, -104.6)], {"lamps": 5.0}],
	"WestWalk": [[Vector2(-196.0, -87.0), Vector2(-196.6, -81.5), Vector2(-194.0, -76.4), Vector2(-192.6, -70.6)], {}],
}
const ROCKER := preload("res://scripts/props/rocking_chair.gd")

## The old buildings, from before the frogs: name, where the middle is, which way they face (degrees; 0 looks south), what they are.
const STREAM_HOUSES := ["ToadstoolTeahouse"]
const HOUSES := [
	["GoldenPagoda", LAND.PAGODA, 90.0, {"style": "pagoda", "seed": 4, "storeys": 9, "sides": 8, "tiles": "gold", "rich": true, "bay": 2.05, "shrink": 0.085, "high": 2.6, "balcony": false, "base": 0.6, "lit": 0.95, "age": 0.2,
		"colours": {"wall": Color("d9a648"), "post": Color("9a2c1c"), "trim": Color("c08a2e"), "trim2": Color("b5431f"), "door": Color("7a1f14"), "cloth": Color("b8862c"), "roof": Color("cf9430"), "ridge": Color("b87a20")}}],
	["ToadstoolTeahouse", LAND.TEAHOUSE + Vector2(-0.6, -0.8), 25.0, {"style": "teahouse", "seed": 2, "trade": "tea", "shape": "plain", "bays": 3, "deep": 2, "storeys": 2, "tiles": "grey", "roof": "hip_gable", "garden": 0.0, "stairs": true, "name": "THE TOADSTOOL"}],
	["LilyPagoda", Vector2(-167.2, -109.2), -15.0, {"style": "pavilion", "seed": 9, "sides": 8, "storeys": 3, "bays": 1, "tiles": "green", "bay": 3.0, "base": 0.5}],
	["GigglePavilion", Vector2(-176.2, -83.4), 90.0, {"style": "pavilion", "seed": 4, "sides": 0, "bays": 1, "storeys": 1, "tiles": "grey", "bay": 3.6, "base": 0.5}],
	["MirrorPavilion", Vector2(-196.0, -90.4), 0.0, {"style": "pavilion", "seed": 6, "sides": 6, "bays": 1, "storeys": 2, "tiles": "grey", "bay": 3.0, "base": 0.5}],
	["WatchTower", Vector2(-159.0, -128.5), 200.0, {"style": "pavilion", "seed": 11, "sides": 6, "bays": 1, "storeys": 3, "tiles": "green", "bay": 2.6}],
]
const OVER := ["LilyPagoda", "GigglePavilion", "MirrorPavilion"]      # these stand in the honey, on the walks' level, and there's somebody lying about in every one
## The frogs' own: a lot of Ralphs, and no two of them have built the same. Those with a walk named after them stand out in the honey, up against it.
const HUTS := [
	["CroakingHall", Vector2(-178.4, -46.2), 180.0, "", {"seed": 4, "kind": "lounge", "name": "THE CROAKING HALL", "roof": "thatch", "still": true, "lute": false}],
	["HoneyPotExchange", Vector2(-167.4, -47.6), 170.0, "", {"seed": 3, "kind": "shop", "size": 3.5, "name": "THE STICKY TONGUE", "roof": "pads"}],
	["RollingWorks", Vector2(-189.6, -49.6), 168.0, "", {"seed": 11, "kind": "rolling", "size": 3.6, "name": "ROLLED BY HOOF. ALMOST"}],
	["MudbankHut", Vector2(-184.0, -66.0), 8.0, "", {"seed": 5, "size": 3.1, "roof": "thatch", "still": true, "hand": true}],
	["WillowBankHut", Vector2(-198.4, -64.0), 62.0, "", {"seed": 6, "size": 3.2, "roof": "pads", "hand": true, "rocker": true}],
	["DriftingHut", Vector2(-188.1, -75.6), 90.0, "SouthWalk", {"seed": 7, "size": 3.1, "roof": "pads"}],
	["LazyHut", Vector2(-172.95, -76.45), 308.0, "SouthWalk", {"seed": 8, "size": 3.3, "roof": "thatch", "still": true}],
	["LonelyHut", Vector2(-162.9, -91.55), 180.0, "EastWalk", {"seed": 9, "size": 3.4, "roof": "pads", "hand": true, "rocker": true, "says": "HOP OFF"}],
	["SneezeHut", Vector2(-174.4, -116.0), 270.0, "CaveWalk", {"seed": 10, "size": 3.0, "roof": "thatch", "says": "BLESS YOU"}],
]
## Where they come up out of the honey: from the bank, or off a walk (its name, and how far along it, 0..1): where, which way it runs out.
const DOCKS := [
	["VillageDock", Vector2(-169.9, -68.9), 178.0, "", {"side": 0}], ["WillowDock", Vector2(-162.0, -72.2), 215.0, "", {"side": 0}], ["RoadsideDock", Vector2(-156.0, -87.6), 270.0, "", {"side": 1, "long": 3.4}],
	["PagodaDock", Vector2(-170.4, -96.9), 0.0, "EastWalk", {"side": 0}], ["CaveDock", Vector2(-181.0, -113.6), 270.0, "CaveWalk", {"side": 0}], ["TeahouseDock", Vector2(-190.4, -106.0), 100.0, "", {"side": 0}],
]

const TEA := Vector2(-193.7, -106.9)               # Auntie Ribbit's, by the steps up to the teahouse


static func house_order(h:Array, ground:Callable)->Dictionary:
	var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var y: float
	var p := MAKER.roll(o); var span := _span(MAKER.plot(p), at, turn, ground)
	if h[0] in OVER: y = DECK - p.base + 0.02; o["legs"] = y + p.base - span.x + 0.4; o["pieces"] = {"steps": "none", "yard": "none", "street": "none", "plant": "none", "path": "none", "spout": "none"}
	else: y = lerpf(span.x, span.y, 0.75); o["legs"] = maxf(p.legs, p.base + y - span.x + 0.3)
	return {"order":o,"at":at,"turn":turn,"y":y,"plan":p}


static func build(parent: Node3D, ground: Callable, stream_options:Dictionary={}, defer_detail:=false, pending:Array=[], native_scenes:Dictionary={}) -> Dictionary:
	var made := {}; var lines := {}; var gaps := {}
	for name in WALKS: lines[name] = _line(name, ground); gaps[name] = WALKS[name][1].get("open", []).duplicate()
	var joins := []                                                              # where something comes up against a walk, there's no rope
	for h in HUTS: if h[3] != "": joins.append([h[3], h[1] + _way(h[2]) * (float(h[4].size) + 2.4), 1.9])
	for d in DOCKS: if d[3] != "": joins.append([d[3], d[1], 1.1])
	joins.append(["EastWalk", WALKS.SpurWalk[0][1], 1.5])
	for j in joins:
		var on: Array = _along(lines[j[0]], j[0], j[1]); gaps[j[0]].append([on[0] - j[2], on[0] + j[2], on[1]])
	for name in WALKS:
		var o: Dictionary = {"bed": ground, "seed": hash(name) % 1000, "place": PLACE}; o.merge(WALKS[name][1], true); o["open"] = gaps[name]
		var w:Node3D=null
		var packed:PackedScene=native_scenes.get(name)
		if packed!=null:
			w=packed.instantiate() as Node3D
			if w!=null and (w.name!=name or not w.position.is_equal_approx(lines[name][0]) or not w.basis.is_equal_approx(Basis.IDENTITY)):
				w.free();w=null
			if w!=null:w.set_meta("qa_native_bog_scene",true);preload("res://scripts/buildings/stir.gd").register_native_scene(w);parent.add_child(w)
		if w==null:w=BOARDWALK.lay(parent,lines[name],o)
		w.name=name;made[name]=w
	for h in HOUSES:
		if defer_detail: pending.append(_house.bind(parent,ground,stream_options,made,h,native_scenes.get(h[0])))
		else: _house(parent,ground,stream_options,made,h,native_scenes.get(h[0]))
	for h in HUTS:
		if defer_detail: pending.append(_hut.bind(parent,ground,made,h,native_scenes.get(h[0])))
		else: _hut(parent,ground,made,h,native_scenes.get(h[0]))
	for d in DOCKS:
		var o: Dictionary = d[4].duplicate(true); var at: Vector2 = d[1]; o["place"] = PLACE; o["seed"] = hash(d[0]) % 90; o["up"] = snappedf((DECK if d[3] != "" else ground.call(at.x, at.y) + 0.06) - LAND.HONEY, 0.01)
		if d[3] != "": at = _edge(lines[d[3]], d[3], at)
		var b: Node3D = SWIM.make(o); b.name = d[0]; b.position = Vector3(at.x, LAND.HONEY, at.y); b.rotation.y = deg_to_rad(d[2]); parent.add_child(b); made[d[0]] = b
	var t := TEA; var stand := FROG.tea_stand(3, PLACE); stand.name = "TeaStall"; stand.position = Vector3(t.x, ground.call(t.x, t.y) + 0.02, t.y); stand.rotation.y = deg_to_rad(38.0); parent.add_child(stand); made["TeaStall"] = stand
	var rope = load("res://scripts/props/rope_bridge.gd").new().build(Vector3(-198.0, ROCK - 0.35, -103.0), Vector3(-196.6, DECK, -93.6), 0.7); parent.add_child(rope); made["RopeBridge"] = rope
	return made


static func _house(parent:Node3D,ground:Callable,stream_options:Dictionary,made:Dictionary,h:Array,prebuilt:PackedScene=null)->void:
	var placement:=house_order(h,ground);var o:Dictionary=placement.order;var at:Vector2=placement.at;var turn:float=placement.turn;var y:float=placement.y;var p:Dictionary=placement.plan
	var candidate:bool=h[0] in STREAM_HOUSES
	var author:bool=candidate and "--building-stream-proxy-write" in OS.get_cmdline_user_args() and "--building-stream-proxy-write-bog" in OS.get_cmdline_user_args()
	var enabled:bool=candidate and stream_options.get("runtime_admission",false) and stream_options.get("bog_admission",false)
	var stream=load("res://scripts/world/building_stream_owner.gd") if author or enabled else null
	var b:Node3D
	if prebuilt!=null and not candidate:
		b=prebuilt.instantiate() as Node3D
		var expected:=MAKER.roll(o);expected["slopes_from"]=0
		if b!=null and (b.name!=h[0] or not b.position.is_equal_approx(Vector3(at.x,y,at.y)) or not b.basis.is_equal_approx(Basis(Vector3.UP,turn)) or b.get_meta("order",{})!=expected):
			b.free();b=null
		if b!=null:b.set_meta("qa_native_bog_scene",true);preload("res://scripts/buildings/stir.gd").register_native_scene(b)
	if b!=null:pass
	elif enabled:b=stream.create(o,true,stream_options.get("verified_proxy_provider",Callable()),stream_options.get("verified_full_provider",Callable()))
	else:
		b=MAKER.make(o,FAR_HOUSES.for_house("bog",h[0]))
		if author:
			var built:Dictionary=MAKER._kept.get(var_to_str(MAKER.roll(o)),{})
			if not built.is_empty() and stream._eligible(b.get_meta("order"),built):
				if stream.write_proxy(o,b.get_meta("order"),built):print("BUILDING_PROXY_WRITTEN ",h[0]," ",stream._key_for(o))
				else:push_warning("Eligible building proxy could not be authored: "+str(h[0]))
	b.name=h[0];b.position=Vector3(at.x,y,at.y);b.rotation.y=turn;parent.add_child(b);made[h[0]]=b
	if h[0] in OVER: var l := FROG.lounge(p.bay * 0.62, hash(h[0]) % 90, false, PLACE); l.name = h[0] + "Lounge"; l.position = Vector3(at.x, y + p.base, at.y); l.rotation.y = turn; parent.add_child(l); made[l.name] = l


static func _hut(parent:Node3D,ground:Callable,made:Dictionary,h:Array,prebuilt:PackedScene=null)->void:
	var o: Dictionary = h[4].duplicate(true); o["style"] = "frog"; o["place"] = PLACE; var at: Vector2 = h[1]; var turn := deg_to_rad(h[2]); var size: float = o.get("size", 4.5); var y: float; var span := _span(Rect2(-size, -size, size * 2.0, size * 2.0 + 2.0), at, turn, ground)
	if h[3] != "": y = DECK - FROG.FLOOR + 0.02; o["joined"] = true; o["legs"] = snappedf(y - span.x + 0.5, 0.1)
	else: y = lerpf(span.x, span.y, 0.8); o["legs"] = snappedf(maxf(0.0, y - span.x + 0.2), 0.1); y = maxf(y, ground.call(at.x + _way(h[2]).x * (size + 3.0), at.y + _way(h[2]).y * (size + 3.0)) - 0.05); if o.legs >= 0.7: o.legs = 0.69
	var b:Node3D=null
	if prebuilt!=null:
		b=prebuilt.instantiate() as Node3D
		if b!=null and (b.name!=h[0] or not b.position.is_equal_approx(Vector3(at.x,y,at.y)) or not b.basis.is_equal_approx(Basis(Vector3.UP,turn)) or not b.has_meta("frog") or not _restore_native_hut_smoke(b)):
			b.free();b=null
		if b!=null:b.set_meta("qa_native_bog_scene",true);preload("res://scripts/buildings/stir.gd").register_native_scene(b)
	if b==null:b=MAKER.make(o)
	b.name = h[0]; b.position = Vector3(at.x, y, at.y); b.rotation.y = turn; parent.add_child(b); made[h[0]] = b
	if o.get("rocker", false): var foot: Vector3 = b.transform * (b.get_meta("sockets").rocker as Vector3); made[h[0] + "Rocker"] = ROCKER.put(parent, Transform3D(Basis(Vector3.UP, turn + 0.6), foot))


## Only source-reviewed native scenes use these author-created placeholders.
## Keep the original smoke factory live so its simulation state is never serialized.
static func _restore_native_hut_smoke(hut:Node3D)->bool:
	var markers:Array[Node3D]=[]
	var nostrils:=0
	for n in hut.find_children("*","Node3D",true,false):
		if not n.has_meta("qa_native_frog_smoke"):continue
		var preset:Variant=n.get_meta("qa_native_frog_smoke")
		if n.get_script()!=null or n.get_class()!="Node3D" or n.get_child_count()!=0 or not preset in ["nostril","honey bowl"]:return false
		if preset=="nostril":nostrils+=1
		markers.append(n)
	if nostrils!=2 or markers.size()<2 or markers.size()>4:return false
	for marker in markers:
		var p:=marker.get_parent();var index:=marker.get_index();var old_name:=marker.name
		var plume:=preload("res://scripts/props/smoke_plume.gd").new().build(marker.position,marker.get_meta("qa_native_frog_smoke"))
		plume.transform=marker.transform;p.remove_child(marker);marker.free();plume.name=old_name;p.add_child(plume);p.move_child(plume,index)
	return true


static func _line(name: String, ground: Callable) -> Array:
	var pts := []; var way: Array = WALKS[name][0]
	for i in way.size(): pts.append(Vector3(way[i].x, _level(name, i, way.size(), way[i], ground), way[i].y))
	return pts


## Along the middle of a walk, a point every [apart] metres: for whoever goes up and down it.
static func way(name: String, apart := 2.0) -> Array:
	var line := BOARDWALK.bend(_line(name, LAND.ground_y), 0.25, hash(name) % 1000); var out := []; var n := maxi(1, roundi((line.size() - 1) * BOARDWALK.STEP / apart))
	for i in n + 1: out.append(line[roundi(float(i) / n * (line.size() - 1))])
	return out


static func _way(degrees: float) -> Vector2: var a := deg_to_rad(degrees); return Vector2(sin(a), cos(a))


## The lowest and the highest the ground is under a plot.
static func _span(plot: Rect2, at: Vector2, turn: float, ground: Callable) -> Vector2:
	var out := Vector2(INF, -INF)
	for q in [Vector2.ZERO, plot.position, plot.end, Vector2(plot.position.x, plot.end.y), Vector2(plot.end.x, plot.position.y)]: var w: Vector2 = at + q.rotated(-turn); var g: float = ground.call(w.x, w.y); out = Vector2(minf(out.x, g), maxf(out.y, g))
	return out


## Where on a walk that is: [metres along it, which side of it (1 right, -1 left), where the middle of the walk is there].
static func _along(points: Array, name: String, p: Vector2) -> Array:
	var line := BOARDWALK.bend(points, 0.25, hash(name) % 1000); var best := INF; var out := [0.0, 1, p]
	for i in line.size():
		var q := Vector2(line[i].x, line[i].z); var d := q.distance_to(p)
		if d < best: best = d; var s := BOARDWALK._side(line, i); out = [i * BOARDWALK.STEP, 1 if Vector2(s.x, s.z).dot(p - q) > 0.0 else -1, q]
	return out


## The edge of a walk, on the side [p] is.
static func _edge(points: Array, name: String, p: Vector2) -> Vector2: var on := _along(points, name, p); return on[2] + ((p - on[2]) as Vector2).normalized() * 1.12


## How high a walk is at each of its points: over the honey it's level, and its ends come in to whatever they join.
static func _level(name: String, i: int, n: int, at: Vector2, ground: Callable) -> float:
	var first := i == 0; var last := i == n - 1
	match name:
		"EastWalk": return ground.call(at.x, at.y) + 0.08 if first else ISLE + 0.06 if last else DECK
		"CaveWalk": return ISLE + 0.06 if first else ground.call(at.x, at.y) + 0.08 if last else DECK + 0.10 * i
		"SouthWalk": return ISLE + 0.06 if first else ground.call(at.x, at.y) + 0.08 if last else DECK
		"TeaWalk": return ISLE + 0.06 if first else ROCK + 0.04 if last else DECK + 0.35
		"WestWalk": return ground.call(at.x, at.y) + 0.08 if last else DECK
	return DECK
