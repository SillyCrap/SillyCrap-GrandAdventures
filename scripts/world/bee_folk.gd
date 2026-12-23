extends Node3D
## The little bees of Bee-lantis. There's one Queen (she's down in her cave: folk.gd) and all these are hers: workers, and none of the stinky ones, who live in the Jadeite Mine
## (scripts/props/mine_bee.gd). Two lots of them:
##   the traffic: bee-lines through the air between the hives, the towers and the islands. The shader flies them (shaders/bee_folk.gdshaderinc); lanes() finds ways round the houses.
##   the townsbees: each has a job where the players walk, looks up when somebody comes by, tags along for a bit, gets knocked tumbling if you run into it, and if you stand still
##   long enough one comes and sits on your head.
## Everything's in the city's own metres (scripts/bee_latis_arrival.gd). They're only for show: every machine flies its own.
const HOW := preload("res://scripts/visual/how_fine.gd")
const SYNTH := preload("res://scripts/synth.gd")
const LANES := 40
enum { NOTHING, PAIL, LANTERN, BROOM, DIPPER, SMOKE, LETTER }                 # what one's carrying (UV2.x)
## Parts (UV.x): 0 its velvet middle, 1 the striped end, 2 head, 3 eyes, 4 the shine in them, 5 wings, 6 legs and feelers, 7 cheeks, 8 straw hat, 9 wood, 10 honey, 11 lantern, 12 broom, 13 scarf, 14 paper, 15 ember

const LOW := -5.77; const MID := -2.20; const TOP := 1.60
## Who does what where: [job, where, which way it faces (degrees), and where to for the ones who carry].
const JOBS := [
	["guard", Vector3(-1.55, 1.75, -2.5), 0.0], ["guard", Vector3(1.55, 1.75, -2.5), 0.0], ["nap", Vector3(4.92, 1.80, -0.6), 100.0],
	["lamp", Vector3(3.4, -0.2, -13.0), 90.0], ["lamp", Vector3(-1.4, -2.0, -26.0), -90.0],
	["guard", Vector3(0.0, LOW + 1.8, -40.4), 0.0], ["guard", Vector3(4.9, LOW + 1.8, -40.4), 0.0],
	["ring", Vector3(1.3, LOW + 1.7, -44.9), -150.0], ["sweep", Vector3(-3.9, LOW + 0.75, -44.4), 40.0], ["sweep", Vector3(11.4, LOW + 0.75, -48.0), -30.0], ["sweep", Vector3(-10.6, LOW + 0.75, -48.6), 10.0],
	["stir", Vector3(-2.2, LOW + 0.85, -51.0), 90.0], ["stir", Vector3(2.4, LOW + 0.85, -51.6), -90.0], ["stir", Vector3(0.3, LOW + 0.85, -49.7), 180.0],
	["carry", Vector3(-3.2, LOW + 1.0, -51.0), 0.0, Vector3(-11.3, LOW + 1.5, -49.6)], ["carry", Vector3(3.2, LOW + 1.0, -51.2), 0.0, Vector3(11.6, LOW + 1.5, -49.4)], ["carry", Vector3(1.2, LOW + 1.0, -49.2), 0.0, Vector3(2.6, LOW + 1.9, -43.4)],
	["chat", Vector3(-8.2, LOW + 1.25, -46.4), 55.0], ["chat", Vector3(-7.2, LOW + 1.35, -47.1), -125.0], ["chat", Vector3(15.4, LOW + 1.3, -49.0), 80.0], ["chat", Vector3(16.6, LOW + 1.2, -48.9), -100.0],
	["polish", Vector3(-6.0, LOW + 1.35, -42.95), 180.0], ["polish", Vector3(13.3, LOW + 2.35, -45.4), 200.0],
	["smoke", Vector3(-24.0, -2.35, -45.6), 60.0], ["ring", Vector3(-24.9, -2.1, -44.4), -150.0], ["smoke", Vector3(24.2, -0.75, -45.8), -40.0], ["ring", Vector3(27.1, -0.5, -44.4), -150.0],
	["post", Vector3(-6.0, LOW + 1.4, -52.6), 0.0, Vector3(-6.4, MID + 1.6, -61.4)], ["post", Vector3(6.6, MID + 1.4, -60.8), 0.0, Vector3(7.0, TOP + 1.6, -71.4)],
	["sweep", Vector3(-7.2, MID + 0.75, -60.6), 20.0], ["stir", Vector3(-1.7, MID + 0.85, -62.3), 90.0], ["stir", Vector3(1.8, MID + 0.85, -62.0), -90.0],
	["carry", Vector3(-2.4, MID + 1.0, -61.8), 0.0, Vector3(-10.4, MID + 1.5, -62.9)], ["carry", Vector3(2.6, MID + 1.0, -62.0), 0.0, Vector3(10.6, MID + 1.5, -63.0)],
	["smoke", Vector3(9.4, MID + 1.0, -60.2), 150.0], ["smoke", Vector3(10.5, MID + 1.1, -59.7), 210.0], ["chat", Vector3(-9.4, MID + 1.3, -59.6), 70.0], ["chat", Vector3(-8.2, MID + 1.2, -59.3), -110.0],
	["sweep", Vector3(6.6, TOP + 0.75, -72.6), -20.0], ["stir", Vector3(-1.6, TOP + 0.85, -71.2), 90.0], ["stir", Vector3(1.6, TOP + 0.85, -71.0), -90.0], ["guard", Vector3(-5.0, TOP + 2.5, -75.6), 0.0], ["guard", Vector3(5.0, TOP + 2.5, -75.6), 0.0],
	["nap", Vector3(-6.7, TOP + 1.25, -66.4), 30.0], ["post", Vector3(-3.4, TOP + 1.5, -72.4), 0.0, Vector3(-9.0, TOP + 1.7, -74.4)], ["lamp", Vector3(-15.9, -4.0, -43.0), 0.0], ["lamp", Vector3(16.2, -2.2, -43.0), 0.0],
]
const TOOL := {"sweep": BROOM, "stir": DIPPER, "carry": PAIL, "lamp": LANTERN, "smoke": SMOKE, "post": LETTER}
## Where the lines go from and to.
const STOPS := [Vector3(-12.0, LOW + 6.0, -50.2), Vector3(12.2, LOW + 6.6, -50.4), Vector3(-20.7, LOW + 13.0, -52.6), Vector3(20.9, LOW + 16.4, -53.0), Vector3(0, LOW + 1.6, -51.2), Vector3(0, MID + 1.6, -62.2), Vector3(0, TOP + 1.8, -71.2), Vector3(-10.4, MID + 3.4, -62.6), Vector3(10.6, MID + 3.4, -62.8),
	Vector3(-14.6, MID + 7.2, -72.6), Vector3(15.2, MID + 5.4, -73.0), Vector3(-10.6, TOP + 12.2, -77.4), Vector3(10.6, TOP + 12.2, -77.4), Vector3(0, TOP + 9.2, -76.6), Vector3(2.44, LOW + 4.8, -39.6), Vector3(-26, 1.6, -39.6), Vector3(26, 3.2, -39.6), Vector3(-39.6, 5.5, -74.6), Vector3(39.4, 6.0, -76.6), Vector3(20.0, 22.0, -107.6), Vector3(37.0, 19.5, -54.4), Vector3(-15.0, -1.8, -20.6), Vector3(18.0, 4.0, -22.0), Vector3(-5.8, 3.4, -4.0), Vector3(5.8, 3.4, -4.0), Vector3(-42.3, 3.4, -58.6), Vector3(-22.0, 10.0, -100.0)]
