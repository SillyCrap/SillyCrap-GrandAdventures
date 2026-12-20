extends RefCounted
## The overhanging lip tucks below the red halls in the long view.
## Use the same closed mesh for the visible ledge and its collider.
## The tall ribs under the rest of the quay are visual strata only.
const RELIEF := preload("res://scripts/cloud_strata_relief.gd")
const SHELL_X := [80.8,82.3,84.0,85.6,87.2,89.0,90.7,92.3]
const BROAD := [.14,.41,.76,.96,1.0,.85,.58,.12]
# Retain both lower skirts. Above the deck the cut follows a short
# split cornice, with a lower west step and a taller landward shoulder.
const PROFILE := [
	Vector2(-63.0,28.6), Vector2(-67.0,32.20), Vector2(-67.58,36.20),
	Vector2(-67.95,37.45),Vector2(-69.30,37.89),Vector2(-70.1,38.36),
	Vector2(-70.04,38.90),Vector2(-68.30,39.04),Vector2(-67.78,39.66),
	Vector2(-66.45,40.0),Vector2(-64.42,39.32),Vector2(-61.4,37.03),
	Vector2(-60.9,32.1)]
const RECESS := [.0,.23,.68,-.15,.91,-.46,.44,.10]
const LIFT := [.0,-.77,-.47,-.62,-.19,.58,.35,.0]
const STRATA := [
	Vector3(94.0,4.12,1.78),Vector3(103.8,4.22,2.47),
	Vector3(113.0,3.62,1.45),Vector3(123.2,4.80,2.93),
	Vector3(133.2,4.05,1.86),Vector3(142.6,3.84,2.39)
]


static func attach(parent:Node3D,terrain:Terrain)->Node3D:
	var rock:=Node3D.new()
	rock.name="EastQuayRockShoulder"
	parent.add_child(rock)
	var sheet:=_tool()
	var ribs:=_tool()
	var ice:=_tool()
	_slab(sheet,ice)
	if terrain != null:
		var v:=terrain.visual_surface_vertices()
		# Broken toes emerge from the snowy shoulder, so the crown reads
		# as a continuous rock formation instead of a single object on it.
		for p:Vector4 in [Vector4(80.0,-64.51,3.08,5.8),
				Vector4(82.42,-63.73,2.18,7.2),Vector4(90.79,-64.04,2.96,6.02),
				Vector4(93.19,-64.68,2.56,3.2)]:
			_shouldertoe(ribs,terrain,v,p)
		for i in STRATA.size():
			_rib(ribs,ice,terrain,v,STRATA[i],i)
	var surface:=Mats.painted("rock")
	if surface==null:surface=Mats.stone_texture()
	var shader := Shader.new()
	shader.code = STRATIFIED_QUAY_ROCK
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("stone_tex",surface)
	mat.set_shader_parameter("handheld_relief",Mats.handheld_materials_enabled())
	var crown:=_mesh(rock,sheet,mat,"FracturedCantileverRock")
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var wall:=StaticBody3D.new()
	wall.name="OverhangRockCollision"
	rock.add_child(wall)
	var collider:=CollisionShape3D.new()
	var hull:=crown.mesh.create_trimesh_shape()
	hull.backface_collision=true
	collider.shape=hull
	wall.add_child(collider)
	if terrain != null:
		_mesh(rock,ribs,mat,"LedgeRibsBelowQuay")
	var frost:=Mats.ice().duplicate() as StandardMaterial3D
	frost.albedo_color=Color("#80b9cc")
	frost.roughness=.38
	_mesh(rock,ice,frost,"RootedRimeAndIceTeeth")
	return rock


static func _tool()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _vertex(i:int,j:int)->Vector3:
	var q:Vector2=PROFILE[j]
	var f:float=BROAD[i]
	var x:float=SHELL_X[i]
	var south:= -64.55+(float(i)-3.6)*-.11
	var lip:=south+(q.x-south)*f
	var y:=q.y
	# Short planar faces share a strike. Erode the western end where it
	# formerly filled the view to the timber galleries from the ravine.
	var grain:=sin(float(i)*2.43+float(j)*1.36)
	if j>=3 and j<=11:
		var top := smoothstep(36.2,39.0,y)
		var split := smoothstep(2.,4.,float(j))*(1.-smoothstep(8.,11.,float(j)))
		lip += split*float(RECESS[i])
		y = 32.0+(y-32.0)*(.29+.71*sqrt(f))+top*float(LIFT[i])
		var local_y := y+.16*grain+.09*sin(i*1.12+j*.91)
		return Vector3(x+.21*grain+.28*top,local_y,lip+.14*grain)
	if j == 2:
		y=32.0+(y-32.0)*(.26+.74*sqrt(f))
	return Vector3(x+grain*.21,
		y+sin(i*.79+j*1.32)*.34+grain*.22,
		lip+.45*grain+.31*sin(j*3.6+i*.52))


