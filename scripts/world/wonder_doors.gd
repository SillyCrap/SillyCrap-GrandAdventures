extends Node3D
## Wonderland's doors (docs/wonderland.md), and what's behind them. You knock; and something knocks back, once more than you did. Whether it opens isn't theirs to say.
##
## FOR THE QUESTS (Dot): what they ask is scripts/story/wonderland_door_proof.gd, `has_door_proof(main, pet, door)`, on the machine the world's running on: about whoever knocked, and about whoever comes near it later.
## The one it's been opened for opens it just by coming; their friends get in behind them; and it always lets you out. Anything else that wants to answer instead sets [key], `func(door: String, by: Node3D) -> bool`.
## `unlock(door)` opens it for everybody (for a guest's machine, that's been told so by the host: `unlock(door, false)`, without the noise). The doors: IDS. [signal knocked] and [signal opened] tell you what's happened;
## `room(door).spot` is where whoever's behind it will be (metres from wonderland.gd's HERE).
##
## What's behind a door is only there while it's open or somebody's in it.

const IDS := ["red", "chess", "gate", "cage", "mouth"]
const ROOMS := {"red": "res://scripts/world/wonder_red.gd", "chess": "res://scripts/world/wonder_chess.gd", "gate": "res://scripts/world/wonder_smoke.gd", "cage": "res://scripts/world/wonder_court.gd", "mouth": "res://scripts/world/wonder_opera.gd"}
const THINGS := preload("res://scripts/world/wonder_things.gd")
const LIFE := preload("res://scripts/world/wonder_life.gd")
const PROOF := "res://scripts/story/wonderland_door_proof.gd"
const SOUNDS := "res://assets/audio/wonderland/"
const NEAR := 6.0                      # this close to a door that's been unlocked, and it opens
const ANSWER := 1.15                   # how long it waits, to be sure that you've done knocking

signal knocked(door: String, by: Node3D)
signal opened(door: String)

static var key := Callable()
var place: Node3D                      # wonderland.gd
var doors := {}                        # by its name: a Door
var rooms := {}
var _r := RandomNumberGenerator.new(); var _next := 14.0; var _tick := 0.0


func setup(w: Node3D) -> Node3D:
	name = "Doors"; place = w; _r.randomize()
	for q in [RedDoor, ChessDoor]: var d: Door = q.new(); d.of = self; add_child(d); d.setup(w); doors[d.id] = d
	return self


## Is there anything behind it yet?
func has_room(door: String) -> bool: return doors.has(door) and ResourceLoader.exists(ROOMS.get(door, ""))
## What's behind it, made the first time it's asked for.
func room(door: String) -> Node3D:
	if not rooms.has(door) and has_room(door): var n: Node3D = load(ROOMS[door]).new(); place.add_child(n); n.build(place); rooms[door] = n; n.visible = false; n.process_mode = Node.PROCESS_MODE_DISABLED
	return rooms.get(door)


func is_open(door: String) -> bool: return doors.has(door) and doors[door].unlocked
func unlock(door: String, loudly := true) -> bool:
	if is_open(door) or not has_room(door): return false
	doors[door].unlocked = true; doors[door].free = true; if loudly: doors[door].clack(); opened.emit(door)
	return true


## May they? (Asked again every second or so that they're standing there.)
var _said := {}
func may(door: String, by: Node3D) -> bool:
	if doors.has(door) and doors[door].free: return true
	if by == null or not has_room(door): return false
	var ask := [door, by.get_instance_id()]; var now := Time.get_ticks_msec(); if _said.has(ask) and now - _said[ask][0] < 1200: return _said[ask][1]
	var yes := false
	if key.is_valid(): yes = key.call(door, by) == true
	else: var main := get_tree().root.get_node_or_null("Main"); yes = main != null and ResourceLoader.exists(PROOF) and load(PROOF).has_door_proof(main, by, door) == true
	_said[ask] = [now, yes]; return yes


## Whose room is that in ("": nobody's)?
func where(at: Vector3) -> String:
	for q in rooms: if rooms[q].inside(at): return q
	return ""