## What's in the way: [x, z, how wide, how high up it goes]
const HOUSES := [Vector4(-12.3, -53.4, 3.6, 3.4), Vector4(12.5, -53.6, 3.8, 4.4), Vector4(-20.7, -52.6, 2.7, 7.6), Vector4(20.9, -53.0, 2.8, 10.8), Vector4(-15.0, -66.4, 4.8, 7.0), Vector4(15.0, -66.4, 4.8, 7.0), Vector4(-17.8, -74.0, 3.9, 10.0), Vector4(18.0, -74.2, 3.5, 7.4), Vector4(-10.6, -77.4, 2.4, 13.0), Vector4(10.6, -77.4, 2.4, 13.0), Vector4(0, -83.4, 7.6, 40.0), Vector4(-43, -80, 4.4, 24.0), Vector4(43, -82, 4.4, 22.0), Vector4(23, -112, 3.8, 38.0), Vector4(40.5, -57, 3.0, 28.0), Vector4(-16.5, -22.5, 1.9, 1.0), Vector4(20, -20.5, 2.0, 7.0), Vector4(-26, -43.7, 3.6, 3.2), Vector4(26, -43.7, 3.6, 4.8)]

static var _made := {}

var bees: Array = []; var crowd: MultiMesh; var clock := 0.0; var turn := 0
var _still := {}; var _hum: AudioStreamPlayer3D; var _said := -9.0

class Bee:
	var job := ""; var home := Vector3.ZERO; var far_ := Vector3.ZERO; var face := 0.0; var dice := 0.0; var tool := 0
	var at := Vector3.ZERO; var fast := Vector3.ZERO; var yaw := 0.0; var lean := 0.0; var roll := 0.0; var spin := 0.0
	var dizzy := 0.0; var with_: Node3D; var tag := 0.0; var sits := false; var bored := 0.0; var late := 0.0


