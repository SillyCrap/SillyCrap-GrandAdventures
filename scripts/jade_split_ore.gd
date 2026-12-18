extends RefCounted
## Dark parent rock, exposed jade fracture faces, and honey weeping from
## the actual cut edges. This visual works around the existing ore collider.
static var _amber: ShaderMaterial

static func dress(parent: Node3D, at: Vector3, r: float, key: int, rock: Material, jade: Material) -> void:
	var root:=Node3D.new()
	root.name="SplitLode%d"%key
	root.position=at
	root.rotation.y=float(key)*1.87+0.30
	parent.add_child(root)
	var beds:=SurfaceTool.new()
	beds.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face:=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var syrup:=SurfaceTool.new()
	syrup.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 9
	for side in 2:
		var rows:Array[PackedVector3Array]=[]
		var spin:=float(side)*PI
		var spacing:=0.24+0.036*float(key)
		for row in 5:
			var outline:=PackedVector3Array()
			var y:float=[-0.06,0.23,0.56,0.83,1.02][row]
			var width:float=[0.70,0.89,0.86,0.68,0.36][row]
			for i in SIDES+1:
				var t:=float(i)/SIDES
				var ang:=spin+lerpf(spacing,PI-spacing,t)
				var scallop:=0.91+0.13*sin(i*2.22+row*0.81+key*1.04)+0.065*cos(i*5.83-row*1.13)
				var seam:=0.08*sin(row*1.96+key+side)
				outline.append(Vector3(cos(ang)*r*width*scallop+seam, (y+sin(i*2.13+row*0.62)*0.052)*r,
					sin(ang)*r*width*scallop)*Vector3(1.0,1.0,0.87))
			rows.append(outline)
		for row in rows.size()-1:
			for i in SIDES:
				var tone:=Color(0.42,0.55,0.48).lightened(0.071+0.12*maxf(0.0,sin(row*2.1+i*2.7)))
				_quad(beds,rows[row][i],rows[row+1][i],rows[row][i+1],rows[row+1][i+1],tone)
			var lip_x:=rows[row][0]
			var lip_z:=rows[row][SIDES]
			var upper_x:=rows[row+1][0]
			var upper_z:=rows[row+1][SIDES]
			_quad(face,lip_x,upper_x,lip_z,upper_z,Color(0.45,0.82,0.64))
		var crown_center := (rows[-1][2]+rows[-1][SIDES-2])*0.5+Vector3.UP*0.05*r
		for i in SIDES:
			_tri(beds,rows[-1][i],rows[-1][i+1],crown_center,Color(0.41,0.59,0.54))
		# A visible run starts between the exposed faces and settles into
		# the existing puddle, not a suspended orange rod.
		var a:=0.34+float((key+side)%3)*0.135
		var outside:=Vector3(0,0,-1 if side==0 else 1)
		for i in 4:
			var src:=rows[i][0].lerp(rows[i][SIDES],a)+outside*(0.058+r*0.011)
			var dst:=rows[i+1][0].lerp(rows[i+1][SIDES],a+0.035*sin(i*1.90))+outside*(0.054+r*0.014)
			var edge:=Vector3.RIGHT*(0.102+0.046*sin(i*0.93+side))
			if i==0:
				src.y=0.095
				src+=outside*0.46
			_quad(syrup,src-edge,dst-edge,src+edge,dst+edge,Color.WHITE)
	_mount(root,beds,rock,"ColdHostRock")
	var bright := jade.duplicate() as StandardMaterial3D
	bright.cull_mode=BaseMaterial3D.CULL_DISABLED
	_mount(root,face,bright,"JadeFaultFace")
	_mount(root,syrup,_seep_finish(),"SeepingAmberVeins")


static func _seep_finish() -> ShaderMaterial:
	if _amber==null:
		var sh:=Shader.new()
		sh.code="""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float pull=sin(UV.y*19.0+TIME*3.1+sin(UV.x*22.0)*0.64)*0.5+0.5;
	float chunk=pow(pull,2.4);
	ALBEDO=mix(vec3(0.43,0.14,0.016),vec3(0.95,0.49,0.057),0.21+chunk*.67);
	EMISSION=vec3(0.89,0.34,0.043)*(0.16+chunk*.41);
	ROUGHNESS=0.32;
	SPECULAR=0.58;
}
"""
		_amber=ShaderMaterial.new()
		_amber.shader=sh
	return _amber


static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,t:Color) -> void:
	if (b-a).cross(c-a).length_squared()<0.000001:return
	for q:Vector3 in [a,b,c]:
		st.set_color(t)
		st.set_uv(Vector2(q.x+q.y*0.41,q.z+q.y*0.47)*0.62)
		st.add_vertex(q)


static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color) -> void:
	_tri(st,a,b,c,t)
	_tri(st,b,d,c,t.darkened(0.02))


static func _mount(parent:Node3D, st:SurfaceTool, mat:Material, title:String) -> void:
	st.generate_normals()
	st.generate_tangents()
	var m:=MeshInstance3D.new()
	m.name=title
	m.mesh=st.commit()
	m.layers=2
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
