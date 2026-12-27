extends Node3D
class_name SmokePlume
## Smoke that behaves. It's a few dozen puffs, each with its own place, speed, heat, size and colour, moved about like the real
## thing: hot smoke climbs and drags the air up with it; as it mixes with the cold it slows, swells and thins; the wind leans on
## it, more the higher it gets, and gusts tear it; it slides along roofs and gathers under ceilings; and whoever walks through it,
## or flies over it, stirs it.
##
##   add_child(SmokePlume.new().build(at, "chimney"))        one of KINDS below; it comes out along the node's own up
##   plume.tint = Color.GREEN                                from now on it comes out green (what's already up there stays as it was)
##   plume.surge(2.5)                                        a big puff
##   plume.running = false                                   no more comes out; what there is drifts away
##   SmokePlume.disturb(at, push, reach)                     a bang, a swipe, a gust: whatever smoke's there gets shoved
##   SmokePlume.KINDS["tar"] = {...}                         your own
##
## Nothing's simulated when nobody's near, and further off it's done less often (it's smoothed in between).
##   from: how wide it starts, metres   up: how fast it comes out   hot: how hard it climbs   cool: how soon that wears off
##   grow, mix: how it swells, by itself and by rubbing along the air   stir: how much it curls   life: seconds   many: puffs
##   thick: 0..1   thin: how fast that goes as it swells   wisp: how it frays   seen: metres   burst: only this long, and then it's gone

