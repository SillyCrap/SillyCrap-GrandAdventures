extends Node3D
class_name BearCrag
## A weather-carved bear and a hanging glacier. This distant landmark is visual only;
## HighMountain owns the playable summit, cave trigger and encounter.

const SIDE_COUNT := 32
var head := Vector3.ZERO
var _rock: ShaderMaterial
var _frost: StandardMaterial3D
var _cavity: StandardMaterial3D
var _ice: ShaderMaterial
var _ice_and_schist: ShaderMaterial
var _deep_ice: ShaderMaterial
var _shade: StandardMaterial3D


func build(at: Vector3) -> BearCrag:
	name = "BearCrag"
	position = at
	_palette()
	# One continuous cleaved mountain rises behind the face. Lateral ribs below
	# knit the carved cheeks into its shoulder gullies, not into rounded domes.
	_massif()
	_rib(Vector3(-48,128,-15),Vector3(38,72,46),1.53,_rock)
	_rib(Vector3(51,144,-21),Vector3(35,71,48),2.82,_rock)
	_rib(Vector3(-35,112,7),Vector3(31,59,39),5.18,_rock)
	_rib(Vector3(39,128,13),Vector3(27,60,37),3.82,_rock)
	# The first version put the giant *visual* aperture at ringside
	# height. Recess it up into the headwall so the actual gym is carved
	# into the foot of the ridge rather than standing inside a giant flat jaw.
	head = Vector3(0.0, 204.0, 5.0)

	# Restore the concept's tall roaring throat, carved down through the
	# hanging ice. This landmark is high above the separate walkable gym.
	var mouth := head + Vector3(-0.58, -26.2, 44.1)
	_mouth_shell(mouth,1.14,true)
	# Buttress the low jaw into the headwall so its silhouette stays seated
	# even when it is seen from below on the pass or the ferry.
	_rib(head+Vector3(-1.2,-56.0,25.2),Vector3(31.8,17.1,25.5),3.91,_rock)
	var chin := _rib(head+Vector3(-0.8,-54.8,40.1),Vector3(20.8,8.88,18.2),5.92,_rock)
	chin.rotation.z = 0.064
	var nose_back := _rib(head+Vector3(0.5,0.3,32.1),Vector3(11.8,16.1,22.3),0.84,_rock)
	nose_back.rotation.z = -0.072
	for side in [-1.0, 1.0]:
		var s: float = side
		var ear := _rib(head + Vector3(35.7 * s, 35.4 + s * 1.6, 0.7), Vector3(12.1, 13.9, 11.6), s * 2.6, _rock)
		ear.rotation.z = -s * 0.30
		var inset := _rib(head + Vector3(35.7 * s, 35.0 + s * 1.6, 11.9), Vector3(6.5, 6.7, 3.85), s, _shade)
		inset.rotation.z = -s * 0.23
		var cheek := _rib(head + Vector3((27.8 + s * 0.8) * s, -12.9+s*1.7, 21.6),
			Vector3(19.0,30.4,24.7),s*4.4,_rock,s)
		cheek.rotation.z = s * 0.12
		var brow := _rib(head + Vector3(17.9 * s, 11.1, 33.4), Vector3(13.3, 5.5, 9.9), s * 2.9, _rock)
		brow.rotation.z = s * 0.14
		# Low beveled slit, not a deep skull socket. Its bed overlaps
		# the cheek and snout so it reads as cut into the stone.
		var socket := _rib(head + Vector3(17.9 * s, 6.2, 45.1), Vector3(5.88, 2.18, 2.58), s * 1.7, _shade)
		socket.rotation.z = -s*0.16
		var eye := _rib(head + Vector3(17.65 * s, 6.21,46.74),Vector3(2.45,1.12,1.78),s*0.71,_cavity)
		eye.rotation.z = -s*0.13
		var lower_lid := _rib(head + Vector3(17.9 * s,3.14,44.3),Vector3(7.52,2.38,3.02),s*3.81,_rock)
		lower_lid.rotation.z = -s*0.14
		_rib(head + Vector3(9.7 * s, -10.7, 48.0), Vector3(13.3, 9.7 + s * 0.7, 14.3), s * 1.7, _rock)
		# The snow-fed cheeks break into the same long rock spurs as the mountain.
		var shoulder := _rib(head + Vector3(38*s,-19,13),Vector3(14,34,22),3.2+s,_rock,s)
		shoulder.rotation.z = -s*0.21
	_rib(head + Vector3(0, 14, 14), Vector3(31, 26, 25), 2.0, _rock)
	# A supporting crest connects the taller ear cutouts to the main
	# crown without filling the outline between them.
	for side in [-1.0,1.0]:
		var s: float = side
		var crest := _rib(head+Vector3(s*30.8,21.2,-7.68),Vector3(16.0,23.4,20.4),s*1.82,_rock)
		crest.rotation.z = -s*0.21
	_rib(head + Vector3(0, -5.0, 58.5), Vector3(12.1, 6.4, 7.1), 1.7, _shade)
	var left := _rib(head + Vector3(-4.9,-5.20,65.18),Vector3(2.69,1.80,0.86),1.5,_cavity)
	left.rotation.z = -0.27
	var right := _rib(head + Vector3(4.8,-5.20,65.16),Vector3(2.66,1.76,0.82),2.2,_cavity)
	right.rotation.z = 0.23

	# Offset hanging teeth against the shadowed throat. A few long ones
	# carry the fractured edge into the view from halfway up the switchback.
	for i in [2,3,4,5,6,7,8,9,10,11,12,13,14]:
		var a:=TAU*float(i)/SIDE_COUNT
		var socket:=_mouth_point(mouth,Vector3(20,22,12),1.14,2,i,true)
		var broad:=maxf(0.0,sin(a))
		var length_:=3.1+6.6*broad+3.0*pow(absf(sin(float(i)*2.17)),3.0)
		socket.y+=1.22
		socket.z+=0.63
		_icicle(socket,length_,0.60+0.52*broad+0.15*sin(float(i)*2.68),float(i)*1.03)
	_glacier(mouth+Vector3(0,-3.4,-3.0))
	return self


