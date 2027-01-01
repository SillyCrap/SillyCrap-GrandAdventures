extends Node3D
class_name HangingLantern
## A red paper lantern hanging on a cord. It swings in the wind (a pendulum the wind pushes) and its light
## flickers a little. [light] gives it a real lamp (costly: only a few do).

const DUSK_SPILL := preload("res://scripts/visual/dusk_spill.gd")

var swing := Vector2.ZERO           # radians, towards x / z
var swing_v := Vector2.ZERO
var cord := 0.6
var body: Node3D
var lamp: OmniLight3D
var phase := 0.0
var fringe: Node3D
var _fringe_lean := Vector2.ZERO
var _wind: Node
var _breeze := Vector3.ZERO
var _sample_in := 0.0
var _motion_clock := 0.0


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


# The shells move as a unit. Share unit-size geometry across lanterns,
# including scaled court lanterns, while the knot keeps its own pivot.
static var _shell: SphereMesh
static var _caps: ArrayMesh
static var _ribs: ArrayMesh
static var _thread: CylinderMesh
static var _tassel: CylinderMesh


static func _prepare_meshes() -> void:
	if _shell != null:
		return
	_shell = SphereMesh.new()
	_shell.radius = 0.32
	_shell.height = 0.62 * 0.85
	_shell.radial_segments = 14
	_shell.rings = 8
	_shell.material = Mats.lantern_paper()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.13
	cap.bottom_radius = 0.15
	cap.height = 0.07
	cap.radial_segments = 12
	cap.rings = 0
	for side in [-1, 1]:
		st.append_from(cap, 0, Transform3D(Basis.IDENTITY, Vector3.UP * side * 0.27))
	_caps = st.commit()
	_caps.surface_set_material(0, _finish("cap"))
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.30
	hoop.outer_radius = 0.315
	hoop.rings = 16
	hoop.ring_segments = 4
	for k in 6:
		var turn := Basis.from_euler(Vector3(PI * 0.5, k * PI / 6.0, 0))
		st.append_from(hoop, 0, Transform3D(turn.scaled_local(Vector3(1, 1, 0.85)), Vector3.ZERO))
	_ribs = st.commit()
	_ribs.surface_set_material(0, _finish("rib"))
	_thread = CylinderMesh.new()
	_thread.height = 1.0
	_thread.top_radius = 0.01
	_thread.bottom_radius = 0.01
	_thread.radial_segments = 5
	_thread.rings = 0
	_thread.material = _finish("cord")
	_tassel = CylinderMesh.new()
	_tassel.top_radius = 0.02
	_tassel.bottom_radius = 0.06
	_tassel.height = 0.3
	_tassel.radial_segments = 8
	_tassel.rings = 0
	_tassel.material = _finish("tassel")


static func make_lantern_mesh(parent: Node3D, size := 1.0) -> Node3D:
	_prepare_meshes()
	for part: Mesh in [_shell, _caps, _ribs]:
		var mi := MeshInstance3D.new()
		mi.mesh = part
		mi.scale = Vector3.ONE * size
		if part != _shell:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Only the glowing paper reads across the valley.
			mi.visibility_range_end = 38.0 * size if part == _ribs else 68.0 * size
			mi.visibility_range_end_margin = 3.0
		parent.add_child(mi)
	var knot := Node3D.new()
	knot.name = "TasselKnot"
	knot.position.y = -0.30 * size
	parent.add_child(knot)
	var tassel := MeshInstance3D.new()
	tassel.mesh = _tassel
	tassel.scale = Vector3.ONE * size
	tassel.position.y = -0.15 * size
	tassel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	knot.add_child(tassel)
	return knot


func _init() -> void:
	add_to_group(&"far_rest_props")


func build(at: Vector3, cord_len := 0.6, light := false) -> HangingLantern:
	position = at
	cord = cord_len
	phase = at.x * 0.7 + at.z * 0.3
	_prepare_meshes()
	var string := MeshInstance3D.new()
	string.mesh = _thread
	string.scale.y = cord
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body = Node3D.new()
	add_child(body)
	string.position.y = -cord * 0.5
	body.add_child(string)
	var lantern := Node3D.new(); lantern.position.y = -cord - 0.3
	body.add_child(lantern)
	fringe = make_lantern_mesh(lantern)
	preload("res://scripts/props/lantern_air.gd").tag(lantern, 1.0 if light else 0.71)
	if light:
		lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, 0.50, 0.25); lamp.light_energy = 0.96; lamp.omni_range = 4.6
		lantern.add_child(lamp)
	return self


func _ready() -> void:
	_wind = get_node_or_null("/root/Wind")
	_sample_in = fposmod(phase, 0.135)


## The segment hangs along -Y. Lean its free end TOWARDS the local wind,
## including on an already-rotated wall, crane or dock bracket.
static func hanging_basis(lean: Vector2) -> Basis:
	if lean.length_squared() < 0.0000001:
		return Basis.IDENTITY
	var size := lean.length()
	var along := lean / size
	var d := Vector3(along.x * sin(size), -cos(size), along.y * sin(size))
	return Basis(Quaternion(Vector3.DOWN, d))


func _process(dt: float) -> void:
	_sample_in -= dt
	if _sample_in <= 0.0:
		_sample_in = 0.135 + 0.025 * sin(phase)
		_breeze = _wind.at(global_position) if is_instance_valid(_wind) else Vector3.ZERO
	var wind_local := global_basis.orthonormalized().inverse() * _breeze
	_step_swing(dt, Vector2(wind_local.x, wind_local.z))
	if lamp:
		lamp.light_energy = DUSK_SPILL.with_flicker(lamp,.94,.10*sin(_motion_clock*13.0+phase)+.06*sin(_motion_clock*7.3))


func _step_swing(dt: float, wind: Vector2) -> void:
	dt = clampf(dt, 0.0, 0.08)
	_motion_clock += dt
	var speed := minf(wind.length(), 15.0)
	var aim := (wind.limit_length(speed) * (0.032 + speed * 0.0044)).limit_length(0.52)
	var prompt := 1.0 + 0.11 * sin(_motion_clock * 3.45 + phase)
	aim = (aim * prompt).limit_length(0.54)
	var gravity := 9.8 / (cord + 0.48)
	var ticks := maxi(1, ceili(dt * 60.0))
	var step := dt / float(ticks)
	for _i in ticks:
		swing_v += ((aim - swing) * gravity - swing_v * 3.85) * step
		swing += swing_v * step
	swing = swing.limit_length(0.57)
	body.basis = hanging_basis(swing)
	# Light fringe takes longer to catch up with the big paper shell and
	# settles independently. The original mesh and draw count are unchanged.
	var flutter := wind.normalized().orthogonal() * sin(_motion_clock * 10.0 + phase * 1.7) * minf(speed * 0.010, 0.11)
	var loose := (aim * 1.11 - swing - swing_v * 0.27 + flutter).limit_length(0.30)
	_fringe_lean = _fringe_lean.lerp(loose, 1.0 - exp(-dt * 11.0))
	fringe.basis = hanging_basis(_fringe_lean)
