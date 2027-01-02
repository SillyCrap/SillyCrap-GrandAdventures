extends Node3D
## What a hidden gate does to the place it's in: it drags in smoke and loose snow from all round, lightning jumps out of its sides at whatever's nearest, and the stones that lie about
## begin to tremble, slide, take off and go in after it. Only to be looked at: nothing here moves anybody, opens anything or is saved.
##   var p = load("res://scripts/dungeons/portal_pull.gd").new(); gate.add_child(p); p.build(the middle of the hole, how wide and high, a number, the hole's material, the hole)
## It looks round by itself (rays, once) the first time somebody comes near: smoke comes off the rock and the ground that's really there, and that's where the lightning hits.
## surge(): somebody went through. The way things go in: shaders/dungeons/portal_pull.gdshaderinc, and _pulled() here for the stones.
const FINE := preload("res://scripts/visual/how_fine.gd")
const BILLOW := preload("res://assets/textures/weather/smoke_billow.png")
const NEAR := 32.0
const SEEN := 40.0
const SPARKS := 44
const SPARKS_LITE := 16
const GRIT := 170
const GRIT_LITE := 60
var strikes := 0; var stones := []; var held := []; var hits := []; var cold := false; var looked := false
var _mouth := Vector3.ZERO; var _half := Vector2.ONE; var _hole: ShaderMaterial; var _surface: MeshInstance3D; var _stone: Array[ShaderMaterial] = []; var _smoke: MultiMeshInstance3D; var _grit: MultiMeshInstance3D; var _arcs: MultiMeshInstance3D; var _hit: MultiMeshInstance3D; var _rocks: MultiMeshInstance3D; var _light: OmniLight3D
var _dice := RandomNumberGenerator.new(); var _clock := 0.0; var _watch := 0.0; var _next := 1.6; var _flash := 0.0; var _bolt := 0.0; var _jolt := 0.0; var _surge := 0.0; var _more := 0; var _close := INF


func build(mouth: Vector3, opening: Vector2, seed_: int, hole: ShaderMaterial = null, surface: MeshInstance3D = null) -> Node3D:
	name = "Pull"; _mouth = mouth; _surface = surface; _half = opening * 0.5; _hole = hole; _dice.seed = seed_ * 104729 + 7; add_to_group("portal_pull"); _clock = _dice.randf() * 40.0
	_smoke = _many("Smoke", _strip(8 if FINE.lite else 13), (26 + SPARKS_LITE) if FINE.lite else (56 + SPARKS), _stuff("portal_smoke")); _smoke.material_override.set_shader_parameter("billow", BILLOW)
	_arcs = _many("Arcs", _strip(16 if FINE.lite else 24), 6 if FINE.lite else 11, _stuff("portal_bolt")); _hit = _many("Strike", _arcs.multimesh.mesh, 7, _stuff("portal_bolt"))
	_grit = _many("Grit", _chip(), GRIT_LITE if FINE.lite else GRIT, _stuff("portal_grit"))
	var ROCKS = load("res://scripts/land/rocks.gd"); var r := RandomNumberGenerator.new(); r.seed = seed_
	var one: Mesh = ROCKS.mesh([[ROCKS.lump(r, Vector3(1.0, 0.78, 0.86), 11, 3 if FINE.lite else 5, 0.45, 0.06), Transform3D.IDENTITY, 0.4]], 0.12); _rocks = _many("Stones", one, 11 if FINE.lite else 19, ROCKS.paint({"rock": 1.0}, Color(0.74, 0.76, 0.80),false,2))
	_rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_light = OmniLight3D.new(); _light.name = "Glow"; _light.light_color = Color(0.62, 0.42, 1.0); _light.omni_range = 7.5; _light.light_energy = 0.0; _light.shadow_enabled = false; _light.position = _mouth + Vector3(0, 0, 0.9); _light.distance_fade_enabled = true; _light.distance_fade_begin = 26.0; _light.distance_fade_length = 10.0; add_child(_light)
	return self


