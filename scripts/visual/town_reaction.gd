extends SkeletonModifier3D
## Mounted only on an ordinary Npc's visual. The controller samples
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
	"mayor_chuanshan": Vector4(.19, .14, .076, 8.5),
	"medusa": Vector4(.23, .12, .18, 9.0),
	"jui_herder": Vector4(.22, .18, .11, 15.0),
	"stiffles": Vector4(.28, .20, .13, 14.0),
	"larry": Vector4(.21, .15, .17, 8.5),
	"cat_frantic": Vector4(.25, .17, .12, 17.0),
	"cat_honey": Vector4(.30, .13, .09, 19.0),
	"casey": Vector4(.20, .18, .15, 8.0),
	"cheeks": Vector4(.31, .24, .12, 21.0),
	"gomez": Vector4(.25, .18, .13, 16.0),
	"belton": Vector4(.14, .13, .07, 8.0),
	"ram": Vector4(.18, .13, .11, 10.0),
	"alf": Vector4(.17, .14, .10, 9.0),
	"carl": Vector4(.24, .18, .11, 12.0),
	"ralph": Vector4(.23, .14, .13, 16.0),
}

# Signed walk -> run offsets, in 64ths of a cycle. Sampled from both
# feet of the installed clips. The adult rat and yak have incompatible
# sweeps. The goat, llama and Ralph have bespoke runs or hops.
const STRIDE := {
	"badger_patrol": -4, "gomez": -3,
	"badger": 1, "ratkid": 1, "chick": 1, "walter": 1, "cheeks": 1,
	"ram": 1, "belton": 1, "casey": 1, "carl": 1, "alf": 1,
	"cat_frantic": 1, "cat_honey": 1, "jui_herder": 1,
}
var _key: String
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
var _serpents := PackedInt32Array()
var _emphasis := 0.0
var _echo := 0.0
var _mantle: MayorMotion
var _stride_match := preload("res://scripts/visual/stride_match.gd").new()


# The Mayor's heavy curled tail rests on the floor. Give it two trailing
# joints and let the coat swing open as he brakes, all around vertical axes.
# This is per mounted Mayor. No new rigid bodies or collision owners.
class MayorMotion:
	var left: int
	var right: int
	var angle := Vector4.ZERO
	var velocity := Vector4.ZERO

	func _init(sk: Skeleton3D) -> void:
		left = sk.find_bone(&"robe_l")
		right = sk.find_bone(&"robe_r")

	func clear() -> void:
		angle = Vector4.ZERO
		velocity = Vector4.ZERO

	func advance(turn: float, brake: float, dt: float) -> bool:
		if is_zero_approx(turn) and brake < .001 and angle.length_squared() < .00000025 \
				and velocity.length_squared() < .000025:
			clear()
			return false
		var steps := ceili(dt * 120.)
		var h := dt / steps
		for i in steps:
			var goal := Vector4(-.115 * turn, .72 * angle.x, -.038 * turn, .045 * brake)
			var force := (goal - angle) * Vector4(190., 125., 255., 210.)
			velocity += (force - velocity * Vector4(19., 15., 21., 18.)) * h
			angle += velocity * h
		return true


static func attach(sk: Skeleton3D, key: String, role: String):
	if not PROFILES.has(key) or (key == "walter" and role != "penguin"):
		return null
	if not sk or sk.find_bone(&"head") < 0 or sk.has_node("TownReaction"):
		return null
	var layer = load("res://scripts/visual/town_reaction.gd").new()
	layer.name = "TownReaction"
	layer.active = false
	layer._key = key
	layer._profile = PROFILES[key]
	layer._head = sk.find_bone(&"head")
	layer._neck = sk.find_bone(&"neck")
	if key in ["rat", "ratkid", "badger", "badger_patrol", "jui_herder", "cat_honey"]:
		layer._left = sk.find_bone(&"ear.L")
		layer._right = sk.find_bone(&"ear.R")
	if key in ["rat", "ratkid", "jui_herder", "cat_honey", "casey"]:
		layer._tail = sk.find_bone(&"tail")
		layer._mid = sk.find_bone(&"casey_npc_tail_mid" if key == "casey" else &"tail.mid")
	if key == "mayor_chuanshan":
		layer._tail = sk.find_bone(&"tail_02")
		layer._mid = sk.find_bone(&"tail_03")
		layer._mantle = MayorMotion.new(sk)
	if key == "medusa":
		# Keep the real asymmetric middle.L / outer.R pair.
		for i in sk.get_bone_count():
			if sk.get_bone_parent(i) != layer._head or not sk.get_bone_name(i).begins_with("serpent."):
				continue
			var tip := sk.find_bone(sk.get_bone_name(i).replace("serpent.", "serpent_tip."))
			if tip >= 0 and sk.get_bone_parent(tip) == i:
				layer._serpents.append(i)
				layer._serpents.append(tip)
	sk.add_child(layer)
	return layer


