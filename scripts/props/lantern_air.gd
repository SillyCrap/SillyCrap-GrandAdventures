extends MultiMeshInstance3D
## Reuse one draw per camera instead of another particle emitter or light on
## every post. Each of the three nearest anchors has a smoothly fading slot.

const FX = preload("res://scripts/props/lantern_air.gdshader")
const ANCHORS := &"lantern_air_anchors"
const SLOTS := 3
const PER := 11
const START_RADIUS := 20.0
const STOP_RADIUS := 23.0
const PRIVATE_MASK := (1 << 10) | (1 << 11) | (1 << 12) | (1 << 13) | (1 << 14)
var _slots: Array[Node3D] = [null, null, null]
var _strength := PackedFloat32Array([0.0, 0.0, 0.0])
var _centers := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _rank: Array[Node3D] = []
var _until_scan := 0.0
var _mat: ShaderMaterial
var _snow := 0.0
var _wind := Vector3.ZERO
var _last_eye := Vector3.INF


static func private_layer(prefix: String) -> int:
	return 1 << (10 + clampi(prefix.get_slice("_", 0).trim_prefix("p").to_int() - 1, 0, 4))


static func tag(anchor: Node3D, warmth: float) -> void:
	anchor.set_meta(&"lantern_air_warmth", warmth)
	anchor.add_to_group(ANCHORS)


func build(layer: int) -> MultiMeshInstance3D:
	name = "LanternAir"
	layers = layer
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-32, -32, -32), Vector3(64, 64, 64))
	var particles := MultiMesh.new()
	particles.transform_format = MultiMesh.TRANSFORM_3D
	particles.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	particles.mesh = quad
	particles.instance_count = SLOTS * PER
	for i in particles.instance_count:
		particles.set_instance_transform(i, Transform3D.IDENTITY)
		var seed_ := fposmod(float(i) * 0.618034 + 0.17, 1.0)
		particles.set_instance_custom_data(i, Color(floorf(float(i) / float(PER)) * 0.5,
			seed_, fposmod(float(i) * 0.381966 + 0.23, 1.0), 0.0))
	multimesh = particles
	_mat = ShaderMaterial.new()
	_mat.shader = FX
	material_override = _mat
	visible = false
	return self


func tick(dt: float, eye: Vector3, feet: Vector3, amount: float, breeze: Vector3) -> void:
	_until_scan -= dt
	if _until_scan <= 0.0 or _last_eye.distance_squared_to(eye) > 18.0:
		_find_anchors(eye, feet)
		_last_eye = eye
		_until_scan = 0.42
	var ease := 1.0 - exp(-dt * 5.4)
	_snow = lerpf(_snow, clampf(amount, 0.0, 1.0), ease)
	_wind = _wind.lerp(breeze.limit_length(6.0), ease)
	var uniforms := PackedVector4Array()
	for i in SLOTS:
		var node := _slots[i]
		var keep := is_instance_valid(node) and node in _rank and node.is_visible_in_tree()
		if not keep and _strength[i] < 0.034:
			_slots[i] = null
			for candidate in _rank:
				if not candidate in _slots:
					_slots[i] = candidate
					break
			node = _slots[i]
			keep = is_instance_valid(node)
		var weight := 0.0
		if keep:
			_centers[i] = node.global_position
			var near := minf(eye.distance_to(_centers[i]), feet.distance_to(_centers[i]))
			weight = (1.0 - smoothstep(12.0, STOP_RADIUS, near)) * float(node.get_meta(&"lantern_air_warmth", 0.65))
		_strength[i] = lerpf(_strength[i], weight, ease)
		var pos := _centers[i]
		uniforms.append(Vector4(pos.x, pos.y, pos.z, _strength[i] * lerpf(0.41, 0.88, _snow)))
	visible = _strength[0] + _strength[1] + _strength[2] > 0.027
	if visible:
		_mat.set_shader_parameter(&"amber_pools", uniforms)
		_mat.set_shader_parameter(&"drift", _wind)
		_mat.set_shader_parameter(&"snow_weight", _snow)


func _find_anchors(eye: Vector3, feet: Vector3) -> void:
	_rank.clear()
	var scores: Array[float] = []
	for n in get_tree().get_nodes_in_group(ANCHORS):
		var anchor := n as Node3D
		if not is_instance_valid(anchor) or not anchor.is_visible_in_tree():
			continue
		var at := anchor.global_position
		var d := minf(eye.distance_squared_to(at), feet.distance_squared_to(at))
		if d > START_RADIUS * START_RADIUS and (anchor not in _slots or d > STOP_RADIUS * STOP_RADIUS):
			continue
		# Prefer one we're already showing unless another is clearly closer.
		var score := d * (0.77 if anchor in _slots else 1.0)
		var index := 0
		while index < scores.size() and scores[index] <= score:
			index += 1
		if index < SLOTS:
			_rank.insert(index, anchor)
			scores.insert(index, score)
			if _rank.size() > SLOTS:
				_rank.pop_back()
				scores.pop_back()
