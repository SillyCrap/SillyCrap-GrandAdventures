extends Node3D
## Cloud Dock's floating harbour (docs/cloud-dock.md): two mountains that lost their footing, tied to the shore by a bridge, with a harbour on top. The whole of it rises and
## falls 4.4 metres every 24 seconds, and so does whoever's standing on it. The passengers' dolphin comes to the far one; freight goes from both.
##
## The rock is tools/land/sculpt_sky_harbour.py's, in the world's metres, for when it's half way up. Its ground is kept as numbers too, and made into a land like any other (ground()),
## so there are footprints in the snow, drifts that give way, trees that swing and drop theirs. What stands on it is harbour_place.gd, who's about harbour_folk.gd.
##
## Everything on it hangs from [island], so it goes up and down with it. Nested StaticBody3Ds are told how fast they're going (_carry), or you'd fall through the planks on the way up.

const AT := "res://assets/models/sky_harbour/"
const PLACE := {"rock": 0.7, "snow": 0.45, "green": 0.4, "cold": 0.4, "wind": 0.8, "wet": 0.1}
const TIE := Vector3(147.10, 33.333, -72.12)                             # the end of the quay
const SADDLE := Vector3(297.0, 37.31, -108.4)
const LANDING := Vector3(297.0, 37.31, -102.4)
const FREIGHT := [Vector3(206.0, 34.62, -99.4), Vector3(352.0, 37.31, -49.3)]          # where the cargo dolphins lie, facing north and east
const BOB_AMPLITUDE := 2.2
const BOB_PERIOD := 24.0
const ASHORE := [Vector3(147.10, 33.333, -72.12), Vector3(181.4, 34.62, -60.60)]       # the bridges: where they start and stop
const ACROSS := [Vector3(231.0, 34.62, -54.1), Vector3(269.4, 37.31, -53.36)]
const NEAR := 120.0                                                      # metres: from here on the plainer rock does
const FINE := preload("res://scripts/visual/how_fine.gd")

var island: AnimatableBody3D
var hinge: AnimatableBody3D
var bridges: Array[PackedVector3Array] = []                              # across, then ashore: where you walk
var lands := {}                                                          # "a", "b": what the ground's like there
var place: Node3D                                                        # harbour_place.gd
var folk: Node3D
var _clock := 0.0
var _look := 0.0
var _close := true                                                        # somebody near enough to see it move
var _bob := 0.0
var _speed := 0.0
var _still: Array[StaticBody3D] = []
var _drift: Array[Node3D] = []                                            # the small rocks, each going its own way
static var _plan := {}
static var _paint: Material

# The old names, for passenger_dolphin_network.gd and the tests.
var _island_body: AnimatableBody3D: get = _get_island
var _bob_clock: float: set = _set_clock, get = _get_clock
func _get_island() -> AnimatableBody3D: return island
func _set_clock(t: float) -> void: _clock = t
func _get_clock() -> float: return _clock
func entrance_anchor() -> Vector3: return TIE
func active_saddle() -> Vector3: return SADDLE
func arrival() -> Vector3: return LANDING
func berth_yaw() -> float: return PI
func service_berths() -> PackedVector3Array: return PackedVector3Array(FREIGHT)
func bob_offset() -> Vector3: return Vector3.UP * _bob


static func plan() -> Dictionary:
	if _plan.is_empty(): _plan = load(AT + "plan.res").get_meta("plan")
	return _plan


func build(_terrain: Node = null, live := true) -> Node3D:
	name = "CloudIslandHarbor"; process_physics_priority = -45
	island = _mover("FloatingLandAndPassages"); hinge = _mover("MainlandHingedWindbridge")
	for k in ["a", "b"]: lands[k] = ground(k); _rock(k)
	_crumbs()
	var bridge = load("res://scripts/world/wind_bridge.gd")
	bridges.append(bridge.put(island, ACROSS[0], ACROSS[1], {"wide": 4.6, "sag": 0.55, "seed": 4, "names": ["FREIGHT ISLAND", "PASSENGER FERRY"]}))
	bridges.append(bridge.put(hinge, ASHORE[0], ASHORE[1], {"wide": 4.2, "sag": 0.45, "seed": 7, "gates": [false, false]}))
	for e in 2:                                                                 # (its gates don't swing with it: one's on the shore, one's on the island)
		var gate: Node3D = bridge.gate(4.2, ["CLOUD DOCK", "PASSENGERS VIA TWO BRIDGES"][e], 11 + e); var way: Vector3 = ASHORE[1 - e] - ASHORE[e]; gate.transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), ASHORE[e]); (self if e == 0 else island).add_child(gate)
	place = load("res://scripts/world/harbour_place.gd").new(); island.add_child(place); place.build(self, live)
	if live:
		for k in lands: load("res://scripts/land/dress.gd").dress(lands[k], island)
		_queue_live_sounds(); _freighters(); load("res://scripts/world/harbour_folk.gd").on(self)
	for b in island.find_children("*", "StaticBody3D", true, false): _still.append(b)
	return self


