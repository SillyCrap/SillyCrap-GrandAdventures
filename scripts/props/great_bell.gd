extends Node3D
## A great bronze bell in its own little gatehouse, that rings the way one does: the bell swings on its beam, the clapper swings inside the bell, and there's a sound when the one runs into
## the other, as loud as they hit. Nothing plays it: run into it, butt it, charge it (that's a very sore head), jump at it; the wind moves it too, and somebody can give it a push (tug()).
##   add_child(load("res://scripts/props/great_bell.gd").new().build(where, {"note": 1.0, "turn": 0.0, "order": {...}}))
## "frame" and "bronze" ([a name, a drawing function] each) give it another stand or another bell: farm_place.gd hangs a cowbell on a post.
## "big" makes it that much bigger, and slower and lower with it (wind_bell.gd's is 1.8).
## rung(hard) says when it has, and [by] is who set it off (null: the wind, or a bee).
signal rung(hard: float, by: Node)
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const HANGS := 2.86                # how high its beam is
const LONG := 1.72                 # from the beam to the rim
const BALL := 1.42                 # and to the middle of the clapper's ball
const ROOM := 0.255                # how far the clapper goes either way before it meets the bronze (radians)

var tone := 1.0; var big := 1.0; var by: Node
var bell: AnimatableBody3D; var tongue: Node3D
var lean := Vector2.ZERO; var fast := Vector2.ZERO        # the bell: over towards +x and +z, radians
var swing := Vector2.ZERO; var quick := Vector2.ZERO      # the clapper
var last := 0.0; var _wait := 0.0; var _wind := Vector3.ZERO; var _wave: MeshInstance3D; var _wave_t := 9.0


func build(at: Vector3, o := {}) -> Node3D:
	name = o.get("name", "GreatBell"); position = at; rotation.y = o.get("turn", 0.0); tone = o.get("note", 1.0); big = o.get("big", 1.0); var order: Dictionary = o.get("order", {"style": "temple", "seed": 3, "snow": 0.0})
	var frame := MAKER.own(o.get("frame", ["great bell's house"])[0], order, o.get("frame", ["", _house])[1], 90.0); frame.name = "House"; add_child(frame)
	bell = AnimatableBody3D.new(); bell.name = "Bell"; bell.set_script(load("res://scripts/props/great_bell_body.gd")); bell.set("of", self); bell.sync_to_physics = false; bell.position = Vector3(0, HANGS * big, 0); add_child(bell)
	var it := MAKER.own(o.get("bronze", ["great bell"])[0], order, o.get("bronze", ["", _bronze])[1], 90.0); it.name = "Bronze"; it.scale = Vector3.ONE * big; bell.add_child(it)
	var hull := ConvexPolygonShape3D.new(); var pts := PackedVector3Array(); for q in [[0.16, 0.34], [0.40, 0.52], [0.50, 1.10], [0.60, LONG]]: for k in 12: pts.append(Vector3(sin(TAU * k / 12.0) * q[0], -q[1], cos(TAU * k / 12.0) * q[0]) * big)
	hull.points = pts; var shape := CollisionShape3D.new(); shape.shape = hull; bell.add_child(shape)
	tongue = MAKER.own("great bell's clapper", order, _clapper, 60.0); tongue.name = "Clapper"; tongue.scale = Vector3.ONE * big; tongue.position = Vector3(0, (HANGS - 0.36) * big, 0); add_child(tongue)
	_wave = MeshInstance3D.new(); _wave.name = "Ring"; var ring := TorusMesh.new(); ring.inner_radius = 0.93; ring.outer_radius = 1.0; ring.rings = 48; ring.ring_segments = 6; _wave.mesh = ring; var gold := StandardMaterial3D.new(); gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gold.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; gold.albedo_color = Color(1.0, 0.72, 0.28, 0.0); _wave.material_override = gold; _wave.position.y = HANGS - 1.2; _wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _wave.visible = false; add_child(_wave)
	return self


# ------------------------------------------------------------------ how it moves

## [shove]: which way and how hard, in the world. 1 is a good push.
func tug(shove: Vector3, who: Node = null) -> void:
	var v := global_basis.inverse() * shove; fast += Vector2(v.x, v.z) * 1.9; fast = fast.limit_length(6.5); by = who; _wait = 0.0


func _physics_process(dt: float) -> void:
	if not is_visible_in_tree(): return
	dt = minf(dt, 0.05); _wait -= dt
	if _wait > 0.0 and fast.length() < 0.01 and quick.length() < 0.01: return                              # (hanging still, and the wind isn't asked every tick)
	if _wait <= 0.0:
		_wait = 0.2; var wind := get_node_or_null("/root/Wind"); _wind = global_basis.inverse() * (wind.at(global_position) if wind else Vector3.ZERO)
	var blown := Vector2(_wind.x, _wind.z) * 0.010 / big
	for k in 2:                                                                                       # two pendulums, the one hung in the other
		var h := dt * 0.5; fast += (-6.9 / big * Vector2(sin(lean.x), sin(lean.y)) - 0.32 * fast + blown) * h; lean += fast * h
		if lean.length() > 0.85: lean = lean.normalized() * 0.85; fast = fast.bounce(lean.normalized()) * 0.4
		quick += (-9.2 / big * Vector2(sin(swing.x), sin(swing.y)) - 0.16 * quick) * h; swing += quick * h
		var off := swing - lean; var out := off.length()
		if out > ROOM:
			var way := off / out; swing = lean + way * ROOM; var hit := (quick - fast).dot(way)
			if hit > 0.0: quick -= way * hit * 1.42; fast += way * hit * 0.10; if hit > 0.32: _strike(hit)
	bell.rotation = Vector3(lean.y, 0, -lean.x); tongue.position = bell.position + bell.basis * Vector3(0, -0.36 * big, 0); tongue.rotation = Vector3(swing.y, 0, -swing.x); tongue.scale = Vector3.ONE * big


