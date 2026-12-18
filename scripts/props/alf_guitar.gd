extends MeshInstance3D
## Alf's separate six-string. Low-poly curved body, fitted spruce top,
## cream binding, rosette, frets, steel strings and a small blue strap tie.
## Build one shared mesh; only the transform moves during the performance.

const SOUNDBOARD := 0.031
static var _instrument: ArrayMesh


func _init() -> void:
	name = "AlfGuitar"
	if _instrument == null:
		_instrument = _build_guitar()
	mesh = _instrument
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _build_guitar() -> ArrayMesh:
	var mesh_data := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.76
	tool.set_material(mat)
	# A waist cut into the acoustic body, sampled symmetrically.
	var outline := PackedVector2Array([
		Vector2(-.228,0),Vector2(-.222,.043),Vector2(-.199,.081),Vector2(-.161,.102),
		Vector2(-.113,.106),Vector2(-.073,.095),Vector2(-.036,.068),Vector2(-.012,.065),
		Vector2(.020,.074),Vector2(.051,.077),Vector2(.080,.065),Vector2(.099,.040),Vector2(.115,0)])
	for i in range(outline.size()-2,0,-1):
		outline.append(Vector2(outline[i].x,-outline[i].y))
	var center := Vector3(-.057,0,SOUNDBOARD)
	for i in outline.size():
		var a:=outline[i]; var b:=outline[(i+1)%outline.size()]
		var p:=Vector3(a.x,a.y,SOUNDBOARD); var q:=Vector3(b.x,b.y,SOUNDBOARD)
		var ap:=Vector3(a.x,a.y,-.028); var bp:=Vector3(b.x,b.y,-.028)
		_spruce(tool,center,p,q)
		_tri(tool,Vector3(-.057,0,-.028),bp,ap,Vector3.FORWARD,Color(.33,.15,.07))
		var side:=Vector3(a.y-b.y,b.x-a.x,0).normalized()
		_quad(tool,p,ap,bp,q,side,Color(.33,.14,.062))
		var aa:=center.lerp(p,0.95)+Vector3.BACK*0.0008
		var bb:=center.lerp(q,0.95)+Vector3.BACK*0.0008
		_quad(tool,p+Vector3.BACK*0.0008,aa,bb,q+Vector3.BACK*0.0008,Vector3.BACK,Color(.91,.74,.48))
	_disc(tool,Vector3(-.023,0,.0322),.032,Color(.38,.14,.068))
	_disc(tool,Vector3(-.023,0,.0330),.027,Color(.90,.73,.43))
	_disc(tool,Vector3(-.023,0,.0337),.023,Color(.085,.049,.034))
	_box(tool,Vector3(.224,0,.015),Vector3(.282,.046,.038),Color(.30,.15,.08))
	_box(tool,Vector3(.225,0,.037),Vector3(.274,.045,.009),Color(.19,.097,.061))
	_box(tool,Vector3(.391,0,.020),Vector3(.083,.065,.033),Color(.42,.21,.11))
	_box(tool,Vector3(-.144,0,.035),Vector3(.023,.064,.010),Color(.24,.11,.065))
	_box(tool,Vector3(-.141,0,.040),Vector3(.006,.049,.003),Color(.88,.77,.56))
	for i in 9:
		var x := .078 + .260 * (1.0 - pow(0.84,i+1))
		_box(tool,Vector3(x,0,.043),Vector3(.0018,.044,.0013),Color(.62,.60,.52))
	for i in 6:
		var y := (float(i)-2.5)*.0063
		_box(tool,Vector3(.116,y,.0455),Vector3(.518,.0011,.0009),Color(.76,.73,.63))
		var peg := Vector3(.368+.020*(i%3),.033 if i<3 else -.033,.016)
		_box(tool,peg,Vector3(.012,.023,.008),Color(.62,.64,.60))
	_box(tool,Vector3(.427,.001,.006),Vector3(.018,.046,.023),Color(.14,.38,.42))
	# Keep the little daisy from his original shoulder guitar.
	var flower := Vector3(.424,-.034,.045)
	for i in 5:
		var petal := Vector3(cos(i*TAU/5.0),sin(i*TAU/5.0),0) * .010
		_disc(tool,flower+petal,.008,Color(.91,.89,.77))
	_disc(tool,flower+Vector3.BACK*.0009,.007,Color(.90,.58,.16))
	tool.index()
	tool.commit(mesh_data)
	return mesh_data


static func _spruce(tool: SurfaceTool, center: Vector3, a: Vector3, b: Vector3) -> void:
	var corners := [center, b, a] if (a-center).cross(b-center).z > 0.0 else [center, a, b]
	for p: Vector3 in corners:
		var warm := clampf(.53 + .09*cos(p.y*87.0) + p.x*.27,0.28,0.78)
		tool.set_color(Color(.72,.43,.18).lerp(Color(.91,.72,.41),warm))
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(p)


static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	tool.set_color(col)
	tool.set_normal(n)
	tool.add_vertex(a)
	# Godot's front face winds clockwise as seen from outside.
	if (b-a).cross(c-a).dot(n) > 0.0:
		tool.add_vertex(c)
		tool.add_vertex(b)
	else:
		tool.add_vertex(b)
		tool.add_vertex(c)


static func _quad(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(t,a,b,c,n,col)
	_tri(t,a,c,d,n,col)


static func _disc(t: SurfaceTool, p: Vector3, radius: float, col: Color) -> void:
	for i in 24:
		var a := TAU*i/24.0
		var b := TAU*(i+1)/24.0
		_tri(t,p,p+Vector3(cos(a),sin(a),0)*radius,p+Vector3(cos(b),sin(b),0)*radius,Vector3.BACK,col)


static func _box(tool: SurfaceTool, origin: Vector3, size: Vector3, col: Color) -> void:
	for n: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var right := Vector3.UP if absf(n.dot(Vector3.UP)) < .9 else Vector3.RIGHT
		right = right.cross(n)
		var up := n.cross(right)
		var p := origin+n*size*.5
		right = right*size*.5
		up = up*size*.5
		_quad(tool,p-right-up,p+right-up,p+right+up,p-right+up,n,col)