func _stuff(what: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/dungeons/%s.gdshader" % what); return m


# a strip to bend: x 0..1, y -1..1
static func _strip(many: int) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many + 1: for e in 2: s.set_uv(Vector2(float(i) / many, e)); s.set_normal(Vector3.BACK); s.add_vertex(Vector3(float(i) / many, e * 2.0 - 1.0, 0))
	for i in many: for k in [0, 1, 2, 1, 3, 2]: s.add_index(i * 2 + k)
	return s.commit()


# a crumb with eight corners, none of them where it should be; the shader makes grit, splinters and leaves of it
static func _chip() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [Vector3(0.52, 0.08, 0.1), Vector3(-0.46, -0.06, 0.16), Vector3(0.06, 0.5, -0.08), Vector3(-0.1, -0.44, 0.06), Vector3(0.12, 0.1, 0.5), Vector3(0.05, -0.1, -0.54)]
	for f in [[0, 2, 4], [2, 1, 4], [1, 3, 4], [3, 0, 4], [2, 0, 5], [1, 2, 5], [3, 1, 5], [0, 3, 5]]:
		var n: Vector3 = (c[f[2]] - c[f[0]]).cross(c[f[1]] - c[f[0]]).normalized()
		for k in f: s.set_normal(n); s.add_vertex(c[k])
	return s.commit()


func _many(what: String, mesh: Mesh, many: int, stuff: Material) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = mesh; m.instance_count = many; m.visible_instance_count = 0
	var it := MultiMeshInstance3D.new(); it.name = what; it.multimesh = m; it.material_override = stuff; it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; it.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	it.custom_aabb = AABB(Vector3(-10, -5, -10), Vector3(20, 16, 20)); it.visibility_range_end = SEEN; add_child(it); return it


# ------------------------------------------------------------------ having a look round

func _ray(a: Vector3, b: Vector3) -> Dictionary:      # (in the gate's own metres, there and back)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(a), to_global(b), 1))
	return {} if h.is_empty() else {"at": to_local(h.position), "out": (global_basis.inverse() * h.normal).normalized()}


func _ground(p: Vector3, up := 3.0, down := 6.0) -> Vector3: var h := _ray(p + Vector3.UP * up, p + Vector3.DOWN * down); return h.at if not h.is_empty() and h.out.y > 0.35 else Vector3.INF


# The hole's drawn as big as the doorway it's in (what counts as going through it stays as it was).
func _fit() -> void:
	if not _surface is MeshInstance3D: return
	var wide := _half.x * 1.65; var top := _mouth.y + _half.y * 1.45; var low := maxf(_mouth.y - _half.y * 1.2, 0.02); var c := _mouth + Vector3(0, 0, 0.04)
	var posts := 0
	for y in [-0.6, 0.0, 0.7]: for side in [-1.0, 1.0]: var h := _ray(c + Vector3(0, y, 0), c + Vector3(side * 4.0, y, 0)); if not h.is_empty() and absf(h.at.x) < _half.x * 1.65: wide = minf(wide, absf(h.at.x) - 0.06); posts += 1
	for x in [-0.5, 0.0, 0.5]:
		var h := _ray(c + Vector3(x, 0, 0), c + Vector3(x, 4.0, 0)); if not h.is_empty(): top = minf(top, h.at.y - 0.04)
		h = _ray(c + Vector3(x, 0, 0), c + Vector3(x, -4.0, 0)); if not h.is_empty(): low = maxf(low, h.at.y + 0.02)
	var half := Vector2(clampf(wide, _half.x, _half.x * 1.65), maxf((top - low) * 0.5, _half.y)); _mouth.y = (top + low) * 0.5 if top - low > _half.y * 2.0 else _mouth.y; _half = half * 0.94
	_surface.position = _mouth; _surface.mesh.size = half * 2.0 / Vector2(0.80, 0.84); _hole.set_shader_parameter("opening", _half); _hole.set_shader_parameter("framed", 1.0 if posts == 6 and top < _mouth.y + _half.y * 1.5 else 0.0); _light.position.y = _mouth.y


func _look_round() -> void:
	looked = true; _fit(); var at := global_position; var front := _mouth + Vector3(0, 0, 1.3); var through := _ray(_mouth + Vector3(0, 0, 0.1), _mouth - Vector3(0, 0, 3.4)).is_empty()
	cold = load("res://scripts/land/climate.gd").cold(at.x, at.z, at.y) > 0.5 and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(front + Vector3(0, 0, 3.0)), to_global(front + Vector3(0, 0, 3.0)) + Vector3.UP * 60.0, 1)).is_empty()
	# the gate it's in shines from it
	for m in get_tree().get_nodes_in_group("hidden_gate_stone"):
		if m is GeometryInstance3D and m.material_override is ShaderMaterial and m.global_position.distance_to(global_position) < 5.0: _stone.append(m.material_override); m.material_override.set_shader_parameter("mouth", to_global(_mouth)); m.material_override.set_shader_parameter("reach", maxf(_half.x, _half.y)); m.material_override.set_shader_parameter("cold", 1.0 if cold else 0.0)
	# what's dragged in: smoke off the rocks, snow (or dust) off the ground
	var s := _smoke.multimesh; var k := 0; var mat := _smoke.material_override as ShaderMaterial; mat.set_shader_parameter("mouth", to_global(_mouth)); mat.set_shader_parameter("dust", Color(0.86, 0.90, 0.98) if cold else Color(0.40, 0.36, 0.35))
	var many := s.instance_count - (SPARKS_LITE if FINE.lite else SPARKS)
	for i in many * 3:
		if k >= many: break
		var low := i % 3 == 2; var back := through and i % 5 == 4; var turn := lerpf(-1.4, 1.4, fposmod(i * 0.618034, 1.0)) + _dice.randf_range(-0.1, 0.1); var lift := 0.0 if low else _dice.randf_range(-0.10, 0.85); var far := _dice.randf_range(4.2, 7.8)
		var way := Vector3(sin(turn) * cos(lift), sin(lift), cos(turn) * cos(lift) * (-1.0 if back else 1.0)); var from := _mouth + way * far; var start := _mouth + Vector3(0, 0, -1.3 if back else 1.3)
		if low:
			from = _ground(Vector3(from.x, _mouth.y, from.z)); if from == Vector3.INF or absf(from.y - _mouth.y) > 4.5: continue
			from.y += 0.12
		else:
			var h := _ray(start, from); if not h.is_empty(): from = h.at + h.out * 0.10
		if from.distance_to(start) < 1.6 or absf(from.z) < 1.0: continue
		s.set_instance_transform(k, Transform3D(Basis.IDENTITY, from)); s.set_instance_color(k, Color(1.0 if low else 0.0, _dice.randf_range(0.16, 0.34) if low else _dice.randf_range(0.36, 0.80), _dice.randf_range(0.30, 0.62), 0.50 if low else 0.90))
		s.set_instance_custom_data(k, Color(_dice.randf(), 1.0 / _dice.randf_range(3.4, 6.4), _dice.randf_range(1.6, 3.4), _dice.randf())); k += 1
	# sparks: off the ground and the rock as well, quicker, on nearly the same ways
	var start := k; var bases := maxi(k, 1)
	for i in SPARKS_LITE if FINE.lite else SPARKS:
		if start == 0: break
		var from := s.get_instance_transform(_dice.randi() % bases).origin if DisplayServer.get_name() != "headless" else _mouth + Vector3(0, 0, 5); from += Vector3(_dice.randf_range(-0.9, 0.9), _dice.randf_range(0.0, 0.9), _dice.randf_range(-0.5, 0.9))
		s.set_instance_transform(k, Transform3D(Basis.IDENTITY, from)); s.set_instance_color(k, Color(0.0, _dice.randf_range(0.014, 0.030), _dice.randf_range(0.05, 0.12), 1.0)); s.set_instance_custom_data(k, Color(_dice.randf(), 1.0 / _dice.randf_range(1.8, 3.6), _dice.randf_range(2.0, 4.5), 1.0 + _dice.randf())); k += 1
	s.visible_instance_count = k
	# grit, splinters, crumbs of ice, dead leaves: off the ground and the steps
	var g_ := _grit.multimesh; k = 0; (_grit.material_override as ShaderMaterial).set_shader_parameter("mouth", to_global(_mouth))
	for i in g_.instance_count * 2:
		if k >= g_.instance_count: break
		var turn := _dice.randf_range(-1.4, 1.4); var far := lerpf(1.5, 7.6, sqrt(_dice.randf())); var from := _ground(_mouth + Vector3(sin(turn) * far, 0, cos(turn) * far)); if from == Vector3.INF or from.z < 0.9 or absf(from.y - _mouth.y) > 4.5: continue
		var kind := _dice.randf(); var tint := Color(0.30, 0.32, 0.35).lerp(Color(0.52, 0.52, 0.52), _dice.randf())
		if kind > 0.86: tint = Color(0.58, 0.30, 0.10).lerp(Color(0.42, 0.20, 0.10), _dice.randf())
		elif kind > 0.70: tint = Color(0.24, 0.17, 0.12)
		elif kind > 0.36 and cold: tint = Color(0.80, 0.87, 0.95)
		tint.a = lerpf(0.020, 0.074, pow(_dice.randf(), 2.2)) * (1.25 if FINE.lite else 1.0)
		g_.set_instance_transform(k, Transform3D(Basis.IDENTITY, from + Vector3.UP * 0.02)); g_.set_instance_color(k, tint); g_.set_instance_custom_data(k, Color(_dice.randf(), 1.0 / _dice.randf_range(4.2, 8.5), _dice.randf_range(2.4, 6.5), _dice.randf())); k += 1
	g_.visible_instance_count = k
	# what the lightning can reach: out of the sides at the posts, the beam and the step, all the time
	var a := _arcs.multimesh; k = 0
	for i in a.instance_count * 2:
		if k >= a.instance_count: break
		var turn := TAU * (i + _dice.randf_range(-0.3, 0.3)) * 0.381966; var out := Vector3(cos(turn), sin(turn), 0); var from := _mouth + Vector3(out.x * _half.x, out.y * _half.y, _dice.randf_range(-0.05, 0.12)) * 0.97; var on := Vector3(out.x * _half.x, out.y * _half.y, 0) * _dice.randf_range(1.35, 2.1); var h := _ray(_mouth + on + Vector3(0, 0, 2.2), _mouth + on - Vector3(0, 0, 0.8))
		var to: Vector3 = h.at if not h.is_empty() else from + (out + Vector3(0, 0, 0.7)).normalized() * _dice.randf_range(0.6, 1.1)
		if to.distance_to(from) < 0.18: continue
		_lay(a, k, from, to, Color(_dice.randf(), 0.40, _dice.randf_range(0.075, 0.13), 0.40)); k += 1
	a.visible_instance_count = k
	# and now and then further, at a stone or the ground
	for i in 26:
		var turn := _dice.randf_range(-1.25, 1.25); var far := _dice.randf_range(2.6, 6.5); var g := _ground(_mouth + Vector3(sin(turn) * far, 0, cos(turn) * far)); if g == Vector3.INF or g.z < 1.9: continue
		var from := _rim(g); var h := _ray(from + Vector3(0, 0, 0.3), g + Vector3.UP * 0.03); hits.append(h.at if not h.is_empty() else g)
	# stones
	var n := _rocks.multimesh; var floaters := 3 if FINE.lite else 5; k = 0
	for i in 60:
		if k >= n.instance_count - floaters: break
		var turn := _dice.randf_range(-1.35, 1.35); var far := _dice.randf_range(4.3, 7.8); var from := _ground(_mouth + Vector3(sin(turn) * far, 0, cos(turn) * far)); if from == Vector3.INF or from.z < 1.7: continue
		var to := Vector3(clampf(from.x * 0.22, -0.8, 0.8), 0, 1.75); var way := PackedVector3Array(); var good := true
		for u in 10:
			var g := _ground(from.lerp(to, u / 9.0) * Vector3(1, 0, 1) + Vector3(0, _mouth.y, 0)); if g == Vector3.INF or (not way.is_empty() and absf(g.y - way[-1].y) > 1.0): good = false; break
			way.append(g)
		if not good: continue
		var size := lerpf(0.13, 0.40, pow(_dice.randf(), 1.8)); stones.append({"way": way, "size": Vector3(_dice.randf_range(0.8, 1.25), _dice.randf_range(0.8, 1.1), _dice.randf_range(0.8, 1.2)) * size, "secs": _dice.randf_range(8.0, 15.0) * (0.75 + size), "phase": _dice.randf(), "turn": Basis.from_euler(Vector3(_dice.randf(), _dice.randf(), _dice.randf()) * TAU), "goes": _dice.randf_range(1.4, 2.8), "last": Vector3.INF}); _look(n, k); k += 1
	for i in floaters: held.append({"turn": TAU * (i + 0.3) / floaters, "far": _dice.randf_range(1.75, 2.45), "out": _dice.randf_range(1.9, 2.7), "size": _dice.randf_range(0.20, 0.42), "fast": _dice.randf_range(0.10, 0.17), "spin": Vector3(_dice.randf_range(-1, 1), _dice.randf_range(-1, 1), _dice.randf_range(-1, 1)).normalized(), "phase": _dice.randf() * TAU}); _look(n, k + i)
	n.visible_instance_count = k + floaters


