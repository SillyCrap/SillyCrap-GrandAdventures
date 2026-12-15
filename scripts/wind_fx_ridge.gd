extends CPUParticles3D
## Snow smoking off a roof ridge: blown the way the wind goes, and only really there in the gusts.

var smoking := false


func _process(_dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	if wind == null:
		return
	var w: Vector3 = wind.at(global_position)
	direction = global_transform.basis.inverse() * Vector3(w.x, 0.15, w.z).normalized()
	initial_velocity_min = w.length() * 0.5
	initial_velocity_max = w.length() * 0.9
	gravity = Vector3(w.x, -0.6, w.z) * 0.3
	smoking = wind.gust > 0.3
	emitting = smoking
	var m := mesh.surface_get_material(0) as StandardMaterial3D
	if m:
		m.albedo_color.a = clampf((wind.gust - 0.2) * 1.2, 0.0, 0.8)
