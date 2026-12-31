class_name SnowHeap extends Node3D
## A heap of real snow: it's so deep here, so deep there, and it can be shoved about. Walk through and it's pushed ahead and to the sides,
## where it piles up; too steep and it slumps; fall in and it's thrown out; pour more on and it spreads. None of it's lost.
## Make one with Snow.bank / Snow.heap (snow.gd). Everybody in the groups "pet" and "folk" ploughs through by themselves.

const CELL := 0.18
const STEEP := 1.05                       # (how steep it can stand, rise over run: fresh snow holds together)
var wide := 24
var long := 24
var h := PackedFloat32Array()             # how deep, m
var packed := PackedFloat32Array()        # how trodden, 0..1
var ground := PackedFloat32Array()        # what it's lying on, from here
var first := PackedFloat32Array()         # how it was, and gets back to in the end
var regrow := 240.0                       # seconds till it's as it was (0: never)
var melts := 0.0                          # seconds till it's sunk away (0: stays)
var firm := false                         # deep enough to stand on
var busy := Rect2i()                      # where it's still moving
var _map: Image
var _tex: ImageTexture
var _shape: HeightMapShape3D
var _changed := false
var _stiff := 0.0
var _in := {}                             # who's in it -> [falling how fast, since the last clod]
var _slow := 0.0
var _restless := 0.0                      # how long since it was last touched


func make(size: Vector2, depth: Callable, on: Callable = Callable()) -> SnowHeap:
	wide = clampi(int(size.x / CELL) + 3, 6, 90); long = clampi(int(size.y / CELL) + 3, 6, 90); var n := wide * long; h.resize(n); packed.resize(n); ground.resize(n); var top := 0.0
	for j in long:
		for i in wide:
			var x := (i - (wide - 1) * 0.5) * CELL; var z := (j - (long - 1) * 0.5) * CELL; var edge := i == 0 or j == 0 or i == wide - 1 or j == long - 1
			h[j * wide + i] = 0.0 if edge else maxf(depth.call(x, z), 0.0); ground[j * wide + i] = on.call(x, z) if on.is_valid() else 0.0; top = maxf(top, h[j * wide + i])
	first = h.duplicate(); firm = top > 0.75
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in long:
		for i in wide:
			var k := j * wide + i; var gx: float = (ground[k + (1 if i < wide - 1 else 0)] - ground[k - (1 if i > 0 else 0)]) / CELL * 0.5; var gz: float = (ground[k + (wide if j < long - 1 else 0)] - ground[k - (wide if j > 0 else 0)]) / CELL * 0.5
			st.set_uv(Vector2((i + 0.5) / wide, (j + 0.5) / long)); st.set_normal(Vector3(-gx, 1, -gz).normalized()); st.add_vertex(Vector3((i - (wide - 1) * 0.5) * CELL, ground[k], (j - (long - 1) * 0.5) * CELL))
	for j in long - 1:
		for i in wide - 1:
			var k := j * wide + i
			for q in ([k, k + 1, k + wide, k + 1, k + wide + 1, k + wide] if (i + j) % 2 == 0 else [k, k + 1, k + wide + 1, k, k + wide + 1, k + wide]): st.add_index(q)
	var m := MeshInstance3D.new(); m.name = "Snow"; m.mesh = st.commit(); m.extra_cull_margin = 1.0; m.visibility_range_end = 110.0; m.custom_aabb = m.mesh.get_aabb().merge(AABB(m.mesh.get_aabb().position, m.mesh.get_aabb().size + Vector3.UP * (top + 1.0)))
	_map = Image.create(wide, long, false, Image.FORMAT_RGF); _tex = ImageTexture.create_from_image(_map); var p := ShaderMaterial.new(); p.shader = load("res://shaders/snow_heap.gdshader"); p.set_shader_parameter("heights", _tex); p.set_shader_parameter("ground", load("res://assets/textures/land/ground.webp")); p.set_shader_parameter("ground_n", load("res://assets/textures/land/ground_n.webp")); p.set_shader_parameter("cells", Vector2(wide, long)); p.set_shader_parameter("cell", CELL); m.material_override = p; add_child(m)
	if firm:
		var body := StaticBody3D.new(); body.name = "Firm"; var c := CollisionShape3D.new(); _shape = HeightMapShape3D.new(); _shape.map_width = wide; _shape.map_depth = long; c.shape = _shape; c.scale = Vector3(CELL, 1.0, CELL); body.add_child(c); add_child(body)
	add_to_group("snow_heap"); _show(); _stand(); return self