func _mouth_shell(center: Vector3, vertical := 1.0, landmark := false) -> void:
	var rings: Array[PackedVector3Array] = []
	var dims := [Vector3(32,32,-7),Vector3(25,25,7),Vector3(20,22,12),
		Vector3(18.4,20,5.7),Vector3(16,18,-2.7),Vector3(14.4,16.8,-15)]
	for ring in dims.size():
		var points := PackedVector3Array()
		var dims_r: Vector3 = dims[ring]
		for i in SIDE_COUNT:
			points.append(_mouth_point(center,dims_r,vertical,ring,i,landmark))
		rings.append(points)
	for i in range(rings.size() - 1):
		var surf := SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in SIDE_COUNT:
			var n := (j + 1) % SIDE_COUNT
			if landmark and i==2:
				surf.set_color(Color(0.45+0.22*sin(j*1.93),0,0,1))
			_tri(surf, rings[i][j], rings[i + 1][j], rings[i + 1][n])
			_tri(surf, rings[i][j], rings[i + 1][n], rings[i][n])
		var mat: Material = [_rock,_rock,_ice_and_schist,_deep_ice,_deep_ice][i] if landmark else [_rock, _rock, _ice if vertical > 0.75 else _shade, _shade, _cavity][i]
		_surface(surf, mat)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := rings.back() as PackedVector3Array
	for i in SIDE_COUNT:
		_tri(cap, back[i], center + Vector3(0,0,-18), back[(i + 1) % SIDE_COUNT])
	_surface(cap, _cavity)


static func _mouth_point(center: Vector3,dims: Vector3,vertical: float,ring: int,index: int,landmark: bool) -> Vector3:
	var a := TAU * float(index) / SIDE_COUNT
	var jag := 1.0 + 0.083*sin(5.0*a + 0.21*ring) + 0.053*cos(9.0*a - 0.3*ring) + 0.023*sin(a*13.0)
	var px := cos(a)*dims.x*jag
	var py := sin(a)*dims.y*(1.10 if sin(a)<0.0 else 0.85)*jag*vertical
	var depth := dims.z+2.5*cos(3.0*a)+1.2*sin(a*6.0)
	if landmark:
		px*=1.0-0.24*smoothstep(0.04,0.87,-sin(a))
		py+=1.16*sin(a*2.0+0.21*ring)
		depth+=sin(a*7.0+0.89)*0.83
	return center+Vector3(px,py,depth)


