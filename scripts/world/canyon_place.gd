extends Node3D
## The Ice Canyon and the Chasm Settlements (docs/ice-canyon.md): what stands on canyon_land.gd. The sculpted ice and rock come from tools/land/sculpt_canyon.py;
## canyon_folk.gd says who's about. Everything's in the world's metres.

const LAND := preload("res://scripts/world/canyon_land.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const PIECES := preload("res://scripts/buildings/pieces.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const AT := "res://assets/models/ice_canyon/"
const NEEDLE := preload("res://scripts/world/canyon_needle.gd")
const BANKS := preload("res://scripts/world/canyon_banks.gd")
## [where, what the save calls it (where it used to be)]. The one behind the ice is what the thief had in his arms.
const POTS := [[Vector3(-11, 3.8, -32), "pot:-1100:-3200"], [Vector3(-4.0, 7.9, -41.0), "pot:-300:-4300"], [Vector3(-4, 9.4, -65.4), "pot:-400:-6600"], [Vector3(7.6, 9.4, -51.4), "pot:1000:-5600"], [Vector3(13.4, 9.4, -109.4), "pot:900:-10800"],
	[Vector3(-3.4, 9.4, -127.4), "pot:-250:-12750"], [Vector3(-10.4, 9.4, -140.4), "pot:-900:-13200"], [Vector3(8.6, 11.8, -155.6), "pot:0:-15500"], [Vector3(-8, 14.3, -184), "pot:-800:-18400"], [Vector3(-3.6, 9.4, -90.4), "pot:0:-9400"],
	[Vector3(15.0, 9.4, -61.4), "pot:1100:-7500"], [Vector3(-20.2, 9.4, -59.2), "pot:-1100:-7500"], [Vector3(8.0, 9.4, -118.9), "pot:740:-11850"]]
## The three torn pieces of the map (story.gd): on the lookout, and one in each cave.
const SCRAPS := [Vector3(-17.6, 12.6, -30.4), Vector3(14.6, 9.4, -59.4), Vector3(-19.0, 9.2, -57.2)]
const WIND := preload("res://scripts/world/wind_bridge.gd")
## Over the chasm: [from, to, how far it sags, seed, what it says over the gates]
const WIDE := [[Vector3(-4.6, 8.46, -109.8), Vector3(-4.6, 8.46, -120.6), 0.35, 3, ["THE NEEDLE", "SOUTH BANK"], [3.36, 1.45]], [Vector3(-1.2, 8.46, -126.8), Vector3(-0.2, 8.46, -136.6), 0.32, 7, ["NORTH BANK", "THE NEEDLE"], [1.30, 3.36]]]
const NARROW := [[Vector3(-19.0, 10.3, -138.6), Vector3(-15.6, 10.95, -130.4), 0.45, false], [Vector3(18.95, 14.83, -103.2), Vector3(-4.6, 15.45, -121.9), 1.5, false]]
const PLACE := {"rock": 0.6, "snow": 0.8, "cold": 0.9, "wind": 0.6, "green": 0.1}

static var _rock: ShaderMaterial
static var _ice: ShaderMaterial
var made := {}
var over: Array[PackedVector3Array] = []      # the two wide bridges: the middle of each, from the south

# Only ordinary local startup (including all verified saved seat centres)
# can defer this one coupled settlement. Never unload collision under a player.
# Keep the entire original chasm bridge/needle/bank group together. All
# sculpted solids, canyon terrain and save-keyed gameplay items stay resident.
const SETTLEMENT_SITES := ["chasm_settlements", "chasm_north_bank", "chasm_bell_tower"]
const SETTLEMENT_BOUNDS := Rect2(-45.0, -151.0, 90.0, 62.0)
const SETTLEMENT_LEAD := 185.0
const VISTA_PATH := "res://assets/land/canyon_settlement_mobile_vista.res"
const VISTA_SCHEMA := 1
const VISTA_SHA := "e01b3a8d39f50b3819aa0b5d3887215ace3893be7aced7b0badac390d4c18b27"
const VISTA_MIN_DRAW := 145.0
const LOWER := preload("res://scripts/world/lower_slopes.gd")
var _resident:=false
var _building:=false
var _poll:=0.0
var _level:Node
var _vista:Node3D
# Five original script-free decorative ladders, prepacked by the native
# editor API. No support, checkpoint, NPC, save, or door authority in it.
const LADDER_PATH:="res://assets/land/canyon_ladders_mobile.scn"
const LADDER_SHA:="aeca0d40f70a286808b1b310a76b82e897554ab707847f0e81ec570732a449c2"
const LADDER_PREFETCH_LEAD:=215.0
var _ladder_loading:=false
var _ladder_attempted:=false
var _ladder_scene:PackedScene

func _start_ladder_prefetch()->void:
	if _ladder_attempted or not FINE.lite or not FINE.plain_materials():return
	_ladder_attempted=true
	if not ResourceLoader.exists(LADDER_PATH,"PackedScene") or FileAccess.get_sha256(LADDER_PATH)!=LADDER_SHA:return
	_ladder_loading=ResourceLoader.load_threaded_request(LADDER_PATH,"PackedScene",false,ResourceLoader.CACHE_MODE_REUSE)==OK

func _poll_ladder_prefetch()->void:
	if not _ladder_loading:return
	var status:=ResourceLoader.load_threaded_get_status(LADDER_PATH)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	_ladder_loading=false
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		_ladder_scene=ResourceLoader.load_threaded_get(LADDER_PATH) as PackedScene
		if _resident:_ladder_scene=null

func take_ladder_scene()->Node3D:
	_poll_ladder_prefetch()
	if not FINE.lite or not FINE.plain_materials():
		_ladder_scene=null;return null
	if _ladder_scene==null:return null
	var node:=_ladder_scene.instantiate()
	_ladder_scene=null
	if node is Node3D:return node
	if node!=null:node.free()
	return null

func _exit_tree()->void:
	# Godot has no cancellation for an issued threaded request. Drain its
	# small (77KB) resource only on owner teardown, never on approach.
	if _ladder_loading:
		var unused=ResourceLoader.load_threaded_get(LADDER_PATH)
		_ladder_loading=false
	_ladder_scene=null


static func point_near(at:Vector3)->bool:
	# Ignore height deliberately: a flying seat or a seat below the chasm
	# is conservative interest, never a reason to defer physical support.
	return at.is_finite() and SETTLEMENT_BOUNDS.grow(SETTLEMENT_LEAD).has_point(Vector2(at.x,at.z))

static func vista_identity()->Dictionary:
	var land=LAND.land()
	var shape=FileAccess.get_sha256(AT+"needle_solid.res")
	var lower=FileAccess.get_sha256(LOWER.FILE)
	if shape.length()!=64 or lower.length()!=64:return {}
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes([land.g.w,land.g.d,land.g.from,land.g.step,land.g.h]))
	return {"schema":VISTA_SCHEMA,"lower":lower,"needle":shape,"land":h.finish().hex_encode(),"lite":FINE.lite,"plain":FINE.plain_materials()}

