extends RefCounted
## Original in-engine scenery: no raster images, imported textures or colliders.
## Each range has actual length and depth so the near range moves against the
## farther background as the player walks along the Cloud Dock boardwalk.
const EYE := Vector3(58.4,0,-87.4)
const AHEAD := Vector3(.838,0,.546)
const NEAR_PEAKS := [
	Vector4(-67,-2,56,33),Vector4(-42,4,83,33),Vector4(-24,10,68,26),
	Vector4(-5,5,90,34),Vector4(14,11,78,31),Vector4(32,15,62,32),
	Vector4(50,12,69,30),Vector4(65,7,54,34)
]
const FAR_PEAKS := [
	Vector4(-79,8,68,28),Vector4(-52,18,107,22),Vector4(-31,14,83,25),
	Vector4(-8,22,100,30),Vector4(17,19,86,31),Vector4(39,25,94,27),
	Vector4(59,14,68,22),Vector4(82,13,59,30)
]
const EAST_PEAKS := [
	Vector4(-80,10,57,31),Vector4(-56,18,67,33),Vector4(-27,15,86,26),
	Vector4(-6,22,77,35),Vector4(18,18,97,25),Vector4(40,22,83,29),
	Vector4(64,15,66,25),Vector4(84,26,71,37)
]

static func install(level: Node3D) -> Node3D:
	var old := level.get_node_or_null("CloudDockDistantRanges") as Node3D
	if old:
		return old
	var parent := Node3D.new()
	parent.name = "CloudDockDistantRanges"
	level.add_child(parent)
	var shader := Shader.new()
	shader.code = SHADE
	var forward := AHEAD.normalized()
	var right := forward.cross(Vector3.UP)
	_add(parent,shader,"FarWest",EYE+forward*247.0-right*149.0,forward,right,FAR_PEAKS,105.0,.73,321)
	_add(parent,shader,"FarEast",EYE+forward*256.0+right*159.0,forward,right,EAST_PEAKS,110.0,.80,87)
	_add(parent,shader,"NearRavine",EYE+forward*175.0-right*105.0,forward,right,NEAR_PEAKS,77.0,.47,196)
	return parent


static func _add(parent:Node3D, shader:Shader, label:String, center:Vector3, forward:Vector3, right:Vector3,
		peaks:Array, half_width:float, haze:float, key:int) -> void:
	const W := 109
	const D := 25
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed=key
	noise.frequency=.091
	noise.fractal_octaves=4
	for row in D:
		var depth := -18.0+67.0*float(row)/(D-1)
		for i in W:
			var x:=lerpf(-half_width,half_width,float(i)/(W-1))
			# Taper at both edges and where the original faces reach the fog floor.
			var mask:=1.0-smoothstep(.80,1.0,absf(x)/half_width)
			var y:=depth
			var shoulder:float=exp(-pow((y-10.0)/24.0,2.0))*lerpf(17.0,29.0,1.0-absf(x)/half_width)
			var h:=shoulder
			for peak:Vector4 in peaks:
				var dx:=x-peak.x+(y-peak.y)*.29
				var dz:=y-peak.y
				var channel:=noise.get_noise_2d(x*.98+y*.27,depth*.72)
				var across_fall:=absf(dx+channel*2.5)/peak.w
				var near_fall:=absf(dz)*(1.0/44.0 if dz<0.0 else 1.0/39.0)
				var footprint:=pow(pow(across_fall,1.13)+pow(near_fall,1.31),.85)
				var tooth:=maxf(0.0,1.0-footprint)
				var rock_top:=shoulder+pow(tooth,.80)*maxf(peak.z-shoulder,0.0)
				var dist:=maxf(0.0,4.6-absf(h-rock_top))/4.6
				h=maxf(h,rock_top)+dist*dist*1.15
			var relief:=noise.get_noise_2d(x,y)*7.2
			var fold:=noise.get_noise_2d(x*.74+y*.18,y*.29)*3.85
			var height:float=-7.0+(h+relief+fold)*mask
			face.add_vertex(center+right*x+forward*depth+Vector3.UP*height)
	for row in D-1:
		for i in W-1:
			var a:=row*W+i
			face.add_index(a);face.add_index(a+W);face.add_index(a+1)
			face.add_index(a+1);face.add_index(a+W);face.add_index(a+W+1)
	face.generate_normals()
	var mesher:=MeshInstance3D.new()
	mesher.name=label
	mesher.mesh=face.commit()
	mesher.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("haze",haze)
	mesher.material_override=finish
	parent.add_child(mesher)


const SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float haze = .5;
varying highp vec3 place;
varying vec3 slope;
float hash2(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	place=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	float gate=1.-smoothstep(44.,82.,length(CAMERA_POSITION_WORLD.xz-vec2(69.,-68.)));
	gate*=smoothstep(23.,31.,CAMERA_POSITION_WORLD.y)*(1.-smoothstep(92.,148.,CAMERA_POSITION_WORLD.y));
	vec3 n = normalize(slope);
	n*=n.y<0.?-1.:1.;
	vec2 strike=vec2(dot(place.xz,vec2(.63,.77)) + .21*place.y,place.y);
	float wide=noise2(strike*vec2(.19,.12));
	float weathering=noise2(strike*vec2(.62,.43));
	float stone=wide*.56+weathering*.44;
	float valley=smoothstep(.27,.76,noise2(strike*vec2(.34,.074)));
	float flume=noise2(strike*vec2(.16,.051)+vec2(7.3,-2.));
	float shelter=mix(.44,.86,flume)*(.76+.24*clamp(n.y,0.,1.));
	float snow=smoothstep(.36,.74,shelter)
		*smoothstep(21.,55.,place.y+(wide-.49)*19.);
	snow*=.80+.20*smoothstep(.17,.65,n.y);
	float sun=clamp(dot(n,normalize(vec3(.72,.32,.56)))*.64+.65,.24,1.);
	vec3 granite=mix(vec3(.245,.28,.352),vec3(.58,.541,.489),stone);
	granite*=.57+.48*sun-.14*valley;
	vec3 snow_tint=mix(vec3(.49,.56,.69),vec3(.86,.84,.78),sun);
	vec3 body=mix(granite,snow_tint,snow*.85);
	vec3 air=mix(vec3(.57,.64,.72),vec3(.63,.68,.75),haze);
	float low=1.-smoothstep(2.,46.,place.y);
	ALBEDO=mix(body,air,clamp(haze*.61+low*.30,.23,.90));
	ALPHA=gate*smoothstep(-6.9,13.,place.y);
}
"""
