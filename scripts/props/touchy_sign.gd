extends StaticBody3D
## A sign that's had enough. Hit it and it wobbles and its snow comes down; hit it a third time and it leans back, turns to look at whoever
## it was, and smacks them flat. Then it stands up again as if nothing had happened.
##   TouchySign.new().build(post, board, snow)      three things made round the same foot; +Z is the side you read
## Whoever's under it when it comes down gets it: anyone with flattened() (pet.gd), and the townsfolk are knocked over.

signal smacked(who: Array)
const PATIENCE := 3                       # hits
const FORGETS := 14.0                     # seconds
const LONG := 3.0                         # foot to top
const SIGN_CREAK := "res://assets/sfx/ambient/contact_sign_wood_creak.ogg"
const WOOD_CREAK := ["res://assets/sfx/mansion_door_creak_1.ogg", "res://assets/sfx/mansion_door_creak_2.ogg"]
const WOOD_IMPACT := "res://assets/sfx/ambient/ja_wu_stick_impact.ogg"
var stem := Node3D.new()                  # turns round the post, and tips from the foot
var board := Node3D.new()                 # rattles on its two nails
var snow: Node3D
var hits := 0
var state := "stands"                     # "looks", "falls", "lies", "rises"
var _since := 0.0
var _t := 0.0
var _lean := Vector3.ZERO                 # tip x, turn y, roll z: a spring each
var _speed := Vector3.ZERO
var _rattle := Vector2.ZERO               # the board: roll, tip
var _rattling := Vector2.ZERO
var _white := 1.0
var _to := 0.0                            # which way it's going to come down
var _flat := 1.45
var _who: Node3D
var _board_shape: CollisionShape3D
var _middle := Vector3(0, 1.9, 0)


func build(post: Node3D, plank: Node3D, white: Node3D, solid := Vector3(2.3, 1.7, 0.16)) -> Node3D:
	add_child(stem); stem.add_child(post); stem.add_child(board); board.position = _middle; board.add_child(plank); plank.position = -_middle; snow = white; board.add_child(snow); snow.position = -_middle
	_board_shape = _box(solid, _middle + Vector3(0, 0, 0.02)); _box(Vector3(0.3, 1.2, 0.3), Vector3(0.03, 0.5, -0.1)); return self


func _box(size: Vector3, mid: Vector3) -> CollisionShape3D: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position = mid; add_child(c); return c
func _ready() -> void: set_physics_process(false)


# ---------------------------------------------------------------- hit

func smash(_charged := false) -> bool: return knock(Vector3.INF, basis.z, false)
func smash_at(charged: bool, where: Vector3, normal: Vector3) -> bool: return knock(where, -normal, charged)
func get_hit(dir: Vector3, hard := 1.0, _by: Node = null) -> void: knock(Vector3.INF, dir, hard > 1.0)
func shake() -> void: _shove(global_basis.inverse() * Vector3(randf() - 0.5, 0, randf() - 0.5), 0.5); _drop(0.25)      # (somebody's run into it: that's not a hit, that's clumsy)


func knock(where: Vector3, way: Vector3, hard: bool) -> bool:
	if state != "stands" or (hits > 0 and _since < 0.22): return true
	hits += 1; _since = 0.0; _who = _nearest(where if where.is_finite() else global_position)
	var here := to_local(where) if where.is_finite() else _middle; _shove(global_basis.inverse() * way, 1.5 if hard else 1.0, clampf(here.x, -1.1, 1.1)); _drop(1.0 if hard or hits > 1 else 0.55)
	_say("punch", -5.0, 1.25); _play(Synth.twang(118.0 + 14.0 * hits), -5.0, 1.0)
	if hits >= PATIENCE: state = "looks"; _t = 0.0
	return true


func _shove(way: Vector3, much: float, side := 0.0) -> void:
	way.y = 0.0; way = way.normalized() * much if way.length() > 0.01 else Vector3.ZERO
	_speed += Vector3(way.z * 1.5, side * way.z * 1.3, -way.x * 1.5); _rattling += Vector2(side * 3.0 + randf_range(-1.5, 1.5) - way.x * 2.0, way.z * 3.4) * much; set_physics_process(true)


func _nearest(at: Vector3) -> Node3D:
	var best: Node3D = null; var least := 4.0
	for p in get_tree().get_nodes_in_group("pet"): if p.global_position.distance_to(at) < least and not p.get("roster_dormant"): least = p.global_position.distance_to(at); best = p
	return best


