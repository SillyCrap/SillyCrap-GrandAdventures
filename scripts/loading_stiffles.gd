extends Node2D
## The original SillyPad felt/paper doll cutouts, assembled at its authored pivots.
const ART := "res://assets/ui/loading_stiffles/"
const PIECES := [
	["legs_back", Vector2(-12, 241), Vector2(92, 276)],
	["tail", Vector2(26, 156), Vector2(72, 215)],
	["body", Vector2(37, 126), Vector2(149, 218)],
	["legs_front", Vector2(189, 233), Vector2(261, 261)],
	["head", Vector2(103, -12), Vector2(244, 189)],
	["bell", Vector2(119, 61), Vector2(172, 75)],
]
const DOLL_ORIGIN := Vector2(190, 380)
var _pieces := {}
var _clock := 0.0
var _tilt := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for piece in PIECES:
		var joint := Node2D.new()
		var sprite := Sprite2D.new()
		sprite.texture = load(ART + "stiffles_" + piece[0] + ".webp")
		sprite.centered = false
		sprite.position = piece[1] - piece[2]
		joint.add_child(sprite)
		var pivot: Vector2 = piece[2]
		if piece[0] == "bell":
			(_pieces["head"] as Node2D).add_child(joint)
			joint.position = pivot - PIECES[4][2]
		else:
			add_child(joint)
			joint.position = pivot - DOLL_ORIGIN
		_pieces[piece[0]] = joint


static func tilt_target(gravity: Vector3) -> float:
	if not gravity.is_finite() or gravity.length_squared() < 1.0:
		return 0.0
	var side := -gravity.x
	return signf(side) * clampf((absf(side) - 0.8) / 5.0, 0.0, 1.0)


func pose(dt: float, gravity: Vector3, walking: bool) -> float:
	_clock += dt
	_tilt = lerpf(_tilt, tilt_target(gravity), 1.0 - exp(-7.0 * dt))
	var step := sin(_clock * 22.0) * (0.19 if walking else 0.034)
	(_pieces["legs_front"] as Node2D).rotation = step
	(_pieces["legs_back"] as Node2D).rotation = -step
	(_pieces["head"] as Node2D).rotation = sin(_clock * 5.7) * 0.045 + _tilt * 0.14
	(_pieces["bell"] as Node2D).rotation = sin(_clock * 13.0) * (0.14 if walking else 0.05) - _tilt * 0.32
	(_pieces["tail"] as Node2D).rotation = sin(_clock * 12.4) * 0.14
	rotation = _tilt * 0.17 + step * 0.12
	return _tilt
