extends RefCounted
## Cave-only materials. A baked tangent-space ripple normal rides on top of
## slower surface deformation. Pool footprints and walkable surfaces are unchanged.
static var _micro_normal: Texture2D
static var _pool: ShaderMaterial
static var _stream: ShaderMaterial
static var _drip: ShaderMaterial
static var _bead_shape: SphereMesh

const POOL_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, depth_draw_always;
#include "res://shaders/world_honey_optics.gdshaderinc"
#include "res://shaders/liquid_rings.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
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
// The plunge bowl gathers weight under the fall before a single rounded
// shoulder moves outward and settles. No carrier sine running through the
// whole pool: only finite pulses around a local impact, with a quiet gap.
float settling(vec2 local, float t) {
	float r=length(local * vec2(1.0,1.13));
	float age=mod(t,6.15);
	float heap=smoothstep(0.11,0.66,age)*(1.0-smoothstep(0.73,1.55,age));
	float centre=1.0-smoothstep(0.04,0.78,r);
	float outward=max(0.0,age-0.76);
	float front=0.21+1.70*(1.0-exp(-outward*0.69));
	float width=0.19+0.075*outward;
	float distance_to_rim=(r-front)/width;
	float raised=1.0-smoothstep(0.18,1.0,abs(distance_to_rim));
	float trailing=1.0-smoothstep(0.0,1.0,abs(distance_to_rim+0.91)*1.02);
	float weight=smoothstep(0.05,0.53,outward)*(1.0-smoothstep(1.75,4.40,outward));
	return heap*centre*0.115 + (raised*0.085-trailing*0.021)*weight;
}
float swell(vec2 p,vec2 l,float t) {
	float broad = sin(p.x*0.79+p.y*0.52+sin(p.y*0.73-t*0.19)*0.52-t*0.76);
	float crossing = cos(p.y*1.82-p.x*0.56+sin(p.x*0.67)*0.61+t*0.56);
	bool bowl = role > 1.5 && role < 2.5;
	float wake = bowl ? settling(l,t) : 0.019*rings(l+vec2(2.6,1.4),t,0.12,1.28);
	// Foot contact bends a broad, short-lived heavy ring, not water's
	// persistent bright wave train. Gameplay owns the contact strength.
	float foot = wade.z > 0.01 ? rings(p-wade.xy,t,1.12,1.72)*0.047*wade.z : 0.0;
	return (broad*0.037+crossing*0.017)*(1.0-role*0.12)*(bowl ? 0.44 : 1.0)+wake+foot;
}
void vertex() {
	local_p=VERTEX.xz;
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	thick=COLOR.r;
	shore=COLOR.g;
	float body=1.0-smoothstep(0.72,0.995,shore);
	float rise=(swell(world_p.xz,local_p,TIME+phase)*0.86+dents(world_p.xz).x)*body;
	VERTEX.y+=rise;
	world_p.y+=rise;
}
void fragment() {
	vec2 p=world_p.xz;
	float t=TIME+phase;
	float film=1.0-smoothstep(0.75,0.99,shore);
	float height=swell(p,local_p,t);
	vec2 gx=vec2(0.046,0.0); vec2 gz=vec2(0.0,0.046);
	vec2 slope=vec2(swell(p+gx,local_p+gx,t)-height,swell(p+gz,local_p+gz,t)-height)*17.0;
	// Everybody who wades: a dent each step, slow to close.
	vec3 dent=dents(p);
	slope+=dent.yz;
	height+=dent.x;
	vec2 rot=vec2(p.x*0.89+p.y*0.455,p.y*0.89-p.x*0.455);
	vec2 wave1=texture(ripple_normal,rot*0.69+vec2(-t*0.025,t*0.012)).rg*2.0-1.0;
	vec2 wave2=texture(ripple_normal,p*1.37+vec2(t*0.018,-t*0.023)).rg*2.0-1.0;
	vec2 detail=wave1*0.15+wave2*0.052;
	vec3 n=(VIEW_MATRIX*vec4(vec3(-slope.x+detail.x,0.0,-slope.y+detail.y)*film,0.0)).xyz;
	NORMAL=normalize(NORMAL+n);
	vec3 normal_w=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	float grazing=1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	float fres=grazing*grazing*grazing;
	float depth=smoothstep(0.07,0.93,thick);
	float shallow=smoothstep(0.54,0.98,shore+detail.x*0.071);
	float folds=sin(p.x*1.13+p.y*0.54+sin(p.x*0.46-t*0.24)*0.49)*0.5+0.5;
	float optical_depth=mix(0.35,1.51,depth)*(1.0-shallow*0.76)+max(0.0,height)*3.2;
	vec3 amber=honey_body(optical_depth,shallow*.74);
	float lip=smoothstep(0.61,0.78,shore)*(1.0-smoothstep(0.82,0.97,shore));
	// One broad, elongated reflection of the existing roof beam. Keep a
	// low residual fill so honey is not pitch black on Compatibility,
	// where the pool does not rely on SSR, refraction or a screen copy.
	vec3 key_dir=normalize(cave_anchor+vec3(-8.8,17.3,-4.3)-world_p);
	vec3 half_dir=normalize(eye+key_dir);
	vec3 spread=normal_w-half_dir;
	float lit=exp(-length((world_p-cave_anchor-vec3(2.7,0.0,0.8)).xz)*0.042);
	float shine=pow(max(0.0,1.0-dot(spread*spread,vec3(2.3,0.92,0.60))),20.0)*lit;
	// Broad copper reflections from the lit room stay distinct from the
	// deeper amber body; shallow edges pass through some of the opaque bed.
	float copper = film * fres * lit * (0.18 + folds * 0.21);
	float broken_ring = role > 1.5 && role < 2.5 ? honey_crescent(local_p*vec2(.94,1.12),t) : 0.0;
	float clear = honey_transmission(optical_depth,fres)*shallow*.58;
	ALBEDO=(mix(amber*(0.92+folds*0.095),vec3(0.43,0.21,0.076),copper)
		+vec3(.19,.094,.022)*lip)*(1.0-clear);
	EMISSION=vec3(.89,.43,.050)*(.110+.056*shallow+.031*lip+.025*folds)
		+honey_cream_light(shine*(.175+.105*fres)*film+broken_ring*.43)
		+textureLod(honey_scene,SCREEN_UV,0.0).rgb*honey_filter(optical_depth)*clear;
	ROUGHNESS=mix(0.242,0.435,shallow)+depth*0.056;
	SPECULAR=0.52+fres*0.17;
	CLEARCOAT=mix(0.33,0.11,shallow);
	CLEARCOAT_ROUGHNESS=0.22;
}
"""

const STREAM_SHADER := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, depth_draw_always;
#include "res://shaders/world_honey_optics.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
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
	float seam = smoothstep(.1,.92,.48+map.x*.42);
	float optical = .30+pulse*.87+(1.0-seam)*.24;
	float clear = honey_transmission(optical,fres)*(.57+seam*.26);
	ALBEDO=honey_body(optical,seam*.65)*(0.93+map.y*.13)*(1.0-clear);
	EMISSION=vec3(.94,.47,.071)*(.171+fres*.17+pulse*.069)
		+honey_cream_light(stripe*(.10+pulse*.14))
		+textureLod(honey_scene,SCREEN_UV,0.0).rgb*honey_filter(optical)*clear;
	ROUGHNESS=0.23-pulse*0.08;
	SPECULAR=0.57;
	CLEARCOAT=0.57;
	CLEARCOAT_ROUGHNESS=0.17;
}
"""


