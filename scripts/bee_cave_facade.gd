extends RefCounted
class_name BeeCaveFacade
## The warm stone inside the bee cave, for whatever's built of it (valley.gd, bee_queen_court.gd). The mouth itself is world/bog_cave.gd.

static var _inner_stone: ShaderMaterial


static func stone_material() -> ShaderMaterial:
	if _inner_stone:
		return _inner_stone
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 stone_at;
void vertex() { stone_at = VERTEX; }
float grain3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 taps = vec4(dot(i, vec3(127.1, 311.7, 73.6)));
	taps += vec4(0.0, 127.1, 311.7, 438.8);
	vec4 lo = fract(sin(taps) * 43758.5453);
	vec4 hi = fract(sin(taps + 73.6) * 43758.5453);
	vec4 v = mix(lo, hi, f.z);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}
void fragment() {
	vec3 p = stone_at;
	float rockgrain = grain3(p * 2.8) * 0.22 + grain3(p * 7.2) * 0.13 + grain3(p * 0.46) * 0.33;
	float height_bands = p.y * 0.72 + p.x * 0.16 + (grain3(p * 0.30) - 0.5) * 1.24;
	float seamline = pow(1.0 - abs(sin(height_bands * 3.14)), 3.4) * 0.28;
	float grain = clamp(0.32 + rockgrain - seamline, 0.0, 1.0);
	vec3 slate = vec3(0.185, 0.165, 0.149);
	vec3 warm_shelf = vec3(0.56, 0.49, 0.39);
	vec3 shale = mix(slate, warm_shelf, grain);
	float lichen = smoothstep(0.65, 0.83, grain3(p * 0.54)) * 0.32;
	ALBEDO = mix(shale, vec3(0.32, 0.28, 0.21), lichen);
	ROUGHNESS = mix(0.97, 0.76, grain);
}
"""
	_inner_stone = ShaderMaterial.new()
	_inner_stone.shader = sh
	return _inner_stone
