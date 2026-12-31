extends Node3D
## Why nobody stays in Wonderland for long (docs/wonderland.md): it notices you. Eyes in the rock, and the longer you're here the more of them; chairs that were facing the other way a moment ago; lanterns
## that go out one after the other, coming your way; something that whispers just behind you, and never twice from the same side. Nothing here touches anybody, and nothing jumps out.
##
## All of it's only what's seen and heard, so every machine does its own. What it goes by is who's down here (guests()), and what the players' cameras on this machine can see.

const LIFE := preload("res://scripts/world/wonder_life.gd")
const THINGS := preload("res://scripts/world/wonder_things.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const SOUNDS := "res://assets/audio/wonderland/"
const WHISPERS := ["late", "up", "who", "chair", "shh", "down", "cup", "stay", "knock"]
const DARK := 6.4                      # how long it's dark, from the first lantern to all of them back

signal went_dark
var place: Node3D                      # (wonderland.gd)
var here := 0.0                        # how long somebody's been down here
var dark := -1.0                       # how far into the dark, or not
var darks := 0; var whispered := 0
var watchers: Watchers; var chairs: Chairs; var puppet: Node3D
var quiet := 0.0                       # (while they're all looking at you nothing makes a sound)
var _next_dark := 40.0; var _next_word := 18.0; var _hum: AudioStreamPlayer3D; var _clock: AudioStreamPlayer3D; var _box: AudioStreamPlayer3D; var _breath: AudioStreamPlayer3D; var _box_wait := 1.0; var _r := RandomNumberGenerator.new(); var _order := []; var _deck := []; var _suns := []; var _mouth := []; var _breathing := 0.0


static func stream(called: String, round := false) -> AudioStream:
	var path := SOUNDS + called + ".ogg"; if not ResourceLoader.exists(path): return null
	var s: AudioStream = load(path); if s is AudioStreamOggVorbis: s.loop = round
	return s


func setup(w: Node3D) -> void:
	name = "Dread"; place = w; _r.randomize(); var rows := [["Hum", "hum_loop", true, Vector3(-4, 34, 0), 34.0, 110.0, -9.0], ["Clock", "clock_loop", true, Vector3(-4.2, 47.6, 7.4), 7.0, 34.0, -5.0], ["MusicBox", "music_box", false, THINGS.TABLE + Vector3(0, -2.4, 0), 8.0, 46.0, -4.0], ["Breath", "breath", false, Vector3(w.plan().jaw[0], w.plan().jaw[1], w.plan().jaw[2]), 6.0, 30.0, 0.0]]
	var made := []
	for q in rows: var p := AudioStreamPlayer3D.new(); p.name = q[0]; p.stream = stream(q[1], q[2]); p.position = q[3]; p.unit_size = q[4]; p.max_distance = q[5]; p.volume_db = q[6]; p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"; p.set_meta("db", q[6]); add_child(p); made.append(p)
	_hum = made[0]; _clock = made[1]; _box = made[2]; _breath = made[3]
	watchers = Watchers.new(); add_child(watchers); watchers.setup(self); chairs = Chairs.new(); add_child(chairs); chairs.setup(self); puppet = load("res://scripts/world/wonder_puppet.gd").new(); add_child(puppet); puppet.setup(w, self)


## Whoever's down here.
func guests() -> Array: return LIFE.pets(self).filter(func(p): return place.inside(p.global_position))
## Can any player on this machine see that? (Not whether there's a rock in front of it: better too careful than caught.)
func seen(at: Vector3, big := 1.2) -> bool:
	for c in get_tree().get_nodes_in_group("player_cam"):
		if not c is Camera3D or not c.is_inside_tree() or c.global_position.distance_to(at) > 75.0: continue
		var side: Vector3 = c.global_basis.x * big; if c.is_position_in_frustum(at) or c.is_position_in_frustum(at + side) or c.is_position_in_frustum(at - side) or c.is_position_in_frustum(at + Vector3.UP * big): return true
	return false


func _process(dt: float) -> void:
	var now := guests(); var alone: bool = now.is_empty(); quiet = maxf(quiet - dt, 0.0)
	if alone:
		if here > 0.0: _wake(false); here = 0.0; _next_dark = 40.0; _next_word = 18.0; if dark >= 0.0: _back()
		return
	if here == 0.0: _wake(true)
	here += dt; _next_dark -= dt; _next_word -= dt; var hush := quiet > 0.0 or dark >= 0.0
	for p in [_hum, _clock]: p.volume_db = move_toward(p.volume_db, float(p.get_meta("db")) - (34.0 if hush else 0.0), dt * (60.0 if hush else 12.0))
	_play_box(dt, hush); _breathe(dt, now)
	if dark < 0.0 and _next_dark <= 0.0: go_dark(now)
	if dark >= 0.0: _in_the_dark(dt, now)
	elif _next_word <= 0.0 and quiet <= 0.0: _next_word = _r.randf_range(24.0, 46.0); whisper(now[_r.randi() % now.size()])


func _wake(yes: bool) -> void:
	for p in [_hum, _clock]:
		if yes: p.volume_db = -40.0; p.play(_r.randf() * 6.0)
		else: p.stop()
	if not yes: _box.stop(); _breath.stop()


## The music box under the table. It never gets to the end; and it stops when they do.
func _play_box(dt: float, hush: bool) -> void:
	if hush: if _box.playing: _box.stop(); _box_wait = 5.0
	if hush or _box.playing: return
	_box_wait -= dt; if _box_wait <= 0.0: _box_wait = _r.randf_range(7.0, 15.0); _box.pitch_scale = _r.randf_range(0.90, 1.0); _box.play()


## The one with the teeth. In, and after far too long, out, with the smoke. If you get right up to its mouth it holds its breath.
func _breathe(dt: float, now: Array) -> void:
	var held: bool = now.any(func(p): return p.global_position.distance_to(_breath.global_position) < 5.5); _breathing -= dt
	if held: _breath.volume_db = move_toward(_breath.volume_db, -60.0, dt * 90.0); _breathing = maxf(_breathing, 2.5); return
	_breath.volume_db = 0.0; if _breathing > 0.0: return
	_breathing = 10.5; _breath.pitch_scale = _r.randf_range(0.92, 1.02); _breath.play(); if _mouth.is_empty(): _mouth = place.find_children("Mouth*", "", true, false)
	get_tree().create_timer(4.6).timeout.connect(func():
		for m in _mouth: if is_instance_valid(m) and m.has_method("surge"): m.surge(3.0))


## Something, just behind [p]. You can turn round as fast as you like.
func whisper(p: Node3D) -> void:
	if _deck.is_empty(): _deck = WHISPERS.duplicate(); _deck.shuffle()
	var s := stream("whisper_" + _deck.pop_back()); var way := Vector3.BACK; if p.get("cam") is Node3D: way = p.cam.global_basis.z if p.cam.global_basis.z.length() > 0.5 else way
	way.y = 0.0; way = way.normalized().rotated(Vector3.UP, _r.randf_range(-0.9, 0.9)); whispered += 1; var sfx := get_node_or_null("/root/Sfx"); if sfx and s: sfx.play_stream(s, p.global_position + way * 2.6 + Vector3.UP * 1.1, -3.0, _r.randf_range(0.92, 1.04), "Ambience", 22.0, 4.0)


## Out they go, the one furthest from anybody first.
func go_dark(now: Array) -> void:
	dark = 0.0; darks += 1; _next_dark = _r.randf_range(65.0, 100.0); went_dark.emit(); _order = range(place.get_node("Lanterns").hung.size()); var far := func(i: int) -> float: var at: Vector3 = place.get_node("Lanterns").hung[i][0].global_position; return now.map(func(p): return p.global_position.distance_to(at)).min()
	_order.sort_custom(func(a, b): return far.call(a) > far.call(b)); _suns = place.find_children("*", "DirectionalLight3D", false, false).map(func(l): return [l, l.light_energy])


func _in_the_dark(dt: float, now: Array) -> void:
	var was := dark; dark += dt; var L: Node3D = place.get_node("Lanterns"); var out := clampi(int(_order.size() * dark / 2.7), 0, _order.size()) if dark < DARK else 0
	for k in _order.size(): if L.lit(_order[k]) and k < out: L.light(_order[k], false); LIFE.sfx(L.hung[_order[k]][0], "tap", -16.0, 0.55 + 0.02 * k)
	var deep := smoothstep(0.4, 3.0, dark) * (1.0 - smoothstep(DARK - 0.10, DARK, dark)); for q in _suns: q[0].light_energy = q[1] * lerpf(1.0, 0.16, deep)
	place.dim(deep); if was < 3.9 and dark >= 3.9: whisper(now[_r.randi() % now.size()]); chairs.nearer(now)
	if dark >= DARK: _back()


func _back() -> void:
	dark = -1.0; place.dim(0.0); var L: Node3D = place.get_node("Lanterns"); for i in L.hung.size(): L.light(i, true)
	for q in _suns: q[0].light_energy = q[1]
	if not guests().is_empty(): LIFE.sfx(place.get_node("Lanterns"), "whoosh", -18.0, 0.5, 40.0)


# ------------------------------------------------------------------------------------------------------ eyes in the rock

## Pairs of eyes, in the cracks. They look at whoever's nearest. They shut when you come close, and when you've gone on they're behind you.
class Watchers extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const TINTS := [Color("e8dc6a"), Color("d8e070"), Color("f0b45a"), Color("b8e6a0"), Color("f2ead0")]
	const SHY := 9.0
	var all := []; var many: MultiMesh; var dread: Node3D; var _r := RandomNumberGenerator.new(); var _t := 0.0
	func setup(d: Node3D) -> void:
		name = "Watchers"; dread = d; _r.seed = 29; var w: Node3D = d.place; var n := 34; many = MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); many.mesh = q; many.instance_count = n
		var m := MultiMeshInstance3D.new(); m.name = "Eyes"; m.multimesh = many; var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/watching.gdshader"); m.material_override = paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-62, 0, -42), Vector3(112, 82, 84)); add_child(m)
		for i in n:
			var side := -1.0 if i % 2 else 1.0; var from := Vector3(_r.randf_range(-34, 26), [_r.randf_range(12, 26), _r.randf_range(26, 40), _r.randf_range(38, 54)][i % 3], side * 4.0); var hit: Array = w.struck(from, Vector3(_r.randf_range(-0.35, 0.35), _r.randf_range(-0.12, 0.12), side).normalized())
			var at: Vector3 = hit[0] + hit[1] * 0.6; all.append({"at": at, "out": hit[1], "big": _r.randf_range(0.75, 1.5) * (1.5 if i % 9 == 4 else 1.0), "open": 0.0, "grin": 0.0, "toward": hit[1], "blink": _r.randf_range(1.0, 7.0), "up": _r.randf_range(2.0, 9.0), "tint": TINTS[_r.randi() % TINTS.size()], "tilt": _r.randf_range(-0.22, 0.22), "seen": false}); _lay(i, Vector2.ZERO)
	## How many of them there are by now. It starts with one, and you'd think you'd imagined it.
	func bold() -> int: return all.size() if dread.dark > 2.0 else clampi(1 + int(dread.here / 7.0), 0, all.size() * 2 / 3) if dread.here > 0.0 else 0
	func open_now() -> int: return all.reduce(func(s, e): return s + int(e.open > 0.4), 0)
	func _process(dt: float) -> void:
		var now: Array = dread.guests() if dread.here > 0.0 else []; var some := bold(); _t += dt
		for i in all.size():
			var e: Dictionary = all[i]; var near := INF; var who: Node3D = null; var at: Vector3 = global_position + e.at
			for p in now: var d: float = p.global_position.distance_to(at); if d < near: near = d; who = p
			var on: bool = who != null and i < some and near > SHY and near < 62.0; e.up -= dt; if e.up < -_long(i): e.up = _r.randf_range(3.0, 11.0) / (1.0 + 0.02 * dread.here)     # (now and then they go and look from somewhere else)
			if e.up > 0.0 and dread.dark < 2.0: on = false
			e.blink -= dt; if e.blink < -0.16: e.blink = _r.randf_range(2.0, 8.0) if _r.randf() > 0.2 else 0.22
			if on and e.open < 0.02: e.toward = e.out                       # (it opens them, and then it finds you)
			e.open = move_toward(e.open, 0.0 if not on or e.blink < 0.0 else 1.0, dt * (9.0 if not on or e.blink < 0.1 else 1.6)); if e.open < 0.01 and not on and not e.seen: continue
			e.seen = e.open > 0.0; var look := Vector2.ZERO
			if who: var way: Vector3 = (who.global_position + Vector3.UP * 0.7 - at).normalized(); e.toward = (e.toward as Vector3).slerp(way, 1.0 - exp(-1.1 * dt)).normalized() if (e.toward as Vector3).dot(way) > -0.98 else way; var b := Basis.looking_at(-e.toward, Vector3.UP); look = Vector2(b.x.dot(way), b.y.dot(way)) * 2.4
			var smile: float = 1.0 if on and i % 9 == 4 and dread.here > 45.0 and near > 13.0 else 0.0; e.grin = move_toward(e.grin, smile, dt * (0.35 if smile > 0.0 else 3.0)); _lay(i, look.limit_length(1.0))
	func _long(i: int) -> float: return 9.0 + 5.0 * (i % 4)
	func _lay(i: int, look: Vector2) -> void:
		var e: Dictionary = all[i]; many.set_instance_transform(i, Transform3D((Basis.looking_at(-e.toward, Vector3.UP) * Basis(Vector3.BACK, e.tilt)).scaled(Vector3.ONE * float(e.big)), e.at)); many.set_instance_color(i, Color(e.tint, 0.92)); many.set_instance_custom_data(i, Color(e.open, look.x, look.y, e.grin))


