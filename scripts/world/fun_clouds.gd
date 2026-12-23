extends Node3D
## The clouds round Bee-lantis: the sea of them it stands over, a way of fat springy ones up from the west balcony to the big soft one (jump, and hold it to go higher; every
## next cloud plays the next note, and the last one's got honey in it), and some that look like somebody you know. Fall off anything here and a cloud comes and fetches you.
## Everything's in the city's own metres (scripts/bee_latis_arrival.gd). Their shapes: tools/land/sculpt_cloud.py.
const SHAPES := "res://assets/models/clouds/"
const PAINT := preload("res://shaders/bee_latis_honey_cloud_sea.gdshader")
const SYNTH := preload("res://scripts/synth.gd")
const HOW := preload("res://scripts/visual/how_fine.gd")
const VIEW := preload("res://scripts/bee_latis_view_access.gd")
const DROP := "res://scripts/props/honey_drop.gd"      # (by name: it knows the whole game, and the picture tools don't)
const GAP := Vector3(-30, -3.82, -43.7)               # where the west balcony's rail is open
const HOPS := [[Vector3(-33.7, -3.75, -43.9), 1.9], [Vector3(-38.9, -3.1, -42.4), 1.8], [Vector3(-44.2, -2.4, -43.6), 1.8], [Vector3(-48.0, -1.7, -47.4), 1.75], [Vector3(-49.2, -0.9, -52.7), 1.75]]
const NINE := [Vector3(-42.3, -0.1, -58.6), 5.2]
const SHOW := preload("res://scripts/world/cloud_show.gd")      # the ones that look like somebody, and what they get up to

## What's piled up against the foot of the cliffs: [x, how high its foot is, z, how big].
const TOWERS: Array[Vector4] = [Vector4(-62, -37, -34, 15), Vector4(-66, -38, -78, 17), Vector4(-52, -38, -104, 15), Vector4(4, -36, -122, 15), Vector4(30, -38, -112, 16), Vector4(50, -37, -90, 14), Vector4(50, -36, -42, 13), Vector4(41, -39, -14, 14), Vector4(-44, -38, -8, 15)]

var pads: Array = []             # Cloud: the way up, and the big one last
var lifts := {}                  # a pet: the cloud that's fetching it
var show_: Node3D                 # cloud_show.gd
var fed := false                 # the honey's been had
var danced := false              # and what they dance for
var clock := 0.0
var seen := VIEW.MASK            # the layer of what it puts up as it goes
var first := Vector3(2.44, -5.77, -42.0)      # where it brings somebody who never stood anywhere
var step := -1                   # how far up the scale
var _last = null; var _when := -99.0; var _safe := {}; var _look := 0.0; static var _plain := {}; static var _soft: ShaderMaterial


## One you can stand on: it gives, it springs back, and it takes you with it.
class Cloud extends AnimatableBody3D:
	var home := Vector3.ZERO; var wide := 1.8; var paint: ShaderMaterial; var skin: MeshInstance3D; var all: Node3D; var gone := 0.0; var speed := 0.0; var dice := 0.0; var glow := 0.0; var feet: Array = []; var heavy := 0.0
	var boing := Vector2(2.1, 1.42)            # pet.gd: how much more you get out of it if you hold jump; how much more than an ordinary jump it'll ever give you

	func _physics_process(dt: float) -> void:
		speed += (-150.0 * (gone + heavy * 0.1) - 9.0 * speed) * dt; gone += speed * dt
		position = home + Vector3(0, 0.09 * sin(all.clock * 0.8 + dice) + gone * 0.55, 0); skin.scale = wide * Vector3(1.0 - gone * 0.16, 1.0 + gone * 0.42, 1.0 - gone * 0.16)

	func bounced(where: Vector3, fast: float, weight := 1.0) -> float:
		speed -= minf(fast * 0.42 * sqrt(weight), 7.0); glow = minf(fast * 0.12, 1.0); all.sprung(self, where, fast); return fast * 0.6 if fast > 2.6 else 0.0


static func _mesh(name: String) -> ArrayMesh: return load(SHAPES + name + ".res")


