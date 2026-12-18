extends Node3D
## A deliberately low-LOD echo of the cave turtle. The body and head are
## the entire render mesh; no leg, floor, collider, or nav surface exists.

const SHADE := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 fog_air : source_color = vec3(.60,.69,.80);
uniform vec3 sunlight = vec3(-.53,.72,-.44);
uniform sampler2D cave_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_strength = .62;
uniform float bank_y=49.;
uniform vec3 vista_origin;
varying vec3 p_world;
varying vec3 n_world;
varying vec3 stone_point;
varying vec3 stone_normal;
varying vec3 base_x;
varying vec3 base_y;
varying vec3 base_z;
void vertex(){
	p_world=(MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n_world=normalize(MODEL_NORMAL_MATRIX * NORMAL);
	stone_point=VERTEX;
	stone_normal=NORMAL;
	base_x=normalize(MODEL_MATRIX[0].xyz);
	base_y=normalize(MODEL_MATRIX[1].xyz);
	base_z=normalize(MODEL_MATRIX[2].xyz);
}
void fragment(){
	float range=distance(p_world,CAMERA_POSITION_WORLD);
	float approach=distance(CAMERA_POSITION_WORLD.xz,vista_origin.xz);
	float fringe=sin(dot(p_world.xz,vec2(.127,.091))+TIME*.18)*1.25
		+ sin(dot(p_world.xz,vec2(-.061,.150))-TIME*.13)*1.05;
	float veil=smoothstep(-1.7,8.5,p_world.y-bank_y+fringe);
	float height_gate=smoothstep(109.,115.,CAMERA_POSITION_WORLD.y)*(1.-smoothstep(130.,140.,CAMERA_POSITION_WORLD.y));
	float view_mask=(1.-smoothstep(13.,29.,approach))*height_gate;
	// Coverage at the puff line (and edge of the reveal) without making
	// the shell itself translucent or showing its reverse faces.
	float mask = view_mask;
	float noise=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	if(mask < max(.01,noise) || p_world.y < bank_y-1.9+fringe*.34){discard;}
	// Project the cave turtle's real normal atlas onto the distant
	// sculpt instead of paying for a matching high-poly UV unwrap.
	vec3 n=normalize(n_world);
	vec2 uv=stone_point.xz*vec2(.029,.022)+vec2(.31,.66);
	vec3 u=base_x, v=base_z;
	if(abs(stone_normal.y)<.53){
		if(abs(stone_normal.x)>abs(stone_normal.z)){
			uv=stone_point.zy*.035+vec2(.44,.19);
			u=base_z; v=base_y;
		}else{
			uv=stone_point.xy*.035+vec2(.21,.42);
			u=base_x; v=base_y;
		}
	}
	vec2 dent=texture(cave_normal,uv).rg*2.-1.;
	vec3 tangent=normalize(u-n*dot(n,u));
	vec3 bitangent=normalize(v-n*dot(n,v));
	n=normalize(n+(tangent*dent.x-bitangent*dent.y)*normal_strength);
	float direct=.51+.49*max(dot(n,normalize(sunlight)),0.);
	float mist=clamp(.18+(1.-exp(-range*.00087))*.78+(1.-veil)*.20,0.,.78);
	ALBEDO=mix(COLOR.rgb*direct,fog_air,mist);
}
"""

const CAVE_NORMAL := preload("res://assets/models/props/turtle_detail_normal.png")
const MOSS := Color(.43,.42,.28)
const EDGE := Color(.32,.28,.18)
const PATINA := Color(.59,.53,.35)
const WRAP_RED := Color(.50,.30,.24)
const WRAP_TAN := Color(.64,.53,.37)
const WRAP_BLUE := Color(.28,.41,.42)
const ELLIPSE := Vector3(21.5,20.5,34.0)

var _clock := 0.0
var _body: Node3D
var _head: Node3D
var _mat: ShaderMaterial
var _center: Vector3
var _along: Vector3
var _across: Vector3
var _span := Vector2(28.0,5.5)
var scene_triangles := 0


func build(center: Vector3, along: Vector3, vista: Vector3, cloud_top: float, size: float = 1.0) -> Node3D:
	name = "CloudTurtle"
	_center=center
	_along=along.normalized()
	_across=Vector3.UP.cross(_along).normalized()
	var shader:=Shader.new()
	shader.code=SHADE
	_mat=ShaderMaterial.new()
	_mat.shader=shader
	_mat.set_shader_parameter("bank_y",cloud_top)
	_mat.set_shader_parameter("cave_normal",CAVE_NORMAL)
	_mat.set_shader_parameter("vista_origin",vista)
	_body=Node3D.new()
	_body.name="ShellAndDrapedCloth"
	add_child(_body)
	var body:=_start()
	_egg(body,Vector3(0,-1.7,0),Vector3(20.4,6.1,33.3),10,20,EDGE,Vector3.ZERO)
	_carapace(body)
	_bands(body)
	_egg(body,Vector3(0,3.0,-35.2),Vector3(3.0,3.4,8.9),4,10,MOSS,Vector3(0,0,1.8))
	_finish(body,_body)
	_head=Node3D.new()
	_head.name="SlowNod"
	_head.position=Vector3(0,8.0,24.1)
	_body.add_child(_head)
	var head:=_start()
	_egg(head,Vector3(0,.6,7.4),Vector3(6.3,6.4,14.5),7,14,MOSS,Vector3(0,1.7,0))
	_egg(head,Vector3(0,4.1,20.2),Vector3(8.1,6.4,12.4),7,16,MOSS.lightened(.064),Vector3(0,1.6,0))
	_egg(head,Vector3(0,.4,25.4),Vector3(6.5,3.4,8.1),5,14,PATINA.darkened(.10),Vector3.ZERO)
	for side: float in [-1.0,1.0]:
		_egg(head,Vector3(side*7.3,5.8,22.5),Vector3(1.5,1.25,2.1),4,10,Color(.15,.17,.12),Vector3.ZERO)
		_egg(head,Vector3(side*2.8,4.7,31.1),Vector3(.7,.53,.65),4,8,EDGE.darkened(.13),Vector3.ZERO)
	# Small rose head wrap echoes the cave turtle without high-frequency textures.
	for j in 14:
		var a:=TAU*j/14.
		var b:=TAU*(j+1)/14.
		var ca:=Vector3(sin(a)*7.8,4.05+cos(a)*6.18,16.5)
		var cb:=Vector3(sin(b)*7.8,4.05+cos(b)*6.18,16.5)
		var n:=Vector3(sin((a+b)*.5),cos((a+b)*.5),.07).normalized()
		_quad(head,ca,cb,cb+Vector3.BACK*2.1,ca+Vector3.BACK*2.1,n,WRAP_RED)
	_finish(head,_head)
	scale=Vector3.ONE*size
	_update()
	return self


func weather(air: Color, rather_sun: Vector3) -> void:
	_mat.set_shader_parameter("fog_air",air)
	_mat.set_shader_parameter("sunlight",rather_sun)


func _process(dt: float) -> void:
	_clock += dt
	_update()


func _update() -> void:
	# Continuous shallow loop. Two slow weight transfers per stride,
	# paired with a lazier head nod; never resets or fades in by a timer.
	var orbit:=0.22+_clock*.023
	position=_center+_along*(sin(orbit)*_span.x)+_across*(cos(orbit)*_span.y)
	var heading:=(_along*(cos(orbit)*_span.x)-_across*(sin(orbit)*_span.y)).normalized()
	rotation.y=atan2(heading.x,heading.z)
	var gait:=_clock*TAU/10.8
	_body.position.y=.38*sin(gait*2.)+.17*sin(gait-.2)
	_body.rotation=Vector3(.009*sin(gait*2.+.55),0,.019*sin(gait))
	_head.rotation=Vector3(.050*sin(gait*2.-.78),.042*sin(gait*.5),.019*sin(gait-.6))
	_head.position.y=8.0+.31*sin(gait*2.-.6)


static func _start() -> SurfaceTool:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


func _finish(tool: SurfaceTool, group: Node3D) -> void:
	tool.index()
	var part:=MeshInstance3D.new()
	part.mesh=tool.commit()
	scene_triangles+=part.mesh.surface_get_array_index_len(0)/3
	part.material_override=_mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	group.add_child(part)


static func _on_dome(theta: float, azimuth: float, extra: float=0.) -> Vector3:
	return Vector3(cos(azimuth)*sin(theta)*ELLIPSE.x, cos(theta)*(ELLIPSE.y+extra), sin(azimuth)*sin(theta)*ELLIPSE.z)


static func _carapace(s: SurfaceTool) -> void:
	# Outer shell facets and individually beveled scutes, separated by
	# dark channels big enough to read in the far shot.
	var bands:=[.02,.35,.63,.89,1.16,1.43,1.57]
	var segments:=20
	for r in bands.size()-1:
		for j in segments:
			var a:=TAU*j/segments
			var b:=TAU*(j+1)/segments
			var p:=_on_dome(bands[r],a)
			var q:=_on_dome(bands[r+1],a)
			var x:=_on_dome(bands[r+1],b)
			var y:=_on_dome(bands[r],b)
			var mid:=(p+q+x+y)*.25+Vector3.UP*.66
			var col:=MOSS.lerp(PATINA,.30+.19*sin(r*1.44+j*8.15))
			_quad(s,p,q,x,y,mid.normalized(),EDGE if r==bands.size()-2 else col.darkened(.21))
			if r==bands.size()-2:
				continue
			var inner: Array[Vector3]=[
				p.lerp(mid,.126), q.lerp(mid,.126), x.lerp(mid,.126), y.lerp(mid,.126)]
			for i in 4:
				var c:Vector3=inner[i]
				var d:Vector3=inner[(i+1)%4]
				_tri(s,mid,c,d,mid.normalized(),col.lightened(.035 if i in [0,1] else 0.))


static func _dome_at(x: float, z: float) -> float:
	return ELLIPSE.y*sqrt(maxf(0.,1.-pow(x/ELLIPSE.x,2.)-pow(z/ELLIPSE.z,2.)))


static func _bands(s: SurfaceTool) -> void:
	for z0: float in [-16.0,11.7]:
		for j in 16:
			var x0:= lerpf(-18.1,18.1,float(j)/16.)
			var x1:=lerpf(-18.1,18.1,float(j+1)/16.)
			var zl:=z0+(x0*.17 if z0<0. else -x0*.15)
			var zr:=z0+(x1*.17 if z0<0. else -x1*.15)
			var a:=Vector3(x0,_dome_at(x0,zl)+.88,zl)
			var b:=Vector3(x1,_dome_at(x1,zr)+.88,zr)
			var c:=Vector3(x1,_dome_at(x1,zr+3.25)+.88,zr+3.25)
			var d:=Vector3(x0,_dome_at(x0,zl+3.25)+.88,zl+3.25)
			_quad(s,a,b,c,d,Vector3.UP,WRAP_TAN if j in [5,11] else (WRAP_RED if z0>0. else WRAP_BLUE))
			# Coarse faded seam instead of another material or texture.
			_quad(s,a.lerp(d,.15)+Vector3.UP*.08,b.lerp(c,.15)+Vector3.UP*.08,b.lerp(c,.26)+Vector3.UP*.08,a.lerp(d,.26)+Vector3.UP*.08,Vector3.UP,WRAP_TAN)
	for side: float in [-1.0,1.0]:
		for b: Vector2 in [Vector2(-11.7,2.0),Vector2(13.5,-1.0)]:
			var from:=Vector3(side*20.5,8.8,b.x)
			var tip:=Vector3(side*(23.0+b.y*.36),4.5+b.y,b.x+2.8)
			_quad(s,from-Vector3.BACK*.65,from+Vector3.BACK*.65,tip+Vector3.BACK*1.4,tip-Vector3.BACK*1.4,Vector3(side,.3,0).normalized(),WRAP_RED)
			_egg(s,tip,Vector3(1.38,1.8,1.31),4,8,Color(.66,.50,.27),Vector3.ZERO)


static func _egg(s: SurfaceTool, origin: Vector3, dims: Vector3, rings: int, segments: int, tint: Color, lean: Vector3) -> void:
	for i in rings:
		var t:=PI*float(i)/rings
		var tt:=PI*float(i+1)/rings
		for j in segments:
			var a:=TAU*float(j)/segments
			var b:=TAU*float(j+1)/segments
			var p:=_ellip(dims,t,a)
			var q:=_ellip(dims,tt,a)
			var x:=_ellip(dims,tt,b)
			var y:=_ellip(dims,t,b)
			var mid:=(p+q+x+y)*.25
			var n:=(mid/(dims*dims)).normalized()
			var col:=tint.lightened(.033*sin(j*3.88+i*4.69))
			_quad(s,origin+p+lean*(p.z/maxf(dims.z,1.)),origin+q+lean*(q.z/maxf(dims.z,1.)),origin+x+lean*(x.z/maxf(dims.z,1.)),origin+y+lean*(y.z/maxf(dims.z,1.)),n,col)


static func _ellip(dims: Vector3, t: float, a: float) -> Vector3:
	return Vector3(dims.x*sin(t)*cos(a),dims.y*cos(t),dims.z*sin(t)*sin(a))


static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	if (b-a).cross(c-a).length_squared()<.00001:
		return
	s.set_color(col)
	s.set_normal(n)
	s.add_vertex(a)
	if (b-a).cross(c-a).dot(n)>0.:
		s.add_vertex(c)
		s.add_vertex(b)
	else:
		s.add_vertex(b)
		s.add_vertex(c)


static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(s,a,b,c,n,col)
	_tri(s,a,c,d,n,col)
