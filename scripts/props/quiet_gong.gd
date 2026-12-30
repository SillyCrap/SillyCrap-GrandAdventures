extends StaticBody3D
## A sign that says QUIET. It stands just in front of a gong. Lean on it, or butt it, and over it goes.
##   add_child(load("res://scripts/props/quiet_gong.gd").new().build(at, turn, place))        (you read it from +Z; the gong's behind it)
## It gets itself up again after a while. gone(hard) says when it's hit the gong: monk_folk.gd has everybody shush you.
signal gone(hard: float)
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const FAR := 1.02                    # from the sign's foot to the gong
const HIGH := 1.62                   # how high up the middle of the gong is
const REST := 0.56                   # how far over the sign is when it's leaning on it (radians)
const AGAIN := 6.0
var sign_: Node3D; var gong: Node3D; var crashes := 0
var lean := 0.0; var fast := 0.0; var swing := 0.0; var quick := 0.0; var _down := 0.0; var _shaken := -9.0; var _hum := 0.0


func build(at: Vector3, turn: float, place := {}) -> Node3D:
	name = "QuietGong"; position = at; rotation.y = turn; var o := {"style": "temple", "seed": 4, "place": place, "age": 0.3, "colours": {"dark": Color("0a0a0c")}}
	var frame := MAKER.own("quiet gong's frame", o, _frame, 70.0); frame.position.z = -FAR; add_child(frame)
	gong = Node3D.new(); gong.name = "Gong"; gong.position = Vector3(0, 2.72, -FAR); add_child(gong); gong.add_child(MAKER.own("quiet gong", o, _gong, 70.0))
	sign_ = Node3D.new(); sign_.name = "Sign"; add_child(sign_); sign_.add_child(MAKER.own("quiet sign", o, _sign, 70.0))
	for q in [["QUIET", 1.41, 0.0054], ["(this means you)", 1.10, 0.0015]]:
		var l := Label3D.new(); l.text = q[0]; l.font_size = 64; l.pixel_size = q[2]; l.outline_size = 0; l.modulate = Color("5a1f14"); l.position = Vector3(0, q[1], 0.052); l.visibility_range_end = 40.0; l.double_sided = false; sign_.add_child(l)
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.3, 1.7, 0.34); c.shape = b; c.position.y = 0.85; add_child(c); return self


static func _frame(s, _r, _look, _p) -> void:
	for e: float in [-1.0, 1.0]:
		s.stand(Vector3(0.46, 0.30, 0.62), Vector3(e * 1.12, -0.08, 0), "quoin"); s.post(Vector3(e * 1.12, 0.18, 0), 2.75, 0.095, "red_paint", 10); s.post(Vector3(e * 1.12, 0.34, 0), 0.10, 0.12, "gold", 10); s.post(Vector3(e * 1.12, 2.40, 0), 0.10, 0.12, "gold", 10); s.solid(Vector3(0.36, 2.9, 0.4), Vector3(e * 1.12, 1.45, 0))
		s.beam(Vector3(e * 1.12, 2.86, 0), Vector3(e * 1.62, 3.02, 0), 0.13, 0.15, "red_paint"); s.egg(Vector3(e * 1.66, 3.05, 0), Vector3(0.10, 0.12, 0.10), "gold")
	s.beam(Vector3(-1.2, 2.86, 0), Vector3(1.2, 2.86, 0), 0.15, 0.18, "red_paint"); s.beam(Vector3(-1.05, 2.60, 0), Vector3(1.05, 2.60, 0), 0.09, 0.11, "trim2")
	if s.snow > 0.2: s.egg(Vector3(0, 2.98, 0), Vector3(1.15, 0.10, 0.14), "snow", Basis.IDENTITY, 14, 6)


