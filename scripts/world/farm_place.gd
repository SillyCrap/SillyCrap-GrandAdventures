extends Node3D
## The farm terraces, as a place (docs/farm-terraces.md): the dairy, the barn, the cow folk's houses, the pavilion on its knoll, the flume that brings the lake's water
## down, the rope bridge over the gorge, and what stands about. farm_land.gd is the ground, farm_fields.gd what grows, farm_folk.gd who lives here.

const FARM := preload("res://scripts/world/farm_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const GOODS := preload("res://scripts/buildings/goods.gd")
const JOINS := preload("res://scripts/buildings/joins.gd")
const PLACE := {"snow": 0.0, "cold": 0.3, "green": 0.7, "wet": 0.15, "mud": 0.22, "water": 0.4}
const WOOD := {"wall": Color("cdbb97"), "post": Color("5d432c"), "trim": Color("74553a"), "door": Color("6a4a30"), "wood": Color("7a5c3e")}

## name, where, which way it faces (0 south, 90 east, 180 north, 270 west), what it is, and how high its yard lies
const HOUSES := [
	["Dairy", Vector2(56.6, 21.2), 0.0, {"style": "workshop", "shape": "plain", "seed": 41, "trade": "tea", "base": 0.32, "bays": 3, "deep": 2, "bay": 2.4, "storeys": 1, "roof": "hip_gable", "tiles": "grey", "garden": 0.0, "lit": 0.9, "name": "THE FULL UDDER", "colours": WOOD}, 6.0],
	["LowHouse", Vector2(51.6, 46.4), 340.0, {"style": "house", "shape": "plain", "seed": 44, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "tiles": "thatch", "walk_in": true, "base": 0.35, "garden": 0.0, "colours": WOOD}, 6.0],
	["HighHouse", Vector2(95.4, 32.4), 270.0, {"style": "house", "shape": "plain", "seed": 47, "bays": 3, "deep": 2, "bay": 2.3, "storeys": 1, "tiles": "grey", "walk_in": true, "base": 0.35, "garden": 0.0, "colours": WOOD}, 15.0],
	["Pavilion", Vector2(69.0, 4.4), 100.0, {"style": "pavilion", "seed": 12, "sides": 6, "tiles": "green", "rich": 0.6, "bay": 2.4, "lit": 0.95}, 26.0],
]
const BARN := [Vector2(75.6, 45.4), 270.0]
## what stands about: [slot, piece, size, where, turned (degrees)]
const THINGS := [
	["backyard", "well", Vector3(1.6, 2.2, 1.6), Vector2(47.9, 19.8), 20.0], ["backyard", "trough", Vector3(2.4, 0.8, 0.8), Vector2(68.4, 39.4), 0.0], ["backyard", "trough", Vector3(2.4, 0.8, 0.8), Vector2(50.8, 18.6), 0.0],
	["backyard", "hay_bales", Vector3(2.0, 1.2, 0.8), Vector2(69.6, 49.6), 24.0], ["backyard", "hay_bales", Vector3(2.0, 1.2, 0.8), Vector2(66.4, 49.0), -14.0], ["backyard", "scratching_post", Vector3(1.0, 1.8, 1.0), Vector2(65.4, 46.6), 0.0],
	["backyard", "washing_line", Vector3(2.8, 2.0, 0.6), Vector2(48.2, 42.6), 64.0], ["backyard", "washing_line", Vector3(2.8, 2.0, 0.6), Vector2(97.6, 36.6), 0.0], ["backyard", "beehives", Vector3(2.2, 1.2, 0.7), Vector2(93.0, 28.8), 0.0],
	["backyard", "roost", Vector3(1.6, 2.0, 1.2), Vector2(55.4, 42.2), 200.0], ["backyard", "mushroom_logs", Vector3(1.8, 0.8, 0.8), Vector2(75.2, 13.6), 30.0],
]
const SCARECROWS := [Vector2(48.6, 33.2), Vector2(93.6, 47.4), Vector2(99.0, 24.0)]
const FLUME := [Vector3(92.5, 31.70, -4.2), Vector3(91.0, 31.0, 0.4), Vector3(89.8, 30.3, 5.8), Vector3(88.8, 29.6, 11.4)]      # (from the end of the ditch, out over the hillside on its trestles)
const ROPE := [Vector3(65.9, 26.01, 0.12), Vector3(64.1, 26.61, -15.95)]        # from the knoll over the gorge

var made := {}

class Shore extends RefCounted:
	func visual_surface_y(x: float, z: float, _samples: PackedVector3Array) -> float: return FARM.ground_y(x, z)



static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, FARM.ground_y(p.x, p.y) + up, p.y)


var _resident:=false
var _building:=false
var _poll:=0.
var _level:Node
var _proxy:Node3D
const VISTA_BATCH=preload("res://scripts/visual/timber_batch.gd")
static func point_near(at:Vector3)->bool:
	return at.is_finite() and at.y>=-42. and at.y<=82. and FARM.BOX.grow(85.).has_point(Vector2(at.x,at.z))
func is_resident()->bool:return _resident
func cold_checkpoint_sites()->Array:return [] if _resident else ["east_terraces","glacier_overlook"]
func prepare(level:Node,interest:Dictionary)->Node3D:
	_level=level
	if interest.is_empty() or Array(interest.get("points",[])).any(func(at):return point_near(at)):return build(level)
	name="FarmTerraces"
	_proxy=_vista();add_child(_proxy)
	return self
