extends RefCounted
## A tap commits a single facing and one catch. The authoritative encounter
## supplies the attacker only after validating a real contact and its owner.
enum Result { MISS, SLIP, BLOCK, PARRY }
# startup, parry end, block end, ready again, frontal dot, dodge start/end (phase)
const PROFILE := {
	"stiffles":    [.055,.195,.36,.64,.44,.16,.56],
	"larry":       [.065,.200,.33,.62,.54,.14,.60],
	"carl":        [.060,.215,.38,.68,.48,.19,.62],
	"alf":         [.070,.220,.39,.70,.50,.16,.54],
	"belton":      [.045,.235,.43,.70,.35,.12,.62],
	"casey":       [.085,.245,.39,.74,.49,.21,.64],
	"cheeks":      [.050,.190,.31,.57,.46,.12,.55],
	"walter":      [.055,.210,.37,.64,.42,.16,.61],
	"ram":         [.085,.255,.46,.79,.36,.22,.65],
	"ralph":       [.050,.190,.33,.61,.54,.13,.59],
	"gomez":       [.045,.185,.32,.58,.52,.14,.57],
	"cat_frantic": [.040,.175,.30,.55,.49,.11,.55],
	"super_slug":  [.075,.245,.44,.78,.32,.17,.64],
}
const REPLY := .50
var ready_at := -1.
var started := -1.
var caught := -1.
var result := Result.MISS
var direction := Vector3.ZERO
var opponent: WeakRef
var style := ""

func clear(reset := false) -> void:
	started = -1.
	caught = -1.
	result = Result.MISS
	opponent = null
	style = ""
	if reset:ready_at = -1.

func begin(who:String, now:float, facing:Vector3) -> bool:
	if now < ready_at or not PROFILE.has(who) or facing.is_zero_approx():return false
	clear()
	style = who
	started = now
	direction = facing.slide(Vector3.UP).normalized()
	ready_at = now+PROFILE[who][3]
	return true

func braced(now:float) -> bool:
	if started < 0.:return false
	if caught >= 0.:return now < caught+(.09 if result==Result.PARRY else .16)
	return now < started+PROFILE[style][2]

func can_reply(now:float) -> bool:
	return result==Result.PARRY and now >= caught and now < caught+REPLY and opponent != null and is_instance_valid(opponent.get_ref())

func weight(now:float) -> float:
	if started < 0.:return 0.
	var spec:Array = PROFILE[style]
	var age := now-started
	var amount := smoothstep(0.,float(spec[0])+.025,age)
	if caught < 0.:
		return amount*(1.-smoothstep(spec[2]-.03,spec[2]+.12,age))
	var t := now-caught
	return amount*(1.+.23*sin(PI*clampf(t/.11,0.,1.)))*(1.-smoothstep(.06,.23,t))

func receive(who:String, now:float, actor:Node3D, at:Vector3, dodge_phase:float) -> Result:
	if not PROFILE.has(who) or not is_instance_valid(actor):return Result.MISS
	var spec:Array = PROFILE[who]
	if dodge_phase >= spec[5] and dodge_phase <= spec[6]:return Result.SLIP
	if style != who or caught >= 0. or not braced(now) or now-started < spec[0]:return Result.MISS
	var incoming := (actor.global_position-at).slide(Vector3.UP).normalized()
	if incoming.dot(direction) < spec[4]:return Result.MISS
	caught = now
	result = Result.PARRY if now-started <= spec[1] else Result.BLOCK
	if result==Result.PARRY:opponent = weakref(actor)
	return result
