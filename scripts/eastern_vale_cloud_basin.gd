extends Node3D
## Broad banks of low cloud drawn below the eastern settlements. These are
## world-space vapor surfaces, not a new skybox or camera effect.

const CLOUD := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float tier=0.;
uniform vec3 air : source_color=vec3(.65,.72,.82);
uniform vec3 sunward=vec3(-.53,.72,-.44);
uniform vec2 origin;
varying vec3 world;
float h(vec2 p){
	p=fract(p*vec2(.1031,.11369)); p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float n(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+1.),f.x),f.y);
}
float mass(vec2 p){
	return n(p)*.57+n(p*2.04+6.24)*.25+n(p*4.17+2.42)*.12+n(p*8.11-3.3)*.06;
}
void vertex(){
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 t=at.xz*.019;
	VERTEX.y += (n(t)*.69+n(t*.52)*.31-.48)*(13.+tier*2.1);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 span=(world.xz-origin)/vec2(612.,495.);
	float span_distance=length(span);
	if(world.x<=248. || span_distance>=1.) { discard; }
	vec2 p=(world.xz-origin)*vec2(.0105,.0135)+vec2(.013,.021)*TIME+tier*7.13;
	vec2 warp=vec2(n(p*.73-7.),n(p*.88+3.));
	vec2 q=p+warp*1.38;
	float body=mass(q);
	float lower=mass(q*.55+12.53);
	vec2 from_sun=normalize(sunward.xz+vec2(.0001))*.30;
	float lit=mass(q+from_sun)-mass(q-from_sun);
	float billow=clamp(.52-lit*2.14+(body-.49)*.48,0.,1.);
	vec3 slate=mix(vec3(.30,.39,.50),air,.42);
	vec3 white=mix(vec3(.83,.86,.90),air,.20);
	vec3 color=mix(slate,white,smoothstep(.09,.97,billow));
	float edge=smoothstep(248.,292.,world.x);
	float footprint=1.-smoothstep(.58,1.0,span_distance);
	float ruffle=smoothstep(.24,.69,body*.69+lower*.31);
	float opacity=mix(.68,.03,tier*.38)+ruffle*(.34+tier*.09);
	ALBEDO=color;
	ALPHA=edge*footprint*clamp(opacity,0.0,.94);
}
"""

# A solid core under the whole orbit, including the fore- and background
# around each revealed leg. Only its outside halo can ever become thin.
const TURTLE_RADII := Vector2(107.0,89.0)
const TURTLE_SOLID := .71
const TURTLE_TOP := -.31
const SHELF := preload("res://shaders/turtle_cloud_support.gdshader")

const DRIFTS := [
	Vector4(294,33,-540,1.29),Vector4(307,35,-489,1.36),
	Vector4(327,32,-436,1.36),Vector4(338,31,-577,1.13),
	Vector4(273,48,-454,1.58),Vector4(282,50,-414,1.59),Vector4(294,52,-375,1.53),
	Vector4(377,34,-517,1.07),Vector4(387,35,-463,1.03),
	Vector4(424,33,-411,1.11),Vector4(477,35,-400,1.35),
	Vector4(512,42,-363,1.21),Vector4(558,45,-339,1.00)
]
var _mats: Array[ShaderMaterial] = []
var _puff_mat: ShaderMaterial
var _support: MeshInstance3D
var _billows: MultiMeshInstance3D


func build(turtle_bank := Vector3.INF, bank_axis := Vector3.RIGHT) -> Node3D:
	name = "EasternCloudSea"
	var shader := Shader.new()
	shader.code=CLOUD
	for i in 3:
		var bank:=MeshInstance3D.new()
		bank.name="LowCloudBank%d"%i
		bank.position=Vector3(464.0+i*8.0,7.5+i*17.0,-403.0+i*12.0)
		var mesh:=PlaneMesh.new()
		mesh.size=Vector2(1246.0,1060.0)
		mesh.subdivide_width=28
		mesh.subdivide_depth=24
		bank.mesh=mesh
		bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m:=ShaderMaterial.new()
		m.shader=shader
		m.render_priority=-3+i
		m.set_shader_parameter("tier",float(i))
		m.set_shader_parameter("origin",Vector2(bank.position.x,bank.position.z))
		bank.material_override=m
		add_child(bank)
		_mats.append(m)
	_make_billows()
	if turtle_bank.is_finite():
		_make_turtle_support(turtle_bank,bank_axis)
	return self


func weather(air:Color, toward_sun:Vector3) -> void:
	for m in _mats:
		m.set_shader_parameter("air",air.lightened(.14))
		m.set_shader_parameter("sunward",toward_sun)


## Conservative opaque footprint used by QA. The shader can extend the
## feather, but is not allowed to erode this world-space core.
static func under_turtle_core(at: Vector3, center: Vector3, long_axis: Vector3) -> bool:
	if not center.is_finite():
		return false
	var axis:=Vector2(long_axis.x,long_axis.z).normalized()
	var cross:=Vector2(-axis.y,axis.x)
	var rel:=Vector2(at.x-center.x,at.z-center.z)
	return Vector2(rel.dot(axis)/TURTLE_RADII.x,rel.dot(cross)/TURTLE_RADII.y).length()<=TURTLE_SOLID


func _make_turtle_support(center: Vector3, direction: Vector3) -> void:
	var axis:=Vector3(direction.x,0.0,direction.z).normalized()
	if axis.length_squared()<.001:
		axis=Vector3.RIGHT
	_support=MeshInstance3D.new()
	_support.name="ContinuousTurtleCloudSupport"
	var plane:=PlaneMesh.new()
	plane.size=TURTLE_RADII*2.22
	plane.subdivide_width=67
	plane.subdivide_depth=55
	_support.mesh=plane
	_support.position=center+Vector3.UP*TURTLE_TOP
	_support.rotation.y=atan2(-axis.z,axis.x)
	_support.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_support.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var m:=ShaderMaterial.new()
	m.shader=SHELF
	m.set_shader_parameter(&"radii",TURTLE_RADII)
	m.set_shader_parameter(&"core",TURTLE_SOLID)
	m.render_priority=1
	_support.material_override=m
	_mats.append(m)
	add_child(_support)


func _make_billows() -> void:
	var mesh := SphereMesh.new()
	mesh.radius=.5
	mesh.height=1.0
	mesh.radial_segments=12
	mesh.rings=6
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=DRIFTS.size()*10
	var rng:=RandomNumberGenerator.new()
	rng.seed=4413
	var k:=0
	for band: Vector4 in DRIFTS:
		for i in 10:
			var dx=(float(i)-4.5)*8.2*band.w
			var y=band.y+sin(i*.61+band.x*.047)*7.+rng.randf_range(-4.5,4.5)
			var z=band.z+sin(i*.84)*16.*band.w+dx*.34
			var at:=Vector3(band.x+dx,y,z)
			var scale:=Vector3(rng.randf_range(29.,54.),rng.randf_range(14.,26.),rng.randf_range(27.,42.))*band.w
			mm.set_instance_transform(k,Transform3D(Basis.from_scale(scale),at))
			k+=1
	_puff_mat=SkyClouds._puff_material()
	_puff_mat.set_shader_parameter("opacity",.80)
	_puff_mat.set_shader_parameter("lit",Color(.83,.87,.92))
	_puff_mat.set_shader_parameter("shade",Color(.58,.63,.73))
	_puff_mat.set_shader_parameter("gloom",.24)
	_puff_mat.render_priority=3
	_billows=MultiMeshInstance3D.new()
	_billows.name="SculptedValleyCloudBillows"
	_billows.multimesh=mm
	_billows.material_override=_puff_mat
	_billows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_billows)


func _process(_delta: float) -> void:
	if _billows!=null:
		var gust:=Time.get_ticks_msec()*.00014
		_billows.position=Vector3(sin(gust)*4.1,sin(gust*.67)*.64,cos(gust*.79)*3.2)
