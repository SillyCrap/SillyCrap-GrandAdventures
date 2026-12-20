extends RefCounted
## The exposed west bend on the route between Frostbite and Jadeite.
## Far scenery only. The mountain, route and mine approaches stay in place.
const ANCHOR := Vector3(-149.0,159.95,-797.3)
const FORWARD := Vector3(-.95,0,.312)
const GATE := ANCHOR
# Name, distance, sideways, center height, width, aerial strength, grading.
const LAYERS := [
	["MountDeborah",407.0,-76.0,208.0,318.0,.24,1.],
	["DenaliButtress",300.0,-36.0,201.0,242.0,.10,0.],
]
const DIR := "res://assets/scenery/west_alpine_parallax/"


static func install(level: Node3D, load_images := true, preview_textures: Array[Texture2D] = [], stream_photos := false) -> Node3D:
	if not load_images or OS.has_feature("android") or OS.has_feature("ios"):
		return null
	if level.has_node("WestAlpineSwitchbackParallax"):
		return level.get_node("WestAlpineSwitchbackParallax") as Node3D
	var paths := PackedStringArray()
	for row: Array in LAYERS:
		paths.append(DIR + str(row[0]) + ".webp")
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
	parent.name = "WestAlpineSwitchbackParallax"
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
		material.set_shader_parameter("far_grade",float(row[6]))
		card.material_override = material
		parent.add_child(card)
	if stream_photos:
		var manager = preload("res://scripts/photo_vista_residency.gd").for_level(level)
		var enter := Vector3(58.0, 31.0, 58.0)
		var keep := Vector3(76.0, 42.0, 76.0)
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
uniform float far_grade = 0.;
float puff_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0 - 2.0*f);
	vec4 n = fract(sin(vec4(i.x + i.y*57., i.x + 1. + i.y*57.,
		i.x + (i.y+1.)*57., i.x + 1. + (i.y+1.)*57.))*43758.5453);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - gate_center;
	float gate = (1.-smoothstep(10.,29.,length(eye.xz))) *
		smoothstep(-8.,-3.,eye.y) * (1.-smoothstep(9.,17.,eye.y));
	if (gate < .004) { discard; }
	vec2 uv = UV;
	vec4 ridge = texture(ridge_image,uv);
	float foot = smoothstep(.46, .83, uv.y);
	float edge = smoothstep(.015, .15, uv.x) * (1. - smoothstep(.87, .985, uv.x));
	// Import keeps straight alpha with colour bled to the cutout boundary.
	// Warm highlight/cool air: don't flatten the darker photographic gullies.
	float luma = dot(ridge.rgb, vec3(.2126, .7152, .0722));
	// The two sources capture different air and snow balance. Neutralize
	// Denali's deep-blue camera shadows and remove Deborah's warm cast, then
	// leave the actual game environment fog to tint them at world depth.
	float sat = mix(.54,.72,far_grade);
	vec3 stone = mix(vec3(luma),ridge.rgb,sat);
	stone *= mix(vec3(1.08,1.075,.96),vec3(.96,1.00,1.06),far_grade);
	stone = mix(stone,vec3(.38,.45,.54),.07 + .035*far_grade);
	vec3 mountain = mix(stone, vec3(.49,.56,.66), aerial_perspective + foot * .32);
	float mountain_a = ridge.a * (1. - smoothstep(.57, .91, uv.y));
	// A bank of low, soft-edged cloud lies in front of the range's cropped
	// foot. Bake no sky into the photo and add no draw calls or world fog.
	vec2 cloud_uv = vec2(uv.x*6.1 + TIME*.025 + aerial_perspective*13., uv.y*10.);
	float billow = puff_noise(cloud_uv) * .73 + puff_noise(cloud_uv*2.16)*.27;
	float bank_top = .67 + .12*(billow-.5);
	float cloud_a = smoothstep(bank_top-.07,bank_top+.042,uv.y) *
		(1.-smoothstep(.78,.96,uv.y)) * mix(.29,.65,billow);
	vec3 cloud = mix(vec3(.55,.61,.70), vec3(.72,.78,.86), billow);
	float cover = cloud_a + mountain_a*(1.-cloud_a);
	ALBEDO = (cloud*cloud_a + mountain*mountain_a*(1.-cloud_a))/max(cover,.001);
	ALPHA = cover * gate * edge * photo_residency;
}
"""
