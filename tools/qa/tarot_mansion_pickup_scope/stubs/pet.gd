extends CharacterBody3D
class_name Pet
var facing := Vector3.FORWARD
var _unassisted_drop_start := INF
var _pit_recovery
var glide := 0.0
func can_return_to_checkpoint() -> bool: return true
func _cancel_walter_flight() -> void: pass
var controlled := true
var puppet := false
var fainted := false
var bubble_visit
var prefix := "p1_"
