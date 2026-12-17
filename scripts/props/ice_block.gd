extends StaticBody3D
class_name IceBlock
## A wall of ice. A goat's head-butt smashes it at once; anyone else can crack it with a few good shoves
## (walk or run into it): it cracks a bit more each time, then gives way.

signal smashed

const CRACKS := 4                   # shoves it takes
const GAP := 0.45                   # (one shove at a time: seconds between them)

var size := Vector3(1.5, 3, 4)
var cracks := 0
var _last := -10.0
var _lines: Node3D


func build(at: Vector3, s: Vector3) -> IceBlock:
	size = s
	position = at
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = s
	col.shape = box
	add_child(col)
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new(); m.size = s
	m.material = Mats.ice()                                       # clear: you can see the way on through it
	mi.mesh = m
	add_child(mi)
	return self


## A shove: another crack. Enough of them and it breaks. True if this one broke it.
func crack() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last < GAP or is_queued_for_deletion():
		return false
	_last = now
	cracks += 1
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("ice_shatter", global_position, -14.0 + cracks * 2.0, randf_range(1.3, 1.6), 0.1)
	if cracks >= CRACKS:
		smash(false)
		return true
	_draw_cracks()
	var tw := create_tween()                                     # a shudder
	tw.tween_property(self, "position:x", position.x + 0.06, 0.04)
	tw.tween_property(self, "position:x", position.x, 0.06)
	return false


## Crack lines spreading over both faces, more with every shove.
func _draw_cracks() -> void:
	if _lines == null:
		_lines = Node3D.new(); add_child(_lines)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.92, 0.97, 1.0); mat.emission_enabled = true
	mat.emission = Color(0.7, 0.85, 1.0); mat.emission_energy_multiplier = 0.6
	var rng := RandomNumberGenerator.new(); rng.seed = cracks * 31
	for side in [-1.0, 1.0]:
		for k in 5:
			var a := rng.randf() * TAU; var l := rng.randf_range(0.5, 0.6 + cracks * 0.45)
			var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(l, 0.04, 0.02); bm.material = mat
			m.mesh = bm
			var c := Vector3(rng.randf_range(-0.4, 0.4) * size.x, rng.randf_range(-0.35, 0.35) * size.y, side * (size.z * 0.5 + 0.012))
			m.position = c + Vector3(cos(a), sin(a), 0) * l * 0.5
			m.rotation.z = a
			_lines.add_child(m)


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
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("ice_shatter", global_position, 0.0, randf_range(0.9, 1.05), 0.35)
	smashed.emit()
	queue_free()
	return true