func _strike(hit: float) -> void:
	var hard := clampf(hit / 4.2, 0.0, 1.0); last = hard; var sfx := get_node_or_null("/root/Sfx"); var at := bell.to_global(Vector3(0, -1.3 * big, 0))
	if sfx: sfx.play_stream(load("res://assets/audio/bees/great_bell.ogg"), at, lerpf(-20.0, 0.0, sqrt(hard)), tone * (1.0 + 0.006 * hard), "SFX", 80.0 * big, 9.0 * big)
	if hard > 0.25:
		_wave_t = 0.0; if sfx: sfx.rumble_at(at, 0.25 + 0.35 * hard, 9.0)
		for flock in get_tree().get_nodes_in_group("bee_folk"): flock.startled(at, hard)
	rung.emit(hard, by)


func _process(dt: float) -> void:
	if _wave_t > 1.6:
		if _wave.visible: _wave.visible = false
		return
	_wave_t += dt; var t := _wave_t / 1.6; _wave.visible = true; _wave.scale = Vector3(1, 0.4, 1) * big * lerpf(0.7, 7.5, 1.0 - pow(1.0 - t, 2.0)); (_wave.material_override as StandardMaterial3D).albedo_color.a = 0.5 * last * pow(1.0 - t, 2.0)


# ------------------------------------------------------------------ what it's made of

## Two pillars on stone feet, a beam with a roof over it, and a rail behind.
static func _house(s, _r, _look, _p) -> void:
	for e in [-1.0, 1.0]:
		s.box(Vector3(0.62, 0.34, 1.30), Vector3(e * 1.18, 0.10, 0), "trim_stone"); s.box(Vector3(0.50, 0.14, 1.10), Vector3(e * 1.18, 0.33, 0), "stone"); s.post(Vector3(e * 1.18, 0.38, 0), 2.62, 0.135, "post", 7 if s.low else 16); s.solid(Vector3(0.40, 3.2, 0.60), Vector3(e * 1.18, 1.6, 0))
		for z in [-1.0, 1.0]: s.beam(Vector3(e * 1.18, 0.40, z * 0.48), Vector3(e * 1.18, 1.62, z * 0.05), 0.12, 0.13, "trim")
		for y in [0.44, 2.36]: s.turned(PackedVector2Array([Vector2(0.135, 0.0), Vector2(0.18, 0.02), Vector2(0.18, 0.10), Vector2(0.155, 0.14), Vector2(0.135, 0.16)]), Vector3(e * 1.18, y, 0), "gold", 8 if s.low else 16)
		s.beam(Vector3(e * 1.05, 2.55, 0), Vector3(e * 0.62, 2.94, 0), 0.11, 0.13, "trim")
	s.beam(Vector3(-1.62, 3.02, 0), Vector3(1.62, 3.02, 0), 0.24, 0.28, "trim"); s.beam(Vector3(-1.45, 2.66, 0), Vector3(-1.05, 2.66, 0), 0.14, 0.18, "trim2"); s.beam(Vector3(1.05, 2.66, 0), Vector3(1.45, 2.66, 0), 0.14, 0.18, "trim2")
	for e in [-1.0, 1.0]: s.box(Vector3(0.10, 0.34, 0.34), Vector3(e * 1.66, 3.02, 0), "gold")
	for x in [-0.95, 0.0, 0.95]: s.box(Vector3(0.18, 0.22, 0.62), Vector3(x, 3.24, 0), "post")
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, 3.42, 0)); MAKER._hipped(s, 2.7, 0.9, 0.0, 1.9, 0.05, 0.72, 0.30, 0.42); s.at = Transform3D.IDENTITY; s.beam(Vector3(-1.02, 4.18, 0), Vector3(1.02, 4.18, 0), 0.16, 0.20, "ridge"); load("res://scripts/world/bee_city.gd").dipper(s, Vector3(0, 4.24, 0), 0.62)
	if not s.low: for k in 4: s.tube(PackedVector3Array([Vector3(-0.09 + 0.06 * k, 3.17, -0.16), Vector3(-0.09 + 0.06 * k, 3.19, 0.0), Vector3(-0.09 + 0.06 * k, 3.17, 0.16), Vector3(-0.09 + 0.06 * k, 2.86, 0.15), Vector3(-0.09 + 0.06 * k, 2.82, 0.0), Vector3(-0.09 + 0.06 * k, 2.86, -0.15), Vector3(-0.09 + 0.06 * k, 3.17, -0.16)]), 0.028, "rope", 5)


