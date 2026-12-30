extends Node3D
## Something hung under a great many sky lanterns, because everybody wished at once. Tied down it bobs about and leans to whoever's standing on it (the floating tea house); with somewhere to go
## it's a ferry: get in, wait a moment, and up it goes; it comes back down for whoever's standing where it isn't.
##   var f = load("res://scripts/props/wish_float.gd").new(); parent.add_child(f)
##   f.build([Vector3, ...], {"lanterns": PackedVector3Array(from the middle of the floor), "big": 1.6, "ties": [Vector3, ...], "draw": [a name, a drawing function], "solids": [[size, middle], ...], "place": {...}})
## One point: it's tied there. More: the way it goes, first to last (bent smooth), [secs] long. "ties": where on it the lanterns' strings come together. "stays": [[from (on it), to (in the parent's metres)], ...]
## A guest's game works out for itself what it does, from where everybody stands. (docs/lantern-pass.md)
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const LANTERNS := preload("res://scripts/props/sky_lanterns.gd")
var deck: AnimatableBody3D; var lit: Node3D; var trips := 0; var at_top := false; var going := false
var _way: Curve3D; var _home := Vector3.ZERO; var _secs := 11.0; var _t := 0.0; var _on := 0.0; var _clock := 0.0; var _lean := Vector2.ZERO; var _tip := Vector2.ZERO; var _heavy := 0.0
var _ties := []; var _stays := []; var _strings: MeshInstance3D; var _mesh := ImmediateMesh.new(); var _rope: StandardMaterial3D; var _gates := []; var _bars := []; var _reach := 1.5; var _half := Vector2(1.2, 1.2); var _turn := 0.0


func build(way: Array, o := {}) -> Node3D:
	name = o.get("name", "WishFloat"); process_physics_priority = -40; _home = way[0]; _secs = o.get("secs", 11.0); _half = o.get("half", _half); _reach = maxf(_half.x, _half.y) + 0.5
	if way.size() > 1:
		_way = Curve3D.new(); _way.bake_interval = 0.2
		for i in way.size(): var k: Vector3 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) / 6.0; _way.add_point(way[i], -k, k)
	deck = AnimatableBody3D.new(); deck.name = "Deck"; deck.sync_to_physics = false; deck.position = _home; _turn = o.get("turn", 0.0); deck.rotation.y = _turn; add_child(deck)
	var it := MAKER.own(o.draw[0], {"style": "workshop", "seed": o.get("seed", 3), "place": o.get("place", {}), "age": 0.4}, o.draw[1], 90.0); it.name = "It"; deck.add_child(it)
	for c in it.find_children("*", "CollisionShape3D", true, false): if c.get_parent() is StaticBody3D: c.get_parent().queue_free()      # (it goes about: what's solid on it is the deck's)
	for q in o.solids: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = q[0]; c.shape = b; c.position = q[1]; deck.add_child(c)
	for q in o.get("gates", []): var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = q[0]; c.shape = b; c.position = q[1]; c.disabled = true; deck.add_child(c); _gates.append(c)
	for i in o.get("ends", []).size():
		var q: Array = o.ends[i]; if q.is_empty(): continue
		var bar := StaticBody3D.new(); bar.name = "Bar%d" % i; bar.transform = q[0]; add_child(bar); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(q[1], 1.3, 0.14); c.shape = b; c.position.y = 0.6; bar.add_child(c)
		var arm := MAKER.own("ferry bar %.1f" % q[1], {"style": "workshop", "seed": 1, "place": o.get("place", {})}, _bar.bind(q[1]), 60.0); arm.position = Vector3(-q[1] * 0.5, 0.92, 0); bar.add_child(arm); _bars.append([i, c, arm, 0.0])
	lit = LANTERNS.new().build_at(Vector3.ZERO, o.lanterns); lit.name = "Lanterns"; deck.add_child(lit); var big: float = o.get("big", 1.5); for i in o.lanterns.size(): lit._sizes[i] *= big
	lit.with_near_spill(1); _ties = o.get("ties", [Vector3(0, 2.4, 0)]); _stays = o.get("stays", []); _strings = MeshInstance3D.new(); _strings.name = "Strings"; _strings.mesh = _mesh; _strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _strings.top_level = true; add_child(_strings)
	_rope = StandardMaterial3D.new(); _rope.albedo_color = Color("5b452c"); _rope.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _rope.cull_mode = BaseMaterial3D.CULL_DISABLED; _put(0.0); _gate(); return self


## Who's on it. (In its own metres.)
func aboard() -> Array:
	var out := []; var back := deck.global_transform.affine_inverse()
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D: var q: Vector3 = back * p.global_position; if absf(q.x) < _half.x and absf(q.z) < _half.y and q.y > -0.4 and q.y < 2.4: out.append(q)
	return out

func _somebody_at(where: Vector3) -> bool:
	for p in get_tree().get_nodes_in_group("pet"): if p is Node3D and Vector2(p.global_position.x - where.x, p.global_position.z - where.z).length() < _reach + 1.6 and absf(p.global_position.y - where.y) < 2.0: return true
	return false


