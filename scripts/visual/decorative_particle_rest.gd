extends RefCounted
## Explicitly opted-in, static, shadowless continuous CPU particles only.
## No gameplay state, visibility, amount, material, emission, physics or audio changes.
## Disabled by default until rendered split-screen/teleport QA is approved.
const GROUP := &"far_rest_decorative_particles"
const REST_MARGIN := 50.0
const WAKE_MARGIN := 35.0

static var _setting_loaded := false
static var _setting_enabled := false
static var _instances: Array[WeakRef] = []

static func apply_setting(value: bool) -> void:
	_setting_loaded = true
	_setting_enabled = value
	for i in range(_instances.size()-1,-1,-1):
		var instance = _instances[i].get_ref()
		if instance == null:
			_instances.remove_at(i)
		else:
			instance.enabled = value

func _init() -> void:
	if _setting_loaded: enabled = _setting_enabled
	_instances.append(weakref(self))

var enabled := OS.get_environment("GAD_DECORATIVE_PARTICLE_REST") == "1":
	set(value):
		enabled = value
		if not value:
			wake_all()
var _emitters: Array[WeakRef] = []
var _sleeping: Dictionary = {} # instance ID -> [WeakRef, previous process mode]

static func mark(p: CPUParticles3D) -> void:
	p.add_to_group(GROUP)

func gather(level: Node) -> void:
	wake_all()
	_emitters.clear()
	if level == null or not level.is_inside_tree():
		return
	for node in level.get_tree().get_nodes_in_group(GROUP):
		if node is CPUParticles3D and level.is_ancestor_of(node):
			_emitters.append(weakref(node))

func _eligible(p: CPUParticles3D) -> bool:
	if not p.is_inside_tree() or not p.is_in_group(GROUP) or p.get_script() != null or p.get_child_count() != 0:
		return false
	if p.one_shot or not p.emitting or p.mesh == null or not p.is_visible_in_tree() or p.emission_shape != CPUParticles3D.EMISSION_SHAPE_BOX:
		return false
	if p.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not p.get_signal_connection_list(&"finished").is_empty():
		return false
	if not is_finite(p.visibility_range_end) or p.visibility_range_end <= 0.0 or not is_finite(p.visibility_range_end_margin):
		return false
	return true

## Godot evaluates visibility_range against transformed AABB center, not the
## emitter origin. Bound center displacement plus a generous maximum analytic
## spread in authored waterfall units. No runtime capture_aabb(): it mutates
## the renderer's custom bounds. Unknown/invalid dimensions fail open.
static func _reach(p: CPUParticles3D) -> float:
	var t := p.global_transform
	var box := t * p.visibility_aabb
	var center_offset := t.origin.distance_to(box.get_center()) + box.size.length()
	var scale_bound := maxf(1.0, t.basis.x.length() + t.basis.y.length() + t.basis.z.length())
	var travel := p.emission_box_extents.length() + maxf(absf(p.initial_velocity_min), absf(p.initial_velocity_max)) * p.lifetime + 0.5 * p.gravity.length() * p.lifetime * p.lifetime
	var particle_size := p.mesh.get_aabb().size.length() * maxf(1.0, maxf(absf(p.scale_amount_min), absf(p.scale_amount_max)))
	return p.visibility_range_end + maxf(0.0, p.visibility_range_end_margin) + center_offset + scale_bound * (travel + particle_size)

static func _distance_squared(at: Vector3, eyes: PackedVector3Array) -> float:
	var closest := INF
	for eye in eyes:
		if not eye.is_finite():
			return 0.0 # fail open rather than freeze around a broken camera
		closest = minf(closest, at.distance_squared_to(eye))
	return closest

func tick(eyes: PackedVector3Array) -> void:
	if not enabled:
		return
	if eyes.is_empty():
		wake_all()
		return
	for i in range(_emitters.size() - 1, -1, -1):
		var p := _emitters[i].get_ref() as CPUParticles3D
		if p == null:
			_emitters.remove_at(i)
			continue
		var id := p.get_instance_id()
		if not _eligible(p):
			_wake(id)
			continue
		var reach := _reach(p)
		if not is_finite(reach) or reach <= 0.0 or not p.global_position.is_finite():
			_wake(id)
			continue
		var nearest := _distance_squared(p.global_position, eyes)
		if _sleeping.has(id):
			if p.process_mode != Node.PROCESS_MODE_DISABLED:
				# External owner changed it: don't overwrite that decision.
				_sleeping.erase(id)
			elif nearest <= pow(reach + WAKE_MARGIN, 2):
				_wake(id)
		elif p.process_mode != Node.PROCESS_MODE_DISABLED and p.can_process() and p.is_processing_internal() and nearest > pow(reach + REST_MARGIN, 2):
			_sleeping[id] = [weakref(p), p.process_mode]
			# Godot 4.8 SceneTree skips both internal and normal notifications
			# when can_process() is false. CPU particles integrate only via
			# NOTIFICATION_INTERNAL_PROCESS; no restart/seed/phase reset.
			p.process_mode = Node.PROCESS_MODE_DISABLED
	for id in _sleeping.keys():
		if _sleeping[id][0].get_ref() == null:
			_sleeping.erase(id)

func _wake(id: int) -> void:
	if not _sleeping.has(id):
		return
	var row: Array = _sleeping[id]
	var p := row[0].get_ref() as CPUParticles3D
	if p != null and p.process_mode == Node.PROCESS_MODE_DISABLED:
		p.process_mode = row[1]
	_sleeping.erase(id)

func wake_all() -> void:
	for id in _sleeping.keys():
		_wake(id)

func resting_count() -> int:
	return _sleeping.size()

func resting_particle_capacity() -> int:
	var total := 0
	for row in _sleeping.values():
		var p := row[0].get_ref() as CPUParticles3D
		if p != null:
			total += p.amount
	return total
