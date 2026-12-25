extends StaticBody3D
const DECORATIVE_PHYSICS := preload("res://scripts/visual/asset_physics.gd")
var top: Node3D
var lean := Vector2.ZERO
var lean_v := Vector2.ZERO
func _ready():
	add_to_group("trees")
	top = Node3D.new()
	add_child(top)
func reset_decorative_sway() -> void:
	lean = Vector2.ZERO
	lean_v = Vector2.ZERO
	if is_instance_valid(top):
		top.rotation = Vector3.ZERO


