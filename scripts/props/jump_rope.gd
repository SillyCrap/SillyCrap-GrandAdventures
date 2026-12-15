extends Node3D
class_name JumpRope
## A skipping rope turned by two of the rat kids: it swings round in a loop between their hands, and the one in
## the middle hops each time it comes round underneath (coming() says when).

const SEGS := 16
var a := Vector3.ZERO
var b := Vector3.ZERO
var angle := 0.0
var turns := 0
var speed := 5.0
var mesh: ImmediateMesh
var mat: StandardMaterial3D
var jumps_cleared := 0


func build(from: Vector3, to: Vector3) -> JumpRope:
	a = from; b = to
	mesh = ImmediateMesh.new()
	mat = StandardMaterial3D.new(); mat.albedo_color = Color(0.9, 0.25, 0.3)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new(); mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return self


## True just before the rope sweeps along the ground (time to jump).
func coming() -> bool:
	var u := fposmod(angle, TAU)
	return u > PI * 0.62 and u < PI * 0.8


func _process(dt: float) -> void:
	var before := fposmod(angle, TAU)
	angle += dt * speed
	if fposmod(angle, TAU) < before:
		turns += 1
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	for i in SEGS + 1:
		var t := float(i) / SEGS
		var sag := sin(t * PI)
		var off := (Vector3.UP * cos(angle) + side * sin(angle)) * sag * 0.6
		var p := a.lerp(b, t) + off
		p.y = maxf(p.y, a.y - 0.3)                                  # it slaps the snow at the bottom
		mesh.surface_add_vertex(p)
	mesh.surface_end()
