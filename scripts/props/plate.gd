extends Area3D
class_name Plate
## A wooden pressure plate: stand on it and something happens (once).

signal pressed

var done := false
var top: MeshInstance3D


func build(at: Vector3) -> Plate:
	position = at
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.6, 1.0, 2.0)
	col.shape = b; col.position.y = 0.5
	add_child(col)
	top = MeshInstance3D.new()
	var m := CylinderMesh.new(); m.top_radius = 0.75; m.bottom_radius = 0.85; m.height = 0.18
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.95, 0.75, 0.2); mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.1); mat.emission_energy_multiplier = 0.6
	m.material = mat; top.mesh = m; top.position.y = 0.09
	add_child(top)
	body_entered.connect(_on_body)
	return self


func _on_body(b: Node) -> void:
	if done or not (b is Pet):
		return
	done = true
	top.position.y = 0.02
	(top.mesh as CylinderMesh).material.emission = Color(0.3, 1.0, 0.3)
	(b as Pet).play_sound("happy")
	pressed.emit()