const SHADER := preload("res://shaders/smoke_plume.gdshader")
const BILLOW := preload("res://assets/textures/weather/smoke_billow.png")
static var KINDS := {
	"signal": {"from": 0.16, "up": 1.5, "hot": 1.55, "cool": 0.20, "grow": 0.10, "mix": 0.09, "stir": 1.15, "life": 6.5, "many": 50, "thick": 0.95, "thin": 0.62, "wisp": 1.0, "seen": 170.0, "glow": 0.0, "self": 0.32, "tint": Color("d8402c")},
	"chimney": {"from": 0.17, "up": 0.9, "hot": 1.15, "cool": 0.22, "grow": 0.09, "mix": 0.10, "stir": 1.0, "life": 7.0, "many": 38, "thick": 0.62, "thin": 0.75, "wisp": 1.05, "seen": 70.0, "glow": 0.0, "self": 0.0, "tint": Color("a9abb2")},
	"campfire": {"from": 0.13, "up": 1.1, "hot": 1.7, "cool": 0.30, "grow": 0.08, "mix": 0.09, "stir": 1.2, "life": 4.2, "many": 26, "thick": 0.42, "thin": 0.75, "wisp": 1.15, "seen": 38.0, "glow": 0.38, "self": 0.0, "tint": Color("97979c")},
	"incense": {"from": 0.020, "up": 0.24, "hot": 0.26, "cool": 0.16, "grow": 0.020, "mix": 0.05, "stir": 0.34, "life": 4.6, "many": 44, "thick": 0.50, "thin": 0.70, "wisp": 0.9, "seen": 20.0, "glow": 0.0, "self": 0.0, "tint": Color("cfc8d8")},
	"kiln": {"from": 0.42, "up": 1.5, "hot": 1.7, "cool": 0.18, "grow": 0.13, "mix": 0.10, "stir": 1.3, "life": 8.0, "many": 46, "thick": 0.85, "thin": 0.60, "wisp": 1.0, "seen": 95.0, "glow": 0.0, "self": 0.0, "tint": Color("86705c")},
	"nostril": {"from": 0.055, "up": 0.50, "hot": 0.50, "cool": 0.26, "grow": 0.075, "mix": 0.09, "stir": 0.7, "life": 3.6, "many": 44, "thick": 0.36, "thin": 0.72, "wisp": 1.15, "seen": 34.0, "glow": 0.10, "self": 0.18, "tint": Color("f3d58e")},
	"queen's bowl": {"from": 0.050, "up": 0.34, "hot": 0.40, "cool": 0.12, "grow": 0.085, "mix": 0.06, "stir": 0.40, "life": 4.6, "many": 96, "thick": 0.26, "thin": 0.70, "wisp": 0.95, "seen": 30.0, "glow": 0.06, "self": 0.14, "tint": Color("ead3a0")},      # (thick, slow and close together: one trail of it)
	"honey bowl": {"from": 0.018, "up": 0.30, "hot": 0.42, "cool": 0.18, "grow": 0.034, "mix": 0.07, "stir": 0.45, "life": 2.8, "many": 46, "thick": 0.38, "thin": 0.75, "wisp": 0.95, "seen": 20.0, "glow": 0.10, "self": 0.18, "tint": Color("f3d58e")},
	"exhale": {"from": 0.035, "up": 1.15, "hot": 0.30, "cool": 0.8, "grow": 0.07, "mix": 0.10, "stir": 0.5, "life": 2.0, "many": 40, "thick": 0.46, "thin": 0.60, "wisp": 1.1, "seen": 19.0, "glow": 0.0, "self": 0.0, "tint": Color("dcd6c4"), "burst": 0.55},
	# Moving exhaust is one world-space trail. The other bursts stay behind
	# after the actor moves away. Every preset uses the existing billow atlas.
	"fart": {"from": .39, "up": 1.5, "hot": .62, "cool": .58, "grow": .19, "mix": .14, "stir": 1.45,
		"life": 2.2, "many": 32, "thick": .83, "thin": .61, "wisp": .94, "seen": 33., "glow": 0.,
		"self": .16, "tint": Color(.62,.85,.35), "burst": .48},
	"fart flight": {"from": .225, "up": 2.1, "hot": .62, "cool": .84, "grow": .31, "mix": .12, "stir": 1.25,
		"life": .84, "many": 24, "thick": .92, "thin": .63, "wisp": .93, "seen": 45., "glow": 0.,
		"self": .19, "tint": Color(.62,.85,.35), "burst": 1.4},
	"return": {"from": .38, "up": .9, "hot": .54, "cool": .8, "grow": .4, "mix": .17, "stir": .95,
		"life": .75, "many": 20, "thick": .87, "thin": .68, "wisp": 1., "seen": 35., "glow": 0.,
		"self": .26, "tint": Color(.94,.97,1.), "burst": .18},
	"chin skid": {"from": .14, "up": .80, "hot": .18, "cool": .76, "grow": .28, "mix": .14, "stir": .70,
		"life": .65, "many": 14, "thick": .61, "thin": .76, "wisp": .96, "seen": 28., "glow": 0.,
		"self": .12, "tint": Color(.77,.69,.55), "burst": INF},
	"honey haze": {"from": .78, "up": .86, "hot": .48, "cool": .58, "grow": .15, "mix": .17, "stir": 1.06,
		"life": 3.35, "many": 36, "thick": .68, "thin": .74, "wisp": .94, "seen": 29., "glow": .05,
		"self": .1, "tint": Color(.8,.85,.45), "burst": 1.12},
	"map scent": {"from": .115, "up": 6.3, "hot": .08, "cool": .55, "grow": .067, "mix": .04, "stir": .44,
		"life": 1.3, "many": 45, "thick": .69, "thin": .58, "wisp": .87, "seen": 37., "glow": .1,
		"self": .28, "tint": Color(1.,.83,.31), "burst": 4.},
}
const FINE := 1.0 / 20.0
static var light := OS.has_feature("mobile")      # fewer puffs: for phones and the Deck (game_graphics.gd says when)

var kind := "chimney"
var how: Dictionary
var tint := Color.WHITE
var running := true
var warm := true                          # there's some up there already, the first time anybody sees it
var box := AABB()                         # where it all is, in the world
var steps := 0                            # (tests)

var _pos := PackedVector3Array()          # the puffs, in the world, oldest overwritten first
var _was := PackedVector3Array()
var _vel := PackedVector3Array()
var _rad := PackedFloat32Array()
var _grew := PackedFloat32Array()
var _hot := PackedFloat32Array()
var _age := PackedFloat32Array()
var _own := PackedFloat32Array()
var _turn := PackedFloat32Array()
var _col := PackedColorArray()
var _wall := PackedVector3Array()         # what each is up against: which way it faces, how far out, for how much longer
var _wall_at := PackedFloat32Array()
var _wall_for := PackedFloat32Array()
var _next := 0
var _owed := 0.0
var _probe := 0
var _t := 0.0
var _puffing := 0.0
var _surge := 0.0
var _step := FINE
var _since := 0.0
var _look := 0.0
var _near := INF
var _seen_yet := false
var _alive := 0
var _movers: Array = []
var _draw: MultiMeshInstance3D
var _paint: ShaderMaterial
var _buffer := PackedFloat32Array()
var _eye: VisibleOnScreenNotifier3D
var _r := RandomNumberGenerator.new()
static var _noise: FastNoiseLite
static var _shoves: Array = []            # [where, push, reach, till (ms)]