func match_stride(player: AnimationPlayer, want: String) -> bool:
	# The director has already released the gesture. Select a compatible
	# starting step (or coil for Medusa) from the actual outgoing pose.
	if player.assigned_animation in [&"idle", &"fidget", &"sit", &"act"] and want in ["walk", "run"] \
			and player.speed_scale > 0. and player.has_animation(want) \
			and player.get_animation(want).loop_mode == Animation.LOOP_LINEAR:
		var entry := _stride_match.entry(get_skeleton(), _key, player, want)
		player.play(want, .2)
		player.seek(entry * player.current_animation_length, false)
		return true
	if not STRIDE.has(_key) or not player.is_playing() or player.speed_scale <= 0.0:
		return false
	var old := player.current_animation
	if not ((old == &"walk" and want == "run") or (old == &"run" and want == "walk")):
		return false
	var clip := player.get_animation(want)
	if clip.loop_mode != Animation.LOOP_LINEAR or player.current_animation_length <= 0.0 \
			or player.get_animation(old).loop_mode != Animation.LOOP_LINEAR:
		return false
	var cycle := player.current_animation_position / player.current_animation_length
	var offset := float(STRIDE[_key]) / 64.0
	var target := fposmod(cycle + (offset if want == "run" else -offset), 1.0)
	player.play(want, .2)
	# Seek the incoming loop only. Keep the outgoing blend and skip events.
	player.seek(target * clip.length, true, true)
	return true


func greet(customer: Node3D) -> void:
	_customer = customer
	_greeting = 1.6
	_attention = 0.0


func reset() -> void:
	active = false
	_heading = INF
	_pose = Vector3.ZERO
	_lag = Vector3.ZERO
	_trail = 0.0
	_tip = 0.0
	_emphasis = 0.0
	_echo = 0.0
	if _mantle:
		_mantle.clear()
	_customer = null
	_greeting = 0.0
	_attention = 0.0


func tick(actor: CharacterBody3D, flat: float, dt: float, fixed := false) -> void:
	var player: AnimationPlayer = actor.anim
	var extra: Dictionary = actor.extra
	var face: SkeletonModifier3D = actor._current_face()
	var seated: bool = fixed or (actor.state == "sit" and _key == "casey")
	if dt <= 0.0 or dt > .15 or (not fixed and not actor.is_on_floor()) or not is_visible_in_tree() \
			or (not seated and actor.state not in ["idle", "walk", "listen", "work"]) or actor.power != "" \
			or actor.fall > 0.0 or actor.flinch > 0.0 or is_instance_valid(actor.riding) \
			or actor.clock < actor.act_until or actor.clock < extra.get("laugh_until", 0.0) \
			or extra.has("opening_story_target") or extra.has("player_drill") or extra.has("cone") or extra.has("grudge") \
			or extra.has("blunt") or extra.get("job", "") in ["jump", "turn"] \
			or not face or face.action_age < face.action_length or face._protected() \
			or not player or not player.is_playing() or player.speed_scale <= 0.0 \
			or (player.current_animation not in [&"idle", &"walk", &"run"] \
			and not (seated and player.current_animation in [&"sit", &"crouch"])):
		reset()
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

	# Use the existing line clock, including duration changes from recorded
	# calls. Only drive the head and its follow-through. FacePose owns lips.
	var accent := Vector3.ZERO
	if face.speech_age < face.speech_length:
		accent = _line(face.speech_age, face.speech_length, face.attitude, face.phase_offset)
		if _key == "casey" and face.spoken == "*hic*":
			# A quick chin lift then a loose double-back, even when seated.
			var t: float = face.speech_age
			accent.x = -.33 * smoothstep(0., .075, t) * (1. - smoothstep(.075, .20, t)) \
					+ .21 * smoothstep(.10, .24, t) * (1. - smoothstep(.24, .46, t))
	var target := Vector3(pitch + accent.x, yaw, roll + accent.y)
	# Once the line ends, ease the last fraction of a degree home even on
	# slow profiles. Don't keep a skeleton awake for an unused ear cue.
	var settling: bool = target.length_squared() < .000001 and face.speech_age >= face.speech_length
	var rate := maxf(9.0, _profile.w) if settling else _profile.w
	var response := 1.0 - exp(-rate * dt)
	_pose = _pose.lerp(target, response)
	# A heavy neck follows a new speaker sooner than a floppy ear or tail.
	var follow_rate := (.68 if _neck >= 0 else .45) * _profile.w
	var follow := 1.0 - exp(-(maxf(follow_rate, 8.5) if settling else follow_rate) * dt)
	_lag = _lag.lerp(_pose, follow)
	if _left >= 0 or not _serpents.is_empty():
		_emphasis = lerpf(_emphasis, accent.z, response)
		_echo = lerpf(_echo, _emphasis, follow)
	var swinging := false
	if _mantle:
		swinging = _mantle.advance(turn, brake, dt)
		_trail = _mantle.angle.x
		_tip = _mantle.angle.y
	elif _tail >= 0:
		_trail = lerpf(_trail, -turn * _profile.x * .85, follow)
		_tip = lerpf(_tip, _trail, follow)
	active = swinging or _pose.length_squared() + _lag.length_squared() + _trail * _trail + _tip * _tip \
			+ _emphasis * _emphasis + _echo * _echo > .000001


