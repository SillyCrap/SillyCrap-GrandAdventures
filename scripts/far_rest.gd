extends RefCounted
## The mountain's a kilometre long and nobody's ever near all of it. Whoever and whatever is far from every player
## rests: townsfolk stop thinking and moving (their day carries on out of sight: see _carry_on), and
## things that only sway or flicker (lanterns, fires, trees, rope bridges) hold still where nobody can see them do it.
## Everything stays loaded and solid. Works for any number of players, here or joined over the network.

const FOLK_REST := 92.0              # further than this from everyone: rest
const FOLK_WAKE := 78.0
const FOLK_SEEN := 135.0             # (their models aren't drawn past this; a giant's are, further)
const PROPS := {
	"res://scripts/props/lantern.gd": 58.0,
	"res://scripts/props/campfire.gd": 62.0,
	"res://scripts/props/tree.gd": 70.0,
	"res://scripts/props/rope_bridge.gd": 95.0,
	"res://scripts/water_fx.gd": 95.0,
}
const SLICE := 90                    # how many props to look at each frame

var on := true
var _folk := {}                      # who's resting
var _props: Array = []               # [node, middle, distance, resting]
var _next := 0
var _folk_in := 0.0
var _ranged := {}


func gather(level: Node) -> void:
	_props.clear()
	_find(level)


func _find(n: Node) -> void:
	var s: Script = n.get_script()
	if s and n is Node3D and PROPS.has(s.resource_path):
		var at: Vector3 = n.global_position
		if s.resource_path.ends_with("rope_bridge.gd"):                   # (built in place: its own position means nothing)
			at = n.global_transform * ((n.a + n.b) * 0.5)
		_props.append([n, at, PROPS[s.resource_path], false])
	for c in n.get_children():
		_find(c)


func tick(main, dt: float, now := false) -> void:
	if not on:
		return
	var eyes := PackedVector3Array()
	for p in main.all_pets():
		if is_instance_valid(p):
			eyes.append(p.global_position)
	for p in main.players:
		if is_instance_valid(p.pet):
			eyes.append(p.pet.global_position)
			if p.cam and p.cam.is_inside_tree():
				eyes.append(p.cam.global_position)                        # (a cut-scene may be looking somewhere else)
	if eyes.is_empty():
		return
	for k in (_props.size() if now else mini(SLICE, _props.size())):
		_next = (_next + 1) % _props.size()
		var it: Array = _props[_next]
		if not is_instance_valid(it[0]):
			continue
		var far: bool = _away(it[1], eyes) > it[2]
		if far and not it[3] and it[0].is_processing():
			it[3] = true; it[0].set_process(false)
		elif not far and it[3]:
			it[3] = false; it[0].set_process(true)
	_folk_in -= dt
	if _folk_in > 0.0 and not now:
		return
	_folk_in = 0.4
	if not is_instance_valid(main.folk):
		return
	for n in main.folk.all:
		if not is_instance_valid(n):
			continue
		if not _ranged.has(n):
			_ranged[n] = true
			_limit_view(n)
		var away := _away(n.global_position, eyes)
		if _folk.has(n):
			if away < FOLK_WAKE or n.extra.has("opening_story_target"):
				_wake(n)
			else:
				_carry_on(n, away, eyes, 0.4)
		elif away > FOLK_REST and n.is_physics_processing() and _can_rest(n):
			var there: bool = n.extra.get("at_stop", false)
			if n.routine.is_empty() or there or away > FOLK_SEEN:          # (on the way somewhere, in sight: let them walk)
				_folk[n] = [maxf(0.0, n.extra.get("stop_until", 0.0) - n.clock) if there else 0.0, there]
				n.set_physics_process(false)


## Their day goes on while nobody's looking. Done at one place, they're at the next after as long as the walk would
## have taken; but only if neither place is anywhere a player could see. Otherwise they get up and walk it.
func _carry_on(n, away: float, eyes: PackedVector3Array, dt: float) -> void:
	if n.routine.is_empty():
		return
	var left: Array = _folk[n]                                            # [seconds till they move on, are they at a stop]
	left[0] -= dt
	if left[0] > 0.0:
		return
	var i: int = (n.routine_i + int(left[1])) % n.routine.size()
	var stop: Array = n.routine[i]
	var spot: Vector3 = stop[0]
	var floor_: Variant = null
	if away > FOLK_SEEN and _away(spot, eyes) > FOLK_SEEN:
		var down := PhysicsRayQueryParameters3D.create(spot + Vector3(0, 2.5, 0), spot - Vector3(0, 8.0, 0), n.collision_mask, [n.get_rid()])
		var hit: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(down)
		if not hit.is_empty() and not hit.collider is CharacterBody3D:
			floor_ = hit.position
	if floor_ == null:
		n.extra["stop_until"] = n.clock - 1.0
		_wake(n)
		return
	if n.extra.get("at_stop", false):
		n._finish(n.routine[n.routine_i % n.routine.size()][1])
	var walk: float = n.global_position.distance_to(spot) / maxf(0.5, n.speed * 0.8)
	n.global_position = floor_ + Vector3(0, 0.05, 0)
	n.routine_i = i
	n.extra["at_stop"] = false                                            # (awake again, they start on what they came for)
	n.extra.erase("last_pos"); n.extra["stuck_since"] = n.clock
	left[0] = walk + float(stop[2]); left[1] = true


func _wake(n) -> void:
	_folk.erase(n)
	n.set_physics_process(true)


## Not in the middle of something: flying through the air, riding, using a power, or making off with your honey.
func _can_rest(n) -> bool:
	return n.riding == null and n.power == "" and n.listening_to == null and not n.state in ["flung", "down"] \
		and not n.extra.get("carrying", false) and not n.extra.has("seek") and not n.extra.has("opening_story_target")


func _limit_view(n: Node) -> void:
	var tall: float = n.height if "height" in n else 1.0
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end <= 0.0:
			g.visibility_range_end = maxf(FOLK_SEEN, tall * 75.0)
			g.visibility_range_end_margin = 5.0


static func _away(at: Vector3, eyes: PackedVector3Array) -> float:
	var best := INF
	for e in eyes:
		best = minf(best, at.distance_squared_to(e))
	return sqrt(best)


func wake_all() -> void:
	for n in _folk.keys():
		if is_instance_valid(n):
			n.set_physics_process(true)
	_folk.clear()
	for it in _props:
		if it[3] and is_instance_valid(it[0]):
			it[0].set_process(true)
		it[3] = false


func resting() -> Vector2i:
	return Vector2i(_folk.size(), _props.reduce(func(n, it): return n + int(it[3]), 0))