## Snow off the top of it: [share] of what there is.
func _drop(share: float) -> void:
	if _white < 0.12: return
	var much := _white * share; _white -= much; _show_snow(); set_physics_process(true)
	if not is_inside_tree(): return
	var bits = load("res://scripts/effects/bits.gd").of(self); var fx := get_tree().get_first_node_in_group("snowfx")
	for k in int(4 + 16 * much): var big := randf_range(0.10, 0.28); bits.throw(to_global(Vector3(randf_range(-1.2, 1.2), 2.8, [0.30, 0.30, -0.34][k % 3])), global_basis * Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.4), randf_range(0.2, 1.4) * [1.0, 1.0, -1.0][k % 3]), Vector3(big, big * 0.7, big), Color(0.93, 0.955, 0.99), "snow")
	if fx: fx.puff(to_global(Vector3(randf_range(-0.6, 0.6), 2.7, 0.2)), 0.5 + 0.6 * much)
	load("res://scripts/snow/snow.gd").fall(self, to_global(Vector3(randf_range(-0.7, 0.7), 1.0, 0.65)), 0.16 * much); _say("snow_step", -4.0, 0.7)


func _show_snow() -> void: snow.visible = _white > 0.03; snow.scale = Vector3(1, 1, lerpf(0.55, 1.0, _white)); for m in snow.get_children(): if m is MeshInstance3D: m.position.y = -0.16 * (1.0 - _white)


# ---------------------------------------------------------------- and in time

func _physics_process(dt: float) -> void:
	_t += dt; _since += dt
	if hits > 0 and _since > FORGETS and state == "stands": hits = 0
	match state:
		"looks":                                                             # back it goes, slowly, and round to face them
			if is_instance_valid(_who) and _t < 0.5: var d := to_local(_who.global_position); _to = atan2(d.x, d.z)
			var k := smoothstep(0.0, 0.42, _t); _lean = Vector3(lerpf(_lean.x, -0.46 - 0.02 * sin(_t * 70.0), k), lerp_angle(_lean.y, _to, k), lerpf(_lean.z, 0.0, k)); _speed = Vector3.ZERO
			if _t - dt <= 0.05 and _t > 0.05: _wood_strain(false)
			if _t > 0.72: state = "falls"; _t = 0.0; _board_shape.set_deferred("disabled", true); _flat = _lying(); _say("whoosh", -2.0, 1.1)
		"falls":
			_lean.x = lerpf(-0.46, _flat, pow(minf(_t / 0.13, 1.0), 1.6))
			if _t >= 0.13: state = "lies"; _t = 0.0; _smack()
		"lies":
			_lean.x = _flat - 0.10 * absf(sin(_t * 22.0)) * exp(-_t * 9.0)
			if _t > 0.75: state = "rises"; _t = 0.0; _speed = Vector3.ZERO; _wood_strain(true)
		"rises":                                                             # up, slowly and then all at once
			var k := pow(minf(_t / 0.55, 1.0), 2.2); _lean.x = lerpf(_flat, 0.0, k)
			if _t >= 0.55: state = "stands"; hits = 0; _since = 0.0; _lean = Vector3(0.0, wrapf(_lean.y, -PI, PI), 0.0); _speed = Vector3(-3.4, 0.0, 0.8); _rattling = Vector2(4.0, -5.0); _board_shape.set_deferred("disabled", false); _play(Synth.twang(96.0), -6.0, 1.0)
		"stands":
			_speed += (Vector3(-150.0, -60.0, -150.0) * _lean - _speed * Vector3(3.6, 5.0, 3.6)) * dt; _lean += _speed * dt
	_rattling += (-340.0 * _rattle - _rattling * 4.6) * dt; _rattle += _rattling * dt
	stem.transform = Transform3D(Basis(Vector3.UP, _lean.y) * Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, _lean.z), Vector3.ZERO); board.basis = Basis(Vector3.BACK, clampf(_rattle.x, -0.35, 0.35)) * Basis(Vector3.RIGHT, clampf(_rattle.y, -0.05, 0.07))
	if state != "stands": return
	if _white < 1.0 and _since > 25.0: _white = minf(_white + dt / 60.0, 1.0); _show_snow()                             # (and it snows on it again)
	if hits == 0 and _white >= 1.0 and _lean.length() + _speed.length() * 0.1 + _rattle.length() + _rattling.length() * 0.05 < 0.002: set_physics_process(false)


