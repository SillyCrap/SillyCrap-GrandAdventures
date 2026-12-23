extends RefCounted
## Queen chamber's turtle is the old painted character, not a prop rock.
## Reuse its UV art and normal/roughness maps, and layer wear only on the mesh.
## Invoke before mounting the court/textiles; no transforms or descendants are added.

const BREATH_RATE := 0.31 # radians/sec: ~20 s per breath; amplitudes stay owned by Valley
const ROLL_RATE := 0.18
const PITCH_RATE := 0.14

const DETAIL_NORMALS := [
	"res://assets/models/props/turtle_detail_normal.png",
	"res://assets/models/props/turtle_ultra_normal.png",
]

const SURFACE_RESPONSE := "res://assets/models/props/turtle_surface_response.png"

static var _shader: Shader

static func apply_to(turtle: Node3D) -> void:
	_apply_recursive(turtle)
	preload("res://scripts/visual/sleeping_turtle_motion.gd").attach(turtle)


static func _apply_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		if instance.mesh != null and instance.material_override == null:
			for i in instance.mesh.get_surface_count():
				var original := instance.get_active_material(i) as BaseMaterial3D
				if original and original.albedo_texture:
					instance.set_surface_override_material(i, _weathered(original))
	for child in node.get_children():
		_apply_recursive(child)


static func _weathered(original: BaseMaterial3D) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	var result := ShaderMaterial.new()
	result.shader = _shader
	result.set_shader_parameter("painted_albedo", original.albedo_texture)
	result.set_shader_parameter("paint_multiplier", original.albedo_color)
	result.set_shader_parameter("base_roughness", original.roughness)
	GameGraphics.register_texture_detail(result, &"surface_response", null, PackedStringArray(["", SURFACE_RESPONSE]), SaveGame.get_setting("texture_detail"), &"surface_enabled")
	if original.normal_enabled and original.normal_texture:
		GameGraphics.register_texture_detail(result, &"painted_normal", original.normal_texture, PackedStringArray(DETAIL_NORMALS), SaveGame.get_setting("texture_detail"))
		result.set_shader_parameter("normal_strength", original.normal_scale)
	if original.roughness_texture:
		result.set_shader_parameter("painted_roughness", original.roughness_texture)
		var channel := Vector4.ZERO
		match original.roughness_texture_channel:
			BaseMaterial3D.TEXTURE_CHANNEL_RED: channel.x = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_GREEN: channel.y = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_BLUE: channel.z = 1.0
			BaseMaterial3D.TEXTURE_CHANNEL_ALPHA: channel.w = 1.0
			_: channel = Vector4(0.3333, 0.3333, 0.3333, 0.0)
		result.set_shader_parameter("roughness_channel", channel)
	return result


const SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D painted_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D painted_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D painted_roughness : hint_default_white, filter_linear_mipmap_anisotropic;
// Optional Ultra-only linear atlas: shell, cloth, bindings, signed finish variation.
uniform sampler2D surface_response : hint_default_black, filter_linear_mipmap_anisotropic;
uniform bool surface_enabled = false;
uniform vec4 paint_multiplier : source_color = vec4(1.0);
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float base_roughness = 0.94;
uniform float normal_strength = 0.0;
varying vec3 old_hide;