static func _slab(st:SurfaceTool,ice:SurfaceTool)->void:
	for i in SHELL_X.size()-1:
		for j in PROFILE.size():
			var k:=(j+1)%PROFILE.size()
			var a:=_vertex(i,j)
			var b:=_vertex(i,k)
			var c:=_vertex(i+1,j)
			var d:=_vertex(i+1,k)
			if (i+j)%2==0:
				_tri(st,a,c,b);_tri(st,b,c,d)
			else:
				_tri(st,a,c,d);_tri(st,a,d,b)
	for i in [0,SHELL_X.size()-1]:
		var at:=Vector3(SHELL_X[i],36.4,-64.4)
		for j in PROFILE.size():
			var a:=_vertex(i,j)
			var b:=_vertex(i,(j+1)%PROFILE.size())
			if i==0:_tri(st,at,b,a)
			else:_tri(st,at,a,b)
	for i in range(3,6):
		var edge:=_vertex(i,5).lerp(_vertex(i+1,5),.24)
		if i%2==0:
			var lip:=edge+Vector3(.22,-.11,-.05)
			_icicle(ice,lip,lip+Vector3(.03,-.84,.11),.14)
			_icicle(ice,lip+Vector3(.39,-.06,.09),lip+Vector3(.42,-.78,.20),.102)
		else:
			var lip:=edge+Vector3(.22,-.07,-.04)
			_icicle(ice,lip,lip+Vector3(-.05,-.56,.15),.12)
	# Pin frost directly to the exposed facets. Keep the drips clear
	# of the deck instead of stretching a second sheet over the path.
	for i in [2,4,5]:
		var a:=_vertex(i,6)
		var b:=a.lerp(_vertex(i+1,6),.34)
		var c:=a.lerp(_vertex(i,5),.92)
		_tri(ice,a,c+Vector3.FORWARD*.06,b)


static func _rib(st:SurfaceTool,ice:SurfaceTool,terrain:Terrain,verts:PackedVector3Array,spec:Vector3,variant:int)->void:
	const SIDES:=11
	var ring:Array[PackedVector3Array]=[]
	for i in 8:
		var f:=float(i)/7.0
		var y:=lerpf(3.2,31.16,f)+sin(i*1.4+variant)*.74*sin(f*PI)
		var x:=spec.x+sin(f*3.21+variant*.91)*1.36
		var z:=_front_z(terrain,verts,x,y)
		var row:=PackedVector3Array()
		var flare:=.21+.78*pow(sin(f*PI),.78)
		for j in SIDES:
			var a:=TAU*float(j)/SIDES
			var shard:=1.0+sin(a*3.21+f*6.4+variant)*.19+sin(a*5.0-i)*.10
			row.append(Vector3(x+cos(a)*spec.y*flare*shard,
				y+.62*cos(a*2.0+i)*sin(f*PI),
				z+.56+sin(a)*spec.z*flare*shard))
		ring.append(row)
	for i in 7:
		for j in SIDES:
			var k:=(j+1)%SIDES
			_tri(st,ring[i][j],ring[i+1][j],ring[i][k])
			_tri(st,ring[i][k],ring[i+1][j],ring[i+1][k])
	for i in [0,7]:
		var center:=Vector3.ZERO
		for a in ring[i]:center+=a/float(SIDES)
		for j in SIDES:
			if i==0:_tri(st,center,ring[i][j],ring[i][(j+1)%SIDES])
			else:_tri(st,center,ring[i][(j+1)%SIDES],ring[i][j])
	if variant%2==0:
		# Ice settles in the recessed seam rather than sitting as a separate
		# object on the smooth valley floor.
		for i in range(2,6):
			var a:=ring[i][8]+Vector3(0,.04,-.10)
			var b:=ring[i+1][8]+Vector3(0,.04,-.11)
			var w:=.27+.11*sin(i+variant)
			_tri(ice,a,b,a+Vector3(w,0,0))
			_tri(ice,a+Vector3(w,0,0),b,b+Vector3(w*.74,0,0))


