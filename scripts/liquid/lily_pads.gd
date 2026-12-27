extends Node3D
## Lily pads and lotus, lying on honey or water. They ride whatever goes over it, drift out of the way of whoever wades through and come
## back after; and the big ones will hold you. Not for long: they dip, they tip towards you, and after a couple of seconds the honey comes over
## the edge. Hop from one to the next and each plays a note higher than the last.
##
##   var pads := preload("res://scripts/liquid/lily_pads.gd").new()
##   add_child(pads.build({"level": -32.35, "patches": [[Vector2(-161, -75), 3.0, 14]], "big": [Vector2(-160.4, -79.2)]}))
##
## An order:  level    how high the top of the honey is
##            patches  [middle (x, z), how far it reaches, how many leaves]: the big leaves are in the middle, the little ones round the edge
##            big      where the ones to stand on are (x, z)
##            free     Callable(Vector2) -> float: how many metres there are free there (less than nothing: none). Say no to boardwalks and shallows
##            lotus    how many of them flower, 0..1 (0.2)      seed
##
## gust(from, how hard) blows them about. big[i].top() is how high that one is just now.

const FINE := preload("res://scripts/visual/how_fine.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const SYNTH := preload("res://scripts/synth.gd")
const BIG := 1.28                                  # how big the big ones are, from the middle out
const DRY := -0.19                                 # this far down the honey comes over the rim
const HOLDS := 2.6                                 # seconds, before it's had enough of you
const NEAR := 48.0

var level := 0.0
var big: Array = []
var leaves: Array = []                             # [home, off, going, kind, its number there, basis, radius]
var _kinds := {}
var _step := 0
var _last: Node
var _when := -10.0
var _clock := 0.0
var _look := 0.0
var _who: Array = []
var _on := {}                                      # who's on which
var _busy := false
static var _shapes := {}
static var _paint: ShaderMaterial


func build(o: Dictionary) -> Node3D:
	name = "LilyPads"; add_to_group(&"lily_pads"); level = o.get("level", 0.0); var r := RandomNumberGenerator.new(); r.seed = o.get("seed", 5); var free: Callable = o.get("free", func(_p): return 9.0)
	var big_positions:Array=o.get("big",[])
	if not big_positions.is_empty():
		var big_mesh:=_shape("big")
		var shader:=load("res://shaders/lily_pad.gdshader") as Shader
		for at:Vector2 in big_positions:
			var b:=Big.new()
			add_child(b);b.start(Vector3(at.x,level+0.08,at.y),r,big_mesh,shader);big.append(b)
	var many := {"pad": [], "curled": [], "lotus": [], "bud": [], "leaf": []}; var laid: Array = []; var few: float = FINE.swap(1.0, 0.55)
	for p in o.get("patches", []):
		var want := roundi(p[2] * few); var tries := 0; var n := 0
		while n < want and tries < want * 14:
			tries += 1; var out := sqrt(r.randf()); var q: Vector2 = p[0] + Vector2.from_angle(r.randf() * TAU) * out * p[1]; var size := lerpf(0.56, 0.17, clampf(float(n) / want + r.randf_range(-0.2, 0.2), 0.0, 1.0))
			if free.call(q) < size or big.any(func(b): return Vector2(b.home.x, b.home.z).distance_to(q) < BIG + size) or laid.any(func(l): return l[0].distance_to(q) < (l[1] + size) * 0.94): continue
			laid.append([q, size]); n += 1; many["curled" if r.randf() < 0.3 else "pad"].append([q, size, r.randf() * TAU])
			if r.randf() < o.get("lotus", 0.2):                              # something standing up between them
				var s := q + Vector2.from_angle(r.randf() * TAU) * (size + 0.12); var what: String = ["lotus", "lotus", "bud", "leaf", "leaf"][r.randi() % 5]
				if free.call(s) > 0.2: many[what].append([s, r.randf_range(0.8, 1.25), r.randf() * TAU])
	for what: String in many:
		if many[what].is_empty(): continue
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = _shape(what); m.instance_count = many[what].size(); var i := 0
		for l in many[what]:
			var home := Vector3(l[0].x, level + r.randf_range(0.004, 0.02), l[0].y); var b := Basis(Vector3.UP, l[2]).scaled(Vector3.ONE * l[1]); m.set_instance_transform(i, Transform3D(b, home)); m.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), 1.0))
			leaves.append([home, Vector2.ZERO, Vector2.ZERO, what, i, b, l[1] if what in ["pad", "curled"] else 0.2]); i += 1
		var node := MultiMeshInstance3D.new(); node.name = what.capitalize(); node.multimesh = m; node.material_override = paint(); node.visibility_range_end = FINE.reach(130.0); node.extra_cull_margin = 1.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if what in ["leaf", "lotus"] and not FINE.lite else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(node); _kinds[what] = m
	return self


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint=ShaderMaterial.new();_paint.shader=load("res://shaders/lily_pad.gdshader")
	return _paint