## One of its plainer selves, on its own: with about so many triangles.
static func _plainer(name: String, many: int) -> Mesh:
	var key := "%s %d" % [name, many]; if _plain.has(key): return _plain[key]
	var m := _mesh(name); var a := m.surface_get_arrays(0); var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var small: bool = a[Mesh.ARRAY_VERTEX].size() <= 65536
	for l in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []):
		var b: PackedByteArray = l.index_data; var q := PackedInt32Array(); q.resize(b.size() / (2 if small else 4))
		for i in q.size(): q[i] = b.decode_u16(i * 2) if small else b.decode_u32(i * 4)
		if absi(q.size() / 3 - many) < absi(best.size() / 3 - many): best = q
	# (only the corners it uses)
	var out := []; out.resize(Mesh.ARRAY_MAX); var to := {}; var p := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var t := PackedInt32Array()
	for i in best:
		if not to.has(i): to[i] = p.size(); p.append(a[Mesh.ARRAY_VERTEX][i]); n.append(a[Mesh.ARRAY_NORMAL][i]); u.append(a[Mesh.ARRAY_TEX_UV][i])
		t.append(to[i])
	out[Mesh.ARRAY_VERTEX] = p; out[Mesh.ARRAY_NORMAL] = n; out[Mesh.ARRAY_TEX_UV] = u; out[Mesh.ARRAY_INDEX] = t
	var it := ArrayMesh.new(); it.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out); _plain[key] = it; return it


static func _paint(breath: float, sunk := 0.0, brush := 0.16) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = PAINT; m.set_shader_parameter(&"breath", breath); m.set_shader_parameter(&"sunk", sunk); m.set_shader_parameter(&"brush", brush); return m


func build(view_layer: int) -> Node3D:
	name = "FunClouds"
	for i in HOPS.size(): pads.append(_cloud("Hop%d" % (i + 1), "pad_%d" % (i % 3 + 1), HOPS[i][0], HOPS[i][1], i * 1.7))
	pads.append(_cloud("CloudNine", "nine", NINE[0], NINE[1], 0.4))
	for i in TOWERS.size():
		var q: Vector4 = TOWERS[i]; var m := MeshInstance3D.new(); m.name = "Tower%d" % (i + 1); m.mesh = _mesh("tower_%d" % (i % 3 + 1)); m.material_override = _paint(0.012, 0.12, 0.05); m.position = Vector3(q.x, q.y, q.z); m.rotation.y = i * 2.4
		m.scale = q.w * Vector3(1.0, 0.92 + 0.1 * sin(i * 3.0), 1.0); m.layers = view_layer; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.lod_bias = 0.35 if HOW.lite else 0.8; add_child(m)
	show_ = SHOW.new().build(view_layer); add_child(show_)
	return self


func _cloud(label: String, shape: String, at: Vector3, wide: float, dice: float) -> Cloud:
	var c := Cloud.new(); c.name = label; c.all = self; c.home = at; c.position = at; c.wide = wide; c.dice = dice; c.sync_to_physics = false; c.skin = MeshInstance3D.new(); c.skin.mesh = _mesh(shape)
	c.paint = _paint(0.016 if wide < 3.0 else 0.006); c.paint.set_shader_parameter(&"stretch", Vector3.ONE * wide); c.skin.material_override = c.paint; c.skin.scale = Vector3.ONE * wide; c.skin.position.y = 0.1
	c.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.skin.lod_bias = 0.5 if HOW.lite else 1.0; c.add_child(c.skin); var s := CollisionShape3D.new()
	if wide > 3.0:
		var hull := ConcavePolygonShape3D.new(); var f := _plainer(shape, 1600).get_faces()
		for i in f.size(): f[i] *= wide
		hull.set_faces(f); s.shape = hull
	else:
		var hull := ConvexPolygonShape3D.new(); var p := PackedVector3Array()
		for k in 14: var d := Vector3(cos(TAU * k / 14.0), 0, sin(TAU * k / 14.0)) * wide; p.append(d * 0.7); p.append(d * 0.94 + Vector3.DOWN * 0.1 * wide); p.append(d * 0.8 + Vector3.DOWN * 0.5 * wide)
		hull.points = p; s.shape = hull
	c.add_child(s); add_child(c); return c


## The sea: heaps of it, with the city's own bowls and falls left clear.
static func sea() -> Node3D:
	var all := Node3D.new(); all.name = "Heaps"; var rng := RandomNumberGenerator.new(); rng.seed = 7249; var put := {}; var many := [650, 162] if HOW.lite else [2600, 650]
	for i in 230:
		var p := Vector3((i % 16 - 7.5) * 10.8, -30.0, -floori(i / 16.0) * 11.4 + 6.0) + Vector3(rng.randf_range(-4, 4), rng.randf_range(-3, 3), rng.randf_range(-4, 4)); var size := Vector3(rng.randf_range(11, 17), rng.randf_range(7, 13), rng.randf_range(12, 17))
		var out := maxf(absf(p.x) - 58.0, -p.z - 112.0); if out > 0.0: p.y += rng.randf_range(5, 17) * minf(out / 14.0, 1.0) + 3.0; size *= 1.15       # (piled up against the cliffs)
		if absf(p.x) <= 26.0 and p.z >= -56.0 and p.z <= -20.0: p.y = minf(p.y, -29.3 - size.y * 0.9)                                                  # (the bowls under the bridge)
		var near := absf(p.x) < 48.0 and p.z > -92.0; var key := [rng.randi() % 3 + 1, near]; if not put.has(key): put[key] = []
		put[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(size), p))
	var paint := _paint(0.022, 0.30, 0.04)
	for key in put:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _plainer("heap_%d" % key[0], many[0] if key[1] else many[1]); mm.instance_count = put[key].size()
		for i in put[key].size(): mm.set_instance_transform(i, put[key][i])
		var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.material_override = paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; all.add_child(m)
	return all


# ------------------------------------------------------------------ what happens on them

func _sfx() -> Node: return get_node_or_null("/root/Sfx")


## Somebody's come down on one: up the scale they go, a puff of cloud, and honey out of the big one, once.
func sprung(c: Cloud, where: Vector3, fast: float) -> void:
	if fast < 2.6: return
	puff(where, clampf(fast * 0.09, 0.4, 1.3)); var i := pads.find(c); var sfx := _sfx()
	if i < 0: return
	step = (step + 1 if c != _last else step) if clock - _when < 6.0 else i; _last = c; _when = clock
	if sfx: sfx.play_stream(SYNTH.marimba(SYNTH.note(261.6, clampi(step, 0, 12))), c.global_position, -2.0, 1.0, "SFX", 40.0, 6.0); sfx.play("whoosh", where, -17.0, 1.7)
	if c == pads[-1]:                                            # (and up goes the cloud that looks like whoever that was)
		var who: Node3D = null; for p in get_tree().get_nodes_in_group("pet"): if who == null or p.global_position.distance_squared_to(where) < who.global_position.distance_squared_to(where): who = p
		if who != null and who.get("who") != null: show_.jumped(who.who, fast)
	if c == pads[-1] and not fed:
		fed = true
		for k in 4: get_tree().create_timer(0.16 * k + 0.2).timeout.connect(func(): if sfx: sfx.play_stream(SYNTH.chime(SYNTH.note(523.2, [0, 2, 3, 5][k])), c.global_position, -5.0, 1.0, "SFX", 50.0, 8.0))
		if get_node_or_null("/root/Game") != null:
			for k in 5: var d = load(DROP).new(); c.add_child(d.build(Vector3(0, 0.75, 0))); d.pop(Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0)) * 2.0); for m in d.find_children("*", "GeometryInstance3D", true, false): m.layers = VIEW.MASK


## The three bells have been rung: everybody dances. When it's over there's honey on the square.
func perform() -> void:
	var here := []; for p in get_tree().get_nodes_in_group("pet"): if p.get("who") != null and about(to_local(p.global_position)): here.append(p.who)
	show_.perform(here)


func finale() -> void:
	if danced or get_node_or_null("/root/Game") == null: return
	danced = true; var square := first + Vector3(-2.4, 1.6, -1.2)
	for k in 7: var d = load(DROP).new(); add_child(d.build(square + Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0)) * 0.4)); d.pop(Vector3(cos(TAU * k / 7.0), 0, sin(TAU * k / 7.0)) * 2.6); for m in d.find_children("*", "GeometryInstance3D", true, false): m.layers = VIEW.MASK


func puff(where: Vector3, big: float) -> void:
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 1.0; p.amount = 9; p.lifetime = 0.8 + 0.12 * big; _dress_puff(p); p.direction = Vector3.UP; p.spread = 82.0; p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 1.4 * big; p.initial_velocity_max = 3.0 * big; p.damping_min = 3.0; p.damping_max = 4.0; p.scale_amount_min = 0.34 * big; p.scale_amount_max = 0.62 * big; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Curve.new(); c.add_point(Vector2(0, 0.6)); c.add_point(Vector2(0.25, 1.0)); c.add_point(Vector2(1, 0.0)); p.scale_amount_curve = c; p.layers = seen; p.position = to_local(where); add_child(p); p.reset_physics_interpolation(); p.emitting = true; p.finished.connect(p.queue_free)


func _process(dt: float) -> void:
	clock += dt
	var them := get_tree().get_nodes_in_group("pet") if is_inside_tree() else []
	for c: Cloud in pads:
		var on: Array[Vector4] = []; c.heavy = 0.0
		for p in them:
			var d: Vector3 = p.global_position - c.global_position; if absf(d.y) > 0.6 or Vector2(d.x, d.z).length() > c.wide * 1.05: continue
			p.set_meta(VIEW.CAME_IN, true); d = c.global_basis.inverse() * d; c.heavy += 1.5 if p.get("body_h") != null and p.body_h > 1.5 else 1.0
			if on.size() < 5: on.append(Vector4(d.x / c.wide, 0.0, d.z / c.wide, 0.17))
		for k in 5:                                                 # (it comes back up slowly behind them)
			if c.feet.size() <= k: c.feet.append(Vector4.ZERO)
			var to: Vector4 = on[k] if k < on.size() else Vector4(c.feet[k].x, 0, c.feet[k].z, 0.0); c.feet[k] = to if c.feet[k].w < 0.01 and to.w == 0.0 else c.feet[k].lerp(to, 1.0 - exp(-dt * (14.0 if to.w > 0.0 else 3.0)))
		c.glow = move_toward(c.glow, 0.0, dt * 1.8); c.paint.set_shader_parameter(&"feet", c.feet); c.paint.set_shader_parameter(&"glow", c.glow)


# ------------------------------------------------------------------ the one that comes and fetches you

## How low is too low, so far in: there's nothing to stand on down there.
static func too_low(z: float) -> float: return -5.0 - 9.5 * smoothstep(8.0, 34.0, -z)
static func about(at: Vector3) -> bool: return at.z < -3.0 and at.z > -112.0 and absf(at.x) < 62.0 and at.y > -48.0


func _physics_process(dt: float) -> void:
	_look -= dt; var note := _look <= 0.0
	if note: _look = 0.2
	for p in get_tree().get_nodes_in_group("pet"):
		if lifts.has(p) or p.get("puppet") == true: continue
		var at := to_local(p.global_position); if not _mine(p, at): continue
		if _sunk(at):
			if not p.fainted and not p.frozen and not p.has_meta("dolphin_ride"): fetch(p)
		elif note and p.is_on_floor() and _steady(p): _safe[p] = at
	for p in lifts.keys(): _carry(p, dt)
	for p in _safe.keys(): if not is_instance_valid(p): _safe.erase(p)


## Who it's there for, how deep is too deep, and what it's made of (hollow_cloud.gd has other answers). Somebody who's tumbled in off the mountain isn't carried into the city.
func _mine(p: Node3D, at: Vector3) -> bool: return about(at) and VIEW.came_in(self, p)
func _sunk(at: Vector3) -> bool: return at.y < too_low(at.z)
func _dress() -> Material: return _paint(0.02)
## And the loose bits: soft, and always turned your way.
func _dress_puff(p: CPUParticles3D) -> void:
	if _soft == null: _soft = ShaderMaterial.new(); _soft.shader = load("res://shaders/bee_cloud_puff.gdshader"); _soft.set_shader_parameter(&"billow", load("res://assets/textures/weather/smoke_billow.png"))
	var q := QuadMesh.new(); q.size = Vector2(1, 1); q.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0); p.mesh = q; p.material_override = _soft; p.custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)


