extends Node3D
class_name JadeHoneyveinLower
## Honeyvein's assembly starts exactly at the east corridor seam. Everything
## beyond it is real walkable rock; amber liquid is visual and has no speed effect.

const EAST_ENTRY := Vector3(-102.0,-215.0,-123.0)
const SECTIONS := [
	Vector3(0.0,3.80,5.10), Vector3(4.5,3.92,5.22), Vector3(8.8,5.7,6.75),
	Vector3(14.0,10.8,9.7), Vector3(22.0,15.2,12.65), Vector3(32.5,16.2,12.0),
	Vector3(41.0,14.8,11.1), Vector3(49.0,12.1,8.75), Vector3(54.0,8.30,6.7),
	Vector3(58.0,3.20,4.6), Vector3(59.4,0.0,0.0),
]
const LOCAL_TRACK := [
	Vector3(0,0,0),Vector3(-4.7,0,0),Vector3(-9.0,0,0.48),
	Vector3(-13.9,0,2.62),Vector3(-18.4,0,4.45),Vector3(-24.0,0,5.35),
	Vector3(-31.4,0,5.4),Vector3(-40.0,0,5.4),Vector3(-48.0,0,5.4),
]

var entry := EAST_ENTRY
var arrival_facing := Vector3.LEFT
var track := PackedVector3Array()
var board_deck := EAST_ENTRY + Vector3(-36.4,0.38,8.15)

var _stone: ShaderMaterial
var _honey: ShaderMaterial
var _steel: StandardMaterial3D
var _jade: StandardMaterial3D
var _jade_edge: StandardMaterial3D
var _wood: Material
var _timber: Material

