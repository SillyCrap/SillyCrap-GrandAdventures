extends RefCounted
## The Watch Terrace looks beyond the north edge of the playable mountain.
## Two world-space cloud layers swallow the bases of the far ridges. Nothing
## here is a collider, a weather volume, or attached to either player's camera.

const PEAKS := [
	Vector4(-313,-1085,203,72), Vector4(-371,-1097,231,82),
	Vector4(-420,-1181,218,73), Vector4(-484,-1129,203,75),
	Vector4(-375,-1262,247,72), Vector4(-249,-1191,207,58),
	Vector4(-559,-1243,232,66)
]

static func attach(parent: Node3D) -> Node3D:
	var layer := Node3D.new()
	layer.name = "WatchTerraceCloudSea"
	parent.add_child(layer)
	var p := _mesh(layer,_ridges(),PEAK_SHADER,"DistantSnowteeth")
	p.position = -parent.global_position
	var shader := Shader.new()
	shader.code = CLOUD_SHADER
	for i in 2:
		var plane := PlaneMesh.new()
		plane.size = Vector2(792,480)
		plane.subdivide_width = 17
		plane.subdivide_depth = 13
		var m := ShaderMaterial.new()
		m.shader = shader
		m.render_priority = -4+i
		m.set_shader_parameter("tier", float(i))
		var n := MeshInstance3D.new()
		n.name = "LowerCloudDeck" if i==0 else "RollingCloudTop"
		layer.add_child(n)
		n.global_position = Vector3(-347,136.0+float(i)*22.0,-1249)
		n.mesh = plane
		n.material_override = m
		n.extra_cull_margin = 12.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bank_billows(layer)
	return layer


static func _bank_billows(layer: Node3D) -> void:
	# A few broad opaque-looking silhouettes break up the sheet where it
	# meets the horizon. This is one repeated mesh and no shadow pass.
	var mesh := SphereMesh.new()
	mesh.radial_segments = 9
	mesh.rings = 3
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = 12
	for i in 12:
		var center := Vector3(-245.0-i*15.7,151.0+sin(i*1.7)*4.0,-1082.0-i*6.2+cos(i*1.84)*16.0)
		var scale := Vector3(88.0+11.0*sin(i),27.0+6.0*cos(i*1.7),63.0+12.0*cos(i*1.3))
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(scale),center-layer.global_position))
	var puffs := MultiMeshInstance3D.new()
	puffs.name = "CloudCrests"
	puffs.multimesh = batch
	puffs.material_override = SkyClouds._puff_material()
	puffs.material_override.set_shader_parameter("lit",Color(.85,.90,.95))
	puffs.material_override.set_shader_parameter("shade",Color(.64,.71,.80))
	puffs.material_override.set_shader_parameter("opacity",0.72)
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.add_child(puffs)


static func _mesh(parent: Node3D, mesh: Mesh, code: String, label: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = mesh
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


static func _ridges() -> ArrayMesh:
	const ANGLES := 19
	const RINGS := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PEAKS.size():
		var peak: Vector4 = PEAKS[i]
		var rings: Array[PackedVector3Array] = []
		for j in RINGS:
			var t := float(j)/RINGS
			var ring := PackedVector3Array()
			for k in ANGLES:
				var a := TAU*float(k)/ANGLES
				var ridge := 1.0+sin(a*5.0+float(i)*0.91)*0.25 + sin(a*8.0-float(i)*0.72)*0.15
				var broken := 1.0 + sin(a*7.0 + j*1.7 + i)*0.12*sin(t*PI)
				var radius := peak.w*pow(1.0-t,0.81)*ridge*broken
				var y := lerpf(105.0,peak.z,t) + sin(a*3.0+float(i))*13.0*sin(t*PI)+cos(a*7.0-j*1.6)*5.8
				ring.append(Vector3(peak.x+cos(a)*radius+11.0*t,y,peak.y+sin(a)*radius*0.79-9.0*t))
			rings.append(ring)
		var tip := Vector3(peak.x+11.0+sin(float(i)*1.81)*9.0,peak.z,peak.y-9.0)
		for k in ANGLES:
			var k2 := (k+1)%ANGLES
			for j in RINGS-1:
				var a := rings[j][k]
				var b := rings[j][k2]
				var c := rings[j+1][k]
				var d := rings[j+1][k2]
				for v in [a,c,b,b,c,d]:
					st.add_vertex(v)
			for v in [rings[-1][k],tip,rings[-1][k2]]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


const PEAK_SHADER := """
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
varying vec3 at;
varying vec3 slope;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(slope);
	if(n.y<0.0){n=-n;}
	float mark=sin(at.x*.11+at.z*.09+sin(at.y*.06)*1.2);
	float cut=cos(at.x*.27+at.z*.25+at.y*.08+mark*.73);
	float flake = sin(at.x*.24-at.z*.31+sin(at.y*.14)*1.9);
	float snow=smoothstep(.26,.83,n.y + smoothstep(173.,216.,at.y)*.29 + mark*.19+flake*.11);
	float scree=smoothstep(-.54,.89,mark*.50+cut*.34+flake*.16);
	float facet=.65+.35*max(dot(n,normalize(vec3(.6,.72,.36))),0.);
	vec3 rock=mix(vec3(.21,.29,.38),vec3(.46,.53,.63),scree*.75);
	vec3 white=vec3(.78,.83,.89);
	vec3 air=vec3(.55,.64,.76);
	float mist=clamp(distance(CAMERA_POSITION_WORLD,at)*.00086+(.38*(1.-smoothstep(145.,196.,at.y))),.24,.83);
	ALBEDO=mix(mix(rock,white,snow)*facet,air,mist);
}
"""

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float tier=0.;
varying vec3 at;
float h(vec2 p) {
	p=fract(p*vec2(.1031,.11369)); p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float n(vec2 p) {
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+1.),f.x),f.y);
}
float billow(vec2 p) {return n(p)*.59+n(p*2.2+4.63)*.29+n(p*4.74-6.7)*.12;}
void vertex() {
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y += (n(at.xz*.026)*.73+n(at.xz*.012)*.27-.50)*(15.+tier*5.);
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 pos=at.xz-vec2(-347.,-1249.);
	float border = (1.-smoothstep(.66,1.,length(pos/vec2(396.,240.))))
		*(1.-smoothstep(-1015.,-1003.,at.z));
	if(border<.003){discard;}
	vec2 q=pos*vec2(.019,.027)+vec2(.020,.009)*TIME+tier*11.43;
	float mass = billow(q+vec2(n(q*.84+4.5),n(q*.73-3.6))*.91);
	float lit = billow(q+vec2(.24,.17))-mass;
	float puff = smoothstep(.23,.69,mass);
	vec3 shade = vec3(.50,.59,.70);
	vec3 silver = vec3(.88,.92,.96);
	ALBEDO=mix(shade,silver,clamp(.44+lit*1.76+puff*.43,0.,1.));
	ALPHA = border * mix(.94, .28+.64*puff,tier);
}
"""
