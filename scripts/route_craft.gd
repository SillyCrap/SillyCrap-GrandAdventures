extends RefCounted
## A few small, authored profiles for objects players see at arm's length.
## All mesh pieces go into the existing static landmark batches.

static var _finish: Shader
static var _palette: Dictionary = {}

static func material(kind: String) -> ShaderMaterial:
	if _palette.has(kind):return _palette[kind]
	if _finish == null:
		_finish = Shader.new()
		_finish.code = HAND_FINISH
	var m := ShaderMaterial.new()
	m.shader = _finish
	var settings: Array = {
		"clay": [Color("#592a25"),Color("#ab6650"),.75,.0,1.0],
		"slip": [Color("#5a372a"),Color("#bd815a"),.65,.0,1.0],
		"brass": [Color("#4b4029"),Color("#c49a5b"),.52,.47,.0],
		"jade": [Color("#284a39"),Color("#68956d"),.61,.0,.0],
		"stone": [Color("#62686a"),Color("#b2b1a3"),.95,.0,.0],
	}[kind]
	for i in 5:
		m.set_shader_parameter(["dark","light","rough","metal","clay"][i],settings[i])
	_palette[kind]=m
	return m


static func profile(art, where: Vector3, slices: Array, finish: Material, axes := Basis.IDENTITY,
		variation := .04, n := 16) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[PackedVector3Array]=[]
	for i in slices.size():
		var band:Vector2=slices[i]
		var points:=PackedVector3Array()
		for j in n:
			var a:=TAU*j/float(n)
			var r:=band.x*(1.0+variation*sin(a*3.0+.21*i)+variation*.50*cos(a*5.0-.13*i))
			points.append(Vector3(r*cos(a),band.y+variation*.015*sin(a*4.0),r*sin(a)))
		rings.append(points)
	for i in slices.size()-1:
		for j in n:
			var k:=(j+1)%n
			_tri(st,rings[i][j],rings[i+1][j],rings[i][k])
			_tri(st,rings[i][k],rings[i+1][j],rings[i+1][k])
	st.generate_normals()
	art._batch(st.commit(),finish,Transform3D(axes,where))


static func ore(art, where: Vector3, scale_: Vector3, seed_: float, finish: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var layers:Array[PackedVector3Array]=[]
	for k in 3:
		var ring:=PackedVector3Array()
		var f:=float(k)*.50
		for i in 7:
			var a:=TAU*i/7.0+seed_*.22+k*.16
			var rad:float=[.83,1.0,.51][k]
			rad*=1.0+.23*sin(i*2.74+seed_)+.11*cos(i*4.14+k*.7)
			ring.append(Vector3(cos(a)*rad+.32*f,f+.12*sin(i*2.87+k*.4+seed_),
				sin(a)*rad+.13*f)*scale_)
		layers.append(ring)
	for i in 7:
		var j:=(i+1)%7
		for k in 2:
			_tri(st,layers[k][i],layers[k+1][i],layers[k][j])
			_tri(st,layers[k][j],layers[k+1][i],layers[k+1][j])
		_tri(st,layers[2][i],Vector3(.26,.96,.18)*scale_,layers[2][j])
	st.generate_normals()
	art._batch(st.commit(),finish,Transform3D(Basis(Vector3.UP,seed_*.73),where))


static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)


const HAND_FINISH := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform vec3 dark : source_color = vec3(.20,.13,.09);
uniform vec3 light : source_color = vec3(.65,.41,.26);
uniform float rough = .78;
uniform float metal = 0.0;
uniform float clay = 0.0;
varying vec3 world_p;
varying vec3 world_n;
float brush_hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1011,.1196));
	q+=dot(q,q.yzx+23.17);
	return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(brush_hash(i),brush_hash(i+vec2(1,0)),f.x),
		mix(brush_hash(i+vec2(0,1)),brush_hash(i+1.),f.x),f.y);
}
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=vec2(world_p.x*.79+world_p.z*.61,world_p.y);
	float broad=wash(p*vec2(1.7,3.4)+vec2(world_p.z*1.23,-world_p.x*.24));
	float sweep=wash(vec2(p.x*6.9,p.y*(8.2+clay*16.4))+vec2(3.1,9.2));
	float grain=wash(p*vec2(54.1,47.7)+vec2(world_p.z*5.4,-world_p.x*3.6));
	float mp=max(length(dFdx(world_p)),length(dFdy(world_p)));
	grain=mix(grain,.48,smoothstep(.004,.026,mp));
	float stain=smoothstep(.2,.83,.73*broad+.22*sweep+.05*grain);
	vec3 n=normalize(world_n);
	float exposed=smoothstep(.02,.84,n.y);
	ALBEDO=mix(dark,light,clamp(stain*.86+exposed*.16,0.,1.))*(.92+.12*grain);
	ROUGHNESS=clamp(rough+.16*(grain-.5)-.07*exposed,.35,.98);
	EMISSION=ALBEDO*.035;
	METALLIC=metal;
	SPECULAR=.29;
}
"""