const WET_ROCK := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying vec3 wp;
varying vec3 wn;
uniform vec3 origin = vec3(-102.0,-215.0,-123.0);
float h(vec2 p){vec3 x=fract(vec3(p.xyx)*0.1031); x+=dot(x,x.yzx+33.33);return fract((x.x+x.y)*x.z);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-origin;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 n=normalize(wn);
	float floor_mask=smoothstep(0.40,0.88,abs(n.y))*(1.0-smoothstep(1.1,3.1,wp.y));
	vec2 p=mix(vec2(wp.x+wp.z*0.60,wp.y),wp.xz,floor_mask);
	float form=noise2(p*0.31+7.132);
	float bed=noise2(vec2(p.x*0.43,p.y*1.09+form*1.62));
	float fine=noise2(p*4.27+form);
	float talus=noise2(p*0.95+vec2(17.32,6.27));
	// Damp capillary stains climb a few patches of the low wall, not the whole room.
	float wicked=(1.0-smoothstep(0.09,1.65,wp.y+bed*0.77))*smoothstep(0.46,0.80,form);
	float damp=max(smoothstep(0.42,0.78,talus+0.14*form)*floor_mask,wicked*.78);
	float line=abs(sin(p.y*5.8+p.x*.28+form*4.2+bed*1.32));
	float bedding=(1.0-smoothstep(.045,.24,line))*smoothstep(.32,.68,talus);
	float flakes=smoothstep(.59,.88,noise2(p*vec2(5.3,7.0)+13.7));
	vec3 darker=vec3(0.113,0.127,0.106);
	vec3 chalk=vec3(0.265,0.252,0.191);
	vec3 silt=vec3(0.234,0.173,0.105);
	vec3 stone=mix(darker,chalk,form*0.75+bed*0.25);
	stone=mix(stone,silt,floor_mask*(0.50+0.32*talus));
	stone*=0.77+fine*0.32+bedding*.16+flakes*.11;
	stone=mix(stone,vec3(.335,.221,.098),wicked*bed*.42);
	stone=mix(stone,stone*vec3(0.50,0.65,0.63),damp*0.37);
	ALBEDO=stone;
	EMISSION=stone*(.081+.055*damp);
	ROUGHNESS=mix(0.95,0.43,damp);
	SPECULAR=mix(0.18,0.31,damp);
	float raised=(bed*0.071+fine*0.025+bedding*.047+flakes*.038)*mix(1.10,0.62,floor_mask)*(1.-damp*.32);
	vec3 dx=dFdx(wp),dy=dFdy(wp);
	vec3 rx=cross(dy,n),ry=cross(n,dx);
	float det=dot(dx,rx);
	vec3 grade=sign(det)*(rx*dFdx(raised)+ry*dFdy(raised))/max(abs(det),0.000001);
	grade*=min(1.0,0.43/max(length(grade),0.001));
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n-grade),0.0)).xyz);
}
"""

const AMBER := """
shader_type spatial;
render_mode diffuse_burley,cull_disabled;
varying vec3 local_p;
void vertex(){
	local_p=VERTEX;
	float body=1.0-smoothstep(0.60,0.98,abs(UV.x*2.0-1.0));
	VERTEX.y+=(sin(VERTEX.x*2.7-TIME*1.3)*0.009+sin(VERTEX.z*5.1-TIME*0.7)*0.014)*body;
}
void fragment(){
	float side=abs(UV.x*2.0-1.0);
	float t=TIME*.23;
	float thread=sin(local_p.x*.59+local_p.z*2.6+sin(local_p.x*1.2-t)*.79)*.5+.5;
	float eddy=.5+.5*sin(local_p.x*.75+local_p.z*1.94+sin(local_p.z*3.8+t)*.91-t);
	float grain=sin(local_p.x*3.8+local_p.z*8.1-TIME*.72)*0.5+0.5;
	float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.2);
	float margin=smoothstep(.32,.98,side+(.5-eddy)*.19);
	vec3 golden=mix(vec3(.37,.115,.009),vec3(.74,.343,.031),eddy);
	ALBEDO=mix(golden,vec3(.91,.57,.106),margin)*(.88+thread*.12+grain*.054);
	EMISSION=vec3(0.71,0.285,0.026)*(0.17+thread*0.092+f*0.16);
	NORMAL=normalize(NORMAL+vec3((grain-0.5)*0.11,(thread-0.5)*0.07,0.0));
	ROUGHNESS=mix(.37,.52,margin)+eddy*.036;
	SPECULAR=0.46;
}
"""


func build() -> JadeHoneyveinLower:
	name = "HoneyveinLowerWorks"
	position = EAST_ENTRY
	track.clear()
	for p: Vector3 in LOCAL_TRACK:
		track.append(EAST_ENTRY+p)
	_wood = Mats.wood()
	_timber = Mats.dark_wood()
	_steel = _mat(Color(0.27,0.29,0.26),0.52,0.58)
	_jade = Mats.jadeite().duplicate() as StandardMaterial3D
	_jade.albedo_color = Color(0.69,0.96,0.78)
	_jade.uv1_triplanar=true
	_jade.uv1_scale=Vector3.ONE*0.82
	_jade.emission_energy_multiplier = 0.20
	_jade_edge = _jade.duplicate() as StandardMaterial3D
	_jade_edge.albedo_color = Color(0.83,1.0,0.72)
	_jade_edge.emission_energy_multiplier = 0.32
	_stone = _shader(WET_ROCK); _stone.set_shader_parameter("origin",EAST_ENTRY)
	_honey = _shader(AMBER)
	_shell()
	_floor()
	_liquid()
	_rails()
	_platform()
	_props()
	return self


func _section(d: float) -> Vector2:
	for i in range(SECTIONS.size()-1):
		var a: Vector3 = SECTIONS[i]
		var b: Vector3 = SECTIONS[i+1]
		if d <= b.x:
			return Vector2(a.y,a.z).lerp(Vector2(b.y,b.z),clampf((d-a.x)/(b.x-a.x),0.0,1.0))
	return Vector2.ZERO


func _profile(x: float) -> Vector2:
	var t := (x+32.1)/13.9
	var half := maxf(0.0,1.0-t*t)
	var width := sqrt(half)*(4.42+0.54*sin(x*0.49)+0.41*cos(x*0.86))
	var center := -3.05+1.00*sin(x*0.31)+0.54*sin(x*0.62)
	return Vector2(center,width)


func _ground_y(x: float,z: float) -> float:
	var section := _profile(x)
	if section.y < 0.16:
		return 0.0
	var side := absf(z-section.x)
	return -0.63*(1.0-smoothstep(maxf(0.05,section.y-0.72),section.y+0.66,side))


func _shell() -> void:
	var st := _surface()
	const LENGTHS := 40
	const SPAN := 14
	var grid := PackedVector3Array()
	for j in range(LENGTHS+1):
		var d := 59.4*float(j)/float(LENGTHS)
		var section := _section(d)
		var work := smoothstep(2.0,12.0,d)
		for i in range(SPAN+1):
			var a := PI*float(i)/float(SPAN)
			var roof := pow(sin(a),0.68)
			var layer := sin(d*0.83+a*6.6)*0.27+sin(d*0.27+a*4.3)*0.51
			var distort := layer*work*roof*minf(1.0,section.x*0.5)
			grid.append(Vector3(-d,roof*section.y+distort,cos(a)*section.x + distort*cos(a)*0.48))
	for j in range(LENGTHS):
		for i in range(SPAN):
			var a := j*(SPAN+1)+i
			_quad(st,grid[a],grid[a+SPAN+1],grid[a+1],grid[a+SPAN+2])
	_attach(st,"HoneyveinWetRockShell",_stone,true)


func _floor() -> void:
	var st := _surface()
	const SPAN := 24
	const LENGTHS := 60
	var grid := PackedVector3Array()
	for j in range(LENGTHS+1):
		var x := -59.4*float(j)/float(LENGTHS)
		var width := _section(-x).x
		for i in range(SPAN+1):
			var z := lerpf(-width,width,float(i)/float(SPAN))
			grid.append(Vector3(x,_ground_y(x,z),z))
	for j in range(LENGTHS):
		for i in range(SPAN):
			var a := j*(SPAN+1)+i
			_quad(st,grid[a],grid[a+1],grid[a+SPAN+1],grid[a+SPAN+2])
	_attach(st,"ContinuousDryCircuitAndSplitBed",_stone,false)
	_floor_collision()


func _floor_collision() -> void:
	# A pet has a broad BoxShape, not a floor ray. Keeping the dry routes on
	# box planes avoids internal triangle contacts catching its leading edge.
	# Supports overlap the corridor and the lane turn, but never the visible
	# amber split. The rest of the bed is a slightly lower height field, not
	# a second coplanar surface fighting the walking supports.
	var body := StaticBody3D.new()
	body.name = "ContinuousDryCircuitAndSplitBedCollision"
	add_child(body)
	_support_box(body, "EastThroatBox", Vector2(-17.90,0.08), Vector2(-3.81,6.8))
	_support_box(body, "RailAndBoardingLaneBox", Vector2(-54.65,-13.0), Vector2(3.13,16.30))
	_support_box(body, "AssayBankBox", Vector2(-51.1,-16.6), Vector2(-16.30,-8.35))
	_support_box(body, "EastCrossStationBox", Vector2(-18.19,-13.20), Vector2(-11.7,12.2))
	_support_box(body, "WestCrossStationBox", Vector2(-54.20,-46.21), Vector2(-11.05,11.05))
	const STEP := 0.5
	const NX := 120
	const NZ := 67
	var samples := PackedFloat32Array()
	samples.resize(NX*NZ)
	for j in range(NZ):
		var z := (float(j) - float(NZ-1)*0.5)*STEP
		for i in range(NX):
			var x := float(i-NX+1)*STEP
			var extent := _section(-x).x
			var d := absf(z)-extent
			samples[j*NX+i] = _ground_y(x,z)-0.045 if d <= 0.48 and extent > 0.0 else NAN
	var hmap := HeightMapShape3D.new()
	hmap.map_width = NX
	hmap.map_depth = NZ
	hmap.map_data = samples
	var height_field := CollisionShape3D.new()
	height_field.name = "RecessedShoreField"
	height_field.shape = hmap
	height_field.position.x = -float(NX-1)*STEP*0.5
	height_field.scale = Vector3(STEP,1.0,STEP)
	body.add_child(height_field)


func _support_box(body: StaticBody3D, label: String, xs: Vector2, zs: Vector2) -> void:
	var block := BoxShape3D.new()
	block.size = Vector3(xs.y-xs.x,0.50,zs.y-zs.x)
	var col := CollisionShape3D.new()
	col.name = label
	col.position = Vector3((xs.x+xs.y)*0.5,-0.25,(zs.x+zs.y)*0.5)
	col.shape = block
	body.add_child(col)


func _liquid() -> void:
	var st := _surface()
	const ROWS := 80
	const SPAN := 10
	for j in range(ROWS+1):
		var t := float(j)/float(ROWS)
		var x := lerpf(-18.45,-45.80,t)
		var section := _profile(x)
		for i in range(SPAN+1):
			var u := float(i)/float(SPAN)
			var z := section.x+(u*2.0-1.0)*section.y*0.91
			var actual := _ground_y(x,z)
			var y := minf(-0.245,actual+0.061)
			st.set_uv(Vector2(u,t))
			st.add_vertex(Vector3(x,y,z))
	for j in range(ROWS):
		for i in range(SPAN):
			var a := j*(SPAN+1)+i
			for index in [a,a+1,a+SPAN+1,a+1,a+SPAN+2,a+SPAN+1]:
				st.add_index(index)
	_attach(st,"AmberSplit",_honey,false)


func _rails() -> void:
	for i in range(LOCAL_TRACK.size()-1):
		var a: Vector3 = LOCAL_TRACK[i]
		var b: Vector3 = LOCAL_TRACK[i+1]
		var dir := (b-a).normalized()
		var across := dir.cross(Vector3.UP)
		for side: float in [-1.0,1.0]:
			var off := across*side*0.59+Vector3.UP*0.12
			_bar(a+off,b+off,0.090,_steel)
		for j in range(maxi(1,roundi(a.distance_to(b)/0.64))):
			var t := (float(j)+0.45)/float(maxi(1,roundi(a.distance_to(b)/0.64)))
			var at := a.lerp(b,t) + Vector3.UP*0.045
			var node := _box(at,Vector3(0.22,0.085,1.86),_timber)
			node.basis = Basis(dir,Vector3.UP,across)
	# A low bumper after the level siding, never across the dry aisle.
	_box(Vector3(-48.14,0.34,5.4),Vector3(0.32,0.26,1.76),_timber)
	for z in [4.67,6.13]:
		_box(Vector3(-48.41,0.39,z),Vector3(0.41,0.78,0.29),_timber)


func _platform() -> void:
	var deck := _surface()
	var path := PackedVector3Array([
		Vector3(-28.2,0.015,8.2),Vector3(-30.5,0.38,8.2),
		Vector3(-44.7,0.38,8.2),Vector3(-47.1,0.015,8.2),
	])
	for i in range(path.size()-1):
		var a := path[i]
		var b := path[i+1]
		_quad(deck,a+Vector3(0,0,-1.52),a+Vector3(0,0,1.54),
			b+Vector3(0,0,-1.52),b+Vector3(0,0,1.54))
	_attach(deck,"WalkableBoardingDeck",_timber,false)
	_boarding_prism(path)
	for x in [-31.0,-34.2,-37.4,-40.7,-44.0]:
		for z in [6.82,9.54]:
			_box(Vector3(x,0.14,z),Vector3(0.29,0.30,0.33),_timber)
		_box(Vector3(x,0.22,8.20),Vector3(0.24,0.23,3.30),_timber)
	for j in range(23):
		_box(Vector3(-30.7-j*0.61,0.364,8.2),Vector3(0.58,0.075,3.02),_wood)
	_sign(Vector3(-38.5,2.41,9.55),"LOADING DECK",Color(1.0,0.80,0.44),PI*0.5)


func _boarding_prism(path: PackedVector3Array) -> void:
	# One convex hull covers both ramps and the deck: no face edges to catch
	# the pet box at the plank joins. Ramp toes lie below the walking support.
	var pts := PackedVector3Array()
	for i in range(path.size()):
		var p := path[i]
		var end := i == 0 or i == path.size()-1
		var top := -0.105 if end else p.y
		for offset: float in [-1.52,1.54]:
			pts.append(Vector3(p.x,top,p.z+offset))
			if end:
				pts.append(Vector3(p.x,-0.37,p.z+offset))
	var deck := ConvexPolygonShape3D.new()
	deck.points = pts
	var body := StaticBody3D.new()
	body.name = "WalkableBoardingDeckCollision"
	var col := CollisionShape3D.new()
	col.name = "FusedBoardingRamp"
	col.shape = deck
	body.add_child(col)
	add_child(body)


func _props() -> void:
	for d in [1.65,6.45,11.40]:
		var section := _section(d)
		var width := section.x-0.42
		var roof := minf(5.1,section.y-0.35)
		for dir in [-1.0,1.0]:
			_box(Vector3(-d,roof*0.50,width*dir),Vector3(0.36,roof,0.37),_timber)
		_box(Vector3(-d,roof,0.0),Vector3(0.42,0.40,width*2.0+0.46),_timber)
	_hanging(Vector3(-3.0,4.6,-2.37),1.35,6.1)
	_hanging(Vector3(-12.0,6.03,3.85),2.16,10.4)
	_hanging(Vector3(-20.6,7.45,-6.9),2.65,13.8)
	_hanging(Vector3(-33.0,8.85,8.75),2.06,11.4)
	_hanging(Vector3(-44.9,7.2,7.5),1.74,9.55)
	_hanging(Vector3(-52.3,5.8,2.1),1.46,7.6)
	_sign(Vector3(-4.45,3.68,-2.5),"HONEYVEIN\nLOWER WORKS",Color(0.91,0.82,0.49),PI*0.5)
	_sign(Vector3(-18.5,2.2,7.95),"LOADING DECK  >",Color(0.97,0.76,0.38),PI*0.5)
	_sign(Vector3(-25.9,2.2,-10.4),"ASSAY WALK",Color(0.77,0.95,0.65),PI*0.5)
	for loc in [Vector3(-23,0.14,-10.2),Vector3(-27,0.14,-11.2),Vector3(-44.5,0.17,10.7),
			Vector3(-46.6,0.24,10.1),Vector3(-38.4,0.2,-10.85),Vector3(-50.1,0.2,7.95)]:
		_box(loc,Vector3(0.71,0.48,0.61),_timber).rotation.y = loc.x*0.63
		_box(loc+Vector3.UP*0.26,Vector3(0.77,0.07,0.67),_wood).rotation.y = loc.x*0.63
	# Jade ribs buried at the wall and two jagged ore faces mined down to the amber.
	var at := [Vector3(-10.0,1.55,-5.35),Vector3(-15.8,3.05,10.7),Vector3(-21.7,2.3,-13.64),
		Vector3(-27.3,3.4,14.22),Vector3(-32.4,2.45,-14.95),Vector3(-39.6,5.32,12.8),
		Vector3(-43.7,2.2,-12.5),Vector3(-50.4,1.82,-10.47),Vector3(-53.1,2.52,6.41),
		Vector3(-25.4,0.0,-6.22),Vector3(-37.8,0.0,-5.94)]
	for i in range(at.size()):
		var p: Vector3 = at[i]
		var out := Vector3(0.24,0.18,-signf(p.z)).normalized()
		if i >= 9:
			out = Vector3(0.27,0.89,0.41).normalized()
		_outcrop(p,out,1.39+0.36*sin(i*2.26),i)
	_amber_wick(Vector3(-27.85,4.9,-6.4),Vector3(-27.6,-0.42,-5.65))
	_amber_wick(Vector3(-42.14,3.85,-5.98),Vector3(-41.9,-0.44,-5.40))
	_hanging(Vector3(-36.4,4.67,9.18),1.17,6.2)
	_light(Vector3(-16.5,3.32,-3.9),Color(1.0,0.75,0.45),1.6,11.6)
	_light(Vector3(-29.8,3.6,-11.5),Color(0.38,0.91,0.62),1.1,8.7)
	_light(Vector3(-30.6,0.78,-4.42),Color(1.0,0.59,0.21),1.50,8.7)
	_light(Vector3(-41.9,0.77,-5.65),Color(1.0,0.62,0.24),1.05,7.4)


func _hanging(at: Vector3, power: float, radius: float) -> void:
	var top := _section(-at.x).y * 0.87
	_bar(at,Vector3(at.x,maxf(at.y+0.50,top),at.z),0.038,_steel)
	var bulb := _mat(Color(0.98,0.56,0.14),0.28,0.0,Color(1.0,0.67,0.29),1.9)
	_box(at,Vector3(0.32,0.45,0.32),bulb)
	for dy in [-0.28,0.28]:
		_box(at+Vector3.UP*dy,Vector3(0.49,0.13,0.49),_steel)
	for a in [-0.19,0.19]:
		for b in [-0.19,0.19]:
			_box(at+Vector3(a,0,b),Vector3(0.041,0.52,0.041),_steel)
	_light(at-Vector3.UP*0.42,Color(1.0,0.75,0.45),power,radius)


func _outcrop(at: Vector3, direction: Vector3, size: float, key: int) -> void:
	var source := SurfaceTool.new()
	source.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := direction.cross(Vector3.UP).normalized()
	var u := direction.cross(r)
	for k in range(4 if key%4 else 6):
		var a := float(k)*1.92+float(key)*0.77
		var pos := at + (r*cos(a)+u*sin(a))*size*0.49
		var tilt := (direction + (r*cos(a+1.1)+u*sin(a))*0.29).normalized()
		var len := size * (0.76+0.19*float((k+key)%4))
		var crown := pos + tilt*len
		var foot := pos - tilt*(size*0.30)
		var width := size*(0.19+0.028*float((k+2)%3))
		for j in range(5):
			var angle := TAU*float(j)/5.0
			var after := TAU*float(j+1)/5.0
			var d := (r*cos(angle)+u*sin(angle))*width
			var e := (r*cos(after)+u*sin(after))*width
			var start_u := float(j)/5.0
			var end_u := float(j+1)/5.0
			_ore_face(source,foot+d*0.62,foot+e*0.62,crown+d,Vector2(start_u,0),Vector2(end_u,0),Vector2(start_u,0.80))
			_ore_face(source,foot+e*0.62,crown+e,crown+d,Vector2(end_u,0),Vector2(end_u,0.80),Vector2(start_u,0.80))
			_ore_face(source,crown+d,crown+e,crown+tilt*width*1.33,Vector2(start_u,0.80),Vector2(end_u,0.80),Vector2((start_u+end_u)*0.5,1.0))
	_attach(source,"OreRib_%d"%key,_jade_edge if key%3==0 else _jade,false)


func _amber_wick(a: Vector3,b: Vector3) -> void:
	# Banked stone ribs carry the seam out from the wall, so the wax column
	# has a visible beginning high in the rock rather than floating in air.
	var shoulder := _surface()
	var from := Vector3(a.x+0.74,a.y+1.16,-_section(-a.x).x*0.98)
	var along := (a-from).normalized()
	var edge := along.cross(Vector3.UP).normalized()
	var height := edge.cross(along)
	var tip := a+Vector3.UP*0.21
	for i in range(8):
		var phi := TAU*float(i)/8.0
		var psi := TAU*float(i+1)/8.0
		var r := edge*cos(phi)+height*sin(phi)*0.70
		var s := edge*cos(psi)+height*sin(psi)*0.70
		_quad(shoulder,from+r*1.78,from+s*1.78,tip+r*0.48,tip+s*0.48)
		_tri(shoulder,tip+r*0.48,tip+s*0.48,tip-Vector3.UP*0.09)
	_attach(shoulder,"SplitOreShoulder",_stone,false)
	_outcrop(from.lerp(tip,0.74),Vector3(0.20,-0.54,0.75).normalized(),0.65,int(-a.x))
	var trace := MeshInstance3D.new()
	trace.name = "AmberDripFromOre"
	var rod := CylinderMesh.new()
	rod.top_radius=0.088;rod.bottom_radius=0.124;rod.radial_segments=9
	rod.height=a.distance_to(b)
	trace.position=(a+b)*0.5
	trace.basis=Basis(Quaternion(Vector3.UP,(a-b).normalized()))
	trace.mesh=rod
	trace.material_override=_honey
	trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trace)


func _sign(at: Vector3,text_: String,tint: Color,yaw: float) -> void:
	var plate := _box(at,Vector3(2.85,0.94 if "\n" in text_ else 0.49,0.11),_timber)
	plate.rotation.y = yaw
	var sign := Label3D.new()
	sign.double_sided = false
	sign.text=text_;sign.font_size=48;sign.pixel_size=0.009
	sign.outline_size=10;sign.modulate=tint
	sign.position=at+Vector3(sin(yaw),0.0,cos(yaw))*0.063;sign.rotation.y=yaw
	add_child(sign)


func _light(at: Vector3,col: Color,power: float,radius: float) -> void:
	var light := OmniLight3D.new()
	light.position=at;light.light_color=col;light.light_energy=power
	light.omni_range=radius;light.omni_attenuation=0.93
	light.shadow_enabled=false;light.light_volumetric_fog_energy=0.0
	add_child(light)


func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
	return st


func _attach(st: SurfaceTool,label: String,finish: Material,solid: bool) -> void:
	st.generate_normals()
	if finish == _jade or finish == _jade_edge:
		st.generate_tangents()
	var mesh := st.commit()
	var visual := MeshInstance3D.new()
	visual.name=label;visual.mesh=mesh;visual.material_override=finish
	if not solid:
		visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	if solid:
		var geom := ConcavePolygonShape3D.new()
		geom.set_faces(mesh.get_faces());geom.backface_collision=true
		var body := StaticBody3D.new()
		body.name=label+"Collision"
		var shape := CollisionShape3D.new()
		shape.shape=geom
		body.add_child(shape)
		add_child(body)


func _bar(a: Vector3,b: Vector3,width: float,mat: Material) -> void:
	var d := b-a
	if d.length() < 0.002:
		return
	var box := _box((a+b)*0.5,Vector3(width,d.length()+width*0.07,width),mat)
	box.basis=Basis(Quaternion(Vector3.UP,d.normalized()))


func _box(at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var cube:=BoxMesh.new()
	cube.size=size
	var inst:=MeshInstance3D.new()
	inst.position=at;inst.mesh=cube;inst.material_override=mat
	add_child(inst)
	return inst


static func _mat(col: Color,rough: float,metal: float,glow := Color.BLACK,
		strength := 0.0) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=col;mat.roughness=rough;mat.metallic=metal
	if strength>0.0:
		mat.emission_enabled=true;mat.emission=glow;mat.emission_energy_multiplier=strength
	return mat


static func _shader(code: String) -> ShaderMaterial:
	var sh:=Shader.new();sh.code=code
	var mat:=ShaderMaterial.new();mat.shader=sh
	return mat


static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_tri(st,a,b,c);_tri(st,b,d,c)


static func _ore_face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,
		ua: Vector2,ub: Vector2,uc: Vector2) -> void:
	st.set_uv(ua);st.add_vertex(a)
	st.set_uv(ub);st.add_vertex(b)
	st.set_uv(uc);st.add_vertex(c)


static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	if (b-a).cross(c-a).length_squared() < 0.0000001:
		return
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