func _vista()->Node3D:
	var far:=Node3D.new();far.name="FarmTerracesVista"
	var timbers=VISTA_BATCH.new(32.)
	var material:=StandardMaterial3D.new();material.albedo_color=Color("#cdbb97");material.roughness=.9
	var rows:Array=HOUSES.duplicate(true)
	rows.append(["Barn",BARN[0],BARN[1],{"bays":3,"deep":2,"bay":2.8,"high":3.9,"storeys":1,"tiles":"grey"},FARM.BARN[2]])
	for row:Array in rows:
		var at:=Vector3(row[1].x,row[4]+.06,row[1].y);var plan:Dictionary=row[3];var axis:=Basis(Vector3.UP,deg_to_rad(row[2]))
		var w:float=float(plan.get("bays",2))*float(plan.get("bay",2.4))
		var d:float=float(plan.get("deep",2))*float(plan.get("bay",2.4))
		var floors:int=int(plan.get("storeys",1));var h:float=float(plan.get("high",2.95))
		if row[0]=="Barn":w=8.4;d=6.6
		for i in floors:
			timbers.box(at+Vector3.UP*(h*(float(i)+.5)),Vector3(w,h-.08,d),material,axis)
			timbers.box(at+Vector3.UP*(h*float(i)),Vector3(w+.15,.18,d+.15),Mats.dark_wood(),axis)
		var tile:String=plan.get("tiles","grey")
		var finish:Material
		if tile=="thatch":
			# Same authored BuildingMaker thatch pigment, far silhouette only.
			var thatch:=StandardMaterial3D.new();thatch.albedo_color=Color("a08a5c");thatch.roughness=.95;finish=thatch
		else:finish=Mats.roof(tile)
		var roof:=Architecture.roof(w,d,1.5,.72,.45,finish,Vector2i(5,3))
		roof.position=at+Vector3.UP*h*floors;roof.rotation.y=deg_to_rad(row[2]);far.add_child(roof)
		for mesh in roof.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	timbers.install(far,"FarmVista",false)
	return far
func _process(dt:float)->void:
	if _resident or _building or not is_instance_valid(_proxy):return
	_poll-=dt
	if _poll>0.:return
	_poll=.25
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and point_near(pet.global_position):
			_building=true
			_hydrate.call_deferred(host)
			return
func _hydrate(host:Node)->void:
	if not is_instance_valid(host) or not is_inside_tree():return
	build(_level)
	if is_instance_valid(_proxy):_proxy.queue_free();_proxy=null
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(host) or not is_inside_tree():return
	await load("res://scripts/upper_route_checkpoints.gd").install(host.level,["east_terraces","glacier_overlook"])
	if is_instance_valid(host.folk):host.folk.install_farm_folk(self)
	_building=false

func build(_level: Node, live := true) -> Node3D:
	name = "FarmTerraces"; var land = FARM.land(); var ground: Node3D = land.build() if live else null
	if ground: ground.name = "FarmLand"; add_child(ground)
	for h in HOUSES:
		var o: Dictionary = h[3].duplicate(true); o["place"] = PLACE; o["pieces"] = {"path": "none", "base": "dressed_stone"}.merged(o.get("pieces", {}), true); var b: Node3D = MAKER.make(o); b.name = h[0]; b.position = Vector3(h[1].x, h[4] + 0.06, h[1].y); b.rotation.y = deg_to_rad(h[2]); add_child(b); made[h[0]] = b
	var barn := MAKER.own("the cow folk's barn", {"style": "workshop", "seed": 9, "place": PLACE, "tiles": "grey", "age": 0.5, "colours": WOOD, "finishes": {"cliff": Color(0.52, 0.52, 0.50), "flag": Color(0.60, 0.58, 0.54)}}, _barn, 110.0); barn.name = "Barn"; barn.position = Vector3(BARN[0].x, FARM.BARN[2] + 0.04, BARN[0].y); barn.rotation.y = deg_to_rad(BARN[1]); add_child(barn); made["Barn"] = barn
	for t in THINGS: var it := MAKER.piece(t[0], t[1], t[2], {"style": "house", "seed": 5, "place": PLACE}, 50.0); it.position = on(t[3], -0.02); it.rotation.y = deg_to_rad(t[4]); add_child(it)
	for q in SCARECROWS: var it := MAKER.piece("backyard", "scarecrow", Vector3(1.2, 2.0, 0.6), {"style": "house", "seed": 6, "place": PLACE}, 60.0); it.position = on(q, -0.02); it.rotation.y = -1.1; add_child(it)
	var cart := MAKER.own("hay cart", {"style": "workshop", "seed": 4, "place": PLACE, "colours": WOOD}, _cart, 70.0); cart.name = "HayCart"; cart.position = on(Vector2(66.8, 40.6), 0.0); cart.rotation.y = 0.5; add_child(cart)
	var stack := MAKER.own("haystack", {"style": "workshop", "seed": 2, "place": PLACE}, _haystack, 90.0); stack.name = "Haystack"; stack.position = on(Vector2(67.4, 46.4) + Vector2(1.6, 0.4), -0.05); add_child(stack); made["Haystack"] = stack
	for q in [Vector2(97.6, 41.0), Vector2(57.6, 50.0)]: var small := MAKER.own("haystack", {"style": "workshop", "seed": 2, "place": PLACE}, _haystack, 90.0); small.position = on(q, -0.05); small.scale = Vector3.ONE * 0.8; add_child(small)
	_flume(); _bridge(); _knoll_stairs(land); _fences(); _gate(); _bell()
	if live: load("res://scripts/tarn_shore_life.gd").add_to(self, Shore.new(), PackedVector3Array(), Vector3(102.1, FARM.LAKE, -21.6), Vector2(12.0, 12.0), Vector3(FARM.LOOKOUT[0].x, FARM.LOOKOUT[2], FARM.LOOKOUT[0].y))      # the penguin that lives by the lake
	load("res://scripts/world/farm_fields.gd").build(self, land)
	_resident=true
	return self


# ------------------------------------------------------------------ the barn

