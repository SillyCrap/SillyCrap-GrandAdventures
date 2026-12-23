extends Node3D
## What makes ivy hang, instead of standing there: every strand's a rope of four pieces with its own weight. Walk into a curtain of it and it's
## carried along, slides off you to either side, and swings back when you're through, dragging its neighbours a little. The wind, and the
## leaves' own flutter, are the shader's (shaders/ivy.gdshader). Nothing's worked out while nobody's touching it and it's hanging still.
##   IvyLife.on(ivy, strands)      strands: [[where it leaves the rock (from the ivy's own middle), how long], ...]   (props/ivy.gd does this)
##   shove(where, how hard)        a punch, a blast, a dolphin going by

const MOST := 56                              # the shader's STRANDS
const PULL := 15.0                            # gravity, a bit brisker than the real one: it reads better
const BITS := preload("res://scripts/effects/bits.gd")

var strands := []
var _mats: Array[ShaderMaterial] = []
var _p := []                                  # each strand's four joints, in the world's metres; empty while it hangs still
var _v := []
var _calm := PackedFloat32Array()             # (how long since anybody touched it)
var _knots := PackedVector4Array()
var _box := AABB()
var _awake := 0
var _hush := 0.0
var touched := 0                              # (for the tests)


static func on(ivy: Node3D, those: Array) -> Node3D:
	var me = new(); me.name = "Life"; me.strands = those.slice(0, MOST); ivy.add_child(me); return me


func _ready() -> void:
	_knots.resize(MOST * 4); var near: MeshInstance3D = get_parent().get_node("Near"); near.extra_cull_margin = 2.5
	for i in near.mesh.get_surface_count():
		var m = near.mesh.surface_get_material(i)
		if m is ShaderMaterial and m.shader.resource_path.ends_with("building.gdshader"):
			var mine: ShaderMaterial = m.duplicate(); mine.shader = load("res://shaders/ivy.gdshader"); mine.set_shader_parameter("knots", _knots); near.set_surface_override_material(i, mine); _mats.append(mine)
	for i in strands.size():
		_calm.append(0.0); _p.append(PackedVector3Array()); _v.append(PackedVector3Array()); var top: Vector3 = to_global(strands[i][0]); var its := AABB(top - Vector3(0, strands[i][1], 0), Vector3(0, strands[i][1], 0)); _box = its if i == 0 else _box.merge(its)
	_box = _box.grow(1.6); set_physics_process(not strands.is_empty())


func _rest(i: int, k: int) -> Vector3: return to_global(strands[i][0]) + Vector3.DOWN * (strands[i][1] * (k + 1) * 0.25)


func _wake(i: int) -> void:
	if not _p[i].is_empty(): return
	var p := PackedVector3Array(); var v := PackedVector3Array()
	for k in 4: p.append(_rest(i, k)); v.append(Vector3.ZERO)
	_p[i] = p; _v[i] = v; _awake += 1


func shove(where: Vector3, how: Vector3, reach := 1.4) -> void:
	for i in strands.size():
		var top: Vector3 = to_global(strands[i][0])
		if Vector2(top.x - where.x, top.z - where.z).length() > reach: continue
		_wake(i); _calm[i] = 0.0; var v: PackedVector3Array = _v[i]
		for k in 4: v[k] += how * (k + 1) * 0.25 * exp(-pow((_p[i][k].y - where.y) / 1.6, 2.0))
		_v[i] = v


func _physics_process(dt: float) -> void:
	var who := []; _hush -= dt
	for g in [&"pet", &"folk"]:
		for p in get_tree().get_nodes_in_group(g):
			if p is CharacterBody3D and p.visible and _box.has_point(p.global_position + Vector3.UP * 0.3): who.append(p)
	if who.is_empty() and _awake == 0: return
	dt = minf(dt, 1.0 / 40.0)
	for p in who: _push(p, dt)
	if _awake == 0: return
	for i in strands.size():
		if _p[i].is_empty(): continue
		_swing(i, dt)
	for m in _mats: m.set_shader_parameter("knots", _knots)


