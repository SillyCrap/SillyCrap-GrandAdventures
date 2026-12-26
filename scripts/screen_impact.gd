extends Control
## Camera-private cracked lens. Arms only on a real accepted hard impulse;
## tests the physics torso movement against the actual rendered near plane.
const WINDOW := .65
const COOLDOWN := 5.0
const MIN_SPEED := 2.2
var target: Pet
var eye: Camera3D
var camera_owner: Node3D
var pending := 0.0
var cooldown := 0.0
var last_body := Vector3.INF
var initial_eye := Transform3D.IDENTITY
var hit_center := Vector2(.5,.5)
var cracks: Array[PackedVector2Array] = []
var age := -1.0
var lethal := false
var rebased := false
var impacts := 0
var initial_impulse := Vector3.ZERO
var first_sample := false
var remote_pending := false
var remote_seq := 0
var remote_origin := Vector3.INF
var remote_last_pos := Vector3.INF
var remote_has_motion := false
var remote_pose_id := 0
var remote_impact := false

func setup(p: Pet, cam: Camera3D, owner: Node3D) -> Control:
	eye = cam
	camera_owner = owner
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_physics_priority = 110
	bind_target(p)
	hide()
	return self

func bind_target(p: Pet) -> void:
	if is_instance_valid(target) and target.hard_screen_impact.is_connected(arm):
		target.hard_screen_impact.disconnect(arm)
	target = p
	if is_instance_valid(target):
		target.hard_screen_impact.connect(arm)
	pending = 0.0
	remote_pending = false
	remote_seq = 0
	age = -1.0
	hide()

func _eligible(remote:=false) -> bool:
	return is_instance_valid(target) and is_instance_valid(eye) and eye.is_inside_tree() and eye.current \
		and is_instance_valid(camera_owner) and camera_owner.active and not camera_owner.menu_input_blocked \
		and ((target.puppet if remote else target.controlled and not target.puppet)) and not target.frozen and not target.fainted \
		and not target.bubble_visit and not target.has_meta("passing") and not target.has_meta("dolphin_ride") \
		and not target.has_meta("jade_cart_ride") and not target.has_meta("jade_incline_ride")

func _torso() -> Vector3:
	if is_instance_valid(target.death_rig):
		return target.death_rig.anchor()
	if target.rig and target.rig.ragdolling:
		return target.rig.hips_position()
	if target.rig and is_instance_valid(target.rig.sk):
		var sk: Skeleton3D = target.rig.sk
		var hips := sk.find_bone("hips")
		if hips >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(hips)).origin
	return target.global_position + Vector3.UP * target.body_h * .42

func arm(push: Vector3) -> void:
	if not _eligible() or cooldown > 0.0 or age >= 0.0 or pending > 0.0 or not push.is_finite():
		return
	var body := _torso()
	var t := eye.global_transform
	var toward := t.origin - body
	var actual_push := push + target.velocity
	# Hard impulse must actually head toward the camera, not sideways, into the scenery or away.
	if toward.length() < .2 or actual_push.dot(toward.normalized()) < MIN_SPEED:
		return
	if not body.is_finite() or eye.is_position_behind(body):
		return
	remote_pending = false
	initial_eye = t
	initial_impulse = actual_push
	last_body = body
	first_sample = true
	pending = WINDOW