## Stone to knee height, a timber frame with boards, an open front with a hay porch beside it, a loft, and a big tiled roof. It faces +z.
static func _barn(s, r: RandomNumberGenerator, look, p) -> void:
	const W := 8.4; const D := 6.6; const H := 3.9; const SILL := 0.75; const GATE := 1.75
	s.floor_y = 0.12; s.stand(Vector3(W + 0.7, 0.55, D + 0.7), Vector3(0, -0.43, 0), "flag"); s.solid(Vector3(W + 0.7, 0.5, D + 0.7), Vector3(0, -0.13, 0)); s.ramp(Vector3(0, -0.1, D * 0.5 + 1.3), Vector3(0, 0.12, D * 0.5 + 0.3), 4.6); s.beam(Vector3(0, -0.13, D * 0.5 + 1.2), Vector3(0, 0.05, D * 0.5 + 0.3), 3.6, 0.10, "wood")
	s.box(Vector3(W, 0.03, D), Vector3(0, 0.125, 0), "straw")
	var xs := [-W * 0.5, -GATE, GATE, W * 0.5]; var zs := [-D * 0.5, 0.0, D * 0.5]
	for x in xs: for z in zs:
		if absf(x) < W * 0.4 and z == 0.0: continue
		s.stand(Vector3(0.30, H, 0.30), Vector3(x, 0.12, z), "post"); s.stand(Vector3(0.44, 0.22, 0.44), Vector3(x, 0.05, z), "quoin"); s.solid(Vector3(0.32, H, 0.32), Vector3(x, H * 0.5, z))
	for z in zs: s.beam(Vector3(-W * 0.5 - 0.35, H, z), Vector3(W * 0.5 + 0.35, H, z), 0.26, 0.30, "post")
	for x in xs: s.beam(Vector3(x, H - 0.02, -D * 0.5 - 0.3), Vector3(x, H - 0.02, D * 0.5 + 0.3), 0.24, 0.26, "post")
	var walls := [[Vector3(-W * 0.5, 0, D * 0.5), Vector3(-GATE, 0, D * 0.5)], [Vector3(GATE, 0, D * 0.5), Vector3(W * 0.5, 0, D * 0.5)], [Vector3(W * 0.5, 0, D * 0.5), Vector3(W * 0.5, 0, -D * 0.5)], [Vector3(W * 0.5, 0, -D * 0.5), Vector3(-W * 0.5, 0, -D * 0.5)], [Vector3(-W * 0.5, 0, -D * 0.5), Vector3(-W * 0.5, 0, D * 0.5)]]
	for w in walls:
		var a: Vector3 = w[0]; var b: Vector3 = w[1]; var way := (b - a).normalized(); var long := a.distance_to(b); var out := Vector3(-way.z, 0, way.x) * -1.0; var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP)); var mid := (a + b) * 0.5
		_hard(s, Vector3(long, H, 0.24), Transform3D(turn, mid + Vector3.UP * H * 0.5))
		var y := 0.10                                                              # field stones to the sill
		while y < SILL + 0.05:
			var tall := r.randf_range(0.20, 0.30); var far := 0.0
			while far < long - 0.05: var big := minf(r.randf_range(0.34, 0.8), long - far); s.another(); s.box(Vector3(big - 0.03, tall - 0.025, r.randf_range(0.36, 0.44)), mid + way * (far + big * 0.5 - long * 0.5) + Vector3.UP * (y + tall * 0.5), ["cliff", "flag", "quoin"][r.randi() % 3], turn); far += big
			y += tall
		s.box(Vector3(long, 0.14, 0.46), mid + Vector3.UP * (y + 0.05), "wood", turn); y += 0.12
		var n := 1 if s.low else int(long / 0.27); var each := long / n             # boards above, a gap here and there
		for k in n: s.another(); s.box(Vector3(each - (0.0 if s.low else r.randf_range(0.012, 0.03)), H - y - 0.12, 0.05), mid + way * ((k + 0.5) * each - long * 0.5) + Vector3.UP * (y + (H - y - 0.12) * 0.5) + out * r.randf_range(0.0, 0.02), "bark" if r.randf() < 0.3 else "wood", turn)
		for h in [y + 0.45, H - 0.55]: s.box(Vector3(long, 0.16, 0.07), mid + Vector3.UP * h + out * 0.06, "post", turn)
	for k in [-1.0, 1.0]:                                                           # the two halves of the door, slid open
		var x: float = k * (GATE + 1.02); s.box(Vector3(1.75, H - 0.75, 0.09), Vector3(x, 0.2 + (H - 0.75) * 0.5, D * 0.5 + 0.21), "door")
		for h in [0.5, 1.75, 3.0]: s.box(Vector3(1.75, 0.17, 0.06), Vector3(x, h, D * 0.5 + 0.28), "post")
		s.beam(Vector3(x - k * 0.75, 0.6, D * 0.5 + 0.30), Vector3(x + k * 0.75, 1.68, D * 0.5 + 0.30), 0.14, 0.05, "post"); s.beam(Vector3(x - k * 0.75, 1.85, D * 0.5 + 0.30), Vector3(x + k * 0.75, 2.92, D * 0.5 + 0.30), 0.14, 0.05, "post")
	s.box(Vector3(W * 0.96, 0.08, 0.10), Vector3(0, H - 0.42, D * 0.5 + 0.24), "bronze")
	# inside: a loft at the back with hay hanging over it, two stalls, a rack of milk
	s.box(Vector3(W - 0.3, 0.12, D * 0.46), Vector3(0, 2.55, -D * 0.26), "floor"); s.solid(Vector3(W - 0.3, 0.12, D * 0.46), Vector3(0, 2.55, -D * 0.26)); s.box(Vector3(W - 0.3, 0.2, 0.14), Vector3(0, 2.52, -D * 0.03), "post")
	s.soft(2.6, 3.7)
	for k in 5: var at := Vector3((k - 2) * 1.55, 2.6, -D * 0.27 + r.randf_range(-0.3, 0.2)); var big := r.randf_range(0.85, 1.1); s.turned(PackedVector2Array([Vector2(0.95, 0), Vector2(1.0, 0.22), Vector2(0.86, 0.55), Vector2(0.55, 0.85), Vector2(0.2, 1.0), Vector2(0, 1.03)]), at, "hay", 14); PIECES._hay(s, at + Vector3(0, 0.55, 0), 1.7 * big, r, 60); PIECES._hay(s, at + Vector3(0, 0.05, 1.0), 1.5, r, 34)
	s.firm(); s.springy(Vector3(W - 0.8, 0.8, 1.8), Vector3(0, 3.05, -D * 0.27), 0.5, "hay", Color("c79c48"))
	for x in [-2.7, 2.7]:
		s.box(Vector3(0.10, 1.05, 2.3), Vector3(x * 0.55, 0.68, -D * 0.29), "wood"); s.solid(Vector3(0.12, 1.1, 2.3), Vector3(x * 0.55, 0.68, -D * 0.29)); s.box(Vector3(1.9, 0.42, 0.5), Vector3(x * 1.05, 0.33, -D * 0.42), "wood"); PIECES._hay(s, Vector3(x * 1.05, 0.56, -D * 0.42), 1.6, r, 40)
	for k in 6: PIECES._hay(s, Vector3(r.randf_range(-3.2, 3.2), 0.17, r.randf_range(-2.6, 3.0)), 1.0, r, 14)
	for x in [-1.9, 1.9]: s.lamp(Vector3(x, 2.9, D * 0.5 + 0.75));
	# the hay porch on its left: a lean-to with bales under it
	var px := -W * 0.5; s.slab(PackedVector2Array([Vector2(px - 3.0, -1.6), Vector2(px - 0.1, -1.6), Vector2(px - 0.1, 2.9), Vector2(px - 3.0, 2.9)]), -0.4, 0.06, "flag")
	for z in [-1.4, 0.7, 2.75]: s.stand(Vector3(0.2, 2.35, 0.2), Vector3(px - 2.8, 0.0, z), "post"); s.solid(Vector3(0.24, 2.3, 0.24), Vector3(px - 2.8, 1.15, z)); s.beam(Vector3(px - 2.8, 2.35, z), Vector3(px, 3.35, z), 0.15, 0.18, "post"); s.beam(Vector3(px - 2.8, 1.75, z), Vector3(px - 2.1, 2.55, z), 0.10, 0.10, "post")
	s.beam(Vector3(px - 2.8, 2.38, -1.7), Vector3(px - 2.8, 2.38, 3.05), 0.18, 0.18, "post")
	MAKER._slope(s, Vector3(px - 3.4, 2.32, 3.4), Vector3(px - 3.4, 2.32, -2.05), Vector3(px + 0.05, 3.60, -2.05), Vector3(px + 0.05, 3.60, 3.4), 0.0, Vector2.ONE, 6)
	for q in [[-1.0, 0.06, -0.8, 0.1], [-2.0, 0.06, -0.7, -0.1], [-1.5, 0.52, -0.75, 0.2], [-1.0, 0.06, 0.1, 1.5]]:
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.UP, q[3]), Vector3(px + q[0], q[1], q[2])); s.stand(Vector3(0.98, 0.46, 0.56), Vector3.ZERO, "hay"); PIECES._hay(s, Vector3(0, 0.44, 0), 0.9, r, 26); PIECES._hay(s, Vector3(0, 0.14, 0.27), 0.9, r, 20)
		for x in [-0.24, 0.24]: s.box(Vector3(0.025, 0.475, 0.575), Vector3(x, 0.23, 0), "red_paint")
		s.springy(Vector3(1.0, 0.5, 0.6), Vector3(0, 0.3, 0), 0.55, "hay", Color("c79c48")); s.solid(Vector3(0.96, 0.44, 0.54), Vector3(0, 0.23, 0)); s.at = was
	# the roof, and a beam with a hook over the loft's hatch
	MAKER._gable(s, W + 0.2, D + 0.2, H + 0.14, 2.5, 0.75, 0.30)
	for k in [-1.0, 1.0]:                                                           # the ends under it, boarded, with a round hole for whoever roosts
		var tri := [Vector3(k * W * 0.5, H + 0.1, -D * 0.5), Vector3(k * W * 0.5, H + 0.1, D * 0.5), Vector3(k * W * 0.5, H + 2.45, 0)]
		if k > 0.0: s.tri(tri[1], tri[0], tri[2], "wood"); s.tri(tri[0], tri[1], tri[2], "wood")
		else: s.tri(tri[0], tri[1], tri[2], "wood"); s.tri(tri[1], tri[0], tri[2], "wood")
		for z in [-1.7, 0.0, 1.7]: s.beam(Vector3(k * (W * 0.5 + 0.03), H + 0.1, z), Vector3(k * (W * 0.5 + 0.03), H + 2.4 - absf(z) * 0.72, z), 0.14, 0.10, "post")
		s.beam(Vector3(k * (W * 0.5 + 0.03), H + 1.05, -1.75), Vector3(k * (W * 0.5 + 0.03), H + 1.05, 1.75), 0.10, 0.14, "post")
	s.socket("loft", Vector3(0, 3.6, -D * 0.27)); s.socket("door", Vector3(0, 0.12, D * 0.5 + 0.6))
	for q in [[-0.4, 0.0], [0.0, 0.18], [0.42, -0.05]]: _churn(s, Vector3(W * 0.5 - 0.75 + q[0], 0.12, D * 0.5 - 0.8 + q[1]))


