extends SkeletonModifier3D
## NPC-only jaw hinges and suspended details. The motion is sampled after the
## authored pose and TownReaction. No edits to the skeleton or actor transform.
const FIT := preload("res://scripts/visual/resident_skin.gd")
# Rest-space pivot, joint axis, full angle. Positive X opens toward -Y.
const JAWS := {
	"mayor_chuanshan": [Vector3(.035,.668,.252), Vector3.RIGHT, .212],
	"yak": [Vector3(.099,.46,.763), Vector3(.882,0,-.471), .29],
	"chick": [Vector3(-.09,.638,.09), Vector3.RIGHT, .21],
	"cheeks": [Vector3(-.087,.688,.062), Vector3.RIGHT, .25],
}
# Angular frequency, damping ratio, deflection limit and response to head motion.
const RESPONSE := {
	"mayor_chuanshan": Vector4(14.,.48,.27,.67),
	"cheeks": Vector4(17.,.57,.16,.48),
	"chick": Vector4(26.,.43,.34,.74),
	"yak": Vector4(12.,.54,.25,.63),
}
const PIVOTS := {
	"mayor_chuanshan": [Vector3(-.093,.919,.196), Vector3(.171,.919,.196)],
	"cheeks": [Vector3(-.069,.401,.221)],
	"chick": [Vector3(-.05,.873,-.079)],
	"yak": [Vector3(-.150,.73,.863), Vector3(.314,.73,.60)],
}
var _station_draft := false
var actor: CharacterBody3D
var face: SkeletonModifier3D
var body: MeshInstance3D
var key: String
var _anchor: int
var _index: int
var _rest: Array[Transform3D] = []
var _last_position: Vector3
var _last_frame: Basis
var _last_speed: Vector2
var _primed := false
var _angle := Vector2.ZERO
var _speed := Vector2.ZERO
var _opening := 0.


static func attach(root: Node3D, pose: SkeletonModifier3D, model: String, owner_actor: CharacterBody3D) -> void:
	_mount(root,pose,model,owner_actor,false)


# The station draft has a visual lease and no Npc body. Its StationShift
# supplies the drinking envelope and its head still drives both ribbons.
static func attach_draft(root: Node3D, shift: SkeletonModifier3D) -> void:
	_mount(root,shift,"yak",null,true)


static func _mount(root: Node3D, pose: SkeletonModifier3D, model: String, owner_actor: CharacterBody3D, draft: bool) -> void:
	if not RESPONSE.has(model):
		return
	var sk := pose.get_parent() as Skeleton3D
	if sk == null or sk.has_node("ResidentDetails"):
		return
	var fitted := FIT.fit(root, sk, model)
	if not fitted:
		return
	var motion = load("res://scripts/visual/resident_details.gd").new()
	motion.name = "ResidentDetails"
	motion.actor = owner_actor
	motion._station_draft = draft
	motion.face = pose
	motion.body = fitted
	motion.key = model
	motion._anchor = sk.find_bone("chest" if model == "cheeks" else "head")
	var count: int = PIVOTS[model].size() + 1
	motion._index = fitted.skin.get_bind_count() - count
	for i in count:
		motion._rest.append(fitted.skin.get_bind_pose(motion._index + i))
	sk.add_child(motion)


func _offset(index: int, pivot: Vector3, rotation: Basis, slide := Vector3.ZERO) -> void:
	var pose := _rest[index] * Transform3D(rotation, pivot - rotation * pivot + slide)
	if not body.skin.get_bind_pose(_index + index).is_equal_approx(pose):
		body.skin.set_bind_pose(_index + index, pose)


