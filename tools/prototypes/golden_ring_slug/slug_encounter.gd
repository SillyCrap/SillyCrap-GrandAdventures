extends RefCounted
## Pure, saveable state. Feed fixed gameplay ticks on the authority only.
enum Phase { CRAWL, TRANSFORM, FLEX }
const ARRIVAL_SECONDS: float = 3600.0
const TRANSFORM_SECONDS: float = 3.4
var watched_seconds: float = 0.0
var reveal_seconds: float = 0.0
var phase: Phase = Phase.CRAWL
var unlocked: bool = false

# room_players counts real human-controlled avatars in this room, not bots or
# replicated puppets. A second player keeps the scene active without doubling time.
func advance(delta: float, room_players: int, session_paused: bool = false) -> bool:
	if room_players < 1 or session_paused or delta <= 0.0 or not is_finite(delta):
		return false
	if phase == Phase.CRAWL:
		var needed := ARRIVAL_SECONDS - watched_seconds
		if delta + 0.0000001 < needed:
			watched_seconds += delta
			return false
		watched_seconds = ARRIVAL_SECONDS
		delta = maxf(0.0, delta - needed)
		phase = Phase.TRANSFORM
	if phase == Phase.TRANSFORM:
		reveal_seconds = minf(TRANSFORM_SECONDS, reveal_seconds + delta)
		if reveal_seconds + 0.0000001 >= TRANSFORM_SECONDS:
			reveal_seconds = TRANSFORM_SECONDS
			phase = Phase.FLEX
			unlocked = true
			return true # Persist the unlock and notify the roster once.
	return false

func crawl_fraction() -> float:
	return watched_seconds / ARRIVAL_SECONDS

func reveal_fraction() -> float:
	return reveal_seconds / TRANSFORM_SECONDS

func save_state() -> Dictionary:
	return {"watched_seconds": watched_seconds, "reveal_seconds": reveal_seconds}

func load_state(saved: Dictionary) -> void:
	watched_seconds = _seconds(saved.get("watched_seconds", 0.0), ARRIVAL_SECONDS)
	reveal_seconds = _seconds(saved.get("reveal_seconds", 0.0), TRANSFORM_SECONDS) if watched_seconds >= ARRIVAL_SECONDS else 0.0
	unlocked = reveal_seconds >= TRANSFORM_SECONDS
	phase = Phase.FLEX if unlocked else (Phase.TRANSFORM if watched_seconds >= ARRIVAL_SECONDS else Phase.CRAWL)

func _seconds(value: Variant, maximum: float) -> float:
	if not (value is float or value is int) or not is_finite(float(value)):
		return 0.0
	return clampf(float(value), 0.0, maximum)

func can_fly(human_controlled: bool) -> bool:
	return unlocked and human_controlled