## Is there ground all round them? Then that's somewhere to bring them back to.
func _steady(p: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	for d: Vector3 in [Vector3(1.1, 0, 0), Vector3(-1.1, 0, 0), Vector3(0, 0, 1.1), Vector3(0, 0, -1.1)]:
		var q := PhysicsRayQueryParameters3D.create(p.global_position + d + Vector3.UP * 0.7, p.global_position + d + Vector3.DOWN * 0.8, 1, [p.get_rid()]); if space.intersect_ray(q).is_empty(): return false
	return true


func fetch(p: Node3D) -> void:
	var to: Vector3 = _safe.get(p, first); var from := to_local(p.global_position); if p.get("rig") and p.rig: p.rig.stop_now()
	var skin := MeshInstance3D.new(); skin.name = "Fetching"; skin.mesh = _mesh("pad_2"); skin.material_override = _dress(); skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skin.scale = Vector3.ONE * 0.3; skin.layers = seen; add_child(skin)
	var fall := clampf(p.velocity.y, -26.0, 0.0); p.set_meta("dolphin_ride", self); p.frozen = true; p.velocity = Vector3.ZERO; var out := (from - to) * Vector3(1, 0, 1); if out.length() < 2.0: out = (from - Vector3(0, 0, -44)) * Vector3(1, 0, 1)
	lifts[p] = {"skin": skin, "from": from, "to": to, "fall": fall, "t": 0.0, "out": out.normalized() * clampf(out.length(), 3.0, 9.0), "deep": from}
	var sfx := _sfx(); if sfx: sfx.play("whoosh", p.global_position, -6.0, 0.8); sfx.play_stream(SYNTH.marimba(196.0), p.global_position, -3.0, 1.0, "SFX", 40.0, 6.0)
	if p.get("speech") and p.speech: p.speech.say(["...huh.", "Soft!", "Thank you, cloud.", "I meant to do that."][randi() % 4])


## First it gives under you, then up you go, out round whatever you fell off, and down where you last stood.
func _carry(p, dt: float) -> void:
	var l: Dictionary = lifts[p]; var skin: MeshInstance3D = l.skin
	if not is_instance_valid(p) or p.fainted or p.get_meta("dolphin_ride", null) != self:
		if is_instance_valid(p) and p.get_meta("dolphin_ride", null) == self: _off(p)
		lifts.erase(p); skin.queue_free(); return
	l.t += dt; var t: float = l.t; var at: Vector3
	if t < 0.7:
		at = l.from + Vector3.UP * (l.fall * 0.16 * sin(minf(t / 0.7, 1.0) * PI * 0.62)); l.deep = at
	else:
		var a: Vector3 = l.deep; var d: Vector3 = l.to + Vector3.UP * 0.3; var b: Vector3 = a + l.out + Vector3.UP * (d.y - a.y) * 0.7; var c: Vector3 = d + l.out + Vector3.UP * 4.0; var long := a.distance_to(b) + b.distance_to(c) + c.distance_to(d)
		var u := clampf((t - 0.7) / maxf(long / 13.0, 1.2), 0.0, 1.0); var e := u * u * (3.0 - 2.0 * u); at = a.bezier_interpolate(b, c, d, e)
		if u >= 1.0:
			_off(p); p.global_position = to_global(d); puff(to_global(d), 1.2); var sfx := _sfx(); if sfx: sfx.play("pop", p.global_position, -6.0, 0.8)
			lifts.erase(p); skin.queue_free(); return
	var r := 1.5 * minf(0.3 + t * 3.5, 1.0); skin.position = at + Vector3.UP * 0.1; skin.scale = Vector3(r, r * (1.0 + 0.25 * sin(t * 9.0) * exp(-t * 2.0)), r); p.global_position = to_global(at); p.reset_physics_interpolation()


func _off(p) -> void: p.remove_meta("dolphin_ride"); p.frozen = false; p.velocity = Vector3.ZERO


func _exit_tree() -> void:
	for p in lifts: if is_instance_valid(p) and p.get_meta("dolphin_ride", null) == self: _off(p)
	lifts.clear()
