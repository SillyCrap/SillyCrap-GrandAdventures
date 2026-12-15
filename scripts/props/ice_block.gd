extends StaticBody3D
class_name IceBlock
## A wall of ice. Only a goat's head-butt gets through it.

signal smashed

var size := Vector3(1.5, 3, 4)


func build(at: Vector3, s: Vector3) -> IceBlock:
	size = s
	position = at
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = s
	col.shape = box
	add_child(col)
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new(); m.size = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.86, 1.0, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.metallic_specular = 0.9; mat.roughness = 0.08
	mat.rim_enabled = true; mat.rim = 0.6
	m.material = mat
	mi.mesh = m
	add_child(mi)
	return self


## Any head-butt breaks ice (a charge too).
func smash(_charge := false) -> bool:
	var parent := get_parent()
	for k in 14:                                                # chunks flying off
		var c := RigidBody3D.new()
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new(); m.size = Vector3.ONE * randf_range(0.25, 0.55)
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.7, 0.9, 1.0, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material = mat; mi.mesh = m; c.add_child(mi)
		var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = m.size; cs.shape = b; c.add_child(cs)
		c.collision_layer = 0; c.collision_mask = 1
		parent.add_child(c)
		c.global_position = global_position + Vector3(randf_range(-0.5, 0.5), randf_range(-size.y * 0.4, size.y * 0.4), randf_range(-1, 1))
		c.linear_velocity = Vector3(randf_range(2, 7), randf_range(2, 8), randf_range(-3, 3))
		c.angular_velocity = Vector3(randf(), randf(), randf()) * 8.0
		var tw := c.create_tween(); tw.tween_interval(1.6); tw.tween_callback(c.queue_free)
	smashed.emit()
	queue_free()
	return true
