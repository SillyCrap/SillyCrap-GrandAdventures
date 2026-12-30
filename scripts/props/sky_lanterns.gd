extends Node3D
class_name SkyLanterns
## Glowing paper sky lanterns drifting up from the village, carried off on the wind, bobbing and
## flickering; when one's floated far enough away it's sent up from the village again.

const COUNT := 14
const TINTS := [[Color(1.0, 0.75, 0.4, 0.85), Color(1.0, 0.55, 0.2)], [Color(1.0, 0.45, 0.35, 0.85), Color(1.0, 0.3, 0.15)],
	[Color(1.0, 0.88, 0.5, 0.85), Color(1.0, 0.75, 0.3)], [Color(1.0, 0.6, 0.65, 0.85), Color(1.0, 0.4, 0.45)]]
var _spill: Node3D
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
varying float height;      // nought at the ring, one at the top
varying float pulse;
void vertex() {
	height = (VERTEX.y + 0.25) / 0.55;
	pulse = 0.94 + 0.06 * sin(TIME * 3.1 + float(INSTANCE_ID) * 2.47);
}
void fragment() {
	vec3 skin = OUTPUT_IS_SRGB ? dye.rgb : pow(dye.rgb, vec3(0.4545)); vec3 fire = OUTPUT_IS_SRGB ? flame.rgb : pow(flame.rgb, vec3(0.4545));
	float heat = exp(-max(height, 0.0) * 2.1) * pulse; float round_ = smoothstep(0.0, 0.75, abs(dot(normalize(NORMAL), VIEW)));
	vec3 c = mix(skin * vec3(1.32, 0.88, 0.62), vec3(1.55, 1.28, 0.72), heat * 0.95) + fire * heat * 0.30;
	c *= mix(0.78, 1.0, round_);                                                  // (paper: thicker where you look along it)
	float seam = abs(fract(UV.x * 6.0) - 0.5) * 2.0; c *= 1.0 - 0.16 * smoothstep(0.88, 0.96, seam);
	c *= 0.96 + 0.04 * sin(UV.x * 61.0 + height * 9.0) * sin(height * 23.0 + UV.x * 17.0);      // (creases)
	if (!FRONT_FACING) c = mix(c, vec3(1.7, 1.45, 0.95), 0.65 * pulse);          // (looking up into it)
	if (height < 0.045) c = vec3(0.42, 0.25, 0.12) * (0.7 + 0.5 * pulse);         // (the bamboo ring)
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
"""
## A sky lantern: open at the bottom, a dome of paper on top. [radius, height] from the ring up.
const BELLY := [[0.185, -0.250], [0.190, -0.228], [0.232, -0.120], [0.268, 0.000], [0.285, 0.110], [0.268, 0.200], [0.205, 0.262], [0.110, 0.292], [0.0, 0.300]]
static var _belly: ArrayMesh
var _launch_lanes := PackedVector3Array()
var _hover_homes := PackedVector3Array()

var spread := 10.0                  # how far round the origin they start
var hover := false                  # hover: they hang over the place bobbing and drifting (not off up and away)


## [count] lanterns from [at]; [hover_]: they float low over the place instead of flying off.
## Optional lane offsets and spaced hovering are used only at Lantern Pass.
## [homes]: where each of them hovers, from [at], for whoever knows what's in the way (pass_lights.gd).
func build_at(at: Vector3, homes: PackedVector3Array) -> SkyLanterns:
	build(at, homes.size(), 10.0, true, PackedVector3Array(), true); _hover_homes = homes.duplicate(); for i in homes.size(): _launch(i); _sync_mesh(i, lanterns[i][0])
	return self


func build(at: Vector3, count := COUNT, spread_ := 10.0, hover_ := false, launch_lanes := PackedVector3Array(), spaced_hover := false) -> SkyLanterns:
	origin = at
	spread = spread_; hover = hover_
	_launch_lanes = launch_lanes if not hover else PackedVector3Array()
	# Keep individually moving air anchors. The renderer only needs one
	# batch per dye, plus a shared batch of wicks for the near view.
	var shade := belly()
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
		if hover and spaced_hover:
			# Golden-angle scatter preserves gaps rather than forming a grid.
			var theta := float(i) * 2.399963 + randf_range(-0.09, 0.09)
			var radius := sqrt((float(i) + randf_range(0.25, 0.75)) / float(count)) * spread
			_hover_homes.append(Vector3(cos(theta) * radius, randf_range(6.0, 18.0), sin(theta) * radius))
		var along := randf_range(0.0, 1.0)
		if not _launch_lanes.is_empty():
			along = fposmod(float(i) * 0.618034 + along * 0.08, 1.0)
		_launch(i, along)
		_sync_mesh(i,n)
	return self


static func belly() -> ArrayMesh:
	if _belly: return _belly
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var sides := 12
	for ring in BELLY:
		for k in sides + 1: var turn := TAU * k / sides; st.set_uv(Vector2(float(k) / sides, ring[1])); st.add_vertex(Vector3(cos(turn) * ring[0], ring[1], sin(turn) * ring[0]))
	for j in BELLY.size() - 1:
		for k in sides:
			var a := j * (sides + 1) + k; var up := a + sides + 1
			for i in [a, a + 1, up, a + 1, up + 1, up]: st.add_index(i)
	st.generate_normals(); _belly = st.commit(); return _belly


## Only the real local launch packs opt in. Far skyline lanterns remain emissive.
func with_near_spill(budget := 2) -> SkyLanterns:
	if _spill == null:
		_spill=preload("res://scripts/props/floating_lantern_spill.gd").new()
		add_child(_spill)
		_spill.configure(self,budget)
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
	if _spill:
		_spill.forget(i)
	var n: Node3D = lanterns[i][0]
	_draft[i] = Vector3.ZERO
	if hover:
		if not _hover_homes.is_empty():
			n.position = origin + _hover_homes[i]
			return
		var a := randf() * TAU; var r := sqrt(randf()) * spread
		n.position = origin + Vector3(cos(a) * r, randf_range(4.0, 18.0), sin(a) * r)
		return
	if not _launch_lanes.is_empty():
		var lane := _launch_lanes[i % _launch_lanes.size()]
		var phase: float = lanterns[i][2]
		n.position = origin + lane + Vector3(randf_range(-1.6, 1.6),
			8.0 + 3.9 * (0.5 + 0.5 * sin(phase)) + along * 30.0, randf_range(-1.6, 1.6))
		n.position += _lane_fan(lane) * along * 14.0
		return
	n.position = origin + Vector3(randf_range(-spread, spread), 7.0 + along * 40.0, randf_range(-spread * 0.8, spread))
	if along > 0.0:
		n.position += Vector3(0.75, 0, 0.66) * along * 30.0


static func _lane_fan(lane: Vector3) -> Vector3:
	# A slow outward draw from the launch terrace, not a second gust.
	var horizontal := Vector3(lane.x, 0.0, lane.z)
	return horizontal.normalized() if horizontal.length_squared() > 0.01 else Vector3.ZERO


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
	if hover and not _hover_homes.is_empty():
		# Return to the individual terrace, never a shared centre. The
		# same crosswind can still sway and lean every lamp independently.
		var home := origin + _hover_homes[i]
		var pull := (home - n.position) * 0.81
		var curl := Vector3(sin(t * 0.41 + phase), 0, cos(t * 0.34 + phase * 1.3)) * 0.28
		n.position += (_draft[i] + curl + pull + Vector3.UP * sin(t * 0.87 + phase) * 0.45) * dt
	elif hover:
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
		var carrying := _draft[i]
		if not _launch_lanes.is_empty():
			var lane := _launch_lanes[i % _launch_lanes.size()]
			var climb := n.position.y - origin.y - lane.y
			carrying *= lerpf(0.48, 1.0, smoothstep(10.0, 28.0, climb))
			carrying += _lane_fan(lane) * (0.68 + 0.16 * sin(t * 0.27 + phase))
		n.position += (carrying + Vector3.UP * (float(e[1]) + sin(t * 1.3 + phase) * 0.15)) * dt
		if n.position.y > origin.y + 55.0 or n.position.distance_to(origin) > 120.0:
			_launch(i)
	var lean := (_draft[i] * 0.096 + Vector3(cos(t * 1.38 + phase), 0, sin(t * 1.18 + phase)) * 0.047).limit_length(0.42)
	var face := Basis(Quaternion(Vector3.UP, Vector3(lean.x, 1.0, lean.z).normalized()))
	n.basis = face * Basis(Vector3.UP, t * (0.20 if hover else 0.105) + phase)
