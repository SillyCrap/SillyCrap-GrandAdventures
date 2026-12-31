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
	for q in [RedDoor, ChessDoor, GateDoor, CageDoor]: var d: Door = q.new(); d.of = self; add_child(d); d.setup(w); doors[d.id] = d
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
	doors[door].unlocked = true; doors[door].test_open = false; doors[door].free = true; if loudly: doors[door].clack(); opened.emit(door)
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
# Test-only openings must not become the permanent stays-open latch.
# No geometry or earned-door behavior changes, and an occupant can always exit.
func has_test_open() -> bool:
	for d in doors.values():
		if d.test_open:return true
	return false


func _earned(door: String, by: Node3D) -> bool:
	if key.is_valid():return key.call(door,by)==true # explicit isolated Claude fixture
	var main := get_tree().root.get_node_or_null("Main")
	return main != null and ResourceLoader.exists(PROOF) and load(PROOF).earned_door_proof(main,by,door)


func _live_proof(door: String, by: Node3D) -> bool:
	if key.is_valid():return key.call(door,by)==true
	var main := get_tree().root.get_node_or_null("Main")
	return main != null and ResourceLoader.exists(PROOF) and load(PROOF).has_door_proof(main,by,door)


func where(at: Vector3) -> String:
	for q in rooms: if rooms[q].inside(at): return q
	return ""


## Somebody's knocked, and it's gone quiet again: once more than that, from the other side. And then they've either got the key or they haven't.
func _answered(d: Door, by: Node3D) -> void:
	knocked.emit(d.id, by); if not is_instance_valid(d): return
	_said.clear()
	if may(d.id, by):
		var earned := _earned(d.id,by)
		if not d.unlocked:
			d.unlocked = true; d.test_open = not earned
			if d.test_open and not is_in_group("wonderland_test_door_lease"):add_to_group("wonderland_test_door_lease")
			d.clack(); opened.emit(d.id)
		elif d.test_open and earned:d.test_open=false
	if not d.unlocked and place.dread and by and _r.randf() < 0.4: place.dread.whisper(by)


func _process(dt: float) -> void:
	var here := LIFE.pets(self)
	for id in doors:
		var d: Door = doors[id]; var inside: bool = rooms.has(id) and here.any(func(p): return rooms[id].inside(p.global_position + Vector3.UP * 0.3))
		if d.test_open:
			var nearby := here.filter(func(p):return p.global_position.distance_to(d.at()) < NEAR+2.5)
			if nearby.any(func(p):return _earned(id,p)):d.test_open=false; d.unlocked=true
			elif not nearby.any(func(p):return _live_proof(id,p)):
				# Keep open for people already inside, never turn the test
				# into a permanent shared latch; re-check without stale cache.
				_said.clear()
				if not inside:
					d.unlocked=false
					if d.open==0.0:d.test_open=false
				else:
					d.wide=true
					continue
		if has_test_open():
			if not is_in_group("wonderland_test_door_lease"):add_to_group("wonderland_test_door_lease")
		elif is_in_group("wonderland_test_door_lease"):remove_from_group("wonderland_test_door_lease")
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
	var id := ""; var of: Node3D; var unlocked := false; var test_open := false; var free := false; var wide := false; var stays := false; var open := 0.0       # (stays: open once is open for good)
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


# ------------------------------------------------------------------------------------------------------- the lightning

