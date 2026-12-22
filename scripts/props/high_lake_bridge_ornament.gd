extends Node3D
## Silhouette details anchored to the bridge itself, not to an estimated
## world surface. They remain outside the playable parapets.
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
var _bridge:Node3D
const CLOTH:="""shader_type spatial;
render_mode cull_disabled;
uniform vec4 cloth_tint:source_color;
uniform float phase=0.;
varying vec2 weave_uv;
void vertex(){
	weave_uv=UV;
	float free_end=pow(clamp(UV.y,0.0,1.0),1.6);
	VERTEX.x+=free_end*(.045*sin(TIME*2.1+UV.y*6.+UV.x*5.+phase)+.036*sin(TIME*3.8+UV.x*13.));
	VERTEX.z+=free_end*.033*sin(TIME*2.3+UV.y*4.0+phase);
}
void fragment(){
	float warp=.5+.5*sin(UV.x*218.);
	float weft=.5+.5*cos(UV.y*302.);
	float hem=max(1.-smoothstep(.04,.08,UV.x),smoothstep(.92,.96,UV.x));
	float stripe=smoothstep(.085,.11,UV.x)*(1.-smoothstep(.13,.155,UV.x))
		+smoothstep(.845,.87,UV.x)*(1.-smoothstep(.89,.915,UV.x));
	float center=length((UV-vec2(.5,.43))*vec2(1.,1.6));
	float emblem=(1.-smoothstep(.014,.028,abs(center-.185)))*(1.-smoothstep(.11,.19,abs(UV.y-.43)));
	vec3 woven=cloth_tint.rgb*(.87+.08*warp+.08*weft);
	ALBEDO=mix(woven,vec3(.58,.36,.10),clamp(hem*.56+stripe*.83+emblem*.77,0.,1.));
	ROUGHNESS=.94;
	SPECULAR=.13;
}
"""

func build(bridge:Node3D)->Node3D:
	name="HighLakeBridgeCarpentryAndBanners"
	_bridge=bridge
	var wood:=PAINT.new()
	var metal:=PAINT.new()
	var snow:=PAINT.new()
	var cord:=PAINT.new()
	_hoist(-4.25,1.,wood,metal,snow,cord)
	_hoist(4.45,-1.,wood,metal,snow,cord)
	for side:float in [-1.,1.]:
		for i:int in 3:
			var z:float=[-6.05,0.0,6.12][i]
			_banner(z,side,i,wood,cord)
	wood.install(self,"TimberHoistJoinery",Mats.dark_wood(),true)
	metal.install(self,"ForgedHoistPinsAndHooks",null,true)
	cord.install(self,"SuspendedHempCord",null,true)
	snow.install(self,"HoistSnowCaps",Mats.world_powder_shell(),true)
	set_meta("bridge_hoists",2)
	set_meta("wind_banners",6)
	return self

func _at(x:float,y:float,z:float)->Vector3:
	# Convert the established 22 m design coordinate into the 40 m
	# bridge curve, following the builder's own local warp.
	return _bridge._warp(Vector3(x,y,z))

func _hoist(z:float,side:float,wood,metal,snow,cord)->void:
	var stain:=Color("#77513a")
	var binding:=Color("#57412c")
	var iron:=Color("#575351")
	# The triangular support arms terminate in the stone parapet below.
	var bracket:=_at(side*3.38,.15,z)
	var platform:=_at(side*4.00,.72,z)
	for dz:float in [-.34,.34]:
		wood.beam(_at(side*3.38,-.25,z+dz),_at(side*4.32,.62,z+dz),.18,.21,binding)
		wood.beam(_at(side*3.15,.64,z+dz),_at(side*4.37,.64,z+dz),.20,.16,stain)
	for i in 5:
		wood.box(platform+Vector3(0.,.04,(i-2)*.21),Vector3(1.1,.11,.197),stain.lightened(i*.028))
	metal.box(bracket,Vector3(.23,.25,.26),iron)
	var base:=_at(side*4.05,.83,z)
	var head:=base+Vector3.UP*2.71
	var tip:=head+Vector3.RIGHT*side*1.54+Vector3.UP*.33
	wood.beam(base,head,.21,.22,stain)
	wood.beam(head-Vector3.RIGHT*side*.43,tip,.19,.20,stain)
	wood.beam(base+Vector3.UP*.93,tip-Vector3.RIGHT*side*.37,.14,.15,binding)
	for p:Vector3 in [head,tip,base+Vector3.UP*.93]:
		metal.box(p,Vector3(.24,.25,.24),iron)
	snow.box(head+Vector3.UP*.135,Vector3(.24,.055,.24),Color.WHITE)
	snow.beam(head+Vector3.UP*.13,tip+Vector3.UP*.13,.19,.055,Color.WHITE)
	# A pulley wheel and doubled hemp falls stay above the lower rail.
	for k:int in 12:
		var a:=TAU*float(k)/12.;var b:=TAU*float(k+1)/12.
		metal.beam(tip+Vector3(0.,cos(a)*.155,sin(a)*.155),tip+Vector3(0.,cos(b)*.155,sin(b)*.155),.055,.046,iron)
	var hook:=tip-Vector3.UP*3.43
	cord.beam(tip-Vector3.UP*.11+Vector3.FORWARD*.07,hook+Vector3.FORWARD*.07,.040,.040,Color("#77654c"))
	cord.beam(tip-Vector3.UP*.11-Vector3.FORWARD*.07,hook-Vector3.FORWARD*.07,.040,.040,Color("#7f7055"))
	metal.beam(hook,hook-Vector3.UP*.22,.067,.066,iron)
	metal.beam(hook-Vector3.UP*.22,hook-Vector3.UP*.25+Vector3.RIGHT*side*.14,.067,.066,iron)

func _banner(z:float,side:float,index:int,wood,cord)->void:
	var a:=_at(side*3.80,.42,z)
	var pole_z:=Vector3(0.,0.,.74)
	wood.beam(a-pole_z,a+pole_z,.095,.095,Color("#62452f"))
	for q:float in [-.64,.64]:
		cord.beam(a+Vector3(0.,-.04,q),a+Vector3(0.,-.22,q),.035,.035,Color("#7c674b"))
	var sh:=Shader.new()
	sh.code=CLOTH
	var mat:=ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("cloth_tint",[Color("#984d36"),Color("#b88a3f"),Color("#8c4537")][index])
	mat.set_shader_parameter("phase",index*1.22+side*.91)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W:=8
	const H:=24
	var points:=PackedVector3Array()
	for j in H+1:
		for i in W+1:
			var u:=float(i)/W;var v:=float(j)/H
			var bottom:=.27*(1.-absf(2.*u-1.))
			points.append(Vector3(side*(.07+.065*sin(u*TAU*2.4))*v,-.18-v*(2.38+bottom),lerpf(-.59,.59,u)*(1.-.10*v)))
	for j in H:
		for i in W:
			var k:=j*(W+1)+i
			for ix in [k,k+1,k+W+1,k+1,k+W+2,k+W+1]:
				st.set_uv(Vector2(float(ix%(W+1))/W,float(floori(float(ix)/(W+1)))/H))
				st.add_vertex(points[ix])
	st.generate_normals()
	var banner:=MeshInstance3D.new()
	banner.name="WindBanner%d_%d"%[int(side),index]
	banner.mesh=st.commit()
	banner.material_override=mat
	banner.position=a
	banner.custom_aabb=banner.mesh.get_aabb().grow(.24)
	banner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banner)