func build() -> Node3D:
	name = "BeeFolk"; add_to_group("bee_folk"); var r := RandomNumberGenerator.new(); r.seed = 23
	_traffic(r); var jobs: Array = []
	for i in JOBS.size(): if not HOW.lite or i % 5 != 3: jobs.append(JOBS[i])
	crowd = _lot("Townsbees", worker(1 if HOW.lite else 2), jobs.size(), false)
	for i in jobs.size():
		var q: Array = jobs[i]; var b := Bee.new(); b.job = q[0]; b.home = q[1]; b.far_ = q[3] if q.size() > 3 else q[1]; b.face = deg_to_rad(q[2]); b.yaw = b.face; b.dice = r.randf() * 0.98; b.tool = TOOL.get(b.job, 0); b.at = b.home; bees.append(b); _show(i, b)
	_hum = AudioStreamPlayer3D.new(); _hum.name = "Hum"; var clip: AudioStreamOggVorbis = load("res://assets/audio/bees/bee_hum_loop.ogg"); clip.loop = true; _hum.stream = clip; _hum.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"; _hum.volume_db = -21.0; _hum.unit_size = 4.0; _hum.max_distance = 26.0; add_child(_hum)
	return self


func _lot(title: String, mesh: Mesh, many: int, traffic: bool) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = many
	for i in many: mm.set_instance_color(i, Color.WHITE); mm.set_instance_transform(i, Transform3D.IDENTITY)
	var m := MultiMeshInstance3D.new(); m.name = title; m.multimesh = mm; m.custom_aabb = AABB(Vector3(-62, -14, -125), Vector3(124, 62, 130)); m.set_meta("traffic", traffic)
	if traffic or HOW.lite: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); return mm


# ------------------------------------------------------------------ the traffic

static func _clear(a: Vector3, b: Vector3, over: float) -> bool:
	for k in range(1, 24):
		var t := k / 24.0; var p := a.lerp(b, t); p.y += over * pow(sin(PI * t), 0.8)
		if t < 0.10 or t > 0.90: continue
		for h: Vector4 in HOUSES: if p.y < h.w + 1.0 and Vector2(p.x - h.x, p.z - h.y).length() < h.z + 1.3: return false
	return true


## Ways from stop to stop that don't go through anybody's house: [from, to, how high over].
static func lanes(many: int, r: RandomNumberGenerator) -> Array:
	var out := []; var tries := 0
	while out.size() < many and tries < 4000:
		tries += 1; var i: int = out.size() % STOPS.size() if tries % 3 else r.randi() % STOPS.size(); var j := r.randi() % STOPS.size(); var a: Vector3 = STOPS[i]; var b: Vector3 = STOPS[j]; var d := a.distance_to(b)
		if i == j or d < 9.0 or d > 62.0: continue
		for over in [1.4, 3.0, 5.5, 9.0]:
			if _clear(a, b, over):
				out.append([a, b, over]); break
	return out


func _traffic(r: RandomNumberGenerator) -> void:
	var ways := lanes(16 if HOW.lite else LANES, r); var each := 5 if HOW.lite else 8; var from := PackedVector4Array(); var to := PackedVector4Array()
	for q in ways: from.append(Vector4(q[0].x, q[0].y, q[0].z, q[2])); to.append(Vector4(q[1].x, q[1].y, q[1].z, 4.2 / (2.0 * q[0].distance_to(q[1])) * r.randf_range(0.8, 1.25)))
	while from.size() < LANES: from.append(from[0]); to.append(to[0])
	var mm := _lot("Traffic", worker(0), ways.size() * each, true)
	for i in mm.instance_count: mm.set_instance_custom_data(i, Color((i / each + 0.5) / LANES, fmod((i % each) * 0.045 + (0.5 if (i % each) * 2 >= each else 0.0) + r.randf() * 0.022 + (i / each) * 0.37, 1.0), r.randf() * 0.98, [NOTHING, PAIL, NOTHING, LETTER, LANTERN, PAIL][r.randi() % 6] / 16.0))
	for k in mm.mesh.get_surface_count(): var paint: ShaderMaterial = mm.mesh.surface_get_material(k); paint.set_shader_parameter("traffic", true); paint.set_shader_parameter("from_", from); paint.set_shader_parameter("to_", to)


# ------------------------------------------------------------------ the townsbees