## An arch with nothing in it but lightning, and nothing behind it but a drop; and over there, where the way would go on, a big old looking-glass, cracked right across. (There's somebody in it who isn't over here.)
## Knock on lightning and it knocks you back. When it opens it goes out; then the glass over there gives, and what falls out of it lies down in a row, one piece after another, right up to your feet: and you go through the looking-glass.
class GateDoor extends Door:
	const WAY := [Vector3(-7.35, 27.99, 17.45), Vector3(-15.6, 27.95, 16.5), Vector3(-17.15, 28.30, 24.3)]           # (over the gap: from the arch's rock to the glass)
	const GLASS := Vector3(-17.55, 28.20, 22.95); const TURNED := PI - 0.62; const ROWS := [0.0, 0.7, 1.42, 2.1, 2.85, 3.5, 4.3]; const GREW := 1.72
	var gate: Node3D; var pieces := []; var glass: Node3D; var steps: StaticBody3D; var pane: StaticBody3D; var fallen := 0; var _shape: CollisionShape3D; var _who: ShaderMaterial; var _eyes: MeshInstance3D; var _there := 0.0; var _grin := 0.0; var _mm: MultiMesh
	func _make(w: Node3D) -> void:
		id = "gate"; stays = true; secs = 5.2; var a: Array = w.plan().isles.arch; rest = Transform3D(Basis.IDENTITY, Vector3(a[0], a[1], a[2])); middle = Vector3(0, 2.3, 0)
		_shape = CollisionShape3D.new(); _shape.shape = BoxShape3D.new(); _shape.shape.size = Vector3(0.5, 5.1, 4.1); _shape.position = Vector3(0, 2.5, 0); add_child(_shape)
		glass = Node3D.new(); glass.name = "LookingGlass"; w.add_child(glass); glass.transform = Transform3D(Basis(Vector3.UP, TURNED), GLASS)
		THINGS.own(glass, "in gate frame", _frame, Vector3.ZERO, 0.0, 120.0, {"gold": Color("9a7433"), "trim": Color("2c1d18"), "dark": Color("17110f")}, "Frame")
		steps = StaticBody3D.new(); steps.name = "Pieces"; steps.add_to_group("land"); w.add_child(steps); pane = StaticBody3D.new(); pane.name = "Pane"; glass.add_child(pane); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(3.6, 4.3, 0.3); c.position = Vector3(0, 2.15, 0); pane.add_child(c)
		var silver := ShaderMaterial.new(); silver.shader = load("res://shaders/wonder_silver.gdshader"); silver.set_shader_parameter("dust", load("res://scripts/world/wonder_room.gd").dust()); silver.set_shader_parameter("tint", Vector4(0.46, 0.62, 0.64, 1.0)); silver.set_shader_parameter("warm", Vector4(1.0, 0.45, 0.80, 1.0)); silver.set_shader_parameter("tarnish", 0.16); silver.set_shader_parameter("spotty", 0.04)
		var r := RandomNumberGenerator.new(); r.seed = 40; var cut := []; var mids := []; var left := []; var right := []
		for i in ROWS.size(): var top := i == ROWS.size() - 1; var h: float = ROWS[i]; mids.append(Vector2(0.0 if top else r.randf_range(-0.42, 0.42), h + (0.0 if i == 0 or top else r.randf_range(-0.16, 0.16)))); left.append(_edge(-1.0, h + (0.0 if i == 0 or top else r.randf_range(-0.2, 0.2)))); right.append(_edge(1.0, h + (0.0 if i == 0 or top else r.randf_range(-0.2, 0.2))))
		for i in ROWS.size() - 2:
			cut.append(PackedVector2Array([left[i], mids[i], mids[i + 1], left[i + 1], _edge(-1.0, (left[i].y + left[i + 1].y) * 0.5)])); cut.append(PackedVector2Array([mids[i], right[i], _edge(1.0, (right[i].y + right[i + 1].y) * 0.5), right[i + 1], mids[i + 1]]))
		var k := ROWS.size() - 2; cut.append(PackedVector2Array([left[k], mids[k], right[k], _edge(1.0, 3.85), _edge(1.0, 4.12), mids[k + 1], _edge(-1.0, 4.12), _edge(-1.0, 3.85)]))
		var way := _way()
		for i in cut.size():
			var mid := Vector2.ZERO; for v: Vector2 in cut[i]: mid += v / cut[i].size()
			var m := MeshInstance3D.new(); m.name = "Piece_%d" % i; m.mesh = _piece(cut[i], mid); m.material_override = silver; w.add_child(m); var home := glass.transform * Transform3D(Basis.IDENTITY, Vector3(mid.x, mid.y, 0.0)); m.transform = home
			# (it lies down with its face up and its long side across)
			var at: Vector3 = way[i][0]; var to: Vector3 = way[i][1]; var over := Vector3.UP.cross(to).normalized(); var flat := Basis(over, to, Vector3.UP).orthonormalized(); if flat.determinant() < 0.0: flat = Basis(-over, to, Vector3.UP)
			flat = Basis(to, r.randf_range(-0.05, 0.05)) * Basis(Vector3.UP, r.randf_range(-0.12, 0.12)) * flat; c = CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(2.7, 0.16, 1.55); c.transform = Transform3D(Basis(over, to.cross(over), to).orthonormalized(), at + Vector3(0, -0.08, 0)); c.disabled = true; steps.add_child(c)
			pieces.append({"m": m, "home": home, "lie": Transform3D(flat.scaled_local(Vector3.ONE * GREW), at), "at": 0.16 + 0.055 * i, "down": false, "shape": c, "sunk": 0.0, "spin": Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()})
		var l := OmniLight3D.new(); l.name = "Gleam"; l.light_color = Color(0.72, 0.88, 1.0); l.light_energy = 1.5; l.omni_range = 6.5; l.position = Vector3(-0.8, 3.4, 2.6); l.shadow_enabled = false; glass.add_child(l)
		# somebody in it
		_mm = MultiMesh.new(); _mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_colors = true; _mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2.4, 2.4); _mm.mesh = q; _mm.instance_count = 1; _mm.set_instance_transform(0, Transform3D.IDENTITY); _mm.set_instance_color(0, Color(1.0, 0.70, 0.16, 0.0)); _mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
		_who = ShaderMaterial.new(); _who.shader = load("res://shaders/watching.gdshader"); var e := MultiMeshInstance3D.new(); e.name = "WhoIsThat"; e.multimesh = _mm; e.material_override = _who; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.add_child(e); e.position = Vector3(0.1, 2.5, 0.12)
	func setup(w: Node3D) -> void: super.setup(w); if ResourceLoader.exists(of.SOUNDS + "drag.ogg"): _creak.stream = load(of.SOUNDS + "drag.ogg")
	static func _edge(e: float, h: float) -> Vector2: return Vector2(e * (1.75 if h <= 2.55 else sqrt(maxf(1.75 * 1.75 - (h - 2.55) * (h - 2.55), 0.0))), h)
	## Where each one ends up: [where, which way it goes on].
	static func _way() -> Array:
		var line := PackedVector3Array(); for k in 61: var t := k / 60.0; line.append(WAY[0] * (1 - t) * (1 - t) + WAY[1] * 2 * t * (1 - t) + WAY[2] * t * t)
		var long := 0.0; for k in 60: long += line[k].distance_to(line[k + 1])
		var o := []; var n := 2 * (ROWS.size() - 2) + 1
		for i in n:
			var want := long * (i + 0.5) / n; var k := 0; while k < 59 and want > line[k].distance_to(line[k + 1]): want -= line[k].distance_to(line[k + 1]); k += 1
			o.append([line[k].move_toward(line[k + 1], want), (line[k + 1] - line[k]).normalized()])
		return o
	static func _piece(cut: PackedVector2Array, mid: Vector2) -> ArrayMesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := cut.size(); var a := []; for v in cut: a.append((v - mid) * 0.985)
		var inner := []; for v: Vector2 in a: inner.append(v * (1.0 - 0.035 / maxf(v.length(), 0.1)))
		var put := func(p: Vector3, q: Vector3, u: Vector3, nn: Vector3) -> void: for v: Vector3 in ([p, q, u] if (q - p).cross(u - p).dot(nn) < 0.0 else [p, u, q]): st.set_normal(nn); st.add_vertex(v)
		for i in n:
			var b: Vector2 = a[i]; var c: Vector2 = a[(i + 1) % n]; var bi: Vector2 = inner[i]; var ci: Vector2 = inner[(i + 1) % n]; var out := (b + c).normalized(); var slope := Vector3(out.x, out.y, 1.0).normalized()
			put.call(Vector3(0, 0, 0.02), Vector3(bi.x, bi.y, 0.02), Vector3(ci.x, ci.y, 0.02), Vector3.BACK); put.call(Vector3(bi.x, bi.y, 0.02), Vector3(b.x, b.y, 0.0), Vector3(c.x, c.y, 0.0), slope); put.call(Vector3(bi.x, bi.y, 0.02), Vector3(c.x, c.y, 0.0), Vector3(ci.x, ci.y, 0.02), slope)
			put.call(Vector3(b.x, b.y, 0.0), Vector3(b.x, b.y, -0.03), Vector3(c.x, c.y, -0.03), Vector3(out.x, out.y, 0)); put.call(Vector3(b.x, b.y, 0.0), Vector3(c.x, c.y, -0.03), Vector3(c.x, c.y, 0.0), Vector3(out.x, out.y, 0)); put.call(Vector3(0, 0, -0.03), Vector3(b.x, b.y, -0.03), Vector3(c.x, c.y, -0.03), Vector3.FORWARD)
		return st.commit()
	static func _frame(s, r: RandomNumberGenerator, _l, _p) -> void:
		THINGS._deep(s); var out := PackedVector3Array(); for h: float in [-0.6, 0.6, 1.6, 2.55]: out.append(Vector3(-1.93, h, 0))
		for k in 13: var a := PI * (1.0 - (k + 1) / 14.0); out.append(Vector3(cos(a) * 1.93, 2.55 + sin(a) * 1.93, 0))
		for h: float in [2.55, 1.6, 0.6, -0.6]: out.append(Vector3(1.93, h, 0))
		s.tube(out, 0.17, "gold", 10); var thin := PackedVector3Array(); for v in out: thin.append(Vector3(v.x, v.y, 0.14) + (Vector3(-v.x, 2.55 - v.y, 0) if v.y > 2.55 else Vector3(-v.x, 0, 0)).normalized() * 0.13)
		s.tube(thin, 0.045, "trim", 6); for v in thin.size(): thin[v].z = -0.10
		s.tube(thin, 0.06, "dark", 6)
		# leaves all the way up it, a face at the top with its tongue out, feet
		for k in 22:
			var t := (k + 0.5) / 22.0 * (out.size() - 1); var i := int(t); var at := out[i].lerp(out[i + 1], t - i); var way := (out[i + 1] - out[i]).normalized(); if at.y < 0.2: continue
			var side := way.cross(Vector3.BACK); for e: float in [-1.0, 1.0]: s.tube(THINGS.bent([at + Vector3(0, 0, 0.10), at + side * 0.24 * e + way * 0.12 + Vector3(0, 0, 0.16), at + side * 0.30 * e + way * 0.34 + Vector3(0, 0, 0.05)], 6), PackedFloat32Array([0.05, 0.075, 0.07, 0.055, 0.04, 0.03, 0.012]), "gold", 6)
		var top := Vector3(0, 4.62, 0.10); s.egg(top, Vector3(0.36, 0.34, 0.20), "gold", Basis.IDENTITY, 18, 12); for e: float in [-1.0, 1.0]:
			s.egg(top + Vector3(e * 0.13, 0.08, 0.16), Vector3(0.075, 0.05, 0.05), "dark", Basis.IDENTITY, 10, 6); s.egg(top + Vector3(e * 0.27, 0.27, 0.0), Vector3(0.13, 0.13, 0.07), "gold", Basis.IDENTITY, 12, 8); s.tube(THINGS.bent([top + Vector3(e * 0.32, -0.02, 0), top + Vector3(e * 0.75, 0.24, 0.02), top + Vector3(e * 1.05, -0.10, 0.02), top + Vector3(e * 0.86, -0.26, 0.04), top + Vector3(e * 0.76, -0.10, 0.04)], 14), 0.055, "gold", 7)
		s.tube(THINGS.bent([top + Vector3(-0.20, -0.09, 0.16), top + Vector3(0, -0.19, 0.20), top + Vector3(0.20, -0.09, 0.16)], 8), 0.018, "dark", 5); s.egg(top + Vector3(0.03, -0.24, 0.19), Vector3(0.06, 0.11, 0.03), "trim", Basis.IDENTITY, 10, 6)
		for e: float in [-1.0, 1.0]: s.box(Vector3(0.46, 0.5, 0.5), Vector3(e * 1.93, 0.05, 0), "trim"); s.egg(Vector3(e * 1.93, 0.36, 0), Vector3(0.26, 0.12, 0.27), "gold", Basis.IDENTITY, 14, 8); s.solid(Vector3(0.42, 4.0, 0.42), Vector3(e * 1.98, 1.8, 0))
		for e: float in [-1.0, 1.0]: THINGS.chain(s, Vector3(e * 1.40, 4.10, -0.05), Vector3(e * 1.75, 10.4, -1.3), 0.0, 0.17, "dark")
		s.tube(PackedVector3Array([Vector3(-1.9, -0.06, 0), Vector3(1.9, -0.06, 0)]), 0.10, "trim", 8)

	func knock(many := 1) -> void:
		super.knock(many); if open > 0.0: return
		if gate: gate.hit = 1.0; gate.strikes += 2; gate._lay(); gate._crackle()
		for p in LIFE.pets(self):                                       # (it doesn't like it either)
			var off: Vector3 = p.global_position + Vector3.UP * 0.6 - at(); if absf(off.x) > 1.9 or absf(off.z) > 2.4 or absf(off.y) > 3.2 or not p.has_method("swatted"): continue
			p.swatted(Vector3(signf(off.x) if absf(off.x) > 0.05 else 1.0, 0.0, 0.0), 4.6); load(LIFE.ANIME).emote(p, "shock", 0.9)
	func _swing(_t: float) -> Transform3D: return Transform3D.IDENTITY
	func _landed(shut: bool) -> void: if not shut: LIFE.sfx(self, "bell", -10.0, 0.5)
	func _more(dt: float) -> void:
		if gate == null: gate = of.place.find_child("LightningGate", true, false)
		if gate: gate.out = smoothstep(0.0, 0.10, open)
		_shape.disabled = open > 0.06; pane.get_child(0).disabled = open > 0.12
		# who's that?
		var p: Node3D = null; var least := 22.0
		for q in LIFE.pets(self): var d: float = q.global_position.distance_to(at()); if d < least: least = d; p = q
		_there = move_toward(_there, 1.0 if p and open == 0.0 and least < 13.0 else 0.0, dt * (0.35 if open == 0.0 else 4.0)); _grin = move_toward(_grin, 1.0 if _there > 0.95 and (_left > 0 or shook > 0.0) else 0.0, dt * (1.2 if _left > 0 or shook > 0.0 else 0.4))
		var look := Vector3.ZERO; if p: look = (glass.to_local(p.global_position + Vector3.UP * 0.7) - Vector3(0.1, 2.5, 0)).normalized()
		_mm.set_instance_color(0, Color(1.0, 0.70, 0.16, 0.75 * smoothstep(0.0, 0.5, _there))); _mm.set_instance_custom_data(0, Color(_there, clampf(look.x, -1, 1), clampf(look.y, -1, 1), _grin))
		if open == 0.0: return
		if fallen == 0 and open > 0.12: fallen = 1; LIFE.sfx(glass, "ice_shatter", 2.0, 0.62); LIFE.sfx(glass, "ice_shatter", -3.0, 1.1)
		for i in pieces.size():
			var b: Dictionary = pieces[i]; var t := clampf((open - b.at) / 0.24, 0.0, 1.0)
			if b.down:
				var on := false; for q in LIFE.pets(self): var v: Vector3 = of.place.to_local(q.global_position) - b.lie.origin; on = on or Vector2(v.x, v.z).length() < 1.1 and absf(v.y) < 0.4
				if on and b.sunk < 0.004: LIFE.sfx(b.m, "tap", -12.0, 1.7 + 0.06 * i)
				b.sunk = move_toward(b.sunk, 0.05 if on else 0.0, dt * 0.35); b.m.position.y = b.lie.origin.y - b.sunk; continue
			if t <= 0.0:
				if open > 0.10: b.m.transform = b.home * Transform3D(Basis(b.spin, 0.05 * smoothstep(0.10, 0.16, open)), Vector3(0, 0, 0.05 * smoothstep(0.10, 0.16, open)))
				continue
			var e := t * t * (3.0 - 2.0 * t); var turn := Basis(b.spin, sin(t * PI) * 2.6) * Basis(b.home.basis.get_rotation_quaternion().slerp(b.lie.basis.get_rotation_quaternion(), e))
			b.m.transform = Transform3D(turn.scaled_local(Vector3.ONE * lerpf(1.0, GREW, e)), b.home.origin.lerp(b.lie.origin, e) + Vector3(0, sin(t * PI) * 2.3, 0))
			if t >= 1.0: b.down = true; b.shape.disabled = false; b.m.transform = b.lie; fallen += 1; shook = maxf(shook, 0.2); LIFE.sfx(b.m, "tap", -2.0, 1.1 + 0.05 * i)