## The actual published low-detail rock blocks, never collision or
## props. Preserve floating mountain silhouettes until the real port is ready.
static func far_only()->Node3D:
	var proxy:=Node3D.new()
	proxy.name="CloudIslandVistaProxy"
	for k in ["a","b"]:
		var blocks:Array=load(AT+k+"_light.res").get_meta("blocks")
		for q in blocks:
			var m:=MeshInstance3D.new();m.mesh=q[0];m.material_override=paint()
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			proxy.add_child(m)
	var names:Array=plan().crumbs.keys()
	var light:Array=load(AT+"crumbs_light.res").get_meta("blocks")
	for i in names.size():
		if i>=light.size():break
		var q:Array=plan().crumbs[names[i]]
		var m:=MeshInstance3D.new();m.mesh=light[i][0];m.material_override=paint()
		m.position=Vector3(q[0],q[1],q[2])
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		proxy.add_child(m)
	return proxy


func _mover(called: String) -> AnimatableBody3D: var b := AnimatableBody3D.new(); b.name = called; b.sync_to_physics = false; b.add_to_group("land"); add_child(b); return b


## The two that carry freight. They never go anywhere while you're looking: they lie at their piers with their eyes half shut and a day's boxes on their backs. (You can get on. Nobody's going to take you anywhere.)
func _freighters() -> void:
	var MAKER = load("res://scripts/buildings/building_maker.gd"); var lite: bool = load("res://scripts/visual/how_fine.gd").lite
	for i in FREIGHT.size():
		var d: Node3D = load("res://scripts/props/dolphin_ferry.gd").new().build(null, FREIGHT[i], FREIGHT[i], FREIGHT[i], FREIGHT[i]); d.name = "CargoDolphin%d" % i; d.rotation.y = [PI, PI * 0.5][i]; d.set_physics_process(false); d.get_node("Saddle").sync_to_physics = false; island.add_child(d); d.position = FREIGHT[i]
		if d.anim: d.anim.speed_scale = 0.26; d.anim.seek(0.4 + i * 0.9, true)
		for q in [["cargo", Vector3(-0.9, 0, 0.7), 0.2], ["cargo", Vector3(1.2, 0, -1.0), 1.9]]: var c: Node3D = MAKER.piece("dock", q[0], Vector3.ONE, {"seed": i * 2 + int(q[2]), "place": load("res://scripts/world/harbour_place.gd").PLACE}, 70.0); c.position = q[1]; c.rotation.y = q[2]; d.add_child(c)
		if lite: for m in d.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------------------------------- the rock

## How high the top of either island is there, in the world's metres while it's half way up; -1000 where there's only air.
static func top(x: float, z: float) -> float:
	for k in ["a", "b"]:
		var g: Dictionary = plan().isles[k].ground; var i := roundi((x - g.from[0]) / g.step); var j := roundi((z - g.from[1]) / g.step)
		if i >= 0 and j >= 0 and i < g.size[0] and j < g.size[1]: return g.h[j * int(g.size[0]) + i]
	return -1000.0


