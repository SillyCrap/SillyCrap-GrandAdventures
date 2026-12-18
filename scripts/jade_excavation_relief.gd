extends Node3D
class_name JadeExcavationRelief
## Blasted working faces, not new routes: station grades stay exactly as authored.
const WORKS := preload("res://scripts/jade_exchange_quarter.gd")
const HALL_CENTER := Vector3(-40.0,-205.0,-122.0)
const SHAFT_START := Vector3(-40.0,-205.0,-60.0)
const SIDES := 4
const MINIMUM_CART_CLEARANCE := 3.20
const CAVE := 2
const FLOOR_DECAL := 0.012
const SHELVES := [
	Vector4(-15.25,15.10,5.8,0.99), Vector4(14.1,11.56,5.8,0.78),
	Vector4(11.2,-13.40,6.3,1.14), Vector4(-11.56,-13.80,6.2,1.07),
	Vector4(-19.24,-9.72,4.5,0.77), Vector4(17.8,-2.8,3.9,0.62),
]
const KEEP_Y := [
	Vector4(-4.0,-3.0,4.6,0.0),Vector4(6.0,4.0,3.8,0.0),Vector4(-9.0,8.0,3.15,0.0),
	Vector4(-6.6,5.8,2.1,0.0),Vector4(-18.0,6.0,2.15,0.0),
	Vector4(11.50,-6.4,2.25,0.0),Vector4(-18.0,-18.0,2.68,0.0),
	Vector4(18.0,-18.0,2.68,0.0),Vector4(18,6.0,2.81,0.0),
]
var _corridors: Array[Vector4] = []
var _geology: Shader
var _face_mat: ShaderMaterial
var _floor_mat: ShaderMaterial