func _load_vista()->Node3D:
	# The optional vista is an actual extraction of the original settlement
	# far meshes, never a substitute for collision or gameplay. Any missing,
	# changed or wrong-quality source means the ordinary eager build.
	if not FINE.lite or not FINE.plain_materials() or not ResourceLoader.exists(VISTA_PATH):return null
	if FileAccess.get_sha256(VISTA_PATH)!=VISTA_SHA:return null
	var scene=ResourceLoader.load(VISTA_PATH,"PackedScene")
	if not scene is PackedScene:return null
	var instance=scene.instantiate()
	if not instance is Node3D:
		instance.free();return null
	var vista:Node3D=instance
	if vista.get_script()!=null:
		vista.free();return null
	for child in vista.get_children():
		if (not child is MeshInstance3D and not child is MultiMeshInstance3D) or child.get_child_count()!=0 or child.get_script()!=null:
			vista.free();return null
	var expected:=vista_identity()
	if expected.is_empty() or vista.get_meta("identity",{})!=expected or vista.get_child_count()==0:
		vista.free();return null
	return vista

static func may_defer(interest:Dictionary)->bool:
	var source_only:bool=OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and "--qa-cold-existing-canyon" in OS.get_cmdline_user_args() and interest.get("source_canyon_local",false)==true
	var permit:RefCounted=interest.get("canyon_certified_permit")
	var certified:bool=OS.has_feature("template") and permit!=null and permit.get_script()!=null and permit.get_script().resource_path=="res://scripts/world/verified_world_stream_package.gd" and not permit.canyon_certified_points().is_empty() and PackedVector3Array(permit.canyon_certified_points())==interest.get("points")
	if not interest.get("fresh_local",false) and not interest.get("ordinary_continue",false) and not source_only and not certified:return false
	var points:Variant=interest.get("points")
	if not points is PackedVector3Array and not points is Array:return false
	if points.is_empty():return false
	for at in points:
		if not at is Vector3 or not at.is_finite() or point_near(at):return false
	return true