## An island's ground as a land (scripts/land/works.gd): that's what the footprints, the drifts, the trees and the grass go by. Under paving and houses it's a road, so nothing grows there.
static func ground(which: String):
	var isle: Dictionary = plan().isles[which]; var p: Dictionary = isle.ground; var P = load("res://scripts/world/harbour_place.gd"); var w := int(p.size[0]); var d := int(p.size[1])
	var g = load("res://scripts/land/ground.gd").new(Vector2(p.from[0], p.from[1]), Vector2(w - 1, d - 1) * p.step, p.step); var open := PackedByteArray(); open.resize(w * d); var h := PackedFloat32Array(p.h); var road := PackedFloat32Array(); road.resize(w * d)
	var snow := PackedFloat32Array(p.snow); var green := PackedFloat32Array(p.green)
	for k in h.size(): if h[k] < -999.0: h[k] = isle.top - 40.0; open[k] = 3
	for q in P.paved(which):                                                    # [a line of points, how far to each side]
		for i in q[0].size() - 1:
			var a: Vector2 = q[0][i]; var b: Vector2 = q[0][i + 1]; var box := Rect2(a, Vector2.ZERO).expand(b).grow(q[1] + 0.6)
			for z in range(maxi(int((box.position.y - g.from.y) / g.step), 0), mini(int((box.end.y - g.from.y) / g.step) + 1, d)):
				for x in range(maxi(int((box.position.x - g.from.x) / g.step), 0), mini(int((box.end.x - g.from.x) / g.step) + 1, w)):
					var at: Vector2 = g.from + Vector2(x, z) * g.step; var off := at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)); var k := z * w + x; road[k] = maxf(road[k], 1.0 - smoothstep(q[1] - 0.2, q[1] + 0.5, off)); snow[k] *= 1.0 - road[k]; green[k] *= 1.0 - road[k]
	g.h = h; g.lies = {"snow": snow, "green": green, "wet": PackedFloat32Array(p.wet), "road": road}
	var order := {"place": PLACE, "seed": 11 if which == "a" else 23, "put": P.planted(which), "floors": P.floors(which), "stone": Color(0.98, 1.0, 1.03),
		"scatter": {"crag": false, "spire": false, "bank stone": {"share": 0.5}, "slab": false, "boulder": {"share": 0.5, "size": [0.4, 1.1]}, "pine": {"share": 0.7, "size": [0.5, 0.95]}, "tall pine": false, "leaning pine": {"share": 1.6, "size": [0.6, 1.0]}, "leafy": false, "willow": false, "blossom": false, "bamboo": false, "log": false, "stump": false, "snag": {"share": 1.5},
			"icicles": {"share": 1.6}, "cornice": false, "drift": {"share": 0.7}, "snow bank": {"share": 0.35, "size": [0.5, 0.9]}, "bush": {"share": 0.35}, "litter": false}}
	var land = load("res://scripts/land/works.gd").new(g, order); land.set_meta("open", open)
	if isle.stream.size() > 1: land.rivers.append(P.stream(isle))
	return land


static func paint() -> Material:
	if _paint == null: _paint = load("res://scripts/land/skin.gd").material(load("res://scripts/buildings/places.gd").of(PLACE), "", false, {"stone": Color(0.98, 1.0, 1.03)}); _paint.set_shader_parameter("snowy", 0.55); _paint.set_shader_parameter("lush", 0.45)
	return _paint


## Both of what it looks like, near and far, block by block; and what you bump into.
# The sculpted block exports contain the same regional pieces but not
# necessarily in the same order. Pair overlapping boxes, not array indices.
static func _align_rock_lods(near: Array, far: Array) -> void:
	var candidates:Array=[]
	for i in near.size():
		for j in far.size():
			var a:AABB=near[i].mesh.get_aabb()
			var b:AABB=far[j].mesh.get_aabb()
			if not a.intersects(b):continue
			var overlap:=a.intersection(b).get_volume()/maxf(a.merge(b).get_volume(),0.001)
			candidates.append([i,j,overlap,a.get_center().distance_squared_to(b.get_center())])
	candidates.sort_custom(func(a,b):return a[2]>b[2] if a[2]!=b[2] else a[3]<b[3])
	var used_near:Dictionary={};var used_far:Dictionary={}
	for pair in candidates:
		if used_near.has(pair[0]) or used_far.has(pair[1]):continue
		used_near[pair[0]]=true;used_far[pair[1]]=true
		FINE.align_lod_bounds([near[pair[0]],far[pair[1]]])


func _rock(which: String) -> void:
	var near_parts:Array=[];var far_parts:Array=[]
	for light in ([true] if FINE.lite else [false, true]):
		for q in load(AT + which + ("_light" if light else "") + ".res").get_meta("blocks"):
			var m := MeshInstance3D.new(); m.name = ("Light" if light else "Rock") + which; m.mesh = q[0]; m.material_override = paint(); m.set_meta(&"kind", "Rock"); island.add_child(m)
			if FINE.lite: continue
			if light: m.visibility_range_begin = NEAR; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;far_parts.append(m)
			else: m.visibility_range_end = NEAR;near_parts.append(m)
	if not FINE.lite:_align_rock_lods(near_parts,far_parts)
	var c := CollisionShape3D.new(); c.name = "Rock_" + which; c.shape = load(AT + which + "_solid.res"); island.add_child(c)