const STONE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float floor_finish = 0.0;
varying vec3 p;
varying vec3 normal_local;
float hash(vec3 q){
	q=fract(q*vec3(.3183,.3679,.2718)+vec3(.12,.37,.59)); q*=19.;
	return fract(q.x*q.y*q.z*(q.x+q.y+q.z));
}
float noise(vec3 q){
	vec3 i=floor(q),f=fract(q); f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),
		hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),
		mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	p=VERTEX+MODEL_MATRIX[3].xyz*0.006;
	normal_local=NORMAL;
}
void fragment(){
	vec3 n=normalize(normal_local);
	float broad=noise(p*.31);
	float breakage=noise(p*vec3(.85,1.32,.92)+vec3(15.2,19.3,4.1));
	float grit=noise(p*3.57);
	float folded=p.y*2.45+p.x*.23-p.z*.42+broad*3.94+breakage*.52;
	float beds=abs(sin(folded));
	float seam=(1.-smoothstep(.02,.23,beds))*(.38+.62*breakage);
	float chipped=smoothstep(.30,.73,noise(p*vec3(1.7,2.3,1.59)));
	float wet=smoothstep(.54,.88,broad*.67+breakage*.33);
	vec3 warp=vec3(breakage*.68,broad*.48,grit*.09);
	float shear=abs(sin(p.x*1.46-p.y*.84+p.z*1.77+broad*4.56));
	float split=(1.-smoothstep(.026,.16,shear))*smoothstep(.33,.68,noise(p*.83+warp+12.0));
	vec3 chips_at=p*vec3(3.12,4.26,3.26)+warp;
	float rubble=noise(chips_at);
	float cuts=smoothstep(.53,.80,rubble);
	float seam_green=(1.-smoothstep(.07,.27,beds))*smoothstep(.60,.83,noise(p*.43+18.0))*(1.-floor_finish);
	vec3 slate=mix(vec3(.104,.096,.080),vec3(.275,.222,.164),broad*.68+breakage*.32);
	vec3 clay=mix(vec3(.122,.103,.065),vec3(.249,.187,.126),broad*.57+breakage*.43);
	vec3 albedo=mix(slate,clay,floor_finish)*(.78+.22*breakage+.16*grit);
	albedo*=1.-seam*(.39-.19*floor_finish)-split*.19;
	albedo=mix(albedo,vec3(.22,.226,.18),cuts*(.12+.16*floor_finish));
	albedo=mix(albedo,vec3(.14,.27,.19),seam_green*.63);
	albedo+=vec3(.054,.045,.031)*smoothstep(.49,.95,chipped)*(1.-seam);
	ALBEDO=albedo*(1.-wet*.17);
	EMISSION=ALBEDO*(.082+.032*floor_finish);
	float micro=(.095*breakage-.055*seam-.063*split+.032*grit+.041*chipped+.044*cuts);
	vec3 a=cross(dFdy(p),n);
	vec3 b=cross(n,dFdx(p));
	float det=dot(dFdx(p),a);
	vec3 dx=sign(det)*(a*dFdx(micro)+b*dFdy(micro))/max(abs(det),.000001);
	dx*=min(1.,.69/max(length(dx),.001));
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(dx,0.)).xyz);
	ROUGHNESS=.92-wet*.28;
	SPECULAR=.25+wet*.17;
}
"""


static func dress(parent: Node3D, routes: Array[PackedVector3Array]) -> JadeExcavationRelief:
	var existing := parent.get_node_or_null("JadeRoughExcavation") as JadeExcavationRelief
	if existing:
		return existing
	var relief := JadeExcavationRelief.new()
	relief.name = "JadeRoughExcavation"
	parent.add_child(relief)
	relief._build(routes)
	return relief


func _build(routes: Array[PackedVector3Array]) -> void:
	_geology = Shader.new()
	_geology.code = STONE
	_face_mat = ShaderMaterial.new()
	_face_mat.shader = _geology
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = _geology
	_floor_mat.set_shader_parameter("floor_finish",1.0)
	for lane: PackedVector3Array in routes:
		for i in lane.size()-1:
			var a := lane[i]-HALL_CENTER
			var b := lane[i+1]-HALL_CENTER
			if absf(a.x)>28.0 or absf(a.z)>28.0 or absf(b.x)>28.0 or absf(b.z)>28.0:
				continue
			_corridors.append(Vector4(a.x,a.z,b.x,b.z))
	# Freight trolley spur and main aisle from shaft into the center.
	_corridors.append(Vector4(0,24,0,10.4))
	_corridors.append(Vector4(0,10.4,-4.1,7.0))
	# Turn-off from the entry shaft to the new sorting drift. Retain the
	# shaped ground outside the worn aisle and its original floor below.
	_corridors.append_array([Vector4(0,16,-7.7,16.1),Vector4(-7.7,16.1,-13.5,17.2),
		Vector4(-13.5,17.2,-16.3,16),Vector4(-16.3,16,-21.75,13.1)])
	var hall_floor := _hall_floor()
	_add_surface("ExcavatedSideShelves",hall_floor,_floor_mat,HALL_CENTER,true)
	_add_surface("BrokenRockFaces",_hall_walls(),_face_mat,HALL_CENTER,true)
	_add_surface("UnevenVault",_hall_roof(),_face_mat,HALL_CENTER,true)
	var shaft := _shaft_surfaces()
	_add_surface("ChippedShaftShoulders",shaft[0],_floor_mat,SHAFT_START,true)
	_add_surface("HandCutShaftLiner",shaft[1],_face_mat,SHAFT_START,true)


func _lane_distance(at: Vector2) -> float:
	var margin := 99.0
	for line in _corridors:
		var a := Vector2(line.x,line.y)
		var b := Vector2(line.z,line.w)
		var ray := b-a
		var t := clampf((at-a).dot(ray)/maxf(0.001,ray.length_squared()),0.0,1.0)
		margin = minf(margin,at.distance_to(a+ray*t))
	return margin


static func _gate_gap(side: int, along: float) -> float:
	if side==0:
		# Right/east branch at z=-107, relative 15.
		return absf(along-15.0)-4.48
	if side==1:
		# Left/west branch relative z=-1.
		return minf(absf(along+1.0)-4.48,absf(along-(WORKS.GATE_Z-HALL_CENTER.z))-WORKS.GATE_HALF)
	if side==2:
		return absf(along)-4.15 # north
	return absf(along)-4.65 # incoming shaft south


func _height(x: float, z: float) -> float:
	var at := Vector2(x,z)
	var bed := 0.0
	for s: Vector4 in SHELVES:
		var q := at-Vector2(s.x,s.y)
		var dist := Vector2(q.x*0.92+q.y*0.22,q.y*1.07-q.x*0.26).length()/s.z
		var split := sin(x*0.49-z*0.61)*0.050+sin(x*1.21+z*0.43)*0.043
		var ridge := s.w*(1.0-smoothstep(0.15,1.08,dist+split))
		bed=maxf(bed,ridge)
	var grain := 0.049+0.041*sin(x*0.88+z*0.91)+0.030*cos(z*1.84-x*1.15)
	var rim := smoothstep(3.95,6.65,_lane_distance(at))
	for s: Vector4 in KEEP_Y:
		rim *= smoothstep(s.z,s.z+1.33,at.distance_to(Vector2(s.x,s.y)))
	# Room edges and adjoining branches retain their exact flat threshold.
	var edge_x:=smoothstep(18.5,21.89,absf(x))
	var edge_z:=smoothstep(18.5,21.89,absf(z))
	var gate_x:=1.0-smoothstep(0.0,2.25,_gate_gap(0 if x>0 else 1,z))
	var gate_z:=1.0-smoothstep(0.0,2.0,_gate_gap(3 if z>0 else 2,x))
	rim *= (1.0-edge_x*gate_x)*(1.0-edge_z*gate_z)
	return FLOOR_DECAL+maxf(0.0,bed+grain)*rim


func _hall_floor() -> PackedVector3Array:
	var faces:=PackedVector3Array()
	const N := 56
	const STEP := 43.94/N
	var h := PackedFloat32Array()
	for j in N+1:
		for i in N+1:
			h.append(_height(-21.97+i*STEP,-21.97+j*STEP))
	for j in N:
		for i in N:
			var p := j*(N+1)+i
			var x:= -21.97+i*STEP
			var z:= -21.97+j*STEP
			var a:=Vector3(x,h[p],z)
			var b:=Vector3(x+STEP,h[p+1],z)
			var c:=Vector3(x,h[p+N+1],z+STEP)
			var d:=Vector3(x+STEP,h[p+N+2],z+STEP)
			_quad(faces,a,b,c,d,(i+j)%2==0)
	return faces


static func _face_point(side: int, along: float, y: float) -> Vector3:
	var portal := smoothstep(0.12,4.2,_gate_gap(side,along))
	# Leave the incoming shaft's reveal pockets open at both viewing
	# shoulders, so the rock can't put a flat backside in close cameras.
	if side==3:
		portal*=lerpf(0.075,1.0,smoothstep(3.45,7.25,absf(absf(along)-6.2)))
	var root := (1.0-smoothstep(0.09,8.0,y))*0.79
	var bulk := (0.50+0.50*sin(along*0.32+side*1.9+
		sin(along*0.17+side)*1.25))*(0.88+pow(absf(sin(y*0.60+along*0.20)),3.1)*0.57)
	var break_ := 0.25*sin(along*1.05+y*0.81)+0.24*cos(y*2.05-along*0.68+side)
	var band := pow(absf(sin(y*1.26+along*0.30+sin(along*0.51+side)*0.50)),2.4)*0.37
	var join := 1.0-smoothstep(17.4,22.0,absf(along))
	var foot := (0.39+root+bulk*2.12+break_+band)*portal*join
	var high := smoothstep(7.8,12.8,y)*bulk*2.33*portal*join
	var around := 21.88-foot-high
	var plan := along+sin(along*0.37-y*0.38+side)*0.27*portal*join
	if side==0:
		return Vector3(around,y,plan)
	if side==1:
		return Vector3(-around,y,plan)
	if side==2:
		return Vector3(plan,y,-around)
	return Vector3(plan,y,around)


static func _hall_walls() -> PackedVector3Array:
	var faces:=PackedVector3Array()
	const N := 58
	const H := 12
	for face in SIDES:
		for i in N:
			var aa := lerpf(-21.96,21.96,float(i)/N)
			var ab := lerpf(-21.96,21.96,float(i+1)/N)
			if _gate_gap(face,aa)<0.0 or _gate_gap(face,ab)<0.0:
				continue # Existing support/cap behind is untouched at each route.
			for j in H:
				var low:=lerpf(-0.12,13.95,float(j)/H)
				var hi:=lerpf(-0.12,13.95,float(j+1)/H)
				_quad(faces,_face_point(face,aa,low),_face_point(face,ab,low),
					_face_point(face,aa,hi),_face_point(face,ab,hi),(i+j+face)%2==0)
	return faces


static func _vault(x: float,z: float) -> Vector3:
	var strike:=x*0.27+z*0.36+0.74*sin(z*0.194)
	var cross_:= -x*0.68+z*0.38
	var long_fold:=pow(absf(sin(strike)),2.37)
	var chip:=sin(x*0.84+z*1.15+sin(cross_*0.56)*0.69)*0.27+cos(x*1.6-z*1.05)*0.12
	var collar:=smoothstep(13.5,22.4,maxf(absf(x),absf(z)))
	var chamber:=cos(x*0.23+z*0.39)*0.40+sin(x*0.55-z*0.35)*0.24
	return Vector3(x,maxf(8.92,13.62-2.46*long_fold-1.67*collar+chip+chamber),z)


static func _hall_roof() -> PackedVector3Array:
	var faces:=PackedVector3Array()
	const N := 32
	var step := 43.95/N
	for j in N:
		for i in N:
			var x:= -21.975+float(i)*step
			var z:= -21.975+float(j)*step
			_quad(faces,_vault(x,z),_vault(x+step,z),_vault(x,z+step),_vault(x+step,z+step),(i+j)%2==0)
	return faces


static func _shaft_edge(x: float,z: float) -> Vector3:
	var ease:=smoothstep(-39.75,-34.5,z)*(1.0-smoothstep(-4.5,2.5,z))
	var side:=smoothstep(2.87,4.38,absf(x))
	var chop:=0.14+0.11*sin(z*0.85+signf(x))+0.055*cos(z*1.78+x)
	return Vector3(x,FLOOR_DECAL+side*ease*maxf(0.015,chop),z)


static func _shaft_crust(side: float,z: float,y: float) -> Vector3:
	var ease:=smoothstep(-39.75,-35.0,z)*(1.0-smoothstep(-4.5,2.5,z))
	var cut:=0.22+0.32*pow(absf(sin(z*0.48+side*1.6+y*0.56)),2.1)
	var top:=smoothstep(3.8,6.31,y)*0.52
	var ridge:=sin(z*1.11+y*1.46+side)*0.093+cos(z*2.03-y)*0.072
	return Vector3(side*(4.45-ease*(cut+top+ridge)),y,z)


static func _shaft_crown(x: float,z: float) -> Vector3:
	var ease:=smoothstep(-39.75,-35.0,z)*(1.0-smoothstep(-4.5,2.5,z))
	var relief:=0.51*pow(absf(sin(z*0.41+x*0.85)),2.15)+0.19*cos(x*1.37-z*1.31)+0.19*absf(x)/4.45
	return Vector3(x,6.42-ease*(0.19+relief),z)


static func _shaft_surfaces() -> Array[PackedVector3Array]:
	var ground:=PackedVector3Array()
	var shell:=PackedVector3Array()
	const RUN := 59
	const W := 14
	for i in RUN:
		var z0:=lerpf(-39.86,3.12,float(i)/RUN)
		var z1:=lerpf(-39.86,3.12,float(i+1)/RUN)
		for j in W:
			var x0:=lerpf(-4.48,4.48,float(j)/W)
			var x1:=lerpf(-4.48,4.48,float(j+1)/W)
			_quad(ground,_shaft_edge(x0,z0),_shaft_edge(x1,z0),_shaft_edge(x0,z1),_shaft_edge(x1,z1),(i+j)%2==0)
			_quad(shell,_shaft_crown(x0,z0),_shaft_crown(x1,z0),_shaft_crown(x0,z1),_shaft_crown(x1,z1),(i+j)%2==0)
		for side: float in [-1.0,1.0]:
			for y in 8:
				var a:=lerpf(-0.03,6.42,float(y)/8.0)
				var b:=lerpf(-0.03,6.42,float(y+1)/8.0)
				_quad(shell,_shaft_crust(side,z0,a),_shaft_crust(side,z1,a),
					_shaft_crust(side,z0,b),_shaft_crust(side,z1,b),(i+y)%2==0)
	return [ground,shell]


static func _quad(faces: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3,flip: bool) -> void:
	if flip:
		faces.append_array(PackedVector3Array([a,b,d,a,d,c]))
	else:
		faces.append_array(PackedVector3Array([a,b,c,b,d,c]))


func _add_surface(title: String, faces: PackedVector3Array, material: Material, origin: Vector3, physical: bool) -> void:
	var body:=StaticBody3D.new()
	body.name=title
	body.position=origin
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in faces:
		st.add_vertex(p)
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=material
	mesh.layers=CAVE
	mesh.name=title+"Art"
	body.add_child(mesh)
	if physical:
		var hit:=CollisionShape3D.new()
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		var geometry:=faces
		if material==_floor_mat:
			# Keep the original flat collision on the lanes and any surfaces
			# that only need a thin textured skin. Only actual relief is solid.
			geometry=PackedVector3Array()
			for i in range(0,faces.size(),3):
				if maxf(faces[i].y,maxf(faces[i+1].y,faces[i+2].y))<0.028:
					continue
				geometry.append_array(PackedVector3Array([faces[i],faces[i+1],faces[i+2]]))
		shape.set_faces(geometry)
		hit.shape=shape
		body.add_child(hit)
	add_child(body)