func _apply() -> void:
	var jaw: Array = JAWS[key]
	# Cheeks was sculpted mid-shout. Close toward the upper rim at rest.
	var amount := _opening - 1. if key == "cheeks" else _opening
	var slide := Vector3(0., .048, -.014) * -amount if key == "cheeks" else Vector3.ZERO
	_offset(0, jaw[0], Basis(jaw[1], amount * jaw[2]), slide)
	var pivots: Array = PIVOTS[key]
	for i in pivots.size():
		var lateral := _angle.x
		var forward := _angle.y
		# A side blows back as the opposite side sweeps forward. Keep the
		# heavy plate just outside the breast and the crest above its roots.
		if pivots.size() == 2:
			forward += lateral * (-.53 if i == 0 else .53)
		elif key == "cheeks":
			forward = minf(forward, .025)
		else:
			forward = -forward
			lateral = -lateral
		_offset(1 + i, pivots[i], Basis.from_euler(Vector3(forward,0,lateral)))


func _clear() -> void:
	if not _primed:
		return
	_primed = false
	_angle = Vector2.ZERO
	_speed = Vector2.ZERO
	_opening = 0.
	_apply()


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0. or not is_instance_valid(body) or not is_instance_valid(face):
		return
	if dt > .125 or not is_visible_in_tree() or not body.is_visible_in_tree():
		_clear()
		return
	if not _station_draft and (not is_instance_valid(actor) or actor.hidden_for_player \
			or actor.state in ["down","flung"] or actor.fall > 0. or actor.flinch > 0.):
		_clear()
		return
	var sk := get_skeleton()
	var frame: Basis = (sk.global_basis * sk.get_bone_global_pose(_anchor).basis * _rest.back().basis).orthonormalized()
	var local: Vector3 = Vector3.ZERO if _station_draft else frame.inverse() * actor.velocity
	var speed := Vector2(local.x, -local.z)
	var here := sk.global_position if _station_draft else actor.global_position
	if not frame.is_finite() or not speed.is_finite() or not here.is_finite():
		_clear()
		return
	if _primed and here.distance_squared_to(_last_position) > 6.25:
		_clear()
		return
	if _primed:
		# Use the actual change of anchor orientation, including nods and
		# puppet turns. Velocity impulses are bounded across hitchy updates.
		var turn: Vector3 = (_last_frame.inverse() * frame).get_rotation_quaternion().get_euler()
		var impulse := Vector2(turn.y - turn.z, -turn.x)
		_advance(dt, impulse, speed - _last_speed)
	_last_position = here
	_last_frame = frame
	_last_speed = speed
	_primed = true
	# Read the real dialogue or eating envelope. A new clip never inherits
	# a stuck last vowel. Cheeks retains his authored shout during a drill.
	var target := 0.
	if face.active and (_station_draft or not face._protected()):
		target = clampf(face.mouth_amount * (1.32 if key in ["chick","cheeks"] else 1.18), 0., 1.)
	if key == "cheeks" and actor.anim and actor.anim.current_animation in [&"act", &"special", &"chick_rally"]:
		target = 1.
	var rate := 45. if key in ["chick","cheeks"] else 31.
	_opening = lerpf(_opening, target, 1. - exp(-rate * dt))
	if _opening < .00025:_opening = 0.
	_apply()


func _advance(dt: float, arc: Vector2, delta_velocity: Vector2) -> void:
	# Exact underdamped free response between impulses, stable at 30/60/120 Hz.
	var p: Vector4 = RESPONSE[key]
	_speed -= (arc * (p.x * p.w) + delta_velocity * .24).limit_length(5.)
	var decay := p.y * p.x
	var omega := p.x * sqrt(1. - p.y * p.y)
	var c := cos(omega * dt)
	var s := sin(omega * dt) / omega
	var gain := exp(-decay * dt)
	var next := gain * (_angle * (c + decay * s) + _speed * s)
	_speed = gain * (_speed * (c - decay * s) - _angle * (p.x * p.x * s))
	_angle = next.limit_length(p.z)
	if next.length() > p.z and _speed.dot(next) > 0.:
		_speed = _speed.slide(next.normalized())
	if _angle.length_squared() + _speed.length_squared() < .00000001:
		_angle = Vector2.ZERO
		_speed = Vector2.ZERO
