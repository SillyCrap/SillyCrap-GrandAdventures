extends Node3D
## A brief, visible recovery flight for Larry. Three low-poly Walter proxies,
## one bottom bird at his back and two above it. The craft has no collision.

const PENGUIN := preload("res://assets/models/folk/walter_mini.glb")
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D coat : source_color, filter_linear_mipmap;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D gloss : hint_default_white, filter_linear_mipmap;
uniform float flap_phase = 0.0;
void vertex() {
	float side = sign(VERTEX.x);
	float tips = smoothstep(0.21, 0.43, abs(VERTEX.x));
	float flipper = tips * smoothstep(0.12, 0.32, VERTEX.y) * (1.0 - smoothstep(0.68, 0.86, VERTEX.y));
	float angle = side * (0.17 + 0.80 * sin(TIME * 18.0 - flap_phase)) * flipper;
	mat2 hinge = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
	vec2 socket = vec2(side * 0.213, 0.60);
	VERTEX.xy = socket + hinge * (VERTEX.xy - socket);
	NORMAL.xy = hinge * NORMAL.xy;
	TANGENT.xy = hinge * TANGENT.xy;
}
void fragment() {
	ALBEDO = texture(coat, UV).rgb;
	NORMAL_MAP = texture(detail_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.43;
	ROUGHNESS = texture(gloss, UV).g;
}
"""

enum Step { HOLD, CARRY, LANDED, ABORTED, EXIT }

static var _finishes: Array[ShaderMaterial] = []
var origin := Vector3.ZERO
var destination := Vector3.ZERO
var carrying := false
var leaving := false
var _chair := Vector3.ZERO
var _source := Vector3.ZERO
var _destination := Vector3.ZERO
var _height := 0.0
var _stage := 0
var _elapsed := 0.0
var _depart := Vector3.ZERO
var _yaw := 0.0
var _landing_from := Vector3.ZERO
var _actors: Array[Node3D] = []
var _rope_batch: MultiMesh
var _ring_batch: MultiMesh
var _cargo: CharacterBody3D
var _wobble := 0.0
static var _cord_mesh: CylinderMesh
static var _eye_mesh: TorusMesh


func plan(actor: CharacterBody3D, landing: Vector3, tail_clearance: float) -> bool:
	origin = actor.global_position
	_cargo = actor
	destination = landing
	_height = tail_clearance
	var world := actor.get_world_3d().direct_space_state
	var cage := BoxShape3D.new()
	cage.size = Vector3(1.52, 3.66, 1.72)
	var air := PhysicsShapeQueryParameters3D.new()
	air.shape = cage
	air.collision_mask = actor.collision_mask
	air.exclude = [actor.get_rid()]
	for altitude: float in [6.4, 9.8, 15.0, 23.0, 33.0]:
		var ceiling := maxf(origin.y, destination.y) + altitude
		var start := origin + Vector3.UP * .16
		var up := Vector3(origin.x, ceiling, origin.z)
		var over := Vector3(destination.x, ceiling, destination.z)
		if not _clear_leg(actor, world, air, start, up) or not _clear_leg(actor, world, air, up, over) \
				or not _clear_leg(actor, world, air, over, destination):
			continue
		_source = up
		_destination = over
		_landing_from = over
		_chair = origin
		name = "LarryPenguinRescue"
		return true
	return false


func _clear_leg(actor: CharacterBody3D, world: PhysicsDirectSpaceState3D,
		air: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3) -> bool:
	var delta := end - start
	if actor.test_move(Transform3D(actor.global_basis, start), delta):
		return false
	air.transform = Transform3D(Basis.IDENTITY, start + Vector3.UP * (_height + 1.81))
	air.motion = Vector3.ZERO
	if not world.intersect_shape(air, 1).is_empty():
		return false
	air.motion = delta
	var hit := world.cast_motion(air)
	return hit.size() == 2 and hit[0] >= 0.997


func deploy() -> void:
	for i in 3:
		var penguin := PENGUIN.instantiate() as Node3D
		penguin.name = "RescuePenguin%d" % (i + 1)
		penguin.scale = Vector3.ONE * (1.20 if i == 0 else 1.08)
		add_child(penguin)
		var meshes := penguin.find_children("*", "MeshInstance3D", true, false)
		if penguin is MeshInstance3D:
			meshes.push_back(penguin)
		for geom: MeshInstance3D in meshes:
			if geom.mesh and geom.mesh.get_surface_count() > 0:
				_set_flipper_material(geom, i)
			geom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_actors.append(penguin)
	_make_slings()
	_yaw = atan2(destination.x - origin.x, destination.z - origin.z)
	_pose(origin + Vector3.UP * minf(6.0, _source.y - origin.y))


func _set_flipper_material(geom: MeshInstance3D, index: int) -> void:
	# Read the GLB's imported materials rather than depending on extracted
	# texture files. Those files aren't present in a fresh checkout.
	if _finishes.is_empty():
		var base := geom.get_active_material(0) as BaseMaterial3D
		if base == null or base.albedo_texture == null:
			return
		var shader := Shader.new()
		shader.code = WING_SHADER
		var roughness: Texture2D
		if base is ORMMaterial3D:
			roughness = base.orm_texture
		elif base is StandardMaterial3D:
			roughness = base.roughness_texture
		for i in 3:
			var finish := ShaderMaterial.new()
			finish.shader = shader
			finish.set_shader_parameter("coat", base.albedo_texture)
			if base.normal_texture:
				finish.set_shader_parameter("detail_normal", base.normal_texture)
			if roughness:
				finish.set_shader_parameter("gloss", roughness)
			finish.set_shader_parameter("flap_phase", i * 0.84)
			_finishes.append(finish)
	geom.material_override = _finishes[index]

## Reports the one tick at pickup/set-down to Pet; ordinary controls aren't reset.
func step(dt: float, still_solo: bool) -> Step:
	_wobble += dt
	if leaving:
		_elapsed += dt
		var t := clampf(_elapsed / 0.85, 0.0, 1.0)
		_pose(_depart + Vector3.UP * (t * 4.6))
		if t >= 1.0:
			queue_free()
		return Step.EXIT
	if not still_solo:
		queue_free()
		return Step.ABORTED
	_elapsed += dt
	match _stage:
		0: # drop vertically into a hovering grip
			var t := smoothstep(0.0, 1.05, _elapsed)
			_pose(origin + Vector3.UP * minf(6.0, _source.y - origin.y) * (1.0 - t))
			if _elapsed >= 1.05:
				carrying = true
				_stage = 1
				_elapsed = 0.0
			return Step.HOLD
		1: # buy height before translating, so the line stays clear of cliffs
			var t := smoothstep(0.0, 1.10, _elapsed)
			_chair = origin.lerp(_source, t)
			if _elapsed >= 1.10:
				_stage = 2
				_elapsed = 0.0
		2:
			var duration := clampf(_destination.distance_to(_source) / 13.0, 0.75, 6.0)
			var t := smoothstep(0.0, duration, _elapsed)
			_chair = _source.lerp(_destination, t)
			if _elapsed >= duration:
				_stage = 3
				_elapsed = 0.0
		3: # lower Larry to ground before opening the grip
			var duration := clampf(_landing_from.distance_to(destination) / 8.0, 0.85, 3.4)
			var t := smoothstep(0.0, duration, _elapsed)
			_chair = _landing_from.lerp(destination, t)
			if _elapsed >= duration:
				_pose(destination)
				return Step.LANDED
	_pose(_chair)
	return Step.CARRY


func carried_at() -> Vector3:
	return _chair


func depart() -> void:
	leaving = true
	carrying = false
	_depart = destination
	_elapsed = 0.0


func _pose(anchor: Vector3) -> void:
	global_position = anchor + Vector3.UP * _height
	rotation.y = _yaw
	# Spread the birds apart so the foot stirrups and shoulder slings read,
	# keeping each silhouette separate even as the line sways under load.
	for i in _actors.size():
		var bird := _actors[i]
		var swing := sin(_wobble * 4.0 - i * 0.8)
		bird.position = Vector3([0.0, 0.10, -0.12][i] + i * swing * .045,
				[0.0, 1.23, 2.39][i],
				[0.0, -0.08, .05][i] + sin(_wobble * 3.0 - i) * .06)
		bird.rotation = Vector3(0.10 + 0.09 * smoothstep(1.0, 3.0, float(_stage)),
				-i * .05, swing * (.052 + .024 * i))
	_pose_slings()


func _make_slings() -> void:
	if _cord_mesh == null:
		var cord := StandardMaterial3D.new()
		cord.albedo_color = Color(0.42, 0.22, 0.10)
		cord.roughness = 0.91
		_cord_mesh = CylinderMesh.new()
		_cord_mesh.top_radius = 0.029
		_cord_mesh.bottom_radius = 0.029
		_cord_mesh.height = 1.0
		_cord_mesh.radial_segments = 6
		_cord_mesh.rings = 2
		_cord_mesh.material = cord
	if _eye_mesh == null:
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color(0.89, 0.53, 0.19)
		brass.roughness = 0.43
		brass.metallic = 0.42
		_eye_mesh = TorusMesh.new()
		_eye_mesh.inner_radius = .031
		_eye_mesh.outer_radius = .061
		_eye_mesh.rings = 8
		_eye_mesh.ring_segments = 6
		_eye_mesh.material = brass
	# The twelve rope segments and twelve eyes share two GPU batches.
	# Cargo hooks are the last four entries, hidden outside the lift.
	_rope_batch = _link_batch(_cord_mesh, "RopeSlings")
	_ring_batch = _link_batch(_eye_mesh, "BrassStirrups")


func _link_batch(mesh: Mesh, label: String) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = 12
	batch.custom_aabb = AABB(Vector3(-1.2, -1.2, -1.35), Vector3(2.4, 5.0, 2.7))
	var holder := MultiMeshInstance3D.new()
	holder.name = label
	holder.multimesh = batch
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	return batch


func _pose_slings() -> void:
	var grips_cargo := carrying and is_instance_valid(_cargo)
	_rope_batch.visible_instance_count = 12 if grips_cargo else 8
	_ring_batch.visible_instance_count = _rope_batch.visible_instance_count
	for i in 6:
		var bird_index := i >> 1
		var side := -1.0 if i % 2 == 0 else 1.0
		if bird_index == 0 and not grips_cargo:
			continue
		var item := ((i + 4) % 6) * 2
		var carrier := _actors[bird_index]
		var foot := carrier.transform * Vector3(side * .145, .050, .118)
		var knot: Vector3
		if bird_index == 0:
			var direction: Vector3 = _cargo.get("facing")
			var right := Vector3(direction.z, 0.0, -direction.x)
			# The bottom penguin's loop hooks each side of the pack, behind
			# the neck. Use the carried anchor, not Larry's previous tick.
			var feet := global_position - Vector3.UP * _height
			knot = to_local(feet + Vector3.UP * (_height * .70) - direction * .22 + side * right * .34)
		else:
			var lower := _actors[bird_index - 1]
			knot = lower.transform * Vector3(side * .250, .64, .123)
		var middle := foot.lerp(knot, .52) + Vector3(side * .057, -.018,
				sin(_wobble * 4.0 - bird_index * .6) * .06)
		_rope_batch.set_instance_transform(item, _size_cord(foot, middle))
		_rope_batch.set_instance_transform(item + 1, _size_cord(middle, knot))
		_ring_batch.set_instance_transform(item, Transform3D(Basis.from_euler(Vector3(PI * .5, side * .5, side * .18)), foot))
		_ring_batch.set_instance_transform(item + 1, Transform3D(Basis.from_euler(Vector3(PI * .5, side * .58, -side * .22)), knot))


static func _size_cord(a: Vector3, b: Vector3) -> Transform3D:
	var delta := b - a
	return Transform3D(Basis(Quaternion(Vector3.UP, delta.normalized()))
			.scaled_local(Vector3(1.0, maxf(.001, delta.length()), 1.0)), (a + b) * .5)

## Cheap local mist, never a global fog or physics effect.
static func mist(parent: Node3D, at: Vector3) -> void:
	var cloud := CPUParticles3D.new()
	cloud.name = "LarryRescueFog"
	cloud.emitting = false
	cloud.one_shot = true
	cloud.lifetime = 1.0
	cloud.amount = 9
	cloud.explosiveness = 0.83
	cloud.direction = Vector3.UP
	cloud.spread = 76.0
	cloud.gravity = Vector3.ZERO
	cloud.initial_velocity_min = 0.65
	cloud.initial_velocity_max = 1.1
	cloud.scale_amount_min = 0.55
	cloud.scale_amount_max = 1.05
	var radial := GradientTexture2D.new()
	radial.width = 32
	radial.height = 32
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	var shape := Gradient.new()
	shape.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	shape.colors = PackedColorArray([Color(0.83, 0.92, 1.0, 0.65), Color(0.90, 0.95, 1.0, 0.32), Color(1, 1, 1, 0)])
	radial.gradient = shape
	var lifetime := Gradient.new()
	lifetime.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	lifetime.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	cloud.color_ramp = lifetime
	var quad := QuadMesh.new()
	quad.size = Vector2(1.85, 1.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = radial
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	cloud.mesh = quad
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cloud)
	cloud.global_position = at + Vector3.UP * 0.65
	cloud.finished.connect(cloud.queue_free)
	cloud.emitting = true