func is_resident()->bool:return _resident
func cold_checkpoint_sites()->Array:return [] if _resident else SETTLEMENT_SITES.duplicate()

func prepare(level:Node,interest:Dictionary)->Node3D:
	if not may_defer(interest):return build(level)
	_vista=_load_vista()
	if not is_instance_valid(_vista):return build(level)
	_level=level
	name="IceCanyon"
	var earth:Node3D=LAND.land().build()
	earth.name="CanyonLand";add_child(earth)
	add_child(load("res://scripts/world/chasm_river.gd").new().build())
	_sculpted()
	_odds() # Includes cave log and the known map/gold access scenery.
	_game(level) # Ice state and all original pot/nugget names remain eager.
	add_child(_vista)
	return self

func _settlement(live:bool)->void:
	_bridges()
	NEEDLE.build(self,live)
	BANKS.build(self,live)
	_resident=true

func _process(dt:float)->void:
	_poll_ladder_prefetch()
	if _resident or _building or not is_instance_valid(_level):return
	_poll-=dt
	if _poll>0.0:return
	_poll=0.2
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	if not FINE.lite or not FINE.plain_materials():
		_building=true;_hydrate.call_deferred(host);return
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and SETTLEMENT_BOUNDS.grow(LADDER_PREFETCH_LEAD).has_point(Vector2(pet.global_position.x,pet.global_position.z)):
			_start_ladder_prefetch()
		if is_instance_valid(pet) and not pet.roster_dormant and point_near(pet.global_position):
			_building=true
			_hydrate.call_deferred(host)
			return

func _hydrate(host:Node)->void:
	if not is_instance_valid(host) or not is_instance_valid(_level) or not is_inside_tree():return
	if not _resident:
		# One synchronous publication of all connected supports; no physics
		# frame can observe a half-built bridge/needle/banks group.
		_settlement(true)
		_level.bridge=made.get("YurtBridge")
		if is_instance_valid(_vista):
			remove_child(_vista);_vista.queue_free();_vista=null
	await load("res://scripts/upper_route_checkpoints.gd").install(_level,SETTLEMENT_SITES)
	if not is_instance_valid(host) or not is_inside_tree():return
	if is_instance_valid(host.folk):host.folk.install_canyon_folk(self)
	_building=false


static func on(p: Vector2, up := 0.0) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
static func ground(x: float, z: float) -> float: return LAND.ground_y(x, z)


static func rock() -> ShaderMaterial:
	if _rock == null: _rock = load("res://scripts/land/skin.gd").material(load("res://scripts/buildings/places.gd").of(PLACE), "", false, {}); _rock.set_shader_parameter("snowy", 0.45)
	return _rock


static func ice() -> ShaderMaterial:
	if _ice == null: _ice = ShaderMaterial.new(); _ice.shader = load("res://shaders/glacier.gdshader"); _ice.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png")); _ice.set_shader_parameter("plain", 1.0 if FINE.lite else 0.0)
	return _ice


