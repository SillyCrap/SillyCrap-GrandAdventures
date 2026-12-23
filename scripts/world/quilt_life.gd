extends MeshInstance3D
## The Queen's quilt gives: it's down where somebody stands on it, puffs up round them, and comes back slowly; land on it and a wave goes out through the stuffing. (shaders/quilt.gdshader does the bending.)
const MANY := 12
var _who := []; var _at: Array[Vector4] = []; var _wave: Array[Vector4] = []; var _air := {}; var _look := 0.0; var _near := []; var _still := false


func _ready() -> void:
	for i in MANY: _who.append(null); _at.append(Vector4.ZERO); _wave.append(Vector4(0, 0, 9, 0))


func _process(dt: float) -> void:
	_look -= dt; var middle := global_transform * mesh.get_aabb().get_center()
	if _look <= 0.0:
		_look = 0.4; _near = (get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk")).filter(func(p): return p is CharacterBody3D and p.global_position.distance_squared_to(middle) < 196.0)
		for k in _air.keys(): if not is_instance_valid(k): _air.erase(k)
	var busy := false; var back := global_transform.affine_inverse()
	for p in _near:
		if not is_instance_valid(p): continue
		var at: Vector3 = back * p.global_position; var down: bool = p.is_on_floor(); var fell: float = _air.get(p, 0.0); _air[p] = 0.0 if down else maxf(fell, -p.velocity.y); var i := _who.find(p)
		if down and fell > 5.0: _ring(at, clampf(fell / 14.0, 0.3, 1.0))
		if not down: continue
		if i >= 0 and Vector2(_at[i].x - at.x, _at[i].y - at.z).length() > 0.32: _who[i] = null; i = -1              # (it's moved on: that one fills up by itself)
		if i < 0:
			i = 0
			for k in MANY: if _who[k] == null and (_who[i] != null or _at[k].z < _at[i].z): i = k
			_who[i] = p; _at[i] = Vector4(at.x, at.z, 0.0, at.y)
		_at[i].z = lerpf(_at[i].z, clampf(0.6 + 0.25 * p.scale.x, 0.6, 1.2), 1.0 - exp(-dt * 14.0))
	for i in MANY:
		if _who[i] != null and (not is_instance_valid(_who[i]) or not _who[i].is_on_floor() or not _near.has(_who[i])): _who[i] = null
		if _who[i] == null: _at[i].z = maxf(0.0, _at[i].z * exp(-dt * 1.6) - dt * 0.02)
		_wave[i].z += dt; busy = busy or _at[i].z > 0.001 or _wave[i].z < 1.6
	if busy or not _still: material_override.set_shader_parameter("dents", _at); material_override.set_shader_parameter("waves", _wave)
	_still = not busy


func _ring(at: Vector3, hard: float) -> void:
	var o := 0
	for k in MANY: if _wave[k].z > _wave[o].z: o = k
	_wave[o] = Vector4(at.x, at.z, 0.0, hard)