func _show(i: int, b: Bee) -> void:
	var turned := Basis(Vector3.UP, b.yaw + PI) * Basis(Vector3.RIGHT, -b.lean) * Basis(Vector3.BACK, b.roll); crowd.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * (0.46 + 0.10 * b.dice)), b.at))
	var naps: bool = b.job == "nap" and not is_instance_valid(b.with_) and b.dizzy <= 0.0; crowd.set_instance_custom_data(i, Color(b.tool / 16.0, b.dice, 0.0 if naps or b.sits else 1.0, 1.0 if naps else 0.0))


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	clock += dt; turn += 1; var who := []; var near := INF; var hum := _hum.position
	for p in get_tree().get_nodes_in_group("pet"):
		if not p.is_inside_tree() or p.get("fainted") == true: continue
		var at := to_local(p.global_position); if absf(at.x) > 60.0 or at.z > 8.0 or at.z < -115.0: continue
		var v: Vector3 = p.velocity if p is CharacterBody3D else Vector3.ZERO; _still[p] = _still.get(p, 0.0) + dt if v.length() < 0.5 else 0.0; who.append([p, at, v, p.body_h if p.get("body_h") != null else 1.1])
	for p in _still.keys(): if not is_instance_valid(p): _still.erase(p)
	for i in bees.size():
		var b: Bee = bees[i]; b.late += dt; var close: Array = []; var far := INF
		for q in who: var d: float = b.at.distance_to(q[1] + Vector3.UP * q[3] * 0.6); if d < far: far = d; close = q
		if far < near: near = far; hum = b.at
		if far > 32.0 and (i + turn) % 4: continue                                                    # (nobody's looking that closely)
		_live(b, minf(b.late, 0.12), close, far); b.late = 0.0; _show(i, b)
	_hum.position = _hum.position.lerp(hum, minf(dt * 4.0, 1.0)); var on := near < 24.0; if on != _hum.playing: _hum.playing = on


func _live(b: Bee, dt: float, close: Array, far: float) -> void:
	var t := clock + b.dice * 60.0; b.bored = maxf(b.bored - dt, 0.0)
	if b.dizzy > 0.0:                                                                                 # head over heels, then a shake, and back to work
		b.dizzy -= dt; b.fast = b.fast * exp(-1.9 * dt); b.at += b.fast * dt; b.roll += b.spin * dt; b.spin *= exp(-1.1 * dt); if b.dizzy <= 0.0: b.roll = 0.0
		return
	if not close.is_empty():
		var p: Node3D = close[0]; var v: Vector3 = close[2]
		if far < 0.95 and v.length() > 3.4 and b.with_ != p:
			_knock(b, close); return
		if far < 0.75 and v.length() > 0.8 and b.with_ != p: b.fast += (b.at - (close[1] as Vector3 + Vector3.UP * close[3] * 0.6)).normalized() * 14.0 * dt      # (only walking: it gets out of the way)
		if b.with_ == null and b.bored <= 0.0 and far < 4.5 and b.job != "guard" and _tagging(p) < 3: b.with_ = p; b.tag = 6.0 + 9.0 * b.dice
	var goal := b.home; var look := b.face; var quick := 3.0
	if b.with_ != null and (not is_instance_valid(b.with_) or not b.with_.is_inside_tree() or b.tag <= 0.0 or b.at.distance_to(b.home) > 16.0): b.with_ = null; b.sits = false; b.bored = 10.0 + 14.0 * b.dice
	if b.with_ != null:                                                                               # tagging along
		b.tag -= dt; var p := b.with_; var at := to_local(p.global_position); var tall: float = p.body_h if p.get("body_h") != null else 1.1; var still: float = _still.get(p, 0.0); var a := t * 1.3 + b.dice * TAU
		if still > 4.0 and not b.sits and _sitting(p) == null: b.sits = true; b.tag = 18.0 + 10.0 * b.dice
		if b.sits and still <= 0.0: b.sits = false; _say(b, 1.25)
		goal = at + Vector3.UP * (tall + 0.10) if b.sits else at + Vector3(sin(a) * 1.15, tall * 0.85 + 0.22 * sin(t * 2.1), cos(a) * 1.15); quick = 9.0 if b.sits else 4.5; look = p.global_rotation.y - global_rotation.y if b.sits else atan2(at.x - b.at.x, at.z - b.at.z)
	else:
		match b.job:
			"sweep": goal += Basis(Vector3.UP, b.face) * Vector3(sin(t * 0.35) * 1.4, 0.03 * sin(t * 5.0), 0.12 * sin(t * 5.0)); look += 0.30 * sin(t * 5.0)
			"stir": goal += Vector3(sin(t * 1.5) * 0.22, 0.05 * sin(t * 3.0), cos(t * 1.5) * 0.22)
			"carry", "post":
				var u := fposmod(t * (0.075 if b.job == "carry" else 0.06), 1.0); var go := smoothstep(0.08, 0.42, u) - smoothstep(0.58, 0.92, u); goal = b.home.lerp(b.far_, go) + Vector3.UP * sin(PI * go) * 1.3; var way := (b.far_ - b.home) * (1.0 if u < 0.5 else -1.0); look = atan2(way.x, way.z); quick = 5.0
			"lamp": goal += Vector3(sin(t * 0.5) * 0.9, 0.2 * sin(t * 1.1), cos(t * 0.4) * 0.5); look += 0.5 * sin(t * 0.4)
			"polish": goal += Vector3(sin(t * 7.0) * 0.06, 0.05 * cos(t * 7.0), 0.0)
			"nap": b.roll = lerpf(b.roll, 0.10 * sin(t * 1.2), minf(dt * 3.0, 1.0))
			"ring": goal += Vector3(0.0, 0.10 * sin(t * 2.0), 0.0); look += 0.7 * sin(t * 0.6)
			"smoke": goal += Vector3(0.05 * sin(t * 0.9), 0.10 * sin(t * 0.8), 0.0); b.roll = 0.22 * sin(t * 0.7)
			_: goal += Vector3(0.04 * sin(t * 1.3), 0.07 * sin(t * 2.3), 0.0)
		if far < 5.5 and b.job != "nap" and b.job != "carry" and b.job != "post": look = atan2(close[1].x - b.at.x, close[1].z - b.at.z)      # (who's that?)
	b.fast = b.fast.lerp((goal - b.at) * quick, minf(dt * 5.0, 1.0)).limit_length(7.5); b.at += b.fast * dt; b.yaw = lerp_angle(b.yaw, look, minf(dt * 5.0, 1.0)); b.lean = lerpf(b.lean, clampf(Vector2(b.fast.x, b.fast.z).length() * 0.09, 0.0, 0.5), minf(dt * 6.0, 1.0))
	if b.job != "nap" and b.job != "smoke": b.roll = lerpf(b.roll, 0.0, minf(dt * 6.0, 1.0))


