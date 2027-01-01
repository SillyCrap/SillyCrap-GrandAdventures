extends RefCounted
## Additive render offsets only. Never write back into the exploration preset,
## manual pitch, spring collision result or player-facing direction.
var weight := 0.0
var offset := Vector3.ZERO
var boom := 4.8
var lens := 66.0
var tilt := -.32

func reset() -> void:
	weight = 0.0
	offset = Vector3.ZERO
	boom = 4.8
	lens = 66.0
	tilt = -.32

func step(dt:float, origin:Vector3, enemy:Node3D, yaw:float, size:Vector2, wide:bool) -> void:
	if not is_instance_valid(enemy):
		weight *= exp(-dt*5.0)
		if weight < .001:reset()
		return
	var blend := 1.0-exp(-dt*6.5)
	var delta := enemy.global_position-origin
	var flat := delta.slide(Vector3.UP)
	var right := Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var across := flat.dot(right)
	var depth := flat.dot(Vector3.UP.cross(right))
	# Center a duel side-on. Limit drift along the sight line so a distant
	# opponent can't pull the pivot past the player, especially uphill.
	var pivot := right*across*.44 + Vector3.UP.cross(right)*clampf(depth*.22,-.45,1.35)
	pivot = pivot.limit_length(2.6)
	pivot.y = .12+clampf(delta.y*.32,-.35,.65)
	var narrow := clampf(1.45-size.x/maxf(size.y,1.),0.,1.)
	var spread := clampf(absf(across)/6.,0.,1.)
	var extra := 1. if wide else 0.
	offset = offset.lerp(pivot,blend)
	boom = lerpf(boom,4.65+1.3*spread+narrow*1.55+extra*.85,blend)
	lens = lerpf(lens,65.+5.*spread+6.*narrow+extra*2.,blend)
	tilt = lerpf(tilt,-.31-.08*spread-extra*.09,blend)
	weight = lerpf(weight,1.,blend)

func distance(base:float) -> float:
	return lerpf(base,maxf(base,boom),weight)

func fov(base:float) -> float:
	return lerpf(base,maxf(base,lens),weight)

func pitch(base:float) -> float:
	return lerpf(base,minf(base,tilt),weight)
