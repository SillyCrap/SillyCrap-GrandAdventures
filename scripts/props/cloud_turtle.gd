extends Node3D
## The cave turtle's weathered sculpt is baked at eight angles. The cloud
## actor is two triangles; it is not a second copy of the playable cave mesh.
## View selection and depth are camera-local, including in split-screen.
const IMPOSTOR := preload("res://shaders/cloud_turtle_impostor.gdshader")
const ATLAS := "res://assets/scenery/cloud_turtle_impostor/Cloud-Turtle-Angles.webp"
const FAR_ATLAS := "res://assets/scenery/cloud_turtle_impostor/Cloud-Turtle-Angles-far.webp"
const FRAME_SPAN := 126.0
const SKIRT_CLEARANCE := 8.7

var _clock := 0.0
var _body: MeshInstance3D
var _mat: ShaderMaterial
var _center: Vector3
var _along: Vector3
var _across: Vector3
var _span := Vector2(28.0,5.5)
var scene_triangles := 0


func build(center: Vector3, along: Vector3, vista: Vector3, cloud_top: float, size: float = 1.0, stream_atlas := false) -> Node3D:
	name = "CloudTurtle"
	_center=center
	_along=along.normalized()
	_across=Vector3.UP.cross(_along).normalized()
	_mat=ShaderMaterial.new()
	_mat.shader=IMPOSTOR
	_mat.set_shader_parameter(&"bank_y",cloud_top)
	_mat.set_shader_parameter(&"vista_origin",vista)
	_body=MeshInstance3D.new()
	_body.name="WeatheredTurtleSprite"
	var tile:=QuadMesh.new()
	tile.size=Vector2.ONE*FRAME_SPAN
	_body.mesh=tile
	_body.material_override=_mat
	_body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_body.custom_aabb=AABB(Vector3.ONE*(-FRAME_SPAN*.67),Vector3.ONE*(FRAME_SPAN*1.34))
	add_child(_body)
	var enter:=Vector3(90.,70.,90.);var keep:=Vector3(120.,95.,120.)
	load("res://scripts/photo_vista_residency.gd").assign_sampler(_body,_mat,&"frame_atlas",ATLAS,FAR_ATLAS,AABB(vista-enter,enter*2.),AABB(vista-keep,keep*2.),stream_atlas)
	scene_triangles=2
	scale=Vector3.ONE*size
	_update()
	return self


func weather(air: Color, rather_sun: Vector3) -> void:
	_mat.set_shader_parameter(&"fog_air",air)
	_mat.set_shader_parameter(&"sunlight",rather_sun)


func _process(dt: float) -> void:
	_clock += dt
	_update()


func _update() -> void:
	# Keep the original shallow orbit and slow weight shift. Physics and
	# sea clouds never depend on the sprite or on an individual camera.
	var orbit:=0.22+_clock*.023
	position=_center+_along*(sin(orbit)*_span.x)+_across*(cos(orbit)*_span.y)
	var heading:=(_along*(cos(orbit)*_span.x)-_across*(sin(orbit)*_span.y)).normalized()
	rotation.y=atan2(heading.x,heading.z)
	var gait:=_clock*TAU/10.8
	_body.position.y=SKIRT_CLEARANCE+.38*sin(gait*2.)+.17*sin(gait-.2)
	_mat.set_shader_parameter(&"body_lean",.019*sin(gait))
	_mat.set_shader_parameter(&"breathing",1.0+.022*sin(gait*2.-.6))