## The detached world worker only constructs private scene data. Register with
## Liquid's live main-thread material array after nodes enter the actual tree.
func _ready()->void:
	for n in get_children():
		if n is MultiMeshInstance3D and n.material_override is ShaderMaterial:
			LIQUID.tell(n.material_override)

# ---------------------------------------------------------------------------------------------- one you can stand on

class Big extends AnimatableBody3D:
	var home := Vector3.ZERO
	var turn := 0.0
	var sunk := 0.0                                # how far down it is (less than nothing), and how fast that's changing
	var going := 0.0
	var lean := Vector2.ZERO
	var tipping := Vector2.ZERO
	var stood := 0.0                               # how long somebody's been on it
	var load_ := 0.0
	var landed := 0                                # times (tests)

	func start(at: Vector3, r: RandomNumberGenerator, mesh:Mesh, shader:Shader) -> void:
		home = at; turn = r.randf() * TAU; position = at; name = "Big"; sync_to_physics = true; add_to_group(&"big_lily_pad")
		var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = BIG * 0.97; s.height = 0.16; c.shape = s; c.position.y = -0.06; add_child(c)
		# Do not duplicate the shared live material: Liquid may update it
		# on the main thread while the detached worker is constructing.
		var m:=MeshInstance3D.new();m.mesh=mesh
		var p:=ShaderMaterial.new();p.shader=shader;p.set_shader_parameter("rides",0.0)
		m.material_override=p;m.rotation.y=turn;m.visibility_range_end=FINE.reach(130.0);add_child(m)

	func _ready()->void:
		var m:=get_child(1) as MeshInstance3D
		if m!=null and m.material_override is ShaderMaterial:LIQUID.tell(m.material_override)

	func top() -> float: return global_position.y + 0.02

	## [where]: which way they are from the middle, [heavy]: 1 is Stiffles.
	func press(heavy: float, where: Vector2, hard := 0.0) -> void:
		load_ += heavy; tipping += where * heavy * 0.9
		if hard > 0.0: going -= clampf(hard * 0.10, 0.3, 1.25); landed += 1

	func step(dt: float) -> bool:
		if load_ > 0.0: stood += dt
		else: stood = maxf(0.0, stood - dt * 1.5)
		var want := -0.04 * load_ - (clampf((stood - HOLDS) * 0.20, 0.0, 0.7) if load_ > 0.0 else 0.0); var thick := 7.0 if sunk > -0.2 else 13.0      # (honey: once it's under, it takes its time)
		going += ((want - sunk) * (60.0 if sunk > -0.2 else 22.0) - going * thick) * dt; sunk = clampf(sunk + going * dt, -0.85, 0.12)
		lean = lean.lerp((tipping * 0.075).limit_length(0.16), 1.0 - exp(-dt * 7.0)); var still := load_ == 0.0 and absf(sunk) < 0.002 and absf(going) < 0.01 and lean.length() < 0.002
		load_ = 0.0; tipping = Vector2.ZERO
		global_transform = Transform3D(Basis(Vector3(lean.y, 0, -lean.x).normalized(), lean.length()) if lean.length() > 0.0005 else Basis.IDENTITY, home + Vector3(0, sunk, 0)); return not still


# ---------------------------------------------------------------------------------------------- everybody who's about

