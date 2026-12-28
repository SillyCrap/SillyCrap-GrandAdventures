extends "res://scripts/world/frogs.gd"
## Keep the real visual setup and tether without spawning the rest of the valley.
func _ready() -> void:
	pass

func somebody(_at: Vector3, _near: float) -> bool:
	return true