# Pitch, tilt, and a delayed ear / crown accent. Read a questioning
# finish differently from a command, even when both have the same duration.
func _line(age: float, length: float, tone: float, offset: float) -> Vector3:
	var u := age / maxf(length, .075)
	var start := age / minf(.62, length)
	var gather := smoothstep(0.0, .16, start) * (1.0 - smoothstep(.16, .37, start))
	var hit := smoothstep(.16, .40, start) * (1.0 - smoothstep(.40, .86, start))
	var finish := smoothstep(.44, .77, u) * (1.0 - smoothstep(.77, 1.0, u))
	var side := -1.0 if sin(offset) < 0.0 else 1.0
	var question := tone < 0.0
	var stress := 1.0 if tone > .5 else .58
	var nod := stress * (hit - .62 * gather) + (-.84 if question else .25) * finish
	var tilt := side * ((.92 if question else -.24) * finish + .16 * hit)
	match _key:
		"cheeks", "chick":
			# A clipped order followed by a quick second peck.
			nod = 1.12 * nod + stress * .58 * (finish - .6 * hit)
		"mayor_chuanshan", "belton":
			nod = .9 * nod + .26 * finish
			tilt *= .46
		"medusa", "larry":
			tilt += side * (.62 * gather - .5 * hit)
		"casey":
			tilt += side * (.7 * hit - .45 * finish)
		"stiffles", "ratkid", "gomez":
			tilt -= side * .44 * hit
	return Vector3(_profile.y * nod, _profile.z * tilt, stress * (hit - .5 * gather) + .48 * finish)


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	# Split above the chest to leave every leg and hand chain untouched.
	# Ja-Wu keeps his mouth on the pipe. His ears do the talking instead.
	if _neck >= 0:
		_rotate(sk, _neck, _lag * .42)
		_rotate(sk, _head, _pose * .58)
	elif _key != "jui_herder":
		_rotate(sk, _head, _pose)
	if _left >= 0 and _right >= 0:
		var drag := (_lag - _pose) * .85
		_rotate(sk, _left, drag + Vector3.BACK * (_lag.x * .45 + .24 * _emphasis))
		_rotate(sk, _right, drag - Vector3.BACK * (_lag.x * .45 + .20 * _echo))
	if _tail >= 0 and _mid >= 0:
		# Horizontal only. The long asymmetric tail nearly touches the snow.
		_rotate(sk, _tail, Vector3.UP * _trail)
		_rotate(sk, _mid, Vector3.UP * _tip * .65)
	if _mantle and _mantle.left >= 0 and _mantle.right >= 0:
		_rotate(sk, _mantle.left, Vector3.UP * (_mantle.angle.z + _mantle.angle.w))
		_rotate(sk, _mantle.right, Vector3.UP * (_mantle.angle.z - _mantle.angle.w))
	if not _serpents.is_empty():
		_crown(sk)


func _crown(sk: Skeleton3D) -> void:
	# Medusa's high snakes flare first. Lower pairs follow the slower
	# envelope and the tips counter-turn as she changes her gaze.
	var drag := _lag - _pose
	for i in range(0, _serpents.size(), 2):
		var side := 1.0 if i % 4 == 0 else -1.0
		var delay := float(i) / float(_serpents.size())
		var flare := lerpf(_emphasis, _echo, delay)
		var bend := Vector3(-.14 * flare, .62 * drag.y, side * .22 * flare)
		_rotate(sk, _serpents[i], bend)
		_rotate(sk, _serpents[i + 1], drag * .5 + Vector3(.19, .07 * side, -.12 * side) * _echo)


func _rotate(sk: Skeleton3D, bone: int, angles: Vector3) -> void:
	var space := sk.get_bone_global_pose(bone).basis.orthonormalized().get_rotation_quaternion()
	var delta := Quaternion.from_euler(angles)
	var local := sk.get_bone_pose_rotation(bone)
	sk.set_bone_pose_rotation(bone, (local * space.inverse() * delta * space).normalized())
