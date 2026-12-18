extends RefCounted
## Opt-in screen sampling. On Off there is no screen-reading river shader
## anywhere in the draw list, not just a zero-strength screen texture tap.

static var _standard: Array[WeakRef] = []
static var _switches: Array[Dictionary] = []
static var _distorted_shaders: Dictionary = {}


static func track_glass(mat: BaseMaterial3D, enabled: bool) -> void:
	_standard = _standard.filter(func(entry: WeakRef) -> bool: return entry.get_ref() != null)
	_standard.append(weakref(mat))
	mat.refraction_enabled = enabled


static func track_river(mat: ShaderMaterial, enabled: bool) -> void:
	var plain := mat.shader
	var id := plain.code
	_switches = _switches.filter(func(entry: Dictionary) -> bool: return entry.material.get_ref() != null)
	var entry := {"material": weakref(mat), "plain": plain, "key": id}
	_switches.append(entry)
	_swap(entry, enabled)


static func apply(on: bool) -> void:
	_standard = _standard.filter(func(entry: WeakRef) -> bool: return entry.get_ref() != null)
	for ref: WeakRef in _standard:
		var mat := ref.get_ref() as BaseMaterial3D
		if mat:
			mat.refraction_enabled = on
	_switches = _switches.filter(func(entry: Dictionary) -> bool: return entry.material.get_ref() != null)
	for entry: Dictionary in _switches:
		_swap(entry, on)


static func _swap(entry: Dictionary, enabled: bool) -> void:
	var mat := entry.material.get_ref() as ShaderMaterial
	if not mat:
		return
	var desired: Shader = entry.plain
	if enabled:
		if not _distorted_shaders.has(entry.key):
			var shader := Shader.new()
			var code: String = desired.code
			code = code.replace("// OPTICS_UNIFORM", "uniform sampler2D river_scene : hint_screen_texture, filter_linear, repeat_disable;")
			code = code.replace("// OPTICS_LAYER", RIVER_DISTORTION)
			shader.code = code
			_distorted_shaders[entry.key] = shader
		desired = _distorted_shaders[entry.key]
	if mat.shader == desired:
		return
	# Keep authored and live controls, including the signed wheel/rock wake
	# coordinates. Camera state and per-instance parameters are untouched.
	var values := {}
	for param in mat.shader.get_shader_uniform_list():
		var key: StringName = param.name
		if key == &"river_scene":
			continue
		var value: Variant = mat.get_shader_parameter(key)
		if value != null:
			values[key] = value
	mat.shader = desired
	for key: StringName in values:
		mat.set_shader_parameter(key, values[key])


const RIVER_DISTORTION := """
	vec2 lens_margin = min(SCREEN_UV, vec2(1.0) - SCREEN_UV);
	float screen_safe = smoothstep(0.012, 0.062, min(lens_margin.x, lens_margin.y));
	// Transmit from the opaque bed chiefly along the shelf. Deep water,
	// backlit foam and the moving foam edge retain the ordinary shading.
	float transmit = max(shelf, 0.30 * calm) * edge * (1.0 - foam) * (1.0 - reflection * 0.70) * screen_safe;
	if (transmit > 0.012) {
		vec2 bend = wave_view.xy - NORMAL.xy;
		vec2 sample_at = clamp(SCREEN_UV + bend * 0.068 * transmit, vec2(0.004), vec2(0.996));
		vec3 background = textureLod(river_scene, sample_at, 0.0).rgb;
		vec3 filtered_bed = background * vec3(0.56, 0.88, 0.96) + color * 0.14;
		ALBEDO = mix(ALBEDO, filtered_bed, transmit * 0.52);
		ALPHA = mix(ALPHA, max(ALPHA, 0.77 * edge), transmit * 0.65);
	}
"""