static func _hard(s, size: Vector3, place: Transform3D) -> void: var was: Transform3D = s.at; s.at = was * place; s.solid(size, Vector3.ZERO); s.at = was


static func _churn(s, foot: Vector3) -> void:
	s.turned(PackedVector2Array([Vector2(0.17, 0), Vector2(0.185, 0.02), Vector2(0.185, 0.44), Vector2(0.17, 0.50), Vector2(0.11, 0.60), Vector2(0.105, 0.68), Vector2(0.135, 0.70), Vector2(0.135, 0.73), Vector2(0.05, 0.76), Vector2(0, 0.76)]), foot, "bronze", 14)
	if s.low: return
	for k in [-1.0, 1.0]: s.tube(PackedVector3Array([foot + Vector3(k * 0.15, 0.53, 0), foot + Vector3(k * 0.24, 0.55, 0), foot + Vector3(k * 0.23, 0.44, 0), foot + Vector3(k * 0.18, 0.42, 0)]), 0.014, "bronze", 5)


# ------------------------------------------------------------------ hay

static func _haystack(s, r: RandomNumberGenerator, _look, _p) -> void:
	var out := []; for q in [[1.30, 0.0], [1.42, 0.30], [1.40, 0.75], [1.22, 1.20], [0.92, 1.62], [0.55, 1.95], [0.20, 2.14], [0.0, 2.18]]: out.append(Vector2(q[0], q[1]))
	s.soft(0.2, 2.2); s.turned(PackedVector2Array(out), Vector3.ZERO, "hay", 12 if s.low else 26); s.post(Vector3(0, 1.9, 0), 0.75, 0.035, "wood", 6)
	for k in (16 if s.low else 420):
		var a := r.randf() * TAU; var h := r.randf_range(0.02, 0.98); var i := clampi(int(h * 7), 0, 6); var q: Vector2 = out[i].lerp(out[i + 1], h * 7 - i); var at := Vector3(sin(a) * q.x, q.y, cos(a) * q.x); var way := Vector3(sin(a), 0, cos(a))
		s.leaf(at - way * 0.02, at + way * r.randf_range(0.05, 0.16) + Vector3(cos(a) * r.randf_range(-0.12, 0.12), -r.randf_range(0.10, 0.30), -sin(a) * r.randf_range(-0.12, 0.12)), 0.03 if not s.low else 0.1, "straw")
	for k in 5: var a := TAU * k / 5.0; PIECES._hay(s, Vector3(sin(a) * 1.5, 0.08, cos(a) * 1.5), 1.1, r, 22)
	s.firm(); s.springy(Vector3(1.5, 0.7, 1.5), Vector3(0, 1.75, 0), 0.62, "hay", Color("c79c48")); s.solid(Vector3(1.9, 1.7, 1.9), Vector3(0, 0.80, 0)); s.socket("snorer", Vector3(0, 0.35, 1.15))