## A finite burst has no warm-up history, even when it starts off camera.
## The owner controls its lifetime. Individual wisps stay in world space.
static func burst_at(owner_node: Node, at: Vector3, axis: Vector3, preset: String) -> SmokePlume:
	var plume := SmokePlume.new().build(at, preset)
	plume.top_level = true
	plume.warm = false
	plume.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	plume._owed = 1.0
	owner_node.add_child(plume)
	return plume


func build(at: Vector3, k := "chimney") -> SmokePlume:
	kind = k; how = KINDS[k]; position = at; tint = how.tint; name = "Plume"
	if _noise == null: _noise = FastNoiseLite.new(); _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _noise.frequency = 1.0; _noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var n: int = maxi(8, int(how.many * (0.62 if light else 1.0))); _r.randomize(); _t = _r.randf() * 60.0
	for q in [_pos, _was, _vel, _wall]: q.resize(n)
	for q in [_rad, _grew, _hot, _age, _own, _turn, _wall_at, _wall_for]: q.resize(n)
	_col.resize(n); _age.fill(INF); _buffer.resize(n * 20)
	_paint = ShaderMaterial.new(); _paint.shader = SHADER; _paint.set_shader_parameter("billow", BILLOW); _paint.set_shader_parameter("wisp", how.wisp); _paint.set_shader_parameter("self_light", how.self); _paint.set_shader_parameter("far_fade", Vector2(how.seen * 0.78, how.seen))
	var quad := QuadMesh.new(); quad.size = Vector2.ONE; quad.material = _paint
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.use_custom_data = true; many.mesh = quad; many.instance_count = n
	_draw = MultiMeshInstance3D.new(); _draw.name = "Puffs"; _draw.multimesh = many; _draw.top_level = true; _draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _draw.visible = false; add_child(_draw)
	_eye = VisibleOnScreenNotifier3D.new(); _eye.aabb = AABB(Vector3(-3, -1, -3) * (0.3 + how.from * 4.0), Vector3(6, 7, 6) * (0.3 + how.from * 4.0)); add_child(_eye)
	return self


func surge(much := 2.0) -> void: _surge = maxf(_surge, much)


static func disturb(at: Vector3, push: Vector3, reach := 2.0, secs := 0.25) -> void:
	if _shoves.size() > 12: _shoves.pop_front()
	_shoves.append([at, push, reach, Time.get_ticks_msec() + int(secs * 1000.0)])


func _physics_process(dt: float) -> void:
	_look -= dt
	if _look <= 0.0: _look = randf_range(0.2, 0.3); _watch()
	if _near > how.seen:
		if _draw.visible: _draw.visible = false; _seen_yet = false
		if how.has("burst"): queue_free()
		return
	if not _seen_yet:
		_seen_yet = true; _draw.visible = true
		if warm and not how.has("burst"): _age.fill(INF); for k in int(how.life * 4.5): _tick(0.2, false)
	_since += dt
	if _since + 0.0001 >= _step: _tick(_since, _near < 34.0); _since = 0.0
	if how.has("burst"):
		_puffing += dt
		if _puffing > how.burst: running = false
		if not running and _alive == 0: queue_free()


func _process(_dt: float) -> void:
	if _draw.visible: _paint.set_shader_parameter("behind", clampf(_step - _since - Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second, 0.0, _step))


## Who's about, and how carefully it needs doing.
func _watch() -> void:
	var there := get_tree().get_nodes_in_group("pet"); _near = 5.0 if there.is_empty() else INF; var room := box.grow(2.0); _movers.clear()
	for p in there:
		if p is Node3D: _near = minf(_near, p.global_position.distance_to(global_position))
	_step = FINE if _near < 34.0 else 1.0 / 12.0 if _near < 80.0 else 1.0 / 7.0
	if DisplayServer.get_name() != "headless" and not _eye.is_on_screen(): _step = 1.0 / 7.0
	if _near < 34.0 and box.size != Vector3.ZERO:
		for p in there + get_tree().get_nodes_in_group("folk"):
			if p is CharacterBody3D and room.has_point(p.global_position + Vector3.UP): _movers.append(p)


