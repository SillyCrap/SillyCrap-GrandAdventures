extends RefCounted
## Fractured shoulders around the old Gloom pad. This art follows the
## top of the pad but never moves its existing ground or hazard bodies.
static var _shale: ShaderMaterial

const BASALT := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform vec3 origin=vec3(-205,172,-905);
uniform float rim=0.0;
uniform sampler2D stone_color:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D stone_n:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 nn;
float hash(vec3 k) { return fract(sin(dot(k,vec3(127.1,311.7,83.3))) * 43758.5453); }
float mass(vec3 k) {
	vec3 i=floor(k);
	vec3 f=fract(k); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec3 relief_normal(vec3 s,vec3 base,float h) {
	vec3 dx=dFdx(s),dy=dFdy(s);
	vec3 rx=cross(dy,base),ry=cross(base,dx);
	float det=dot(dx,rx);
	vec3 bump=(rx*dFdx(h)+ry*dFdy(h))*(sign(det)/max(abs(det),0.00008));
	float strength=1.0/(1.0+0.85*length(bump));
	return normalize(base-bump*strength);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-origin;
	nn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 q=p*vec3(0.73,1.01,0.64);
	vec3 n=normalize(nn);
	vec3 w=pow(abs(n),vec3(4.0));
	w/=max(dot(w,vec3(1.0)),0.001);
	float ash=mass(q*0.27+vec3(0.7,9.1,2.0));
	float grain=mass(q*4.65);
	float ridged=mass(q*1.7 + ash*0.61);
	vec3 warped=q+vec3(ash*.74,ridged*.15,ash*.92);
	vec3 diffuse_tex=texture(stone_color,warped.zy*0.32).rgb*w.x
		+ texture(stone_color,warped.xz*0.35).rgb*w.y + texture(stone_color,warped.xy*0.39).rgb*w.z;
	vec2 sx=texture(stone_n,warped.zy*0.41).rg*2.0-1.0;
	vec2 sy=texture(stone_n,warped.xz*0.45).rg*2.0-1.0;
	vec2 sz=texture(stone_n,warped.xy*0.51).rg*2.0-1.0;
	float strat=p.y*0.78+p.z*0.037+ash*0.79+p.x*0.091;
	float seam=1.0-smoothstep(0.049,max(0.14,fwidth(strat)*1.3),abs(fract(strat)-0.47));
	float bare=smoothstep(0.24,0.74,abs(n.x)*0.45+abs(n.z)*0.55+ridged*0.45);
	float line=abs(fract(p.x*0.30-p.z*0.25+p.y*0.13+ash*0.36)-0.49);
	float shatter=(1.0-smoothstep(0.018,0.147,line))*smoothstep(0.29,0.71,ridged)*bare;
	float join=seam*smoothstep(0.31,0.75,ridged)*(0.48+bare*0.52);
	float ledge=(1.0-smoothstep(0.060,0.248,abs(fract(strat)-0.64)))*ridged;
	vec3 col=mix(vec3(0.067,0.056,0.052),vec3(0.243,0.199,0.170),ash);
	col=mix(col,diffuse_tex*vec3(0.64,0.54,0.46),0.48);
	col*=mix(vec3(1.0),COLOR.rgb*1.49,rim)*(.84+grain*.21-join*.36-shatter*0.22+ledge*0.13);
	// Warm oxidation sits in protected cracks; silver-grey ash stays matte.
	col+=ledge*vec3(0.019,0.011,0.006)*(0.47+bare*0.53);
	ALBEDO=col;
	ROUGHNESS=0.91+grain*0.075;
	SPECULAR=0.17;
	vec3 bumps=vec3(0.0,sx.y,sx.x)*w.x+vec3(sy.x,0,sy.y)*w.y+vec3(sz.x,sz.y,0)*w.z;
	vec3 mapped=normalize((VIEW_MATRIX*vec4(normalize(n+(bumps-n*dot(n,bumps))*0.47),0.0)).xyz);
	if(dot(mapped,NORMAL)<0.0) mapped=-mapped;
	NORMAL=relief_normal(VERTEX,mapped,(ledge*.11-join*.16-shatter*.105+ridged*.11)*(0.48+bare*0.52));
}
"""


static func rock(origin: Vector3, edge := false) -> Material:
	if _shale == null:
		var sh := Shader.new()
		sh.code=BASALT
		_shale=ShaderMaterial.new()
		_shale.shader=sh
		_shale.set_shader_parameter("stone_color",Mats.stone_texture())
		var nm := Mats.painted("rock_n")
		if nm == null:
			nm=Mats.fiber_finish(false).normal_texture
		_shale.set_shader_parameter("stone_n",nm)
	var m := _shale.duplicate() as ShaderMaterial
	m.set_shader_parameter("origin",origin)
	m.set_shader_parameter("rim",1.0 if edge else 0.0)
	return m


static func plateau(parent: Node3D, c: Vector3, radius: float, towards_peak: Vector3) -> void:
	var root := Node3D.new()
	root.name="FracturedBasaltPlateau"
	root.position=c
	parent.add_child(root)
	var plate := SurfaceTool.new()
	plate.begin(Mesh.PRIMITIVE_TRIANGLES)
	const EDGES := 88
	var rims: Array[PackedVector3Array] = []
	for band in 6:
		var row:=PackedVector3Array()
		var t:=float(band)/5.0
		for i in EDGES:
			var a:=TAU*float(i)/EDGES
			var cut:=sin(a*7.0+0.4)*0.61+sin(a*17.0)*0.35
			# The last ring breaks at the shoulder. The actual route is
			# on the underlying terrain, never on an art-only projection.
			var rr:float=radius*0.98*t+cut*t*t
			var brow:=minf(0.105,(0.05+0.055*sin(a*10.0+band)+0.027*cos(a*17.0))*t)
			row.append(Vector3(cos(a)*rr,0.079+brow,sin(a)*rr))
		rims.append(row)
	for i in EDGES:
		var n:=posmod(i+1,EDGES)
		for band in rims.size()-1:
			var a:=rims[band][i]
			var b:=rims[band][n]
			var x:=rims[band+1][i]
			var y:=rims[band+1][n]
			_quad(plate,a,b,x,y,Color(0.56,0.46,0.41).lightened(0.13+0.09*cos(i*0.6+band)))
	for i in EDGES:
		var j := posmod(i+1,EDGES)
		var a := rims[-1][i]
		var b := rims[-1][j]
		var dir := Vector3(a.x,0,a.z).normalized()
		var d := absf(dir.dot(towards_peak))
		# Rock footing breaks away from the dock and rear mine-mouth axes
		# so the silhouette gains weight without blocking either approach.
		if d > 0.89:
			continue
		var crumble := 1.7+4.8*maxf(0.0,sin(i*0.29+0.8))+2.0*absf(sin(i*1.41))
		var step_a:=a+dir*(0.24+0.22*sin(i*0.56))-Vector3.UP*(0.68+crumble*0.24)
		var step_b:=b+dir*(0.12+0.3*cos(i*0.41))-Vector3.UP*(0.74+crumble*0.33)
		var base_a:=a-dir*(0.75+0.35*sin(i*0.72))-Vector3.UP*crumble
		var base_b:=b-dir*(0.62+0.27*cos(i*0.58))-Vector3.UP*(crumble+0.64)
		_quad(plate,a,b,step_a,step_b,Color(0.48,0.39,0.35))
		_quad(plate,step_a,step_b,base_a,base_b,Color(0.41,0.35,0.32))
	_mount(root,plate,rock(c,true),"LayeredPlateauBeds")
	var outcrops:=SurfaceTool.new()
	outcrops.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		var a:=TAU*(float(i)+0.41)/15.0
		var dir:=Vector3(cos(a),0,sin(a))
		if absf(dir.dot(towards_peak))>0.72:continue
		var rr:=radius*(0.78+0.14*absf(cos(i*1.39)))
		var footing:=dir*rr-Vector3.UP*0.10
		var height:=0.49+0.95*pow(absf(sin(i*2.11)),2.0)
		_scar(outcrops,footing,0.82+0.25*cos(i*1.97),height,a,i)
	_mount(root,outcrops,rock(c,true),"CollapsedRimSlates")


static func _scar(st: SurfaceTool, c: Vector3, w: float, h: float, drift: float, id: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for band in 4:
		var f:=float(band)/3.0
		var row:=PackedVector3Array()
		for j in 7:
			var a:=TAU*float(j)/7.0+drift
			var r:=w*(1.04-0.77*f)*(0.75+0.31*sin(float(j)*2.03+band*0.79+id))
			row.append(c+Vector3(cos(a)*r, f*h+0.08*sin(a*3.0)*sin(f*PI), sin(a)*r*0.67)+Vector3(0.24,0,-0.09)*f)
		rings.append(row)
	for band in 3:
		for j in 7:
			var n:=posmod(j+1,7)
			_quad(st,rings[band][j],rings[band][n],rings[band+1][j],rings[band+1][n],
				Color(0.60,0.53,0.49).darkened(absf(sin(j*3.22+band*0.5+id))*0.23))
	for j in 7:
		_tri(st,c+Vector3(0.24,h*1.03,-0.09),rings[3][posmod(j+1,7)],rings[3][j],Color(0.61,0.53,0.46))


static func run(parent: Node3D, center: Vector3, points: PackedVector3Array, lava: Material) -> void:
	var ribbon:=SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var banks:=SurfaceTool.new()
	banks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size()-1:
		var a:=points[i]
		var b:=points[i+1]
		var side:=_side(points,i)
		var next:=_side(points,i+1)
		var r:=_width(i)
		var s:=_width(i+1)
		var al:=a-side*r
		var ar:=a+side*r
		var bl:=b-next*s
		var br:=b+next*s
		_quad(ribbon,al,bl,ar,br,Color.WHITE)
		for k in [-1.0,1.0]:
			var sign_:=float(k)
			var root_a:=a+side*sign_*(r-0.016)-Vector3.UP*0.065
			var root_b:=b+next*sign_*(s-0.016)-Vector3.UP*0.065
			var top_a:=root_a+side*sign_*(0.18+0.17*absf(cos(i*1.6+k)))+Vector3.UP*(0.16+absf(sin(i*2.1+k))*0.17)
			var top_b:=root_b+next*sign_*(0.18+0.17*absf(cos((i+1)*1.6+k)))+Vector3.UP*(0.16+absf(sin((i+1)*2.1+k))*0.17)
			var out_a:=top_a+side*sign_*(0.29+absf(cos(i*0.51))*0.32)-Vector3.UP*0.22
			var out_b:=top_b+next*sign_*(0.29+absf(cos((i+1)*0.51))*0.32)-Vector3.UP*0.22
			_quad(banks,root_a,root_b,top_a,top_b,Color(0.47,0.35,0.27))
			_quad(banks,top_a,top_b,out_a,out_b,Color(0.61,0.48,0.40))
	_mount(parent,ribbon,lava,"MoltenRunThroughStoneCut")
	_mount(parent,banks,rock(center,true),"RaisedBlackLavaBanks")


static func _side(path: PackedVector3Array,i: int) -> Vector3:
	var d:=path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]
	d.y=0
	return d.normalized().cross(Vector3.UP)


static func _width(i: int) -> float:
	return 0.79 + 0.26*sin(float(i)*1.67) + 0.10*cos(float(i)*0.83)


static func _quad(st: SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	_tri(st,a,b,c,color)
	_tri(st,b,d,c,color.darkened(0.027))


static func _tri(st: SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	if (b-a).cross(c-a).length_squared()<0.00000001:return
	for q:Vector3 in [a,b,c]:
		st.set_color(color)
		st.set_uv(Vector2(q.x+q.y*.41,q.z+q.y*.71)*0.29)
		st.add_vertex(q)


static func _mount(parent: Node3D,st:SurfaceTool,mat:Material,label:String)->void:
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=mat
	mesh.name=label
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