# ------------------------------------------------------------------------------------------------------------- the cage

## Up there under the slab, empty, with its door shut; and down here a ball on the other end of the chain. That's what you knock with. When it's yours the ball goes up and the cage comes down, as far as the edge of the hole, and opens.
## Get in, right in. Then it shuts (it's the only door here that's locked from the outside), and it goes on down the hole: into the dock.
## It's a lift, then, with somebody else's idea of where you're going. Anybody left up here, or down there, only has to stand by the hole when it's empty.
class CageDoor extends Door:
	const HUNG := 23.7; const RIM := 13.23; const SILL := 4.88; const AXIS := Vector3(-4.5, 0, 0); const R := 1.72; const LID := 5.95; const BALL := Vector3(-6.78, 10.05, -1.60); const FAST := 3.6
	const SHUT_UP := 0.0; const AT_RIM := -2.7489; const AT_DOCK := 0.3927                                              # (which way it's turned, so that its door's square to the world: pets' boxes don't turn)
	var room_: Node3D; var y := HUNG; var turned := 0.0; var deep := 0.0; var phase := "hung"; var ajar := 0.0; var trips := 0; var low := -7.12; var leaf: Node3D; var ball: Ball; var lid: StaticBody3D; var broken := false
	var _gap: CollisionShape3D; var _tongue: Node3D; var _plate: CollisionShape3D; var _on := 0.0; var _just := false; var _v := 0.0; var _links: Links; var _ball_links: Links; var _ladder: Node3D; var _loose := -1.0; var _where := 0; var _shoo := 0.0; var _off := false; var _clank := 0.0; var _planks := []; var _lamp: OmniLight3D; var _swung := Vector2.ZERO; var _swing_v := Vector2.ZERO; var _lantern: Node3D
	func setup(w: Node3D) -> void: super.setup(w); _voice.position = Vector3(0, -17.0, 0)                                # (whoever it is, they're down the hole)
	func _make(w: Node3D) -> void:
		id = "cage"; stays = true; secs = 5.4; rest = Transform3D(Basis.IDENTITY, Vector3(AXIS.x, HUNG, 0)); middle = BALL - rest.origin; process_physics_priority = -40; low = load("res://scripts/world/wonder_court.gd").DOCK + SILL
		var iron: Dictionary = (THINGS.IRON as Dictionary).merged(THINGS.BONE); var look: Node3D = THINGS.own(self, "cage", THINGS.cage, Vector3.ZERO, 0.0, 130.0, iron, "Look"); for b in look.find_children("*", "StaticBody3D", true, false): b.free()
		leaf = Node3D.new(); leaf.name = "Leaf"; leaf.position = Vector3(R, 0, 0); add_child(leaf); THINGS.own(leaf, "cage leaf", THINGS.cage_leaf, Vector3.ZERO, 0.0, 130.0, iron, "Look")
		for h in [[-SILL - 0.06, 0.12], [-0.26, 0.32]]: var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = R * 0.99; c.shape.height = h[1]; c.position.y = h[0]; add_child(c)
		var bars := AnimatableBody3D.new(); bars.name = "Bars"; bars.sync_to_physics = false; bars.collision_layer = 8; bars.collision_mask = 0; add_child(bars)     # (you can't get through them. A camera can)
		_tongue = Node3D.new(); _tongue.name = "Tongue"; _tongue.position = Vector3(cos(PI / 8.0) * 1.60, -SILL + 0.02, sin(PI / 8.0) * 1.60); _tongue.rotation_order = EULER_ORDER_YXZ; _tongue.rotation = Vector3(-PI / 2, PI / 2 - PI / 8.0, 0); add_child(_tongue)
		THINGS.own(_tongue, "cage tongue", func(s, _r, _l, _p): THINGS._deep(s); s.box(Vector3(1.22, 0.05, 1.30), Vector3(0, -0.025, 0.65), "bronze"); for e: float in [-1.0, 1.0]: s.box(Vector3(0.10, 0.09, 1.30), Vector3(e * 0.57, -0.02, 0.65), "copper"); for k in 4: s.box(Vector3(1.0, 0.02, 0.05), Vector3(0, 0.008, 0.25 + k * 0.28), "copper")
			, Vector3.ZERO, 0.0, 90.0, iron, "Look"); _plate = CollisionShape3D.new(); _plate.shape = BoxShape3D.new(); _plate.shape.size = Vector3(1.24, 0.08, 1.34); _plate.transform = Transform3D(Basis(Vector3.UP, PI / 2 - PI / 8.0), Vector3(cos(PI / 8.0) * 2.25, -SILL - 0.042, sin(PI / 8.0) * 2.25)); _plate.disabled = true; add_child(_plate)
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0; var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.28, 4.5, 0.10); c.transform = Transform3D(Basis(Vector3.UP, PI / 2 - a), Vector3(cos(a) * R * 0.95, -2.62, sin(a) * R * 0.95)); bars.add_child(c); if k == 0: _gap = c
		_links = Links.new(); w.add_child(_links); _links.setup(AXIS, 170); _ball_links = Links.new(); w.add_child(_ball_links); _ball_links.setup(Vector3(BALL.x, 0, BALL.z), 80); _links.hang(y + 0.1, 25.5); _ball_links.hang(BALL.y + 0.50, 25.5)
		ball = Ball.new(); w.add_child(ball); ball.setup(self, BALL)
		# a light in it, so that you can see what you're getting into
		_lantern = Node3D.new(); _lantern.name = "Lantern"; _lantern.position.y = -0.45; add_child(_lantern); THINGS.own(_lantern, "cage lantern", func(s, _r, _l, _p):
			THINGS._deep(s); s.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, -0.42, 0)]), 0.014, "bronze", 5); s.at = Transform3D(Basis.IDENTITY, Vector3(0, -0.92, 0))
			s.turned(PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.19, 0.04), Vector2(0.14, 0.07)]), Vector3.ZERO, "copper", 12); s.turned(PackedVector2Array([Vector2(0.20, 0.36), Vector2(0.15, 0.42), Vector2(0.05, 0.50)]), Vector3.ZERO, "copper", 12)
			s.egg(Vector3(0, 0.20, 0), Vector3(0.075, 0.12, 0.075), "amber", Basis.IDENTITY, 10, 8); for k in 4: s.beam(Vector3(cos(k * PI / 2) * 0.16, 0.05, sin(k * PI / 2) * 0.16), Vector3(cos(k * PI / 2) * 0.16, 0.37, sin(k * PI / 2) * 0.16), 0.02, 0.02, "bronze")
			, Vector3.ZERO, 0.0, 60.0, iron, "Look"); _lamp = OmniLight3D.new(); _lamp.position.y = -0.95; _lamp.light_color = Color(1.0, 0.70, 0.36); _lamp.light_energy = 2.6; _lamp.omni_range = 6.5; _lamp.omni_attenuation = 1.2; _lantern.add_child(_lamp)
		_ladder = THINGS.own(w, "ladder long", THINGS.ladder.bind(9.2), Vector3(AXIS.x, HUNG - 5.1, 0), PI / 2, 80.0, {}, "CageLadder")
		# till then there's boards over the hole. Somebody nailed them down, and somebody's written on them
		lid = StaticBody3D.new(); lid.name = "Boards"; lid.add_to_group("land"); lid.position = Vector3(AXIS.x, LID, 0); w.add_child(lid); var top := CollisionShape3D.new(); top.shape = CylinderShape3D.new(); top.shape.radius = 4.1; top.shape.height = 0.5; top.position.y = -0.25; lid.add_child(top)
		for k in 9:
			var x := (k - 4) * 0.86; var long := sqrt(maxf(4.1 * 4.1 - x * x, 0.3)) * 2.0; var b: Node3D = THINGS.own(lid, "cage board %d" % absi(k - 4), func(s, r: RandomNumberGenerator, _l, _p): THINGS._deep(s); s.box(Vector3(0.82, 0.09, long), Vector3(0, -0.05, 0), "wood"); for e: float in [-1.0, 1.0]: s.egg(Vector3(r.randf_range(-0.2, 0.2), 0.0, e * long * 0.30), Vector3(0.05, 0.03, 0.05), "bronze", Basis.IDENTITY, 7, 4)
				, Vector3(x, 0.02 * (k % 3), 0), 0.03 * sin(k * 5.0), 60.0, {"wood": Color("4d3a2a")}, "Board"); _planks.append([b, Vector3(sin(k * 3.0) * 1.2, -2.0, cos(k * 5.0) * 1.2), Vector3(cos(k * 2.0), 0.3, sin(k * 7.0)).normalized()])
		var said: Label3D = THINGS.says(lid, "NOT THIS WAY\n(yet)", Vector3(0, 0.10, 0), 0.0085, Color(0.72, 0.68, 0.56), 40.0); said.rotation = Vector3(-PI / 2, 0.45, 0); said.font = load("res://assets/ui/roster_cards/Caveat_700Bold.ttf"); said.shaded = true; said.name = "Said"
	func clack() -> void: super.clack(); LIFE.sfx(self, "bell", -6.0, 0.4); _loose = 0.0
	func _landed(shut: bool) -> void: if not shut: LIFE.sfx(self, "thud", 0.0, 0.5); LIFE.sfx(self, "bell", -10.0, 0.6); phase = "rim"; _just = false
	func _swing(_t: float) -> Transform3D: return rest.affine_inverse() * _now()
	## It doesn't stop being a lift halfway down because somebody's put their key away: it's up under the slab again before it's shut.
	func _process(dt: float) -> void:
		if phase != "hung": wide = true
		super._process(dt)
	func _now() -> Transform3D: return Transform3D(Basis(Vector3.UP, turned), Vector3(AXIS.x, y, 0))
	func at_floor() -> float: return y - SILL
	## Is that one in it?
	func riding(p: Node3D) -> bool: var v: Vector3 = p.global_position - (get_parent() as Node3D).global_position - Vector3(AXIS.x, y, 0); return Vector2(v.x, v.z).length() < R + 0.05 and v.y > -SILL - 0.45 and v.y < -0.4
	func _physics_process(dt: float) -> void:
		var home: Vector3 = (get_parent() as Node3D).global_position; var was := y; var pets := LIFE.pets(self); var aboard := pets.filter(riding); if room_ == null and of.rooms.has("cage"): room_ = of.rooms.cage; room_.set("lift_", self)
		if phase == "hung": var k := open * open * (3.0 - 2.0 * open); y = lerpf(HUNG, RIM, k); turned = lerpf(SHUT_UP, AT_RIM, k)
		# nobody's key, nobody in it, nobody left down there: up it goes, and it wants asking again
		if phase == "rim" and not unlocked and _on < 1.25 and aboard.is_empty() and not _anybody(pets): _off = true
		elif _off and (phase != "rim" or unlocked or not aboard.is_empty()): _off = false
		if _off and ajar <= 0.0: _off = false; phase = "hung"; LIFE.sfx(self, "bell", -8.0, 0.6)
		var stood := (phase == "rim" or phase == "dock") and not _off; ajar = move_toward(ajar, 1.0 if stood and _on < 1.25 else 0.0, dt * (1.1 if stood and _on < 1.25 else 4.5)); leaf.rotation.y = 1.95 * smoothstep(0.0, 1.0, ajar); _tongue.rotation.x = -PI / 2 * (1.0 - smoothstep(0.1, 1.0, ajar)); _gap.disabled = ajar > 0.35; _plate.disabled = ajar < 0.9
		if stood and ajar >= 0.99 or _on >= 1.25: _wait_for(dt, pets, aboard, home)
		if phase == "down" or phase == "up": _go(dt, pets, home)
		_catch(pets, home); if absf(y - was) > 0.0: _links.hang(y + 0.1, 25.5); var up := minf(BALL.y + HUNG - y, 24.6); ball.lift(up); _ball_links.hang(up + 0.50, 25.5); _clank -= absf(y - was); if _clank <= 0.0: _clank = 1.1; LIFE.sfx(self, "tap", -9.0, randf_range(0.42, 0.55), -1.0)
		_shade(); _tidy(dt); _swing_v += (-_swung * 11.0 - _swing_v * 0.9 + Vector2(sin(trips * 2.0 + y * 1.7), cos(y * 1.3)) * absf(y - was) / maxf(dt, 0.001) * 0.35) * dt; if shook > 0.5: _swing_v += Vector2(0.5, 0.3) * dt * 6.0
		_swung += _swing_v * dt; _lantern.rotation = Vector3(_swung.x, 0, _swung.y)
	func _anybody(pets: Array) -> bool: return room_ != null and pets.any(func(p): return room_.inside(p.global_position + Vector3.UP * 0.3))
	func _wait_for(dt: float, pets: Array, aboard: Array, home: Vector3) -> void:
		if _on >= 1.25:                                                 # (it's shutting)
			if ajar <= 0.0: _on = 0.0; phase = "down" if phase == "rim" else "up"; _v = 0.0; LIFE.sfx(self, "bell", -4.0, 0.7); LIFE.sfx(self, "thud", 0.0, 1.1)
			return
		if aboard.is_empty(): _just = false
		var way := Vector3.RIGHT.rotated(Vector3.UP, turned - PI / 8.0); var middle_ := false; var doorway := false
		for p in pets:
			var v: Vector3 = p.global_position - home - Vector3(AXIS.x, at_floor(), 0); if absf(v.y) > 1.6: continue
			var out := Vector2(v.x, v.z).length(); if out < 1.05: middle_ = true
			elif out < 3.0 and Vector3(v.x, 0, v.z).normalized().dot(way) > 0.72: doorway = true
		if not aboard.is_empty(): _on = _on + dt if middle_ and not doorway and not _just else 0.0
		else:                                                           # empty: is there anybody at the other end who'd like it?
			var called := phase == "dock" and not unlocked and not _anybody(pets)
			for p in pets:
				var v: Vector3 = p.global_position - home; if doorway: break
				if phase == "rim": called = called or room_ != null and v.y < load("res://scripts/world/wonder_court.gd").HIGH and Vector2(v.x - AXIS.x, v.z).length() < 4.6
				else: called = called or v.y > 5.0 and v.y < 13.0 and Vector2(v.x - AXIS.x, v.z).length() < 5.2
			_on = _on + dt * 0.8 if called else 0.0
	func _go(dt: float, pets: Array, home: Vector3) -> void:
		var to := low if phase == "down" else RIM; var left := absf(to - y); var under := false; _shoo -= dt
		if phase == "down":
			for p in pets:                                              # (mind your head)
				var v: Vector3 = p.global_position - home - Vector3(AXIS.x, at_floor(), 0); if v.y > -0.5 or v.y < -3.2 or Vector2(v.x, v.z).length() > 2.35 or not p.has_method("is_on_floor") or not p.is_on_floor(): continue
				under = true; if _shoo <= 0.0 and p.has_method("swatted"): p.swatted((Vector3(1.0, 0, 0.001) + Vector3(v.x, 0, v.z) * 0.2).normalized(), 5.2)
			if under and _shoo <= 0.0: _shoo = 0.6
		_v = 0.0 if under else move_toward(_v, minf(FAST, sqrt(left) * 1.7 + 0.15), dt * 2.2); y = move_toward(y, to, _v * dt); deep = clampf((RIM - y) / (RIM - low), 0.0, 1.0); turned = lerpf(AT_RIM, AT_DOCK, smoothstep(0.08, 0.92, deep))
		if not broken and at_floor() < LID + 1.0: _crash()
		if y == to: phase = "dock" if phase == "down" else "rim"; _just = true; trips += 1; _v = 0.0; shook = 0.6; LIFE.sfx(self, "thud", 0.0, 0.6)
	func _crash() -> void: broken = true; lid.collision_layer = 0; lid.get_node("Said").visible = false; LIFE.sfx(lid, "punch", 0.0, 0.6); LIFE.sfx(lid, "thud", 0.0, 0.8)
	## Down the hole without it: nobody comes to any harm. It isn't that sort of a hole. (They're to have a fair trial first.)
	func _catch(pets: Array, home: Vector3) -> void:
		for p in pets:
			var v: Vector3 = p.global_position - home; if p.get("puppet") == true or not "velocity" in p or v.y > 8.6 or v.y < at_floor() - 0.5 and phase == "hung" or v.y < low - SILL or Vector2(v.x - AXIS.x, v.z).length() > 3.3: continue
			if p.velocity.y < -8.0: p.velocity.y = -8.0
			if p.get("_unassisted_drop_start") != null: p.set("_unassisted_drop_start", INF)
	func _tidy(dt: float) -> void:
		if _loose >= 0.0 and _ladder.visible: _loose += dt; _ladder.position.y -= 9.0 * _loose * dt; _ladder.rotation.x += dt * 0.25; _ladder.visible = _ladder.position.y > 2.0
		if broken and lid.visible:
			for q in _planks: var b: Node3D = q[0]; q[1].y -= 14.0 * dt; b.position += q[1] * dt; b.rotate(q[2], dt * 3.0)
			if (_planks[0][0] as Node3D).position.y < -16.0: lid.visible = false
	## Whose light it's in: up here, or down there.
	func _shade() -> void:
		var now := 1 if at_floor() < 4.7 else 0; if now == _where: return
		_where = now; for v in find_children("*", "VisualInstance3D", true, false): v.layers = 1 << 3 if now else of.place.LAYER; if v is Light3D: v.light_cull_mask = v.layers