func _physics_process(dt: float) -> void:
	dt = minf(dt, 0.05); _clock += dt; var who := aboard(); var sum := Vector2.ZERO; for q: Vector3 in who: sum += Vector2(q.x, q.z)
	_heavy = lerpf(_heavy, minf(who.size(), 3), 1.0 - exp(-dt * 1.8)); _tip += (-7.0 * (_lean - sum * 0.018) - 1.7 * _tip) * dt; _lean += _tip * dt
	if _way:
		if going:
			_t += dt / _secs * (-1.0 if at_top else 1.0)
			if _t >= 1.0 or _t <= 0.0: _t = clampf(_t, 0.0, 1.0); going = false; at_top = _t > 0.5; trips += 1; _on = -2.5; _gate(); _creak()
		else:
			var here := to_global(_way.sample_baked(_way.get_baked_length() if at_top else 0.0)); var there := to_global(_way.sample_baked(0.0 if at_top else _way.get_baked_length()))
			_on = _on + dt if not who.is_empty() or (_somebody_at(there) and not _somebody_at(here)) else minf(_on, 0.0)
			if _on > 1.4: going = true; _on = 0.0; _gate(); _whoosh()
	for q in _bars: q[3] = move_toward(q[3], 1.0 if _open(q[0]) else 0.0, dt * 1.6); (q[2] as Node3D).rotation.z = 1.45 * smoothstep(0.0, 1.0, q[3])
	_put(dt)


func _put(_dt: float) -> void:
	var bob := 0.07 * sin(_clock * 0.9) + 0.03 * sin(_clock * 2.3 + 1.0); var where := _home
	if _way: var u := smoothstep(0.0, 1.0, _t); where = _way.sample_baked(_way.get_baked_length() * u); bob *= 0.35 + sin(PI * u)
	else: bob -= 0.05 * _heavy
	var b := Basis(Vector3.RIGHT, _lean.y + 0.012 * sin(_clock * 0.7)) * Basis(Vector3.BACK, -_lean.x + 0.012 * sin(_clock * 0.83 + 2.0)); deck.position = where + Vector3.UP * bob; deck.basis = Basis(Vector3.UP, _turn) * b


## The strings, from every lantern to where they're tied; and what it's tied down with.
func _process(_dt: float) -> void:
	_mesh.clear_surfaces(); if not _seen(): return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _rope)
	for i in lit.lanterns.size():
		var n: Node3D = lit.lanterns[i][0]; var a: Vector3 = n.global_position - n.global_basis.y.normalized() * 0.25 * float(lit._sizes[i]); var tie: Vector3 = _ties[i % _ties.size()]; _line(a, deck.global_transform * tie, 0.008)
	for q in _stays: _line(deck.global_transform * q[0], to_global(q[1]), 0.022)
	_mesh.surface_end()


## Is anybody near enough to see a string?
func _seen() -> bool:
	var all := get_tree().get_nodes_in_group("pet"); if all.is_empty(): return true
	for p in all: if p is Node3D and p.global_position.distance_squared_to(deck.global_position) < 2500.0: return true
	return false


## (Two ribbons, one across the other: there may be five people looking, each from somewhere else.)
func _line(a: Vector3, b: Vector3, thick: float) -> void:
	var way := (b - a).normalized(); var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized() * thick; var y := way.cross(x)
	for side in [x, y]: for v in [a - side, a + side, b + side, a - side, b + side, b - side]: _mesh.surface_add_vertex(v)


func _gate() -> void:
	for c in _gates: c.set_deferred("disabled", not going)
	for q in _bars: q[1].set_deferred("disabled", _open(q[0]))

func _open(end: int) -> bool: return not going and at_top == (end == 1)

## A red bar across where you'd get in, when there's nothing to get into. (Hung at one end: up when it's there.)
static func _bar(s, _r, _look, _p, long: float) -> void:
	s.box(Vector3(0.14, 0.30, 0.20), Vector3(-0.02, 0, 0), "bark"); s.beam(Vector3(0, 0, 0), Vector3(long, 0, 0), 0.075, 0.085, "red_paint"); for k in 4: s.box(Vector3(0.18, 0.082, 0.092), Vector3((k + 0.6) * long / 4.4, 0, 0), "cream")
	for k in 5: s.beam(Vector3((k + 0.5) * long / 5.0, 0, 0), Vector3((k + 0.5) * long / 5.0, -0.42, 0), 0.02, 0.02, "rope")
	s.beam(Vector3(0, -0.42, 0), Vector3(long, -0.42, 0), 0.03, 0.03, "rope")
func _whoosh() -> void: var s := get_node_or_null("/root/Sfx"); if s: s.play("whoosh", deck.global_position, -8.0, 0.7)
func _creak() -> void: var s := get_node_or_null("/root/Sfx"); if s: s.play_stream(load("res://scripts/synth.gd").creak(), deck.global_position, -12.0)
