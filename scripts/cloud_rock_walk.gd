extends RefCounted
## Fitted overhang above the live east-quay path. The slab is capped and
## collidable, but neither the walkway nor the existing land is reshaped.
## The tall ribs under the rest of the quay are visual strata only.
const SHELL_X := [80.8,82.3,84.0,85.6,87.2,89.0,90.7,92.3]
const BROAD := [.14,.41,.76,.96,1.0,.85,.58,.12]
# z and elevation around the layered rock section. The overhanging lip at
# −75.8 is underneath a snow-capped plateau, not an arch prop across the path.
const PROFILE := [
	Vector2(-63.0,28.6), Vector2(-67.0,32.20), Vector2(-67.58,36.20),
	Vector2(-69.45,38.82), Vector2(-72.13,39.01),Vector2(-74.8,39.25),
	Vector2(-75.8,40.30),Vector2(-74.45,41.51),Vector2(-71.85,43.96),
	Vector2(-68.96,46.00),Vector2(-64.42,45.52),Vector2(-61.4,40.03),
	Vector2(-60.9,32.1)]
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
	# Fold both ends down and into the slope. Only the middle section
	# projects over the walkway; the mount is rock shoulder, not a box.
	if j>=2 and y>32.0:
		y=32.0+(y-32.0)*(.26+.74*sqrt(f))
	if j>=3 and j<=9:y-=.30*(1.0-f)
	var grain:=sin(float(i)*2.43+float(j)*1.36)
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
	for i in range(2,6):
		var edge:=_vertex(i,5).lerp(_vertex(i,6),.28)
		if i%2==0:
			var lip:=edge+Vector3(.22,-.11,-.05)
			_icicle(ice,lip,lip+Vector3(.03,-1.26,.11),.14)
			_icicle(ice,lip+Vector3(.39,-.06,.09),lip+Vector3(.42,-.78,.20),.102)
		else:
			var lip:=edge+Vector3(.22,-.07,-.04)
			_icicle(ice,lip,lip+Vector3(-.05,-.89,.15),.12)
	for i in [2,3,4,5]:
		var a:=_vertex(i,7).lerp(_vertex(i,8),.43)-Vector3(0,0,.07)
		var b:=a+Vector3(.62,.21,.03)
		var c:=a+Vector3(-.22,-1.48,-.55)
		_tri(ice,a,c,b)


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
	const COUNT:=11
	var y:=terrain.visual_surface_y(p.x,p.y,v)
	var rings:Array[PackedVector3Array]=[]
	for i in 5:
		var t:=float(i)/5.0
		var row:=PackedVector3Array()
		for j in COUNT:
			var a:=TAU*float(j)/COUNT
			var q:float=(1.0-t)*(.88+.24*cos(a*3.0+i*.61+p.x))
			var face:=.41*cos(a*2.0-i*1.33)
			row.append(Vector3(p.x+cos(a)*p.z*q+.61*t,
				y-.76+t*p.w+face*sin(t*PI),p.y+sin(a)*1.92*q+.72*t))
		rings.append(row)
	var tip:=Vector3(p.x+.61,y+p.w-.71,p.y+.72)
	for j in COUNT:
		var k:=(j+1)%COUNT
		for i in 4:
			_tri(st,rings[i][j],rings[i+1][j],rings[i][k])
			_tri(st,rings[i][k],rings[i+1][j],rings[i+1][k])
		_tri(st,rings[-1][j],tip,rings[-1][k])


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
void vertex(){
	rock_at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	rock_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 u=normalize(rock_n);
	vec3 w=pow(abs(u),vec3(3.6));
	w/=max(dot(w,vec3(1.0)),.001);
	vec3 p=rock_at;
	vec3 rock=texture(stone_tex,vec2(p.z*.52,p.y*.73)).rgb*w.x
			+texture(stone_tex,p.xz*.61).rgb*w.y
			+texture(stone_tex,vec2(p.x*.49,p.y*.73)).rgb*w.z;
	float slant=p.y*.71+p.x*.24+p.z*.19+.15*sin(p.x*.81+p.z*.7)+.08*sin(p.y*4.7-p.z*3.1);
	float beds=1.-smoothstep(.036,.17,abs(fract(slant)-.47));
	float shear=p.y*.33+p.x*.19+p.z*.12;
	float shale_break=smoothstep(.41,.63,abs(sin(shear*1.84+cos(p.x*.31))));
	float bedding=.84+cos(slant*6.283)*.062+sin(p.x*.34+p.z*.28)*.09+shale_break*.14;
	float planes=.51+.26*sin(p.x*.71-p.z*.36+p.y*.14)+.20*cos(p.z*.6+p.y*.82);
	vec3 mineral=mix(vec3(.27,.30,.34),vec3(.57,.53,.47),clamp(planes,0.,1.));
	float underside=1.-smoothstep(-.78,-.17,u.y);
	vec3 slate=mix(mineral,rock*vec3(1.12,1.05,.98),.58)*
		bedding*(1.-beds*(.18+.09*underside));
	float cap=smoothstep(.27,.87,u.y+(planes-.50)*.29)*
		(.47+.38*smoothstep(35.,44.,p.y))*(.69+.30*planes);
	ALBEDO=mix(slate,vec3(.77,.83,.87),cap);
	ROUGHNESS=.89;SPECULAR=.16;
}
"""
