extends Area3D
class_name HoneyPot
## A pot of honey (the chef cat must have dropped it). Spins and bobs until someone grabs it.

var t := 0.0
var pot: Node3D
var base_y := 0.0


func build(at: Vector3) -> HoneyPot:
	position = at
	base_y = at.y
	add_to_group("honey")
	var col := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.6
	col.shape = s
	add_child(col)
	pot = Node3D.new()
	add_child(pot)
	var jar := MeshInstance3D.new(); var jm := CylinderMesh.new(); jm.top_radius = 0.26; jm.bottom_radius = 0.3; jm.height = 0.5
	var jmat := StandardMaterial3D.new(); jmat.albedo_color = Color(1.0, 0.62, 0.08, 0.9)
	jmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; jmat.roughness = 0.15
	jmat.emission_enabled = true; jmat.emission = Color(1.0, 0.55, 0.05); jmat.emission_energy_multiplier = 0.5
	jm.material = jmat; jar.mesh = jm
	pot.add_child(jar)
	var lid := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 0.2; lm.bottom_radius = 0.28; lm.height = 0.1
	var lmat := StandardMaterial3D.new(); lmat.albedo_color = Color(0.95, 0.9, 0.8); lm.material = lmat
	lid.mesh = lm; lid.position.y = 0.3
	pot.add_child(lid)
	body_entered.connect(_on_body)
	add_to_group("honeypot")
	Game.honey_total += 1
	return self


func _process(dt: float) -> void:
	t += dt
	pot.rotation.y = t * 1.6
	position.y = base_y + sin(t * 2.5) * 0.12


func _on_body(b: Node) -> void:
	if b is Pet:
		(b as Pet).play_sound("happy", 1.15)
		(b as Pet).event.emit("honey")
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("pop", global_position, -2.0, 1.3, 0.25)
			s.play("bell", global_position, -8.0, 1.6)
		Game.add_honey()
		queue_free()