func _look(n: MultiMesh, k: int) -> void: n.set_instance_color(k, Color.WHITE); n.set_instance_custom_data(k, Color(_dice.randf(), 0.55 if cold else 0.0, 0.1, 0.05)); n.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), _mouth))


func _rim(to: Vector3) -> Vector3: var d := Vector2(to.x - _mouth.x, to.y - _mouth.y); d = Vector2.RIGHT if d.length() < 0.01 else d.normalized(); return _mouth + Vector3(d.x * _half.x, d.y * _half.y, 0.06) * 0.96


func _lay(m: MultiMesh, k: int, from: Vector3, to: Vector3, how: Color) -> void:
	var x := to - from; var y := x.cross(Vector3.UP if absf(x.normalized().y) < 0.9 else Vector3.RIGHT).normalized(); m.set_instance_transform(k, Transform3D(x, y, x.normalized().cross(y), from)); m.set_instance_color(k, Color.WHITE); m.set_instance_custom_data(k, how)


# ------------------------------------------------------------------ all the time

func _physics_process(dt: float) -> void:
	_watch -= dt
	if _watch <= 0.0:
		_watch = 0.25; _close = INF
		for p in get_tree().get_nodes_in_group("pet"): if p is Node3D and p.is_inside_tree(): _close = minf(_close, p.global_position.distance_to(global_position))
		if _close < NEAR and not looked: _look_round()
	if not looked or _close > NEAR: return
	_clock += dt; _flash = maxf(_flash - dt * 3.4, 0.0); _bolt = maxf(_bolt - dt * 3.0, 0.0); _jolt = maxf(_jolt - dt * 2.2, 0.0); _surge = maxf(_surge - dt * 0.75, 0.0); _next -= dt
	if _next <= 0.0: strike()
	var flick := _flash * (0.65 + 0.35 * sin(_clock * 71.0)); var back := smoothstep(0.0, 0.7, _surge)
	for m: ShaderMaterial in [_hole, _smoke.material_override, _grit.material_override] + _stone: if m != null: m.set_shader_parameter("flash", flick); m.set_shader_parameter("surge", back)
	(_hit.material_override as ShaderMaterial).set_shader_parameter("hit", clampf(_bolt * 1.6, 0.0, 1.0)); _hit.visible = _bolt > 0.0
	_light.light_energy = 0.95 + 0.25 * sin(_clock * 3.1) + 0.12 * sin(_clock * 17.0) + 4.2 * flick + 1.5 * back
	_move_stones()


