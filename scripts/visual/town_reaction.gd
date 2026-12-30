extends SkeletonModifier3D
## Mounted only on an ordinary Npc's primary visual. The controller samples
## movement once per physics tick. The skeleton consumes it after the gait
## and face layers, even if it renders several times between ticks.

# Turn lead, stopping dip, listening tilt (radians), response per second.
const PROFILES := {
	"rat": Vector4(.24, .16, .10, 14.0),
	"ratkid": Vector4(.34, .23, .16, 19.0),
	"yak": Vector4(.16, .11, .06, 7.0),
	"badger": Vector4(.21, .13, .08, 12.0),
	"badger_patrol": Vector4(.21, .13, .08, 12.0),
	"chick": Vector4(.36, .25, .19, 22.0),
	"walter": Vector4(.27, .18, .14, 13.0),
}
var _profile: Vector4
var _head := -1
var _neck := -1
var _left := -1
var _right := -1
var _tail := -1
var _mid := -1
var _heading := INF
var _pace := 0.0
var _pose := Vector3.ZERO
var _lag := Vector3.ZERO
var _trail := 0.0
var _tip := 0.0
var _customer: Node3D
var _greeting := 0.0
var _attention := 0.0


static func attach(sk: Skeleton3D, key: String, role: String):
	if not PROFILES.has(key) or (key == "walter" and role != "penguin"):
		return null
	if not sk or sk.find_bone(&"head") < 0 or sk.has_node("TownReaction"):
		return null
	var layer = load("res://scripts/visual/town_reaction.gd").new()
	layer.name = "TownReaction"
	layer.active = false
	layer._profile = PROFILES[key]
	layer._head = sk.find_bone(&"head")
	if key == "yak":
		layer._neck = sk.find_bone(&"neck")
	if key in ["rat", "ratkid", "badger", "badger_patrol"]:
		layer._left = sk.find_bone(&"ear.L")
		layer._right = sk.find_bone(&"ear.R")
	if key in ["rat", "ratkid"]:
		layer._tail = sk.find_bone(&"tail")
		layer._mid = sk.find_bone(&"tail.mid")
	sk.add_child(layer)
	return layer


func greet(customer: Node3D) -> void:
	_customer = customer
	_greeting = 1.6
	_attention = 0.0


func _reset() -> void:
	active = false
	_heading = INF
	_pose = Vector3.ZERO
	_lag = Vector3.ZERO
	_trail = 0.0
	_tip = 0.0
	_customer = null
	_greeting = 0.0
	_attention = 0.0


func tick(actor: CharacterBody3D, flat: float, dt: float) -> void:
	var player: AnimationPlayer = actor.anim
	var extra: Dictionary = actor.extra
	if dt <= 0.0 or dt > .15 or not actor.is_on_floor() or not actor.model.is_visible_in_tree() \
			or actor.state not in ["idle", "walk", "listen", "work"] or actor.power != "" \
			or actor.fall > 0.0 or actor.flinch > 0.0 or is_instance_valid(actor.riding) \
			or actor.clock < actor.act_until or actor.clock < extra.get("laugh_until", 0.0) \
			or extra.has("opening_story_target") or extra.has("player_drill") or extra.has("cone") or extra.has("grudge") \
			or extra.get("job", "") in ["jump", "turn"] or actor.face_pose.action_age < actor.face_pose.action_length \
			or not player or not player.is_playing() or player.current_animation not in [&"idle", &"walk", &"run"]:
		_reset()
		return

	var facing: float = actor.facing
	var pace := minf(flat / maxf(actor.speed, .25), 1.5)
	if not is_finite(_heading):
		_heading = facing
		_pace = pace
	var turn := clampf(angle_difference(_heading, facing) / (4.0 * dt), -1.0, 1.0)
	_heading = facing
	# A stop dips the nose, then the dragged ears and tail catch up.
	var brake := clampf(_pace - pace, 0.0, 1.0)
	_pace = lerpf(_pace, pace, 1.0 - exp(-5.0 * dt))
	var pitch := _profile.y * brake
	var yaw := _profile.x * turn
	var roll := -.55 * _profile.z * turn

	_greeting = maxf(0.0, _greeting - dt)
	if _greeting == 0.0:
		_customer = null
	var music: bool = actor.state == "listen"
	var focus = actor.listening_to if music else extra.get("talking_to", _customer)
	if is_instance_valid(focus) and focus.is_inside_tree() and flat < .35:
		var d: Vector3 = focus.global_position - actor.global_position
		var forward: Vector3 = actor.model.global_basis.z
		var gap := angle_difference(atan2(forward.x, forward.z), atan2(d.x, d.z))
		# Don't flip from side to side as someone walks behind the counter.
		if d.x * d.x + d.z * d.z > .01 and absf(gap) < 2.5:
			yaw = clampf(gap, -.5, .5) * (1.0 - smoothstep(1.6, 2.5, absf(gap)))
		_attention += dt
		var nod := smoothstep(.09, .22, _attention) * (1.0 - smoothstep(.22, .47, _attention))
		pitch += _profile.y * (.76 * nod - .18)
		roll += _profile.z * (.38 + .55 * clampf(yaw * 3.0, -1.0, 1.0))
		if music:
			# Follow the existing sway with a small off-beat nod.
			pitch += .43 * _profile.y * sin(actor.clock * 4.4 - .6)
	else:
		_attention = 0.0

	_pose = _pose.lerp(Vector3(pitch, yaw, roll), 1.0 - exp(-_profile.w * dt))
	# A heavy neck follows a new speaker sooner than a floppy ear or tail.
	var follow := 1.0 - exp(-(.68 if _neck >= 0 else .45) * _profile.w * dt)
	_lag = _lag.lerp(_pose, follow)
	if _tail >= 0:
		_trail = lerpf(_trail, -turn * _profile.x * .85, follow)
		_tip = lerpf(_tip, _trail, follow)
	active = _pose.length_squared() + _lag.length_squared() + _trail * _trail + _tip * _tip > .000001


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	# The yak's forelegs descend from its chest. Split the weight above it.
	if _neck >= 0:
		_rotate(sk, _neck, _lag * .42)
		_rotate(sk, _head, _pose * .58)
	else:
		_rotate(sk, _head, _pose)
	if _left >= 0 and _right >= 0:
		var drag := (_lag - _pose) * .85
		_rotate(sk, _left, drag + Vector3.BACK * _lag.x * .45)
		_rotate(sk, _right, drag - Vector3.BACK * _lag.x * .45)
	if _tail >= 0 and _mid >= 0:
		# Horizontal only. The long asymmetric tail nearly touches the snow.
		_rotate(sk, _tail, Vector3.UP * _trail)
		_rotate(sk, _mid, Vector3.UP * _tip * .65)


func _rotate(sk: Skeleton3D, bone: int, angles: Vector3) -> void:
	var space := sk.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
	var delta := Quaternion.from_euler(angles)
	var local := sk.get_bone_pose_rotation(bone)
	sk.set_bone_pose_rotation(bone, (local * space.inverse() * delta * space).normalized())