## Somebody's knocked, and it's gone quiet again: once more than that, from the other side. And then they've either got the key or they haven't.
func _answered(d: Door, by: Node3D) -> void:
	knocked.emit(d.id, by); if not is_instance_valid(d): return
	_said.clear()
	if may(d.id, by): if not d.unlocked: d.unlocked = true; d.clack(); opened.emit(d.id)
	if not d.unlocked and place.dread and by and _r.randf() < 0.4: place.dread.whisper(by)


func _process(dt: float) -> void:
	var here := LIFE.pets(self)
	for id in doors:
		var d: Door = doors[id]; var inside: bool = rooms.has(id) and here.any(func(p): return rooms[id].inside(p.global_position + Vector3.UP * 0.3))
		d.wide = d.unlocked and (d.stays or here.any(func(p): return p.global_position.distance_to(d.at()) < (NEAR if d.open < 0.5 else NEAR + 2.5) and (d.open > 0.5 or inside and rooms[id].inside(p.global_position + Vector3.UP * 0.3) or may(id, p))))
		if d.wide and d.open == 0.0 and not rooms.has(id): room(id)
		if rooms.has(id):
			var on: bool = inside or d.open > 0.0 and here.any(func(p): return p.global_position.distance_to(d.at()) < 60.0); var n: Node3D = rooms[id]
			if n.visible != on: n.visible = on; n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	# and every so often one of them knocks first: behind somebody's back, and never while they're looking
	_next -= dt; if _next > 0.0 or here.is_empty(): return
	_next = _r.randf_range(16.0, 34.0); var near := []
	for id in doors: var d: Door = doors[id]; if not d.unlocked and not d.busy() and not place.dread.seen(d.at() + Vector3.UP * 1.5, 1.6) and here.any(func(p): return p.global_position.distance_to(d.at()) < 13.0): near.append(d)
	if near.is_empty(): _next = 5.0
	else: near[_r.randi() % near.size()].stir("knock_three" if _r.randf() < 0.65 else "scratch")


# ------------------------------------------------------------------------------------------------------- what they've all got

class Door extends AnimatableBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const THINGS = preload("res://scripts/world/wonder_things.gd")
	var id := ""; var of: Node3D; var unlocked := false; var free := false; var wide := false; var stays := false; var open := 0.0       # (stays: open once is open for good)
	var rest := Transform3D.IDENTITY; var middle := Vector3(0, 1.6, 0)                                                 # (where you'd knock, as it stands)
	var knocks := 0; var answers := 0; var shook := 0.0; var secs := 3.4; var _since := 0.0; var _by: Node3D; var _voice: AudioStreamPlayer3D; var _creak: AudioStreamPlayer3D; var _left := 0; var _wait := 0.0; var _stir := false; var _talk := 0.0
	func setup(w: Node3D) -> void:
		sync_to_physics = false; name = id.to_pascal_case() + "Door"; add_to_group("land"); _make(w); transform = rest
		_voice = _sound(9.0); _creak = _sound(12.0); _creak.stream = load(of.SOUNDS + "creak.ogg") if ResourceLoader.exists(of.SOUNDS + "creak.ogg") else null
	func _make(_w: Node3D) -> void: pass
	## How it goes, [t] of the way (0 shut, 1 open), and whatever else moves with it.
	func _swing(_t: float) -> Transform3D: return Transform3D.IDENTITY
	func _more(_dt: float) -> void: pass
	func _landed(_shut: bool) -> void: LIFE.sfx(self, "thud", -4.0, 0.55)
	func _sound(size: float) -> AudioStreamPlayer3D: var p := AudioStreamPlayer3D.new(); p.unit_size = size; p.max_distance = 60.0; p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"; p.position = middle; add_child(p); return p
	func at() -> Vector3: return (get_parent() as Node3D).to_global(rest * middle)
	func busy() -> bool: return knocks > 0 or _left > 0 or _talk > 0.0

	## What a pet's hoof does to it.
	func smash_at(charged: bool, _at: Vector3, _normal: Vector3) -> bool: knock(3 if charged else 1); return true
	func knock(many := 1) -> void:
		shook = 1.0; LIFE.sfx(self, "thud", -2.0, 0.8 + 0.1 * (knocks % 3)); if unlocked or _left > 0: return
		if _stir: _voice.stop(); _stir = false; _talk = 0.0
		knocks = mini(knocks + many, 6); _since = 0.0; _by = null; var least := 9.0
		for p in LIFE.pets(self): var d: float = p.global_position.distance_to(at()); if d < least: least = d; _by = p
	## By itself. If anybody turns round to see, it wasn't it.
	func stir(what: String) -> void: var s: String = of.SOUNDS + what + ".ogg"; if ResourceLoader.exists(s): _voice.stream = load(s); _voice.pitch_scale = 1.0; _voice.volume_db = 0.0; _voice.play(); _stir = true; _talk = _voice.stream.get_length()
	func clack() -> void: LIFE.sfx(self, "tap", 0.0, 0.45); shook = 0.6
	func _one(last: bool) -> void: var s: String = of.SOUNDS + "knock_three.ogg"; shook = 0.55 if last else 0.35; answers += 1; if ResourceLoader.exists(s): _voice.stream = load(s); _voice.pitch_scale = 0.84 if last else 1.0; _voice.volume_db = 4.0 if last else 1.0; _voice.play(); _talk = 0.52

	func _process(dt: float) -> void:
		if _talk > 0.0:                                                 # (it's only the first knock of the three that's ever wanted; and if it's knocking by itself, not another sound once it's looked at)
			_talk -= dt; if _talk <= 0.0 or _stir and of.place.dread.seen(at(), 1.4): _voice.stop(); _talk = 0.0; _stir = false
		if knocks > 0:
			_since += dt; if _since >= of.ANSWER: _left = knocks + 1; knocks = 0; _wait = 0.35
		if _left > 0:
			_wait -= dt
			if _wait <= 0.0:
				_left -= 1; _one(_left == 0); _wait = 1.5 if _left == 1 else 0.58                                        # (the last one's late)
				if _left == 0: get_tree().create_timer(1.3).timeout.connect(func(): of._answered(self, _by if is_instance_valid(_by) else null))
		var was := open; open = move_toward(open, 1.0 if wide else 0.0, dt / (secs if wide else secs * 0.8))
		if open != was:
			if was == 0.0 or was == 1.0: _creak.pitch_scale = 1.0 if wide else 1.15; _creak.play()
			if open == 0.0 or open == 1.0: _landed(open == 0.0); shook = 1.0; _creak.stop()
		shook = maxf(shook - dt * 2.6, 0.0); var k := open * open * (3.0 - 2.0 * open); var jolt := Transform3D(Basis(Vector3.UP, sin(Time.get_ticks_msec() * 0.055) * 0.006 * shook), Vector3.ZERO); transform = rest * jolt * _swing(k); _more(dt)