# Host-authenticated victim-only event. No local ragdoll, forced movement, or
# death initiation. Sample the actual replicated body, not predicted animation.
func remote_event(seq:int,push:Vector3,origin:Vector3,fatal:bool,age_ms:int,first:bool)->void:
	if first:
		remote_seq=seq
		remote_pending=false
		if not _eligible(true) or cooldown>0.0 or age>=0.0 or age_ms>300:
			return
		if not target.net_pos.is_finite() or target.net_pos.distance_to(origin)>2.0 or target.global_position.distance_to(origin)>2.0:
			return
		var body:=_torso()
		var t:=eye.global_transform
		var toward:=t.origin-body
		if not body.is_finite() or toward.length()<.2 or push.dot(toward.normalized())<MIN_SPEED or eye.is_position_behind(body):
			return
		initial_eye=t
		initial_impulse=push
		last_body=body
		first_sample=true
		remote_pending=true
		remote_origin=origin
		remote_last_pos=origin
		remote_has_motion=false
		remote_pose_id=target.death_rig.get_instance_id() if is_instance_valid(target.death_rig) else 0
		pending=minf(.85,maxf(.0,WINDOW+ .15-float(age_ms)/1000.0))
	if not remote_pending or remote_seq!=seq or pending<=0.0:
		return
	# The authoritative position must also advance in the impulse direction.
	# Large snapshot corrections/respawns invalidate the whole candidate.
	var pos:=target.net_pos
	if not pos.is_finite() or pos.distance_to(remote_last_pos)>1.5 or pos.distance_to(remote_origin)>4.0 or target.death_active!=fatal:
		remote_pending=false
		pending=0.0
		return
	remote_last_pos=pos
	var d:=pos-remote_origin
	if d.length()>.035 and d.dot(push.normalized())>.035:
		remote_has_motion=true

## Intersect the swept torso center with a slab at the physical lens plus
## the torso radius. Both endpoints use the SAME lens transform: moving a
## camera over a stationary body cannot invent a collision.
func contact_uv(from: Vector3, to: Vector3, dt: float) -> Vector2:
	if not from.is_finite() or not to.is_finite() or dt <= 0.0:
		return Vector2.INF
	var motion := to - from
	if motion.length() > 1.5 or motion.dot(initial_impulse.normalized()) < .005:
		return Vector2.INF
	var t := eye.global_transform
	# Rapid manual camera orbit or a scripted camera cut invalidates the original shot.
	if t.basis.z.dot(initial_eye.basis.z) < .90:
		return Vector2.INF
	var a := t.affine_inverse() * from
	var b := t.affine_inverse() * to
	var radius := clampf(target.body_h * .22,.16,.44)
	var plane := -maxf(eye.near + .08, .12) - radius
	if a.z >= plane or b.z < plane or (b.z-a.z)/dt < MIN_SPEED:
		return Vector2.INF
	var local := a.lerp(b, (plane-a.z)/(b.z-a.z))
	var world := t * local
	if eye.is_position_behind(world):
		return Vector2.INF
	var viewport_size := eye.get_viewport().get_visible_rect().size
	if viewport_size.x < 1.0 or viewport_size.y < 1.0:
		return Vector2.INF
	var uv := eye.unproject_position(world) / viewport_size
	# A torso must actually hit the pictured lens, rather than pass by its edge.
	if uv.x < .04 or uv.x > .96 or uv.y < .04 or uv.y > .96:
		return Vector2.INF
	return uv

func _physics_process(dt: float) -> void:
	cooldown = maxf(0.0, cooldown-dt)
	if pending <= 0.0:
		return
	pending -= dt
	if not _eligible(remote_pending):
		pending = 0.0
		remote_pending = false
		return
	var current := _torso()
	if remote_pending:
		var pose_id:=target.death_rig.get_instance_id() if is_instance_valid(target.death_rig) else 0
		if pose_id!=remote_pose_id:
			# The new replicated corpse anchor is not movement by itself.
			remote_pose_id=pose_id
			first_sample=true
	if first_sample:
		first_sample = false
		last_body = current
		return
	var uv := contact_uv(last_body,current,dt)
	last_body = current
	if uv.is_finite():
		pending = 0.0
		var replica:=remote_pending
		remote_pending=false
		if replica and not remote_has_motion:
			return
		# Guest lens is local presentation; never claim/suppress authoritative
		# world splat or modify the host's actual death state.
		if not replica and target.death_active and target.has_method("claim_screen_death") and not target.claim_screen_death():
			return # a world splat already happened; never stack two death gags
		remote_impact=replica
		_begin(uv,target.death_active)

