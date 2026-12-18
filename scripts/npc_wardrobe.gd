extends RefCounted
## Small town wardrobe, not an actor generator. Profiles refer only to swatches
## on the inspected original glTF atlas. Unrecognized models keep every pixel.

const CLOTH_PROFILES := {"ratkid": 1, "ram": 2, "walter": 3, "walter_mini": 3, "rat": 4, "gomez": 4, "belton": 4}
# Four shared looks per source material. Role only salts the stable pick, it
# cannot multiply resources. The lowest black and bright fur remain unchanged.
const TONES := [Color("#4f7770"),Color("#a57243"),Color("#626985"),Color("#975344")]
const SHADOW_TONES := [-0.13, -0.05, 0.085, 0.14]
const OUTFIT := """
shader_type spatial;
render_mode diffuse_toon,specular_toon;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D matte : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 original : source_color = vec4(1.0);
uniform vec4 cloth_ink : source_color = vec4(0.27,0.37,0.29,1.0);
uniform int profile = 0;
uniform float shadow_grade = 0.0;
uniform bool has_relief = false;
uniform bool has_matte = false;
uniform int matte_channel = 0;
uniform float original_roughness = 1.0;
uniform float original_metallic = 0.0;
uniform float original_specular = 0.50;
uniform float relief_strength = 1.0;
uniform float original_rim = 0.35;
uniform float original_rim_tint = 0.6;

void fragment() {
	vec3 art=texture(paint,UV).rgb;
	vec3 s=OUTPUT_IS_SRGB?art:pow(max(art,vec3(0.00001)),vec3(0.4545));
	vec3 lin=OUTPUT_IS_SRGB?pow(max(art,vec3(0.00001)),vec3(2.2)):art;
	float mask=0.0;
	if(profile==1) {
		// Rat kid: only green wool panels. Pink skin, eyes and tan straps do not qualify.
		mask=smoothstep(0.075,0.160,s.g-s.r)*smoothstep(0.034,0.093,s.g-s.b)
			*smoothstep(0.19,0.30,s.g)*(1.0-smoothstep(0.76,0.93,s.g));
	} else if(profile==2) {
		// Ram: the saturated red shawl, excluding its tan horns and cream wool.
		mask=smoothstep(0.080,0.150,s.r-s.g)*smoothstep(0.057,0.125,s.r-s.b)
			*(1.0-smoothstep(0.28,0.39,s.g))*smoothstep(0.22,0.31,s.r);
	} else if(profile==3) {
		// Penguin: crimson scarf, never the blue-black feathers or amber beak.
		mask=smoothstep(0.21,0.35,s.r-s.g)*smoothstep(0.19,0.26,s.r-s.b)
			*(1.0-smoothstep(0.28,0.40,s.g))*smoothstep(0.28,0.46,s.r);
	}
	float value=dot(lin,vec3(0.31,0.48,0.21));
	float shade=0.37+value*2.9;
	float contrast=0.86+clamp((s.r+s.g+s.b)*0.43,0.0,0.20);
	float fabric_shade=OUTPUT_IS_SRGB?pow(shade*contrast,0.4545):(shade*contrast);
	vec3 cloth=cloth_ink.rgb*fabric_shade;
	vec3 albedo=mix(art,cloth,mask*0.86);
	// Change the low midtones on the source artwork, never scene lighting.
	// Leave black ink/pupils, pale fur, and bright colors alone.
	float neutral=1.0-smoothstep(0.12,0.34,max(max(s.r,s.g),s.b)-min(min(s.r,s.g),s.b));
	float shadows=smoothstep(0.014,0.09,value)*(1.0-smoothstep(0.22,0.47,value))*neutral;
	albedo*=1.0+shadow_grade*shadows;
	ALBEDO=albedo*original.rgb;
	ROUGHNESS=original_roughness;
	if(has_matte) {
		vec4 m=texture(matte,UV);
		float ch=matte_channel==1?m.g:(matte_channel==2?m.b:(matte_channel==3?m.a:(matte_channel==4?dot(m.rgb,vec3(0.333333)):m.r)));
		ROUGHNESS*=ch;
	}
	if(has_relief) {
		NORMAL_MAP=texture(relief,UV).rgb;
		NORMAL_MAP_DEPTH=relief_strength;
	}
	METALLIC=original_metallic;
	SPECULAR=original_specular;
	RIM=original_rim;
	RIM_TINT=original_rim_tint;
}
"""
static var _shader: Shader
static var _looks := {}


static func apply(model: Node3D, def: Dictionary) -> void:
	if not is_instance_valid(model):
		return
	var art: String = def.get("model","")
	var role: String = def.get("role","")
	var seed := absi(hash(String(def.get("name","")) + ":" + art + ":" + role + ":costume"))
	var pick := posmod(seed,TONES.size())
	var profile: int = CLOTH_PROFILES.get(art,0)
	if profile > 0:
		_recolor(model,profile,pick,TONES[pick])


static func _recolor(model: Node3D, profile: int, pick: int, tone: Color) -> void:
	var parts := model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D:
		parts.push_front(model)
	for mesh: MeshInstance3D in parts:
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(i) as BaseMaterial3D
			if source == null or source.albedo_texture == null or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var atlas := source.albedo_texture.resource_path
			if atlas.is_empty():
				continue # No variants for unverified/generated textures or stand-ins.
			var key := "%s:%d:%d" % [atlas,profile,pick]
			if not _looks.has(key):
				_looks[key] = _cloth_material(source,profile,tone,pick)
			mesh.set_surface_override_material(i,_looks[key])


static func _cloth_material(source: BaseMaterial3D, profile: int, tone: Color, pick: int) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = OUTFIT
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.next_pass = source.next_pass
	m.set_shader_parameter("paint",source.albedo_texture)
	m.set_shader_parameter("original",source.albedo_color)
	m.set_shader_parameter("cloth_ink",tone)
	m.set_shader_parameter("profile",profile)
	m.set_shader_parameter("shadow_grade",SHADOW_TONES[pick])
	m.set_shader_parameter("original_roughness",source.roughness)
	m.set_shader_parameter("original_metallic",source.metallic)
	m.set_shader_parameter("original_specular",source.metallic_specular)
	m.set_shader_parameter("original_rim",source.rim if source.rim_enabled else 0.0)
	m.set_shader_parameter("original_rim_tint",source.rim_tint)
	if source.normal_enabled and source.normal_texture != null:
		m.set_shader_parameter("has_relief",true)
		m.set_shader_parameter("relief",source.normal_texture)
		m.set_shader_parameter("relief_strength",source.normal_scale)
	if source.roughness_texture != null:
		m.set_shader_parameter("has_matte",true)
		m.set_shader_parameter("matte",source.roughness_texture)
		m.set_shader_parameter("matte_channel",int(source.roughness_texture_channel))
	return m