func build(level: Node, live := true) -> Node3D:
	name = "IceCanyon"
	if live: var earth: Node3D = LAND.land().build(); earth.name = "CanyonLand"; add_child(earth)
	if live: add_child(load("res://scripts/world/chasm_river.gd").new().build())
	_sculpted(); _settlement(live); _odds()
	if live: _game(level)
	return self


## What there is to break, move and find. The level's own names for it stay (level.ice, level.bridge, level.boulder, level.pillar_treat), and every pot keeps the name the save knows it by.
func _game(level: Node) -> void:
	var ice_ := IceBlock.new().build(LAND.GATE + Vector3.UP * 1.80, Vector3(5.9, 3.7, 1.4)); ice_.rotation.y = atan2(LAND.THROUGH.x, LAND.THROUGH.y); add_child(ice_); level.ice = ice_
	level.bridge = made.get("YurtBridge")
	var stone := Boulder.new().build(Vector3(10.7, LAND.HIGH - 0.10, -57.3), 3.3, rock(), level.snow_mat, 2); stone.name = "CaveBoulder"; add_child(stone); level.boulder = stone
	for q in POTS: add_child(HoneyPot.new().build(q[0], q[1]))
	level.pillar_treat = GoldNugget.new().build(Vector3(9.4, 8.9, -118.0)); add_child(level.pillar_treat)
	if level.town_ext: level.town_ext.perch_gold = GoldNugget.new().build(Vector3(-18.4, 11.7, -31.6)); add_child(level.town_ext.perch_gold)


## A log across the way into the west cave, low enough that only a llama on his belly gets under it; what's piled up on it shuts the rest. And the little things.
const LOG := [Vector3(-14.17, 8.4, -56.46), 71.6]
func _odds() -> void:
	_piece("fallen log", _log, LOG[0], LOG[1], "Log", 60.0)
	for q in [["street", "stone_lantern", Vector2(-13.2, -50.2), 0.0], ["street", "stone_lantern", Vector2(5.8, -66.6), 0.0], ["yard", "firewood", Vector2(9.0, -47.4), 100.0], ["street", "stone_lantern", Vector2(-3.6, -145.6), 0.0]]: _bit(q[0], q[1], q[2], q[3])
	var sign_ := _piece("canyon signpost", _signpost, on(Vector2(-3.8, -67.6)), 0.0, "Signpost", 60.0)
	for q in [["ICE", 2.02, 1.0], ["MORE ICE", 1.62, -1.0]]: NEEDLE._says(sign_, q[0], Vector3(0.45 * q[2], q[1], 0.11), 0.0030)
	var post := _piece("canyon signpost", _signpost, on(Vector2(3.4, -134.2)), 180.0, "NorthPost", 60.0)
	for q in [["THE BEAR (UP)", 2.02, 1.0], ["YURTS (LYING DOWN)", 1.62, -1.0]]: NEEDLE._says(post, q[0], Vector3(0.45 * q[2], q[1], 0.11), 0.0019)
	for q in [[Vector2(-12.6, -80.0), 90.0, 2], [Vector2(15.2, -72.0), 270.0, 5], [Vector2(-15.0, -163.0), 90.0, 7]]: _hermitage(q[0], q[1], q[2])
	var a := on(Vector2(-10.6, -80.0), 3.0); var b := on(Vector2(13.0, -72.0), 3.0); add_child(load("res://scripts/buildings/joins.gd").string(MAKER, a, b, "prayer_flags", 4, {"place": PLACE}))


func _bit(slot: String, what: String, p: Vector2, turn: float) -> void: var n: Node3D = MAKER.piece(slot, what, Vector3.ONE, {"seed": int(absf(p.x) * 7.0) % 9, "place": PLACE}); n.position = on(p); n.rotation.y = deg_to_rad(turn); add_child(n)