static func _cart(s, r: RandomNumberGenerator, _look, _p) -> void:
	const AXLE := 0.62
	for k in [-1.0, 1.0]:
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(k * 0.86, AXLE, 0))
		s.turned(PackedVector2Array([Vector2(0.52, -0.05), Vector2(0.62, -0.05), Vector2(0.62, 0.05), Vector2(0.52, 0.05), Vector2(0.52, -0.05)]), Vector3.ZERO, "wood", 24); s.turned(PackedVector2Array([Vector2(0.622, -0.052), Vector2(0.634, -0.04), Vector2(0.634, 0.04), Vector2(0.622, 0.052)]), Vector3.ZERO, "dark", 24)
		s.turned(PackedVector2Array([Vector2(0, -0.11), Vector2(0.10, -0.11), Vector2(0.12, 0.0), Vector2(0.10, 0.11), Vector2(0, 0.11)]), Vector3.ZERO, "post", 12)
		for i in 8: var a := TAU * i / 8.0; s.beam(Vector3(sin(a) * 0.08, 0, cos(a) * 0.08), Vector3(sin(a) * 0.54, 0, cos(a) * 0.54), 0.06, 0.045, "wood")
		s.at = was
	s.beam(Vector3(-0.9, AXLE, 0), Vector3(0.9, AXLE, 0), 0.10, 0.10, "post")
	for x in [-0.55, 0.55]: s.beam(Vector3(x, 0.78, -1.25), Vector3(x * 0.86, 0.70, 2.7), 0.09, 0.11, "post")
	for k in 5: s.another(); s.box(Vector3(0.28, 0.05, 2.35), Vector3((k - 2) * 0.29, 0.86, 0), "wood")
	for k in [-1.0, 1.0]: for h in [1.02, 1.24]: s.another(); s.box(Vector3(0.045, 0.17, 2.4), Vector3(k * 0.74, h, 0), "wood")
	for k in [-1.0, 1.0]: for z in [-1.1, 0.0, 1.1]: s.stand(Vector3(0.07, 0.55, 0.07), Vector3(k * 0.77, 0.84, z), "post")
	for h in [1.02, 1.24]: s.box(Vector3(1.48, 0.17, 0.045), Vector3(0, h, -1.18), "wood")
	s.beam(Vector3(-0.62, 0.72, 2.6), Vector3(0.62, 0.72, 2.6), 0.08, 0.08, "post"); s.stand(Vector3(0.08, 0.72, 0.08), Vector3(0, 0.0, 2.35), "post")
	s.soft(0.9, 1.9); s.egg(Vector3(0, 1.18, -0.05), Vector3(0.70, 0.52, 1.10), "hay", Basis.IDENTITY, 14, 8); PIECES._hay(s, Vector3(0, 1.66, 0), 1.0, r, 60)
	for k in 5: PIECES._hay(s, Vector3(r.randf_range(-0.6, 0.6), 1.32, (k - 2) * 0.45), 1.1, r, 34)
	s.firm(); s.springy(Vector3(1.4, 0.6, 2.1), Vector3(0, 1.5, 0), 0.6, "hay", Color("c79c48")); s.solid(Vector3(1.75, 1.0, 2.4), Vector3(0, 0.75, 0))


# ------------------------------------------------------------------ the flume, the bridge, the fences