func _blowing() -> Vector3:
	var air = get_tree().root.get_node_or_null("Wind") if is_inside_tree() else null
	return air.at(global_position) if air else Vector3.ZERO


func _tick(dt: float, careful: bool) -> void:
	steps += 1; _t += dt; var n := _pos.size(); var from := global_position; var up := global_basis.y.normalized(); var wind := _blowing(); var hard := wind.length(); var wash := Vector3.ZERO
	for d in get_tree().get_nodes_in_group("downdraft"):                    # a dolphin's wings (buildings/downdraft.gd)
		if d.blow > 0.03 and d.global_position.distance_to(from) < 26.0 and d.blow * 11.0 > wash.length(): wash = (d._way * 11.0 + Vector3(0, -2.6, 0)) * d.blow
	var shoves := []; var now := Time.get_ticks_msec(); _shoves = _shoves.filter(func(q): return q[3] > now)
	for q in _shoves: if box.grow(q[2]).has_point(q[0]): shoves.append([q[0], q[1], q[2]])
	for m in _movers:
		if is_instance_valid(m) and m.velocity.length() > 0.4: shoves.append([m.global_position + Vector3(0, 0.75, 0), m.velocity * 0.9, 1.35])

	# What's come out since last time: in puffs, as fire breathes.
	_surge = move_toward(_surge, 0.0, dt * 1.6)
	if running:
		var breath := 1.0 + 0.30 * sin(_t * 5.1) + 0.18 * sin(_t * 12.7 + 1.0); _owed += dt * n / how.life * (1.0 + 0.25 * sin(_t * 1.3))
		while _owed >= 1.0:
			_owed -= 1.0; var i := _next; _next = (_next + 1) % n; var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(up, _r.randf() * TAU); var late: float = _owed * how.life / n
			_vel[i] = up * how.up * _r.randf_range(0.85, 1.15) * (1.0 + 0.35 * _surge) + side * how.up * 0.12; _pos[i] = from + side * how.from * 0.45 * _r.randf() + _vel[i] * late; _was[i] = _pos[i]; _age[i] = late; _rad[i] = how.from * breath * _r.randf_range(0.9, 1.25) * (1.0 + 0.45 * _surge)
			_hot[i] = breath * (1.0 + 0.3 * _surge); _own[i] = _r.randf(); _turn[i] = _r.randf() * TAU; _col[i] = tint; _wall_for[i] = 0.0; _grew[i] = 0.0

	var life: float = how.life; var lean := wind + wash; var curls: float = how.stir * (0.55 + 0.16 * hard + 0.1 * wash.length()); var drift := lean * _t * 0.35; var lo := Vector3.INF; var hi := -Vector3.INF; _alive = 0; var asks := clampi(int(0.42 / dt), 1, 9)
	for i in n:
		var a := _age[i] + dt
		if a >= life or _age[i] == INF: _age[i] = INF; continue
		_age[i] = a; _alive += 1; var p := _pos[i]; var v := _vel[i]; var r := _rad[i]; var hot := _hot[i]
		# The air where it is: the wind (less of it down among the eaves), eddies carried along on it, and the draught of the plume itself.
		var open := clampf(0.28 + (p - from).length() * 0.24 / (0.35 + how.from * 4.0), 0.28, 1.0); var eddy := curls * minf(1.0, 0.15 + a * 0.7); var q := (p - drift) * (0.75 / (0.45 + r)) + Vector3(0, -_t * 0.5, 0)
		var air := lean * open + Vector3(_noise.get_noise_3dv(q), 0.45 * _noise.get_noise_3d(q.z, q.x + 17.0, q.y), _noise.get_noise_3d(q.y + 31.0, q.z, q.x)) * eddy; air.y += how.hot * hot
		var ahead := _vel[(i + 1) % n]; var hold := 0.12 if _age[(i + 1) % n] < INF else 0.0      # (it hangs together, a bit)
		v = v.lerp(air, 1.0 - exp(-dt * 1.25 / (0.22 + r))).lerp(ahead, hold)
		for s in shoves:
			var gap: Vector3 = p - s[0]; var far: float = gap.length() / (s[2] + r * 0.6)
			if far < 1.0: var k: float = (1.0 - far) * minf(1.0, dt * 14.0); v += (s[1] + gap.normalized() * s[1].length() * 0.35 - v) * k; r += k * 0.10; hot *= 1.0 - k * 0.3
		var rub := (v - lean * open).length(); var was_r := _rad[i]; r += dt * (how.grow + how.mix * rub * (0.35 + 0.65 * minf(a, 1.0))); hot *= exp(-dt * (how.cool + 0.10 * rub / (0.4 + how.from * 3.0)))
		if careful and i % asks == _probe % asks and a > 0.35:                          # is there anything in its way? (each asks about twice a second)
			var space := get_world_3d().direct_space_state; var hit := {}
			if _wall_for[i] > 0.0: hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - _wall[i] * (r + 0.7), 1))      # (still up against the same thing? sliding along it, it isn't what's ahead)
			if hit.is_empty(): hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + v * 0.55 + v.normalized() * r * 0.5, 1))
			if not hit.is_empty() and hit.normal != Vector3.ZERO: _wall[i] = hit.normal; _wall_at[i] = hit.normal.dot(hit.position); _wall_for[i] = 0.9
		var to := p + v * dt
		if _wall_for[i] > 0.0:
			_wall_for[i] -= dt; var w := _wall[i]; var gap := w.dot(to) - _wall_at[i] - r * 0.55
			if gap < 0.0 and gap > -1.5:
				to -= w * gap * 0.6; var into := v.dot(w)
				if into < 0.0:                                                 # it spreads along it, away from where it's coming up
					var out_ := to - from; out_ -= w * out_.dot(w); v += -w * into - out_.normalized() * into * 0.55; r -= into * dt * 0.10
		_was[i] = p; _pos[i] = to; _vel[i] = v; _grew[i] = (r - was_r) / dt; _rad[i] = r; _hot[i] = hot; _turn[i] += dt * (_own[i] - 0.5) * (0.6 + 1.1 * rub) / (0.5 + r); lo = lo.min(to); hi = hi.max(to)
	_probe += 1
	box = AABB(lo, hi - lo) if _alive else AABB(from, Vector3.ZERO)
	if DisplayServer.get_name() == "headless": return

	var at := 0; var one: float = 1.0 / dt                                    # and hand it to the shader, the oldest first
	for k in n:
		var i := (_next + k) % n
		if _age[i] == INF: _buffer[at] = 0.0; _buffer[at + 15] = 0.0; at += 20; continue
		var old: float = _age[i] / life; var p := _pos[i]; var g := (p - _was[i]) * one; var c := _col[i]; var r := _rad[i]
		var a := (i + n - 2) % n; var b := (i + 2) % n; var side := p - (_pos[a] + _pos[b]) * 0.5 if _age[a] < INF and _age[b] < INF else Vector3.ZERO; side = (side / maxf(r, 0.01)).limit_length(1.0)      # which side of the plume it's on
		_buffer[at] = r * 1.45; _buffer[at + 1] = g.x; _buffer[at + 2] = side.x; _buffer[at + 3] = p.x; _buffer[at + 4] = _grew[i] * 1.45; _buffer[at + 5] = g.y; _buffer[at + 6] = side.y; _buffer[at + 7] = p.y; _buffer[at + 8] = 0.0; _buffer[at + 9] = g.z; _buffer[at + 10] = side.z; _buffer[at + 11] = p.z
		_buffer[at + 12] = c.r; _buffer[at + 13] = c.g; _buffer[at + 14] = c.b; _buffer[at + 15] = how.thick * pow(how.from / maxf(r, how.from), how.thin) * smoothstep(1.0, 0.55, old) * smoothstep(0.0, 0.10, _age[i])
		_buffer[at + 16] = old; _buffer[at + 17] = _own[i]; _buffer[at + 18] = _turn[i]; _buffer[at + 19] = how.glow * clampf(1.0 - _age[i] * 1.8, 0.0, 1.0); at += 20
	_draw.multimesh.buffer = _buffer; _draw.multimesh.custom_aabb = box.grow(1.0 + how.from * 6.0)
