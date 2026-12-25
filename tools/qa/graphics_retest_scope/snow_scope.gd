extends Node3D
const MAX_PRINTS := 260
const PRINT_SETTING := preload("res://scripts/visual/snow_footprints.gd")
var marks: MultiMesh
var mark_layer: MultiMeshInstance3D
var mark_times := PackedFloat64Array()
var mark_shapes := PackedFloat32Array()
var mark_xf: Array[Transform3D] = []
var mark_clock := 0.0
var _next_print := 0
var _fade_clock := 0.0
func _ready():
	add_to_group("snowfx")
	_make_marks()
func _process(_dt):
	pass

func _make_marks() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
varying vec2 mark;
void vertex() {
	mark = INSTANCE_CUSTOM.rg;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float width = .36 - p.y*.09;
	vec2 toe = vec2((abs(p.x) - width)*2.9, p.y*1.18);
	float hoof = 1.0 - smoothstep(.47, 1.0, dot(toe,toe));
	float furrow = 1.0 - smoothstep(.05, 1.0, dot(p,p));
	ALBEDO = vec3(.19,.246,.333);
	ALPHA = mix(hoof*.48, furrow*.22, mark.x) * mark.y;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = -1
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2.ONE
	quad.material = mat
	marks = MultiMesh.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.use_custom_data = true
	marks.mesh = quad
	marks.instance_count = MAX_PRINTS
	marks.visible_instance_count = 0
	mark_layer = MultiMeshInstance3D.new()
	mark_layer.name = "SnowTracks"
	mark_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark_layer.multimesh = marks
	add_child(mark_layer)
	set_process(false)


func footprint(at: Vector3, facing: Vector3, big := false, up := Vector3.UP) -> void:
	_mark(at, facing, false, 1.25 if big else 1.0, up)


func groove(at: Vector3, facing: Vector3, up := Vector3.UP) -> void:
	_mark(at, facing, true, 1.0, up)


func clear_decorative_prints() -> void:
	mark_times.clear()
	mark_shapes.clear()
	mark_xf.clear()
	_next_print = 0
	_fade_clock = 0.0
	if marks:
		marks.visible_instance_count = 0
	set_process(false)


func _mark(at: Vector3, facing: Vector3, scoot: bool, scale_: float, normal: Vector3) -> void:
	if not PRINT_SETTING.enabled():
		return
	var up := normal.normalized() if normal.y > .25 else Vector3.UP
	var dir := facing.slide(up)
	if dir.length_squared() < .0001:
		dir = Vector3.FORWARD.slide(up)
	var dims := Vector3(.75, 1, .60) if scoot else Vector3(.265, 1, .34) * scale_
	var basis := Basis.looking_at(dir, up).scaled_local(dims)
	var local := mark_layer.global_transform.affine_inverse() * Transform3D(basis, at + up * .014)
	var idx := mark_times.size()
	if idx == MAX_PRINTS:
		# Recycle the oldest entry even after expired slots have been compacted.
		# Walk ties in insertion order when five players land in the same tick.
		idx = _next_print
		for step in range(1, MAX_PRINTS):
			var i := (_next_print + step) % MAX_PRINTS
			if mark_times[i] < mark_times[idx]:
				idx = i
		_next_print = (idx + 1) % MAX_PRINTS
	else:
		mark_times.append(0.0)
		mark_xf.append(Transform3D.IDENTITY)
		mark_shapes.append(0.0)
	mark_xf[idx] = local
	mark_times[idx] = mark_clock
	mark_shapes[idx] = 1.0 if scoot else 0.0
	marks.set_instance_transform(idx, local)
	marks.set_instance_custom_data(idx, Color(mark_shapes[idx], 1.0, 0, 1))
	marks.visible_instance_count = mark_times.size()
	set_process(true)


