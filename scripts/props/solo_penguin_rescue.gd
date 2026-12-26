extends Node3D
## A brief, visible recovery flight for Larry. Three full-resolution Walter rigs,
## each gripping a separate point on the saddle. The craft has no collision.

const PENGUIN := "res://assets/models/folk/walter_mini.glb"
const CLOSE_PENGUIN := "res://assets/models/folk/walter_playable.glb"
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
var _bird_rigs: Array = []
var _grip_local: Array[Vector3] = []
var _cargo: CharacterBody3D
var _wobble := 0.0
var _foot_points: Array[Vector3] = []
const FOOT_SIDES := [1.0, -1.0, 1.0]


func plan(actor: CharacterBody3D, landing: Vector3, tail_clearance: float) -> bool:
	origin = actor.global_position
	_cargo = actor
	destination = landing
	_height = tail_clearance
	var world := actor.get_world_3d().direct_space_state
	var cage := BoxShape3D.new()
	cage.size = Vector3(2.86, 1.89, 2.86)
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
	air.transform = Transform3D(Basis.IDENTITY, start + Vector3.UP * (_height * .72 + .84))
	air.motion = Vector3.ZERO
	if not world.intersect_shape(air, 1).is_empty():
		return false
	air.motion = delta
	var hit := world.cast_motion(air)
	return hit.size() == 2 and hit[0] >= 0.997


func deploy() -> void:
	for i in 3:
		var penguin := (load(CLOSE_PENGUIN) as PackedScene).instantiate() as Node3D
		var skeletons := penguin.find_children("*","Skeleton3D",true,false)
		var sk: Skeleton3D = skeletons[0] if not skeletons.is_empty() else null
		if sk == null:
			penguin.free()
			penguin = (load(PENGUIN) as PackedScene).instantiate() as Node3D
		else:
			for a: AnimationPlayer in penguin.find_children("*","AnimationPlayer",true,false):
				a.stop()
			sk.reset_bone_poses()
		penguin.name = "RescuePenguin%d" % (i + 1)
		penguin.scale = Vector3.ONE * [.79, .79, .76][i]
		add_child(penguin)
		var meshes := penguin.find_children("*", "MeshInstance3D", true, false)
		if penguin is MeshInstance3D:
			meshes.push_back(penguin)
		for geom: MeshInstance3D in meshes:
			if sk == null and geom.mesh and geom.mesh.get_surface_count() > 0:
				_set_flipper_material(geom, i)
			geom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_actors.append(penguin)
		var joints := []
		if sk:
			for bone in ["upperarm.L","upperarm.R","forearm.L","forearm.R","walter_flipper_tip.L","walter_flipper_tip.R"]:
				var ix := sk.find_bone(bone)
				if ix >= 0:
					var axis := sk.get_bone_global_rest(ix).basis.orthonormalized().transposed()*Vector3.FORWARD
					joints.append({"ix":ix,"rest":sk.get_bone_pose_rotation(ix),"axis":axis,
						"side":-1.0 if bone.ends_with(".L") else 1.0,
						"amp":.37 if bone.begins_with("upperarm") else (.15 if bone.begins_with("forearm") else .08)})
		_bird_rigs.append({"sk":sk,"joints":joints})
		# The full playable scan's planted web toes have a measured contact
		# center, distinct from the original cheap proxy's raised sole.
		_grip_local.append(Vector3(FOOT_SIDES[i]*.188,.027,.055) if sk else Vector3(FOOT_SIDES[i]*.155,.034,.15))
	_yaw = atan2(destination.x - origin.x, destination.z - origin.z)
	_pose(origin + Vector3.UP * minf(6.0, _source.y - origin.y))


func _set_flipper_material(geom: MeshInstance3D, index: int) -> void:
	# Read the embedded GLB materials, which survive a clean checkout.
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
	var forward := Vector3(sin(_yaw), 0.0, cos(_yaw))
	if is_instance_valid(_cargo):
		forward = _cargo.get("facing")
	var right := Vector3(forward.z, 0.0, -forward.x)
	var cargo_yaw := atan2(forward.x, forward.z)
	var grip := 1.0 if carrying else (0.0 if leaving else smoothstep(.66, 1.05, _elapsed))
	_foot_points.clear()
	for i in _actors.size():
		var bird := _actors[i]
		var wave := sin(_wobble * 4.1 - i * 1.18)
		# Two distinct side straps, and the clip behind the rolled pack.
		var point: Vector3 = anchor + right * [-.36, .33, -.025][i] \
				+ forward * [-.12, .27, -.56][i] + Vector3.UP * (_height * [.69, .68, .64][i])
		_foot_points.append(point)
		# Rotate the whole small body about the planted foot. This keeps the
		# legs short, the grip exact, and both wings completely free.
		bird.rotation = Vector3([-.29, -.27, -.42][i] + wave * .044,
				wrapf(cargo_yaw - _yaw + [.08, -.68, -.82][i], -PI, PI),
				[.48, -.51, .06][i] + wave * .059)
		var foot := _grip_local[i]
		var rig: Dictionary = _bird_rigs[i]
		var sk: Skeleton3D = rig.sk
		if sk:
			var flap := sin(_wobble * TAU * 5.2 - i*1.18)
			for j: Dictionary in rig.joints:
				sk.set_bone_pose_rotation(j.ix,j.rest*Quaternion(j.axis.normalized(),j.side*j.amp*flap))
		var approach_offset: Vector3 = (right * [-.13, .13, -.03][i] + forward * [.08, -.04, -.12][i] + Vector3.UP * .19) * (1.0 - grip)
		bird.position = to_local(point + approach_offset) - bird.transform.basis * foot

## Cheap local mist, never a global fog or physics effect.
static func mist(parent: Node3D, at: Vector3) -> void:
	var cloud := CPUParticles3D.new()
	cloud.name = "LarryRescueFog"
	cloud.emitting = false
	cloud.one_shot = true
	cloud.lifetime = 1.0
	cloud.amount = 9
	cloud.explosiveness = 1.0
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
