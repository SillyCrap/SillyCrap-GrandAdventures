extends Node3D
class_name Volcano
## The volcano, far off to the west (docs/refs/world_map.jpg): a great smoking cone with lava running down
## its flanks and a glowing crater. Scenery for now; somewhere to go later.

const AT := Vector3(-620.0, -22.0, -480.0)
const HEIGHT := 300.0
const BASE_R := 270.0
const TOP_R := 34.0


const SECTORS := 84
const RINGS := 34
const CHANNELS := [0.05,0.58,1.24,1.91,2.73,3.66,4.78,5.57]
const REACHES := [0.65,0.90,0.75,0.59,0.76,0.49,0.61,0.83]

var height := HEIGHT
var base_r := BASE_R
var top_r := TOP_R
var _skin := PackedVector3Array()
var _rock: ShaderMaterial
var _lava: ShaderMaterial


func build(at := AT, h := HEIGHT, base := BASE_R, top := TOP_R) -> Volcano:
	name = "Volcano"
	position = at
	height = h
	base_r = base
	top_r = top
	_rock = _material(BASALT_SHADER)
	_rock.set_shader_parameter("feature_scale", maxf(1.0,base_r/60.0))
	_lava = _material(HEAT_SHADER)
	_caldera()
	_rivers()
	add_child(_smoke())
	return self


