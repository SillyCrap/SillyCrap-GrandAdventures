extends RefCounted
## Per local view, presentation only. Never grants hit authority, changes
## facing, moves a body, reserves enemies or starts an encounter.
const ENTER_RADIUS := 10.0
const EXIT_RADIUS := 13.0
const MAX_HEIGHT := 2.8
const SCAN_SECONDS := .16
const MANUAL_SECONDS := 2.5
const RETREAT_SECONDS := 2.2
const IDLE_TURN_RATE := 1.25
const WALK_TURN_RATE := .65
var focus: WeakRef
var scan_left := 0.0
var manual_left := 0.0
var retreat_left := 0.0
var active := false
var _seen_pvp := -1
var _ignored_pvp := -1
var _owner: WeakRef
var _scan_requested := false
var _threaded_physics := bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false))

func reset(p: Node3D = null) -> void:
	focus = null
	_scan_requested = false
	scan_left = 0.0
	manual_left = 0.0
	retreat_left = 0.0
	active = false
	_owner = weakref(p) if is_instance_valid(p) else null
	_seen_pvp = int(p.get("combat_contact_serial")) if is_instance_valid(p) and "combat_contact_serial" in p else -1
	_ignored_pvp = _seen_pvp

func current() -> Node3D:
	return focus.get_ref() as Node3D if focus != null else null

static func _main(p: Node3D) -> Node:
	return p.get_tree().root.get_node_or_null("Main")

static func _seat(p: Node3D, main: Node) -> bool:
	if not is_instance_valid(main) or not main.has_method("is_playing") or not main.is_playing() or main.get("in_cutscene") == true:
		return false
	for seat in main.players:
		if seat.pet == p and not seat.leaving and not seat.remote:
			return not main.has_method("menu_for") or main.menu_for(seat.slot) == null
	return false

static func _eligible(p: Node3D, main: Node) -> bool:
	if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible or not _seat(p,main):
		return false
	if p.menu_input_blocked or p.fainted or p.frozen or p.death_active or p.roster_dormant or p.bubble_visit:
		return false
	if p.has_meta("passing") or p.has_meta("dolphin_ride") or p.has_meta("jade_cart_ride") or p.has_meta("jade_incline_ride"):
		return false
	if main.guest:
		# Guest viewport follows a host-authored puppet; no local damage authority.
		return p.puppet
	return p.controlled and p.can_return_to_checkpoint()

static func _range(p: Node3D, actor: Node3D, limit: float) -> bool:
	if not is_instance_valid(actor) or actor == p or not actor.is_inside_tree() or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():
		return false
	var delta := actor.global_position-p.global_position
	return absf(delta.y) <= MAX_HEIGHT and delta.slide(Vector3.UP).length_squared() <= limit*limit

static func _sight(p: Node3D, actor: Node3D) -> bool:
	var start := p.global_position + Vector3.UP*.65
	var end := actor.global_position + Vector3.UP*.65
	var excluded: Array[RID] = []
	if p is CollisionObject3D: excluded.append(p.get_rid())
	if actor is CollisionObject3D: excluded.append(actor.get_rid())
	var q := PhysicsRayQueryParameters3D.create(start,end,1,excluded)
	return p.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _pvp(p: Node3D) -> Node3D:
	return p.combat_aggressor() if p.has_method("combat_aggressor") and p.combat_contact_serial>_ignored_pvp else null

func _valid(p: Node3D, actor: Node3D, main: Node, limit: float) -> bool:
	if not _range(p,actor,limit):
		return false
	if actor == _pvp(p):
		return (actor.get("puppet")==true and not actor.get("fainted") and not actor.get("death_active")) if main.guest else Specials.authoritative_player(actor,main)
	if actor.has_method("combat_camera_threat"):
		return actor.combat_camera_threat(p,main.guest)
	# Bear's authored checkpoint controller owns its actual enrolled bodies.
	if not main.guest and "story" in main and is_instance_valid(main.story):
		var controller = main.story.get("checkpoint_bear")
		return controller != null and controller.has_method("camera_threat_for") and controller.camera_threat_for(p)==actor
	return false

