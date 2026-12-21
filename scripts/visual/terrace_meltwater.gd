extends Node3D
## Carl's local snowmelt race. A covered stone header feeds a short downhill
## garden drain under the existing board crossing and into a gravel soakaway.
## No water, support geometry or collision is added if the live grade fails.
const KN := [Vector2(-99.53,-455.70),Vector2(-100.40,-454.35),Vector2(-101.72,-452.60)]
const HALF_WIDTH := .15
const SAMPLES := 26
var samples := PackedVector3Array()


func build(high: Node3D) -> bool:
	name = "CarlMeltwater"
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var bank_left := PackedVector3Array()
	var bank_right := PackedVector3Array()
	var across := (Vector2(KN[2])-Vector2(KN[0])).normalized().orthogonal()
	for i in SAMPLES:
		var t:=float(i)/(SAMPLES-1)
		var xy:Vector2=KN[0].lerp(KN[1],t*2.) if t<.5 else KN[1].lerp(KN[2],t*2.-1.)
		var edge_l:=xy-across*HALF_WIDTH
		var edge_r:=xy+across*HALF_WIDTH
		var y:float=high.land_face_y(xy.x,xy.y)
		var side_l:float=high.land_face_y(edge_l.x,edge_l.y)
		var side_r:float=high.land_face_y(edge_r.x,edge_r.y)
		var cover := absf(xy.y-KN[1].y)<.98 # no raised water or masonry atop the old boards
		var water := maxf(y,maxf(side_l,side_r)) + .018
		samples.append(Vector3(xy.x,water,xy.y))
		if i>0 and water>samples[i-1].y+.006:
			samples.clear()
			return false
		if not cover and water-minf(side_l,side_r)>.16:
			samples.clear()
			return false
		left.append(Vector3(edge_l.x,water,edge_l.y))
		right.append(Vector3(edge_r.x,water,edge_r.y))
		bank_left.append(Vector3(edge_l.x,side_l+.002,edge_l.y))
		bank_right.append(Vector3(edge_r.x,side_r+.002,edge_r.y))
	# Asset should be left dry rather than flow uphill after a terrain retouch.
	if samples.is_empty() or samples[0].y-samples[-1].y<.17:
		samples.clear()
		return false
	var stream:=SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SAMPLES-1:
		# A real covered culvert behind the planks, not a visible ribbon over them.
		if absf(samples[i].z-KN[1].y)<.92 or absf(samples[i+1].z-KN[1].y)<.92:
			continue
		var u:=float(i)/(SAMPLES-1)
		var v:=float(i+1)/(SAMPLES-1)
		_quad(stream,left[i],right[i],left[i+1],right[i+1],u,v)
	stream.generate_normals()
	var surface:=MeshInstance3D.new()
	surface.name="FlowingRace"
	surface.mesh=stream.commit()
	surface.material_override=_water()
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.visibility_range_end=82.
	add_child(surface)
	var stone:=StandardMaterial3D.new()
	stone.albedo_color=Color("#565F58")
	stone.roughness=.89
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color("#313632")
	dark.roughness=.90
	# Both endpoints are visibly functional. The head box has a long dark lip
	# and a light snow reservoir; the outlet disappears in graded gravel.
	var hp:=samples[0]
	var op:=samples[-1]
	_box(hp+Vector3(.035,.009,-.170),Vector3(.46,.12,.36),stone)
	_box(hp+Vector3(.035,.063,-.185),Vector3(.30,.037,.25),dark)
	var snow:=StandardMaterial3D.new()
	snow.albedo_color=Color("#C8D9E2")
	snow.roughness=.98
	_box(hp+Vector3(.054,.081,-.236),Vector3(.24,.032,.124),snow)
	_box(op+Vector3(-.06,-.008,.075),Vector3(.51,.075,.44),dark)
	for i in 8:
		var pos:=op+Vector3(sin(i*8.)*.19,-.002+float(i%3)*.012,.028+float(i%4)*.052)
		_box(pos,Vector3(.045,.046,.056)*(1.+float(i%3)*.18),stone)
	for i in range(1,SAMPLES-1,2):
		if absf(samples[i].z-KN[1].y)<1.1:continue
		_box(bank_left[i]+Vector3.UP*.045,Vector3(.09,.10,.143),stone)
		_box(bank_right[i]+Vector3.UP*.045,Vector3(.09,.10,.143),stone)
	return true


func _quad(st: SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,u:float,v:float)->void:
	var row := [a,c,b,b,c,d]
	var uv := [Vector2(0,u),Vector2(0,v),Vector2(1,u),Vector2(1,u),Vector2(0,v),Vector2(1,v)]
	for i in row.size():
		st.set_uv(uv[i])
		st.add_vertex(row[i])


func _water()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/terrace_meltwater.gdshader")
	return mat


func _box(at:Vector3,size:Vector3,mat:Material)->void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=mat
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=at
	node.visibility_range_end=82.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