func _tagging(p: Node3D) -> int:
	var n := 0
	for b: Bee in bees: n += int(b.with_ == p)
	return n


func _sitting(p: Node3D) -> Bee:
	for b: Bee in bees: if b.sits and b.with_ == p: return b
	return null


## Somebody's run into it.
func _knock(b: Bee, by: Array) -> void:
	var v: Vector3 = global_basis.inverse() * (by[2] as Vector3); b.fast = v * 0.9 + Vector3(randf_range(-1.5, 1.5), 2.6, randf_range(-1.5, 1.5)); b.spin = randf_range(13.0, 19.0) * (1.0 if randf() < 0.5 else -1.0); b.dizzy = 1.5; b.bored = 12.0; b.with_ = null; b.sits = false; _say(b, 1.7)


## Something loud close by: they're blown back, and look to see what it was.
func startled(at: Vector3, hard: float) -> void:
	for b: Bee in bees:
		var off := b.at - to_local(at); var far := off.length(); if far > 6.0 or b.dizzy > 0.0: continue
		b.fast += (off.normalized() + Vector3.UP * 0.4) * hard * 5.0 * (1.0 - far / 6.0); b.sits = false


func _say(b: Bee, pitch: float) -> void:
	if clock - _said < 0.12: return
	_said = clock; var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(SYNTH.peep(), to_global(b.at), -9.0, pitch * (0.92 + 0.2 * b.dice), "SFX", 22.0, 3.0)


# ------------------------------------------------------------------ what one looks like

