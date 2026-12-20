extends RefCounted
## Two original, independently baked skyline layers. These only add a
## distant view in the Spires; the existing mountains remain full 3D.
const ANCHOR := Vector3(25.0,162.0,-524.0)
const FORWARD := Vector3(.749,0,-.663)
const GATE := Vector3(29.0,121.0,-564.0)
# name, distance, sideways, center height, width, mist, mesh seed
const LAYERS := [
	["FarNeedles",346.0,239.0,170.0,310.0,.77,1087],
	["NearNeedles",253.0,150.0,151.0,233.0,.47,1193],
]
const DIR := "res://assets/scenery/spires_parallax/"


static func install(level: Node3D, load_images := true, preview_textures: Array[Texture2D] = []) -> Node3D:
	if not load_images or OS.has_feature("android") or OS.has_feature("ios"):
		return null
	if level.has_node("SpiresSkylineParallax"):
		return level.get_node("SpiresSkylineParallax") as Node3D
	var textures := preview_textures.duplicate()
	if textures.is_empty():
		for row: Array in LAYERS:
			var path := DIR + str(row[0]) + ".webp"
			if not ResourceLoader.exists(path):
				return null
			var texture := load(path) as Texture2D
			if not texture:
				return null
			textures.append(texture)
	if textures.size() != LAYERS.size():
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
		material.set_shader_parameter("ridge_image", textures[i])
		material.set_shader_parameter("gate_center", GATE)
		material.set_shader_parameter("layer_opacity", .76 if i==0 else .92)
		card.material_override = material
		parent.add_child(card)
	return parent


const SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ridge_image : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 gate_center;
uniform float layer_opacity = 1.;
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - gate_center;
	float gate = (1.-smoothstep(67.,121.,length(eye.xz))) *
		smoothstep(-28.,-12.,eye.y) * (1.-smoothstep(48.,75.,eye.y));
	if (gate < .004) { discard; }
	vec2 uv = UV;
	vec4 ridge = texture(ridge_image,uv);
	vec3 straight=clamp(ridge.rgb/pow(max(ridge.a,.16),.62),0.,1.);
	ALBEDO=mix(ridge.rgb,mix(straight,vec3(.64,.72,.82),.26),1.-smoothstep(.52,1.,ridge.a));
	ALPHA=ridge.a*layer_opacity*gate*(1.-smoothstep(.59,.92,uv.y));
}
"""
