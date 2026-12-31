extends RefCounted
## Two depth-separated, high-resolution photographic ridges behind the real
## ravine. Existing licensed NPS photos are shared with Alf's east vista.
## Neither card is a skybox, collidable, or visible outside the valley.
const NEAR := "res://assets/scenery/alf_east_parallax/NearTeton.webp"
const FAR := "res://assets/scenery/alf_east_parallax/Alaska-Snowrange.webp"
const FACING := Vector3(.99,0.,.143)
const ANCHOR := Vector3(-347.,239.,-877.)

static func install(parent:Node3D,stream_photos:=false) -> MeshInstance3D:
	var shader:=Shader.new()
	shader.code=SHADE
	_card(parent,"HighLakeDistantSnowrange",FAR,Vector3(-535.,225.,-910.),Vector2(775.,178.2),shader,.39,-110,stream_photos)
	return _card(parent,"HighLakePhotographicMassif",NEAR,ANCHOR,Vector2(336.,224.),shader,.16,-100,stream_photos)

static func _card(parent:Node3D,label:String,photo:String,at:Vector3,size:Vector2,shader:Shader,haze:float,priority:int,stream_photos:bool)->MeshInstance3D:
	var card:=MeshInstance3D.new()
	card.name=label
	var plane:=QuadMesh.new()
	plane.size=size
	card.mesh=plane
	var facing:=FACING.normalized()
	card.transform=Transform3D(Basis(Vector3.UP.cross(facing),Vector3.UP,facing),at)
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("aerial_depth",haze)
	finish.render_priority=priority
	card.material_override=finish
	parent.add_child(card)
	# Original shader nonzero volume is fully enclosed with generous approach and release lead.
	var enter:=AABB(Vector3(-215.,93.,-986.),Vector3(407.,181.,330.))
	var keep:=AABB(Vector3(-241.,78.,-1012.),Vector3(459.,211.,382.))
	load("res://scripts/photo_vista_residency.gd").assign_sampler(card,finish,&"winter_massif",photo,photo.get_basename()+"-far.webp",enter,keep,stream_photos)
	return card

const SHADE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D winter_massif : source_color, filter_linear_mipmap, repeat_disable;
uniform float aerial_depth = .16;
global uniform vec4 alpine_cloud_sun_weather;
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	float local_view = smoothstep(-145.,-117.,eye.x)*(1.-smoothstep(87.,122.,eye.x));
	local_view *= smoothstep(-916.,-877.,eye.z)*(1.-smoothstep(-755.,-726.,eye.z));
	local_view *= smoothstep(138.,149.,eye.y)*(1.-smoothstep(203.,229.,eye.y));
	if (local_view < .005) { discard; }
	vec4 photo = texture(winter_massif,UV);
	float bottom = smoothstep(.48,.94,UV.y);
	float trim = smoothstep(.005,.095,UV.x)*(1.-smoothstep(.905,.995,UV.x));
	// Extend opacity down behind the actual ridge before fading the
	// foreground foliage in the photo, avoiding a floating cutout.
	float silhouette = photo.a*(1.-smoothstep(.79,.999,UV.y))*trim;
	if (silhouette < .004) { discard; }
	float luma = dot(photo.rgb,vec3(.2126,.7152,.0722));
	vec3 rock = mix(vec3(luma),photo.rgb,.74);
	float daylight = smoothstep(-.12,.26,alpine_cloud_sun_weather.y);
	float dusk = (1.-smoothstep(.12,.42,alpine_cloud_sun_weather.y))*daylight;
	vec3 light = mix(vec3(.55,.69,.87),vec3(1.,.99,.94),daylight);
	light = mix(light,vec3(1.07,.88,.71),dusk*.31);
	vec3 aerial = mix(vec3(.20,.30,.46),vec3(.47,.58,.68),daylight);
	float fade = clamp(aerial_depth + .29*bottom + alpine_cloud_sun_weather.w*.10,0.,.86);
	ALBEDO = mix(rock*light,aerial,fade);
	ALPHA = silhouette * local_view;
}
"""