func _scan(p: Node3D, main: Node) -> Node3D:
	var attacker := _pvp(p)
	if _valid(p,attacker,main,ENTER_RADIUS) and _sight(p,attacker):
		return attacker
	var candidates: Array[Node3D] = []
	for item in p.get_tree().get_nodes_in_group("combat_camera_threat"):
		var actor := item as Node3D
		if _valid(p,actor,main,ENTER_RADIUS): candidates.append(actor)
	if not main.guest and "story" in main and is_instance_valid(main.story):
		var controller = main.story.get("checkpoint_bear")
		if controller != null and controller.has_method("camera_threat_for"):
			var bear := controller.camera_threat_for(p) as Node3D
			if _valid(p,bear,main,ENTER_RADIUS): candidates.append(bear)
	var existing := current()
	# Distance hysteresis prevents the view bouncing among a pack.
	if _valid(p,existing,main,EXIT_RADIUS) and _sight(p,existing):
		return existing
	candidates.sort_custom(func(a:Node3D,b:Node3D):return p.global_position.distance_squared_to(a.global_position)<p.global_position.distance_squared_to(b.global_position))
	for i in mini(candidates.size(),4):
		if _sight(p,candidates[i]):return candidates[i]
	return null

# Executed from PetCamera's physics callback; line-of-sight remains
# authoritative, but render input and camera easing remain per-frame.
func physics_scan(p: Node3D) -> void:
	if not _scan_requested:return
	_scan_requested = false
	if not is_instance_valid(p) or _owner == null or _owner.get_ref() != p:return
	var main := _main(p)
	if not _eligible(p,main) or manual_left > 0.0 or retreat_left > 0.0:return
	var actor := _scan(p,main)
	focus = weakref(actor) if is_instance_valid(actor) else null


## Returns a bounded yaw change, never an input override. Rear/side input
## takes priority immediately; a stationary held look surface is also manual.
func step(p: Node3D, dt: float, yaw: float, steer: Vector2, manual: bool, blocked: bool) -> float:
	active = false
	if not is_instance_valid(p):reset();return 0.0
	if _owner == null or _owner.get_ref() != p:reset(p)
	var main := _main(p)
	if blocked or not _eligible(p,main):
		reset(p)
		return 0.0
	manual_left = maxf(0.,manual_left-dt)
	retreat_left = maxf(0.,retreat_left-dt)
	if manual:
		manual_left = MANUAL_SECONDS
		_scan_requested = false
		return 0.0
	# Preserve camera-relative rear/side movement and deliberate disengagement.
	if steer.y > .18 or absf(steer.x) > .30:
		retreat_left = RETREAT_SECONDS
		_scan_requested = false
		focus = null
		return 0.0
	if manual_left > 0.0 or retreat_left > 0.0:
		return 0.0
	if p.face_pose and p.face_pose.action=="spicy" or p.rig and p.rig.ragdolling:
		return 0.0
	if not p.moves.clip.is_empty() or p.charging > 0.0 or p.scooting or p.glide > 0.0:
		return 0.0
	var serial := int(p.combat_contact_serial)
	if serial != _seen_pvp:
		_seen_pvp = serial
		scan_left = 0.0
	scan_left -= dt
	var actor := current()
	if scan_left <= 0.0 or (focus != null and not _range(p,actor,EXIT_RADIUS)):
		scan_left = SCAN_SECONDS
		if _threaded_physics and not Engine.is_in_physics_frame():
			_scan_requested = true
		else:
			actor = _scan(p,main)
			focus = weakref(actor) if is_instance_valid(actor) else null
	if not _range(p,actor,EXIT_RADIUS):
		return 0.0
	var direction := (actor.global_position-p.global_position).slide(Vector3.UP)
	if direction.length_squared() < .15:return 0.0
	var goal := atan2(-direction.x,-direction.z)
	var error := angle_difference(yaw,goal)
	# Do not make a forward-moving player turn 180 degrees towards a threat
	# behind them. They can stop and look, or willingly engage.
	var moving := steer.length_squared() > .05
	if moving and absf(error) > 1.05:
		return 0.0
	active = true
	var cap := (WALK_TURN_RATE if moving else IDLE_TURN_RATE)*dt
	return clampf(error*(1.-exp(-dt*3.2)),-cap,cap)