static func _gong(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var was: Transform3D = s.at; var n := 14 if s.low else 36; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, HIGH - 2.72, 0))
	s.turned(PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.66, -0.035), Vector2(0.74, -0.06), Vector2(0.765, -0.02), Vector2(0.765, 0.05), Vector2(0.735, 0.065), Vector2(0.69, 0.03), Vector2(0.44, 0.028), Vector2(0.42, 0.045), Vector2(0.40, 0.028), Vector2(0.24, 0.035), Vector2(0.20, 0.085), Vector2(0.10, 0.12), Vector2(0.0, 0.125)]), Vector3.ZERO, "bronze", n); s.at = was
	for e: float in [-1.0, 1.0]: s.tube(PackedVector3Array([Vector3(e * 0.42, -0.10, 0), Vector3(e * 0.43, -0.30, 0.02), Vector3(e * 0.44, HIGH - 2.72 + 0.62, 0)]), 0.022, "rope", 6)


static func _sign(s, _r, _look, _p) -> void:
	for e: float in [-1.0, 1.0]: s.beam(Vector3(e * 0.40, -0.10, -0.02), Vector3(e * 0.40, 1.80, -0.02), 0.09, 0.08, "bark")
	s.box(Vector3(1.26, 0.72, 0.07), Vector3(0, 1.32, 0.01), "wood"); s.box(Vector3(1.12, 0.60, 0.02), Vector3(0, 1.32, 0.04), "cream")
	for y in [0.955, 1.685]: s.box(Vector3(1.34, 0.055, 0.10), Vector3(0, y, 0.015), "red_paint")
	if s.snow > 0.2: s.egg(Vector3(0, 1.72, 0.01), Vector3(0.60, 0.07, 0.07), "snow", Basis.IDENTITY, 12, 5)


func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, _where: Vector3, _normal: Vector3) -> bool: push(4.2 if charged else 2.4); return not charged
func get_hit(_dir: Vector3, hard := 1.0, _who: Node = null) -> void: push(1.6 + hard)
func shake() -> void: if Time.get_ticks_msec() / 1000.0 - _shaken > 0.5: _shaken = Time.get_ticks_msec() / 1000.0; push(0.9)


## Somebody's touched it.
func push(hard: float) -> void:
	if lean > 0.3:
		quick -= hard * 0.35
		if hard > 1.2: _sound(hard * 0.25)
	else:
		fast = maxf(fast, hard); _sfx("creak_wood", -8.0, 1.0)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if lean > 0.0 or fast > 0.0:
		if _down < AGAIN: fast += (sin(lean) * 9.0 + (0.5 if lean > 0.02 else -0.6)) * dt; lean = maxf(lean + fast * dt, 0.0)
		else: lean = move_toward(lean, 0.0, dt * 0.35); fast = 0.0
		if lean >= REST + maxf(swing, -0.1) * 0.8:
			lean = REST + maxf(swing, -0.1) * 0.8
			if fast > 0.5: quick -= fast * 0.75; crashes += 1; _sound(clampf(fast / 4.0, 0.25, 1.2)); gone.emit(fast); fast *= -0.30
			elif fast > 0.0: fast = 0.0
		if absf(lean - REST) < 0.12: _down += dt
		if lean <= 0.0: lean = 0.0; fast = 0.0; _down = 0.0
		sign_.rotation.x = -lean
	if absf(swing) + absf(quick) > 0.002: quick += (-7.5 * swing - 0.55 * quick) * dt; swing += quick * dt
	_hum = maxf(_hum - dt * 0.7, 0.0); gong.rotation.x = -swing; gong.rotation.y = sin(Time.get_ticks_msec() * 0.11) * 0.02 * _hum


func _sound(hard: float) -> void:
	_hum = clampf(hard, 0.0, 1.0); var s := get_node_or_null("/root/Sfx"); if s == null or not is_inside_tree(): return
	var at := gong.global_position + Vector3.DOWN; s.play_near("bell", at, 60.0, lerpf(-12.0, 2.0, _hum), 0.40); s.play_near("bell", at, 60.0, lerpf(-18.0, -5.0, _hum), 0.61); if hard > 0.5: s.rumble_at(at, 0.35 * _hum, 9.0)


func _sfx(what: String, db: float, pitch: float) -> void: var s := get_node_or_null("/root/Sfx"); if s and is_inside_tree() and what != "": s.play_near(what if what != "creak_wood" else "thud", global_position + Vector3.UP, 22.0, db - 8.0, pitch)