## It strikes something: a stone or the ground, and everything jumps.
func strike() -> void:
	_next = _dice.randf_range(0.12, 0.3) if _more > 0 else _dice.randf_range(2.4, 5.0) if _close < 9.0 else _dice.randf_range(4.0, 8.5); _more = maxi(_more - 1, 0)
	if hits.is_empty(): return
	var at: Vector3 = hits[_dice.randi() % hits.size()]; var from := _rim(at); var m := _hit.multimesh; strikes += 1
	_lay(m, 0, from, at, Color(_dice.randf(), 2.0, 0.27, 0.24)); _lay(m, 1, from.lerp(_mouth, 0.1), at + Vector3(0, 0.02, 0), Color(_dice.randf(), 2.0, 0.09, 0.42))
	for i in 3: var turn := _dice.randf() * TAU; var g := _ground(at + Vector3(cos(turn), 0, sin(turn)) * _dice.randf_range(0.5, 1.3), 0.8, 1.2); _lay(m, 2 + i, at, g if g != Vector3.INF else at + Vector3(cos(turn) * 0.6, 0.35, sin(turn) * 0.6), Color(_dice.randf(), 2.0, 0.07, 0.40))
	for i in 2: var other: Vector3 = hits[_dice.randi() % hits.size()]; _lay(m, 5 + i, _rim(other), _rim(other).lerp(other, _dice.randf_range(0.35, 0.6)) + Vector3(0, _dice.randf_range(0.0, 0.5), 0), Color(_dice.randf(), 2.0, 0.08, 0.36))
	m.visible_instance_count = 7; _light.light_color = Color(0.62, 0.42, 1.0) if _dice.randf() < 0.6 else Color(0.40, 0.95, 0.72); _flash = 1.0; _bolt = 1.0; _jolt = 1.0
	if _close > 24.0: return
	var bits = load("res://scripts/effects/bits.gd").of(self); if bits != null: bits.burst(to_global(at), "snow" if cold else "clay", Color.WHITE if cold else Color(0.35, 0.34, 0.36), 9, global_basis.y, Vector3(0.12, 0.05, 0.12), 3.6)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and _surge <= 0.0 and _close < 18.0:
		var path := "res://assets/sfx/ambient/portal_dimensional_crackle_%02d.ogg" % _dice.randi_range(1, 2); if ResourceLoader.exists(path): sfx.play_stream(load(path), to_global(at), -9.0, _dice.randf_range(0.85, 1.2), "Ambience", 22.0, 4.0)


