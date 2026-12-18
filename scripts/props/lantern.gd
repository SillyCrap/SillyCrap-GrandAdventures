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


static var _finishes := {}
static var _metal_normal: NoiseTexture2D


## Shared finishes keep paper, worn brass and dyed cord distinct.
static func _finish(key: String) -> StandardMaterial3D:
	if _finishes.has(key):
		return _finishes[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	if key == "cap" or key == "rib":
		if _metal_normal == null:
			var grain := FastNoiseLite.new()
			grain.seed = 127
			grain.frequency = 0.095
			grain.fractal_octaves = 2
			_metal_normal = NoiseTexture2D.new()
			_metal_normal.width = 64
			_metal_normal.height = 64
			_metal_normal.seamless = true
			_metal_normal.as_normal_map = true
			_metal_normal.bump_strength = 4.0
			_metal_normal.noise = grain
		m.albedo_color = Color(0.69, 0.49, 0.23) if key == "cap" else Color(0.33, 0.12, 0.07)
		m.metallic = 0.67 if key == "cap" else 0.20
		m.roughness = 0.46 if key == "cap" else 0.64
		m.normal_texture = _metal_normal
		m.normal_scale = 0.22 if key == "cap" else 0.29
	else:
		m.albedo_color = Color(0.65, 0.09, 0.055) if key == "tassel" else Color(0.23, 0.17, 0.12)
		m.roughness = 0.92
		m.normal_texture = Mats.fiber_finish(true).normal_texture
		m.normal_scale = 0.39 if key == "tassel" else 0.28
	m.normal_enabled = true
	_finishes[key] = m
	return m


static func make_lantern_mesh(parent: Node3D, size := 1.0) -> void:
	var paper := MeshInstance3D.new(); var sm := SphereMesh.new()
	sm.radius = 0.32 * size; sm.height = 0.62 * size; sm.radial_segments = 14; sm.rings = 8
	sm.material = Mats.lantern_paper()
	paper.mesh = sm
	paper.scale = Vector3(1.0, 0.85, 1.0)
	parent.add_child(paper)
	for s in [-1.0, 1.0]:                                          # gold caps top and bottom
		var cap := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.13 * size; cm.bottom_radius = 0.15 * size; cm.height = 0.07 * size; cm.material = _finish("cap")
		cap.mesh = cm; cap.position.y = s * 0.27 * size
		parent.add_child(cap)
	for k in 6:                                                    # ribs
		var rib := MeshInstance3D.new(); var tm := TorusMesh.new()
		tm.inner_radius = 0.3 * size; tm.outer_radius = 0.315 * size; tm.rings = 16; tm.ring_segments = 4
		tm.material = _finish("rib")
		rib.mesh = tm; rib.rotation = Vector3(PI * 0.5, k * PI / 6.0, 0); rib.scale = Vector3(1, 1, 0.85)
		parent.add_child(rib)
	var tassel := MeshInstance3D.new(); var ts := CylinderMesh.new()   # a red tassel
	ts.top_radius = 0.02 * size; ts.bottom_radius = 0.06 * size; ts.height = 0.3 * size
	ts.material = _finish("tassel")
	tassel.mesh = ts; tassel.position.y = -0.45 * size
	parent.add_child(tassel)


func build(at: Vector3, cord_len := 0.6, light := false) -> HangingLantern:
	position = at
	cord = cord_len
	phase = at.x * 0.7 + at.z * 0.3
	var string := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.01; cm.bottom_radius = 0.01; cm.height = cord
	cm.material = _finish("cord")
	string.mesh = cm
	body = Node3D.new()
	add_child(body)
	string.position.y = -cord * 0.5
	body.add_child(string)
	var lantern := Node3D.new(); lantern.position.y = -cord - 0.3
	body.add_child(lantern)
	make_lantern_mesh(lantern)
	preload("res://scripts/props/lantern_air.gd").tag(lantern, 1.0 if light else 0.71)
	if light:
		lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, 0.50, 0.25); lamp.light_energy = 0.96; lamp.omni_range = 4.6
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
		lamp.light_energy = 0.94 + 0.10 * sin(t * 13.0 + phase) + 0.06 * sin(t * 7.3)