## A bee about a metre long, nose along -z: its body (with everything any of them might be carrying), and its wings. [fine]: 2 to look at close to, 1 for phones, 0 for the traffic.
static func worker(fine: int) -> ArrayMesh:
	if fine == 0: return _tiny()
	var plain := fine == 1; var key := "plain" if plain else "near"; var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}; var N := 9 if plain else 18; var M := 5 if plain else 10; var few := 4 if plain else 6
	if _made.has(key): return _made[key]
	_ball(d, Vector3(0, 0, 0.0), Vector3(0.200, 0.190, 0.185), Basis.IDENTITY, 0, 0, N, M); _ball(d, Vector3(0, -0.045, 0.300), Vector3(0.215, 0.205, 0.290), Basis(Vector3.RIGHT, 0.22), 1, 0, N, M + 4); _ball(d, Vector3(0, 0.050, -0.235), Vector3(0.185, 0.175, 0.160), Basis.IDENTITY, 2, 0, N, M)
	for e in [-1.0, 1.0]:
		_ball(d, Vector3(e * 0.105, 0.070, -0.325), Vector3(0.068, 0.088, 0.052), Basis(Vector3.UP, -e * 0.50) * Basis(Vector3.RIGHT, 0.10), 3, 0, N - 2, M); _ball(d, Vector3(e * 0.108, 0.108, -0.374), Vector3(0.019, 0.023, 0.010), Basis(Vector3.UP, -e * 0.4), 4, 0, 6, 4); _ball(d, Vector3(e * 0.150, -0.010, -0.312), Vector3(0.034, 0.024, 0.018), Basis(Vector3.UP, -e * 0.75), 7, 0, 7, 4)
		_tube(d, [Vector3(e * 0.055, 0.195, -0.270), Vector3(e * 0.085, 0.300, -0.330), Vector3(e * 0.125, 0.345, -0.410)], 0.013, 6, 0, few - 1); _ball(d, Vector3(e * 0.130, 0.350, -0.422), Vector3.ONE * 0.030, Basis.IDENTITY, 6, 0, few, few - 1)
		for k in 3: var z := -0.10 + 0.085 * k; _tube(d, [Vector3(e * 0.120, -0.120, z), Vector3(e * 0.185, -0.215, z - 0.02 + 0.02 * k), Vector3(e * 0.150, -0.300, z + 0.01)], 0.019, 6, 0, few - 1); if not plain: _ball(d, Vector3(e * 0.147, -0.310, z), Vector3(0.028, 0.022, 0.034), Basis.IDENTITY, 6, 0, 7, 4)
	if not plain:
		_tube(d, [Vector3(-0.045, -0.012, -0.392), Vector3(0.0, -0.032, -0.396), Vector3(0.045, -0.012, -0.392)], 0.008, 6, 0, 5)             # a smile
		for k in 26: var a := TAU * k / 26.0; var o := Vector3(sin(a), cos(a), 0); _cone(d, o * 0.150 + Vector3(0, 0.01, -0.105), o * (0.225 + 0.018 * (k % 3)) + Vector3(0, 0.0, -0.075 + 0.05 * (k % 2)), 0.040, 0, 0, 5)      # fluff round its neck
		_cone(d, Vector3(0, -0.115, 0.560), Vector3(0, -0.150, 0.640), 0.022, 6, 0, 6)
	# a scarf on the ones with something to do out in the wind; a pail of honey, a lantern on a stick, a broom, a dipper, a honey roll, a letter
	for q in [PAIL, LANTERN, LETTER]: _ring(d, Vector3(0, 0.005, -0.118), 0.158, 0.036, 13, q, N); _tube(d, [Vector3(0.10, 0.13, -0.10), Vector3(0.16, 0.19, 0.05), Vector3(0.14, 0.17, 0.22)], 0.034, 13, q, few)
	_cup(d, Vector3(0, -0.560, -0.040), 0.115, 0.145, 0.175, 9, PAIL, N); _ball(d, Vector3(0, -0.392, -0.040), Vector3(0.130, 0.042, 0.130), Basis.IDENTITY, 10, PAIL, N, 5); _ball(d, Vector3(0.118, -0.450, -0.075), Vector3(0.028, 0.075, 0.026), Basis.IDENTITY, 10, PAIL, few, 5)
	for e in [-1.0, 1.0]: _tube(d, [Vector3(e * 0.140, -0.395, -0.040), Vector3(e * 0.085, -0.300, -0.040), Vector3(0, -0.262, -0.040)], 0.012, 6, PAIL, 4)
	_tube(d, [Vector3(0.150, -0.300, 0.10), Vector3(0.150, -0.265, -0.30), Vector3(0.150, -0.235, -0.56)], 0.016, 9, LANTERN, few); _tube(d, [Vector3(0.150, -0.235, -0.55), Vector3(0.150, -0.330, -0.55)], 0.007, 6, LANTERN, 4); _ball(d, Vector3(0.150, -0.425, -0.55), Vector3(0.098, 0.100, 0.098), Basis.IDENTITY, 11, LANTERN, N, M)
	_tube(d, [Vector3(0.10, 0.10, -0.30), Vector3(0.05, -0.30, -0.33), Vector3(0.0, -0.66, -0.36)], 0.018, 9, BROOM, few); _cone(d, Vector3(-0.005, -1.02, -0.385), Vector3(0.005, -0.60, -0.355), 0.130, 12, BROOM, N); _cone(d, Vector3(0, 0.195, -0.225), Vector3(0, 0.355, -0.215), 0.270, 8, BROOM, N + 5)       # (and a straw hat: it's sunny work)
	_tube(d, [Vector3(0.03, 0.02, -0.36), Vector3(0.03, -0.30, -0.40), Vector3(0.03, -0.62, -0.44)], 0.018, 9, DIPPER, few)
	for k in 5: var w: float = [0.055, 0.085, 0.095, 0.085, 0.055][k]; _ball(d, Vector3(0.03, -0.640 - 0.045 * k, -0.442 - 0.005 * k), Vector3(w, 0.020, w), Basis.IDENTITY, 10 if k > 2 else 9, DIPPER, N - 2, 4)
	_tube(d, [Vector3(0.030, -0.030, -0.385), Vector3(0.075, -0.040, -0.505), Vector3(0.105, -0.030, -0.590)], 0.024, 14, SMOKE, few); _ball(d, Vector3(0.110, -0.028, -0.602), Vector3.ONE * 0.027, Basis.IDENTITY, 15, SMOKE, few, 5)
	_box(d, Vector3(0, -0.340, -0.170), Vector3(0.300, 0.018, 0.200), Basis(Vector3.RIGHT, 0.35), 14, LETTER); _ball(d, Vector3(0, -0.325, -0.175), Vector3(0.030, 0.014, 0.030), Basis(Vector3.RIGHT, 0.35), 13, LETTER, 9, 4)
	var mesh := ArrayMesh.new(); _keep(mesh, d); var wings := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}
	for e in [-1.0, 1.0]: for q in [[Vector3(0.06, 0.165, -0.02), Vector3(0.50, 0.300, 0.060), 0.150], [Vector3(0.06, 0.150, 0.06), Vector3(0.36, 0.235, 0.235), 0.110]]: _wing(wings, q[0] * Vector3(e, 1, 1), q[1] * Vector3(e, 1, 1), q[2], 10 if plain else 22)
	_keep(mesh, wings)
	for k in 2: var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/bee_folk_wings.gdshader" if k else "res://shaders/bee_folk.gdshader"); mesh.surface_set_material(k, paint)
	_made[key] = mesh; return mesh