# ------------------------------------------------------------------------------------------------------- the red one

## Up on its ledge, wired shut. It swings in by itself. Light under it; and somebody's feet.
class RedDoor extends Door:
	const BIG := 1.6; const WIDE := 0.98
	var sill: ShaderMaterial; var stands := 0.5; var _to := 0.5; var _step := 2.0
	func _make(w: Node3D) -> void:
		id = "red"; var red: Array = w.plan().ledges.red; var front := Transform3D(Basis(Vector3.UP, PI), Vector3(red[0], red[3], red[1] + 2.5)); rest = front * Transform3D(Basis.IDENTITY, Vector3(-WIDE * BIG, 0, 0)); middle = Vector3(WIDE * BIG, 2.0, 0.1); secs = 4.2
		var look: Node3D = THINGS.own(self, "door red leaf", THINGS.red_leaf, Vector3.ZERO, 0.0, 110.0, {"red_paint": Color("a62a20"), "dark": Color("2a211d"), "wood": Color("4a2c20")}, "Leaf"); look.scale = Vector3.ONE * BIG
		var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(WIDE * 2.0 * BIG - 0.06, 5.1, 0.24); c.position = Vector3(WIDE * BIG, 2.55, 0.06); add_child(c)
		sill = ShaderMaterial.new(); sill.shader = load("res://shaders/wonder_sill.gdshader"); var q := QuadMesh.new(); q.size = Vector2(3.3, 1.9); q.orientation = PlaneMesh.FACE_Y; var m := MeshInstance3D.new(); m.name = "UnderTheDoor"; m.mesh = q; m.material_override = sill; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(m); m.position = front * Vector3(0, 0.035, 0.12 + 0.95); m.rotation.y = PI
	func _swing(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 1.53), Vector3.ZERO)
	func _more(dt: float) -> void:
		var p: Node3D = null; var least := 12.0
		for q in LIFE.pets(self): var d: float = q.global_position.distance_to(at()); if d < least: least = d; p = q
		_step -= dt; if _step <= 0.0: _step = 0.9 if p else 3.0; _to = clampf(0.5 + (at().x - p.global_position.x) * 0.22, 0.24, 0.76) if p else 0.5
		stands = move_toward(stands, _to, dt * 0.30); sill.set_shader_parameter("stands", stands); sill.set_shader_parameter("apart", 0.10 + 0.018 * sin(Time.get_ticks_msec() * 0.012) * float(absf(stands - _to) > 0.01)); sill.set_shader_parameter("much", 1.0 - smoothstep(0.0, 0.25, open))


