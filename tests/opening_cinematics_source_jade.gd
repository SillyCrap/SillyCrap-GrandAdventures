extends RefCounted
## Source-backed Jade plaza subset, not a fabricated town or complete terrain.
## Exact source HOUSES/SQUARE/MARKET from scripts/world/jade_town.gd, and
## nearby THINGS/LANTERNS/FLAGPOLES from scripts/world/jade_yard.gd.
## Reuse the actual native BuildingMaker and Paving. Flat established TOWN
## level only; no atlas changes, NPC replacement, checkpoint or gameplay.
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PAVING := preload("res://scripts/buildings/paving.gd")
const PLACE := "valley"
const Y := -31.55
const HOUSES := [
	["GoldenHall", Vector2(-119.6, -111.6), 0.0, {"style": "temple", "shape": "plain", "seed": 5, "bays": 7, "deep": 3, "bay": 2.75, "storeys": 2, "high": 3.8, "tiles": "gold", "roof": "hip", "porch": 1.9, "base": 1.5, "rich": 1.0, "lit": 0.9, "age": 0.25, "yard": 0.0, "name": "THE GOLDEN HALL"}],
	["TravellersGuild", Vector2(-133.9, -97.2), 90.0, {"style": "teahouse", "shape": "plain", "seed": 12, "trade": "booze", "bays": 5, "deep": 2, "bay": 2.2, "storeys": 2, "tiles": "green", "roof": "hip_gable", "garden": 0.0, "name": "TRAVELLERS' GUILD"}],
	["TownHall", Vector2(-105.4, -97.0), 270.0, {"style": "teahouse", "shape": "plain", "seed": 21, "trade": "tea", "bays": 5, "deep": 2, "bay": 2.2, "storeys": 2, "tiles": "green", "roof": "hip_gable", "garden": 0.0, "name": "HOT HONEY TEA"}],
	["HatShop", Vector2(-112.4, -83.6), 272.0, {"style": "shop", "shape": "plain", "seed": 14, "trade": "hats", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "garden": 0.0, "name": "HATS WITH EAR HOLES"}],
	["WeedShop", Vector2(-126.4, -85.6), 84.0, {"style": "shop", "shape": "plain", "seed": 17, "trade": "weed", "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "tiles": "green", "garden": 0.0, "name": "HIGHER GROUND"}],
]
const SQUARE := [Vector2(-130.2,-89.2),Vector2(-109.0,-89.2),Vector2(-108.8,-105.4),Vector2(-130.4,-105.4)]
const MARKET := [Vector2(-119.4,-61.3),Vector2(-118.8,-70),Vector2(-119.6,-80),Vector2(-119.6,-89.4)]
const LANTERNS := [Vector2(-129.2,-90.4),Vector2(-110.0,-90.4),Vector2(-129.4,-101.5),Vector2(-109.9,-101.5),Vector2(-123.4,-103.6),Vector2(-115.8,-103.6)]
const FLAGPOLES := [Vector2(-127.6,-104.2),Vector2(-111.6,-104.2)]
const THINGS := [[3,"mahjong",Vector2(-128.3,-98.8),90.0],[4,"mahjong",Vector2(-110.6,-99.6),270.0],[8,"koi_jar",Vector2(-126.8,-90.3),0.0],[9,"koi_jar",Vector2(-112.6,-90.3),0.0],[10,"incense",Vector2(-119.6,-104.8),0.0],[11,"drum",Vector2(-127.2,-107.2),20.0]]

static func install(stage: Node3D) -> Node3D:
	var root:=Node3D.new();root.name="SourceJadeCourtScope";stage.add_child(root)
	var ground:=func(_x:float,_z:float)->float:return Y
	for h in HOUSES:
		var o:Dictionary=h[3].duplicate(true)
		o["place"]=PLACE;o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
		var b:Node3D=MAKER.make(o)
		b.name=h[0];b.position=Vector3(h[1].x,Y,h[1].y);b.rotation.y=deg_to_rad(h[2]);root.add_child(b)
		print("Exact source building ",b.name," ",b.get_meta("triangles",Vector2i.ZERO))
	PAVING.square(root,PackedVector2Array(SQUARE),ground,{"name":"HoneycombSquare","seed":4,"stones":"comb","size":1.35,"rings":[2.6,6.2],"ring":Vector2(-119.6,-95.8),"place":PLACE})
	PAVING.street(root,MARKET,7.2,ground,{"name":"MarketStreet","seed":2,"place":PLACE})
	for i in LANTERNS.size():
		var n:=MAKER.own("jade lantern",{"style":"temple","seed":1+i%3,"place":PLACE,"moss":.35,"snow":0.0,"finishes":{"trim_stone":Color("8b8d86")}},_pagoda,90.0)
		n.name="StoneLantern%d"%i;n.position=Vector3(LANTERNS[i].x,Y-.05,LANTERNS[i].y);n.rotation=Vector3(.015*sin(i*2.3),i*1.1,.015*cos(i*1.7));root.add_child(n)
	for i in FLAGPOLES.size():
		var n:=MAKER.own("jade flagpole",{"style":"temple","seed":1+i,"place":PLACE,"snow":0.0},_flagpole,120.0)
		n.name="Flagpole%d"%i;n.position=Vector3(FLAGPOLES[i].x,Y-.05,FLAGPOLES[i].y);root.add_child(n)
	for t in THINGS:
		var n:=MAKER.piece("street",t[1],Vector3(1.4,1.4,1.2),{"style":"shop","seed":int(t[0])%6+1,"place":PLACE,"trade":"general"},60.0)
		n.name="%s%d"%[str(t[1]).to_pascal_case(),t[0]];n.position=Vector3(t[2].x,Y,t[2].y);n.rotation.y=deg_to_rad(t[3]);root.add_child(n)
	return root


static func _ring(n: int, more := 1) -> Array: return range(n * more + 1).map(func(k): return TAU * (k % (n * more)) / (n * more))


static func _pagoda(s, r, look, _p) -> void:
	s.prism(6, 0.46, -0.3, 0.13, "trim_stone", 0.44); s.prism(6, 0.37, 0.13, 0.24, "trim_stone", 0.28)
	s.turned(PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.20, 0.05), Vector2(0.145, 0.10), Vector2(0.125, 0.26), Vector2(0.145, 0.42), Vector2(0.20, 0.47), Vector2(0.19, 0.52)]), Vector3(0, 0.24, 0), "trim_stone", 10)
	s.prism(6, 0.21, 0.74, 0.86, "trim_stone", 0.38); s.prism(6, 0.39, 0.86, 0.93, "trim_stone")
	s.prism(6, 0.205, 0.93, 1.23, look.lantern if look.lantern in ["lantern", "red_lantern"] else "lantern")
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0; var b := TAU * (k + 1.5) / 6.0; var u := Vector3(sin(a), 0, cos(a)) * 0.25; var v := Vector3(sin(b), 0, cos(b)) * 0.25
		s.beam(u + Vector3.UP * 0.92, u + Vector3.UP * 1.25, 0.07, 0.07, "trim_stone"); s.beam(u + Vector3.UP * 0.96, v + Vector3.UP * 0.96, 0.05, 0.06, "trim_stone"); s.beam(u + Vector3.UP * 1.20, v + Vector3.UP * 1.20, 0.05, 0.06, "trim_stone")
		if not s.low: s.beam(u.lerp(v, 0.5) * 0.98 + Vector3.UP * 0.96, u.lerp(v, 0.5) * 0.98 + Vector3.UP * 1.20, 0.022, 0.03, "trim_stone")
	var rows := []; var corner := func(a: float) -> float: return absf(fposmod(a / (TAU / 6.0) + 0.5, 1.0) - 0.5) * 2.0      # (1 on a corner, 0 half way along a side)
	for l in [[0.24, 1.235, 0.0], [0.52, 1.215, 0.55], [0.565, 1.245, 1.0], [0.55, 1.285, 1.0], [0.43, 1.315, 0.55], [0.30, 1.375, 0.2], [0.17, 1.455, 0.05], [0.075, 1.53, 0.0]]:
		var row := PackedVector3Array()
		for a in _ring(6, 2 if s.low else 4): var c: float = 1.0 - corner.call(a); var far: float = l[0] * lerpf(0.90, 1.05, c * c); row.append(Vector3(sin(a) * far, l[1] + 0.085 * l[2] * pow(c, 3.0), cos(a) * far))
		rows.append(row)
	s.another(); s.sheet(rows, "trim_stone")
	s.turned(PackedVector2Array([Vector2(0.08, 0.0), Vector2(0.12, 0.03), Vector2(0.07, 0.06), Vector2(0.10, 0.12), Vector2(0.085, 0.18), Vector2(0.02, 0.27), Vector2(0.0, 0.28)]), Vector3(0, 1.51, 0), "trim_stone", 10)
	if not s.low: for k in 3: _drip(s, r, Vector3(sin(TAU * (k * 2 + 0.6) / 6.0 + 0.2) * 0.535, 1.27, cos(TAU * (k * 2 + 0.6) / 6.0 + 0.2) * 0.535))
	s.lamp(Vector3(0, 1.08, 0)); s.solid(Vector3(0.62, 1.75, 0.62), Vector3(0, 0.85, 0))


