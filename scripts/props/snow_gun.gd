extends StaticBody3D
## A bronze gun that fires snow. Butt the back of it, and there goes a snowball as big as your head, over the wall and down into whoever's town that is.
##   add_child(load("res://scripts/props/snow_gun.gd").new().build(at, turn, place))        (it points along +Z)
## They load it themselves: it takes a few seconds, and the barrel comes back up when it's ready. (wind_bell.gd)
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const WAIT := 5.0
const LIP := Vector3(0, 0.12, 1.42)        # the mouth, from where the barrel turns
var barrel: Node3D; var fired := 0; var _t := 99.0; var _shaken := -9.0
signal shot(ball: Node3D)


func build(at: Vector3, turn: float, place := {}) -> Node3D:
	name = "SnowGun"; position = at; rotation.y = turn; var o := {"style": "workshop", "seed": 3, "place": place, "age": 0.4}; add_child(MAKER.own("snow gun's carriage", o, _carriage, 60.0)); barrel = MAKER.own("snow gun's barrel", o, _barrel, 60.0); barrel.position = Vector3(0, 0.86, 0.05); barrel.rotation.x = -0.30; add_child(barrel)
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.05, 1.15, 1.9); c.shape = b; c.position = Vector3(0, 0.58, 0.1); add_child(c); set_physics_process(false); return self


static func _barrel(s, _r, _look, _p) -> void:
	s.floor_y = -60.0; s.storey = 100.0; var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO); var n := 10 if s.low else 26
	s.turned(PackedVector2Array([Vector2(0.0, -0.86), Vector2(0.06, -0.85), Vector2(0.09, -0.79), Vector2(0.05, -0.72), Vector2(0.20, -0.66), Vector2(0.31, -0.58), Vector2(0.33, -0.46), Vector2(0.36, -0.44), Vector2(0.36, -0.36), Vector2(0.325, -0.34), Vector2(0.295, 0.1), Vector2(0.32, 0.12), Vector2(0.32, 0.18), Vector2(0.285, 0.20), Vector2(0.265, 0.95), Vector2(0.30, 1.02), Vector2(0.36, 1.18), Vector2(0.39, 1.34), Vector2(0.37, 1.42), Vector2(0.31, 1.42), Vector2(0.25, 1.30), Vector2(0.21, 1.0), Vector2(0.0, 0.96)]), Vector3.ZERO, "bronze", n)
	for y in [-0.40, 0.15, 1.20]: var w: float = {-0.40: 0.372, 0.15: 0.332, 1.20: 0.376}[y]; s.turned(PackedVector2Array([Vector2(w - 0.02, -0.03), Vector2(w + 0.008, -0.022), Vector2(w + 0.008, 0.022), Vector2(w - 0.02, 0.03)]), Vector3(0, y, 0), "gold", n)
	s.at = was; s.tube(PackedVector3Array([Vector3(-0.46, 0, 0), Vector3(0.46, 0, 0)]), 0.07, "bronze", 8); s.egg(Vector3(0, 0, 1.22), Vector3(0.235, 0.235, 0.16), "snow", Basis.IDENTITY, 10, 7)

static func _carriage(s, _r, _look, _p) -> void:
	for x: float in [-1.0, 1.0]:
		s.beam(Vector3(x * 0.40, 0.20, -0.95), Vector3(x * 0.40, 0.62, 0.35), 0.13, 0.30, "bark"); s.beam(Vector3(x * 0.40, 0.28, 0.10), Vector3(x * 0.40, 0.90, 0.05), 0.13, 0.26, "bark")
		var was: Transform3D = s.at; s.at = was * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x * 0.56, 0.36, 0.28)); s.turned(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.36, -0.05), Vector2(0.37, 0.0), Vector2(0.36, 0.05), Vector2(0.0, 0.05)]), Vector3.ZERO, "wood", 9 if s.low else 18); s.turned(PackedVector2Array([Vector2(0.35, -0.06), Vector2(0.385, -0.05), Vector2(0.385, 0.05), Vector2(0.35, 0.06)]), Vector3.ZERO, "dark", 9 if s.low else 18); s.turned(PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.08, -0.07), Vector2(0.08, 0.07), Vector2(0.0, 0.08)]), Vector3.ZERO, "bronze", 8); s.at = was
	s.beam(Vector3(-0.5, 0.36, 0.28), Vector3(0.5, 0.36, 0.28), 0.10, 0.10, "dark"); s.box(Vector3(0.75, 0.10, 0.5), Vector3(0, 0.22, -0.78), "bark")
	for k in (0 if s.low else 6): s.egg(Vector3(0.95 + 0.27 * (k % 3) - (0.12 if k > 2 else 0.0), 0.12 + (0.22 if k > 2 else 0.0), -0.4 + 0.05 * k), Vector3(0.15, 0.15, 0.15), "snow", Basis.IDENTITY, 9, 7)


func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, _where: Vector3, _normal: Vector3) -> bool: fire(1.35 if charged else 1.0); return not charged
func get_hit(_dir: Vector3, hard := 1.0, _who: Node = null) -> void: fire(clampf(hard, 0.8, 1.35))
func shake() -> void: if Time.get_ticks_msec() / 1000.0 - _shaken > 0.5: _shaken = Time.get_ticks_msec() / 1000.0; fire(0.8)


func fire(hard := 1.0) -> bool:
	if _t < WAIT: return false
	_t = 0.0; fired += 1; set_physics_process(true); var mouth := barrel.to_global(LIP); var way := (barrel.global_basis * Vector3(0, 0.10, 1.0)).normalized(); var ball: Node3D = load("res://scripts/snow/snow.gd").ball(Vector3.ZERO, 0.30, way * 17.0 * hard); get_parent().add_child(ball); ball.global_position = mouth
	if ball is CollisionObject3D: ball.add_collision_exception_with(self)
	var bits = load("res://scripts/effects/bits.gd").of(self); bits.burst(mouth, "snow", Color.WHITE, 22, way, Vector3(0.4, 0.4, 0.4), 5.0); var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("boom", mouth, -5.0, 1.25); if sfx.has_method("rumble_at"): sfx.rumble_at(mouth, 0.5, 8.0)
	for p in get_tree().get_nodes_in_group("snowfx"): if p.has_method("puff"): p.puff(mouth, 0.8)
	shot.emit(ball); return true


func _physics_process(dt: float) -> void:
	_t += dt; var back := exp(-_t * 2.2) * minf(_t * 30.0, 1.0); barrel.position.z = 0.05 - 0.32 * back; barrel.rotation.x = -0.30 + 0.34 * smoothstep(0.3, 1.0, _t) * (1.0 - smoothstep(WAIT - 0.9, WAIT, _t))      # (kicks, nods while they load it, looks up again)
	if _t >= WAIT: set_physics_process(false)