## How far over it goes before it's lying on what's there.
func _lying() -> float:
	var out := global_basis * Vector3(sin(_to), 0, cos(_to)); var least := 1.50
	for far: float in [1.2, 2.0, 2.8]:
		var at := global_position + out * far; var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 1.0, 1, [get_rid()] + _bodies()))
		if not hit.is_empty(): least = minf(least, PI * 0.5 - atan2(hit.position.y - global_position.y + 0.14, far))
	return least


func _bodies() -> Array[RID]:
	var out: Array[RID] = []
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk") + get_tree().get_nodes_in_group("fallen_snow"): if p is CollisionObject3D: out.append(p.get_rid());
	return out


func _smack() -> void:
	var out := (global_basis * Vector3(sin(_to), 0, cos(_to))).normalized(); var side := out.cross(Vector3.UP); var got := []
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if p.get("roster_dormant"): continue
		var d: Vector3 = p.global_position - global_position; var far := d.dot(out)
		if far < 0.1 or far > LONG + 0.35 or absf(d.dot(side)) > 1.45 or absf(d.y) > 1.6: continue
		got.append(p)
		if p.has_method("flattened"): p.flattened(1.5)
		elif p.has_method("knocked"): p.knocked(out, false)
		elif "squash" in p: p.squash = 0.55
	var mid := global_position + out * 1.9; var fx := get_tree().get_first_node_in_group("snowfx"); var bits = load("res://scripts/effects/bits.gd").of(self)
	for k in 9: var a := TAU * k / 9.0; if fx: fx.puff(mid + Vector3(cos(a), 0.05, sin(a)) * 1.3, 0.9, Vector3(cos(a), 0.2, sin(a)))
	for k in 26: var a := randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); bits.throw(mid + o * randf_range(0.8, 1.4) + Vector3.UP * 0.1, o * randf_range(1.0, 3.2) + Vector3.UP * randf_range(1.2, 3.6), Vector3.ONE * randf_range(0.08, 0.2), Color(0.93, 0.955, 0.99), "snow")
	_white = 0.0; _show_snow()
	# This is the landed board, not the upright sign or a global UI sound.
	var landed := to_global(Basis(Vector3.UP, _to) * Basis(Vector3.RIGHT, _flat) * _middle)
	_wood_land(landed, not got.is_empty())
	var main := get_tree().root.get_node_or_null("Main"); if main and "players" in main: for pl in main.players: if pl.cam and pl.pet in got: pl.cam.shake(0.3)
	var sfx := get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.rumble_at(mid, 0.8, 5.0)
	smacked.emit(got)


func _say(what: String, db: float, pitch: float) -> void: var sfx := get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play(what, to_global(_middle), db, pitch * randf_range(0.95, 1.05))
func _play(stream: AudioStream, db: float, pitch: float) -> void: var sfx := get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play_stream(stream, to_global(_middle), db, pitch)


## The post strains on the existing look/rise transitions, never per frame.
func _wood_strain(rising: bool) -> void:
	var sfx := get_tree().root.get_node_or_null("Sfx")
	if not sfx: return
	var path: String = SIGN_CREAK if ResourceLoader.exists(SIGN_CREAK) else WOOD_CREAK[1 if rising else 0]
	var clip: AudioStream = load(path) if ResourceLoader.exists(path) else Synth.creak()
	if clip: sfx.play_stream(clip, to_global(Vector3(0, .65, 0)), -14.0 if rising else -9.0, .91 if rising else .79, "SFX", 13.0, 2.5)

## One wooden impact for the whole fall (a shorter/softer board-snow thump on a miss).
## Use the same real dry wooden impact as Ja-Wu when present; the original
## native board-slap/twang gives a safe fallback in an older asset pack.
func _wood_land(at: Vector3, hit: bool) -> void:
	var sfx := get_tree().root.get_node_or_null("Sfx")
	if not sfx: return
	if hit:
		var clip: AudioStream = load(WOOD_IMPACT) if ResourceLoader.exists(WOOD_IMPACT) else Synth.twang(168.0, .23)
		if clip: sfx.play_stream(clip, at, -6.0, .91, "SFX", 15.0, 3.0)
		# Preserve the pancake joke, but let the wood establish the contact.
		sfx.play_near("squish", at, 12.0, -12.0, .80)
	else:
		sfx.play_near("thud", at, 11.0, -13.0, .9)
