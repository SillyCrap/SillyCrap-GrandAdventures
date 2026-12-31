extends RefCounted
## One host-owned trajectory, sampled in both directions. The sentence
## starts at touchdown. Travel and the officer's anticipation cost no jail time.
const WINDUP := .65
const FLIGHT := .60
const LAND := WINDUP + FLIGHT
const HOLD := 2.0
const LEAVE := LAND + HOLD
const TOTAL := LEAVE + .55
const POSE := &"two_spoons_pose"
const BRIBE := "Bribery! That's worse than taking a balloon on free-balloon day."
const STEPS := 20

var start: Vector3
var control: Vector3
var seat: Vector3
var time := 0.0

# Start with a slow lift while the officer's paws are still under the
# rider. The quadratic joins the airborne curve at matching velocity.
func _outbound() -> float:
	var x := time-WINDUP
	if x>=.12:return x/FLIGHT
	return pow(maxf(x+.12,0.),2.)/(.48*FLIGHT)

func plan(pet: Node3D, end: Vector3) -> bool:
	start = pet.global_position
	seat = end
	var side := Vector3(end.z-start.z, 0, start.x-end.x).normalized()
	# Curve out onto the apron, away from the pump and the officer.
	for lift: Vector2 in [Vector2(-1.20,1.85), Vector2(0,1.85), Vector2(-2.60,1.70), Vector2(1.4,1.70)]:
		control = start.lerp(end,.5) + side*lift.x + Vector3.UP*lift.y
		if _clear(pet):
			return true
	return false

func _point(t: float) -> Vector3:
	return start.lerp(control,t).lerp(control.lerp(seat,t),t)

func _clear(pet: Node3D) -> bool:
	if not pet is CollisionObject3D:
		return true # A visual-only stand-in has no physics shape.
	var col := pet.get("col") as CollisionShape3D
	if not is_instance_valid(col) or not col.shape:
		return false
	var world := pet.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = col.shape
	q.collision_mask = pet.collision_mask
	q.exclude = [pet.get_rid()]
	q.margin = .002
	# Sweep the actual character volume before taking the gold. Allow
	# floor contact at the starting point. Reverse sweeps catch one-way faces.
	for direction in [1,-1]:
		for i in STEPS+1:
			var j: int = i if direction == 1 else STEPS-i
			var point := _point(float(j)/STEPS)
			q.transform = Transform3D(pet.global_basis,point + Vector3.UP*.035)*col.transform
			q.motion = Vector3.ZERO
			if not world.intersect_shape(q,1).is_empty():
				return false
			if i < STEPS:
				q.motion = _point(float(j+direction)/STEPS)-point
				var sweep := world.cast_motion(q)
				if sweep.size()!=2 or sweep[0]<.999:
					return false
	return true

func apply(pet: Node3D, step: Node3D) -> void:
	var pose := "brace"
	var t := 0.0
	if time >= LEAVE:
		t = 1.0 - clampf((time-LEAVE)/(TOTAL-LEAVE),0.,1.)
		pose = "air" if t>.17 else "crouch"
	elif time >= LAND:
		t = 1.0
		pose = "crouch" if time < LAND+.16 else "sit"
	elif time >= WINDUP-.16:
		t = _outbound()
		pose = "held" if time < WINDUP else "air"
	pet.global_position = step.global_position if t == 1. and is_instance_valid(step) else _point(t)
	pet.set_meta(POSE,pose)
