extends Node3D
class_name SkyLanterns
## Glowing paper sky lanterns drifting up from the village, carried off on the wind, bobbing and
## flickering; when one's floated far enough away it's sent up from the village again.

const COUNT := 14
var lanterns: Array = []           # [node, speed, phase]
var origin := Vector3.ZERO
var paper: StandardMaterial3D


func build(at: Vector3) -> SkyLanterns:
	origin = at
	paper = StandardMaterial3D.new()
	paper.albedo_color = Color(1.0, 0.75, 0.4, 0.85)
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paper.emission_enabled = true; paper.emission = Color(1.0, 0.55, 0.2); paper.emission_energy_multiplier = 2.6
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED       # lit from within: glows all round, inside too
	for i in COUNT:
		var n := Node3D.new()
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()      # a paper bag, wider at the top
		cm.top_radius = 0.28; cm.bottom_radius = 0.2; cm.height = 0.5; cm.cap_bottom = false; cm.material = paper
		mi.mesh = cm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		var flame := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.06; fm.height = 0.1
		var fmat := StandardMaterial3D.new(); fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.85, 0.4); fm.material = fmat
		flame.mesh = fm; flame.position.y = -0.22
		n.add_child(flame)
		add_child(n)
		lanterns.append([n, randf_range(0.35, 0.7), randf() * TAU])
		_launch(i, randf_range(0.0, 1.0))
	return self


## Send lantern [i] up from the village ([along] 0..1: how far along its flight to start it).
func _launch(i: int, along := 0.0) -> void:
	var n: Node3D = lanterns[i][0]
	n.position = origin + Vector3(randf_range(-10, 10), 7.0 + along * 40.0, randf_range(-8, 10))
	if along > 0.0:
		n.position += Vector3(0.75, 0, 0.66) * along * 30.0


func _process(dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	var t := Time.get_ticks_msec() / 1000.0
	for i in lanterns.size():
		var e: Array = lanterns[i]
		var n: Node3D = e[0]
		var w: Vector3 = wind.at(n.position) if wind else Vector3.ZERO
		n.position += (Vector3(0, e[1], 0) + w * 0.25) * dt
		n.position.y += sin(t * 1.3 + e[2]) * 0.15 * dt
		n.rotation.z = sin(t * 0.9 + e[2]) * 0.12
		n.rotation.x = cos(t * 0.7 + e[2]) * 0.1
		if n.position.y > origin.y + 55.0 or n.position.distance_to(origin) > 120.0:
			_launch(i)
