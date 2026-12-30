extends Node3D
class_name MedusaHollow
## Medusa's place (docs/medusa-hollow-art.md): a hall in the rock behind the running fall at Two Falls Camp, with her house in it, her counter, and those who looked. A ledge
## goes there along the wall of the gorge, and nobody's put up a sign. She sells the weather. The ground is falls_land.gd's (HOLLOW, HUSH), the rock over it
## tools/land/sculpt_two_falls.py's, what stands on it medusa_things.gd's; she herself is folk.gd's, and who's waiting to see her falls_folk.gd's.

const LAND := preload("res://scripts/world/falls_land.gd")
const THINGS := preload("res://scripts/world/medusa_things.gd")
const CENTER := Vector3(47.1, LAND.DEEP_IN, -298.2)      # her counter
const R := 15.0                                          # as far as the walls, near enough
const HOUSE := Vector3(41.9, LAND.DEEP_IN, -295.3)
const POSTS := [Vector2(-3.45, 2.6), Vector2(-1.15, 2.6), Vector2(1.15, 2.6), Vector2(3.45, 2.6)]
const SEEN := 36.0                        # from further off there's rock or water in between
const BRIDGE := [Vector2(52.9, -290.4), Vector2(49.7, -291.7)]
const FIRE := Vector3(60.4, LAND.DEEP_IN, -294.6)
const WATER := LAND.DEEP_IN - 0.10
const QUEUE := [Vector3(48.7, LAND.DEEP_IN, -296.15), Vector3(48.75, LAND.DEEP_IN, -294.85), Vector3(48.6, LAND.DEEP_IN, -293.65)]      # (the last of them is still warm)
const PLACE := {"dark": 1.0, "wet": 0.6, "green": 0.8}
const IN := {"style": "house", "seed": 5, "place": PLACE, "snow": 0.0, "sky": 0.1, "finishes": {"cloth": Color("9c1d16"), "gold": Color("c98f2c")}}

var home := CENTER + Vector3(0.8, 0.3, -0.6)             # where Medusa keeps shop
var statues: Array = []
var made := {}
var maker


func build(_terrain = null) -> MedusaHollow:
	name = "MedusaHollow"; maker = load("res://scripts/buildings/building_maker.gd")
	_house(); _shop(); _yard(); _water(); _guests(); _green(); _lights(); return self


## No sun gets in, so nothing needs a shadow of the sun's; and from the road, or over the rock, there's nothing of it to be seen.
func _ready() -> void:
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.visibility_range_begin >= SEEN: m.visible = false
		elif m.visibility_range_end <= 0.0 or m.visibility_range_end > SEEN: m.visibility_range_end = SEEN
	# and the other way round: nothing north of the way in can be seen from inside, not the mountain and not the city on it
	var falls: Node = get_parent().find_child("TwoFallsCamp", false, false); var walls: Node = falls.get_node_or_null("Ground_hollow") if falls else null
	var rock: Node = load("res://scripts/world/behind_rock.gd").new().setup(func(eye: Vector3) -> bool: return eye.z < -288.4 and eye.y < 34.0 and LAND.roofed(Vector2(eye.x, eye.z)) > 0.9, func(box: AABB) -> bool: return box.end.z < -287.4 or box.position.y > 45.0, [self, walls])
	rock.root = get_parent(); rock.shade = AABB(Vector3(42, 8, -300), Vector3(24, 34, 26)); add_child(rock); made["Rock"] = rock


func _on(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, LAND.floor_y(Vector2(x, z)) + up, z)


func _piece(key: String, draw: Callable, at: Vector3, turn: float, called: String, far := 26.0, more := {}) -> Node3D:
	var o := IN.duplicate(); o.merge(more, true); var n: Node3D = maker.own("medusa " + key, o, draw, far); n.name = called; n.position = at; n.rotation.y = deg_to_rad(turn); add_child(n); made[called] = n; return n


func _says(on: Node3D, text: String, at: Vector3, size := 0.0024) -> Label3D: load("res://scripts/world/canyon_needle.gd")._says(on, text, at, size); return on.get_child(on.get_child_count() - 1) as Label3D


