extends Node3D
class_name SkyLanterns
## Glowing paper sky lanterns drifting up from the village, carried off on the wind, bobbing and
## flickering; when one's floated far enough away it's sent up from the village again.

const COUNT := 14
const TINTS := [[Color(1.0, 0.75, 0.4, 0.85), Color(1.0, 0.55, 0.2)], [Color(1.0, 0.45, 0.35, 0.85), Color(1.0, 0.3, 0.15)],
	[Color(1.0, 0.88, 0.5, 0.85), Color(1.0, 0.75, 0.3)], [Color(1.0, 0.6, 0.65, 0.85), Color(1.0, 0.4, 0.45)]]
var lanterns: Array = []           # [node, speed, phase]
var origin := Vector3.ZERO
var paper: StandardMaterial3D
var spread := 10.0                  # how far round the origin they start
var hover := false                  # hover: they hang over the place bobbing and drifting (not off up and away)


## [count] lanterns from [at]; [hover_]: they float low over the place instead of flying off.
func build(at: Vector3, count := COUNT, spread_ := 10.0, hover_ := false) -> SkyLanterns:
	origin = at
	spread = spread_; hover = hover_
	var mats := []
	for tint in TINTS:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint[0]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true; m.emission = tint[1]; m.emission_energy_multiplier = 2.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED       # lit from within: glows all round, inside too
		mats.append(m)
	paper = mats[0]
	for i in count:
		var n := Node3D.new()
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()      # a paper bag, wider at the top
		var sz := randf_range(0.8, 1.35)
		cm.top_radius = 0.28 * sz; cm.bottom_radius = 0.2 * sz; cm.height = 0.5 * sz; cm.cap_bottom = false
		cm.material = paper if not hover else mats[i % mats.size()]
		mi.mesh = cm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		var flame := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.06; fm.height = 0.1
		var fmat := StandardMaterial3D.new(); fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.85, 0.4); fm.material = fmat
		flame.mesh = fm; flame.position.y = -0.22
		n.add_child(flame)
		add_child(n)
		preload("res://scripts/props/lantern_air.gd").tag(n, 0.63 if hover else 0.72)
		lanterns.append([n, randf_range(0.35, 0.7), randf() * TAU])
		_launch(i, randf_range(0.0, 1.0))
	return self


## Send lantern [i] up from the village ([along] 0..1: how far along its flight to start it).
func _launch(i: int, along := 0.0) -> void:
	var n: Node3D = lanterns[i][0]
	if hover:
		var a := randf() * TAU; var r := sqrt(randf()) * spread
		n.position = origin + Vector3(cos(a) * r, randf_range(4.0, 18.0), sin(a) * r)
		return
	n.position = origin + Vector3(randf_range(-spread, spread), 7.0 + along * 40.0, randf_range(-spread * 0.8, spread))
	if along > 0.0:
		n.position += Vector3(0.75, 0, 0.66) * along * 30.0


func _process(dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	var t := Time.get_ticks_msec() / 1000.0
	for i in lanterns.size():
		var e: Array = lanterns[i]
		var n: Node3D = e[0]
		var w: Vector3 = wind.at(n.position) if wind else Vector3.ZERO
		if hover:                                                    # hanging there, bobbing, drifting a little
			n.position += (w * 0.08 + Vector3(sin(t * 0.21 + e[2]), 0, cos(t * 0.17 + e[2] * 1.3)) * 0.25) * dt
			n.position.y += sin(t * 0.8 + e[2]) * 0.3 * dt
			n.rotation.y += dt * 0.2
			if Vector2(n.position.x - origin.x, n.position.z - origin.z).length() > spread * 1.3:
				_launch(i)
			continue
		n.position += (Vector3(0, e[1], 0) + w * 0.25) * dt
		n.position.y += sin(t * 1.3 + e[2]) * 0.15 * dt
		n.rotation.z = sin(t * 0.9 + e[2]) * 0.12
		n.rotation.x = cos(t * 0.7 + e[2]) * 0.1
		if n.position.y > origin.y + 55.0 or n.position.distance_to(origin) > 120.0:
			_launch(i)