func _flume() -> void:
	var pts := PackedVector3Array(); for q in FLUME: pts.append(q)
	var mid: Vector3 = pts[pts.size() / 2]; for q in pts: mid.y = minf(mid.y, FARM.ground_y(q.x, q.z) - 2.0)      # (its nought has to be at its feet: what's lower than that is painted as earth)
	var line := PackedVector3Array(); for i in pts.size() - 1: for k in 6: line.append(pts[i].lerp(pts[i + 1], k / 6.0) - mid)
	line.append(pts[-1] - mid); var feet := []; for i in range(1, line.size(), 4):
		var out := (line[mini(i + 1, line.size() - 1)] - line[i - 1]).cross(Vector3.UP).normalized(); var deep := [1.0, 1.0]      # (each leg goes down to its own bit of hillside, however much lower that is than the other's)
		for n in 6: for k in 2: var p: Vector3 = line[i] + mid + out * (k * 2 - 1) * (0.6 + deep[k] * 0.165); deep[k] = lerpf(deep[k], maxf(line[i].y + mid.y - FARM.ground_y(p.x, p.z), 0.0), 0.8)
		feet.append([line[i], out, deep])
	var it := MAKER.own("the flume", {"style": "workshop", "seed": 3, "place": PLACE, "moss": 0.45, "colours": WOOD}, _trough.bind(line, feet), 120.0); it.name = "Flume"; it.position = mid; add_child(it); made["Flume"] = it
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var gone := 0.0
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized(); var side := way.cross(Vector3.UP).normalized(); if i > 0: gone += line[i].distance_to(line[i - 1])
		for k in 3: st.set_color(Color(0.7, 0.35, 0.3 if k != 1 else 0.1, 0.4)); st.set_uv(Vector2((k - 1) * 0.55, gone)); st.set_normal(side.cross(way)); st.add_vertex(line[i] + side * (k - 1) * 0.56 + Vector3.UP * 0.20)
	for i in line.size() - 1: for k in 2: var a := i * 3 + k; for t in [a, a + 1, a + 3, a + 1, a + 4, a + 3]: st.add_index(t)
	var water: MeshInstance3D = load("res://scripts/land/features/water.gd")._node(st.commit(), "FlumeWater", 0.3); water.position = mid; add_child(water)
	var end: Vector3 = pts[-1]; var way := (pts[-1] - pts[-2]); way.y = 0.0; way = way.normalized(); var foot := FARM.ground_y(end.x + way.x, end.z + way.z) + 0.4
	var fall = load("res://scripts/land/long_fall.gd").make(end + Vector3.UP * 0.18, foot, Vector2(way.x, way.z), 1.1); if fall: add_child(fall)


## Planks in a trough, on trestles. You can walk in it; it's wet, and it goes down.
static func _trough(s, r: RandomNumberGenerator, _look, _p, line: PackedVector3Array, feet: Array) -> void:
	for i in line.size() - 1:
		var a := line[i]; var b := line[i + 1]; var way := (b - a).normalized(); var side := way.cross(Vector3.UP).normalized(); var up := side.cross(way); var long := a.distance_to(b) + 0.05; var mid := (a + b) * 0.5; var turn := Basis(side, up, -way)
		for k in 3: s.another(); s.box(Vector3(0.42, 0.07, long), mid + side * (k - 1) * 0.43, "wood", turn)
		for k in [-1.0, 1.0]: s.another(); s.box(Vector3(0.07, 0.46, long), mid + side * k * 0.68 + up * 0.20, "bark" if r.randf() < 0.4 else "wood", turn)
		_hard(s, Vector3(1.4, 0.12, long), Transform3D(turn, mid - up * 0.02)); for k in [-1.0, 1.0]: _hard(s, Vector3(0.09, 0.46, long), Transform3D(turn, mid + side * k * 0.70 + up * 0.20))
		if i % 3 == 0: s.box(Vector3(1.62, 0.10, 0.12), a - up * 0.09, "post", turn); for k in [-1.0, 1.0]: s.box(Vector3(0.10, 0.62, 0.11), a + side * k * 0.78 + up * 0.14, "post", turn)
	for f in feet:
		var top: Vector3 = f[0]; var side: Vector3 = f[1]; var deep: Array = f[2]; var short: float = minf(deep[0], deep[1]); var long_: float = maxf(deep[0], deep[1]); var far := 1.0 if deep[1] > deep[0] else -1.0
		if long_ < 0.4: continue
		var leg := func(k: float, down: float) -> Vector3: return top + side * k * (0.52 + down * 0.165) + Vector3.DOWN * (0.12 + down)
		for k: float in [-1.0, 1.0]:
			var foot: Vector3 = leg.call(k, deep[0 if k < 0.0 else 1] + 0.75); s.beam(foot, leg.call(k, 0.0), 0.18, 0.18, "post")
			s.hull(PackedVector3Array([foot + Vector3(0.1, 0, 0.1), foot - Vector3(0.1, 0, 0.1), foot + Vector3(0.1, 0, -0.1), foot + Vector3(-0.1, 0, 0.1), top + side * k * 0.52 + Vector3(0.1, 0, 0.1), top + side * k * 0.52 - Vector3(0.1, 0, 0.1)]))
			var flat: Vector3 = leg.call(k, deep[0 if k < 0.0 else 1]); s.box(Vector3(0.66, 1.5, 0.6), flat + Vector3.DOWN * 0.62, "cliff", Basis(Vector3.UP, r.randf_range(-0.3, 0.3)))      # (on a block of stone let into the slope, or it'd rot)
		if short > 1.0:                                                            # cross-braced, a tier for every couple of metres, as far down as both legs go
			var tiers := maxi(1, roundi(short / 2.4)); var tall := (short - 0.35) / tiers
			for q in tiers:
				var u := q * tall + 0.15; var d := (q + 1) * tall - 0.05; var flip := 1.0 if q % 2 == 0 else -1.0
				s.beam(leg.call(-1.0, d), leg.call(1.0, d), 0.12, 0.12, "post"); s.beam(leg.call(-flip, d), leg.call(flip, u), 0.09, 0.09, "post"); if not s.low: s.beam(leg.call(flip, d), leg.call(-flip, u), 0.08, 0.08, "bark")
		if long_ - short > 1.0: s.beam(leg.call(-far, maxf(short - 0.25, 0.1)), leg.call(far, long_ - 0.45), 0.11, 0.11, "post")      # (and the longer one's propped against the shorter one's foot)