static func _material(source: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code=source
	var finish := ShaderMaterial.new()
	finish.shader=shader
	return finish


func _caldera() -> void:
	var st := _surface()
	_skin.resize((RINGS+1)*SECTORS)
	for row in RINGS+1:
		for i in SECTORS:
			_skin[row*SECTORS+i] = _rock_point(float(row)/RINGS,TAU*i/SECTORS)
	for row in RINGS:
		for i in SECTORS:
			var lo := row*SECTORS
			var next := (i+1)%SECTORS
			_rock_tri(st,_skin[lo+i],_skin[lo+i+SECTORS],_skin[lo+next],row,i)
			_rock_tri(st,_skin[lo+next],_skin[lo+i+SECTORS],_skin[lo+next+SECTORS],row,i)
	# An actual open caldera; the molten center sits well below jagged lip peaks.
	var base_ring := PackedVector3Array()
	for i in SECTORS:
		var rim := _skin[RINGS*SECTORS+i]
		var a := TAU*i/SECTORS
		var r := top_r*(0.60+0.08*sin(a*5.0+0.87)+0.046*sin(a*11.0))
		base_ring.append(Vector3(cos(a)*r,height-top_r*0.74,sin(a)*r))
	for i in SECTORS:
		var j := (i+1)%SECTORS
		var rim0 := _skin[RINGS*SECTORS+i]
		var rim1 := _skin[RINGS*SECTORS+j]
		var inset0 := rim0.lerp(base_ring[i],0.53)+Vector3.DOWN*(top_r*0.12*sin(i*0.96))
		var inset1 := rim1.lerp(base_ring[j],0.53)+Vector3.DOWN*(top_r*0.12*sin(j*0.96))
		_rock_tri(st,rim0,inset0,rim1,RINGS,i,true)
		_rock_tri(st,rim1,inset0,inset1,RINGS,i,true)
		_rock_tri(st,inset0,base_ring[i],inset1,RINGS,i+17,true)
		_rock_tri(st,inset1,base_ring[i],base_ring[j],RINGS,i+17,true)
	_mesh(st,_rock,"FracturedMountainside")
	var vent := _surface()
	var center := Vector3(0.0,height-top_r*0.74+0.045,0.0)
	for i in SECTORS:
		var j := (i+1)%SECTORS
		for point: Vector3 in [center,base_ring[j]+Vector3.UP*0.04,base_ring[i]+Vector3.UP*0.04]:
			vent.set_uv(Vector2(point.x,point.z)/(top_r*1.35)+Vector2(0.5,0.5))
			vent.add_vertex(point)
	var molten := _material(HEAT_SHADER)
	molten.set_shader_parameter("vent",true)
	_mesh(vent,molten,"RecessedCraterEmbers")


func _rock_point(t: float, a: float) -> Vector3:
	var turn := a + sin(t*4.25+a*1.58)*0.071
	# Angular spurs and deep clefts run down the body; the variable shoulder
	# sizes stop the old landfill-cone silhouette from reading as a single slope.
	var spine := _fold(a*5.0+t*2.12+sin(a*2.0)*0.84)
	var sheet := _fold(a*11.0-t*5.12+sin(a*3.0+t*1.15)*1.28)
	var flank := sin(a*3.0-0.56)*0.105 + cos(a*2.0+t*4.12)*0.075
	var tier := sin(t*TAU*3.3+sin(a*3.0+0.16))*0.032
	var radial := lerpf(base_r,top_r,pow(t,0.71)) * (1.0 + (spine*0.16+sheet*0.082+flank+tier)*(0.73+0.27*sin(t*PI)))
	var nominal := 1.0-pow(1.0-t,1.39)
	var shelf := spine*0.073+sheet*0.036 + sin(t*17.4+a*3.88)*0.021
	var crown := (0.044*sin(a*3.0+0.89)+0.034*_fold(a*7.0)+0.024*sin(a*13.0))
	var gouge := 0.0
	for i in CHANNELS.size():
		if t < 1.0-float(REACHES[i])-0.03:
			continue
		var d := absf(wrapf(a-_course(i,t),-PI,PI))
		gouge = maxf(gouge,0.029*(1.0-smoothstep(0.021,0.106,d)))
	var y := height*(nominal + shelf*sin(t*PI) + crown*smoothstep(0.78,1.0,t) - gouge)
	return Vector3(cos(turn)*radial,y,sin(turn)*radial)


static func _fold(a: float) -> float:
	var triangle := 1.0-4.0*absf(fposmod(a,TAU)/TAU-0.5)
	return signf(triangle)*pow(absf(triangle),1.45)


static func _course(i: int,t: float) -> float:
	return float(CHANNELS[i]) + (sin(t*6.3+float(i)*1.63)*0.089
		+ sin(t*15.6+float(i)*0.78)*0.053)*(0.45+0.55*(1.0-t))


## Exact triangle on the generated mesh, rather than an independent cone formula.
func _on_skin(t_: float,a: float) -> Vector3:
	var t := clampf(t_,0.0,1.0)*RINGS
	var af := fposmod(a,TAU)*SECTORS/TAU
	var i := floori(af)
	var row := mini(RINGS-1,floori(t))
	var u := af-i
	var v := t-row
	var j := (i+1)%SECTORS
	var best := row*SECTORS
	var s0 := _skin[best+i]
	var s1 := _skin[best+j]
	var s2 := _skin[best+i+SECTORS]
	var s3 := _skin[best+j+SECTORS]
	if u+v < 1.0:
		return s0+(s1-s0)*u+(s2-s0)*v
	return s3+(s2-s3)*(1.0-u)+(s1-s3)*(1.0-v)


func _rivers() -> void:
	var st := _surface()
	for i in CHANNELS.size():
		var start := 1.0-float(REACHES[i])
		var scale := base_r/60.0
		var width := (0.92 if i%3==1 else 0.60+float(i%3)*0.12)*scale
		_run(st,i,1.0,start,width,0.0)
		if i in [0,1,2,4,7]:
			_run(st,i,0.68+sin(i)*0.085,start+0.04,width*0.47,0.24*(-1 if i%2==0 else 1))
	_mesh(st,_lava,"ConformingBranchedLava")


func _run(st: SurfaceTool,i: int,top: float,to: float,width: float,split: float) -> void:
	var rows := PackedVector3Array()
	const STEPS := 94
	const CROSS := 5
	for j in STEPS+1:
		var u := float(j)/STEPS
		var t := lerpf(top,to,u)
		var a := _course(i,t)+split*pow(u,0.71)*(1.0+0.22*sin(u*12.1+i))
		var w := width*(0.68+0.30*sin(i+u*29.0)+0.21*sin(i*1.8+u*41.0))
		w *= 1.0-smoothstep(0.63,1.03,u)
		w = maxf(width*0.10,w)
		var center := _on_skin(t,a)
		var r := maxf(1.0,center.length_squared()-center.y*center.y)
		for k in CROSS:
			var s := (float(k)/(CROSS-1)*2.0-1.0)
			var ang := a+w*s/sqrt(r)
			var v := _on_skin(t,ang)
			# Small outward bias prevents z-fighting between differently
			# tessellated lava and basalt while keeping thin streams seated.
			var normal := Vector3(v.x, sqrt(r)*0.34,v.z).normalized()
			v += normal * maxf(0.27,base_r*0.0052)
			rows.append(v)
	for j in STEPS:
		for k in CROSS-1:
			var a := j*CROSS+k
			for v: int in [a,a+CROSS,a+1,a+1,a+CROSS,a+CROSS+1]:
				st.set_uv(Vector2(float(v%CROSS)/(CROSS-1),float(v/CROSS)/STEPS))
				st.add_vertex(rows[v])


static func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


func _mesh(st: SurfaceTool,mat: Material,label: String) -> void:
	st.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=st.commit()
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


static func _rock_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,row: int,side: int,inside := false) -> void:
	var shade := 0.43+0.20*sin(side*0.56+row*0.19)+0.12*sin(row*1.23-side*1.07)
	if inside:
		shade -= 0.11
	for p: Vector3 in [a,b,c]:
		st.set_color(Color(shade,float(row)/RINGS,1.0 if inside else 0.0))
		st.add_vertex(p)


