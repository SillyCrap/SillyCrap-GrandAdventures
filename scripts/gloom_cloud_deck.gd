extends RefCounted
## A local, fully world-space cloud bank, independent of the backdrop and
## separate from the rising crater plume. Holes align with the two shafts.
const DECK := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 focus;
uniform vec2 shaft_a;
uniform vec2 shaft_b;
uniform vec2 diameter;
uniform float ground_y;
uniform vec2 sun_slope = vec2(0.);
uniform float sun_breaks = 1.0;
uniform float seed = 0.0;
uniform float strength = 1.0;
varying vec3 world;
float hash2(vec2 a){return fract(sin(dot(a,vec2(143.31,97.43)))*42314.655);}
float n(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
float billows(vec2 p){
	return n(p)*.57+n(p*2.07+7.32)*.27+n(p*4.13-2.73)*.115+n(p*8.02+1.91)*.045;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 a=world.xz;
	vec2 flow=vec2(.058,.154)*TIME;
	vec2 q=a*.048+flow+seed;
	vec2 warp=vec2(n(q*.79+3.),n(q*.74-15.));
	float shape=billows(q+warp*1.53);
	float pile=billows(q+warp*1.53+vec2(.26,-.20));
	float edge=length((a-focus)/diameter);
	float footprint=1.-smoothstep(.55,.99,edge+(shape-.47)*.43);
	float broken=smoothstep(.29,.62,shape);
	vec2 projected=a+sun_slope*(world.y-ground_y);
	float opening=smoothstep(3.2,10.0,distance(projected,shaft_a))*smoothstep(3.6,9.5,distance(projected,shaft_b));
	float gaps=mix(1.0,opening,sun_breaks);
	float rim=clamp(.48+(shape-pile)*3.9,0.,1.);
	vec3 shade=mix(vec3(.067,.059,.062),vec3(.25,.224,.215),rim*.74+shape*.18);
	ALBEDO=shade;
	ALPHA=clamp(footprint*broken*gaps*strength,0.,.94);
}
"""


static func build(parent: Node3D, center: Vector3, radius: float) -> Array[ShaderMaterial]:
	var materials: Array[ShaderMaterial] = []
	var shader := Shader.new()
	shader.code = DECK
	var root := Node3D.new()
	root.name = "RollingStormCloudDeck"
	root.position = center
	parent.add_child(root)
	var span := maxf(radius,30.0)
	for i in 3:
		var layer := MeshInstance3D.new()
		layer.name = "StormCloudDeckLayer%d" % i
		var plane := PlaneMesh.new()
		plane.size = Vector2(span * 8.6,span * 7.25)
		layer.mesh = plane
		layer.position = Vector3(-10.0 + i * 3.0,38.5 + float(i)*13.0,-10.0-float(i)*10.0)
		layer.rotation.z = deg_to_rad(float(i-1)*2.5)
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("focus",Vector2(center.x-10.0+i*3.0,center.z-10.0-i*10.0))
		m.set_shader_parameter("diameter",Vector2(span*(3.47+0.13*i),span*(2.7+0.13*i)))
		m.set_shader_parameter("shaft_a",Vector2(center.x-14.8,center.z-2.7))
		m.set_shader_parameter("shaft_b",Vector2(center.x+10.2,center.z+15.3))
		m.set_shader_parameter("ground_y",center.y)
		m.set_shader_parameter("seed",float(i)*17.5)
		m.set_shader_parameter("strength",1.02-float(i)*0.16)
		layer.material_override = m
		root.add_child(layer)
		materials.append(m)
	return materials