## Somebody's in among it: whatever part of a strand is inside them goes to the outside, a bit forward and mostly off to one side.
func _push(p: CharacterBody3D, _dt: float) -> void:
	var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var wide := clampf(tall * 0.50 + 0.08, 0.42, 1.15); var at := p.global_position; var go := Vector2(p.velocity.x, p.velocity.z); var fast := go.length(); var ahead := go / maxf(fast, 0.01); var fresh := 0
	for i in strands.size():
		var top: Vector3 = to_global(strands[i][0])
		if absf(top.x - at.x) > 2.8 or absf(top.z - at.z) > 2.8: continue
		var asleep: bool = _p[i].is_empty(); var hit := false; var bit: float = strands[i][1] * 0.25
		for k in range(3, -1, -1):
			var q: Vector3 = _rest(i, k) if asleep and not hit else _p[i][k]
			if q.y > at.y + tall + 0.12 + bit * 0.4 or q.y < at.y - 0.4: continue
			var off := Vector2(q.x - at.x, q.z - at.z); var far := off.length()
			if far >= wide: continue
			_wake(i); _calm[i] = 0.0; hit = true; var side := Vector2(-ahead.y, ahead.x); side *= 1.0 if off.dot(side) + 0.04 * (i % 3 - 1) >= 0.0 else -1.0
			var way := (off / maxf(far, 0.03) + side * minf(fast * 0.5, 1.6) + ahead * minf(fast * 0.08, 0.4)).normalized(); var deep := wide - far
			var j: PackedVector3Array = _p[i]; j[k] += Vector3(way.x, 0, way.y) * minf(deep, 0.20); _p[i] = j
			var v: PackedVector3Array = _v[i]; var along := Vector3(go.x, 0, go.y) * 0.80 + Vector3(way.x, 0, way.y) * (0.7 + fast * 0.45) + Vector3.UP * fast * 0.12; v[k] = v[k].lerp(along, 0.5); _v[i] = v
		if hit and asleep: fresh += 1
	if fresh > 0 and fast > 0.6: _rustle(at + Vector3.UP * tall * 0.8, fast, ahead)


func _swing(i: int, dt: float) -> void:
	var p: PackedVector3Array = _p[i]; var v: PackedVector3Array = _v[i]; var bit: float = strands[i][1] * 0.25; var top: Vector3 = to_global(strands[i][0]); var last := top; var most := 0.0
	var beside := Vector3.ZERO; var n := 0                                                           # (tangled up with the ones next to it)
	for j in [i - 1, i + 1]:
		if j >= 0 and j < strands.size() and not _p[j].is_empty() and strands[j][0].distance_to(strands[i][0]) < 0.6: beside += _p[j][3] - _rest(j, 3); n += 1
	_calm[i] += dt; var slow := 1.0 - minf(lerpf(0.22, 2.6, smoothstep(3.0, 10.0, _calm[i])) * dt, 0.5); var was := p.duplicate()
	for k in 4:
		v[k] += Vector3.DOWN * PULL * dt; if n > 0: v[k] += (beside / n - (p[k] - _rest(i, k))) * 2.6 * (k + 1) * 0.25 * dt
		v[k] *= slow; p[k] += v[k] * dt
	for turn in 3:                                                                                    # (each piece keeps its length; the end's light, so it does most of the giving)
		last = top
		for k in 4:
			var line := p[k] - last; var long := maxf(line.length(), 0.001); var by := line * ((long - bit) / long)
			if k == 0: p[k] -= by
			else: p[k] -= by * 0.62; p[k - 1] += by * 0.38
			last = p[k]
	last = top
	for k in 4: var line := p[k] - last; p[k] = last + line * (bit / maxf(line.length(), 0.001)); last = p[k]; v[k] = (p[k] - was[k]) / dt
	for k in 4:
		var off := p[k] - _rest(i, k); _knots[i * 4 + k] = Vector4(off.x, off.y, off.z, 0.0); most = maxf(most, maxf(off.length() * 3.0, v[k].length()))
		if off.length() > 0.02 and not v[k].is_finite(): most = INF
	if most < 0.05 or is_inf(most):
		_p[i] = PackedVector3Array(); _v[i] = PackedVector3Array(); _awake -= 1
		for k in 4: _knots[i * 4 + k] = Vector4.ZERO
		return
	_p[i] = p; _v[i] = v


func _rustle(at: Vector3, fast: float, ahead: Vector2) -> void:
	touched += 1
	if _hush > 0.0: return
	_hush = randf_range(0.16, 0.28); var sfx = get_node_or_null("/root/Sfx"); if sfx: sfx.play_stream(load("res://scripts/synth.gd").rustle(randi() % 4), at, -17.0 + minf(fast, 6.5) * 1.1, randf_range(0.88, 1.15), "SFX", 26.0, 4.0)
	BITS.of(self).burst(at, "leaf", [Color("2f4b26"), Color("56803c"), Color("8a9440")].pick_random(), 2 + int(fast * 0.4), Vector3(ahead.x, 0.5, ahead.y), Vector3(0.4, 0.3, 0.4), 1.3)