static func _drip(s, r, at: Vector3) -> void:
	var long: float = r.randf_range(0.07, 0.2); var out := Vector3(at.x, 0, at.z).normalized()
	s.tube(PackedVector3Array([at - out * 0.10 + Vector3.UP * 0.035, at - out * 0.03 + Vector3.UP * 0.02, at + out * 0.012 - Vector3.UP * 0.02, at + out * 0.012 - Vector3.UP * long, at + out * 0.012 - Vector3.UP * (long + 0.045), at + out * 0.012 - Vector3.UP * (long + 0.07)]), PackedFloat32Array([0.012, 0.030, 0.024, 0.014, 0.024, 0.003]), "honey", 7)


static func _flagpole(s, _r, _look, _p) -> void:
	s.prism(8, 0.62, 0.0, 0.28, "trim_stone", 0.55); s.prism(8, 0.42, 0.28, 0.62, "trim_stone", 0.36); s.solid(Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0))
	s.tube(PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0, 4.5, 0), Vector3(0, 9.2, 0)]), PackedFloat32Array([0.105, 0.09, 0.06]), "post", 12); for y in [0.7, 2.4, 9.0]: s.turned(PackedVector2Array([Vector2(0.10, 0), Vector2(0.135, 0.02), Vector2(0.135, 0.09), Vector2(0.10, 0.11)]), Vector3(0, y, 0), "gold", 12)
	s.turned(PackedVector2Array([Vector2(0.04, 0), Vector2(0.14, 0.03), Vector2(0.21, 0.13), Vector2(0.20, 0.23), Vector2(0.13, 0.31), Vector2(0.16, 0.36), Vector2(0.12, 0.37), Vector2(0, 0.36)]), Vector3(0, 9.15, 0), "gold", 16)
	s.tube(PackedVector3Array([Vector3(-0.1, 8.55, 0), Vector3(0.55, 8.62, 0), Vector3(1.05, 8.60, 0)]), 0.032, "post", 8); s.egg(Vector3(1.08, 8.60, 0), Vector3(0.06, 0.06, 0.06), "gold")
	s.curtain(0.86, 4.9, Vector3(0.56, 8.56, 0), "banner")