# ------------------------------------------------------------------------------------------------------- the chessboard

## Leaning where somebody left it. It doesn't swing: it comes down, all of it, and then it's the floor. Somebody's been at it with a hoof; and there's an eye at the hole.
class ChessDoor extends Door:
	const BIG := 1.5
	var eye: Node3D; var _lid := 1.0; var _blink := 3.0; var _pupil: Node3D
	func _make(w: Node3D) -> void:
		id = "chess"; stays = true; secs = 1.5; var q: Array = w.plan().ledges.chess; rest = Transform3D(Basis.from_euler(Vector3(-0.20, -0.30, 0.07)), Vector3(q[0] + 0.4, q[3] - 0.05, q[1] - 1.6)); middle = Vector3(0, 3.0, 0.2)
		var look: Node3D = THINGS.own(self, "chess door", THINGS.chess_door, Vector3.ZERO, 0.0, 110.0, {"cream": Color("ddd2ba"), "dark": Color("191614"), "copper": Color("6a3f2c"), "trim": Color("4a2c1e")}, "Board"); look.scale = Vector3.ONE * BIG; for b in look.find_children("*", "StaticBody3D", true, false): b.free()
		var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(4.3, 7.1, 0.40); c.position = Vector3(0, 3.4, 0); add_child(c)
		eye = THINGS.own(self, "chess eye", func(s, _r, _l, _p): THINGS._deep(s); s.egg(Vector3.ZERO, Vector3(0.27, 0.27, 0.10), "cream", Basis.IDENTITY, 20, 14), Vector3(0.86, 3.92, -0.02), 0.0, 60.0, {"cream": Color("e8c86a")}, "Eye"); _pupil = THINGS.own(eye, "chess pupil", func(s, _r, _l, _p): THINGS._deep(s); s.egg(Vector3.ZERO, Vector3(0.055, 0.17, 0.02), "dark", Basis.IDENTITY, 12, 8), Vector3(0, 0, 0.095), 0.0, 60.0, {"dark": Color("0a0605")}, "Pupil")
	func _swing(t: float) -> Transform3D:
		var u := t * t; var down := Transform3D(rest.basis.inverse() * Basis(Vector3.RIGHT, -PI / 2), rest.basis.inverse() * Vector3(0.2 * u, 0.12 * u, -0.4 * u)); return Transform3D(Basis.IDENTITY.slerp(down.basis.orthonormalized(), u), down.origin)
	func _landed(_shut: bool) -> void: LIFE.sfx(self, "boom", -2.0, 0.7); eye.visible = false; for k in 5: load("res://scripts/props/smoke_plume.gd").burst_at(of, at() + Vector3(-1.6 + 0.8 * k, -2.6, -2.0 - k), Vector3.UP, "wonder cup")
	func _more(dt: float) -> void:
		if open > 0.0: return
		var p: Node3D = null; var least := 14.0
		for q in LIFE.pets(self): var d: float = q.global_position.distance_to(at()); if d < least: least = d; p = q
		_blink -= dt; if _blink < -0.16: _blink = randf_range(1.6, 5.0)
		_lid = move_toward(_lid, 0.04 if _blink < 0.0 or shook > 0.1 else 1.0 if p else 0.0, dt * 9.0); eye.visible = _lid > 0.02; eye.scale = Vector3(1.0, maxf(_lid, 0.02), 1.0)
		if p: var v := eye.to_local(p.global_position + Vector3.UP * 0.6); v = v.normalized(); _pupil.position = Vector3(clampf(v.x, -0.8, 0.8) * 0.10, clampf(v.y, -0.8, 0.8) * 0.08, 0.09)
