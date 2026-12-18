extends Node3D
class_name JadeAshAdit
## South handoff is flush with the Great Hall link. Left lane stays clear of
## cart rail. The sublevel is climbable on foot with no jumps or moving floor.
const ORIGIN := Vector3(-40.0,-195.0,-197.0)
const LIGHT_LAYER := 2
const MARKS := [
	# x, y, z, half floor width; heights are in ROOFS. First five metres stay level.
	Vector4(0.0,0.0,0.0,6.2), Vector4(0.0,0.0,-5.5,6.2),
	Vector4(0.65,0.80,-10.5,7.55), Vector4(1.02,1.67,-16.0,8.45),
	Vector4(0.0,2.72,-21.8,8.1), Vector4(-1.72,3.77,-27.6,7.10),
	Vector4(-2.97,4.93,-33.8,6.32), Vector4(-2.8,6.07,-40.0,5.23),
	Vector4(-1.88,7.10,-45.6,4.9), Vector4(-1.33,7.60,-50.0,4.4),
	Vector4(-1.33,7.60,-53.0,4.4),
]
const ROOFS := [5.9,5.9,6.9,9.3,11.8,9.4,7.92,6.72,5.56,5.20,5.15]
const RING_STEPS := 16

var entry := Vector3.ZERO
var arrival_facing := Vector3.FORWARD
var exit := Vector3.ZERO
var exit_facing := Vector3.FORWARD
var track := PackedVector3Array()