## Up on the rim: somebody's quiet place, on a stone foot of its own, with nobody in it but the wind.
func _hermitage(p: Vector2, turn: float, dice: int) -> void:
	var low := INF; var high := -INF; for i in 5: for j in 5: var y := ground(p.x - 2.4 + i * 1.2, p.y - 2.4 + j * 1.2); low = minf(low, y); high = maxf(high, y)
	var top := minf(high + 0.15, low + 3.4); _piece("rim plinth %d" % roundi((top - low) * 4.0), _plinth.bind(ceilf((top - low) * 4.0) / 4.0 + 0.8), Vector3(p.x, top, p.y), turn, "Rim%d" % dice, 180.0)
	var n: Node3D = MAKER.make({"style": "pavilion", "seed": dice, "sides": [6, 8, 0][dice % 3], "bays": 1, "deep": 1, "bay": 2.9, "storeys": 1, "tiles": ["grey", "green"][dice % 2], "place": PLACE, "base": 0.2, "yard": 0.0, "garden": 0.0, "has": {"path": false, "bank": false, "yard": false, "street": false, "guard": false}}); n.position = Vector3(p.x, top, p.y); n.rotation.y = deg_to_rad(turn); add_child(n)


static func _plinth(s, _r, _look, p, deep: float) -> void:
	s.box(Vector3(5.0, deep, 5.0), Vector3(0, -deep * 0.5, 0), "rubble"); s.solid(Vector3(5.0, deep, 5.0), Vector3(0, -deep * 0.5, 0)); s.box(Vector3(5.3, 0.22, 5.3), Vector3(0, -0.10, 0), "trim_stone")
	if p.snow > 0.05: for e in [-1.0, 1.0]: s.cushion(Vector2(5.1, 0.7), Vector3(0, 0.01, e * 2.25), 0.20); s.cushion(Vector2(0.7, 3.8), Vector3(e * 2.25, 0.01, 0), 0.20)


## The tree that came down, and the rocks and snow it caught. Under it: 0.8 m, and no more.
static func _log(s, r: RandomNumberGenerator, _look, p) -> void:
	const GAP := MountainLevel.LOG_GAP; var line := PackedVector3Array(); for i in 9: var t := i / 8.0; line.append(Vector3(lerpf(-2.45, 2.45, t), GAP + 0.37 + 0.05 * sin(t * 5.0) + 0.10 * t * t, 0.05 * sin(t * 7.0)))
	s.tube(line, PackedFloat32Array([0.35, 0.345, 0.34, 0.33, 0.32, 0.31, 0.29, 0.28, 0.26]), "bark", 14); s.solid(Vector3(4.9, 0.70, 0.62), Vector3(0, GAP + 0.38, 0)); s.solid(Vector3(3.4, 1.8, 0.8), Vector3(0, GAP + 0.70 + 0.9, -0.1))
	for i in 13:                                                                 # the bark, in long plates with cracks between them; here and there one's come off
		var a := i / 13.0 * TAU + r.randf_range(-0.12, 0.12); var from := r.randi_range(0, 2); var to := r.randi_range(6, 8); var ridge := PackedVector3Array(); var thick := PackedFloat32Array(); var out: float = r.randf_range(0.27, 0.31)
		for k in range(from, to + 1): var t := k / 8.0; var g := a + 0.16 * sin(t * 5.0 + i * 1.7); ridge.append(line[k] + Vector3(0, sin(g), cos(g)) * out * (1.0 - 0.24 * t)); thick.append(0.012 if k in [from, to] else r.randf_range(0.075, 0.105))
		s.tube(ridge, thick, "bark", 6)
	for q in [[0.3, 0.45, 0.62, -0.10], [0.72, 0.30, 0.55, 0.20]]: var a: Vector3 = line[int(q[0] * 8.0)]; s.tube(PackedVector3Array([a, a + Vector3(0.08, -0.02, q[1]), a + Vector3(q[3], 0.10, q[1] + q[2])]), PackedFloat32Array([0.11, 0.075, 0.025]), "bark", 7)      # (what's left of its branches)
	if p.snow > 0.05: for q in [[-1.35, 0.75], [0.05, 0.9], [1.4, 0.6]]: s.cushion(Vector2(q[1], 0.30), Vector3(q[0], GAP + 0.66 + 0.02 * q[0], 0.14), 0.10)
	for i in 6: var x := -1.4 + i * 0.52 + r.randf_range(-0.15, 0.15); s.turned(PackedVector2Array([Vector2(0, -r.randf_range(0.10, 0.20)), Vector2(0.022, -0.04), Vector2(0.036, 0.04), Vector2(0, 0.05)]), Vector3(x, GAP + 0.06, 0.06), "ice", 7)