func _bridge() -> void:
	var b = load("res://scripts/props/rope_bridge.gd").new().build(ROPE[0], ROPE[1], 1.1, true); b.name = "GorgeBridge"; add_child(b); made["Bridge"] = b


## The pavilion approach is authored as a stair road, but its bare wayside
## option deliberately disables generic roadside dressing (including steps).
## Install the same native stone stair builder here on the live, exact grade;
## no edit to the certified terrain or road plan is needed. Worn local stone,
## low risers and two continuous timber rails replace the exposed steep track.
func _knoll_stairs(land) -> Node3D:
	var road: Dictionary = {}
	for candidate: Dictionary in land.roads:
		if candidate.kind == "stairs" and candidate.line.at[0].distance_to(Vector2(76.0, 9.0)) < 0.5:
			road = candidate
			break
	if road.is_empty():
		return null
	var stair := Node3D.new(); stair.name = "PavilionStoneStair"; add_child(stair)
	var line = road.line
	load("res://scripts/land/wayside.gd")._steps(land, stair, road, 0, line.at.size() - 1)
	# Unlike the old pitched fence modules, these timber posts stand upright
	# in the actual verge. Each beam shares the previous post endpoint, with
	# one solid side guard and two continuous handrail heights per span.
	var rail := StaticBody3D.new(); rail.name = "PavilionStairRail"; stair.add_child(rail)
	var wood := Mats.dark_wood()
	for side: float in [-1.0, 1.0]:
		var points: Array[Vector3] = []
		for k in line.at.size():
			var p: Vector2 = line.at[k] + side * line.way(k).orthogonal() * (float(road.half) + 0.04)
			var floor_y: float = land.height(p.x, p.y)
			var top := maxf(floor_y + 0.98, line.y[k] + 1.23)
			var bottom := minf(floor_y, line.y[k]) - 0.19
			var hand := Vector3(p.x, top, p.y)
			points.append(hand)
			var post := Architecture._box(rail, Vector3(0.17, top - bottom, 0.17), Vector3(p.x, (top + bottom) * 0.5, p.y), wood)
			post.name = "UprightPost"; post.set_meta("foot", bottom)
		for k in points.size() - 1:
			var a := points[k]; var b := points[k + 1]
			for drop: float in [0.04, 0.46]:
				var beam := Architecture._box(rail, Vector3(0.12, a.distance_to(b) + 0.06, 0.12), a.lerp(b, 0.5) - Vector3.UP * drop, wood)
				beam.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
			# A vertical guard follows the grade, so no tilted collider intrudes
			# into the 2.4m clear walking width. Overlapping spans close the ends.
			var run := Vector3(b.x-a.x, 0, b.z-a.z).normalized()
			var shape := BoxShape3D.new(); shape.size = Vector3(0.15, 1.05 + absf(b.y-a.y), Vector2(a.x-b.x, a.z-b.z).length() + 0.10)
			var hard := CollisionShape3D.new(); hard.shape = shape
			hard.transform = Transform3D(Basis(Vector3.UP.cross(run), Vector3.UP, run), a.lerp(b, 0.5) - Vector3.UP * 0.55)
			rail.add_child(hard)
	return stair


func _fences() -> void:
	var line := func(pts: Array, gate := "") -> void:
		var path := PackedVector3Array(); for p in pts: path.append(on(p, -0.02))
		MAKER.fence(self, path, "rails", gate, 1.05, {"style": "house", "seed": 8, "place": PLACE, "colours": WOOD})
	line.call([Vector2(46.8, 24.6), Vector2(46.9, 18.2)])
	line.call([Vector2(64.5, 45.0), Vector2(64.5, 50.5), Vector2(70.4, 50.5)]); line.call([Vector2(71.0, 38.3), Vector2(76.4, 38.3)])
	line.call([Vector2(73.0, 11.0), Vector2(73.0, 14.4), Vector2(79.0, 14.4)]); line.call([Vector2(99.0, 28.4), Vector2(99.0, 32.6), Vector2(99.0, 36.8)])


## "Where the lane comes up from town.": two posts, a beam with horns on, and the sign.
func _gate() -> void:
	var at := on(Vector2(44.6, 27.1), 0.0); var it := MAKER.own("the farm's gate", {"style": "house", "seed": 7, "place": PLACE, "colours": WOOD, "name": "THE TERRACES"}, _signpost, 70.0); it.name = "FarmGate"; it.position = at; it.rotation.y = -PI * 0.5 - 0.12; add_child(it)
	var words := Label3D.new(); words.text = "THE TERRACES\nMILK · HAY · OPINIONS"; words.font_size = 56; words.pixel_size = 0.0042; words.outline_size = 0; words.modulate = Color("f0dfb8"); words.position = Vector3(0, 2.62, 0.075); words.visibility_range_end = 40.0; it.add_child(words); var back := words.duplicate(); back.rotation.y = PI; back.position.z = -0.075; it.add_child(back)


static func _signpost(s, _r: RandomNumberGenerator, _look, _p) -> void:
	for k in [-1.0, 1.0]: s.stand(Vector3(0.24, 3.5, 0.24), Vector3(k * 2.1, -0.4, 0), "post"); s.solid(Vector3(0.26, 3.2, 0.26), Vector3(k * 2.1, 1.5, 0)); s.stand(Vector3(0.5, 0.42, 0.5), Vector3(k * 2.1, -0.15, 0), "quoin"); s.beam(Vector3(k * 2.1, 2.5, 0), Vector3(k * 1.5, 3.02, 0), 0.12, 0.12, "post")
	s.beam(Vector3(-2.7, 3.12, 0), Vector3(2.7, 3.12, 0), 0.22, 0.26, "post"); PIECES._little_roof(s, 5.6, 0.9, 3.26)
	s.hang(3.0, 0.10, 0.05); for x in [-1.0, 1.0]: s.box(Vector3(0.03, 0.18, 0.03), Vector3(x, 2.95, 0), "straw")
	s.box(Vector3(2.5, 0.62, 0.10), Vector3(0, 2.60, 0), "door"); for h in [2.30, 2.90]: s.box(Vector3(2.62, 0.07, 0.13), Vector3(0, h, 0), "post")
	s.unhang()
	for k in [-1.0, 1.0]:                                                           # horns, on either end
		s.tube(PackedVector3Array([Vector3(k * 2.68, 3.13, 0), Vector3(k * 2.95, 3.16, 0), Vector3(k * 3.12, 3.32, 0.02), Vector3(k * 3.14, 3.56, 0.05)]), PackedFloat32Array([0.10, 0.085, 0.055, 0.012]), "cream", 9)