func _house() -> void:
	var hut: Node3D = maker.make({"style": "teahouse", "seed": 1, "place": PLACE, "snow": 0.0, "sky": 0.1, "storeys": 2, "bays": 3, "deep": 2, "bay": 2.3, "high": 2.75, "porch": 1.4, "tiles": "green", "roof": "hip_gable", "walk_in": true, "garden": 0.0, "shape": "plain", "eaves": 0.8, "trade": "", "name": "SHOES OFF. EYES DOWN.", "stairs": false, "cliff": 0.0, "stone": false,
		"pieces": {"door": "moon"}, "has": {"path": false, "street": false, "chimney": false, "drape": false, "hung": false, "plant": false}})
	hut.name = "MedusaHut"; hut.position = HOUSE; hut.rotation.y = PI * 0.5; add_child(hut); made["Hut"] = hut
	_piece("house dressing", THINGS.dressing.bind(POSTS, 3.05, 2.86), HOUSE, 90.0, "Dressing", 40.0)


func _shop() -> void:
	var it := _piece("shop", THINGS.shop, Vector3(CENTER.x + 0.4, CENTER.y, CENTER.z + 0.72), 0.0, "Shop", 34.0)
	_says(it, "WEATHER", Vector3(0, 3.12, 1.16), 0.0048); _says(it, "3 GOLD.\nNO EXCHANGES.", Vector3(0.34, 1.215, 0.385), 0.00115).rotation.x = -0.20


func _yard() -> void:
	var a := Vector2(BRIDGE[0].x, BRIDGE[0].y); var b := Vector2(BRIDGE[1].x, BRIDGE[1].y); var way := b - a; var mid := (a + b) * 0.5
	_piece("bridge", THINGS.bridge.bind(way.length(), 1.9, 0.52), Vector3(mid.x, LAND.DEEP_IN + 0.04, mid.y), rad_to_deg(atan2(-way.y, way.x)), "Bridge", 34.0)
	_piece("cauldron", THINGS.cauldron, _on(46.7, -290.9), 20.0, "Cauldron", 30.0); _brew(_on(46.7, -290.9))
	_piece("serpent", THINGS.serpent, _on(45.9, -293.0), 100.0, "Serpent", 34.0)
	var post := _piece("notice", THINGS.notice.bind(1.25, [[1.60, 1.0, 0.34], [1.24, 0.92, 0.28], [0.94, 0.72, 0.20]]), _on(49.0, -290.3), 64.0, "KeepOut", 30.0)
	_says(post, "MEDUSA", Vector3(0, 1.60, 0.065), 0.0038); _says(post, "KEEP OUT", Vector3(0, 1.24, 0.065), 0.0030); _says(post, "(WIPE YOUR FEET)", Vector3(0, 0.94, 0.065), 0.0015)
	_piece("washing", THINGS.washing.bind(4.3, 0.2), Vector3(46.7, 26.35, -289.95), 14.0, "Washing", 22.0)
	var tests := _piece("testers", THINGS.testers.bind(3.1), _on(57.9, -290.75), 180.0, "Testers", 26.0); _says(tests, "TESTERS\nDO NOT TEST", Vector3(0, 1.20, -0.245), 0.0021)
	for i in 5: var j = load("res://scripts/props/weather_jar.gd").new().build(["RAIN", "SNOW", "SUN", "STORM", "WIND"][i], IN); j.position = Vector3(-1.2 + i * 0.6, 0.07, 0.04); tests.add_child(j); made["Jar%d" % i] = j
	_offerings(); var cart := _piece("mirrors", THINGS.mirrors, _on(63.4, -291.4), -62.0, "Mirrors", 30.0); _says(cart, "MIRRORS! HALF PRICE!", Vector3(0.2, 0.34, 0.625), 0.0016)
	var box := _piece("crate", THINGS.crate, _on(64.6, -295.6), -70.0, "Crate", 30.0); _says(box, "SOCKS", Vector3(0, 0.52, 0.335), 0.0034); _says(box, "RETURN TO BEAR", Vector3(0, 0.30, 0.335), 0.0013)
	for q in [[60.3, -297.4, 4.0, 2.3], [57.4, -296.6, 62.0, 1.7]]: _piece("log %.1f" % q[3], THINGS.log_seat.bind(q[3]), _on(q[0], q[1]), q[2], "Log%d" % int(q[0]), 30.0)
	for i in 6: var q: Array = [[56.4, 31.4, -290.6, 3.4, 0.6, "cloth"], [50.0, 32.6, -291.2, 4.2, 0.7, "cloth"], [57.6, 30.4, -297.2, 2.6, 0.5, "cloth"], [48.8, 32.4, -300.0, 3.0, 0.5, "cloth"], [62.6, 29.6, -292.8, 2.4, 0.5, "cloth"], [54.6, 31.2, -294.6, 2.2, 0.45, "cloth"]][i]; _piece("streamer %d" % i, THINGS.streamer.bind(q[3], q[4], q[5]), Vector3(q[0], q[1], q[2]), 40.0 + i * 47.0, "Streamer%d" % i, 40.0)
	var J = load("res://scripts/buildings/joins.gd")
	for q in [[Vector3(45.9, 28.6, -291.2), Vector3(56.6, 28.0, -290.2), 3], [Vector3(56.2, 28.4, -299.6), Vector3(64.6, 27.6, -292.0), 5]]: var n: Node3D = J.string(maker, q[0], q[1], "lanterns", q[2], {"place": PLACE, "snow": 0.0, "sky": 0.1}); n.name = "Lanterns%d" % q[2]; add_child(n)


