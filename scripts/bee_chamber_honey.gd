extends RefCounted
## Cave-only materials. A baked tangent-space ripple normal rides on top of
## slower surface deformation. Pool footprints and walkable surfaces are unchanged.
static var _micro_normal: Texture2D
static var _pool: ShaderMaterial
static var _stream: ShaderMaterial

const POOL_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cave_anchor = vec3(-181.0,-58.5,-204.0);
instance uniform float role = 0.0; // lake, side backwater, plunge bowl, wax sheet
instance uniform float phase = 0.0;
instance uniform vec4 wade = vec4(0.0);
varying vec2 local_p;
varying vec3 world_p;
varying float thick;
varying float shore;
float rings(vec2 p,float time,float decay,float rate) {
	float d=length(p);
	return sin(d*10.8-time*rate + sin(d*1.63)*0.39)*exp(-d*decay)*smoothstep(0.0,0.37,d);
}
float swell(vec2 p,vec2 l,float t) {
	float broad = sin(p.x*0.79+p.y*0.52+sin(p.y*0.73-t*0.19)*0.52-t*0.76);
	float crossing = cos(p.y*1.82-p.x*0.56+sin(p.x*0.67)*0.61+t*0.56);
	float wake = role > 1.5 && role < 2.5 ? 0.055*rings(l,t,0.69,1.86) : 0.019*rings(l+vec2(2.6,1.4),t,0.12,1.28);
	float foot = wade.z > 0.01 ? rings(p-wade.xy,t,0.65,3.2)*0.06*wade.z : 0.0;
	return (broad*0.037+crossing*0.017)*(1.0-role*0.12)+wake+foot;
}
void vertex() {
	local_p=VERTEX.xz;
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	thick=COLOR.r;
	shore=COLOR.g;
	float body=1.0-smoothstep(0.72,0.995,shore);
	VERTEX.y+=swell(world_p.xz,local_p,TIME+phase)*body*0.86;
	world_p.y+=swell(world_p.xz,local_p,TIME+phase)*body*0.86;
}
void fragment() {
	vec2 p=world_p.xz;
	float t=TIME+phase;
	float film=1.0-smoothstep(0.75,0.99,shore);
	float height=swell(p,local_p,t);
	vec2 gx=vec2(0.046,0.0); vec2 gz=vec2(0.0,0.046);
	vec2 slope=vec2(swell(p+gx,local_p+gx,t)-height,swell(p+gz,local_p+gz,t)-height)*17.0;
	vec2 rot=vec2(p.x*0.89+p.y*0.455,p.y*0.89-p.x*0.455);
	vec2 wave1=texture(ripple_normal,rot*0.69+vec2(-t*0.025,t*0.012)).rg*2.0-1.0;
	vec2 wave2=texture(ripple_normal,p*1.37+vec2(t*0.018,-t*0.023)).rg*2.0-1.0;
	vec2 detail=wave1*0.20+wave2*0.095;
	vec3 n=(VIEW_MATRIX*vec4(vec3(-slope.x+detail.x,0.0,-slope.y+detail.y)*film,0.0)).xyz;
	NORMAL=normalize(NORMAL+n);
	vec3 normal_w=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.9);
	float depth=smoothstep(0.07,0.93,thick);
	float shallow=smoothstep(0.56,0.99,shore+detail.x*0.09);
	float folds=sin(p.x*1.7+p.y*1.16+sin(p.x*0.63-t*0.36)*0.63)*0.5+0.5;
	vec3 amber=mix(vec3(0.79,0.436,0.029),vec3(0.33,0.13,0.008),depth);
	vec3 seep=vec3(0.65,0.323,0.041)*mix(0.86,1.19,folds);
	amber=mix(amber,seep,shallow*0.75);
	// A narrow glint of the existing warm roof beam; no screen-copy or SSR required.
	vec3 key_dir=normalize(cave_anchor+vec3(-8.8,17.3,-4.3)-world_p);
	vec3 side_dir=normalize(cave_anchor+vec3(13.7,13.1,7.55)-world_p);
	float lit=exp(-length((world_p-cave_anchor-vec3(2.7,0.0,0.8)).xz)*0.042);
	float shine=pow(max(dot(normal_w,normalize(eye+key_dir)),0.0),27.0)*lit;
	float other=pow(max(dot(normal_w,normalize(eye+side_dir)),0.0),35.0)*0.46;
	float breakup=smoothstep(-0.15,0.63,detail.x*2.2+folds*0.7);
	ALBEDO=amber*(0.87+folds*0.15+height*0.44);
	EMISSION=vec3(0.96,0.58,0.045)*(0.196+0.054*fres+0.054*shallow)
		+ vec3(0.99,0.73,0.23)*(shine+other)*breakup*0.51*film;
	ROUGHNESS=mix(0.22,0.42,shallow)+depth*0.07-0.035*folds;
	SPECULAR=0.36;
	CLEARCOAT=mix(0.39,0.16,shallow);
	CLEARCOAT_ROUGHNESS=0.20;
}
"""

const STREAM_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float strand_length = 1.0;
instance uniform float phase = 0.0;
instance uniform float tail = 0.0;
varying float run;
varying float pulse;
varying vec2 lips;
void vertex() {
	float t=TIME*1.3+phase;
	run=clamp(0.5-VERTEX.y/strand_length,0.0,1.0);
	float d=run*strand_length;
	float beads=pow(0.5+0.5*sin(d*2.73-t+sin(d*0.47-t*0.34)*0.54),3.1);
	pulse=beads;
	float scale=0.69+0.30*beads+0.13*sin(d*0.71+t*0.37);
	scale*=mix(1.0,0.81,smoothstep(0.46,0.93,run));
	scale+=0.31*smoothstep(0.94,1.0,run)*(1.0-tail);
	if(tail>0.5){scale*=1.0-smoothstep(0.93,1.0,run);}
	float away=smoothstep(0.01,0.28,run);
	VERTEX.xz*=mix(1.0,scale,away);
	VERTEX.x+=0.049*sin(d*1.65-t)*away;
	VERTEX.z+=0.046*cos(d*1.21-t*0.70)*away;
	lips=vec2(UV.x*2.4,d*0.57-t*0.33);
}
void fragment() {
	vec2 map=texture(ripple_normal,lips).rg*2.0-1.0;
	// Fine vertical folds are lit in view space rather than painted on.
	NORMAL=normalize(NORMAL+vec3(map.x*0.27,map.y*0.09,0.0));
	float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.8);
	float stripe=pow(max(0.0,1.0-abs(NORMAL.x-0.31)*1.67),5.0);
	vec3 sap=mix(vec3(0.95,0.56,0.075),vec3(0.43,0.142,0.012),pulse*0.61+fres*0.26);
	ALBEDO=sap*(0.92+map.y*0.10);
	EMISSION=vec3(0.98,0.53,0.07)*(0.15+fres*0.18)
		+vec3(1.0,0.77,0.40)*stripe*(0.10+pulse*0.15);
	ROUGHNESS=0.23-pulse*0.08;
	SPECULAR=0.57;
	CLEARCOAT=0.57;
	CLEARCOAT_ROUGHNESS=0.17;
}
"""


