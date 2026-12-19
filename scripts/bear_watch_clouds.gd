extends RefCounted
## The Watch Terrace looks beyond the north edge of the playable mountain.
## Two deep, stationary cloud layers swallow the bases of the far ridges.
## Nothing is a collider, a weather volume, or attached to a player's camera.
## Far art fades into a high-altitude view independently for each camera.

const CLOUD_PUFFS := 16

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
		plane.subdivide_width = 15
		plane.subdivide_depth = 11
		var m := ShaderMaterial.new()
		m.shader = shader
		m.render_priority = -4+i
		m.set_shader_parameter("tier", float(i))
		var n := MeshInstance3D.new()
		n.name = "LowerCloudDeck" if i==0 else "RollingCloudTop"
		layer.add_child(n)
		n.global_position = Vector3(-347,124.0+float(i)*36.0,-1249)
		n.mesh = plane
		n.material_override = m
		n.extra_cull_margin = 11.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bank_billows(layer)
	return layer


static func _bank_billows(layer: Node3D) -> void:
	# Two rows of larger scallops across the sea, in one batch. Draw-local
	# billows are more opaque; no global fog, light, or weather mutation.
	var mesh := SphereMesh.new()
	mesh.radial_segments = 11
	mesh.rings = 5
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = CLOUD_PUFFS
	for i in CLOUD_PUFFS:
		var crest := _puff_world(i)
		crest.origin = layer.to_local(crest.origin)
		batch.set_instance_transform(i,crest)
	var puffs := MultiMeshInstance3D.new()
	puffs.name = "CloudCrests"
	puffs.multimesh = batch
	var shader := Shader.new()
	shader.code = BILLOW_SHADER
	var finish := ShaderMaterial.new()
	finish.shader = shader
	finish.render_priority = -2
	puffs.material_override = finish
	puffs.extra_cull_margin = 6.0
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.add_child(puffs)


static func _puff_world(i: int) -> Transform3D:
	var wide := i < 9
	var k := float(i if wide else i-9)
	var center: Vector3
	var scale_: Vector3
	if wide:
		center = Vector3(-203.0-k*37.4+sin(k*2.4)*8.7,159.0+sin(k*1.83)*3.4,
			-1089.0-k*7.9+cos(k*1.52)*16.2)
		scale_ = Vector3(115.0+11.0*sin(k*2.0),42.0+4.5*cos(k*1.3),78.0+13.0*sin(k*1.25))
	else:
		center = Vector3(-217.0-k*58.0,172.2+sin(k*2.13)*2.8,
			-1173.0-k*15.1+cos(k*1.87)*24.5)
		scale_ = Vector3(146.0+15.0*sin(k*1.6),22.0+3.3*cos(k*1.9),101.0+11.0*cos(k*1.11))
	return Transform3D(Basis.from_scale(scale_),center)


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
	// Keep the pre-existing distant peaks below; only their summit view
	// picks up a little extra silver in the dip toward the cloud sea.
	float view=smoothstep(166.,185.,CAMERA_POSITION_WORLD.y);
	float low=mix(.38*(1.-smoothstep(145.,196.,at.y)),
		.43*(1.-smoothstep(150.,200.,at.y)),view);
	float mist=clamp(distance(CAMERA_POSITION_WORLD,at)*.00086+low,.24,mix(.83,.86,view));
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
	VERTEX.y += (n(at.xz*.026)*.73+n(at.xz*.012)*.27-.50)*(13.+tier*7.);
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float lookout=smoothstep(166.,185.,CAMERA_POSITION_WORLD.y);
	vec2 pos=at.xz-vec2(-347.,-1249.);
	float border = (1.-smoothstep(.73,1.,length(pos/vec2(396.,240.))))
		*(1.-smoothstep(-1024.,-1006.,at.z))*lookout;
	if(border<.003){discard;}
	vec2 q=pos*vec2(.019,.027)+vec2(.020,.009)*TIME+tier*11.43;
	float mass = billow(q+vec2(n(q*.84+4.5),n(q*.73-3.6))*.91);
	float lit = billow(q+vec2(.24,.17))-mass;
	float puff = smoothstep(.23,.69,mass);
	vec3 shade = vec3(.67,.73,.83);
	vec3 silver = vec3(1.00,.985,.965);
	float sunlit=smoothstep(.04,.97,clamp(.58+lit*2.12+puff*.37,0.,1.));
	ALBEDO=mix(shade,silver,sunlit);
	ALPHA = border * mix(.97, .63+.34*puff,tier);
}
"""



const BILLOW_SHADER := """
shader_type spatial;
render_mode unshaded,blend_mix,cull_back,depth_draw_never,shadows_disabled,fog_disabled;
varying vec3 at;
varying float turn;
float hash21(vec2 p) {
	p=fract(p*vec2(.1031,.11369)); p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float noise21(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
void vertex(){
	// Small irregularities around the crest, with no CPU update each frame.
	// The .035 local margin is included in the authored bounds checks.
	float phase=float(INSTANCE_ID)*1.31;
	float flutter=sin(VERTEX.x*15.0+VERTEX.z*13.0+phase)*.57
		+sin(VERTEX.z*26.0-VERTEX.y*19.0+phase)*.43;
	VERTEX += NORMAL * (.035*flutter);
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	turn=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	float lookout=smoothstep(166.,185.,CAMERA_POSITION_WORLD.y);
	float edge=1.-smoothstep(-1024.,-1006.,at.z);
	if(lookout*edge<.003){discard;}
	vec2 p=vec2(at.x+at.z*.32,at.y-at.z*.18);
	float soft=noise21(p*.048+vec2(TIME*.024,-TIME*.012));
	float fleck=noise21(p*.102-vec2(TIME*.013,TIME*.008));
	float rib=soft*.73+fleck*.27;
	float facing=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
	float feather=smoothstep(.055,.63,facing+(rib-.52)*.39);
	float top=smoothstep(-.32,.62,turn+(rib-.56)*.55);
	vec3 shadow=vec3(.67,.73,.84);
	vec3 lit=vec3(1.00,.992,.978);
	float white=smoothstep(.02,.98,clamp(top*.74+.3*soft+.17,0.,1.));
	ALBEDO=mix(shadow,lit,white);
	ALPHA=lookout*edge*feather*(.90+.09*soft);
}
"""
