extends AnimatableBody3D
## The bronze of a great bell (great_bell.gd): whatever anybody does to it, the bell gets.
var of: Node3D
var _shaken := -9.0

func smash(_charged := false) -> bool: return false
## A butt sets it going. Flat out into it, and it's you that stops.
func smash_at(charged: bool, _where: Vector3, normal: Vector3) -> bool: _shaken = _now(); of.tug(-normal * (2.6 if charged else 1.7), _close()); return not charged
func get_hit(dir: Vector3, hard := 1.0, who: Node = null) -> void: of.tug(dir * hard * 1.7, who if who else _close())
## Somebody's walked, or run, into it.
func shake() -> void:
	if _now() - _shaken < 0.5: return
	_shaken = _now(); var who := _close(); var way := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); if who: way = global_position - who.global_position
	way.y = 0.0; of.tug(way.normalized() * 1.1, who)
func bounced(_where: Vector3, fast: float, heavy := 1.0) -> float: of.tug(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * minf(fast * 0.08 * heavy, 1.2), _close()); return 0.0

func _now() -> float: return Time.get_ticks_msec() / 1000.0
func _close() -> Node3D:
	var best: Node3D = null; var far: float = 1.8 + 1.2 * of.big
	for p in get_tree().get_nodes_in_group("pet"): var d: float = (p.global_position + Vector3.UP).distance_to(to_global(Vector3(0, -1.3 * of.big, 0))); if d < far: far = d; best = p
	return best