## Somebody went through (either way): for a moment it all comes back out, and it strikes a few times.
func surge() -> void: _surge = 1.0; _flash = 1.0; _more = 3; _next = 0.05


static func surge_at(tree: SceneTree, at: Vector3) -> void:
	for p in tree.get_nodes_in_group("portal_pull"): if p.global_position.distance_to(at) < 6.0: p.surge()


## Which way it pulls somebody's scarf, there (scripts/wind.gd).
func draught(at: Vector3) -> Vector3:
	var d := to_global(_mouth) - at; var far := d.length(); return Vector3.ZERO if far > 9.0 or far < 0.2 else d / far * 7.0 * pow(1.0 - far / 9.0, 1.4)


# ------------------------------------------------------------------ stones

func _pulled(from: Vector3, s: float, turns: float) -> Vector3:
	var rel := from - _mouth; var r := Vector2(rel.x, rel.y).length(); var a := atan2(rel.y, rel.x); var left := 1.0 - s; r *= pow(left, 1.3); a += turns * s * s * s
	return _mouth + Vector3(cos(a) * r, sin(a) * r, rel.z * pow(left, 0.72) - 0.35 * smoothstep(0.9, 1.0, s))


func _along(way: PackedVector3Array, u: float) -> Vector3: var x := clampf(u, 0.0, 1.0) * (way.size() - 1); var i := mini(int(x), way.size() - 2); return way[i].lerp(way[i + 1], x - i)


