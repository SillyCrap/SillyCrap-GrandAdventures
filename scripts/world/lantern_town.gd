extends RefCounted
## Lantern Town (docs/WORLD_ROUTE.md, stop 4): the houses, the streets and the bridges. lantern_land.gd is the ground, lantern_yard.gd what stands about,
## lantern_tavern.gd Casey's corner. You come in by the West Gate onto the square; the mill stream goes round it, and the stone bridge takes you over into Canal
## Street, which runs beside the water to the lookout. Shops on the street side, houses with a little bridge each on the other, more of them up the hill.

const LAND := preload("res://scripts/world/lantern_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const STREAM_HOUSES := ["LanternInn", "NoodleHouse", "HillTeahouse"]
# Separate opt-in broadening after actual per-root native certification.
const STREAM_HOUSES_EXTRA := ["BoozeShop", "DumplingShop", "MilkBar", "MusicShop", "HatShop", "WeedShop", "GloveShop", "CanalHouse", "HillHouse1", "HillHouse2", "HillHouse3", "LanternMaker"]
const PAVING := preload("res://scripts/buildings/paving.gd")
const PLACE := {"snow": 0.72, "cold": 0.6, "green": 0.30, "wet": 0.12, "mud": 0.10, "water": 0.4}
const CLEARED := {"snow": 0.30, "cold": 0.6, "green": 0.2, "wet": 0.25, "mud": 0.1}          # (somebody sweeps the streets)
const RED := {"wall": Color("d9c7a4"), "post": Color("8e2a1d"), "trim": Color("a63a24"), "door": Color("6d2418")}

## name, where the middle is, which way it faces (degrees: 0 looks south, 90 east, 180 north), what it is, and how high its yard is dug (or none: on the flat)
const HOUSES := [
	# round the square
	["LanternInn", Vector2(-10.6, -13.0), 32.0, {"style": "teahouse", "shape": "plain", "seed": 12, "trade": "booze", "bays": 4, "deep": 2, "bay": 2.4, "storeys": 2, "roof": "hip_gable", "tiles": "grey", "balcony": true, "rich": 0.8, "lit": 0.95, "garden": 0.0, "name": "THE WARM LANTERN"}, 0.0],
	["NoodleHouse", Vector2(6.6, -13.4), 352.0, {"style": "shop", "shape": "plain", "seed": 4, "trade": "noodles", "bays": 2, "deep": 2, "bay": 2.6, "storeys": 2, "roof": "hip_gable", "balcony": true, "lit": 0.9, "garden": 0.0, "name": "SLURP"}, 0.0],
	["BoozeShop", Vector2(-15.0, 9.8), 78.0, {"style": "shop", "shape": "plain", "seed": 9, "trade": "booze", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "HAIR OF THE HORSE"}, 0.0],
	# Canal Street, the street side
	["DumplingShop", Vector2(14.2, 21.6), 282.0, {"style": "shop", "shape": "plain", "seed": 7, "trade": "general", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 2, "garden": 0.0, "name": "TWO DUMPLINGS"}, 0.0],
	["MilkBar", Vector2(12.6, 34.0), 268.0, {"style": "teahouse", "shape": "plain", "seed": 21, "trade": "tea", "bays": 3, "deep": 2, "bay": 2.6, "storeys": 2, "roof": "hip_gable", "balcony": true, "lit": 0.95, "garden": 0.0, "name": "THE MILK BAR"}, 0.0],
	["MusicShop", Vector2(13.0, 43.4), 276.0, {"style": "shop", "shape": "plain", "seed": 26, "trade": "general", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "UPSIDE DOWN STRINGS"}, 0.0],
	["HatShop", Vector2(12.2, 52.2), 262.0, {"style": "shop", "shape": "plain", "seed": 14, "trade": "hats", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 2, "garden": 0.0, "name": "HATS FOR HORNS"}, 0.0],
	# over the water
	["WeedShop", Vector2(-17.2, 21.4), 104.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "weed", "bays": 2, "deep": 2, "bay": 2.5, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "SNOWED IN & STONED"}, 1.15],
	["GloveShop", Vector2(-17.0, 35.0), 90.0, {"style": "shop", "shape": "plain", "seed": 23, "trade": "boots", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "roof": "hip_gable", "garden": 0.0, "name": "GLOVES & HOOF MITTENS"}, 1.15],
	["CanalHouse", Vector2(-17.0, 44.4), 94.0, {"style": "house", "shape": "plain", "seed": 6, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "walk_in": true, "garden": 0.0}, 1.25],
	["LanternMaker", Vector2(-16.8, 53.6), 84.0, {"style": "workshop", "shape": "plain", "seed": 33, "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "MOTH & SONS, LANTERNS"}, 1.15],
	# up the hill
	["HillHouse1", Vector2(-30.8, 21.4), 98.0, {"style": "house", "shape": "plain", "seed": 31, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "walk_in": true, "garden": 0.0}, 4.7],
	["HillTeahouse", Vector2(-30.8, 31.0), 88.0, {"style": "teahouse", "shape": "plain", "seed": 34, "trade": "tea", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 2, "tiles": "green", "garden": 0.0, "name": "THE KETTLE UPSTAIRS"}, 5.4],
	["HillHouse2", Vector2(-31.0, 40.6), 92.0, {"style": "house", "shape": "plain", "seed": 32, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 2, "balcony": true, "walk_in": true, "garden": 0.0}, 5.5],
	["HillHouse3", Vector2(-27.6, 52.0), 150.0, {"style": "house", "shape": "plain", "seed": 35, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "walk_in": true, "garden": 0.0}, 5.6],
]
const PAGODA := ["LanternPagoda", Vector2(20.2, -22.4), 302.0, {"style": "pagoda", "seed": 8, "sides": 8, "storeys": 3, "tiles": "grey", "bays": 2, "deep": 2, "bay": 2.75, "high": 2.9, "shrink": 0.08, "base": 0.6, "lit": 0.95, "rich": 0.9, "balcony": 1.0, "age": 0.3, "name": "THE LANTERN PAGODA"}, LAND.CRAG_TOP]
const WEST_GATE := ["WestGate", Vector2(-15.2, 1.4), 276.0, {"style": "gatehouse", "shape": "plain", "seed": 5, "bays": 3, "bay": 2.5, "deep": 1, "storeys": 1, "roof": "hip_gable", "base": 0.16, "name": "LANTERN TOWN"}, -0.3]
const SQUARE := [Vector2(-11.4, -7.6), Vector2(-5.2, -10.8), Vector2(5.6, -10.6), Vector2(11.8, -6.8), Vector2(12.2, 0.6), Vector2(11.6, 7.4), Vector2(8.6, 12.2), Vector2(2.6, 14.4), Vector2(-2.6, 14.4), Vector2(-4.6, 13.2), Vector2(-9.6, 11.6), Vector2(-11.8, 5.2)]
const CANAL_STREET := [Vector2(0.0, 22.2), Vector2(0.4, 31.0), Vector2(1.4, 41.0), Vector2(0.9, 51.0), Vector2(0.3, 60.6)]
## The little bridges over the stream: where on the street, and where on the other side.
const LITTLE := [[Vector2(-7.7, 35.0), Vector2(-13.2, 35.0)], [Vector2(-7.4, 44.4), Vector2(-13.4, 44.4)], [Vector2(-7.7, 53.4), Vector2(-13.4, 53.4)]]


## The yards the houses stand in. (lantern_land.gd puts them in the ground.)
static func yards() -> Array:
	var out := []
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; var plot := MAKER.plot(MAKER.roll(o)); var turn := deg_to_rad(h[2]); var front := Vector2(sin(turn), cos(turn)); var side := Vector2(cos(turn), -sin(turn)); var mid := plot.get_center()
		out.append({"add": "flat", "at": h[1] + side * mid.x + front * (mid.y + 0.4), "size": plot.size + Vector2(1.6, 2.2), "turn": turn, "level": h[4], "trodden": 0.35, "cut": 4.5, "fill": 4.5, "turn_at": 45})
	return out


## Where nothing should grow: under the houses and on the streets. [[where, how far round it], ...]
static func plots() -> Array:
	var out := []
	for h in HOUSES + [PAGODA, WEST_GATE]:
		var box := MAKER.plot(MAKER.roll(h[3])); var turn := deg_to_rad(h[2])
		for i in 3: for j in 3: out.append([h[1] + (box.position + box.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)).rotated(-turn), maxf(box.size.x, box.size.y) / 6.0 + 1.2])
	var line: PackedVector2Array = PAVING.bend(CANAL_STREET); for i in range(0, line.size(), 2): out.append([line[i] + Vector2(1.7, 0.0), 5.3])      # (up to the paving's edge on the water side: there's a bank to be dressed)
	for i in 5: for j in 5: out.append([Vector2(-9.0 + i * 4.6, -8.0 + j * 4.8), 3.6])
	for i in 7: out.append([Vector2(0.0, 13.2 + i * 1.6), 2.9])
	for l in LITTLE: out.append([l[1], 2.0]); out.append([l[0], 2.0])
	for q in [Vector2(25.4, -10.6), Vector2(21.0, -7.0), Vector2(27.2, -5.0), Vector2(33.4, -12.0), Vector2(39.2, 6.6)]: out.append([q, 4.0])
	for i in 3: for j in 4: out.append([Vector2(16.4 + i * 3.4, -26.4 + j * 3.4), 2.4])
	out.append_array(load("res://scripts/world/lantern_yard.gd").bare()); return out


# Only these reviewed buildings have no immediate Near/Body/door consumers.
# Their actual joins are strings only, relying on exact order/size/tie metadata.
# Host admission must be wired before passing runtime_admission=true.
static func _make_house(h:Array,ground:Callable,stream_options:Dictionary={}) -> Node3D:
	var o:Dictionary=h[3].duplicate(true);o["place"]=PLACE;if h[4]<2.0:o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
	var at:Vector2=h[1];var turn:=deg_to_rad(h[2]);var p:=MAKER.roll(o);var span:Vector2=load("res://scripts/world/jade_town.gd")._span(MAKER.plot(p),at,turn,ground)
	var y:float=h[4]+0.10;if y-span.x>0.1:o["legs"]=maxf(p.legs,p.base+y-span.x+0.3)
	var extra:bool=h[0] in STREAM_HOUSES_EXTRA
	var author:bool=(h[0] in STREAM_HOUSES or extra and "--building-stream-proxy-write-expanded" in OS.get_cmdline_user_args()) and "--building-stream-proxy-write" in OS.get_cmdline_user_args()
	var enabled:bool=(h[0] in STREAM_HOUSES or extra and stream_options.get("expanded_admission",false)) and stream_options.get("runtime_admission",false)
	var stream=load("res://scripts/world/building_stream_owner.gd") if author or enabled else null
	var b:Node3D
	if enabled:
		b=stream.create(o,true,stream_options.get("verified_proxy_provider",Callable()),stream_options.get("verified_full_provider",Callable()))
	else:
		b=MAKER.make(o)
		if author:
			var built:Dictionary=MAKER._kept.get(var_to_str(MAKER.roll(o)),{})
			if not built.is_empty() and stream._eligible(b.get_meta("order"),built):
				if stream.write_proxy(o,b.get_meta("order"),built):print("BUILDING_PROXY_WRITTEN ",h[0]," ",stream._key_for(o))
				else:push_warning("Eligible building proxy could not be authored: "+str(h[0]))
	b.name=h[0];b.position=Vector3(at.x,y,at.y);b.rotation.y=turn
	return b


static func build(parent: Node3D, ground: Callable, stream_options:Dictionary={}) -> Dictionary:
	var made := {}
	for h in HOUSES + [PAGODA, WEST_GATE]:
		var b:=_make_house(h,ground,stream_options);parent.add_child(b);made[h[0]]=b
	var streets := Node3D.new(); streets.name = "Streets"; parent.add_child(streets); made.Streets = streets
	PAVING.square(streets, PackedVector2Array(SQUARE), ground, {"name": "LanternSquare", "seed": 4, "stones": "slabs", "size": 0.85, "rings": [2.4, 5.4], "ring": Vector2(4, 2), "place": CLEARED, "missing": 0.03})
	_canal_street(streets, ground)
	var arch := MAKER.own("lantern bridge", {"style": "temple", "seed": 3, "place": CLEARED}, _arch, 130.0); arch.name = "LanternBridge"; arch.position = Vector3(0, 0.02, 18.2); streets.add_child(arch); made.LanternBridge = arch
	for i in LITTLE.size():
		var a: Vector2 = LITTLE[i][0]; var b: Vector2 = LITTLE[i][1]; var p := Vector3(a.x, ground.call(a.x, a.y), a.y); var q := Vector3(b.x, ground.call(b.x, b.y), b.y)
		var n := MAKER.own("little bridge %d" % i, {"style": "temple", "seed": 1 + i, "place": PLACE}, _little.bind(q - p, i), 90.0); n.name = "LittleBridge%d" % i; n.position = p; streets.add_child(n)
	load("res://scripts/world/lantern_tavern.gd").build(parent, ground, made)
	load("res://scripts/world/lantern_yard.gd").build(parent, ground, made)
	return made


## The final paving patch is seen almost edge-on along the full street.
## Its plain top-only LOD dropped the visible stone edges at the 44m swap.
## Only that end patch (and the terminal canal rail) retain the already
## authored near silhouette on desktop. Same distance/owner/collision and
## original far shadow policy; no additional mesh generation or mobile cost.
static func _keep_end_silhouette(owner:Node3D) -> void:
	if preload("res://scripts/visual/how_fine.gd").lite:return
	var near := owner.get_node_or_null("Near") as MeshInstance3D
	var far := owner.get_node_or_null("Far") as MeshInstance3D
	if not is_instance_valid(near) or not is_instance_valid(far) or near.mesh == null or far.mesh == null:return
	far.mesh = near.mesh


static func _canal_street(parent:Node3D,ground:Callable) -> Node3D:
	var street := PAVING.street(parent, CANAL_STREET, 6.6, ground, {"name": "CanalStreet", "seed": 2, "size": 0.72, "place": CLEARED, "missing": 0.03})
	if street.get_child_count() > 0:
		_keep_end_silhouette(street.get_child(street.get_child_count()-1) as Node3D)
	return street


## The bridge from the square into Canal Street: a humpbacked one of cut stone, with a wall along each side that's been leaned on for three hundred years.
static func _arch(s, r: RandomNumberGenerator, _look, _p) -> void:
	var half := 4.5; var wide := 4.3; var rise := 1.28; var open := 2.9; var n := 16
	var top := func(z: float) -> float: return rise * (0.5 + 0.5 * cos(PI * clampf(z / half, -1.0, 1.0)))
	var under := func(z: float) -> float: return -1.9 + 2.45 * sqrt(maxf(1.0 - z * z / (open * open), 0.0))
	for k in n:                                                             # what you walk on: rows of slabs, broken in different places
		var z0 := lerpf(-half, half, float(k) / n); var z1 := lerpf(-half, half, float(k + 1) / n); var x := -wide * 0.5 + 0.12; var way := Vector3(0, top.call(z1) - top.call(z0), z1 - z0).normalized() * 0.013
		while x < wide * 0.5 - 0.13:
			var w := minf(r.randf_range(0.55, 0.95), wide * 0.5 - 0.12 - x); if wide * 0.5 - 0.12 - x - w < 0.3: w = wide * 0.5 - 0.12 - x
			s.another(); var up := r.randf_range(-0.010, 0.010); s.beam(Vector3(x + w * 0.5, top.call(z0) - 0.07 + up, z0) + way, Vector3(x + w * 0.5, top.call(z1) - 0.07 + up, z1) - way, w - 0.022, 0.16, "flag"); x += w
		s.ramp(Vector3(0, top.call(z0), z0), Vector3(0, top.call(z1), z1), wide)
	# its sides and the vault: a ring of wedges round the opening, courses above it
	var m := 20
	for k in m:
		var z0 := lerpf(-half, half, float(k) / m); var z1 := lerpf(-half, half, float(k + 1) / m); var a0: float = under.call(z0) if absf(z0) < open else -2.6; var a1: float = under.call(z1) if absf(z1) < open else -2.6; var b0: float = top.call(z0) - 0.10; var b1: float = top.call(z1) - 0.10
		for e in [-1.0, 1.0]:
			var x: float = e * wide * 0.5; var q := [Vector3(x, a0, z0), Vector3(x, a1, z1), Vector3(x, b1, z1), Vector3(x, b0, z0)]
			if e > 0.0: s.quad(q[1], q[0], q[3], q[2], "stone")
			else: s.quad(q[0], q[1], q[2], q[3], "stone")
	var bits := 15
	for k in bits:
		var a := PI * k / bits; var b := PI * (k + 1) / bits; var p := Vector3(0, -1.9 + 2.45 * sin(a), -open * cos(a)); var q := Vector3(0, -1.9 + 2.45 * sin(b), -open * cos(b)); s.another()
		s.quad(Vector3(-wide * 0.5, p.y, p.z), Vector3(wide * 0.5, p.y, p.z), Vector3(wide * 0.5, q.y, q.z), Vector3(-wide * 0.5, q.y, q.z), "stone")
		for e in [-1.0, 1.0]: var out := Vector3(0, (p.y + q.y) * 0.5 + 1.9, (p.z + q.z) * 0.5).normalized() * 0.17; var x := Vector3(e * (wide * 0.5 + 0.03), 0, 0); var gap := (q - p).normalized() * 0.014; s.beam(p + out + x + gap, q + out + x - gap, 0.16, 0.36, "quoin")
	for z in [-1.0, 1.0]: s.solid(Vector3(wide, 2.6, half - open), Vector3(0, -1.5, z * (half + open) * 0.5))
	# the wall along each side
	for e in [-1.0, 1.0]:
		var x: float = e * (wide * 0.5 - 0.02); var posts := 7
		for i in posts:
			var z := lerpf(-half - 0.25, half + 0.25, i / (posts - 1.0)); var y: float = top.call(z); s.another(); s.stand(Vector3(0.30, 1.30, 0.30), Vector3(x, y - 0.35, z), "quoin"); s.stand(Vector3(0.38, 0.08, 0.38), Vector3(x, y + 0.92, z), "quoin")
			s.turned(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.10, 0.04), Vector2(0.135, 0.08), Vector2(0.155, 0.14), Vector2(0.15, 0.20), Vector2(0.115, 0.27), Vector2(0.06, 0.32), Vector2(0.0, 0.35)]), Vector3(x, y + 1.0, z), "trim_stone", 16)
			if i == posts - 1: break
			var z1 := lerpf(-half - 0.25, half + 0.25, (i + 1) / (posts - 1.0)); var p := Vector3(x, y, z + 0.13); var q := Vector3(x, top.call(z1), z1 - 0.13); s.another()
			s.beam(p + Vector3.UP * 0.74, q + Vector3.UP * 0.74, 0.20, 0.15, "quoin"); s.beam(p + Vector3.UP * 0.34, q + Vector3.UP * 0.34, 0.12, 0.56, "quoin")
			var mid := (p + q) * 0.5; for f in [-1.0, 1.0]: s.beam(p.lerp(q, 0.18) + Vector3(f * 0.065, 0.36, 0), p.lerp(q, 0.82) + Vector3(f * 0.065, 0.36, 0), 0.03, 0.26, "stone")
			s.hull(PackedVector3Array([p + Vector3(-0.13, -0.2, 0), p + Vector3(0.13, -0.2, 0), p + Vector3(-0.13, 0.95, 0), p + Vector3(0.13, 0.95, 0), q + Vector3(-0.13, -0.2, 0), q + Vector3(0.13, -0.2, 0), q + Vector3(-0.13, 0.95, 0), q + Vector3(0.13, 0.95, 0)]))


