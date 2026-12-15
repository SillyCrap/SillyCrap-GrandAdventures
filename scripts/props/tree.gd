extends StaticBody3D
class_name PineTree
## A snowy pine. Bump into it (or charge it) and it shakes, and snow slides off the branches.

var h := 4.0
var top: Node3D
var shaken_at := -10.0


func build(at: Vector3, height: float, pine: Material, snow: Material) -> PineTree:
	h = height
	position = at
	top = Node3D.new()
	add_child(top)
	var trunk := MeshInstance3D.new(); var tm := CylinderMesh.new(); tm.top_radius = 0.12; tm.bottom_radius = 0.2; tm.height = h * 0.35
	var bark := StandardMaterial3D.new(); bark.albedo_color = Color(0.3, 0.2, 0.14)
	tm.material = bark; trunk.mesh = tm; trunk.position.y = h * 0.17
	add_child(trunk)
	for k in 3:
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.0; cm.bottom_radius = h * (0.38 - k * 0.08); cm.height = h * 0.5; cm.material = pine
		c.mesh = cm; c.position.y = h * (0.3 + k * 0.22)
		top.add_child(c)
		var s := MeshInstance3D.new(); var sm := CylinderMesh.new()
		sm.top_radius = 0.0; sm.bottom_radius = h * (0.2 - k * 0.04); sm.height = h * 0.22; sm.material = snow
		s.mesh = sm; s.position.y = h * (0.44 + k * 0.22)
		top.add_child(s)
	var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = h * 0.12; cyl.height = h * 0.6
	cs.shape = cyl; cs.position.y = h * 0.3
	add_child(cs)
	add_to_group("trees")
	return self


func shake() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - shaken_at < 1.0:
		return
	shaken_at = now
	var fx := get_tree().get_first_node_in_group("snowfx")
	if fx:
		for k in 3:
			fx.clump(global_position + Vector3(randf_range(-1, 1), h * randf_range(0.45, 0.85), randf_range(-1, 1)))
	var tw := create_tween()
	for k in 4:
		tw.tween_property(top, "rotation:z", 0.08 * (1 if k % 2 == 0 else -1) * (1.0 - k * 0.22), 0.08)
	tw.tween_property(top, "rotation:z", 0.0, 0.1)