func _show() -> void:
	var data := PackedFloat32Array(); data.resize(h.size() * 2)
	for k in h.size(): data[k * 2] = h[k]; data[k * 2 + 1] = packed[k]
	_map.set_data(wide, long, false, Image.FORMAT_RGF, data.to_byte_array()); _tex.update(_map)


## What you can stand on: the snow's soft on top, and hard further down (harder where it's been trodden).
func _stand() -> void:
	if not firm: return
	var data := PackedFloat32Array(); data.resize(h.size())
	for k in h.size(): data[k] = ground[k] + maxf(h[k] - lerpf(0.42, 0.0, packed[k]), 0.0) - (0.06 if h[k] < 0.3 else 0.0)
	_shape.map_data = data


func _cell(where: Vector3) -> Vector2: var p := to_local(where); return Vector2(p.x / CELL + (wide - 1) * 0.5, p.z / CELL + (long - 1) * 0.5)


func inside(where: Vector3, more := 0.0) -> bool: var c := _cell(where); var m := more / CELL; return c.x > -m and c.y > -m and c.x < wide - 1 + m and c.y < long - 1 + m


## How deep it is there.
func depth(where: Vector3) -> float:
	var c := _cell(where)
	if c.x < 0.0 or c.y < 0.0 or c.x >= wide - 1 or c.y >= long - 1: return 0.0
	var i := int(c.x); var j := int(c.y); var u := c.x - i; var v := c.y - j; var k := j * wide + i; return lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + wide], h[k + wide + 1], u), v)


## How high its top is there, in the world.
func top(where: Vector3) -> float:
	var c := _cell(where); var k := clampi(int(c.y + 0.5), 0, long - 1) * wide + clampi(int(c.x + 0.5), 0, wide - 1); return to_global(Vector3(0, ground[k], 0)).y + depth(where)


## How much there is in all, cubic metres.
func much() -> float:
	var all := 0.0
	for q in h: all += q
	return all * CELL * CELL


## Tip [volume] cubic metres on to it round there. It finds its own shape.
func pour(where: Vector3, volume: float, across := 0.4) -> void:
	var c := _cell(where); var r := maxf(across / CELL, 1.2); var all := 0.0; var into := []
	for j in range(maxi(int(c.y - r), 1), mini(int(c.y + r) + 2, long - 1)):
		for i in range(maxi(int(c.x - r), 1), mini(int(c.x + r) + 2, wide - 1)): var w := maxf(1.0 - Vector2(i, j).distance_to(c) / r, 0.0); if w > 0.0: into.append([j * wide + i, w]); all += w
	if all <= 0.0: return
	for q in into: h[q[0]] += volume / (CELL * CELL) * q[1] / all; packed[q[0]] *= 0.5
	_stir(c, r + 3.0)


## Scoop out a round hollow no deeper than [left] above the ground, and push what was in it out to the sides, more of it the way [going] goes. Returns how much moved.
func dig(where: Vector3, radius: float, left: float, going := Vector3.ZERO, tread := 0.5) -> float:
	var c := _cell(where); var r := radius / CELL; var way := Vector2((global_basis.inverse() * going).x, (global_basis.inverse() * going).z); var fast := clampf(way.length() / 5.0, 0.0, 1.0); way = way.normalized(); var out := 0.0; var rim := []; var all := 0.0; var R := r * 1.9 + 1.0
	for j in range(maxi(int(c.y - R), 1), mini(int(c.y + R) + 2, long - 1)):
		for i in range(maxi(int(c.x - R), 1), mini(int(c.x + R) + 2, wide - 1)):
			var d := Vector2(i, j) - c; var far := d.length(); var k := j * wide + i
			if far < r:
				var bowl := left + maxf(far / r - 0.6, 0.0) * 0.25
				if h[k] > bowl: out += h[k] - bowl; h[k] = bowl; packed[k] = minf(1.0, maxf(packed[k], tread))
			elif far < R:
				var w := (1.0 - (far - r) / (R - r)) * maxf(1.0 + 1.3 * fast * d.normalized().dot(way), 0.05); rim.append([k, w]); all += w
	if out <= 0.0001: return 0.0
	if all <= 0.0: return 0.0
	for q in rim: h[q[0]] += out * q[1] / all; packed[q[0]] *= 0.75
	_stir(c, R + 2.0); return out * CELL * CELL