const DRIP_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/world_honey_optics.gdshaderinc"
varying float strength;
varying float crown;
varying float stretch;
void vertex(){
	// Individual droplets gather, stretch from the underside, then detach.
	// Seeds live in the batch rather than driving all streams from one beat.
	float offset=INSTANCE_CUSTOM.x;
	float period=mix(2.7,7.0,INSTANCE_CUSTOM.y);
	float travel=mix(0.88,2.37,INSTANCE_CUSTOM.z);
	float girth=mix(0.080,0.190,INSTANCE_CUSTOM.w);
	float t=fract(TIME/period+offset);
	float gathers=smoothstep(0.07,0.36,t);
	float detaches=smoothstep(0.49,0.72,t);
	float falls=max(0.0,(t-0.56)/0.44);
	float long_tail=smoothstep(0.26,0.55,t)*(1.0-smoothstep(0.56,0.77,t));
	float scale=girth*(0.34+0.66*gathers)*(1.0-detaches*0.32);
	float len=scale*(1.15+3.05*long_tail+1.10*falls);
	float root=VERTEX.y;
	float pear=mix(1.10,0.57,smoothstep(-0.19,1.0,root));
	VERTEX.xz*=scale*pear;
	VERTEX.y=root*len-len*0.68-travel*falls*falls;
	VERTEX.x+=sin(offset*15.6)*falls*0.20;
	VERTEX.z+=cos(offset*11.2)*falls*0.18;
	strength=gathers*(1.0-smoothstep(0.80,0.98,t));
	crown=1.0-smoothstep(-0.38,0.96,root);
	stretch=long_tail;
}
void fragment(){
	float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.35);
	vec3 amber=honey_body(.75+crown*.57,fres*.81);
	ALBEDO=amber;
	EMISSION=vec3(0.85,0.44,0.065)*(0.034+crown*0.073+fres*0.089+stretch*0.037)*strength;
	ROUGHNESS=mix(0.24,0.12,crown);
	SPECULAR=0.56;
	ALPHA=strength*(0.49+crown*0.26+fres*0.17);
}
"""


## Wax tips cling to the edge of actual roof recesses and lip faces; all
## particles are a single low-poly batch per honey site, with no gameplay nodes.
static func dress_wax_edges(parent: Node3D, mouth: Vector3, lip: Vector3, radial: Vector3,
		opening_radius: float, seed: int) -> void:
	if _drip == null:
		var shader := Shader.new()
		shader.code = DRIP_SHADER
		_drip = ShaderMaterial.new()
		_drip.shader = shader
	if _bead_shape == null:
		_bead_shape = SphereMesh.new()
		_bead_shape.radius = 1.0
		_bead_shape.height = 2.0
		_bead_shape.radial_segments = 8
		_bead_shape.rings = 3
	var tangential := Vector3(-radial.z,0.0,radial.x)
	var anchors := PackedVector3Array()
	# Hang from two imperfect arcs on the actual fissure sleeve, not empty space.
	anchors.append(mouth + tangential * (opening_radius * 0.84) - radial * 0.36 - Vector3.UP * 1.41)
	anchors.append(mouth - tangential * (opening_radius * 0.76) + radial * 0.26 - Vector3.UP * 1.32)
	if seed in [0,2,4]:
		anchors.append(mouth + radial * (opening_radius * 0.92) + tangential * 0.19 - Vector3.UP * 1.28)
	for i in range(3 if seed % 2 == 0 else 2):
		var dx := [-0.81, 0.49, 1.17]
		var hang := [0.13,0.28,0.19]
		anchors.append(lip + tangential * float(dx[i]) - Vector3.UP * float(hang[i]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 81327 + seed * 1617
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = _bead_shape
	batch.instance_count = anchors.size()
	for i in range(anchors.size()):
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,anchors[i]))
		var range_hint := rng.randf_range(0.20,0.62) if i > 1 else rng.randf_range(0.54,0.99)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),range_hint,rng.randf_range(0.20,0.96)))
	var drops := MultiMeshInstance3D.new()
	drops.name = "WaxEdgeDrops_%d" % seed
	drops.multimesh = batch
	drops.layers = Valley.CAVE_LAYER
	drops.material_override = _drip
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.extra_cull_margin = 3.7
	parent.add_child(drops)


## Existing floor-light budget: one small amber bounce per plunge pool. Only
## two concept shelf lips also catch color on neighboring stone and timber.
static func install_bounce(parent: Node3D, foot: Vector3, radial_angle: float, site: int) -> void:
	var normal := Vector3(cos(radial_angle),0.0,sin(radial_angle))
	var main_color := Color(1.0,0.59,0.23) if site in [0,2,4] else Color(1.0,0.69,0.32)
	var energy := [1.45,0.73,1.68,0.87,1.12]
	var extent := [5.0,3.5,5.6,3.85,4.65]
	var tangent := Vector3(-normal.z,0.0,normal.x)
	var at := foot + Vector3.UP*0.77 - normal*0.64 + tangent*(0.53 if site%2==0 else -0.46)
	_bounce(parent,at,main_color,energy[site],extent[site],"HoneyPoolBounce_%d"%site)


static func install_lip_bounce(parent: Node3D, wax_lip: Vector3, radial: Vector3, site: int) -> void:
	if site == 0 or site == 2:
		var tangent := Vector3(-radial.z,0.0,radial.x)
		var at := wax_lip + Vector3.UP*0.23 - radial*0.43 + tangent*(0.62 if site==0 else -0.77)
		_bounce(parent,at,Color(1.0,0.66,0.29),0.88 if site==0 else 0.76,3.35,"HoneyLipBounce_%d"%site)


static func _bounce(parent: Node3D, at: Vector3, tint: Color, energy: float, radius: float,
		name_: String) -> void:
	var light := OmniLight3D.new()
	light.name = name_
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.light_specular = 0.43
	light.omni_range = radius
	light.omni_attenuation = 1.32
	light.light_volumetric_fog_energy = 0.0
	light.shadow_enabled = false
	parent.add_child(light)


static func set_pool(mesh: MeshInstance3D, role: int, seed: int) -> void:
	if _pool == null:
		_pool = _material(POOL_SHADER)
		Liquid.tell(_pool)
	_pool.set_shader_parameter("cave_anchor",Valley.CAVE)
	mesh.material_override=_pool
	mesh.set_instance_shader_parameter("role",float(role))
	mesh.set_instance_shader_parameter("phase",float(seed)*0.113)
	if role == 2:
		mesh.extra_cull_margin = maxf(mesh.extra_cull_margin, 0.15)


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
