extends MeshInstance3D
## White ribbons down in the east Cloud Quay ravine. These are continuous
## billowed envelopes, not individual round clouds. No fog volume, physics,
## camera attachment, or separate shader per strand.

const RIBBONS := [
	[Vector3(83.1,9.6,-84.1),Vector3(97.0,10.2,-83.9),Vector3(119.0,9.8,-85.6),Vector3(144.8,9.2,-84.8)],
	[Vector3(84.8,5.1,-92.0),Vector3(106.4,6.2,-91.1),Vector3(124.5,5.6,-93.0),Vector3(145.2,6.0,-93.5)],
	[Vector3(99.0,2.8,-98.7),Vector3(114.1,3.6,-99.8),Vector3(130.3,3.0,-101.2),Vector3(144.1,3.7,-99.3)],
]
const SECTIONS := [33,29,21]
const SPAN := 15
# Shader only moves existing white mist by this small amount in world metres.
const DRIFT := Vector3(0.58,0.22,0.37)
const SAMPLE_AT := Vector3(115,8,-93)
var _travel := Vector2.ZERO
var _channel_flow := Vector2.ZERO


func _process(dt:float)->void:
	var air:=Wind.at(SAMPLE_AT)
	# The gorge runs east-west here. Its shoulders deflect the north-south
	# component rather than letting an entire ribbon drift through solid rock.
	var guided:=Vector2(clampf(air.x,-8.,8.),clampf(air.z,-6.,6.)*.14)
	_channel_flow=_channel_flow.lerp(guided,1.0-exp(-dt*1.15))
	_travel += _channel_flow*dt*.34
	var mat := material_override as ShaderMaterial
	mat.set_shader_parameter("flow_offset",_travel)
	mat.set_shader_parameter("cross_bend",clampf(_channel_flow.y,-.7,.7))


static func attach(parent: Node3D, terrain: Terrain = null) -> MeshInstance3D:
	var vapor := new()
	vapor.name = "EastQuayCloudPaths"
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapor.extra_cull_margin = 1.0
	# Terminal build runs before entering the tree; an in-tree preview can
	# move its host too without moving the authored world-space ribbons.
	var host_pose:=parent.global_transform if parent.is_inside_tree() else parent.transform
	vapor.mesh = _mesh(host_pose.affine_inverse(),terrain)
	var sh := Shader.new()
	sh.code = VAPOR
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vapor.material_override = mat
	parent.add_child(vapor)
	return vapor


static func _mesh(to_host: Transform3D, terrain: Terrain) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index:=0
	for line in RIBBONS.size():
		var knots: Array=RIBBONS[line]
		var steps:int=SECTIONS[line]
		for i in steps+1:
			var t:=float(i)/steps
			var u:=t*(knots.size()-1)
			var k:=mini(floori(u),knots.size()-2)
			var a:Vector3=knots[k]
			var b:Vector3=knots[k+1]
			var fraction:=u-k
			var step:=b-a
			var cross:=Vector3(-step.z,0.0,step.x).normalized()
			var center:=a.cubic_interpolate(b,knots[maxi(0,k-1)],knots[mini(k+2,knots.size()-1)],fraction)
			var phase:=t*TAU*(5.1-float(line)*0.52)+float(line)*1.27
			var taper:=maxf(0.036,smoothstep(0.,0.18,t)*(1.0-smoothstep(0.82,1.,t)))
			var width:float=(3.10+0.67*float(line)+0.51*sin(phase)*sin(phase)+0.38*sin(phase*0.52))*taper
			var tall:float=(2.23+0.58*float(line)+0.38*sin(phase+0.15))*taper
			center.z+=0.49*sin(phase*0.46)
			center.y+=0.24*sin(phase*0.63)
			for j in SPAN:
				var a0:=TAU*float(j)/SPAN
				var crown:=sin(a0)
				var edge:=0.14*sin(a0*3.0+phase*.98)+0.072*sin(a0*5.0-phase*1.38)
				var p:=center+cross*(cos(a0)*width*(1.+edge))+Vector3.UP*(crown*tall*(1.+edge))
				p.y=minf(p.y,13.53)  # keep a physical gap to the lowest part of the moored hulls
				var clearance := 1.0
				if terrain:
					# Fade the contact against the actual ravine slope instead
					# of revealing the hard polygon line where vapor meets rock.
					clearance = smoothstep(-.20,2.10,p.y-terrain.ground_y(p.x,p.z))
				st.set_color(Color(0.16+0.20*float(line),taper,clearance,1.0))
				st.add_vertex(to_host*p)
		for i in steps:
			for j in SPAN:
				var a:=index+i*SPAN+j
				var b:=index+i*SPAN+(j+1)%SPAN
				for v in [a,b,a+SPAN,b,b+SPAN,a+SPAN]:
					st.add_index(v)
		index+=(steps+1)*SPAN
	st.generate_normals()
	return st.commit()


const VAPOR := """
shader_type spatial;
render_mode unshaded,cull_back,blend_mix,depth_draw_never,shadows_disabled,fog_disabled;
varying vec3 world;
varying vec3 lit_normal;
uniform vec2 flow_offset;
uniform float cross_bend=0.;
varying vec3 bank;
float hash2(vec2 p){
	p=fract(p*vec2(.1031,.11369)); p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float cloud_noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
		mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float passage=world.x*.23+world.z*.12;
	float wave=passage-flow_offset.x*.19;
	vec3 drift=vec3(.49*sin(wave*.61),
		.19*sin(wave+TIME*.16),.16*cos(wave*.73)+cross_bend*.19);
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(drift,0.)).xyz;
	world+=drift;
	lit_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	bank=COLOR.rgb;
}
void fragment(){
	float quay=smoothstep(76.5,82.,world.x)*(1.-smoothstep(12.75,13.90,world.y));
	if(quay<.003){discard;}
	vec2 p=vec2(world.x+world.z*.27,world.y+world.z*.51)-flow_offset;
	float cloud=cloud_noise(p*vec2(.18,.32)+vec2(0.,TIME*.025));
	float scallop=cloud_noise(p*.64-vec2(0.,TIME*.024));
	float mass=cloud*.73+scallop*.27;
	vec3 norm=normalize(NORMAL);
	float facing=clamp(dot(norm,VIEW),0.,1.);
	// Do not draw both depths of the same cloud skin. The camera front of the
	// envelope is clear from above and from below, with no stacked circles.
	if(facing<.001){discard;}
	float feather=smoothstep(.15,.75,facing+(mass-.47)*.40);
	float top=smoothstep(-.88,.64,lit_normal.y+mass*.33);
	vec3 bottom=mix(vec3(.77,.83,.90),vec3(.70,.79,.88),bank.x);
	vec3 ivory=vec3(.99,.995,1.0);
	ALBEDO=mix(bottom,ivory,clamp(top*.86+cloud*.16,0.,1.));
	ALPHA=quay*smoothstep(.04,.58,bank.y)*bank.z*feather*(.73+.24*mass);
}
"""
