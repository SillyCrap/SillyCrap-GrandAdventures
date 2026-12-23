extends RefCounted
class_name CaveShelter
## Ordered floor-centerline samples from just inside the mouth to the chamber.
## World-space and per probe: a co-op partner on the ridge keeps the weather.
const OWNER_GROUP := &"cave_shelter_owner"
const BEAR_GYM := Vector3(4.5,192.0,-933.5)


## Short, arched summit gym. Do not shelter a player on the shoulder or
## on the ring in front of it. Used by wind and each player's own camera.
static func bear_gym_amount(at: Vector3) -> float:
	var p := at - BEAR_GYM
	if absf(p.x) >= 3.55 or p.y <= -0.35 or p.y >= 4.0 or p.z >= 0.34 or p.z <= -8.05:
		return 0.0
	var x := absf(p.x)
	var inward := smoothstep(-0.28,2.65,-p.z)
	var chamber_width := lerpf(3.52,2.85,smoothstep(-2.0,8.0,-p.z))
	var lateral := 1.0-smoothstep(chamber_width-0.60,chamber_width,x)
	var cap := lerpf(3.78,2.90,smoothstep(1.45,7.8,-p.z)) * sqrt(maxf(0.0,1.0-pow(x/3.55,2.0)))
	var floor_limit := smoothstep(-0.30,-0.04,p.y)
	var roof_limit := 1.0-smoothstep(cap-0.50,cap,p.y)
	return floor_limit * roof_limit * lateral * inward


var _points := PackedVector3Array()
var _prefix := PackedFloat32Array()
var _radius := 3.2
var _full := 17.0
var _chamber := 0.0
var _inward := Vector2.ZERO
var _bounds := AABB()


func setup(points: PackedVector3Array, radius: float, full_depth: float, chamber_radius := 0.0) -> CaveShelter:
	_points.clear()
	_prefix.clear()
	_inward = Vector2.ZERO
	_radius = maxf(0.25, radius)
	_full = maxf(3.5, full_depth)
	_chamber = maxf(0.0, chamber_radius)
	for p in points:
		if not p.is_finite():
			continue
		if _points.is_empty():
			_points.append(p)
			_prefix.append(0.0)
		else:
			var step := p.distance_to(_points[-1])
			if step > 0.025:
				_points.append(p)
				_prefix.append(_prefix[-1] + step)
	if _points.size() >= 2:
		var start := _points[1] - _points[0]
		_inward = Vector2(start.x, start.z).normalized()
		var limits := AABB(_points[0], Vector3.ZERO)
		for p in _points:
			limits = limits.expand(p)
		var wide := maxf(_radius, _chamber)
		_bounds = AABB(limits.position - Vector3(wide, 1.5, wide),
			limits.size + Vector3(wide * 2.0, 8.5, wide * 2.0))
	return self


func amount(at: Vector3) -> float:
	var passage := preload("res://scripts/bee_latis_path.gd").shelter(at)
	if passage > 0.0:
		return passage
	if _points.size() < 2 or not at.is_finite() or not _bounds.has_point(at):
		return 0.0
	# Reject positions in front of the portal; the radius never protrudes
	# into the open bog even when the first centerline point is at the lip.
	var enter := at - _points[0]
	if Vector2(enter.x, enter.z).dot(_inward) <= 0.0:
		return 0.0
	var most := 0.0
	for i in _points.size() - 1:
		var first := _points[i]
		var delta := _points[i + 1] - first
		var flat := Vector2(delta.x, delta.z)
		var relative := at - first
		var t := clampf(Vector2(relative.x, relative.z).dot(flat) / maxf(0.0001, flat.length_squared()), 0.0, 1.0)
		var path := first + delta * t
		var lateral := Vector2(at.x - path.x, at.z - path.z).length()
		var cover := 1.0 - smoothstep(_radius * 0.70, _radius, lateral)
		cover *= _vertical(at.y - path.y, 3.7)
		var depth := lerpf(_prefix[i], _prefix[i + 1], t)
		most = maxf(most, cover * smoothstep(0.6, _full, depth))
	# The room can continue sideways beyond the narrow slope centerline.
	# Cap its height separately so a player on the rock above stays outdoors.
	if _chamber > 0.0:
		var rim := at - _points[-1]
		var s := Vector2(rim.x, rim.z).length()
		# Follow the chamber dome, not the old seven-metre blanket. The raised
		# audience deck and its camera are still well inside this roof.
		var radial := clampf(s / _chamber,0.0,1.0)
		var roof := 6.0 + sqrt(maxf(0.0,1.0-radial*radial))*14.6*maxf(1.0,_chamber/30.7)
		var chamber_cover := (1.0 - smoothstep(_chamber * 0.80, _chamber, s)) * _vertical(rim.y, roof)
		most = maxf(most, chamber_cover * smoothstep(0.6, _full, _prefix[-1]))
	return most


static func _vertical(relative: float, cap: float) -> float:
	return smoothstep(-1.5, -0.28, relative) * (1.0 - smoothstep(cap - 1.2, cap, relative))