# ------------------------------------------------------------------------------------------------------------- chairs

## Chairs, in the air, not going anywhere. As long as somebody's looking they're only chairs. When nobody is, they turn to face you, and every time they've come a little nearer.
class Chairs extends Node3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const NEAR := 5.0; const LEASH := 9.0
	var all := []; var turns := 0; var dread: Node3D; var _r := RandomNumberGenerator.new()
	func setup(d: Node3D) -> void:
		name = "Chairs"; dread = d; _r.seed = 41; var T = LIFE.THINGS; var wood := {"wood": Color("6a4730"), "trim": Color("553723"), "banner": Color("5d2840")}
		for q in [[Vector3(7.5, 28.5, -7.5), 0.4], [Vector3(-19.0, 36.5, -9.0), -0.5], [Vector3(8.6, 34.0, 6.4), 2.9], [Vector3(-15.5, 41.5, 12.0), 0.3], [Vector3(1.0, 25.0, 10.0), 1.2], [Vector3(14.5, 30.0, -15.5), -0.2], [Vector3(-3.0, 45.5, -9.5), 3.4], [Vector3(-24.0, 27.0, 1.0), 0.8]]:
			var n: Node3D = T.own(self, "chair", T.chair, q[0], _r.randf() * TAU, 80.0, wood, "Chair"); n.rotation.z = q[1]; n.rotation.x = _r.randf_range(-0.4, 0.4); n.scale = Vector3.ONE * _r.randf_range(1.0, 1.35); all.append({"node": n, "home": n.transform, "blind": 0.0, "wait": _r.randf_range(0.4, 2.5), "times": 0})
	func _process(dt: float) -> void:
		if dread.here <= 0.0:
			for c in all: if c.times > 0: c.node.transform = c.home; c.times = 0
			return
		for c in all:
			if dread.seen(c.node.global_position + Vector3.UP * 0.8): c.blind = 0.0; continue
			c.blind += dt; if c.blind > c.wait: c.blind = 0.0; c.wait = _r.randf_range(1.2, 5.0); turn(c, dread.guests())
	func turn(c: Dictionary, now: Array, step_ := 0.9) -> void:
		var n: Node3D = c.node; var who: Node3D = null; var near := 40.0; for p in now: var d: float = p.global_position.distance_to(n.global_position); if d < near: near = d; who = p
		if who == null: return
		var way: Vector3 = who.global_position - n.global_position; var flat := Vector3(way.x, 0, way.z); if flat.length() < 0.6: return
		if near > NEAR + step_ and n.position.distance_to(c.home.origin) < LEASH:
			var to: Vector3 = n.position + way.normalized() * step_; var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 0.9, global_position + to + Vector3.UP * 0.9 + way.normalized() * 1.2, 1)); if hit.is_empty(): n.position = to
		var big: Vector3 = c.home.basis.get_scale(); n.basis = (Basis(Vector3.UP, atan2(flat.x, flat.z)) * Basis(Vector3.RIGHT, clampf(-way.y / maxf(near, 1.0), -0.5, 0.5) * 0.7)).scaled(big); c.times += 1; turns += 1
		if near < 15.0 and c.times % 2 == 1: var s := n.get_node_or_null("/root/Sfx"); var creak = dread.stream("creak"); if s and creak: s.play_stream(creak, n.global_position, -9.0, _r.randf_range(0.85, 1.1), "Ambience", 20.0, 3.5)
	## In the dark they all come on at once.
	func nearer(now: Array) -> void: for c in all: turn(c, now, 3.0)
