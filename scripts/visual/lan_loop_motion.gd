extends RefCounted
## Resident LAN ordinary-loop presentation only. Source is the exact native
## host AnimationPlayer; no gait, input, physics, or skeleton writes.
const CLIPS: Array[String] = ["idle", "walk", "run"]
const MAX_SERIAL := 2147483647
const MAX_ACTOR_ID := 0x7fffffffffffffff # positive native ObjectID, exact Variant int
const MIN_RATE := .25
const MAX_RATE := 4.5
const MAX_BLEND := .25
const STALE := .35
const MAX_PREDICT := .20

var source_clip := ""
var source_serial := 0
var source_blend := .15
var source_carry := false

var target_clip := ""
var target_serial := 0
var target_actor := 0
var target_phase := 0.
var target_rate := 1.
var target_blend := .15
var target_carry := false
var target_pos := Vector3.INF
var target_age := INF
var target_scope: Array = []
var seed_pending := false
var _speed_owner: AnimationPlayer
var _fallback_rate := 1.
var _written_rate := 1.

static func loop_clip(anim: AnimationPlayer, clip: String) -> bool:
	if not is_instance_valid(anim) or clip not in CLIPS or not anim.has_animation(clip):
		return false
	var source := anim.get_animation(clip)
	# Ping-pong direction is not encoded. Only actual ordinary linear loops
	# have a cyclic normalized phase here.
	return source != null and source.loop_mode == Animation.LOOP_LINEAR and is_finite(source.length) and source.length > .01

static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

static func valid_wire(row: Variant, clip: String, anim: AnimationPlayer) -> bool:
	if not row is Array or row.size() != 7 or not row[0] is String or row[0] != clip or not loop_clip(anim, clip):
		return false
	return _number(row[1]) and float(row[1]) >= 0. and float(row[1]) < 1. \
		and _number(row[2]) and float(row[2]) >= MIN_RATE and float(row[2]) <= MAX_RATE \
		and _number(row[3]) and float(row[3]) >= 0. and float(row[3]) <= MAX_BLEND \
		and row[4] is bool and row[5] is int and int(row[5]) > 0 and int(row[5]) <= MAX_SERIAL \
		and row[6] is int and int(row[6]) > 0 and int(row[6]) <= MAX_ACTOR_ID

## Called at the native host's actual clip change, using exactly the blend and
## phase-carry decision already made by Pet. Same-clip play calls (e.g. an
## independently posed character) don't invent a new action.
func note_transition(clip: String, blend: float, carry: bool) -> void:
	if clip == source_clip:
		return
	if source_serial >= MAX_SERIAL:
		source_clip = "" # exhausted source serial: fail closed, never wrap/reuse
		return
	source_clip = clip
	source_serial += 1
	source_blend = clampf(blend, 0., MAX_BLEND)
	source_carry = carry

func sample(anim: AnimationPlayer, clip: String, actor_id: int) -> Array:
	if source_serial <= 0 or source_clip != clip or not loop_clip(anim, clip) or not anim.is_playing() or anim.current_animation != clip:
		return []
	var length := anim.get_animation(clip).length
	var row: Array = [clip, fposmod(anim.current_animation_position / length, 1.), anim.get_playing_speed(), source_blend, source_carry, source_serial, actor_id]
	return row if valid_wire(row, clip, anim) else []

func _scope_valid(scope: Variant) -> bool:
	return scope is Array and (scope.is_empty() or (scope.size() == 2 and scope[0] is String and not scope[0].is_empty() and scope[1] is int and int(scope[1]) >= 0 and int(scope[1]) <= MAX_SERIAL))

func _release_rate() -> void:
	# Do not overwrite an animation owner that changed the rate itself after
	# our last write (death, a special, or a replacement skin/player).
	if is_instance_valid(_speed_owner) and is_equal_approx(_speed_owner.speed_scale, _written_rate):
		_speed_owner.speed_scale = _fallback_rate
	_speed_owner = null

