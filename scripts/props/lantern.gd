extends Node3D
class_name HangingLantern
## A red paper lantern hanging on a cord. It swings in the wind (a pendulum the wind pushes) and its light
## flickers a little. [light] gives it a real lamp (costly: only a few do).

var swing := Vector2.ZERO           # radians, towards x / z
var swing_v := Vector2.ZERO
var cord := 0.6
var body: Node3D
var lamp: OmniLight3D
var phase := 0.0


static func make_lantern_mesh(parent: Node3D, size := 1.0) -> void:
	var paper := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = 0.32 * size; sm.height = 0.62 * size; sm.radial_segments = 14; sm.rings = 8
	sm.material = Mats.lantern_paper()
	paper.mesh = sm
	paper.scale = Vector3(1.0, 0.85, 1.0)
	parent.add_child(paper)
	for s in [-1.0, 1.0]:                                          # gold caps top and bottom
		var cap := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.13 * size; cm.bottom_radius = 0.15 * size; cm.height = 0.07 * size; cm.material = Mats.gold()
		cap.mesh = cm; cap.position.y = s * 0.27 * size
		parent.add_child(cap)
	for k in 6:                                                    # ribs
		var rib := MeshInstance3D.new(); var tm := TorusMesh.new()
		tm.inner_radius = 0.3 * size; tm.outer_radius = 0.315 * size; tm.rings = 16; tm.ring_segments = 4
		var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.35, 0.05, 0.03)
		tm.material = dark
		rib.mesh = tm; rib.rotation = Vector3(PI * 0.5, k * PI / 6.0, 0); rib.scale = Vector3(1, 1, 0.85)
		parent.add_child(rib)
	var tassel := MeshInstance3D.new(); var ts := CylinderMesh.new()   # a red tassel
	ts.top_radius = 0.02 * size; ts.bottom_radius = 0.06 * size; ts.height = 0.3 * size
	var tmat := StandardMaterial3D.new(); tmat.albedo_color = Color(0.8, 0.1, 0.05)
	ts.material = tmat
	tassel.mesh = ts; tassel.position.y = -0.45 * size
	parent.add_child(tassel)


func build(at: Vector3, cord_len := 0.6, light := false) -> HangingLantern:
	position = at
	cord = cord_len
	phase = at.x * 0.7 + at.z * 0.3
	var string := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.01; cm.bottom_radius = 0.01; cm.height = cord
	var smat := StandardMaterial3D.new(); smat.albedo_color = Color(0.15, 0.12, 0.1)
	cm.material = smat
	string.mesh = cm
	body = Node3D.new()
	add_child(body)
	string.position.y = -cord * 0.5
	body.add_child(string)
	var lantern := Node3D.new(); lantern.position.y = -cord - 0.3
	body.add_child(lantern)
	make_lantern_mesh(lantern)
	if light:
		lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, 0.45, 0.2); lamp.light_energy = 1.2; lamp.omni_range = 5.0
		lantern.add_child(lamp)
	return self


func _process(dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	var w: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	var g := 9.8 / (cord + 0.3)                                     # a pendulum
	var push := Vector2(w.x, w.z) * (0.06 + 0.03 * sin(t * 3.1 + phase))
	swing_v += (push - swing * g - swing_v * 1.2) * dt
	swing += swing_v * dt
	body.rotation = Vector3(swing.y, 0, -swing.x)
	if lamp:
		lamp.light_energy = 1.1 + 0.15 * sin(t * 13.0 + phase) + 0.1 * sin(t * 7.3)