## The brew, up to an inch below the rim, and what comes up in it.
func _brew(at: Vector3) -> void:
	var brew := MeshInstance3D.new(); brew.name = "FittedCauldronBrew"; var bm := CylinderMesh.new(); bm.top_radius = 0.475; bm.bottom_radius = 0.46; bm.height = 0.03; bm.radial_segments = 28
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.18, 0.34, 0.12); gm.emission_enabled = true; gm.emission = Color(0.12, 0.42, 0.09); gm.emission_energy_multiplier = 0.55; gm.roughness = 0.16; bm.material = gm
	brew.mesh = bm; brew.position = at + Vector3.UP * 1.045; brew.set_meta("rim_height", 1.15); add_child(brew); made["Brew"] = brew
	var p := CPUParticles3D.new(); p.name = "Bubbles"; p.amount = 16; p.lifetime = 1.5; var q := SphereMesh.new(); q.radius = 0.06; q.height = 0.12; q.radial_segments = 12; q.rings = 6
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.40, 0.80, 0.30, 0.75); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.emission_enabled = true; m.emission = Color(0.20, 0.62, 0.22); m.emission_energy_multiplier = 0.4; m.roughness = 0.1; q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.34; p.direction = Vector3.UP; p.spread = 8.0; p.gravity = Vector3(0, 0.15, 0); p.initial_velocity_min = 0.0; p.initial_velocity_max = 0.06
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.5; var c := Curve.new(); for k in [Vector2(0, 0), Vector2(0.75, 0.9), Vector2(0.93, 1.1), Vector2(1, 0)]: c.add_point(k)
	p.scale_amount_curve = c; p.position = at + Vector3.UP * 1.03; p.visibility_range_end = 30.0; add_child(p); made["Bubbles"] = p


## They bring her things. Nothing you could pick up, and nobody's card: only what's on the bench.
func _offerings() -> void:
	var at := _on(57.2, -299.2); var it := _piece("offerings", THINGS.offerings, at, 0.0, "DivinerOfferingBench", 26.0); var label := _says(it, "NO REFUNDS\nON STONING", Vector3(0, 0.30, 0.41), 0.0018); label.name = "NoRefunds"
	var g = maker.piece("street", "incense", Vector3(0.6, 0.8, 0.6), {"place": PLACE, "snow": 0.0, "sky": 0.1}, 26.0); g.position = _on(58.7, -299.0); add_child(g)