func _stir(c: Vector2, r: float) -> void:
	var a := Rect2i(Vector2i(int(c.x - r), int(c.y - r)), Vector2i(int(r * 2.0) + 2, int(r * 2.0) + 2)).intersection(Rect2i(1, 1, wide - 2, long - 2)); busy = a if busy.size == Vector2i.ZERO else busy.merge(a); _changed = true; _restless = 0.0


## Anywhere that's too steep comes down a bit.
func _slump() -> void:
	var limit := STEEP * CELL; var moved := 0.0; var lo := Vector2i(wide, long); var hi := Vector2i(-1, -1)
	for j in range(busy.position.y, busy.end.y):
		for i in range(busy.position.x, busy.end.x):
			var k := j * wide + i; var here := h[k]
			if here < 0.004: continue
			var up := here + ground[k]; var round_ := up - (h[k + 1] + ground[k + 1] + h[k - 1] + ground[k - 1] + h[k + wide] + ground[k + wide] + h[k - wide] + ground[k - wide]) * 0.25
			if round_ > 0.034 and here > 0.05:                                  # (a peak rounds off)
				var give := minf((round_ - 0.028) * 0.35, here * 0.4)
				if i > 1 and j > 1 and i < wide - 2 and j < long - 2: h[k] -= give; moved += give; up -= give; lo = Vector2i(mini(lo.x, i - 1), mini(lo.y, j - 1)); hi = Vector2i(maxi(hi.x, i + 1), maxi(hi.y, j + 1)); for n: int in [k + 1, k - 1, k + wide, k - wide]: h[n] += give * 0.25
			for n: int in [k + 1, k - 1, k + wide, k - wide]:
				var over: float = up - h[n] - ground[n] - limit * (1.0 + 0.5 * packed[k])
				if over > 0.004:
					var x := n % wide; var y: int = n / wide
					if x < 1 or y < 1 or x > wide - 2 or y > long - 2: continue
					var go := minf(over * 0.22, h[k] * 0.5); h[k] -= go; h[n] += go; up -= go; moved += go; lo = Vector2i(mini(lo.x, mini(i, x)), mini(lo.y, mini(j, y))); hi = Vector2i(maxi(hi.x, maxi(i, x)), maxi(hi.y, maxi(j, y)))
	busy = Rect2i(lo - Vector2i.ONE * 2, hi - lo + Vector2i.ONE * 5).intersection(Rect2i(1, 1, wide - 2, long - 2)) if moved > 0.004 and _restless < 3.0 else Rect2i()


func _physics_process(dt: float) -> void:
	_restless += dt; _slow += dt; var tree := get_tree()
	if _in.is_empty() and busy.size == Vector2i.ZERO and not _changed and _stiff == 0.0 and (Engine.get_physics_frames() + get_index()) % 6 != 0: return      # (nobody about: look now and then)
	for p in tree.get_nodes_in_group("pet") + tree.get_nodes_in_group("folk"):
		if not p is CharacterBody3D: continue
		if inside(p.global_position, 0.6) and absf(p.global_position.y - global_position.y) < 6.0: _wade(p, dt)
		elif _in.has(p): _leave_snow(p)
	if busy.size != Vector2i.ZERO:
		_slump(); _changed = true
		if busy.size.x * busy.size.y < 300: _slump()
	if _slow > 0.5:
		if melts > 0.0 or regrow > 0.0: _settle(_slow)
		_slow = 0.0
	if _changed: _changed = false; _show(); _stiff = maxf(_stiff, 0.001)
	if _stiff > 0.0:
		_stiff += dt
		if _stiff > 0.25: _stiff = 0.0; _stand()


## Fresh snow fills it in again, or it sinks away.
func _settle(dt: float) -> void:
	if melts > 0.0:
		var left := 0.0
		for k in h.size(): h[k] = maxf(h[k] - dt * (0.15 + h[k]) / melts, 0.0); left = maxf(left, h[k])
		_changed = true
		if left <= 0.0: queue_free()
		return
	if not _in.is_empty() or busy.size != Vector2i.ZERO: return
	var off := 0.0
	for k in h.size():
		var d := first[k] - h[k]
		if absf(d) > 0.001: h[k] += clampf(d, -dt / regrow, dt / regrow) * maxf(1.0, first[k]); off = maxf(off, absf(d))
		if packed[k] > 0.0: packed[k] = maxf(packed[k] - dt / regrow, 0.0); off = maxf(off, packed[k] * 0.02)
	if off > 0.001: _changed = true


