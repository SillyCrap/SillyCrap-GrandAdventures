extends MeshInstance3D
## Two broken, tapered strokes of wind and a flash at the moving chime.
## Skeleton-local. Nothing is spawned in the world or kept after landing.
const DETAIL := preload("res://scripts/visual/how_fine.gd")
const FOAM := Color("effff8")
const MINT := Color("55cdbd")
const GOLD := Color("ffd778")
var _strokes := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()


func _init() -> void:
	name = "ChimeGust"
	mesh = _strokes
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = DETAIL.swap(32.,16.)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hide()


func clear() -> void:
	if not visible:return
	hide()
	_strokes.clear_surfaces()


func _tip(pos: Vector3, tint: Color) -> void:
	_strokes.surface_set_color(tint)
	_strokes.surface_add_vertex(pos)


func _spark(p: Vector3, size: float, out: Vector3) -> void:
	for axis in [out,out.cross(Vector3.UP)]:
		for side in [-1.,1.]:
			_tip(p-Vector3.UP*size,FOAM)
			_tip(p+axis*size*side*.32,GOLD)
			_tip(p+Vector3.UP*size,FOAM)


func draw_wind(t: float, hook: Vector3) -> void:
	if t>=.89:
		clear()
		return
	var swell := smoothstep(.0,.115,t)*(1.-smoothstep(.45,.89,t))
	_strokes.clear_surfaces()
	_strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_mat)
	var count := 14 if DETAIL.lite else 24
	for trail in 2:
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for k in count+1:
			var u := float(k)/count
			var angle := TAU*(1.48*t+.71*u+.50*trail)-1.9
			var out := Vector3(sin(angle),0.,cos(angle))
			var width := swell*sin(u*PI)*(.042 if trail==0 else .026)
			var radius := .44+.15*swell+.17*(1.-u)+.055*cos(5.*t+3.*u)
			var point := out*radius+Vector3.UP*(-.39+.58*u+.89*t+.17*trail)
			var edge := (Vector3.UP-out*.38)*width
			if k>0:
				_tip(a,MINT)
				_tip(b,FOAM)
				_tip(point-edge,MINT)
				_tip(point-edge,MINT)
				_tip(b,FOAM)
				_tip(point+edge,FOAM)
			a = point-edge
			b = point+edge
	_spark(hook+Vector3.UP*.046,.114*(1.-smoothstep(.08,.31,t)),Vector3.RIGHT)
	for i in (4 if DETAIL.lite else 7):
		var angle := TAU*(.81*t+.14*i)
		var radial := Vector3(sin(angle),0.,cos(angle))
		var pos := radial*(.48+.31*t)+Vector3.UP*(1.12*t-.19+.21*(i%3))
		_spark(pos,swell*(.028+.018*sin(18.*t+2.*i)),radial)
	_strokes.surface_end()
	show()