## The bell, hung from 0: a loop with a pair of bees for ears, a tall Chinese bell with four fields of bosses, comb between them, and a scalloped rim. You can see up into it.
static func _bronze(s, _r, _look, _p) -> void:
	var n := 12 if s.low else 36; const GATE := preload("res://scripts/world/royal_gate.gd")
	s.turned(PackedVector2Array([Vector2(0.0, -0.32), Vector2(0.18, -0.325), Vector2(0.31, -0.36), Vector2(0.39, -0.43), Vector2(0.425, -0.52), Vector2(0.435, -0.58), Vector2(0.455, -0.60), Vector2(0.455, -0.66), Vector2(0.440, -0.68), Vector2(0.455, -0.90), Vector2(0.475, -1.12), Vector2(0.495, -1.14), Vector2(0.495, -1.21), Vector2(0.482, -1.23), Vector2(0.505, -1.42), Vector2(0.530, -1.52), Vector2(0.555, -1.54), Vector2(0.570, -1.60), Vector2(0.605, -1.70), Vector2(0.600, -LONG), Vector2(0.545, -LONG), Vector2(0.500, -1.56), Vector2(0.450, -1.20), Vector2(0.405, -0.70), Vector2(0.330, -0.46), Vector2(0.0, -0.40)]), Vector3.ZERO, "bronze", n)
	for y in [-0.63, -1.175, -1.57]: var w: float = {-0.63: 0.458, -1.175: 0.498, -1.57: 0.566}[y]; s.turned(PackedVector2Array([Vector2(w - 0.01, -0.030), Vector2(w + 0.012, -0.022), Vector2(w + 0.012, 0.022), Vector2(w - 0.01, 0.030)]), Vector3(0, y, 0), "gold", n)
	s.tube(PackedVector3Array([Vector3(-0.15, -0.34, 0), Vector3(-0.17, -0.18, 0), Vector3(-0.10, -0.04, 0), Vector3(0, 0.0, 0), Vector3(0.10, -0.04, 0), Vector3(0.17, -0.18, 0), Vector3(0.15, -0.34, 0)]), 0.050, "gold", 6 if s.low else 12)
	if s.low: return
	for f in 4:
		s.at = Transform3D(Basis(Vector3.UP, TAU * f / 4.0), Vector3.ZERO)
		for i in 3: for j in 3: var y := -0.76 - 0.135 * j; var a := (i - 1) * 0.27; var w := lerpf(0.448, 0.478, (0.76 - 0.76 + 0.135 * j) / 0.3); s.egg(Vector3(sin(a) * w, y, cos(a) * w), Vector3(0.036, 0.036, 0.040), "gold", Basis(Vector3.UP, a), 9, 6)
		for x in [-1.0, 1.0]: var a: float = x * 0.42; s.beam(Vector3(sin(a) * 0.452, -0.70, cos(a) * 0.452), Vector3(sin(a) * 0.484, -1.12, cos(a) * 0.484), 0.018, 0.022, "gold")
		s.at = Transform3D(Basis(Vector3.UP, TAU * (f + 0.5) / 4.0), Vector3.ZERO); GATE._cell(s, Vector3(0, -1.375, 0.520), 0.115, 0.05, "lit", "gold")
		for x in [-1.0, 1.0]: s.at = Transform3D(Basis(Vector3.UP, TAU * (f + 0.5) / 4.0 + x * 0.40), Vector3.ZERO); GATE._cell(s, Vector3(0, -1.375, 0.518), 0.080, 0.04, "wax", "gold")
	for k in 16: var a := TAU * k / 16.0; s.at = Transform3D.IDENTITY; s.egg(Vector3(sin(a) * 0.592, -LONG + 0.005, cos(a) * 0.592), Vector3(0.050, 0.040, 0.028), "gold", Basis(Vector3.UP, a), 8, 5)


## Hung from 0: an iron tongue with a ball on, and a rope's end with a tassel under it, for whoever can reach.
static func _clapper(s, _r, _look, _p) -> void:
	const TOP := 0.36; s.tube(PackedVector3Array([Vector3(0, 0.02, 0), Vector3(0, -(BALL - TOP), 0)]), 0.026, "dark", 6 if s.low else 10); s.egg(Vector3(0, -(BALL - TOP), 0), Vector3(0.118, 0.140, 0.118), "bronze", Basis.IDENTITY, 8 if s.low else 16, 6 if s.low else 10)
	s.tube(PackedVector3Array([Vector3(0, -(BALL - TOP) - 0.12, 0), Vector3(0, -(BALL - TOP) - 0.62, 0)]), 0.014, "rope", 5); s.turned(PackedVector2Array([Vector2(0.012, 0.22), Vector2(0.040, 0.20), Vector2(0.044, 0.16), Vector2(0.030, 0.13), Vector2(0.058, 0.0), Vector2(0.0, -0.01)]), Vector3(0, -(BALL - TOP) - 0.82, 0), "red_paint", 7 if s.low else 14)
