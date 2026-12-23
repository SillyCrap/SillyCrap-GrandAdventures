extends Node3D
## Cloth that's really cloth while you play: silk that hangs, slides off things and gets pushed about by whoever walks through it (a soft body; Jolt works it out).
##   LIVE.sheet(func(u, v): return Vector3(...), Vector2(wide, long), material, {"pinned": func(u, v): return v < 0.01, ...})      (u, v: 0..1 across and down it)
## Keep them few and small: about twenty points down the long side does. With nobody near there's only a still copy of how it last hung, which costs nothing.
## (A soft body that's been switched off comes back in the wrong place, so it isn't: it's thrown away, and a new one's hung up out of sight and shown once it hangs still.)
const FINE := preload("res://scripts/visual/how_fine.gd")
const NEAR := 34.0; const SETTLE := 1.3
const RESTS := 1 << 21                 # the layer of what's only there for cloth to lie on
var cloth: SoftBody3D; var still: MeshInstance3D
var _mesh: ArrayMesh; var _pins := PackedInt32Array(); var _uv := PackedVector2Array(); var _uv2 := PackedVector2Array(); var _index := PackedInt32Array(); var _o := {}; var _heavy := 0.3; var _look := 0.0; var _t := 0.0; var _up := 0.0


static func sheet(shape: Callable, size: Vector2, material: Material, o := {}) -> Node3D:
	var gap: float = o.get("gap", 0.13) * (1.5 if FINE.lite else 1.0); var nx := maxi(3, roundi(size.x / gap)); var ny := maxi(4, roundi(size.y / gap)); var v := PackedVector3Array(); var it = new(); it.name = o.get("name", "LiveCloth"); it._o = o; it._heavy = size.x * size.y * 0.35
	for j in ny + 1:
		for i in nx + 1:
			var a := float(i) / nx; var b := float(j) / ny; if o.has("pinned") and o.pinned.call(a, b): it._pins.append(v.size())
			v.append(shape.call(a, b)); var at := Vector2(a, b) * size; it._uv.append(at); it._uv2.append(Vector2(minf(minf(at.x, size.x - at.x), minf(at.y + (9.0 if o.has("pinned") else 0.0), size.y - at.y)), 0))
	for j in ny: for i in nx: var k := j * (nx + 1) + i; it._index.append_array(PackedInt32Array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]) if (i + j) % 2 else PackedInt32Array([k, k + 1, k + nx + 2, k, k + nx + 2, k + nx + 1]))
	it._mesh = it._skin(v); it.still = MeshInstance3D.new(); it.still.name = "Still"; it.still.mesh = it._mesh; it.still.material_override = material; it.add_child(it.still); return it


func _skin(v: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in v.size(): st.set_uv(_uv[k]); st.set_uv2(_uv2[k]); st.add_vertex(v[k])
	for k in _index: st.add_index(k)
	st.generate_normals(); return st.commit()


## Something for cloth to lie on: cloth sinks straight through anything that's solid from both sides, as the ground is. These [faces] are only solid from the front, and only for cloth.
## Give the sheet "on": [the bodies this stands in for].
static func rests(faces: PackedVector3Array) -> StaticBody3D:
	var body := StaticBody3D.new(); body.name = "ClothRests"; body.collision_layer = RESTS; body.collision_mask = 0; var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.set_faces(faces); shape.shape = solid; body.add_child(shape); return body


## Where its points are now, in the world.
func points() -> PackedVector3Array:
	var out := PackedVector3Array()
	if cloth: for k in _uv.size(): out.append(cloth.get_point_transform(k))
	else: for p in still.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: out.append(global_transform * p)
	return out


func _hang() -> void:
	cloth = SoftBody3D.new(); cloth.name = "Cloth"; cloth.mesh = _mesh; cloth.material_override = still.material_override; cloth.collision_layer = 0; cloth.collision_mask = _o.get("mask", 0xF); cloth.simulation_precision = _o.get("care", 6); cloth.total_mass = _heavy
	cloth.linear_stiffness = _o.get("stiff", 0.6); cloth.damping_coefficient = 0.02; cloth.drag_coefficient = 0.0; cloth.pressure_coefficient = 0.0; cloth.extra_cull_margin = 1.0; cloth.layers = still.layers; cloth.hide(); _up = 0.0
	if _o.has("on"):
		cloth.collision_mask |= RESTS; for body in _o.on: if is_instance_valid(body): cloth.add_collision_exception_with(body)
	for k in _pins: cloth.set_point_pinned(k, true)
	add_child(cloth)


func _take_down() -> void:
	if cloth.visible:
		var back := global_transform.affine_inverse(); var v := points()
		for k in v.size(): v[k] = back * v[k]
		still.mesh = _skin(v)
	still.show(); cloth.queue_free(); cloth = null


func _physics_process(dt: float) -> void:
	_look -= dt; _t += dt; _up += dt
	if _look <= 0.0:
		_look = 0.5; var near := false; for c in get_tree().get_nodes_in_group("player_cam"): near = near or c.global_position.distance_squared_to(global_position) < NEAR * NEAR
		if near and cloth == null: _hang()
		elif not near and cloth: _take_down()
	if cloth == null: return
	if _up > SETTLE and not cloth.visible: cloth.show(); still.hide()
	_trodden(dt)
	var breeze: float = _o.get("breeze", 0.0); if breeze > 0.0: cloth.apply_central_force(global_basis * Vector3(sin(_t * 0.9) * 0.4, 0, sin(_t * 1.3) + 0.5 * sin(_t * 2.9 + 1.0)) * breeze * _heavy)


## Whoever's standing on it takes it along: what's under their feet rucks up and goes the way they go. (A soft body only gets out of the way of a foot, it doesn't stick to one.)
var _was := PackedVector3Array()
func _trodden(dt: float) -> void:
	var on := []
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if p is CharacterBody3D and p.velocity.length_squared() > 0.3 and p.global_position.distance_squared_to(global_position) < 36.0: on.append(p)
	if on.is_empty(): _was.clear(); return
	var now := points(); var each := _heavy / now.size()
	if _was.size() == now.size():
		for k in now.size():
			for p in on:
				var off: Vector3 = now[k] - p.global_position; if off.x * off.x + off.z * off.z > 0.20 or absf(off.y) > 0.32: continue
				var lag: Vector3 = p.velocity * 0.6 + Vector3(0, 0.5, 0) - (now[k] - _was[k]) / dt; if not k in _pins: cloth.apply_impulse(k, lag.limit_length(6.0) * each * 3.0)
	_was = now
