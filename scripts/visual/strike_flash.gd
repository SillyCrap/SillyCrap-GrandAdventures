extends MeshInstance3D
## Short ink strokes at an accepted world contact. A single unlit
## mesh per active attacker, legible from both split-screen views.
const DETAIL := preload("res://scripts/visual/how_fine.gd")
const TINT := {
	"stiffles": Color("ffd354"), "larry": Color("ff6b45"), "carl": Color("ff9cb3"),
	"belton": Color("ff6335"), "alf": Color("71e8bf"), "casey": Color("ffa235"),
	"cheeks": Color("ffdf23"), "walter": Color("7cdfff"), "ram": Color("ffd773"),
	"ralph": Color("c1f65e"), "gomez": Color("77cfff"), "cat_frantic": Color("ffac29"),
	"super_slug": Color("7cebbc"),
}
const CORE := Color("fff6c5")
const INK := Color("262238")
static var paint: StandardMaterial3D
var _lines := ImmediateMesh.new()
var _power := 0.
var _tint: Color
var _age := 0.
var duration := 0.


func _init():
	name = "StrikeFlash"
	top_level = true
	mesh = _lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = DETAIL.swap(31.,15.)
	if not paint:
		paint = StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	hide()
	set_process(false)


func fire(at: Vector3, direction: Vector3, force: float, who: String) -> void:
	_age = 0.
	_power = clampf(force,.75,1.38)
	duration = .145+.045*_power
	_tint = TINT.get(who,CORE)
	global_position = at
	global_basis = Basis(Vector3.UP,atan2(direction.x,direction.z))
	reset_physics_interpolation()
	_draw(0.)
	show()
	set_process(true)


func _stroke(p: Vector3, shoulder: Vector3, tip: Vector3, width: Vector3, edge: Color) -> void:
	for sign_ in [-1.,1.]:
		_lines.surface_set_color(CORE)
		_lines.surface_add_vertex(p)
		_lines.surface_set_color(_tint)
		_lines.surface_add_vertex(shoulder)
		_lines.surface_add_vertex(shoulder+width*sign_)
		_lines.surface_add_vertex(shoulder)
		_lines.surface_set_color(edge)
		_lines.surface_add_vertex(shoulder+width*sign_)
		_lines.surface_add_vertex(tip)


func _draw(t: float) -> void:
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	var count := 8 if DETAIL.lite else 12
	var expansion := 1.-pow(1.-t,3.)
	for i in count:
		var angle := i*TAU/count+.13*sin(4.8*i)
		var around := Vector3(cos(angle),sin(angle),0.)
		var axis := (around+Vector3.BACK*(.52*sin(2.31*i+.4))).normalized()
		var radius := (.20+.19*expansion)*_power*(.77+.27*cos(3.2*i))
		var tip := axis*radius
		var start := tip*smoothstep(0.,1.,t)
		var shoulder := start.lerp(tip,.28)
		var width := around.cross(Vector3.BACK)*.032*_power*(1.-t)
		_stroke(start,shoulder,tip,width,INK if i%3 == 0 else _tint)
	_lines.surface_end()


func _process(dt: float) -> void:
	_age += dt
	if _age >= duration or not is_visible_in_tree():
		hide()
		set_process(false)
		_lines.clear_surfaces()
		return
	_draw(_age/duration)