float patina_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.19,0.13,0.23));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float age_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(
		mix(mix(patina_hash(i),patina_hash(i+vec3(1,0,0)),f.x),
			mix(patina_hash(i+vec3(0,1,0)),patina_hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(patina_hash(i+vec3(0,0,1)),patina_hash(i+vec3(1,0,1)),f.x),
			mix(patina_hash(i+vec3(0,1,1)),patina_hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	old_hide = VERTEX;  // object-space so the stone grain rides with every breath
}
void fragment() {
	vec3 baked = texture(painted_albedo, UV).rgb * paint_multiplier.rgb;
	vec3 soft_rgb = sqrt(max(vec3(0.0), baked));
	float high = max(soft_rgb.r,max(soft_rgb.g,soft_rgb.b));
	float low = min(soft_rgb.r,min(soft_rgb.g,soft_rgb.b));
	// Blue/green and brick-red cloth retain their painted color. Ochre hide,
	// bones and shell can take lichen and erosion without dulling the patchwork.
	float chroma = (high-low) / max(0.18,high);
	float gold = smoothstep(0.04,0.18,soft_rgb.r-soft_rgb.b)
		* smoothstep(-0.02,0.10,soft_rgb.g-soft_rgb.b)
		* (1.0-smoothstep(0.08,0.23,soft_rgb.r-soft_rgb.g));
	float natural = clamp(1.0-smoothstep(0.08,0.44,chroma)+gold*0.44,0.16,1.0);
	vec3 p = old_hide;
	float broad = age_noise(p * vec3(5.4,6.8,5.2));
	float pitted = age_noise(p * vec3(32.0,34.0,29.0));
	float coarse = age_noise(p * vec3(11.0,16.0,9.5));
	float belly = 1.0-smoothstep(0.55,0.95,length(p.xz*vec2(1.05,0.87)));
	float rim = smoothstep(0.18,0.45,length(p.xz*vec2(1.0,0.82)));
	float shell = belly * smoothstep(0.23,0.45,p.y);
	// Soft curved grain. The thin bands stop and restart in the native texture
	// like exposed growth rings, rather than drawing stripes across the face.
	float contour = p.y*14.0 + length(p.xz*vec2(0.87,0.70))*8.2 + broad*1.2;
	float groove = 1.0-smoothstep(0.015,max(0.09,fwidth(contour)*1.4),abs(fract(contour)-0.50));
	groove *= smoothstep(0.34,0.72,coarse) * shell * natural;
	float chips = smoothstep(0.65,0.79,pitted*0.69 + coarse*0.31) * (0.28+shell*0.72) * natural;
	float low_rim = (1.0-smoothstep(0.24,0.55,p.y)) * rim;
	float verdigris = smoothstep(0.50,0.73,broad*0.63+coarse*0.37) * natural * (0.23+low_rim*0.58);
	float mineral_light = smoothstep(0.38,0.85,broad) * natural * (0.60+shell*0.28);
	float luma = dot(baked,vec3(0.2126,0.7152,0.0722));
	vec3 old_pigment = mix(baked, vec3(luma)*vec3(1.04,0.99,0.83),0.20*natural);
	old_pigment *= mix(0.88,1.14,broad*0.86 + pitted*0.14) - groove*0.24;
	old_pigment = mix(old_pigment,vec3(0.23,0.22,0.16),mineral_light*0.16+chips*0.19);
	old_pigment = mix(old_pigment,vec3(0.086,0.115,0.061),verdigris*0.33);
	ALBEDO = mix(baked,old_pigment,0.92);
	float rough = dot(texture(painted_roughness, UV),roughness_channel) * base_roughness;
	ROUGHNESS = clamp(mix(rough,0.86,0.23+natural*0.58)-low_rim*0.16+chips*0.07,0.33,0.97);
	SPECULAR = mix(0.40,0.31,natural) + low_rim*0.07;
	if (surface_enabled) {
		vec4 authored = texture(surface_response, UV);
		// Fade by texture footprint so mipmapped distant cloth keeps its original read.
		float footprints = max(length(dFdx(UV)), length(dFdy(UV))) * float(textureSize(surface_response, 0).x);
		float near_finish = 1.0 - smoothstep(1.55, 4.75, footprints);
		vec3 kind = authored.rgb * near_finish;
		float coverage = clamp(kind.r + kind.g + kind.b, 0.0, 1.0);
		if (coverage > 0.0001) {
			float grain = (authored.a - 0.5) * 2.0;
			vec3 scute = mix(ALBEDO, baked, 0.62) * vec3(1.04, 1.045, 1.055);
			scute *= 1.0 + grain * 0.10;
			vec3 yarn = mix(ALBEDO, baked, 0.78);
			float yarn_value = dot(yarn, vec3(0.2126,0.7152,0.0722));
			yarn = mix(vec3(yarn_value), yarn, 1.11) * (1.0 + grain * 0.16);
			vec3 binding = mix(ALBEDO, baked, 0.48) * vec3(1.045, 1.01, 0.955);
			binding *= 1.0 + grain * 0.12;
			ALBEDO = ALBEDO * (1.0 - coverage) + kind.r * scute + kind.g * yarn + kind.b * binding;
			float satin = clamp(0.515 + grain * 0.16 + chips * 0.11, 0.40, 0.67);
			float wool = clamp(0.91 + grain * 0.11, 0.82, 0.98);
			float hide_binding = clamp(0.67 + grain * 0.13, 0.55, 0.82);
			ROUGHNESS = ROUGHNESS * (1.0 - coverage) + kind.r * satin + kind.g * wool + kind.b * hide_binding;
			SPECULAR = SPECULAR * (1.0 - coverage) + kind.r * 0.445 + kind.g * 0.24 + kind.b * 0.34;
		}
	}
	NORMAL_MAP = texture(painted_normal, UV).xyz;
	NORMAL_MAP_DEPTH = normal_strength * (1.28+natural*0.35);
}
"""