func reset() -> void:
	_release_rate()
	target_clip = ""
	target_serial = 0
	target_actor = 0
	target_pos = Vector3.INF
	target_age = INF
	target_scope.clear()
	seed_pending = false

## Only NetCoop's ordered authority snapshot calls this. A reset/rebase
## (hide, teleport, seat/room lease or new puppet) discards the old sample.
func receive(anim: AnimationPlayer, clip: String, row: Variant, at: Vector3, scope: Variant, rebase: bool) -> bool:
	if not valid_wire(row, clip, anim) or not at.is_finite() or not _scope_valid(scope):
		reset()
		return false
	if rebase or target_scope != scope or target_actor != int(row[6]):
		reset()
		seed_pending = true
	if int(row[5]) < target_serial or (int(row[5]) == target_serial and not target_clip.is_empty() and clip != target_clip):
		# Ordered snapshots cannot legitimately regress this actor transition.
		# Keep the latest valid sample rather than accepting or replaying it.
		return false
	target_clip = clip
	target_phase = float(row[1])
	target_rate = float(row[2])
	target_blend = float(row[3])
	target_carry = bool(row[4])
	target_serial = int(row[5])
	target_actor = int(row[6])
	target_pos = at
	target_age = 0.
	target_scope = scope.duplicate()
	return true

func _write_rate(anim: AnimationPlayer, rate: float) -> void:
	if _speed_owner != anim:
		_release_rate()
		_speed_owner = anim
		_fallback_rate = anim.speed_scale
	elif not is_equal_approx(anim.speed_scale, _written_rate):
		# A different visual owner changed it; retain that rate as our fallback.
		_fallback_rate = anim.speed_scale
	anim.speed_scale = rate
	_written_rate = rate

static func phase_error(want: float, current: float) -> float:
	return wrapf(want - current, -.5, .5)

## Returns true exactly while it owns an admitted ordinary loop. Caller
## retains the old generic animation behavior otherwise. Never rewrites the
## world transform, velocity, collision, keys, special clips, or pose bones.
func present(anim: AnimationPlayer, previous: String, want: String, at: Vector3, dt: float, who := "") -> bool:
	if not is_finite(dt) or dt < 0. or not loop_clip(anim, want) or target_clip != want or target_serial <= 0 or not at.is_finite() or not at.is_equal_approx(target_pos):
		reset()
		return false
	target_age += dt
	if target_age > STALE:
		# Short packet gaps preserve the last actual cadence and naturally
		# extrapolate. On a longer gap release the speed owner; do not replay
		# or hard seek when a fresh sample for the same loop arrives.
		_release_rate()
		seed_pending = false
		return false
	var length := anim.get_animation(want).length
	var predicted := fposmod(target_phase + target_rate * minf(MAX_PREDICT, target_age) / length, 1.)
	var changed := previous != want or anim.current_animation != want or not anim.is_playing()
	if changed:
		var starting := predicted
		if not seed_pending and target_carry and previous in ["walk","run"] and want in ["walk","run"] and loop_clip(anim, previous) and anim.current_animation == previous and anim.is_playing():
			# The host preserves its stride here too. Carry the visible guest
			# phase through the crossfade, then gently close the network error.
			var cycle := anim.current_animation_position / anim.get_animation(previous).length
			starting = preload("res://scripts/visual/gait_continuity.gd").player_phase(who, want, cycle)
		anim.play(want, target_blend)
		anim.seek(starting * length, false)
	elif seed_pending:
		# Once on a new/teleported/leased actor; never every snapshot.
		anim.seek(predicted * length, false)
	seed_pending = false
	var current := fposmod(anim.current_animation_position / length, 1.)
	var error_seconds := phase_error(predicted, current) * length
	# A bounded speed correction instead of repeated seeks or universal
	# foot timing. Actual authored host rate stays the center of correction.
	var limit := minf(.45, target_rate * .25)
	var corrected := target_rate + clampf(error_seconds * 3.0, -limit, limit)
	_write_rate(anim, clampf(corrected, .18, 4.95))
	return true
