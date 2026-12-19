extends Node3D
class_name SkyLanterns
## Glowing paper sky lanterns drifting up from the village, carried off on the wind, bobbing and
## flickering; when one's floated far enough away it's sent up from the village again.

const COUNT := 14
const TINTS := [[Color(1.0, 0.75, 0.4, 0.85), Color(1.0, 0.55, 0.2)], [Color(1.0, 0.45, 0.35, 0.85), Color(1.0, 0.3, 0.15)],
	[Color(1.0, 0.88, 0.5, 0.85), Color(1.0, 0.75, 0.3)], [Color(1.0, 0.6, 0.65, 0.85), Color(1.0, 0.4, 0.45)]]
var lanterns: Array = []           # [node, rise speed, phase]
var _draft := PackedVector3Array()
var _sampled := PackedVector3Array()
var _next_sample := PackedFloat32Array()
var _clock := 0.0
var _wind: Node
var _batches: Array[MultiMesh] = []
var _wicks: MultiMesh
var _sizes := PackedFloat32Array()
var origin := Vector3.ZERO
var paper: ShaderMaterial
static var _paper_shader: Shader
const PAPER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 dye : source_color;
uniform vec4 flame : source_color;
varying float height;
varying float pulse;
varying float rib;
void vertex() {
	height = VERTEX.y+0.25;
	pulse = 0.94+0.06*sin(TIME*3.1+float(INSTANCE_ID)*2.47);
	rib = mod(float(VERTEX_ID),2.0)*2.0-1.0;
}
void fragment() {
	float heat = (1.0-smoothstep(0.03,0.46,height))*pulse;
	float edge = smoothstep(0.012,0.039,min(height,0.5-height));
	vec3 paper = mix(dye.rgb,vec3(1.0,0.78,0.31),heat*0.82);
	float lattice = mix(0.90,1.0,smoothstep(-1.0,-0.43,rib));
	ALBEDO = mix(dye.rgb*0.38,paper*lattice,edge);
	EMISSION = flame.rgb*(0.56+heat*1.90)*edge;
	ALPHA = dye.a;
}
"""
var spread := 10.0                  # how far round the origin they start
var hover := false                  # hover: they hang over the place bobbing and drifting (not off up and away)


## [count] lanterns from [at]; [hover_]: they float low over the place instead of flying off.
func build(at: Vector3, count := COUNT, spread_ := 10.0, hover_ := false) -> SkyLanterns:
	origin = at
	spread = spread_; hover = hover_
	# Keep individually moving air anchors. The renderer only needs one
	# batch per dye, plus a shared batch of wicks for the near view.
	var shade := CylinderMesh.new()
	shade.radial_segments = 16
	shade.rings = 0
	shade.top_radius = .28
	shade.bottom_radius = .20
	shade.height = .50
	shade.cap_bottom = false
	var dyes := mini(TINTS.size(),count) if hover else 1
	for j in dyes:
		var tint: Array = TINTS[j]
		if not _paper_shader:
			_paper_shader = Shader.new()
			_paper_shader.code = PAPER_SHADER
		var m := ShaderMaterial.new()
		m.shader = _paper_shader
		m.set_shader_parameter("dye",tint[0])
		m.set_shader_parameter("flame",tint[1])
		if j == 0:
			paper = m
		var number := ceili(float(count-j)/dyes)
		_batches.append(_batch(shade,m,number))
	var wick := SphereMesh.new()
	wick.radius = .06
	wick.height = .10
	wick.radial_segments = 8
	wick.rings = 3
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.,.85,.4)
	_wicks = _batch(wick,fire,count)
	for i in count:
		var n := Node3D.new()
		_sizes.append(randf_range(.8,1.35))
		add_child(n)
		preload("res://scripts/props/lantern_air.gd").tag(n, 0.63 if hover else 0.72)
		lanterns.append([n, randf_range(0.35, 0.7), randf() * TAU])
		_draft.append(Vector3.ZERO)
		_sampled.append(Vector3.ZERO)
		_next_sample.append(float(i % 11) * 0.018)
		_launch(i, randf_range(0.0, 1.0))
		_sync_mesh(i,n)
	return self


func _batch(mesh: Mesh, mat: Material, count: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm


func _sync_mesh(i: int, anchor: Node3D) -> void:
	var xf := anchor.transform
	xf.basis = xf.basis.scaled(Vector3.ONE*_sizes[i])
	var dye := i % _batches.size()
	@warning_ignore("integer_division")
	var row := i / _batches.size()
	_batches[dye].set_instance_transform(row,xf)
	xf.origin -= xf.basis.y*.22
	_wicks.set_instance_transform(i,xf)


## Send lantern [i] up from the village ([along] 0..1: how far along its flight to start it).
func _launch(i: int, along := 0.0) -> void:
	var n: Node3D = lanterns[i][0]
	_draft[i] = Vector3.ZERO
	if hover:
		var a := randf() * TAU; var r := sqrt(randf()) * spread
		n.position = origin + Vector3(cos(a) * r, randf_range(4.0, 18.0), sin(a) * r)
		return
	n.position = origin + Vector3(randf_range(-spread, spread), 7.0 + along * 40.0, randf_range(-spread * 0.8, spread))
	if along > 0.0:
		n.position += Vector3(0.75, 0, 0.66) * along * 30.0


func _ready() -> void:
	_wind = get_node_or_null("/root/Wind")


func _process(dt: float) -> void:
	dt = minf(dt, 0.08)
	_clock += dt
	var local := global_basis.orthonormalized().inverse()
	for i in lanterns.size():
		var e: Array = lanterns[i]
		var n: Node3D = e[0]
		if _clock >= _next_sample[i]:
			_next_sample[i] = _clock + 0.20
			_sampled[i] = local * _wind.at(n.global_position) if is_instance_valid(_wind) else Vector3.ZERO
		_step_flyer(i, dt, _sampled[i])
		_sync_mesh(i,n)


func _step_flyer(i: int, dt: float, wind: Vector3) -> void:
	var e: Array = lanterns[i]
	var n: Node3D = e[0]
	var phase: float = e[2]
	var draft := Vector3(wind.x, 0.0, wind.z).limit_length(12.0)
	var t := _clock
	var drift := draft * (0.28 if hover else 0.46)
	drift *= 0.90 + 0.14 * sin(t * 2.0 + phase)
	_draft[i] = _draft[i].lerp(drift, 1.0 - exp(-dt * 2.2))
	if hover:
		var away := n.position - origin
		away.y = 0.0
		var radius := away.length()
		# Keep the low lanterns belonging to their pass while they still
		# drift around its edges and lean with a real crosswind.
		var pull := away.normalized() * maxf(0.0, radius - spread * 0.78) * 0.39
		var curl := Vector3(sin(t * 0.21 + phase), 0, cos(t * 0.17 + phase * 1.3)) * 0.24
		n.position += (_draft[i] + curl - pull + Vector3.UP * sin(t * 0.87 + phase) * 0.28) * dt
		if radius > spread * 1.3:
			_launch(i)
	else:
		n.position += (_draft[i] + Vector3.UP * (float(e[1]) + sin(t * 1.3 + phase) * 0.15)) * dt
		if n.position.y > origin.y + 55.0 or n.position.distance_to(origin) > 120.0:
			_launch(i)
	var lean := (_draft[i] * 0.096 + Vector3(cos(t * 1.38 + phase), 0, sin(t * 1.18 + phase)) * 0.047).limit_length(0.42)
	var face := Basis(Quaternion(Vector3.UP, Vector3(lean.x, 1.0, lean.z).normalized()))
	n.basis = face * Basis(Vector3.UP, t * (0.20 if hover else 0.105) + phase)