## The dinner bell: a cowbell, for somebody very large, on a post. Ring it and see who comes (farm_folk.gd).
func _bell() -> void:
	var b = load("res://scripts/props/great_bell.gd").new().build(on(Vector2(65.8, 39.0), 0.0), {"name": "DinnerBell", "note": 1.72, "turn": 0.5, "frame": ["dinner bell's post", _bell_post], "bronze": ["dinner bell", _cowbell], "order": {"style": "workshop", "seed": 3, "place": PLACE, "colours": WOOD}}); b.scale = Vector3.ONE * 0.66; add_child(b); made["Bell"] = b


static func _bell_post(s, _r: RandomNumberGenerator, _look, _p) -> void:
	const X := -1.30; const Y := 3.02                                                # (the bell hangs from 2.86)
	s.stand(Vector3(0.36, Y + 0.95, 0.36), Vector3(X, -0.5, 0), "post"); s.solid(Vector3(0.40, Y + 0.4, 0.40), Vector3(X, Y * 0.5, 0))
	for k in 5: var a := TAU * k / 5.0 + 0.3; s.another(); s.egg(Vector3(X + sin(a) * 0.42, 0.06, cos(a) * 0.42), Vector3(0.27, 0.20, 0.22), "cliff", Basis(Vector3.UP, a), 7, 5)
	s.beam(Vector3(X - 0.45, Y, 0), Vector3(0.62, Y, 0), 0.26, 0.30, "post"); s.beam(Vector3(X + 0.05, Y - 1.15, 0), Vector3(-0.32, Y - 0.10, 0), 0.17, 0.17, "post"); s.solid(Vector3(2.4, 0.32, 0.30), Vector3(-0.55, Y, 0))
	s.tube(PackedVector3Array([Vector3(-0.09, Y + 0.18, 0), Vector3(-0.17, Y, 0), Vector3(-0.10, Y - 0.19, 0), Vector3(0, Y - 0.24, 0), Vector3(0.10, Y - 0.19, 0), Vector3(0.17, Y, 0), Vector3(0.09, Y + 0.18, 0), Vector3(-0.09, Y + 0.18, 0)]), 0.035, "dark", 7)
	for q in [[0.0, 0.0], [0.05, 0.6], [-0.05, 1.2]]: s.tube(PackedVector3Array([Vector3(X - 0.22, Y - 0.08 - q[1] * 0.12, q[0]), Vector3(X, Y - 0.08 - q[1] * 0.12, 0.22), Vector3(X + 0.22, Y - 0.08 - q[1] * 0.12, q[0]), Vector3(X, Y - 0.08 - q[1] * 0.12, -0.22), Vector3(X - 0.22, Y - 0.08 - q[1] * 0.12, q[0])]), 0.026, "straw", 6)
	var was: Transform3D = s.at; s.at = was * Transform3D(Basis.IDENTITY, Vector3(-0.42, 0, 0)); PIECES._little_roof(s, 2.9, 1.3, Y + 0.42); s.at = was


## Folded out of sheet bronze, wide one way and narrow the other, with a riveted seam down either side.
static func _cowbell(s, _r: RandomNumberGenerator, _look, _p) -> void:
	const FLAT := Vector3(1.0, 1.0, 0.66); var was: Transform3D = s.at; s.at = was * Transform3D(Basis.from_scale(FLAT), Vector3.ZERO)
	s.turned(PackedVector2Array([Vector2(0.0, -0.26), Vector2(0.26, -0.27), Vector2(0.36, -0.31), Vector2(0.41, -0.40), Vector2(0.56, -1.30), Vector2(0.62, -1.62), Vector2(0.655, -1.72), Vector2(0.625, -1.735), Vector2(0.585, -1.63), Vector2(0.525, -1.30), Vector2(0.37, -0.42), Vector2(0.0, -0.34)]), Vector3.ZERO, "bronze", 14 if s.low else 34)
	for y in [-0.62, -1.47]: var w: float = remap(y, -0.40, -1.62, 0.415, 0.625); s.turned(PackedVector2Array([Vector2(w - 0.02, y + 0.045), Vector2(w + 0.016, y + 0.035), Vector2(w + 0.016, y - 0.035), Vector2(w - 0.005, y - 0.045)]), Vector3.ZERO, "gold", 14 if s.low else 34)
	s.at = was; s.tube(PackedVector3Array([Vector3(-0.20, -0.30, 0), Vector3(-0.21, -0.10, 0), Vector3(-0.12, 0.02, 0), Vector3(0.12, 0.02, 0), Vector3(0.21, -0.10, 0), Vector3(0.20, -0.30, 0)]), 0.045, "bronze", 6 if s.low else 10)
	if s.low: return
	for k in [-1.0, 1.0]:
		s.beam(Vector3(k * 0.425, -0.42, 0), Vector3(k * 0.632, -1.64, 0), 0.05, 0.13, "bronze")
		for i in 6: var t := (i + 0.5) / 6.0; s.egg(Vector3(k * lerpf(0.452, 0.655, t), lerpf(-0.42, -1.64, t), 0), Vector3(0.024, 0.030, 0.030), "gold", Basis.IDENTITY, 7, 5)