const BASALT_SHADER := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform float feature_scale = 1.0;
varying vec3 mountain;
varying vec3 local_normal;
float h(vec3 p){p=fract(p*0.31831+vec3(0.17,0.21,0.19))*17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec3 relief_normal(vec3 s,vec3 base,float h) {
	vec3 dx=dFdx(s),dy=dFdy(s);
	vec3 rx=cross(dy,base),ry=cross(base,dx);
	float det=dot(dx,rx);
	vec3 bump=(rx*dFdx(h)+ry*dFdy(h))*(sign(det)/max(abs(det),0.00008));
	float strength=1.0/(1.0+0.85*length(bump));
	return normalize(base-bump*strength);
}
void vertex(){ mountain=VERTEX/feature_scale; local_normal=NORMAL; }
void fragment(){
	vec3 p=mountain;
	float folded=n(p*vec3(0.31,0.15,0.31));
	float clinker=n(p*vec3(0.78,0.53,0.86));
	float soot=n(p*vec3(0.16,0.12,0.17));
	float grit=n(p*3.7);
	float strata=p.y*0.71+p.x*0.12-p.z*0.17+folded*2.19;
	float crevice=1.0-smoothstep(0.034,max(0.13,fwidth(strata)*1.22),abs(fract(strata)-0.51));
	float cooled_rim=1.0-smoothstep(0.044,0.235,abs(fract(strata)-0.665));
	float radial_cut=abs(fract(p.x*0.24+p.z*0.28-p.y*0.09+folded*0.71)-0.48);
	float slot=(1.0-smoothstep(0.018,0.14,radial_cut))*smoothstep(0.32,0.68,clinker);
	float slabs=smoothstep(0.41,0.73,clinker*0.53+folded*0.47);
	vec3 ash=vec3(0.217,0.201,0.189);
	vec3 dark=vec3(0.088,0.080,0.077);
	vec3 oxide=vec3(0.227,0.157,0.113);
	vec3 col=mix(dark,ash,clamp(0.28+slabs*0.51+COLOR.r*0.30-soot*0.17,0.0,1.0));
	col=mix(col,oxide,smoothstep(0.46,0.84,folded)*0.28+COLOR.b*0.32);
	float fractures=crevice*smoothstep(0.22,0.76,clinker*0.63+folded*0.37);
	// Fall deposits favor shallow pockets and the spill side of the summit.
	// Bare ribs keep their dark sheen; fine ash softens and fills seams in
	// bands that peel apart rather than one painted black line at the rim.
	vec3 world_slope=normalize(local_normal);
	float shallow=smoothstep(.22,.76,abs(world_slope.y));
	vec2 radius_dir=normalize(p.xz+vec2(.001));
	float windward=.5+.5*dot(radius_dir,vec2(-.32,-.947));
	float lee=smoothstep(.24,.82,windward*.42 + soot*.40 + folded*.18);
	float falloff=smoothstep(.15,.37,COLOR.g)*(1.-smoothstep(.77,1.04,COLOR.g));
	float scallop=smoothstep(.29,.72,folded*.39+clinker*.47+soot*.14);
	float mantle=clamp(lee*falloff*(.18+shallow*.72)*scallop,0.,.85)*(1.-COLOR.b*.99);
	float q=1.-smoothstep(.0,.11,abs(fract(strata*.57+soot*.15)-.4));
	vec3 gritly = col*(0.80+0.24*clinker+0.16*grit-fractures*.29-slot*.23+cooled_rim*.09);
	vec3 cinder = mix(vec3(.21,.205,.20),vec3(.34,.32,.285),soot*.48+folded*.32);
	cinder*=.93+grit*.135-clinker*.055;
	gritly=mix(gritly,cinder,mantle*.90);
	// The lip itself is visibly oxidized in recesses, but never glows
	// apart from the continually existing lava mesh below.
	float baked=smoothstep(.76,.985,COLOR.g)*(1.-mantle)*(.25+q*.38)*folded;
	ALBEDO=gritly+baked*vec3(.081,.028,.009);
	float relief=(clinker*.10+folded*.155+cooled_rim*slabs*.15-fractures*.20-slot*.18)*feature_scale;
	relief=mix(relief,relief*.37+grit*.025*feature_scale,mantle);
	NORMAL=relief_normal(VERTEX,normalize(NORMAL),relief);
	// No new lights, particles, mesh or texture pass.
	EMISSION=ALBEDO*(.070+.055*clinker);
	ROUGHNESS=min(.995,.94-.10*clinker+.05*crevice+mantle*.071);
	SPECULAR=mix(.26,.09,mantle);
}
"""


const HEAT_SHADER := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform bool vent = false;
float h(vec2 p){return fract(sin(dot(p,vec2(47.31,157.83)))*43758.5453);}
float n(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 uv=UV;
	float side=abs(uv.x*2.0-1.0);
	float drift=n(vec2(uv.x*5.4,uv.y*21.0-TIME*0.51));
	float ripped=n(vec2(uv.x*9.0,uv.y*78.0+TIME*0.87));
	float flow=n(vec2(uv.x*2.2+drift*0.62,uv.y*41.0-TIME*0.57));
	float hot=(1.0-smoothstep(0.18,0.97,side+drift*0.28-0.11))*smoothstep(0.13,0.78,flow+0.20);
	hot*=1.0-smoothstep(0.82,1.07,uv.y)*0.51;
	if(vent){
		float cells=smoothstep(0.28,0.74,n(uv*16.0+vec2(TIME*0.09,TIME*0.05)));
		float edge=smoothstep(0.60,0.94,length(uv-0.5)*2.0);
		hot=mix(0.24+cells*0.51,0.13,edge);
		ripped=n(uv*24.0-TIME*0.07);
	}
	vec3 burnt=vec3(0.054,0.017,0.010);
	vec3 orange=vec3(0.92,0.15,0.008);
	vec3 ember=vec3(1.0,0.49,0.040);
	float alarm=smoothstep(0.12,0.79,hot);
	vec3 heat=mix(orange,ember,smoothstep(0.32,0.93,hot));
	ALBEDO=mix(burnt,heat,alarm*0.65);
	EMISSION=heat*(alarm*1.35 + hot*(0.23+ripped*0.17));
	ROUGHNESS=mix(0.89,0.38,hot);
}
"""


## Mount Gloom's persistent ashy updraft. Render as individually textured
## parcels, with airborne ash emitted by a native particle system.
const STORM_PARTICLES := preload("res://scripts/gloom_storm_particles.gd")
const WIND := Vector3(-0.30,0.0,-0.954)
const ACROSS := Vector3(-0.954,0.0,0.30)
const BILLOWS := 23
var _smoke_root: Node3D
var _puffs: Array[MeshInstance3D] = []
var _weather_scale := 1.0
var _plume_clock := 0.0


func _smoke() -> Node3D:
	var root := Node3D.new()
	root.name="Smoke"
	root.position.y=height+5.0 # world y242 at Gloom, y283 on the large scenic cone
	_smoke_root=root
	_weather_scale=maxf(1.0,pow(base_r/60.0,0.67))
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var shader:=Shader.new()
	shader.code=PLUME_SHADER
	var count  := BILLOWS if base_r<=100.0 else 17
	for i in count:
		var lobe:=MeshInstance3D.new()
		lobe.name="RollingAsh%02d" % i
		lobe.mesh=quad
		lobe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lobe.extra_cull_margin=24.0*_weather_scale
		var m:=ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("seed",float(i)*6.917+1.21)
		lobe.material_override=m
		root.add_child(lobe)
		_puffs.append(lobe)
	STORM_PARTICLES.updraft(root,WIND,_weather_scale,base_r<=100.0)
	_update_ash()
	return root


func _process(delta: float) -> void:
	if _smoke_root==null:
		return
	_plume_clock=fposmod(_plume_clock+delta,1855.0)
	_update_ash()


func _plume_center(age: float) -> Vector3:
	var drift := pow(age,1.83)
	return Vector3.UP*(-2.50+70.0*pow(age,0.76))+WIND*(78.0*drift)


func _update_ash() -> void:
	for i in _puffs.size():
		# Irregular release intervals break the 'string of smoke spheres' read.
		var phase := (float(i)+0.36*sin(i*2.11))/float(_puffs.size())
		var a := fposmod(_plume_clock/24.0+phase,1.0)
		var billow:=_puffs[i]
		var roll := i*2.47+a*6.2
		var bulge := smoothstep(0.05,0.74,a)
		var breadth := 4.8 + 30.5*pow(a,0.77)
		var parcel := _plume_center(a)
		parcel += ACROSS*(sin(roll)*bulge*10.1+sin(roll*0.53)*a*4.5)
		parcel += WIND*cos(roll*1.13)*bulge*4.6
		parcel.y += sin(roll*0.82)*(0.52+bulge*4.2)
		billow.position=parcel*_weather_scale
		billow.scale=Vector3(breadth*(0.86+0.22*cos(i*1.78)),breadth*(1.27-0.23*a),1.0)*_weather_scale
		var mat:=billow.material_override as ShaderMaterial
		mat.set_shader_parameter("age",a)
		mat.set_shader_parameter("roll",sin(roll)*0.57-a*0.48)


const PLUME_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float roll = 0.0;
float hash21(vec2 p){return fract(sin(dot(p,vec2(53.83,131.93)))*43758.5453);}
float billow(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p){
	return billow(p)*0.60+billow(p*2.03+0.39)*0.28+billow(p*4.31-1.17)*0.12;
}
void vertex(){
	vec3 at=MODEL_MATRIX[3].xyz;
	vec3 east=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec2 xy=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	xy=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*xy;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(at+east*xy.x+up*xy.y,1.0)).xyz;
}
void fragment(){
	vec2 p=(UV-0.5)*2.0;
	vec2 warp = vec2(seed+age*1.72,seed*0.46-age*1.31);
	float outline=cloud(p*2.84+warp);
	float bulges=max(1.0-length(p*vec2(1.02,0.94)),
		max(0.63-length(p-vec2(-0.32,0.22)),0.59-length(p-vec2(0.44,-0.12))));
	float teeth=(outline-0.53)*(0.68+age*0.48);
	float body=smoothstep(0.03,0.55,bulges+teeth)
		*(1.0-smoothstep(0.90,1.26,length(p)));
	float mixage=smoothstep(0.18,0.88,age);
	float entrance=smoothstep(0.0,0.075,age);
	float depart=1.0-smoothstep(0.77,1.0,age);
	float current=cloud(p*3.38+vec2(0.13,0.52)+warp);
	float edge=clamp(0.58+(outline-current)*1.54-p.y*0.17,0.0,1.0);
	vec3 deep=vec3(0.163,0.133,0.123);
	vec3 ash=vec3(0.46,0.435,0.407);
	vec3 dust=mix(deep,ash,edge*0.55+mixage*0.24+current*0.13);
	dust=mix(dust,vec3(0.41,0.23,0.135),
		smoothstep(0.21,0.88,outline)*0.27*(1.0-smoothstep(0.0,0.27,age)));
	ALBEDO=dust;
	ALPHA=body*(0.56+current*0.34)*entrance*depart*(0.92-mixage*0.28);
}
"""
