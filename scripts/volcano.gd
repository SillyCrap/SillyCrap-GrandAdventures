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
float h(vec3 p){p=fract(p*0.31831+vec3(0.17,0.21,0.19))*17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){mountain=VERTEX/feature_scale;}
void fragment(){
	vec3 p=mountain;
	float folded=n(p*vec3(0.31,0.15,0.31));
	float clinker=n(p*vec3(0.78,0.53,0.86));
	float soot=n(p*vec3(0.16,0.12,0.17));
	float grit=n(p*3.7);
	float strata=p.y*0.71+p.x*0.12-p.z*0.17+folded*2.19;
	float crevice=1.0-smoothstep(0.045,max(0.16,fwidth(strata)*1.22),abs(fract(strata)-0.51));
	float slabs=smoothstep(0.41,0.73,clinker*0.53+folded*0.47);
	vec3 ash=vec3(0.217,0.201,0.189);
	vec3 dark=vec3(0.088,0.080,0.077);
	vec3 oxide=vec3(0.227,0.157,0.113);
	vec3 col=mix(dark,ash,clamp(0.28+slabs*0.51+COLOR.r*0.30-soot*0.17,0.0,1.0));
	col=mix(col,oxide,smoothstep(0.46,0.84,folded)*0.28+COLOR.b*0.32);
	float fractures=crevice*smoothstep(0.22,0.76,clinker*0.63+folded*0.37);
	ALBEDO=col*(0.81+0.24*clinker+0.16*grit-fractures*0.30);
	// Retain shaded rock detail without lighting the scenery or changing world fog.
	EMISSION=ALBEDO*(0.070+0.055*clinker);
	ROUGHNESS=0.94-0.10*clinker+0.05*crevice;
	SPECULAR=0.26;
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


## The smoke plume: big soft puffs rising and drifting.
func _smoke() -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.name = "Smoke"
	p.amount = 40; p.lifetime = 26.0; p.preprocess = 26.0
	p.position.y = height + 5.0
	p.visibility_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 700, 800))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.35, 1, 0.1); pm.spread = 12.0
	pm.initial_velocity_min = 9.0; pm.initial_velocity_max = 14.0
	pm.gravity = Vector3(1.2, 0.6, 0.3)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 18.0
	pm.scale_min = 1.0; pm.scale_max = 1.6
	var curve := Curve.new(); curve.add_point(Vector2(0, 0.5)); curve.add_point(Vector2(1, 2.4))
	var ct := CurveTexture.new(); ct.curve = curve; pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.35, 0.3, 0.3, 0.0)); grad.set_color(1, Color(0.55, 0.53, 0.55, 0.0))
	grad.add_point(0.12, Color(0.3, 0.27, 0.27, 0.75)); grad.add_point(0.7, Color(0.5, 0.48, 0.5, 0.45))
	var gt := GradientTexture1D.new(); gt.gradient = grad; pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	q.material = m
	p.draw_pass_1 = q
	return p


static func _puff() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for yy in n:
		for xx in n:
			var d := Vector2(xx - n * 0.5, yy - n * 0.5).length() / (n * 0.5)
			img.set_pixel(xx, yy, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.6)))
	return ImageTexture.create_from_image(img)
