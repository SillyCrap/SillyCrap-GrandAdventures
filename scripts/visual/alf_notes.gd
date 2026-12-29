extends Node3D
## World-space musical accents. The material faces each viewport separately.
## A cue comes from the instrument, including for the ordinary street player.
const DETAIL := preload("res://scripts/visual/how_fine.gd")
const PAINT := [Color("ffd449"), Color("60efcd"), Color("ff7986"), Color("af9aff")]
const INK := Color("402040")
const LIGHT := Color("fff7c7")
const LIFE := .91
static var glyphs: Array[ArrayMesh] = []
var slots: Array[MeshInstance3D] = []
var ages := PackedFloat32Array()
var starts := PackedVector3Array()
var next := 0
var count := 0

static func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, z: float, paint: Color) -> void:
	st.set_color(paint)
	for q: Vector2 in [a,b,c]:
		st.add_vertex(Vector3(q.x,q.y,z))

static func _bar(st: SurfaceTool, a: Vector2, b: Vector2, width: float, z: float, paint: Color) -> void:
	var n := (b-a).normalized().orthogonal()*width
	_tri(st,a-n,a+n,b+n,z,paint)
	_tri(st,b+n,b-n,a-n,z,paint)

static func _oval(st: SurfaceTool, at: Vector2, size: float, z: float, paint: Color) -> void:
	for i in 14:
		var a := (Vector2.from_angle(TAU*i/14.)*Vector2(1.,.72)).rotated(.37)
		var b := (Vector2.from_angle(TAU*(i+1)/14.)*Vector2(1.,.72)).rotated(.37)
		_tri(st,at,at+a*size,at+b*size,z,paint)

static func _spark(st: SurfaceTool, at: Vector2, size: float) -> void:
	for i in 4:
		var tip := Vector2.from_angle(PI*.5*i)*size
		var waist := tip.orthogonal()*.25
		_tri(st,at+tip,at+waist,at-waist,.052,LIGHT)

static func _make(index: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var twin := index%2==1
	var foot := Vector2(-.27 if twin else -.12,-.27)
	var top := foot+Vector2(.19,.65)
	for layer in 2:
		var pad := .041 if layer==0 else 0.
		var z := .024*layer
		var ink: Color = INK if layer==0 else PAINT[index]
		for i in (2 if twin else 1):
			var shift := Vector2(.44,.11)*i
			_oval(st,foot+shift,.202+pad,z,ink)
			_bar(st,foot+shift+Vector2(.14,.015),top+shift,.058+pad,z,ink)
			if layer==1:
				_oval(st,foot+shift+Vector2(-.061,.035),.057,.049,LIGHT)
		if twin:
			_bar(st,top-Vector2(.052,.023),top+Vector2(.488,.112),.085+pad,z,ink)
		else:
			var elbow := top+Vector2(.235,-.135)
			_bar(st,top-Vector2(.04,0.),elbow,.078+pad,z,ink)
			_tri(st,elbow+Vector2(.064+pad,.047),elbow+Vector2(-.093-pad,-.006),top+Vector2(.31,-.37),z,ink)
	_spark(st,Vector2(-.42,.18),.125)
	_spark(st,Vector2(.36,-.41),.075)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	st.set_material(mat)
	return st.commit()

func _init() -> void:
	name = "SongNotes"
	if glyphs.is_empty():
		for i in PAINT.size(): glyphs.append(_make(i))
	for i in (3 if DETAIL.lite else 5):
		var note := MeshInstance3D.new()
		note.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		note.visibility_range_end = DETAIL.swap(23.,12.)
		note.hide()
		add_child(note)
		slots.append(note)
		ages.append(LIFE)
		starts.append(Vector3.ZERO)

func clear() -> void:
	for i in slots.size():
		slots[i].hide()
		ages[i] = LIFE

func pluck(bridge: Vector3) -> void:
	var note := slots[next]
	note.mesh = glyphs[count%glyphs.size()]
	note.position = bridge
	note.scale = Vector3.ONE*.018
	note.show()
	starts[next] = bridge
	ages[next] = 0.
	count += 1
	next = (next+1)%slots.size()

func advance(dt: float) -> void:
	for i in slots.size():
		if ages[i]>=LIFE:continue
		ages[i] += dt
		var note := slots[i]
		if ages[i]>=LIFE:
			note.hide()
			continue
		var u := ages[i]/LIFE
		var id := glyphs.find(note.mesh)
		var side := -1. if id%2 else 1.
		var spread := .36+.075*(id/2)
		var arc := spread*(1.-pow(1.-u,3.))+.043*sin(u*TAU)
		note.position = starts[i]+Vector3(side*arc,.17*sin(u*PI)+.6*u,.065+.12*u)
		var pop := 1.+.31*sin(PI*clampf(u/.25,0.,1.))
		var size := .155*pop*smoothstep(0.,.09,u)*(1.-smoothstep(.63,1.,u))
		note.scale = Vector3.ONE*maxf(size,.001)
