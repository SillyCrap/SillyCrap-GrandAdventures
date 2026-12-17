extends RefCounted
class_name BogAtmosphere
## Shared visual-only honey and low mist. No effect on sticky depth, crossings or weather.

const POOL_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
instance uniform float seed = 0.0;
varying vec2 ground_xy;
varying float bank;
varying float basin;
float swell(vec2 p, float time) {
	float a = sin(p.x * 1.12 + p.y * 0.87 + sin(p.y * 0.57 - time * 0.11) * 0.67 - time * 0.17);
	float b = cos(p.x * 0.53 - p.y * 1.16 + sin(p.x * 0.58 + time * 0.15) * 0.53 + time * 0.13);
	return a * 0.51 + b * 0.38 + a * b * 0.11;
}
void vertex() {
	ground_xy = VERTEX.xz;
	bank = COLOR.g;
	basin = COLOR.r;
	float h = swell(ground_xy + vec2(seed * 0.23), TIME);
	VERTEX.y += h * 0.048 * (1.0 - smoothstep(0.73, 1.0, bank));
}
void fragment() {
	vec2 p = ground_xy + vec2(seed * 0.23);
	float t = TIME;
	float h = swell(p,t);
	float sx = (swell(p + vec2(0.12, 0.0), t) - h) * 0.34;
	float sy = (swell(p + vec2(0.0, 0.12), t) - h) * 0.34;
	float calm_edge = 1.0 - smoothstep(0.72, 0.99, bank);
	vec3 perturb = (VIEW_MATRIX * vec4(-sx * calm_edge, 0.0, -sy * calm_edge, 0.0)).xyz;
	NORMAL = normalize(NORMAL + perturb);
	float thick = smoothstep(0.16, 0.88, basin + h * 0.16);
	float edge = smoothstep(0.78, 0.96, bank);
	float warm_fresnel = pow(1.0 - clamp(dot(VIEW, NORMAL),0.0,1.0), 3.8);
	// Copper and amber through the body, thin and warmer where it meets the moss.
	vec3 surface = mix(vec3(0.39, 0.138, 0.017), vec3(0.185, 0.039, 0.004), thick);
	surface *= 0.94 + h * 0.1;
	surface = mix(surface, vec3(0.49, 0.187, 0.024), edge * 0.43);
	float highlight = pow(max(h - 0.05, 0.0), 3.8) * 0.24 * calm_edge;
	ALBEDO = surface;
	EMISSION = vec3(0.66, 0.23, 0.037) * (highlight + warm_fresnel * 0.058);
	ROUGHNESS = mix(0.34, 0.23, thick) + (1.0 - warm_fresnel) * 0.04;
	SPECULAR = 0.39;
	CLEARCOAT = mix(0.16, 0.37, thick);
	CLEARCOAT_ROUGHNESS = 0.26;
}
"""

const BANK_MIST_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
instance uniform float seed = 0.0;
instance uniform float density = 0.1;
float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float billow(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}
void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0,1.0,0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),
		vec4(cross(right,up),0.0),MODEL_MATRIX[3]);
	VERTEX.x += 0.48 * sin(TIME*0.065 + seed);
	VERTEX.y += 0.065 * sin(TIME*0.093 + seed*1.7);
}
void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	vec2 p = (uv - vec2(0.5,0.43))*vec2(2.0,2.05);
	// A fully feathered footprint so the card never appears as a rectangle.
	float edge = (1.0-smoothstep(0.23,0.987,length(p))) * smoothstep(0.0,0.21,y)
		* (1.0-smoothstep(0.37,1.0,y));
	float t=TIME*0.054;
	vec2 n=uv*vec2(5.7,3.25)+vec2(seed-t,t*0.31);
	float n1=billow(n);
	float n2=billow(n*1.91+vec2(9.2,5.7)-vec2(0.03,0.014)*TIME);
	float ribbons=smoothstep(0.28,0.90,n1*0.72+n2*0.28);
	float dist=-VERTEX.z;
	float fade=smoothstep(2.4,6.0,dist)*(1.0-smoothstep(57.0,106.0,dist));
	ALBEDO=mix(vec3(0.63,0.70,0.63),vec3(0.84,0.85,0.73),ribbons);
	ALPHA=edge*fade*density*(0.25+ribbons*0.75);
}
"""

static var _pool_finish: ShaderMaterial
static var _mist_finish: ShaderMaterial


static func pool_material() -> ShaderMaterial:
	if _pool_finish == null:
		_pool_finish = _material(POOL_SHADER)
	return _pool_finish


static func add_bank_mist(parent: Node3D, origin: Vector2, radius: float, y: float, key: int) -> void:
	if _mist_finish == null:
		_mist_finish = _material(BANK_MIST_SHADER)
	# Three separated thin banks per basin, below the eye line even at deck crossings.
	# Mesh extent changes per bank; there are no collision nodes or additional lights.
	for i in 3:
		var angle := key * 1.37 + float(i) * 2.094
		var at := origin + Vector2(cos(angle), sin(angle)) * radius * (0.62 + i * 0.065)
		var plume := MeshInstance3D.new()
		plume.name = "LowBogMist_%d_%d" % [key, i]
		var sheet := QuadMesh.new()
		sheet.size = Vector2(radius * (1.07 + i * 0.14), 1.22 + i * 0.17)
		plume.mesh = sheet
		plume.material_override = _mist_finish
		plume.position = Vector3(at.x, y + 0.35 + i * 0.13, at.y)
		plume.extra_cull_margin = radius + 0.75
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.set_instance_shader_parameter("seed", float(key) * 1.92 + i * 2.8)
		plume.set_instance_shader_parameter("density", 0.14 + 0.019 * i)
		parent.add_child(plume)


static func _material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat
