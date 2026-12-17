extends AnimatableBody3D
class_name Mover
## A platform that moves when switched on: a lift going up and down, or a bridge sliding out once.

var a := Vector3.ZERO
var b := Vector3.ZERO
var loop := false
var running := false
var ride := 2.6                     # seconds from one end to the other (looping lifts)
var wait := 1.2                     # and how long it waits at each end


func build(at: Vector3, size: Vector3, to: Vector3, looping: bool, color: Color) -> Mover:
	position = at
	a = at; b = to; loop = looping
	var col := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size
	col.shape = box
	add_child(col)
	var mi := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = size
	var mat := StandardMaterial3D.new(); mat.albedo_color = color; mat.roughness = 0.9
	m.material = mat; mi.mesh = m
	add_child(mi)
	var along_x := size.x >= size.z                              # rope rails along its length
	for k in [-1.0, 1.0]:
		var r := MeshInstance3D.new(); var rm := BoxMesh.new()
		rm.size = Vector3(size.x, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, size.z)
		var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.75, 0.6, 0.35); rm.material = rmat
		r.mesh = rm
		r.position = Vector3(0, size.y * 0.5 + 0.6, k * size.z * 0.45) if along_x else Vector3(k * size.x * 0.45, size.y * 0.5 + 0.6, 0)
		add_child(r)
	return self


func start() -> void:
	if running:
		return
	running = true
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if loop:
		tw.set_loops()
		tw.tween_interval(wait)
		tw.tween_property(self, "position", b, ride).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(wait)
		tw.tween_property(self, "position", a, ride).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_property(self, "position", b, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
