extends RefCounted
## Two photographic mountain layers. These only add a
## distant view in the Spires; the existing mountains remain full 3D.
const ANCHOR := Vector3(25.0,162.0,-524.0)
const FORWARD := Vector3(.749,0,-.663)
const GATE := Vector3(29.0,121.0,-564.0)
# Stable node name, distance, sideways, center height, width, bake mist, bake seed.
const LAYERS := [
	["FarNeedles",346.0,203.0,176.0,350.0,.77,1087],
	["NearNeedles",253.0,160.0,120.0,276.0,.47,1193],
]
const PHOTO_FILES := ["FarRidgePhoto", "NearRidgePhoto"]
const DIR := "res://assets/scenery/spires_parallax/"


static func install(level: Node3D, load_images := true, preview_textures: Array[Texture2D] = [], stream_photos := false) -> Node3D:
	if not load_images or OS.has_feature("android") or OS.has_feature("ios"):
		return null
	if level.has_node("SpiresSkylineParallax"):
		return level.get_node("SpiresSkylineParallax") as Node3D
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
	parent.name = "SpiresSkylineParallax"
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
		material.set_shader_parameter("aerial_perspective", .31 if i == 0 else .12)
		card.material_override = material
		parent.add_child(card)
	if stream_photos:
		var manager = preload("res://scripts/photo_vista_residency.gd").for_level(level)
		var enter := Vector3(145.0, 96.0, 145.0)
		var keep := Vector3(178.0, 125.0, 178.0)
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
float puff_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0 - 2.0*f);
	vec4 n = fract(sin(vec4(i.x + i.y*57., i.x + 1. + i.y*57.,
		i.x + (i.y+1.)*57., i.x + 1. + (i.y+1.)*57.))*43758.5453);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - gate_center;
	float gate = (1.-smoothstep(67.,121.,length(eye.xz))) *
		smoothstep(-28.,-12.,eye.y) * (1.-smoothstep(48.,75.,eye.y));
	if (gate < .004) { discard; }
	vec2 uv = UV;
	vec4 ridge = texture(ridge_image,uv);
	float foot = smoothstep(.39, .80, uv.y);
	float edge = smoothstep(.015, .15, uv.x) * (1. - smoothstep(.87, .985, uv.x));
	// Import keeps straight alpha with colour bled to the cutout boundary.
	// Warm highlight/cool air: don't flatten the darker photographic gullies.
	float luma = dot(ridge.rgb, vec3(.2126, .7152, .0722));
	vec3 stone = mix(ridge.rgb, vec3(luma), .14) * vec3(1.07, 1.01, .97);
	vec3 mountain = mix(stone, vec3(.56,.64,.74), aerial_perspective + foot * .32);
	float mountain_a = ridge.a * (1. - smoothstep(.47, .86, uv.y));
	// A bank of low, soft-edged cloud lies in front of the range's cropped
	// foot. Bake no sky into the photo and add no draw calls or world fog.
	vec2 cloud_uv = vec2(uv.x*6.1 + TIME*.025 + aerial_perspective*13., uv.y*10.);
	float billow = puff_noise(cloud_uv) * .73 + puff_noise(cloud_uv*2.16)*.27;
	float bank_top = .61 + .10*(billow-.5);
	float cloud_a = smoothstep(bank_top-.07,bank_top+.042,uv.y) *
		(1.-smoothstep(.78,.96,uv.y)) * mix(.37,.78,billow);
	vec3 cloud = mix(vec3(.66,.73,.81), vec3(.87,.91,.94), billow);
	float cover = cloud_a + mountain_a*(1.-cloud_a);
	ALBEDO = (cloud*cloud_a + mountain*mountain_a*(1.-cloud_a))/max(cover,.001);
	ALPHA = cover * gate * edge * photo_residency;
}
"""