## The spring comes out of the back wall, falls into its pond, and what's over goes out by the door.
func _water() -> void:
	var pond := PackedVector2Array(); for i in 44: var a := TAU * i / 44.0; pond.append(Vector2(cos(a), sin(a)) * (LAND.POND.y + 0.06 * sin(a * 5.0) + 0.05 * sin(a * 3.0 + 1.0)))
	var it: Node3D = Liquid.pool({"kind": "water", "outline": pond, "filled": true, "at": Vector3(LAND.POND.x, WATER, LAND.POND.z), "seed": 4}); it.name = "Pond"; add_child(it); made["Pond"] = it
	var from: Vector3 = LAND.SPRING; var fall: Node3D = load("res://scripts/land/long_fall.gd").make(from + Vector3(0, 0.04, 0.25), WATER, Vector2(0.0, 1.0), 0.85, 0.9)
	fall.name = "Spring"; add_child(fall); made["Spring"] = fall; var dim: ShaderMaterial = null
	for m in fall.find_children("Sheet*", "MeshInstance3D", true, false):
		if dim == null: dim = m.material_override.duplicate(); dim.set_shader_parameter("daylight", 0.14)
		m.material_override = dim


## Those who looked. (Nobody's playing them and nobody's lost them: they're only in the way.)
func _guests() -> void:
	for q in [[QUEUE[0], 0.92, 180.0, "cat_frantic", "act", 0.4], [QUEUE[1], 1.08, 176.0, "ram", "fidget", 0.65], [_on(56.55, -298.45), 0.80, 172.0, "rat", "crouch", 0.55]]: statues.append(stone_guest(self, q[0], q[1], deg_to_rad(q[2]), q[3], q[4], q[5], 0.16, null, _footing(q[0])))
	var seller := stone_guest(self, _on(62.6, -290.7), 1.0, deg_to_rad(-120.0), "badger", "act", 0.5, 0.16, null, _footing(_on(62.6, -290.7))); seller.name = "MirrorSalesman"; made["Salesman"] = seller
	var cat := stone_guest(self, _on(63.0, -296.9), 1.0, deg_to_rad(12.0), "cat_honey", "crouch", 0.5, 0.16, load("res://scripts/props/stone_secret.gd").new(), _footing(_on(63.0, -296.9))); cat.name = "StoneCat"; made["Cat"] = cat
	var board := _piece("do not knock", THINGS.notice.bind(1.05, [[1.02, 1.0, 0.28], [0.76, 0.8, 0.18]]), _on(61.75, -297.7), -24.0, "DoNotKnock", 26.0); _says(board, "DO NOT KNOCK", Vector3(0, 1.02, 0.065), 0.0020); _says(board, "(YOU WERE TOLD)", Vector3(0, 0.76, 0.065), 0.0012)


## How deep its foot has to go: by the water the floor's lower on one side.
func _footing(at: Vector3) -> float:
	var low := at.y
	for i in 12: var u := Vector2.from_angle(i * TAU / 12.0) * 0.6; low = minf(low, LAND.floor_y(Vector2(at.x + u.x, at.z + u.y)))
	return 0.12 + snappedf(at.y - low + 0.02, 0.04)


## Someone who's been about, as stone: their own shape in the middle of what they were doing (petrified_guest.gd), on a foot of rock.
static func stone_guest(on: Node3D, at: Vector3, size: float, turn: float, kind: String, clip: String, phase: float, daylight := 0.16, body: StaticBody3D = null, deep := 0.12) -> Node3D:
	if body == null: body = StaticBody3D.new()
	body.name = "Petrified_" + kind; body.position = at; body.rotation.y = turn; body.set_meta("support_depth", deep)
	var stone := ShaderMaterial.new(); stone.shader = load("res://shaders/petrified.gdshader"); stone.set_shader_parameter("close", load("res://assets/textures/land/close.webp")); stone.set_shader_parameter("close_n", load("res://assets/textures/land/close_n.webp"))
	stone.set_shader_parameter("daylight", daylight); stone.set_shader_parameter("dice", fposmod(at.x * 0.7 + at.z * 1.3, 1.0)); stone.set_shader_parameter("moss", 0.5 + 0.12 * sin(at.x * 5.0))
	var foot: Node3D = load("res://scripts/buildings/building_maker.gd").own("stone guest's foot %.2f %.2f" % [size, deep], {"style": "house", "seed": 5, "place": PLACE, "snow": 0.0, "sky": daylight}, THINGS.plinth.bind(size, deep), 40.0); foot.name = "Foot"; body.add_child(foot)
	var col := CollisionShape3D.new(); var shape := CapsuleShape3D.new(); shape.radius = 0.35 * size; shape.height = 1.5 * size; col.shape = shape; col.position.y = 0.75 * size; body.add_child(col)
	var ready_ := func() -> void:
		var ok: bool = load("res://scripts/petrified_guest.gd").build(body, kind, clip, phase, 1.38 * size, 0.78 * size, stone); body.set_meta("petrified_ready", ok)
		for m in body.find_children("*", "MeshInstance3D", true, false): m.lod_bias = 3.0      # (they're to be looked at)
		if not ok: push_warning("Medusa statue could not bake: " + kind)
	body.ready.connect(ready_); on.add_child(body); return body