## What it hangs on: so many links, from there to there, and they go where it goes.
class Links extends MultiMeshInstance3D:
	const EACH := 0.20
	func setup(at: Vector3, many: int) -> void:
		name = "Links"; position = at; var t := TorusMesh.new(); var lite: bool = load("res://scripts/visual/how_fine.gd").lite; t.inner_radius = 0.075; t.outer_radius = 0.125; t.rings = 8 if lite else 14; t.ring_segments = 4 if lite else 7; multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = t; multimesh.instance_count = many
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.20, 0.155, 0.12); m.metallic = 0.55; m.roughness = 0.55; material_override = m; custom_aabb = AABB(Vector3(-0.3, -16, -0.3), Vector3(0.6, 44, 0.6)); visibility_range_end = 130.0; layers = (1 << 2) | (1 << 3); set_meta("both", true)
	func hang(from: float, to: float) -> void:
		var n := clampi(int((to - from) / EACH) + 1, 0, multimesh.instance_count); multimesh.visible_instance_count = n
		for k in n: multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, (k % 2) * PI / 2) * Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(0.62, 1.0, 1.0)), Vector3(0, from + k * EACH, 0)))


## The other end of the chain. It's been hit before.
class Ball extends AnimatableBody3D:
	const LIFE = preload("res://scripts/world/wonder_life.gd")
	const THINGS = preload("res://scripts/world/wonder_things.gd")
	var door: Node3D; var home := Vector3.ZERO; var _push := Vector3.ZERO; var _at := Vector3.ZERO
	func setup(d: Node3D, at: Vector3) -> void:
		sync_to_physics = false; door = d; name = "Ball"; home = at; position = at; add_to_group("land"); var c := CollisionShape3D.new(); c.shape = SphereShape3D.new(); c.shape.radius = 0.52; add_child(c)
		THINGS.own(self, "cage ball", func(s, r: RandomNumberGenerator, _l, _p): THINGS._deep(s); s.egg(Vector3.ZERO, Vector3.ONE * 0.52, "bronze", Basis.IDENTITY, 26, 16); s.turned(PackedVector2Array([Vector2(0.53, -0.05), Vector2(0.56, 0.0), Vector2(0.53, 0.05)]), Vector3.ZERO, "copper", 26); s.tube(PackedVector3Array([Vector3(0, 0.46, 0), Vector3(0, 0.62, 0)]), 0.07, "bronze", 8); for k in 9: var a := TAU * k / 9.0; s.egg(Vector3(cos(a) * 0.53, 0.0, sin(a) * 0.53), Vector3.ONE * 0.05, "copper", Basis.IDENTITY, 7, 5)
			, Vector3.ZERO, 0.0, 90.0, THINGS.IRON, "Look")
	func smash_at(charged: bool, _where: Vector3, normal: Vector3) -> bool: _push += Vector3(-normal.x, 0, -normal.z).normalized() * (2.4 if charged else 1.5); LIFE.sfx(self, "bell", -5.0, 0.5); door.knock(3 if charged else 1); return true
	func lift(y: float) -> void: home.y = y
	func _physics_process(dt: float) -> void: _push += (-_at * 16.0 - _push * 1.1) * dt; _at += _push * dt; position = home + _at + Vector3.UP * _at.length_squared() * 0.06
