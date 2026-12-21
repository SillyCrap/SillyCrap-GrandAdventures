extends RefCounted
## A single distant photo plane, never a skybox or a replacement for terrain.
## The source is the NPS winter Grand Teton image already shipped for Alf.
const PHOTO := preload("res://assets/scenery/alf_east_parallax/NearTeton.webp")
const ANCHOR := Vector3(-319.,266.,-874.)
const FACING := Vector3(.99,0.,.143)

static func install(parent:Node3D) -> MeshInstance3D:
	var card:=MeshInstance3D.new()
	card.name="HighLakePhotographicMassif"
	var plane:=QuadMesh.new()
	plane.size=Vector2(307.,208.)
	card.mesh=plane
	var facing:=FACING.normalized()
	card.transform=Transform3D(Basis(Vector3.UP.cross(facing),Vector3.UP,facing),ANCHOR)
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader:=Shader.new()
	shader.code=SHADE
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("winter_massif",PHOTO)
	finish.render_priority=-100
	card.material_override=finish
	parent.add_child(card)
	return card

const SHADE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D winter_massif : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	// Per-viewport: other co-op cameras and neighboring regions keep
	// their own skyline. Edge views fall back to the real ridge.
	float local_view = smoothstep(-145.,-117.,eye.x)*(1.-smoothstep(87.,122.,eye.x));
	local_view *= smoothstep(-916.,-877.,eye.z)*(1.-smoothstep(-755.,-726.,eye.z));
	local_view *= smoothstep(138.,149.,eye.y)*(1.-smoothstep(203.,229.,eye.y));
	if (local_view < .005) { discard; }
	vec4 photo = texture(winter_massif,UV);
	float bottom = smoothstep(.40,.92,UV.y);
	float trim = smoothstep(.01,.14,UV.x)*(1.-smoothstep(.86,.99,UV.x));
	float silhouette = photo.a*(1.-smoothstep(.66,.94,UV.y))*trim;
	if (silhouette < .004) { discard; }
	float luma = dot(photo.rgb,vec3(.2126,.7152,.0722));
	vec3 rock = mix(vec3(luma),photo.rgb,.63);
	rock *= vec3(.88,.96,1.04);
	ALBEDO = mix(rock,vec3(.38,.49,.61),.17+.42*bottom);
	ALPHA = silhouette * local_view;
}
"""