static func _signpost(s, _r, _look, p) -> void:
	s.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.02, 1.2, 0), Vector3(0, 2.45, 0.02)]), PackedFloat32Array([0.10, 0.085, 0.07]), "bark", 9); s.solid(Vector3(0.24, 2.4, 0.24), Vector3(0, 1.2, 0))
	for q in [[2.02, 1.0], [1.62, -1.0]]: var e: float = q[1]; var y: float = q[0]; s.box(Vector3(1.30, 0.30, 0.07), Vector3(0.45 * e, y, 0.06), "door", Basis(Vector3.BACK, 0.03 * e)); s.tri(Vector3(1.10 * e, y + 0.17, 0.095), Vector3(1.10 * e, y - 0.13, 0.095), Vector3(1.32 * e, y + 0.03, 0.095), "door"); s.tri(Vector3(1.10 * e, y - 0.13, 0.095), Vector3(1.10 * e, y + 0.17, 0.095), Vector3(1.32 * e, y + 0.03, 0.095), "door")
	for y in [1.80, 1.44]: s.turned(PackedVector2Array([Vector2(0.09, -0.03), Vector2(0.115, 0), Vector2(0.09, 0.03)]), Vector3(0, y, 0), "rope", 10)
	if p.snow > 0.05: s.cushion(Vector2(0.22, 0.22), Vector3(0, 2.46, 0.02), 0.13); s.cushion(Vector2(1.1, 0.10), Vector3(0.45, 2.17, 0.06), 0.07)


func _piece(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 60.0, more := {}) -> Node3D:
	var o := {"style": "dock", "seed": 5, "place": PLACE}; o.merge(more, true); var n := MAKER.own("canyon " + key, o, draw, far); n.name = called; n.position = at; n.rotation.y = deg_to_rad(turn); add_child(n); made[called] = n; return n


## Over the chasm: the way everybody goes, by the needle, on two that are wide enough for a yak; and two narrow ones up above that bounce.
func _bridges() -> void:
	var body := StaticBody3D.new(); body.name = "Bridges"; body.add_to_group("land"); add_child(body); made["Bridges"] = body
	for q in WIDE: over.append(WIND.put(body, q[0], q[1], {"wide": 3.0, "sag": q[2], "seed": q[3], "low": 0.9, "names": q[4], "back": q[5]}))
	for i in NARROW.size(): var q: Array = NARROW[i]; var b = load("res://scripts/props/rope_bridge.gd").new(); add_child(b); b.build(q[0], q[1], q[2], true, q[3]); b.name = ["YurtBridge", "FoundryBridge"][i]; made[b.name] = b


## The ice and the rocks that stand on their own.
func _sculpted() -> void:
	for name_ in ["ice", "falls", "jam", "cave_a", "cave_b", "needle", "pillar"]:
		var cold: bool = name_ in ["ice", "falls"]; var body := StaticBody3D.new(); body.name = "Ground_" + name_; body.add_to_group("land"); add_child(body); made[name_] = body
		var c := CollisionShape3D.new(); c.shape = load(AT + name_ + "_solid.res"); body.add_child(c)
		for light in [false, true]:
			if FINE.lite and not light: continue
			for q in load(AT + name_ + ("_light" if light else "") + ".res").get_meta("blocks"):
				var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = ice() if cold else rock(); body.add_child(m)
				if FINE.lite: continue
				if light: m.visibility_range_begin = 46.0
				else: m.visibility_range_end = 46.0