func _physics_process(dt: float) -> void:
	_clock += dt; _look -= dt
	if _look < 0.0:
		_look = 0.35; _who = []; var mid: Vector3 = leaves[0][0] if not leaves.is_empty() else big[0].home if not big.is_empty() else global_position; var reach := NEAR
		for p in get_tree().get_nodes_in_group(&"pet") + get_tree().get_nodes_in_group(&"wader"): if p.is_visible_in_tree() and absf(p.global_position.y - level) < 6.0 and p.global_position.distance_to(mid) < reach + 40.0: _who.append(p)
	if _who.is_empty() and not _busy: return
	_busy = false
	for b in big:
		for p in _who:
			if not is_instance_valid(p): continue
			var d: Vector3 = p.global_position - b.global_position; var flat := Vector2(d.x, d.z)
			var on: bool = flat.length() < BIG * 1.02 and d.y > -0.22 and d.y < 0.30 and p.velocity.y < 2.5; var was: bool = _on.get(p) == b
			if was and not on: _on.erase(p)
			if on and b.sunk > DRY: p.set_meta(&"afloat", true)
			elif (on or was) and p.has_meta(&"afloat"): p.remove_meta(&"afloat")
			if on: _on[p] = b; b.press(clampf(_tall(p) / 1.15, 0.5, 1.7), flat, 0.0 if was else maxf(2.5, -_speed.get(p, 0.0)))
			if on and not was: _note(b, p)
		_busy = b.step(dt) or _busy
	for p in _who: if is_instance_valid(p): _speed[p] = p.velocity.y
	for l in leaves:
		var at: Vector3 = l[0]; var off: Vector2 = l[1]; var go: Vector2 = l[2]; var moved := false
		for p in _who:
			if not is_instance_valid(p) or p.global_position.y > level + 0.3: continue
			var d := Vector2(at.x + off.x - p.global_position.x, at.z + off.y - p.global_position.z); var r: float = l[6] + 0.38
			if absf(d.x) < r and absf(d.y) < r and d.length() < r: var push := r - d.length(); go += (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * push * 16.0 * dt; moved = true
		if not moved and off == Vector2.ZERO and go == Vector2.ZERO: continue
		go -= (off * 0.55 + go * 1.9) * dt; off = (off + go * dt).limit_length(1.3)
		if not moved and off.length() < 0.003 and go.length() < 0.003: off = Vector2.ZERO; go = Vector2.ZERO
		l[1] = off; l[2] = go; _busy = true; _kinds[l[3]].set_instance_transform(l[4], Transform3D(Basis(Vector3.UP, off.x * 0.5) * l[5], at + Vector3(off.x, 0, off.y)))


var _speed := {}
static func _tall(p: Node) -> float: return p.body_h if "body_h" in p else p.height if "height" in p else 1.0


## One after another, quickly: up the scale they go.
func _note(b: Big, p: Node3D) -> void:
	LIQUID.ring(b.global_position, 0.11)
	if not p.is_in_group(&"pet"): return
	_step = (_step + 1 if b != _last else _step) if _clock - _when < 4.0 else 0; _last = b; _when = _clock
	var sfx := get_node_or_null("/root/Sfx"); if sfx == null: return
	sfx.play_stream(SYNTH.marimba(SYNTH.note(261.6, mini(_step, 12))), b.global_position, -3.0, 1.0, "SFX", 30.0, 5.0); sfx.play("plop", b.global_position, -13.0, 0.8)


## Something's blown over the lake from [from], [hard] metres a second where it starts.
func gust(from: Vector3, hard: float) -> void:
	for l in leaves: var d := Vector2(l[0].x - from.x, l[0].z - from.z); l[2] += d.normalized() * hard / (1.0 + d.length() * 0.09)
	_busy = true


# ---------------------------------------------------------------------------------------------- their shapes. One metre from the middle to the edge
# UV2.x: 0 a leaf, 1 a petal, 2 a stalk, 3 what's in the middle of a flower. UV2.y: how far up it is (the wind gets hold of that). UV: round it and
# out to the edge (a leaf), across and along (a petal).

static func _shape(what: String) -> Mesh:
	if _shapes.has(what): return _shapes[what]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var fine := not FINE.lite
	match what:
		"pad": _disc(st, 26 if fine else 12, [0.0, 0.45, 0.82, 1.0] if fine else [0.0, 1.0], func(r, a): return Vector3(r * (1.0 + 0.03 * sin(a * 5.0)), 0.015 + 0.035 * pow(r, 5.0) * (0.6 + 0.5 * sin(a * 3.0 + 1.0)), 0.0), 0.17)
		"curled": _disc(st, 26 if fine else 12, [0.0, 0.45, 0.78, 0.92, 1.0] if fine else [0.0, 0.8, 1.0], func(r, a): return Vector3(r * (1.0 - 0.10 * smoothstep(0.8, 1.0, r) * (0.5 + 0.5 * sin(a * 2.0))), 0.015 + 0.20 * pow(r, 7.0) * smoothstep(-0.2, 1.0, sin(a + 0.6)), 0.0), 0.22)
		"big": _disc(st, 40 if fine else 18, [0.0, 0.3, 0.6, 0.86, 0.965, 0.99, 1.0, 1.005] if fine else [0.0, 0.6, 0.965, 1.0], func(r, a): return Vector3(minf(r, 1.0) * BIG * (1.0 + 0.012 * sin(a * 7.0)), 0.02 + 0.012 * sin(r * 9.0) * (1.0 - r) + 0.13 * smoothstep(0.95, 1.0, r) + 0.02 * smoothstep(0.98, 1.0, r) * sin(a * 9.0), 0.0), 0.0)
		"leaf":
			_stalk(st, 0.85, 0.018); _disc(st, 24 if fine else 10, [0.0, 0.4, 0.8, 1.0] if fine else [0.0, 0.6, 1.0], func(r, a): return Vector3(r * 0.40, 0.85 + 0.13 * r * r - 0.05 * pow(r, 6.0) * (0.6 + 0.5 * sin(a * 3.0)) + 0.012 * r * sin(a * 7.0), 0.0), 0.0)
		"bud":
			_stalk(st, 0.62, 0.014); for k in 5: _petal(st, TAU * k / 5.0, 0.62, 0.06, 0.22, 0.075, 0.10, fine)
		"lotus":
			_stalk(st, 0.42, 0.016)
			for ring in ([[9, 0.27, 0.10, 0.0], [8, 0.20, 0.19, 0.5], [6, 0.12, 0.23, 0.2]] if fine else [[8, 0.25, 0.12, 0.0], [5, 0.14, 0.22, 0.5]]): for k in ring[0]: _petal(st, TAU * (k + ring[3]) / ring[0], 0.42, ring[1], ring[2], 0.085, 0.0, fine)
			_heart(st, 0.44)
	st.index(); st.generate_normals(); st.generate_tangents(); _shapes[what] = st.commit(); return _shapes[what]


static func _disc(st: SurfaceTool, n: int, rows: Array, where: Callable, notch: float) -> void:
	var at := func(j: int, i: int) -> void:
		var r: float = rows[j]; var a := lerpf(notch * r, TAU - notch * r, float(i) / n); var p: Vector3 = where.call(r, a); st.set_uv2(Vector2(0.0, p.y)); st.set_uv(Vector2(float(i) / n, r)); st.set_smooth_group(0); st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	for j in rows.size() - 1:
		for i in n:
			at.call(j + 1, i); at.call(j, i); at.call(j + 1, i + 1)
			if j > 0: at.call(j, i); at.call(j, i + 1); at.call(j + 1, i + 1)


static func _stalk(st: SurfaceTool, high: float, fat: float) -> void:
	for k in 5:
		for q in [[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]]: var a: float = TAU * (k + q[0]) / 5.0; var y: float = lerpf(-0.25, high, q[1]); st.set_uv2(Vector2(2.0, y)); st.set_uv(Vector2(0.5, 0.0)); st.set_smooth_group(1); st.add_vertex(Vector3(cos(a) * fat, y, sin(a) * fat))


## A petal: from the middle at [foot] high, [out] metres outwards and [up] metres up, cupped, [wide] at its widest (half), and [shut] how much it closes over at the top.
static func _petal(st: SurfaceTool, a: float, foot: float, out: float, up: float, wide: float, shut: float, fine: bool) -> void:
	var o := Vector3(sin(a), 0, cos(a)); var side := Vector3(cos(a), 0, -sin(a)); var ts: Array = [0.0, 0.22, 0.45, 0.68, 0.86, 1.0] if fine else [0.0, 0.5, 1.0]
	var at := func(t: float, x: float) -> void:
		var w := wide * pow(sin(PI * clampf(0.10 + 0.90 * t, 0.0, 1.0)), 0.8) * (1.0 if t < 1.0 else 0.06); var p := o * (out * sin(t * 1.5) - shut * t * t * 0.55 + 0.02) + Vector3(0, foot + up * (0.12 * t + 0.88 * t * t), 0) + side * x * w + Vector3(0, 0.22, 0) * w * absf(x) - o * w * absf(x) * 0.35
		st.set_uv2(Vector2(1.0, p.y)); st.set_uv(Vector2(x * 0.5 + 0.5, t)); st.set_smooth_group(2); st.add_vertex(p)
	for k in ts.size() - 1:
		for x in [-1.0, 0.0]: at.call(ts[k], x); at.call(ts[k + 1], x); at.call(ts[k], x + 1.0); at.call(ts[k], x + 1.0); at.call(ts[k + 1], x); at.call(ts[k + 1], x + 1.0)


## What's in the middle of it: like the rose of a watering can.
static func _heart(st: SurfaceTool, foot: float) -> void:
	for k in 9:
		var a := TAU * k / 9.0; var b := TAU * (k + 1) / 9.0; var lo := [Vector3(sin(a) * 0.022, foot, cos(a) * 0.022), Vector3(sin(b) * 0.022, foot, cos(b) * 0.022)]; var hi := [Vector3(sin(a) * 0.05, foot + 0.07, cos(a) * 0.05), Vector3(sin(b) * 0.05, foot + 0.07, cos(b) * 0.05)]
		for v in [lo[0], hi[0], lo[1], lo[1], hi[0], hi[1], hi[0], Vector3(0, foot + 0.078, 0), hi[1]]: st.set_uv2(Vector2(3.0, v.y)); st.set_uv(Vector2(0.5, 1.0)); st.set_smooth_group(3); st.add_vertex(v)