const FINISH := preload("res://scripts/jade_worksite_finishes.gd")
const BASALT := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float is_floor = 0.0;
varying vec3 rock_p;
varying vec3 face_n;
float hash(vec3 p) {
	p=fract(p*vec3(0.3183,0.3679,0.2718)+vec3(0.12,0.37,0.59));
	p*=19.0;
	return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float bed(vec3 p) {
	vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),
		hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),
		mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	rock_p=VERTEX;
	face_n=NORMAL;
}
void fragment(){
	vec3 p=rock_p;
	vec3 n=normalize(face_n);
	float fold=bed(p*0.34);
	float spine=abs(sin(p.y*2.85+p.x*0.42+p.z*0.61+fold*5.1));
	float chip=bed(p*vec3(1.19,1.8,1.33)+vec3(1.2));
	float seams=1.0-smoothstep(0.07,0.25,spine);
	float charcoal=bed(p*vec3(0.96,1.32,0.82));
	float polished=smoothstep(0.31,0.77,bed(p*0.51+vec3(0,17,0)));
	vec3 dark=vec3(0.083,0.075,0.086);
	vec3 warm=vec3(0.203,0.146,0.117);
	float backs=abs(sin(p.x*3.6+p.z*.71+p.y*.36+fold*4.97));
	float slabs=(1.0-smoothstep(.06,.29,backs))*smoothstep(.36,.72,chip);
	float soot=smoothstep(.35,.81,bed(p*vec3(.74,.19,.57)+22.4))*(1.-is_floor*.35);
	float warm_end=smoothstep(18.,49.,-p.z);
	vec3 stone=mix(dark,warm,smoothstep(.15,.86,fold*.64+chip*.36));
	stone=mix(stone,stone*vec3(.51,.55,.65),soot*.54);
	stone=mix(stone,vec3(.24,.102,.068),warm_end*(1.-soot)*.39);
	float worn_path=(1.0-smoothstep(1.9,4.8,abs(p.x)))*is_floor;
	ALBEDO=stone*(0.73+0.35*charcoal)*(1.0-seams*(0.39-is_floor*0.22));
	ALBEDO=mix(ALBEDO,vec3(0.107,0.083,0.073)*(0.78+chip*0.36),worn_path);
	float height=0.088*chip-0.039*seams+0.091*fold-0.074*slabs;
	vec3 rx=cross(dFdy(p),n);
	vec3 ry=cross(n,dFdx(p));
	float d=dot(dFdx(p),rx);
	vec3 slope=sign(d)*(rx*dFdx(height)+ry*dFdy(height))/max(abs(d),0.000001);
	slope*=min(1.0,0.72/max(length(slope),0.002));
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(slope,0)).xyz);
	ROUGHNESS=mix(0.92,0.53,polished*(0.42+worn_path*0.25));
	SPECULAR=0.28+polished*0.13;
	EMISSION=ALBEDO*(0.098+is_floor*0.04);
}
"""



func build(origin := ORIGIN) -> JadeAshAdit:
	name = "AshAdit"
	position = origin
	var stations := _stations()
	var floor_faces := PackedVector3Array()
	var arch_faces := PackedVector3Array()
	var last := PackedVector3Array()
	for i in stations.size():
		var at: Vector4 = stations[i]
		track.append(origin+Vector3(at.x,at.y+0.060,at.z))
		var ring := _arch(at, i)
		if not last.is_empty():
			_quad(floor_faces,last[0],ring[0],last[RING_STEPS],ring[RING_STEPS])
			for j in RING_STEPS:
				_quad(arch_faces,last[j],last[j+1],ring[j],ring[j+1])
		last=ring
	# An end cap after the safe transfer threshold stops a walker who misses
	# the portal, but does not close the station handoff or the dry lane.
	for j in range(1,RING_STEPS-1):
		arch_faces.append_array(PackedVector3Array([last[0],last[j+1],last[j]]))
	var skin := Shader.new()
	skin.code = BASALT
	var rock := ShaderMaterial.new()
	rock.shader = skin
	var path := ShaderMaterial.new()
	path.shader = skin
	path.set_shader_parameter("is_floor",1.0)
	_world_shell("AshWorkingFloor",floor_faces,path)
	_world_shell("BasaltAditsAndAlcove",arch_faces,rock)
	_railwork(stations)
	_lamps_and_minerals(stations)
	entry = origin + Vector3(-2.70,0.0,-2.80)
	exit = origin + Vector3(-3.90,7.60,-50.30)
	return self


static func _stations() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in MARKS.size()-1:
		var a: Vector4 = MARKS[i]
		var b: Vector4 = MARKS[i+1]
		var cuts := maxi(2,ceili(absf(b.z-a.z)/0.91))
		for j in cuts:
			var t := float(j)/cuts
			# Interpolate floor by chord; each shared cross section connects
			# exactly, and the same sampled levels place both rail and path.
			out.append(a.lerp(b,t))
	out.append(MARKS[-1])
	return out


static func _roof(z: float) -> float:
	for i in MARKS.size()-1:
		var a: Vector4 = MARKS[i]
		var b: Vector4 = MARKS[i+1]
		if z >= b.z:
			return lerpf(ROOFS[i],ROOFS[i+1],clampf((z-a.z)/(b.z-a.z),0.0,1.0))
	return ROOFS[-1]


static func _arch(station: Vector4, step: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var top := _roof(station.z)
	var rim := smoothstep(5.1,10.0,absf(station.z))
	# High, one-sided work pocket: uneven rock tucked to the right of the
	# through-line, wider at its entrance; lowest rim itself remains walkable.
	var pocket := (1.0-smoothstep(0.4,6.0,absf(station.z+19.2)))*2.3
	for j in RING_STEPS+1:
		var angle := PI*float(j)/RING_STEPS
		var v := sin(angle)
		var skew := 0.52*sin(station.z*0.29+0.4)*v*rim
		var rough := sin(float(j)*1.72+float(step)*0.24)*0.33 + cos(float(j)*1.06-float(step)*0.53)*0.26
		var x := cos(angle)*(station.w+rough*rim)+skew
		var h := v*top+rough*rim*minf(1.0,v*3.8)
		if x>0.0:
			x += pocket*(1.0 - v*v)
		pts.append(Vector3(station.x+x,station.y+h,station.z))
	return pts


static func _quad(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	out.append_array(PackedVector3Array([a,c,b,c,d,b]))


func _world_shell(title: String, faces: PackedVector3Array, surface: Material) -> void:
	var body := StaticBody3D.new()
	body.name = title
	var bounds := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.backface_collision = true
	concave.set_faces(faces)
	bounds.shape = concave
	body.add_child(bounds)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in faces:
		st.add_vertex(p)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = title + "Visual"
	mesh.mesh = st.commit()
	mesh.material_override = surface
	mesh.layers = LIGHT_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	body.add_child(mesh)
	add_child(body)


func _railwork(stations: Array[Vector4]) -> void:
	var braid := SurfaceTool.new()
	braid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var timber := SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	var progress := 0.0
	for i in stations.size()-1:
		var a: Vector4 = stations[i]
		var b: Vector4 = stations[i+1]
		var delta := Vector3(b.x-a.x,b.y-a.y,b.z-a.z)
		var slope := delta.normalized()
		var span := delta.length()
		var across := slope.cross(Vector3.UP).normalized()
		var from := Vector3(a.x,a.y,a.z)
		var to := Vector3(b.x,b.y,b.z)
		for side: float in [-1.0,1.0]:
			var shift := across * side * 0.56 + Vector3.UP*0.060
			_bar(braid, from+shift, to+shift, 0.066,0.093)
		while progress < span:
			var at := from+slope*progress
			_bar(timber,at+across*0.84+Vector3.UP*0.022,at-across*0.84+Vector3.UP*0.022,0.058,0.22)
			progress+=0.43
		progress-=span
	var rail := _standard(Color(0.26,0.243,0.21),0.56,0.68)
	# Rail mesh is unwrapped in _flush_mesh before assigning this finish.
	FINISH.rail(rail)
	_flush_mesh(braid,"HandLaidAshRail",rail)
	var sleepers := _standard(Color(0.36,0.24,0.15),0.91)
	sleepers.albedo_texture=Mats.wood_texture()
	FINISH.wood(sleepers,0.57)
	_flush_mesh(timber,"CreosoteSleepers",sleepers)


func _lamps_and_minerals(stations: Array[Vector4]) -> void:
	var timber := SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	var iron := _standard(Color(0.22,0.147,0.095),0.81,0.12)
	var amber := _standard(Color(0.94,0.40,0.08),0.47,0.12,Color(0.95,0.39,0.09),1.05)
	var jade := Mats.jadeite().duplicate() as StandardMaterial3D
	jade.albedo_color=Color(0.51,0.64,0.52)
	jade.emission_energy_multiplier=0.41
	var wax := Mats.honey().duplicate() as StandardMaterial3D
	wax.albedo_color=Color(0.62,0.30,0.11)
	wax.emission_energy_multiplier=0.48
	wax.refraction_enabled=false # Opaque-looking wall wax does not need a screen capture.
	jade.uv1_triplanar=true
	jade.uv1_scale=Vector3.ONE*1.4
	jade.cull_mode=BaseMaterial3D.CULL_DISABLED
	wax.cull_mode=BaseMaterial3D.CULL_DISABLED
	for index: int in [1,3,4,6,8,9]:
		var p: Vector4 = MARKS[index]
		var at := Vector3(p.x,p.y,p.z)
		var width := minf(5.2,p.w-0.42)
		var shelf := _roof(p.z)*0.68
		# Old timber portal stays wide: supports sit off both pedestrian lanes.
		for side: float in [-1.0,1.0]:
			var a := at + Vector3(side*width,0.0,0.0)
			var b := a + Vector3.UP*shelf
			_bar(timber,a,b,0.23,0.28)
			_bar(timber,b-Vector3.UP*0.83,b+Vector3(-side*1.27,0.03,0.0),0.18,0.19)
		_bar(timber,at+Vector3(-width-0.18,shelf,0),at+Vector3(width+0.18,shelf,0),0.30,0.24)
		var dir := -1.0 if index%3==0 else 1.0
		var lamp := at+Vector3(dir*(width-0.76),shelf-0.66,0.05)
		_light(lamp,Color(1.0,0.79,0.49),2.55 if index<8 else 2.12,14.0)
		_gem(lamp,Vector3(0.17,0.23,0.17),amber)
		_gem(lamp+Vector3.UP*0.23,Vector3(0.23,0.061,0.23),iron)
		_gem(lamp-Vector3.UP*0.23,Vector3(0.19,0.057,0.19),iron)
	var beams := _standard(Color(0.41,0.28,0.17),0.92)
	beams.albedo_texture=Mats.wood_texture()
	FINISH.wood(beams,0.59)
	_flush_mesh(timber,"DarkTimberFrames",beams)
	# Mineral veins follow the exact generated wall instead of hovering in
	# space where the irregular alcove flares out. Three seams break through.
	var shard := _shard_mesh()
	for seam: Vector3 in [Vector3(-13.5,-1,0.97),Vector3(-20.9,1,1.10),Vector3(-34.8,-1,0.93),Vector3(-44.4,1,0.76)]:
		for j in 10:
			var n := j*2.467+seam.x*0.4
			var z := seam.x + sin(n)*1.39 + float(j-3)*0.25
			var station := _nearest_station(z)
			var y := station.y+1.07+float(j)*0.25+absf(sin(n))*0.67
			var x := _wall_x(stations,z,y,seam.y)
			var a := Vector3(x-seam.y*0.095,y,z)
			var size := seam.z*(0.20+absf(cos(n*1.03))*0.44)
			_vein_piece(shard,a,Vector3(size*0.84,size*1.40,size*0.66),jade,n)
			if j==2 or j==5:
				var drip_y := y-0.52
				var drip_x := _wall_x(stations,z+0.09,drip_y,seam.y)
				_vein_piece(shard,Vector3(drip_x-seam.y*0.090,drip_y,z+0.09),Vector3(size*0.37,size*1.29,size*0.47),wax,n*0.12)
			if j==4:
				_light(a-Vector3.RIGHT*seam.y*0.71,Color(0.39,0.66,0.47),0.73,6.7)
	# Gloom's warmer atmosphere is visible before the exit node takes over.
	_light(Vector3(-1.4,9.3,-51.7),Color(1.0,0.41,0.15),2.6,13.0)


static func _wall_x(stations: Array[Vector4], z: float, y: float, side: float) -> float:
	for i in stations.size()-1:
		if z < stations[i+1].z:
			continue
		var a := _arch(stations[i],i)
		var b := _arch(stations[i+1],i+1)
		var t := clampf((z-a[0].z)/(b[0].z-a[0].z),0.0,1.0)
		for j in RING_STEPS/2:
			var k1 := j if side>0.0 else RING_STEPS-j
			var k2 := k1+1 if side>0.0 else k1-1
			var p := a[k1].lerp(b[k1],t)
			var q := a[k2].lerp(b[k2],t)
			if y <= q.y:
				return lerpf(p.x,q.x,clampf((y-p.y)/maxf(0.001,q.y-p.y),0.0,1.0))
		return a[RING_STEPS/2].lerp(b[RING_STEPS/2],t).x
	return 0.0


static func _shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for row in 3:
		var ring := PackedVector3Array()
		for col in 6:
			var a := float(col)*TAU/6.0+row*0.08*sin(col*7.1)
			var r := (0.60 if row!=1 else 1.0)*(0.88+0.20*sin(a*3.7+row))
			ring.append(Vector3(cos(a)*r,float(row)-1.0+0.19*sin(a*2.4+row),sin(a)*r))
		rings.append(ring)
	for j in 2:
		for i in 6:
			var n := (i+1)%6
			for p: Vector3 in [rings[j][i],rings[j+1][i],rings[j][n],rings[j][n],rings[j+1][i],rings[j+1][n]]:
				st.add_vertex(p)
	for i in range(1,5):
		for p: Vector3 in [rings[0][0],rings[0][i+1],rings[0][i],rings[2][0],rings[2][i],rings[2][i+1]]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


func _vein_piece(shape: Mesh, at: Vector3, size: Vector3, mat: Material, skew: float) -> void:
	var stone := MeshInstance3D.new()
	stone.mesh=shape
	stone.material_override=mat
	stone.position=at
	stone.scale=size
	stone.rotation=Vector3(sin(skew)*0.49,skew,sin(skew*0.47)*0.33)
	stone.layers=LIGHT_LAYER
	stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stone)


static func _nearest_station(z: float) -> Vector4:
	for i in MARKS.size()-1:
		var a: Vector4 = MARKS[i]
		var b: Vector4 = MARKS[i+1]
		if z>=b.z:
			return a.lerp(b,clampf((z-a.z)/(b.z-a.z),0.0,1.0))
	return MARKS[-1]


func _light(at: Vector3, tint: Color, e: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.light_energy=e
	light.omni_range=reach
	light.light_cull_mask=LIGHT_LAYER|1
	light.shadow_enabled=false
	add_child(light)


func _gem(at: Vector3, dimensions: Vector3, surface: Material, seed_ := 0.0) -> void:
	var mesh := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius=1.0
	shape.height=2.0
	shape.radial_segments=7
	shape.rings=4
	mesh.mesh=shape
	mesh.scale=dimensions
	mesh.position=at
	mesh.rotation=Vector3(sin(seed_)*0.48,seed_,cos(seed_)*0.49)
	mesh.material_override=surface
	mesh.layers=LIGHT_LAYER
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)


static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, vertical: float, across: float) -> void:
	var heading := (b-a).normalized()
	var n := heading.cross(Vector3.UP).normalized()
	if n.length_squared() < 0.01:
		n=Vector3.RIGHT
	var up := n.cross(heading).normalized()*vertical*0.5
	n*=across*0.5
	var p: Array[Vector3] = [a-up-n,a-up+n,a+up+n,a+up-n,b-up-n,b-up+n,b+up+n,b+up-n]
	var indices := [0,2,1,0,3,2,4,5,6,4,6,7,0,1,5,0,5,4,1,2,6,1,6,5,2,3,7,2,7,6,3,0,4,3,4,7]
	for f in range(0,indices.size(),3):
		var n_f: Vector3 = (p[indices[f+1]]-p[indices[f]]).cross(p[indices[f+2]]-p[indices[f]])
		for j in 3:
			var v := p[indices[f+j]]
			var uv := Vector2(v.x,v.z) if absf(n_f.y)>=maxf(absf(n_f.x),absf(n_f.z)) else (
				Vector2(v.z,v.y) if absf(n_f.x)>absf(n_f.z) else Vector2(v.x,v.y))
			st.set_uv(uv*0.71)
			st.add_vertex(v)


func _flush_mesh(st: SurfaceTool, title: String, surface: Material) -> void:
	st.generate_normals()
	if surface is StandardMaterial3D and surface.normal_enabled:
		st.generate_tangents()
	var m := MeshInstance3D.new()
	m.name=title
	m.mesh=st.commit()
	m.material_override=surface
	m.layers=LIGHT_LAYER
	add_child(m)


static func _standard(albedo: Color, roughness: float, metallic := 0.0,
		glow := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=albedo
	mat.roughness=roughness
	mat.metallic=metallic
	if energy>0.0:
		mat.emission_enabled=true
		mat.emission=glow
		mat.emission_energy_multiplier=energy
	return mat
