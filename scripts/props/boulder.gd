extends StaticBody3D
class_name Boulder
## A big cracked boulder blocking the way. A quick head-butt just bonks off it: it takes a full charge.

signal smashed

const RUBBLE_AUDIO := preload("res://scripts/ambient/rubble_contact_audio.gd")

var size := 2.6
var charge_only := true


func build(at: Vector3, s: float, rock_mat: Material, snow_mat: Material, i: int) -> Boulder:
	size = s
	position = at
	var mi := MeshInstance3D.new()
	mi.mesh = Decor.rock_mesh(i)
	mi.material_override = rock_mat
	mi.scale = Vector3.ONE * s * 0.5
	mi.position.y = s * 0.42
	add_child(mi)
	var crack_mat := StandardMaterial3D.new(); crack_mat.albedo_color = Color(0.12, 0.1, 0.12)
	for k in 3:                                                    # dark cracks across the face
		var c := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(0.06, s * 0.5, 0.06); cm.material = crack_mat
		c.mesh = cm
		c.position = Vector3(-s * 0.15 + k * s * 0.15, s * 0.45, s * 0.46)
		c.rotation.z = (k - 1) * 0.5
		add_child(c)
	var cap := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 0.7; sm.material = snow_mat
	cap.mesh = sm; cap.scale = Vector3(s * 0.4, s * 0.25, s * 0.38); cap.position.y = s * 0.82
	add_child(cap)
	var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = s * 0.5
	cs.shape = sh; cs.position.y = s * 0.45
	add_child(cs)
	return self


## Hit by a head-butt ([charge]: a full charge). Only a charge breaks it.
func smash(charge := false) -> bool:
	if charge_only and not charge:
		return false
	var parent := get_parent()
	for k in 16:                                                    # rubble flying
		var r := RigidBody3D.new(); r.add_to_group("falls_in"); r.set_meta(&"size", 0.3)
		var mi := MeshInstance3D.new(); mi.mesh = Decor.rock_mesh(k)
		mi.scale = Vector3.ONE * randf_range(0.15, 0.35)
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.5, 0.47, 0.5)
		mi.material_override = mat
		r.add_child(mi)
		var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = mi.scale.x * 0.8
		cs.shape = sh; r.add_child(cs)
		r.collision_layer = 0; r.collision_mask = 1
		r.add_to_group("open_water_debris")
		parent.add_child(r)
		# Only three of the sixteen temporary fragments report a single
		# physical impact. Keep the old fracture boom and all motion intact.
		if k%6==0: RUBBLE_AUDIO.watch(r)
		r.global_position = global_position + Vector3(randf_range(-0.8, 0.8), size * randf_range(0.2, 0.8), randf_range(-0.8, 0.8))
		r.linear_velocity = Vector3(randf_range(-6, 6), randf_range(3, 9), randf_range(-6, 6))
		r.angular_velocity = Vector3(randf(), randf(), randf()) * 10.0
		var tw := r.create_tween(); tw.tween_interval(2.5); tw.tween_property(mi, "scale", Vector3.ZERO, 0.4); tw.tween_callback(r.queue_free)
	var fx := get_tree().get_first_node_in_group("snowfx")
	if fx:
		fx.puff(global_position, 2.0)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("boom", global_position, 0.0, 1.2, 1.0)              # the whole mountain feels that one
		s.play("punch", global_position, 2.0, 0.6)
	smashed.emit()
	queue_free()
	return true
