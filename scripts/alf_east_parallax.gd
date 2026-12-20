extends RefCounted
## Two photographed ridges beyond Alf’s deck, the cloud turtle and the river settlements.
## Preserve the playable farmer plateau and original valley silhouettes.
const ANCHOR := Vector3(194.0,0.0,-634.0)
const FORWARD := Vector3(.724,0,.690)
const GATE := Vector3(204.0,119.0,-624.0)
# name, depth, sideways, center height, width, warm aerial perspective
const LAYERS := [
	["FarIsolation",522.0,145.0,114.0,351.0,.48],
	["NearTeton",433.0,-121.0,121.0,300.0,.30],
]
const PHOTO_FILES := ["FarIsolation", "NearTeton"]
const DIR := "res://assets/scenery/alf_east_parallax/"


static func install(level: Node3D, load_images := true, preview_textures: Array[Texture2D] = [], stream_photos := false) -> Node3D:
	if not load_images or OS.has_feature("android") or OS.has_feature("ios"):
		return null
	if level.has_node("AlfEastSkylineParallax"):
		return level.get_node("AlfEastSkylineParallax") as Node3D
	var paths := PackedStringArray()
	for name_: String in PHOTO_FILES:
		paths.append(DIR + name_ + ".webp")
	stream_photos = stream_photos and preview_textures.is_empty()
	var textures := preview_textures.duplicate()
	if not stream_photos and textures.is_empty():
		for path: String in paths:
			if not ResourceLoader.exists(path):
				return null
			var texture := load(path) as Texture2D
			if not texture:
				return null
			textures.append(texture)
	if not stream_photos and textures.size() != LAYERS.size():
		return null
	var parent := Node3D.new()
	parent.name = "AlfEastSkylineParallax"
	level.add_child(parent)
	var forward := FORWARD.normalized()
	var side := forward.cross(Vector3.UP)
	var shader := Shader.new()
	shader.code = SHADE
	for i in LAYERS.size():
		var row: Array = LAYERS[i]
		var position := Vector3(ANCHOR.x,float(row[3]),ANCHOR.z) + forward*float(row[1]) + side*float(row[2])
		var card := MeshInstance3D.new()
		card.name = str(row[0])
		card.transform = Transform3D(Basis(side,Vector3.UP,-forward),position)
		var quad := QuadMesh.new()
		quad.size = Vector2(float(row[4]),float(row[4])*2.0/3.0)
		card.mesh = quad
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := ShaderMaterial.new()
		material.shader = shader
		material.render_priority = i
		if not stream_photos:
			material.set_shader_parameter("ridge_image", textures[i])
		material.set_shader_parameter("gate_center", GATE)
		material.set_shader_parameter("aerial_perspective", float(row[5]))
		material.set_shader_parameter("stone_fade", Vector2(.30,.56) if i == 0 else Vector2(.40,.74))
		material.set_shader_parameter("cloud_top", .43 if i == 0 else .52)
		material.set_shader_parameter("cloud_bottom", .69 if i == 0 else .84)
		card.material_override = material
		parent.add_child(card)
	if stream_photos:
		var manager = preload("res://scripts/photo_vista_residency.gd").for_level(level)
		var enter := Vector3(93.0, 56.0, 93.0)
		var keep := Vector3(120.0, 74.0, 120.0)
		if not manager or not manager.register(parent, paths, AABB(GATE - enter, enter*2.), AABB(GATE - keep, keep*2.)):
			parent.queue_free()
			return null
	return parent


const SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ridge_image : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 gate_center;
uniform float photo_residency = 1.;
uniform float aerial_perspective = .20;
uniform vec4 valley_fog : source_color = vec4(.58,.66,.76,1.);
uniform vec4 valley_sun : source_color = vec4(1.,.95,.91,1.);
uniform float valley_haze = 1.0;
uniform vec2 stone_fade = vec2(.40,.74);
uniform float cloud_top = .52;
uniform float cloud_bottom = .86;
float puff_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0 - 2.0*f);
	vec4 n = fract(sin(vec4(i.x + i.y*57., i.x + 1. + i.y*57.,
		i.x + (i.y+1.)*57., i.x + 1. + (i.y+1.)*57.))*43758.5453);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - gate_center;
	float gate = (1.-smoothstep(36.,66.,length(eye.xz))) *
		smoothstep(-19.,-9.,eye.y) * (1.-smoothstep(21.,40.,eye.y));
	// Any camera can diverge vertically or cross the farm, but a steep
	// sideways viewing angle should hand back to the original 3D massif.
	vec3 facing = normalize(-INV_VIEW_MATRIX[2].xyz);
	gate *= smoothstep(.31,.60,dot(facing,normalize(vec3(.724,0.,.690))));
	if (gate < .004) { discard; }
	vec2 uv = UV;
	vec4 ridge = texture(ridge_image,uv);
	float foot = smoothstep(.39, .80, uv.y);
	float edge = smoothstep(.012, .195, uv.x) * (1. - smoothstep(.80, .988, uv.x));
	// Remap the photo's bright snow and darkest gullies to the same
	// illumination/haze family as EasternValeVista. Preserve fine contrast.
	float luma = dot(ridge.rgb, vec3(.2126, .7152, .0722));
	float baked_warmth = smoothstep(.018,.21,ridge.r-ridge.b);
	float desaturate = clamp(.20 + aerial_perspective*.58 + baked_warmth*.42,0.,.88);
	vec3 stone = mix(ridge.rgb, vec3(luma), desaturate);
	vec3 air = mix(vec3(.295,.425,.57),valley_fog.rgb,.27);
	vec3 light = mix(vec3(.89,.94,1.),valley_sun.rgb,.24);
	float haze = clamp(aerial_perspective*valley_haze + foot*.30,0.,.84);
	vec3 mountain = mix(stone*light, air, haze);
	float mountain_a = ridge.a * (1. - smoothstep(stone_fade.x, stone_fade.y, uv.y));
	// A bank of low, soft-edged cloud lies in front of the range's cropped
	// foot. Bake no sky into the photo and add no draw calls or world fog.
	vec2 cloud_uv = vec2(uv.x*6.1 + TIME*.025 + aerial_perspective*13., uv.y*10.);
	float billow = puff_noise(cloud_uv) * .73 + puff_noise(cloud_uv*2.16)*.27;
	float bank_top = cloud_top + .10*(billow-.5);
	float cloud_a = smoothstep(bank_top-.10,bank_top+.075,uv.y) *
		(1.-smoothstep(cloud_bottom-.14,cloud_bottom,uv.y)) * mix(.22,.46,billow);
	vec3 cloud_dark = mix(vec3(.48,.57,.69),valley_fog.rgb,.48);
	vec3 cloud_light = mix(vec3(.79,.85,.91),valley_sun.rgb,.14);
	vec3 cloud = mix(cloud_dark,cloud_light,billow);
	float cover = cloud_a + mountain_a*(1.-cloud_a);
	ALBEDO = (cloud*cloud_a + mountain*mountain_a*(1.-cloud_a))/max(cover,.001);
	ALPHA = cover * gate * edge * photo_residency;
}
"""