func rebase() -> void:
	pending = 0.0
	remote_pending = false
	if age >= 0.0 and lethal:
		rebased = true # real checkpoint camera rebase, not an invented death/teleport
		age = maxf(age,.85)
	elif age >= 0.0:
		age = -1.0
		hide()

func _begin(uv: Vector2, fatal: bool) -> void:
	cooldown = COOLDOWN
	impacts += 1
	age = 0.0
	lethal = fatal
	rebased = false
	hit_center = uv
	_build_cracks()
	show()
	queue_redraw()

func _process(dt: float) -> void:
	if age < 0.0:
		return
	if not is_instance_valid(target) or not is_instance_valid(camera_owner) or not camera_owner.active:
		age = -1.0
		hide()
		return
	if lethal and rebased:
		age += dt
		if age >= 1.22:
			age = -1.0
			hide()
			return
	elif lethal:
		age = minf(age+dt,.85) # flush the death transition on actual checkpoint ready
		# A cancelled death/menu path without rebase must not strand a dark overlay.
		if not target.death_active:
			rebased = true
			age = .85
	else:
		age += dt
		if age >= .78:
			age = -1.0
			hide()
			return
	queue_redraw()

func _build_cracks() -> void:
	cracks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 82341 + impacts * 171
	var spokes: Array[PackedVector2Array] = []
	var angles: Array[float] = []
	for i in 9:
		var a := TAU * (float(i)+rng.randf_range(-.20,.20))/9.0
		angles.append(a)
		var length := rng.randf_range(.32,.84)
		var line := PackedVector2Array([Vector2.ZERO])
		for j in range(1,8):
			var r := length * float(j)/7.0
			var d := Vector2.from_angle(a + rng.randf_range(-.10,.10))*r
			line.append(d)
		spokes.append(line)
		cracks.append(line)
		# Secondary branching fracture; starts on its actual spoke.
		for j in [2,4]:
			var d := line[j]
			var branch := PackedVector2Array([d])
			var branch_a := a + rng.randf_range(.35,.9)*(-1 if j == 2 else 1)
			for k in range(1,4):
				d += Vector2.from_angle(branch_a+rng.randf_range(-.18,.18))*rng.randf_range(.018,.065)
				branch.append(d)
			cracks.append(branch)
	# Ragged concentric facets, tied to the actual spokes (not a drawn star decal).
	for r in [1,2,3]:
		var ring := PackedVector2Array()
		for i in 9:
			var a := spokes[i][r]
			var b := spokes[(i+1)%9][r]
			ring.append(a)
			ring.append(a.lerp(b,.5)*rng.randf_range(.77,1.13))
		ring.append(ring[0])
		cracks.append(ring)

func _draw() -> void:
	if age < 0.0:
		return
	var fade := (1.0-smoothstep(.24,.78,age)) if not lethal else (1.0-smoothstep(.30,.75,age))
	var unit := minf(size.x,size.y)
	var center := hit_center*size
	var reveal := smoothstep(0.0,.07,age)
	for line in cracks:
		var pts := PackedVector2Array()
		for v in line:
			pts.append(center + v*unit*lerpf(.75,1.0,reveal))
		# Shadow + icy bright refracting edge, not a white full-screen flash.
		draw_polyline(pts, Color(.03,.055,.07,.76*fade),maxf(1.1,unit*.004),true)
		var lit := PackedVector2Array()
		for p in pts:
			lit.append(p+Vector2(.7,-.7))
		draw_polyline(lit,Color(.85,.96,1.0,.88*fade),maxf(.6,unit*.0016),true)
	if lethal:
		var darkness := smoothstep(.20,.78,age) if not rebased else 1.0-smoothstep(.85,1.22,age)
		draw_rect(Rect2(Vector2.ZERO,size),Color(.012,.017,.024,darkness))