static func _tiny() -> ArrayMesh:
	var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}; const N := 8; const M := 5
	_ball(d, Vector3.ZERO, Vector3(0.200, 0.190, 0.185), Basis.IDENTITY, 0, 0, N, 4); _ball(d, Vector3(0, -0.045, 0.300), Vector3(0.215, 0.205, 0.290), Basis(Vector3.RIGHT, 0.22), 1, 0, N, 6); _ball(d, Vector3(0, 0.050, -0.235), Vector3(0.185, 0.175, 0.160), Basis.IDENTITY, 2, 0, N, 4)
	for e in [-1.0, 1.0]: _ball(d, Vector3(e * 0.105, 0.070, -0.325), Vector3(0.068, 0.088, 0.052), Basis(Vector3.UP, -e * 0.50), 3, 0, 5, 3); _tube(d, [Vector3(e * 0.12, -0.12, 0), Vector3(e * 0.16, -0.30, 0.02)], 0.03, 6, 0, 3); _tube(d, [Vector3(e * 0.055, 0.195, -0.270), Vector3(e * 0.125, 0.345, -0.410)], 0.018, 6, 0, 3)
	_cup(d, Vector3(0, -0.560, -0.040), 0.115, 0.145, 0.175, 9, PAIL, 7); _ball(d, Vector3(0, -0.392, -0.040), Vector3(0.130, 0.042, 0.130), Basis.IDENTITY, 10, PAIL, 7, 3); _ball(d, Vector3(0, -0.425, -0.04), Vector3(0.12, 0.13, 0.12), Basis.IDENTITY, 11, LANTERN, 7, 5); _box(d, Vector3(0, -0.340, -0.170), Vector3(0.300, 0.030, 0.200), Basis(Vector3.RIGHT, 0.35), 14, LETTER)
	var mesh := ArrayMesh.new(); _keep(mesh, d); var wings := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}
	for e in [-1.0, 1.0]: _wing(wings, Vector3(e * 0.06, 0.165, 0.02), Vector3(e * 0.48, 0.290, 0.130), 0.17, 8)
	_keep(mesh, wings)
	for k in 2: var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/bee_folk_wings.gdshader" if k else "res://shaders/bee_folk.gdshader"); mesh.surface_set_material(k, paint)
	return mesh


static func _keep(mesh: ArrayMesh, d: Dictionary) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = d.v; a[Mesh.ARRAY_NORMAL] = d.n; a[Mesh.ARRAY_TEX_UV] = d.u; a[Mesh.ARRAY_TEX_UV2] = d.w; a[Mesh.ARRAY_INDEX] = d.i; mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


static func _point(d: Dictionary, v: Vector3, n: Vector3, part: float, along: float, tool: float) -> void: d.v.append(v); d.n.append(n.normalized()); d.u.append(Vector2(part, along)); d.w.append(Vector2(tool, 0))
static func _tri(d: Dictionary, a: int, b: int, c: int) -> void:                       # (whichever way round shows its outside)
	var v: PackedVector3Array = d.v; var n: Vector3 = d.n[a] + d.n[b] + d.n[c]; var out := (v[b] - v[a]).cross(v[c] - v[a]).dot(n) < 0.0; d.i.append_array(PackedInt32Array([a, b, c] if out else [a, c, b]))


static func _ball(d: Dictionary, at: Vector3, big: Vector3, turned: Basis, part: int, tool: int, n: int, m: int) -> void:
	var k: int = d.v.size()
	for j in m + 1: for i in n + 1: var a := PI * j / m; var b := TAU * i / n; var o := Vector3(sin(a) * sin(b), sin(a) * cos(b), -cos(a)); _point(d, at + turned * (o * big), turned * (o / big), part, float(j) / m if part != 3 else 0.5 - 0.5 * o.y, tool)
	for j in m:
		for i in n:
			var q := k + j * (n + 1) + i
			if j > 0: _tri(d, q, q + 1, q + n + 1)
			if j < m - 1: _tri(d, q + 1, q + n + 2, q + n + 1)