static func _shouldertoe(st:SurfaceTool,terrain:Terrain,v:PackedVector3Array,p:Vector4)->void:
	# A half-buried multi-sided buttress with a broken sloping crown.
	# The rear edges sit back into the terrain and the top carries snow.
	const OUTLINE := [Vector2(-.96,-.32),Vector2(-.47,-.88),Vector2(-.14,-.81),
		Vector2(.27,-1.0),Vector2(.84,-.72),Vector2(1.,-.18),
		Vector2(.73,.69),Vector2(-.13,.88),Vector2(-.87,.54)]
	const WIDTH := [1.10,.95,.90,.76,.63]
	const LIFT_FRACTION := [-.14,.19,.53,.58,.81]
	var y := terrain.visual_surface_y(p.x,p.y,v)
	var n := p.x*.91
	var height := p.w*(.75+.15*sin(n))
	var last := PackedVector3Array()
	for level in WIDTH.size():
		var h: float = LIFT_FRACTION[level]
		var row := PackedVector3Array()
		for j in OUTLINE.size():
			var point: Vector2 = OUTLINE[j]
			var w: float = WIDTH[level]*(.92+.10*cos(n+j*4.8+h*2.15))
			var cut := point.x*.097+.038*sin(j*4.72+n)
			row.append(Vector3(p.x+point.x*p.z*w+h*.58,
				y-.79+height*(h+cut),p.y+point.y*1.79*w+h*.43))
		if level:
			for j in row.size():
				var k := (j+1)%row.size()
				_tri(st,last[j],row[j],last[k])
				_tri(st,last[k],row[j],row[k])
		last = row
	var crown := Vector3(p.x+.44,y-.79+height*.88,p.y+.34)
	for j in last.size():
		_tri(st,last[j],crown,last[(j+1)%last.size()])


static func _front_z(terrain:Terrain,verts:PackedVector3Array,x:float,y:float)->float:
	var lo:=-80.0
	var hi:=-65.1
	for i in 9:
		var m:=(lo+hi)*.50
		if terrain.visual_surface_y(x,m,verts)<y:lo=m
		else:hi=m
	return (lo+hi)*.50


static func _icicle(st:SurfaceTool,a:Vector3,b:Vector3,r:float)->void:
	for j in 6:
		var x:=TAU*j/6.0
		var y:=TAU*(j+1)/6.0
		var p:=a+Vector3(cos(x)*r,0,sin(x)*r)
		var q:=a+Vector3(cos(y)*r,0,sin(y)*r)
		var m:=p.lerp(b,.54)
		var n:=q.lerp(b,.54)
		_tri(st,p,m,q);_tri(st,q,m,n);_tri(st,m,b,n)


static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	for p in [a,b,c]:
		st.set_uv(Vector2((p.x+p.z)*.31,p.y*.38));st.add_vertex(p)


static func _mesh(parent:Node3D,st:SurfaceTool,mat:Material,label:String)->MeshInstance3D:
	st.generate_normals()
	st.index()
	var n:=MeshInstance3D.new()
	n.name=label;n.mesh=st.commit();n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


const STRATIFIED_QUAY_ROCK := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D stone_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 rock_at;
varying vec3 rock_n;
""" + RELIEF.COMMON + """
void vertex(){
	rock_at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	rock_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 u=normalize(rock_n)*(FRONT_FACING?1.:-1.);
	vec3 w=u*u; w*=w;
	w/=max(dot(w,vec3(1.0)),.001);
	vec3 p=rock_at;
	// Rotate the painted joints along the fall line. A horizontal
	// projection at the earlier scale put stripes across the whole lip.
	highp vec3 q = vec3(p.x-.22*p.y,p.y+.17*p.x-.21*p.z,p.z+.14*p.y);
	vec3 rock=texture(stone_tex,q.yz*vec2(.16,.24)).rgb*w.x
			+texture(stone_tex,q.xz*.23).rgb*w.y
			+texture(stone_tex,q.yx*vec2(.21,.18)).rgb*w.z;
	float metres_per_pixel=max(length(dFdx(p)),length(dFdy(p)));
	vec3 beds=strata_field(vec3(q.x,q.z+.23*p.y,q.y),metres_per_pixel,1.12);
	float underside=1.0-smoothstep(-.76,-.12,u.y);
	float flecks=smoothstep(.34,.72,beds.y);
	vec3 mineral=mix(vec3(.175,.204,.247),vec3(.557,.506,.43),flecks);
	vec3 slate=mix(mineral,rock*vec3(1.08,1.03,.99),.34);
	slate *= (0.94 + beds.x*.50 - beds.z*(.36+.12*underside));
	float cap=smoothstep(.42,.76,u.y+(beds.y-.50)*.56)
		*(.42+.58*smoothstep(29.,38.,p.y))*(.79+.21*flecks);
	ALBEDO=mix(slate,vec3(.87,.91,.97),cap);
	NORMAL=strata_bump(VERTEX,normalize(NORMAL),beds.x,.63*(1.0-.90*cap)*(1.0-smoothstep(.052,.22,metres_per_pixel)));
	ROUGHNESS=mix(.93-.10*beds.z,.82,cap);
	SPECULAR=.16;
}
"""