func _move_stones() -> void:
	var n := _rocks.multimesh; var pets := []
	for p in get_tree().get_nodes_in_group("pet"): if p is Node3D and p.global_position.distance_squared_to(global_position) < 90.0: pets.append(to_local(p.global_position) + Vector3.UP * 0.7)
	for i in stones.size():
		var q: Dictionary = stones[i]; var t := fposmod(_clock / q.secs + q.phase, 1.0); var size: Vector3 = q.size; var big := size.y * 0.42; var turn: Basis = q.turn; var at: Vector3; var grow := 1.0
		if t < 0.36:
			var up := smoothstep(0.0, 0.07, t); at = q.way[0] + Vector3.UP * lerpf(-size.y * 0.7, big * 0.7, up); var much := smoothstep(0.10, 0.36, t) + _jolt * 1.5; at += Vector3(sin(_clock * 47.0 + i), absf(sin(_clock * 39.0 + i * 2.0)), sin(_clock * 53.0 + i * 3.0)) * 0.016 * much; at.y += _jolt * _jolt * 0.10
		elif t < 0.74:
			var u := pow((t - 0.36) / 0.38, 2.0) * 0.66; at = _along(q.way, u) + Vector3.UP * big * 0.8; var gone: float = u * q.way[0].distance_to(q.way[-1]); var ahead: Vector3 = (q.way[-1] - q.way[0]).normalized(); turn = Basis(Vector3.UP.cross(ahead).normalized(), gone / maxf(big, 0.05) * 0.55) * turn
			at.y += absf(sin(gone * 9.0 + i)) * 0.05 + _jolt * 0.06; _track(q, at, ahead, big)
		else:
			var u := (t - 0.74) / 0.26; var from := _along(q.way, 0.66) + Vector3.UP * big * 0.8; at = _pulled(from, pow(u, 1.55), q.goes); var ahead: Vector3 = (q.way[-1] - q.way[0]).normalized(); turn = Basis(Vector3.UP.cross(ahead).normalized(), 0.66 * q.way[0].distance_to(q.way[-1]) / maxf(big, 0.05) * 0.55 + u * u * 16.0) * turn; grow = 1.0 - smoothstep(0.90, 1.0, u); q.last = Vector3.INF
		q.here = _clear(at, pets); n.set_instance_transform(i, Transform3D(turn.scaled(size * maxf(grow, 0.001)), q.here))
	for i in held.size():
		var q: Dictionary = held[i]; var a: float = q.turn + _clock * q.fast; var far: float = q.far * (1.0 + 0.06 * sin(_clock * 0.9 + q.phase) + 0.10 * _jolt); var at := _mouth + Vector3(cos(a) * far, sin(a) * far * 0.85 + 0.12 * sin(_clock * 1.3 + q.phase) + 0.25, q.out + 0.2 * sin(_clock * 0.7 + q.phase))
		if at.y < 0.25: at.y = lerpf(at.y, 0.25, 0.8)
		n.set_instance_transform(stones.size() + i, Transform3D(Basis(q.spin, _clock * (0.5 + q.fast * 3.0) + q.phase).scaled(Vector3(1.0, 0.86, 1.1) * q.size), _clear(at, pets)))


# (they go round people, not through them)
func _clear(at: Vector3, pets: Array) -> Vector3:
	for p: Vector3 in pets: var d := at - p; var far := d.length(); if far < 1.05: at = p + (d / far if far > 0.05 else Vector3.UP) * 1.05
	return at


func _track(q: Dictionary, at: Vector3, ahead: Vector3, big: float) -> void:
	if not cold or big < 0.07: return
	if q.last != Vector3.INF and q.last.distance_to(at) < 0.14: return
	q.last = at; var w := global_basis * ahead; load("res://scripts/land/tread.gd").one().press(to_global(at - Vector3.UP * big), big * 0.9, 0.55, Vector2(w.x, w.z), 1.4)


func _enter_tree() -> void: _tell_wind.call_deferred(true)


func _exit_tree() -> void: _tell_wind(false)


func _tell_wind(here: bool) -> void:
	var w: Node = get_tree().root.get_node_or_null("Wind") if is_inside_tree() else null
	if w != null and "draughts" in w: w.draughts.erase(self); if here: w.draughts.append(self)