static func _tube(d: Dictionary, line: Array, wide: float, part: int, tool: int, n: int) -> void:
	var k: int = d.v.size()
	for j in line.size():
		var way: Vector3 = (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized(); var x := way.cross(Vector3(0.31, 0.2, 0.93)).normalized(); var y := way.cross(x)
		for i in n + 1: var a := TAU * i / n; var o := x * cos(a) + y * sin(a); _point(d, line[j] + o * wide, o, part, float(j) / (line.size() - 1), tool)
	for j in line.size() - 1: for i in n: var q := k + j * (n + 1) + i; _tri(d, q, q + 1, q + n + 1); _tri(d, q + 1, q + n + 2, q + n + 1)


static func _cone(d: Dictionary, foot: Vector3, tip: Vector3, wide: float, part: int, tool: int, n: int) -> void:
	var k: int = d.v.size(); var way := (tip - foot).normalized(); var x := way.cross(Vector3(0.31, 0.2, 0.93)).normalized(); var y := way.cross(x)
	for j in 3: for i in n + 1: var a := TAU * i / n; var o := x * cos(a) + y * sin(a); _point(d, foot.lerp(tip, [0.0, 0.5, 1.0][j]) + o * wide * [1.0, 0.56, 0.02][j], o + way * 0.5, part, j * 0.5, tool)
	for j in 2: for i in n: var q := k + j * (n + 1) + i; _tri(d, q, q + 1, q + n + 1); _tri(d, q + 1, q + n + 2, q + n + 1)
	k = d.v.size(); _point(d, foot, -way, part, 0.0, tool); for i in n + 1: var a := TAU * i / n; _point(d, foot + (x * cos(a) + y * sin(a)) * wide, -way, part, 1.0, tool)
	for i in n: _tri(d, k, k + 1 + i, k + 2 + i)


static func _ring(d: Dictionary, at: Vector3, big: float, thick: float, part: int, tool: int, n: int) -> void:
	var line := []; for i in n + 1: var a := TAU * i / n; line.append(at + Vector3(sin(a) * big, cos(a) * big, 0.0))
	_tube(d, line, thick, part, tool, 6)


static func _cup(d: Dictionary, foot: Vector3, low: float, top: float, high: float, part: int, tool: int, n: int) -> void:
	var k: int = d.v.size()
	for j in 2: for i in n + 1: var a := TAU * i / n; _point(d, foot + Vector3(sin(a), 0, cos(a)) * (top if j else low) + Vector3.UP * high * j, Vector3(sin(a), -0.1, cos(a)), part, j, tool)
	for i in n: _tri(d, k + i, k + i + 1, k + n + 1 + i); _tri(d, k + i + 1, k + n + 2 + i, k + n + 1 + i)
	k = d.v.size(); _point(d, foot, Vector3.DOWN, part, 0.0, tool); for i in n + 1: var a := TAU * i / n; _point(d, foot + Vector3(sin(a), 0, cos(a)) * low, Vector3.DOWN, part, 0.0, tool)
	for i in n: _tri(d, k, k + 1 + i, k + 2 + i)


static func _box(d: Dictionary, at: Vector3, big: Vector3, turned: Basis, part: int, tool: int) -> void:
	for f in 6:
		var n := Vector3.ZERO; n[f / 2] = 1.0 if f % 2 else -1.0; var x := Vector3.ZERO; x[(f / 2 + 1) % 3] = 1.0; var y := Vector3.ZERO; y[(f / 2 + 2) % 3] = 1.0; var k: int = d.v.size()
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: _point(d, at + turned * ((n + x * q[0] + y * q[1]) * big * 0.5), turned * n, part, 0.5, tool)
		_tri(d, k, k + 1, k + 2); _tri(d, k, k + 2, k + 3)


## A wing from [root] to [tip]: a leaf shape, fanned out from its middle line (UV.y: how near its edge, UV2.y: how far out).
static func _wing(d: Dictionary, root: Vector3, tip: Vector3, wide: float, n: int) -> void:
	var k: int = d.v.size(); var long := tip - root; var side := Vector3.UP.cross(long).normalized() * signf(tip.x); var far := long.length(); _point(d, root.lerp(tip, 0.58), Vector3.UP, 5.0, 0.0, 0.0); d.w[-1] = Vector2(0, far * 0.58)
	for i in n + 1: var a := TAU * i / n; var t := 0.5 - 0.5 * cos(a); var w := wide * sin(a) * (0.45 + 0.75 * t); _point(d, root + long * t + side * w, Vector3.UP, 5.0, 1.0, 0.0); d.w[-1] = Vector2(0, far * t)
	for i in n: d.i.append_array(PackedInt32Array([k, k + 1 + i, k + 2 + i]))