## A little stone bridge, one good stride wide: two long slabs on a pier, with a low kerb nobody sober trips over.
static func _little(s, r: RandomNumberGenerator, _look, _p, over: Vector3, _i: int) -> void:
	var flat := Vector3(over.x, 0, over.z); var long := flat.length(); var way := flat / long; var side := Vector3(-way.z, 0, way.x); var wide := 1.9; var n := 6; var pts: Array[Vector3] = []
	for k in n + 1: var t := float(k) / n; pts.append(way * long * t + Vector3.UP * (over.y * t + 0.42 * sin(t * PI) + 0.05))
	for k in n:
		var a := pts[k]; var b := pts[k + 1]; var gap := way * 0.012
		for e in 2: var off := side * (e - 0.5) * wide * 0.5; s.beam(a + off + gap - Vector3.UP * 0.12, b + off - gap - Vector3.UP * 0.12 + Vector3.UP * r.randf_range(-0.008, 0.008), wide * 0.5 - 0.02, 0.24, "flag")
		for e in [-1.0, 1.0]: s.beam(a + side * e * (wide * 0.5 + 0.08) + gap + Vector3.UP * 0.05, b + side * e * (wide * 0.5 + 0.08) - gap + Vector3.UP * 0.05, 0.22, 0.42, "quoin")
		s.ramp(a, b, wide + 0.3)
	for t in [0.0, 1.0]: for e in [-1.0, 1.0]: var foot: Vector3 = pts[0 if t == 0.0 else n] + side * e * (wide * 0.5 + 0.1); s.stand(Vector3(0.3, 0.95, 0.3), foot - Vector3.UP * 0.35, "quoin"); s.egg(foot + Vector3.UP * 0.68, Vector3(0.13, 0.12, 0.13), "quoin")