func _glacier(mouth: Vector3) -> void:
	# Several glacial tongues swell around rock ribs and split along
	# shear troughs. They expose dark schist in the clefts and have a
	# staggered toe instead of one rectangular hanging blue curtain.
	const COLS := 43
	const ROWS := 23
	var sheet := PackedVector3Array()
	var exposure := PackedFloat32Array()
	for j in ROWS+1:
		var t := float(j)/ROWS
		for i in COLS:
			var u := float(i)/(COLS-1)*2.0-1.0
			var side := absf(u)
			var lobe := pow(absf(sin(u*11.26+sin(t*5.6+u*4.72)*0.48)),2.01)
			var tongue := 5.4*lobe+2.7*sin(u*18.4+t*2.6)+1.7*cos(u*33.1-t*1.19)
			var split := _crevasse(u,t)
			var cutoff := 1.0-pow(side,2.2)
			var broken_heel := 7.2*sin(u*12.7+0.52)+3.8*sin(u*24.9)
			var toe := -26.1+side*5.8-t*(37.4*cutoff+12.1+1.12*tongue)+sin(u*3.4)*1.5
			toe += broken_heel*pow(t,2.5)
			var x := (29.6+7.25*t)*u+sin(t*7.1+u*11.6)*0.64
			var z := 15.1-side*10.2-t*(18.5+4.13*sin(u*2.3))+tongue*(0.18+0.87*t)
			var recess := pow(split,1.8)*smoothstep(0.02,0.62,t)
			z -= recess*(1.70+2.42*t)
			sheet.append(mouth+Vector3(x,toe,z))
			var edge := 1.0-smoothstep(0.72-0.09*t,0.98-0.10*t,side + 0.065*sin(t*13.0+u*28.1))
			var gutter := smoothstep(0.52,0.94,split)*smoothstep(0.10,0.66,t)
			var ribbon := 0.66+0.32*lobe+0.13*sin(u*18.1+t*6.6)
			exposure.append(clampf(ribbon*(1.0-gutter*0.95)*edge,0.0,1.0))
	var foundation := SurfaceTool.new()
	foundation.begin(Mesh.PRIMITIVE_TRIANGLES)
	foundation.set_smooth_group(0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	for j in ROWS:
		for i in COLS-1:
			var k:=j*COLS+i
			var a:=sheet[k]; var b:=sheet[k+1]; var c:=sheet[k+COLS]; var d:=sheet[k+COLS+1]
			var behind := Vector3.FORWARD*4.44+Vector3.DOWN*0.46
			_tri(foundation,a+behind,c+behind,b+behind)
			_tri(foundation,b+behind,c+behind,d+behind)
			var vtx := [k,k+COLS,k+1,k+1,k+COLS,k+COLS+1]
			for n: int in vtx:
				surface.set_color(Color(exposure[n],0,0,1))
				surface.add_vertex(sheet[n])
	_surface(foundation,_rock).name = "GlacierSchistBed"
	_surface(surface,_ice_and_schist).name = "DriftingGlacialTongues"
	for data: Vector2i in [Vector2i(3,9),Vector2i(10,13),Vector2i(13,18),Vector2i(18,14),
		Vector2i(22,17),Vector2i(27,19),Vector2i(32,14),Vector2i(37,16),Vector2i(39,9)]:
		var tip := sheet[data.y*COLS+data.x]+Vector3.BACK*0.28
		var fac := (1.0+sin(float(data.x)*1.72))*0.5
		_icicle(tip,4.1+fac*6.2,0.68+fac*0.38,float(data.x)*0.37)


static func _crevasse(u: float,t: float) -> float:
	var v := u+0.045*sin(t*6.5+u*4.5)+0.029*cos(t*11.9-u*8.5)
	var e := minf(absf(v+0.68),absf(v+0.32))
	e = minf(e,minf(absf(v-0.23),absf(v-0.65)))
	return (1.0-smoothstep(0.009,0.056,e))*smoothstep(0.07,0.41,t)



func _palette() -> void:
	_rock = _shader(CRAG_STONE)
	var painted := Mats.painted("rock")
	_rock.set_shader_parameter("rock_tex",painted if painted else Mats.stone_texture())
	_ice = _shader(CRAG_ICE)
	_deep_ice = _shader(CRAG_DEEP_ICE)
	_ice_and_schist = _shader(CRAG_ICE_SCHIST)
	_ice_and_schist.set_shader_parameter("rock_grain",Mats.painted("rock") if Mats.painted("rock") else Mats.stone_texture())
	_frost = _finish(Color(0.78,0.85,0.89),0.91)
	# The ear insets and broad snout are stone, not flat silhouette fills.
	# Keep the separate dark void unshaded so the carved face reads afar.
	_shade = _finish(Color("#758b95"),0.92)
	_shade.albedo_texture = preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
	_shade.normal_texture = preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
	_shade.normal_enabled = true
	_shade.normal_scale = .71
	_shade.uv1_triplanar = true
	_shade.uv1_world_triplanar = true
	_shade.uv1_scale = Vector3.ONE * .18
	_shade.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cavity = _finish(Color(0.026,0.045,0.062),0.94)
	_cavity.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## The real summit lair receives the same exposed cliff rock and recessed
## icy aperture, in the existing prop envelope. Folk owns its old collider.
func build_portal() -> Node3D:
	name = "BearPeakGlacialMouth"
	_palette()
	position = Vector3(0.0,1.63,-0.88)
	scale = Vector3(0.123,0.085,0.119)
	# Leave the lip and its aperture unobstructed. The stone binding the
	# mouth to the terrain sits entirely to the sides and behind its face.
	_cavity.albedo_color = Color(0.069,0.045,0.030)
	_mouth_shell(Vector3.ZERO)
	_rib(Vector3(-26.4,6.1,-17.9),Vector3(12.4,21.3,14.3),1.67,_rock)
	_rib(Vector3(27.9,8.2,-18.1),Vector3(11.8,22.2,13.1),2.71,_rock)
	_rib(Vector3(0.0,29.8,-22.2),Vector3(23,10.7,17.2),4.11,_rock)
	for i in 8:
		var x := -15.3+float(i)*4.2
		var y := 19.4*sqrt(maxf(0.0,1.0-pow(x/21.0,2.0)))
		_icicle(Vector3(x,y,10.2-absf(x)*0.09),2.0+4.9*absf(sin(i*1.31)),0.55+float(i%3)*0.21,float(i))
	return self


func _massif() -> void:
	# Staggered crowns, deeply cut vertical ridges, and an asymmetric snow line
	# keep the mass behind the face readable at the scale of the whole climb.
	const SECTORS := 48
	var strata := [
		Vector3(10,106,79),Vector3(47,100,79),Vector3(91,91,71),
		Vector3(126,81,65),Vector3(157,72,59),Vector3(188,59,51),
		Vector3(214,45,43),Vector3(246,40,36),Vector3(276,30,28),
		Vector3(305,17,18),Vector3(326,3.2,4.4),
	]
	var skin:=PackedVector3Array()
	for row in strata.size():
		var dims: Vector3 = strata[row]
		var t := float(row)/(strata.size()-1)
		for j in SECTORS:
			var a := TAU*j/SECTORS
			var snap := _angular(a*7.0+t*2.1+sin(a*3.0)*0.81)
			var scar := _angular(a*11.0-t*5.2)
			var ridge := 1.0+snap*0.174+scar*0.084+cos(a*3.0+t*2.6)*0.11
			var lean := Vector2(-9.0+t*27.0,-40.0+t*9.0+cos(t*PI*0.5)*5.0)
			var x := lean.x+cos(a)*dims.y*ridge
			var z := lean.y+sin(a)*dims.z*(ridge+0.085*sin(a+t*5.1))
			var y := dims.x + (snap*8.1+scar*6.5+cos(a*2.0)*6.5)*sin(t*PI) + sin(a*3.0)*2.5*t
			skin.append(Vector3(x,y,z))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for row in strata.size()-1:
		for i in SECTORS:
			var a := row*SECTORS+i
			var next := row*SECTORS+(i+1)%SECTORS
			_tri(st,skin[a],skin[a+SECTORS],skin[next])
			_tri(st,skin[next],skin[a+SECTORS],skin[next+SECTORS])
	var pin := Vector3(18.0,327.8,-30.7)
	var rim := (strata.size()-1)*SECTORS
	for i in SECTORS:
		_tri(st,skin[rim+i],pin,skin[rim+(i+1)%SECTORS])
	_surface(st,_rock).name = "FracturedAlpineMassif"


static func _angular(a: float) -> float:
	return 1.0-4.0*absf(fposmod(a,TAU)/TAU-0.5)


static func _shader(code: String) -> ShaderMaterial:
	var source:=Shader.new()
	source.code=code
	var mat:=ShaderMaterial.new()
	mat.shader=source
	return mat


func _icicle(at: Vector3, length: float, radius: float, seed: float) -> void:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := at + Vector3(sin(seed * 2.7) * radius * 0.75, -length, cos(seed * 1.6) * radius * 0.48)
	for j in 6:
		var a := TAU * float(j) / 6.0
		var b := TAU * float(j + 1) / 6.0
		var base_a := at + Vector3(cos(a), 0, sin(a)) * radius
		var base_b := at + Vector3(cos(b), 0, sin(b)) * radius
		var mid_a := base_a.lerp(tip, 0.48) + Vector3(sin(seed + a), 0, cos(seed + a)) * radius * 0.16
		var mid_b := base_b.lerp(tip, 0.48) + Vector3(sin(seed + b), 0, cos(seed + b)) * radius * 0.16
		if length > 0.0:
			_tri(surf, base_a, mid_a, mid_b)
			_tri(surf, base_a, mid_b, base_b)
			_tri(surf, mid_a, tip, mid_b)
		else:
			_tri(surf, base_a, mid_b, mid_a)
			_tri(surf, base_a, base_b, mid_b)
			_tri(surf, mid_a, mid_b, tip)
	_surface(surf, _ice)


func _rib(at: Vector3, radii: Vector3, seed: float, mat: Material, erosion_side := 0.0) -> MeshInstance3D:
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 11
	const SIDES := 19
	for j in RINGS:
		for i in SIDES:
			var a := _eroded_point(j, i, RINGS, SIDES, seed, erosion_side) * radii
			var b := _eroded_point(j + 1, i, RINGS, SIDES, seed, erosion_side) * radii
			var c := _eroded_point(j + 1, i + 1, RINGS, SIDES, seed, erosion_side) * radii
			var d := _eroded_point(j, i + 1, RINGS, SIDES, seed, erosion_side) * radii
			if j < RINGS - 1:
				_tri(surf, a, c, b)
			if j > 0:
				_tri(surf, a, d, c)
	var instance := _surface(surf, mat)
	instance.position = at
	return instance


# Planar fractures run the length of the cheek-to-shoulder bedding.
# Only the two cheek and shoulder meshes use this cut, retaining the
# silhouette/mesh budget and keeping all colliders and the eye sockets intact.
static func _eroded_point(j: int,i: int,rings: int,sides: int,seed: float,side: float) -> Vector3:
	var p := _point(j,i,rings,sides,seed)
	if side == 0.0:
		return p
	var n := absf(p.y)
	var flank := smoothstep(-0.12,0.6,p.z) * (1.0-pow(n,4.0))
	var bedding := p.x*side+0.21*p.y+0.04*sin(p.y*6.5)
	# Three fixed fracture planes rather than another layer of round lobes.
	var escarpment := maxf(0.0,1.0-absf(bedding-0.31)*3.35)
	var gully := maxf(0.0,1.0-absf(bedding+0.23)*4.6)
	p.z -= (0.18+0.23*gully-0.14*escarpment)*flank
	p.x += side*0.28*maxf(0.0,-p.y)*(1.0-n*0.35)
	return p


static func _point(j: int, i: int, rings: int, sides: int, seed: float) -> Vector3:
	var elevation := -PI * 0.5 + PI * float(j) / float(rings)
	var a := TAU * float(i) / float(sides)
	var flat := cos(elevation)
	var ridges := 1.0 + (0.16 * _angular(a * 5.0 + 0.95 * seed + j * 0.46) +
		0.084 * _angular(a * 8.0 + j * 0.83 + seed)) * flat
	var lean := 0.13 * sin(seed + elevation * 2.2) * sin(elevation)
	return Vector3(cos(a) * flat * ridges + lean, sin(elevation), sin(a) * flat * ridges)


static func _tri(surf: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surf.add_vertex(a)
	surf.add_vertex(b)
	surf.add_vertex(c)


func _surface(surf: SurfaceTool, mat: Material) -> MeshInstance3D:
	surf.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surf.commit()
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


static func _finish(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


const CRAG_STONE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 rock_pos;
varying vec3 slope;
float h(vec3 p){p=fract(p*0.31831+vec3(0.23,0.19,0.13))*17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n(vec3 p){
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(
		mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec3 relief_normal(vec3 s,vec3 base,float h) {
	vec3 dx=dFdx(s),dy=dFdy(s);
	vec3 rx=cross(dy,base),ry=cross(base,dx);
	float det=dot(dx,rx);
	vec3 bump=(rx*dFdx(h)+ry*dFdy(h))*(sign(det)/max(abs(det),0.00008));
	float strength=1.0/(1.0+0.85*length(bump));
	return normalize(base-bump*strength);
}
void vertex(){rock_pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;slope=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 p=rock_pos;
	float weather=n(p*0.061);
	float stone=n(p*vec3(0.43,0.57,0.34));
	float chips=n(p*1.79);
	// Each major bed turns with the deep folds rather than wrapping as even stripes.
	float bed=p.y*0.47+p.x*0.20-p.z*0.11+weather*2.08+stone*0.47;
	float seam_pos=abs(fract(bed)-0.53);
	float seam_mask=smoothstep(0.24,0.77,stone);
	float seam=(1.0-smoothstep(0.027,max(0.10,fwidth(bed)*1.13),seam_pos))*seam_mask;
	float ledge=seam_mask*(1.0-smoothstep(0.065,0.29,abs(fract(bed)-0.68)));
	float fault=abs(fract(p.x*0.146-p.y*0.06+p.z*.13+stone*.36)-0.51);
	float split=(1.0-smoothstep(0.017,0.19,fault))*smoothstep(0.41,0.80,weather);
	float cut=seam+0.42*split;
	float frost_height=smoothstep(175.0,322.0,p.y+weather*11.0);
	float face_slope=(FRONT_FACING?slope.y:-slope.y);
	float snowbank=smoothstep(0.39,0.79,face_slope+(weather-0.48)*0.40)
		*(0.72+0.28*frost_height);
	float crest=smoothstep(255.0,338.0,p.y+stone*14.0)*smoothstep(0.22,0.66,face_slope);
	float rime=smoothstep(233.0,279.0,p.y+weather*18.5)
		*smoothstep(0.23,0.76,weather*0.71+stone*0.38)*smoothstep(-0.35,0.60,face_slope);
	float snow=max(max(snowbank,crest),rime*0.55);
	vec3 w=pow(abs(slope),vec3(2.85)); w/=max(dot(w,vec3(1.0)),0.001);
	// De-phase projected grain across broad folds without repeating atlas
	// tiles or adding additional sampler reads.
	vec3 warp=p*vec3(.185,.247,.209)+vec3(weather*.69,stone*.17,weather*.87+stone*.14);
	vec3 grain=texture(rock_tex,warp.zy).rgb*w.x+texture(rock_tex,warp.xz).rgb*w.y
		+texture(rock_tex,warp.xy).rgb*w.z;
	vec3 slate=mix(vec3(0.143,0.158,0.178),vec3(0.36,0.366,0.368),clamp(weather*0.57+stone*0.48,0.0,1.0));
	// Quartz catches the scarp edges, sheltered hollows keep the cold blue-grey.
	slate*=(0.86+0.19*chips-cut*0.34+ledge*0.084)*mix(vec3(0.76),grain*1.49,0.52);
	slate+=vec3(0.021,0.030,0.034)*ledge;
	float raised = (stone*0.29+chips*0.047+ledge*0.15-cut*0.16)*(1.0-snow*0.86);
	NORMAL=relief_normal(VERTEX,normalize(NORMAL),raised);
	vec3 snow_color=mix(vec3(0.57,0.65,0.73),vec3(0.91,0.93,0.94),0.48+weather*0.40);
	ALBEDO=mix(slate,snow_color,snow);
	EMISSION=ALBEDO*0.026;
	ROUGHNESS=mix(0.94,0.81,snow); SPECULAR=0.27;
}
"""


const CRAG_ICE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying vec3 ice_pos;
float grains(vec3 p){
	return sin(p.x*1.72+sin(p.y*0.25+p.z*0.79)*0.99)*cos(p.z*1.49-p.y*0.039);
}
void vertex(){ice_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec3 p=ice_pos;
	float veins=grains(p*vec3(0.83,0.38,0.73))*0.5+0.5;
	float ties=grains(p*vec3(2.8,0.27,1.2))*0.5+0.5;
	float glaze=pow(1.0-clamp(abs(dot(normalize(NORMAL),VIEW)),0.0,1.0),2.0);
	float streak = grains(p*vec3(0.36,0.13,0.73))*0.5+0.5;
	float fractures = 1.0-smoothstep(0.08,0.21,abs(sin(p.x*0.68+p.z*0.7+streak*2.85)));
	vec3 slate=mix(vec3(0.17,0.29,0.38),vec3(0.62,0.76,0.80),veins*0.48+ties*0.17+glaze*0.22+streak*0.13);
	vec3 stressed = slate*vec3(0.58,0.73,0.85);
	ALBEDO=mix(slate,stressed,fractures*smoothstep(0.19,0.68,streak)*0.43);
	ROUGHNESS=mix(0.68,0.36,veins);
	SPECULAR=0.45;
}
"""


# The dark strips are cut into the same sheet. Smoothly varying ice coverage
# replaces the former rectangular holes between rows of the grid.
const CRAG_ICE_SCHIST := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D rock_grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p3;
varying vec3 n3;
void vertex(){p3=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;n3=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	highp vec3 p=p3;
	float lamina=0.5+0.5*sin(p.x*1.06+p.z*.13+sin(p.y*.103+p.z*.40)*0.93);
	float swirls=0.5+0.5*sin(p.x*.34+p.y*.071+p.z*.384+sin(p.x*.151-p.y*.11)*1.53);
	float fractures=1.0-smoothstep(0.034,0.18,abs(sin(p.x*.39+p.z*.507+swirls*1.61)));
	float frost=smoothstep(0.19,0.8,abs(n3.y)+lamina*.28+swirls*0.24);
	vec3 w = pow(abs(n3),vec3(3.0)); w /= max(dot(w,vec3(1.0)),0.0001);
	vec3 grain=texture(rock_grain,p.zy*.13).rgb*w.x + texture(rock_grain,p.xz*.13).rgb*w.y + texture(rock_grain,p.xy*.13).rgb*w.z;
	float mineral=smoothstep(.23,.82,lamina*.49+swirls*.39+frost*.28);
	vec3 shale=mix(vec3(.145,.153,.174),vec3(.39,.377,.352),mineral)*mix(vec3(.76),1.32*grain,.68);
	vec3 ice=mix(vec3(.28,.39,.47),vec3(.66,.74,.77),lamina*.35+frost*.52+swirls*.13);
	ice *= (0.91 + grain*0.18) * (1.0-fractures*.20);
	float mask=smoothstep(.17,.86,COLOR.r + (swirls-.5)*.19+(lamina-.5)*.15);
	ALBEDO=mix(shale,ice,mask);
	ROUGHNESS=mix(.92,.57+frost*.20,mask);
	SPECULAR=mix(.15,.35,mask);
}
"""


# Low-contrast blue bands in the dry recess give real apparent depth without
# a light source, see-through geometry, or changing the playable cave lights.
const CRAG_DEEP_ICE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying vec3 sp;
void vertex(){sp=VERTEX;}
void fragment(){
	float r=sin(sp.x*0.71+sin(sp.y*.21+sp.z*.6)*1.44)*sin(sp.z*.82+sp.y*.096);
	float frost=smoothstep(-.39,.93,r);
	vec3 stone=mix(vec3(.045,.071,.095),vec3(.120,.195,.254),frost);
	ALBEDO=stone;
	EMISSION=stone*.042;
	ROUGHNESS=.8-frost*.23;
	SPECULAR=.18+frost*.06;
}
"""