## The small ones that float round them, each with a tree or two of its own. Two are on a rope, so they don't get away.
func _crumbs() -> void:
	var names: Array = plan().crumbs.keys(); var near: Array = load(AT + "crumbs.res").get_meta("blocks"); var light: Array = load(AT + "crumbs_light.res").get_meta("blocks")
	for i in names.size():
		var q: Array = plan().crumbs[names[i]]; var mid := Vector3(q[0], q[1], q[2]); var it := Node3D.new(); it.name = "Crumb_" + str(names[i]); it.set_meta("mid", mid); it.set_meta("phase", i * 1.7); island.add_child(it); it.add_to_group("sky_crumb")
		if names[i] != "pebble": _drift.append(it)                               # (that one's tied up)
		var lods:Array=[]
		for far in ([true] if FINE.lite else [false, true]):
			var m := MeshInstance3D.new(); m.mesh = (light if far else near)[i][0]; m.material_override = paint(); it.add_child(m)
			if FINE.lite: continue
			lods.append(m)
			if far: m.visibility_range_begin = 60.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: m.visibility_range_end = 60.0
		if not FINE.lite:FINE.align_lod_bounds(lods)
		if q[3] > 3.0: load("res://scripts/world/harbour_place.gd").wood(it, mid, q[3], i)


# ------------------------------------------------------------------------------------------- up and down

func _physics_process(dt: float) -> void:
	if not is_instance_valid(island): return
	_clock = fposmod(_clock + dt, BOB_PERIOD); _look -= dt
	if _look <= 0.0: _look = 0.5; _close = _anybody()
	if not _close and Engine.get_physics_frames() % 6 != 0: return             # (nobody to see it or stand on it: ten times a second will do)
	set_bob_phase(_clock / BOB_PERIOD)
	if not _close: return
	for c in _drift: var t: float = (_clock / BOB_PERIOD + c.get_meta("phase")) * TAU; c.position = Vector3(sin(t) * 0.7, sin(t * 2.0 + 1.0) * 0.9, cos(t) * 0.5)


## Is there anybody near enough for it to matter? (Every seat's camera and every player, wherever they are.)
func _anybody() -> bool:
	var mid := Vector3(250.0, 36.0, -60.0)
	for g in ["pet", "player_cam"]: for n in get_tree().get_nodes_in_group(g): if n is Node3D and n.global_position.distance_to(mid) < 260.0: return true
	return false


## The wind over the edge, the water going off it, ropes that creak.
# The detached worker can outlive many main-thread deferred calls. Only
# schedule world audio after this actual node has joined the SceneTree.
func _queue_live_sounds() -> void:
	if is_inside_tree():
		_sounds.call_deferred()
	elif not tree_entered.is_connected(_sounds):
		tree_entered.connect(_sounds, CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _sounds() -> void:
	if not is_inside_tree() or has_meta("live_sounds_started"): return
	var sfx = get_node_or_null("/root/Sfx"); if sfx == null: return
	set_meta("live_sounds_started", true)
	for q in [["waterfall_loop", Vector3(330.0, 34.0, -78.5), -9.0, 6.0, 60.0], ["wind_loop", Vector3(240.0, 36.0, -50.0), -13.0, 9.0, 70.0], ["wind_loop", Vector3(297.0, 38.0, -100.0), -15.0, 9.0, 60.0]]:
		var p: AudioStreamPlayer3D = sfx.loop_at(q[0], island, q[2]); if p: p.position = q[1]; p.unit_size = q[3]; p.max_distance = q[4]


func set_bob_phase(phase: float) -> void:
	_bob = sin(phase * TAU) * BOB_AMPLITUDE; _speed = cos(phase * TAU) * BOB_AMPLITUDE * TAU / BOB_PERIOD; island.position = Vector3.UP * _bob
	var far: Vector3 = ASHORE[1]; var long := Vector2(far.x - TIE.x, far.z - TIE.z); var tilt := atan2(far.y - TIE.y + _bob, long.length()) - atan2(far.y - TIE.y, long.length())
	var turn := Basis(Vector3(-long.y, 0, long.x).normalized(), tilt); hinge.transform = Transform3D(turn, TIE - turn * TIE)
	for b in _still: if is_instance_valid(b): b.constant_linear_velocity = Vector3.UP * _speed