static func set_pool(mesh: MeshInstance3D, role: int, seed: int) -> void:
	if _pool == null:
		_pool = _material(POOL_SHADER)
	_pool.set_shader_parameter("cave_anchor",Valley.CAVE)
	mesh.material_override=_pool
	mesh.set_instance_shader_parameter("role",float(role))
	mesh.set_instance_shader_parameter("phase",float(seed)*0.113)


static func set_stream(mesh: MeshInstance3D, length: float, seed: float, hangs := false) -> void:
	if _stream == null:
		_stream = _material(STREAM_SHADER)
	mesh.material_override=_stream
	mesh.set_instance_shader_parameter("strand_length",length)
	mesh.set_instance_shader_parameter("phase",seed)
	mesh.set_instance_shader_parameter("tail",1.0 if hangs else 0.0)


static func _material(code: String) -> ShaderMaterial:
	var sh:=Shader.new()
	sh.code=code
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("ripple_normal",_normal_texture())
	return mat


static func _height(u: float,v: float) -> float:
	var x:=u*TAU
	var y:=v*TAU
	return sin(3.0*x+2.0*y+sin(y)*1.4)*0.46 + cos(7.0*x-3.0*y+sin(2.0*x)*0.45)*0.20 + sin(13.0*x+9.0*y)*0.08


static func _normal_texture() -> Texture2D:
	if _micro_normal != null:
		return _micro_normal
	const SIZE:=96
	var map:=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for j in SIZE:
		for i in SIZE:
			var uv:=Vector2(float(i),float(j))/SIZE
			var step:=1.0/SIZE
			var dh_du:=_height(uv.x+step,uv.y)-_height(uv.x-step,uv.y)
			var dh_dv:=_height(uv.x,uv.y+step)-_height(uv.x,uv.y-step)
			var n:=Vector3(-dh_du*1.6,-dh_dv*1.6,1.0).normalized()
			map.set_pixel(i,j,Color(n.x*0.5+0.5,n.y*0.5+0.5,n.z*0.5+0.5,1.0))
	map.generate_mipmaps(true)
	_micro_normal=ImageTexture.create_from_image(map)
	return _micro_normal
