extends StaticBody3D
## A knee-high jar with some weather in it. Break it and it's yours: it follows you about for a while (own_weather.gd). There's another one along presently.
##   JAR.new().build("RAIN"|"SNOW"|"SUN"|"STORM"|"WIND")

signal broken(who: Node3D, kind: String)
const BACK := 40.0
const INSIDE := {"RAIN": ["wool", 6], "SNOW": ["wool", 7], "SUN": ["", 0], "STORM": ["dark", 7], "WIND": ["", 0]}
const LABEL := {"WIND": "WIND\n(EMPTY)"}
var kind := "RAIN"
var gone := 0.0
var _jar: Node3D
var _shape: CollisionShape3D
var _wobble := 0.0
var _t := 0.0


func build(which: String, order := {}) -> Node3D:
	kind = which; name = "Jar_" + which; _jar = load("res://scripts/buildings/building_maker.gd").own("weather jar " + which, order, _draw.bind(which), 26.0); add_child(_jar)
	load("res://scripts/world/canyon_needle.gd")._says(_jar, LABEL.get(which, which), Vector3(0, 0.235, 0.232), 0.0011 if which != "WIND" else 0.0008)
	_shape = CollisionShape3D.new(); var c := CylinderShape3D.new(); c.radius = 0.24; c.height = 0.86; _shape.shape = c; _shape.position.y = 0.43; add_child(_shape); set_physics_process(false); return self


static func _draw(s, r: RandomNumberGenerator, _look, _p, which: String) -> void:
	var line := [[0.0, 0.004], [0.17, 0.0], [0.205, 0.02], [0.222, 0.07], [0.224, 0.34], [0.205, 0.42], [0.150, 0.47], [0.142, 0.53], [0.155, 0.545]]
	if s.low: s.egg(Vector3(0, 0.26, 0), Vector3(0.21, 0.26, 0.21), "glassware")
	else: load("res://scripts/buildings/goods.gd")._lathe(s, Vector3.ZERO, 1.0, line, "glassware", 22)
	s.turned(PackedVector2Array([Vector2(0.0, 0.50), Vector2(0.135, 0.50), Vector2(0.140, 0.59), Vector2(0.12, 0.61), Vector2(0.0, 0.612)]), Vector3.ZERO, "cork", 16)
	s.tube(PackedVector3Array(range(19).map(func(i): return Vector3(cos(TAU * i / 18.0) * 0.152, 0.492 + 0.004 * sin(i * 2.0), sin(TAU * i / 18.0) * 0.152))), 0.013, "rope", 5); s.box(Vector3(0.24, 0.15, 0.012), Vector3(0, 0.235, 0.222), "paper"); s.shade(Vector2(0.62, 0.62), Vector3(0, 0.012, 0))
	var q: Array = INSIDE[which]
	if which == "SUN":
		s.egg(Vector3(0, 0.29, 0), Vector3.ONE * 0.085, "lantern", Basis.IDENTITY, 14, 10); for i in 10: var way := Vector3(cos(i * TAU / 10.0), 0.35 * sin(i * 2.4), sin(i * TAU / 10.0)).normalized(); s.tube(PackedVector3Array([Vector3(0, 0.29, 0) + way * 0.10, Vector3(0, 0.29, 0) + way * 0.155]), PackedFloat32Array([0.018, 0.004]), "gold", 6)
		return
	for i: int in q[1]: var a := i * 2.4 + r.randf(); s.egg(Vector3(cos(a) * 0.09, 0.33 + r.randf_range(-0.045, 0.05), sin(a) * 0.09), Vector3(0.080, 0.056, 0.080) * r.randf_range(0.8, 1.2), q[0], Basis.IDENTITY, 11, 8)
	if which == "SNOW": s.egg(Vector3(0, 0.035, 0), Vector3(0.195, 0.045, 0.195), "snow", Basis.IDENTITY, 14, 8)
	if which == "RAIN": for i in 9: var a := i * 2.4; s.egg(Vector3(cos(a) * 0.10, 0.10 + 0.019 * i, sin(a) * 0.10), Vector3(0.006, 0.020, 0.006), "water", Basis.IDENTITY, 6, 5)
	if which == "STORM": s.tube(PackedVector3Array([Vector3(0.02, 0.29, 0.08), Vector3(-0.03, 0.21, 0.09), Vector3(0.03, 0.18, 0.08), Vector3(-0.01, 0.08, 0.10)]), PackedFloat32Array([0.012, 0.010, 0.009, 0.002]), "lantern", 5)


func smash(charged := false) -> bool: return _break(_nearest(), charged)
func smash_at(charged: bool, _at: Vector3, _normal: Vector3) -> bool: return _break(_nearest(), charged)
func get_hit(_dir: Vector3, _hard := 1.0, who: Node = null) -> void: _break(who as Node3D if who is Node3D else _nearest(), true)
func shake() -> void:
	if gone <= 0.0: _wobble = 1.0; set_physics_process(true)


func _nearest() -> Node3D:
	var best: Node3D = null; var far := 2.6
	for p in get_tree().get_nodes_in_group("pet"): var d: float = p.global_position.distance_to(global_position); if d < far and not p.get("roster_dormant"): far = d; best = p
	return best


func _break(who: Node3D, _hard: bool) -> bool:
	if gone > 0.0: return false
	gone = BACK; _jar.visible = false; _shape.set_deferred("disabled", true); set_physics_process(true); var at := global_position + Vector3.UP * 0.3
	load("res://scripts/effects/bits.gd").of(self).burst(at, "glass", Color(0.75, 0.9, 0.92), 16, Vector3.UP, Vector3(0.18, 0.22, 0.18), 3.0); var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("ice_shatter", at, -5.0, 1.35)
	if who: load("res://scripts/props/own_weather.gd").give(who, kind, at)
	broken.emit(who, kind); return true


func _physics_process(dt: float) -> void:
	_t += dt
	if gone > 0.0:
		gone -= dt; if gone > 0.0: return
		if get_tree().get_nodes_in_group("pet").any(func(p): return p.global_position.distance_to(global_position) < 1.1): gone = 1.5; return      # (not under somebody's feet)
		gone = 0.0; _jar.visible = true; _shape.disabled = false; _jar.scale = Vector3.ONE * 0.01; create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_jar, "scale", Vector3.ONE, 0.45); var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("pop", global_position, -12.0, 0.8)
	_wobble = maxf(_wobble - dt * 1.4, 0.0); _jar.rotation = Vector3(sin(_t * 17.0), 0, cos(_t * 14.0)) * 0.10 * _wobble * _wobble
	if _wobble <= 0.0: set_physics_process(false)