## What'll grow without any sun: ferns round the water and along the foot of the walls, moss hanging where it's wet.
func _green() -> void:
	var P = load("res://scripts/land/plants.gd"); var paint: Material = P.paint_one(Vector4(0.4, 0.0, 0.1, 1.0)); var r := RandomNumberGenerator.new(); r.seed = 5; var farm = load("res://scripts/world/farm_land.gd"); var some := [[], [], []]; var fine = load("res://scripts/visual/how_fine.gd")
	for k in 900:
		var p := Vector2(r.randf_range(37.0, 66.5), r.randf_range(-301.0, -287.0)); var into: float = farm._in(LAND.HOLLOW, p); var pond := p.distance_to(Vector2(LAND.POND.x, LAND.POND.z)) - LAND.POND.y; var rill: float = farm._along(LAND.RILL, p)
		var near := minf(minf(pond, rill - 0.5), (into - 1.15) * 1.3); if into < 1.15 or pond < 0.05 or rill < 0.62 or near > 0.75 or LAND._trodden(p) < 1.15 or (p.x < 46.2 and p.x > 38.4 and p.y < -290.6) or p.distance_to(Vector2(CENTER.x + 0.4, CENTER.z)) < 2.5: continue
		var which := 0 if r.randf() < 0.30 else 1 + r.randi() % 2; var apart: float = [0.62, 0.30, 0.30][which]
		if some.any(func(l): return l.any(func(q): return q[0].distance_to(p) < apart)): continue
		some[which].append([p, r.randf_range(0.65, 1.25) if which == 0 else r.randf_range(0.7, 1.3), r.randf() * TAU])
	for w in 3:
		var l: Array = some[w].slice(0, int(fine.swap(some[w].size(), some[w].size() * 0.45))); if l.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = P.fern(3) if w == 0 else P.tuft(w + 2); mm.instance_count = l.size()
		for i in l.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, l[i][2]).scaled(Vector3.ONE * l[i][1]), _on(l[i][0].x, l[i][0].y, -0.04)))
		var m := MultiMeshInstance3D.new(); m.name = "Grown%d" % w; m.multimesh = mm; m.material_override = paint; m.visibility_range_end = 32.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); made["Grown%d" % w] = l.size()


## Nine lamps in all, with the house's, and none of them reaches far: what comes in with the water, green over the pot, violet behind the counter, warm by the bridge and the fire, and a light in a box that ought not to have one.
func _lights() -> void:
	for q in [["Door", Vector3(52.6, 26.4, -287.9), Color(0.62, 0.82, 1.0), 1.5, 9.5], ["Pot", _on(46.7, -290.9, 1.75), Color(0.43, 0.92, 0.50), 1.3, 5.2], ["Bridge", Vector3(51.6, 27.2, -291.4), Color(1.0, 0.58, 0.28), 1.3, 8.0],
			["Spring", Vector3(53.8, 26.0, -297.4), Color(0.42, 0.80, 0.86), 0.9, 7.5], ["Audience", Vector3(61.4, 27.2, -293.6), Color(1.0, 0.62, 0.34), 3.4, 11.0], ["Counter", Vector3(48.4, 26.1, -299.2), Color(0.70, 0.42, 1.0), 1.1, 5.5], ["Crate", _on(64.4, -295.4, 0.9), Color(0.30, 1.0, 0.62), 0.9, 3.4]]:
		var o := OmniLight3D.new(); o.name = q[0] + "Light"; o.position = q[1]; o.light_color = q[2]; o.light_energy = q[3]; o.omni_range = q[4]; o.omni_attenuation = 1.1; o.distance_fade_enabled = true; o.distance_fade_begin = 45.0; o.distance_fade_length = 10.0; add_child(o); made[o.name] = o