## Somebody going through it.
func _wade(p: CharacterBody3D, dt: float) -> void:
	var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2
	if not _in.has(p):
		_in[p]=[0.0,0.0]
		var cleanup:=_forget_snow_actor.bind(p)
		if not p.tree_exited.is_connected(cleanup):p.tree_exited.connect(cleanup,CONNECT_ONE_SHOT)
	var s: Array = _in[p]; var v := p.velocity; var flat := Vector3(v.x, 0, v.z); var at := p.global_position; var deep := top(at) - at.y
	if not p.is_on_floor() and deep < 0.05: s[0] = minf(s[0], v.y); p.remove_meta(&"snowed"); return
	var hard := clampf(-s[0] / 12.0, 0.0, 1.0); s[0] = 0.0; var k := clampf(maxf(deep, depth(at + flat.limit_length(1.0) * tall * 0.4) * 0.9) / (tall * 0.6), 0.0, 1.0)      # (what's in front holds you back)
	if deep < 0.03: p.remove_meta(&"snowed"); return
	p.set_meta(&"snowed", 1.0 - 0.55 * k); var feet := maxf(at.y - to_global(Vector3(0, ground[_index(at)], 0)).y, 0.0); var slide: bool = p.get("scooting") == true or (p.get("charging") is float and p.get("charging") > 0.0)
	var out := dig(at + flat * dt, tall * (0.20 + 0.10 * hard + (0.08 if slide else 0.0)), feet + 0.02, flat * (1.6 if slide else 1.0), 1.0); s[1] += out
	if hard > 0.25: _throw(at, 4 + int(12 * hard * k), 1.4 + 2.6 * hard, Vector3.ZERO, tall)
	elif s[1] > 0.012 * tall and flat.length() > 1.2: s[1] = 0.0; _throw(at + flat.normalized() * tall * 0.3 + Vector3.UP * deep * 0.6, 1 + int(flat.length() * 0.5) + (3 if slide else 0), 0.5 + flat.length() * 0.28, flat.normalized(), tall)


# The actor can enter and leave many times without ever exiting the tree.
# Do not accumulate a new connection on every crossing.
func _forget_snow_actor(p:Node)->void:
	_in.erase(p)


func _leave_snow(p:Node)->void:
	_in.erase(p);p.remove_meta(&"snowed")
	var cleanup:=_forget_snow_actor.bind(p)
	if p.tree_exited.is_connected(cleanup):p.tree_exited.disconnect(cleanup)


func _index(where: Vector3) -> int: var c := _cell(where); return clampi(int(c.y + 0.5), 0, long - 1) * wide + clampi(int(c.x + 0.5), 0, wide - 1)


## Lumps of it flying.
func _throw(where: Vector3, many: int, hard: float, way: Vector3, tall: float) -> void:
	var bits = load("res://scripts/effects/bits.gd").of(self)
	for i in mini(many, 14): bits.throw(where + Vector3(randf_range(-0.2, 0.2) * tall, 0.1, randf_range(-0.2, 0.2) * tall), (way * 1.2 + Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.5), randf_range(-0.8, 0.8))) * hard, Vector3(1, 0.85, 1) * randf_range(0.05, 0.13) * clampf(tall, 0.7, 1.8), Color(0.74, 0.76, 0.80), "snow", 6.0)
	var fx := get_tree().get_first_node_in_group("snowfx"); var sfx := get_tree().root.get_node_or_null("Sfx")
	if fx: fx.puff(where, clampf(hard * 0.3, 0.3, 1.4), way)
	if sfx:
		if not sfx.has_method("play_contact") or not sfx.play_contact("snow",where,-11.0+minf(hard*1.2,4.0),randf_range(.88,1.06)):
			sfx.play("snow_step", where, -10.0 + minf(hard * 2.0, 7.0), randf_range(0.6, 0.85))


## Something's hit it (stomps, rams): it goes everywhere.
func smash_at(_charged: bool, where: Vector3, _normal: Vector3) -> bool: burst(where, 0.6); return true
func burst(where: Vector3, how: float) -> void: dig(where, 0.5 + 0.5 * how, maxf(depth(where) * 0.35, 0.03), Vector3.ZERO, 0.2); _throw(Vector3(where.x, top(where), where.z), 6 + int(10 * how), 1.6 + 2.5 * how, Vector3.ZERO, 1.3)
