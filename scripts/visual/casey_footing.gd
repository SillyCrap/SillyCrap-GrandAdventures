extends RefCounted
## One instance per playable Casey. Physics supplies short-lived support
## samples. The skeleton pass only reads them and changes the visible pose.
const ACTING := preload("res://scripts/visual/jui_acting.gd")
const SUPPORT := preload("res://scripts/visual/motion_contact_lease.gd")
const TURN_RATE := 12.0
const REACH := .115
# Contact IK may flex the effective two-link chain, but never force an
# extra physiological fold past these conservative Casey-only limits.
const FRONT_FLEX_LIMIT := deg_to_rad(98.0)
const HIND_FLEX_LIMIT := deg_to_rad(105.0)
# Match the offsets baked by character_walk for FL, FR, HR, HL.
const CONTACT := Vector4(.25,.75,.5,0.0)
# Bottom and rim vertices of the four actual hooves in bind millimetres,
# in legs_for order. The two front feet are not mirror images.
const RIMS := [
	[Vector3(-102,2,161),Vector3(-32,3,210),Vector3(-112,3,211),Vector3(-59,3,246)],
	[Vector3(89,2,145),Vector3(110,2,227),Vector3(42,2,189),Vector3(78,2,253),Vector3(75,2,144)],
	[Vector3(105,3,-200),Vector3(129,3,-266),Vector3(51,3,-267),Vector3(115,3,-291)],
	[Vector3(-63,3,-268),Vector3(-62,3,-213),Vector3(-140,3,-240),Vector3(-92,3,-185),Vector3(-119,4,-281)]
]
var animator: AnimationPlayer
var active := false
var brace := 0.0
var lead := 0.0
var _stride := 0.0
var _steering := false
var _hips := -1
var _neck := -1
var _crest := -1
var _head := -1
var _legs: Array[Vector3i] = []
var _tips: Array[int] = []
var _soles: Array[PackedVector3Array] = []
var _local_centers := PackedVector3Array()
var _centers := PackedVector3Array()
var _height := Vector4.ZERO
var _planes: Array[Plane] = [Plane(),Plane(),Plane(),Plane()]
var _contacts: Array = []
var _riser := Plane()
var _treads := Vector2.ZERO
var _valid := 0
var _ground := 0.0
var _query: PhysicsRayQueryParameters3D


func bind(sk: Skeleton3D) -> void:
	_hips = sk.find_bone("hips")
	_neck = sk.find_bone("neck")
	_crest = sk.find_bone("casey_upper_neck")
	_head = sk.find_bone("head")
	_legs = ACTING.legs_for(sk)
	for i in _legs.size():
		var name := sk.get_bone_name(_legs[i].x)
		var tip := sk.find_bone(name.replace("frontupper","forecoffin").replace("backupper","hindcoffin"))
		if tip<0 or _legs[i].z<0 or i>=RIMS.size(): return
		_tips.append(tip)
		var local := sk.get_bone_global_rest(tip).affine_inverse()
		var rim := PackedVector3Array()
		var center := Vector3.ZERO
		for point: Vector3 in RIMS[i]:
			rim.append(local*(point*.001))
			center += point*.001
		_soles.append(rim)
		_centers.append(center/rim.size())
		_local_centers.append(local*_centers[i])
		_contacts.append(SUPPORT.new())


# Never issue a space query from a SkeletonModifier callback. Physics can
# be locked then, and an extra viewport must not advance the response.
func sample(body: CharacterBody3D, sk: Skeleton3D, intent: Vector3, dt: float, in_skid: bool) -> void:
	if _tips.size()!=4 or _hips<0 or _neck<0 or _head<0 or _crest<0: return
	if not _query:
		_query = PhysicsRayQueryParameters3D.new()
		_query.exclude = [body.get_rid()]
	_query.collision_mask = body.collision_mask
	active = true
	_steering = intent.length_squared()>.0625
	_stride = move_toward(_stride,1.0 if body.velocity.slide(Vector3.UP).length_squared()>.16 else 0.0,dt*5.5)
	var space := body.get_world_3d().direct_space_state
	var scale := maxf(sk.global_basis.z.length(),.01)
	var forward := sk.global_basis.z.slide(Vector3.UP).normalized()
	var previous := _ground
	_ground = body.global_position.y
	var origin := body.global_position+Vector3.UP*(.36*scale)
	var ahead := clampf(body.velocity.dot(forward)*.10,0.0,.58*scale)
	_query.from = origin
	_query.to = origin+forward*(.70*scale+ahead)
	var wall := space.intersect_ray(_query)
	var tuck := 0.0
	if _static_hit(wall) and absf(wall.normal.y)<.35:
		var distance := origin.distance_to(wall.position)
		tuck = 1.0-smoothstep(.32,.70,(distance-ahead)/scale)
	brace = move_toward(brace,tuck,dt*(13.0 if tuck>brace else 5.5))

	var prior := _valid
	_valid = 0
	_treads = Vector2.ZERO
	# The independent, level-only skid already checks its whole footprint.
	if in_skid and body.get_floor_normal().y>=.985 and brace==0.0:
		_height = Vector4.ZERO
		for contact in _contacts:contact.clear()
		return
	var extent := Vector3.UP*(.22*scale)
	var lowest := 0.0
	for i in 4:
		var at := sk.global_transform*_centers[i]
		at.y = _ground
		var probe := at+forward*(.05*scale) if _steering else at
		_query.from = probe+extent
		_query.to = probe-extent
		var hit := space.intersect_ray(_query)
		var offset := 0.0
		var support_rise:=0.0
		var contact=_contacts[i]
		_planes[i] = Plane()
		if SUPPORT.grounded_surface(body,hit) and hit.normal.y>.87:
			var normal: Vector3 = hit.normal
			offset = normal.dot(hit.position-at)/(normal.y*scale)
			if absf(offset)<=REACH:
				if contact.moving and contact.matches(hit.collider):
					var old:Dictionary=contact.read()
					if not old.is_empty():support_rise=float(old.delta.y)
				if contact.capture(hit):
					_valid |= 1<<i
					if normal.y<.9999 or contact.moving:_planes[i] = Plane(normal,hit.position)
					lowest = minf(lowest,offset)
				else:offset=0.0
			else:
				offset = 0.0
				contact.clear()
		else:contact.clear()
		# Ignore solver margins on level ground. Ease down after a step
		# but lift fast enough to clear a rising edge during the stride.
		if absf(offset)<.003: offset = 0.0
		if prior & (1<<i):
			# A step lifts the collider immediately. Preserve the previous
			# world-space target while its visual root catches up.
			_height[i] = clampf(_height[i]+(previous-_ground+support_rise)/scale,-REACH,REACH)
			lowest = minf(lowest,_height[i])
		_height[i] = move_toward(_height[i],offset,dt*(2.8 if offset>_height[i] else 1.65))
		if offset==0.0 and absf(_height[i])<.003: _height[i] = 0.0
	if _steering and body.get_floor_normal().y>.998:
		_sample_step(space,body.global_position,forward,scale,lowest)


func _sample_step(space: PhysicsDirectSpaceState3D, at: Vector3, forward: Vector3, scale: float, low: float) -> void:
	# Locate a riser independently of the previous rendered leg phase. A
	# fast toe can cross a whole stair edge between two 30 FPS poses.
	var start := at+Vector3.UP*((low+.016)*scale)
	_query.from = start-forward*(.59*scale)
	_query.to = start+forward*(.62*scale)
	var edge := space.intersect_ray(_query)
	if not _static_hit(edge) or edge.normal.dot(forward)>-.85: return
	var above: Vector3 = edge.position+forward*(.035*scale)
	_query.from = above+Vector3.UP*(REACH*scale)
	_query.to = above
	var top := space.intersect_ray(_query)
	if not _static_hit(top) or top.normal.y<.998: return
	var high: float = (top.position.y-_ground)/scale
	if high-low>REACH or high<=low: return
	_riser = Plane(edge.normal,edge.position)
	_treads = Vector2(low,high)


func _static_hit(hit: Dictionary) -> bool:
	return not hit.is_empty() and hit.collider is StaticBody3D and not hit.collider is AnimatableBody3D


func pivoting() -> bool:
	return active and _steering and brace<.1


func turn(yaw: float, target: float, weight: float, dt: float) -> float:
	var arc := wrapf(target-yaw,-PI,PI)
	# A reversal used to spin ~33 degrees in the first tick. Limit the
	# picture only. Facing and acceleration still obey the new input now.
	var step := clampf(arc*weight,-TURN_RATE*dt,TURN_RATE*dt)
	var wanted := clampf(arc*.26,-.33,.33) if _steering else 0.0
	lead = lerpf(lead,wanted,1.0-exp(-18.0*dt))
	return yaw+step


func pose(sk: Skeleton3D, skid := 0.0) -> void:
	if not active:
		brace = 0.0
		lead = 0.0
		_stride = 0.0
		_height = Vector4.ZERO
		_valid = 0
		for contact in _contacts:contact.clear()
		return
	# Turn the nose first. At a wall, fold the long neck to the side
	# instead of letting the muzzle travel straight through the surface.
	var steer := lead*(1.0-brace)*(1.0-skid)
	if absf(steer)+brace>.001:
		_yaw(sk,_neck,steer*.58-brace*.91)
		_yaw(sk,_crest,steer*.27-brace*.44)
		_yaw(sk,_head,steer*.15-brace*.18)
	if skid>0.0: return
	# Follow the actual swing through the level approach, even before the
	# first foot reaches a step. The next physics tick samples these XZs.
	for i in 4:
		_centers[i] = sk.get_bone_global_pose(_tips[i])*_local_centers[i]
	if _height==Vector4.ZERO and _stride<=0.0 and _treads==Vector2.ZERO and not _contacts.any(func(c):return c.moving): return

	var scale := maxf(.01,sk.global_basis.y.length())
	var world := sk.global_transform
	var up := world.basis.inverse()*Vector3.UP*scale
	# A downhill hoof cannot reach by stretching a link. Lower the
	# pelvis once, then fold each supported leg back to its own surface.
	var drop := 0.0
	var cycling := is_instance_valid(animator) and animator.current_animation in ["walk","run"]
	var beat := animator.current_animation_position/maxf(.01,animator.current_animation_length) if cycling else 0.0
	var stance := .5 if cycling and animator.current_animation=="run" else .58
	var correction := Vector4.ZERO
	var visible_contacts:=_valid
	for i in 4:
		if not (_valid & (1<<i)): continue
		var plane:=_planes[i]
		if _contacts[i].moving:
			var live:Dictionary=_contacts[i].read()
			if live.is_empty() or live.normal.y<=.87:
				visible_contacts &= ~(1<<i)
				continue
			plane=live.plane
		var tip := sk.get_bone_global_pose(_tips[i])
		var low := INF
		var gap := INF
		var to_edge := INF
		for local in _soles[i]:
			var point := world*(tip*local)
			low = minf(low,point.y)
			if plane.normal.y>.87:
				gap = minf(gap,plane.distance_to(point)/plane.normal.y)
			if _treads!=Vector2.ZERO:
				to_edge = minf(to_edge,_riser.distance_to(point)/scale)
		var floor_at := _height[i]
		if gap<INF:
			floor_at = clampf((low-_ground-gap)/scale,-REACH,REACH)
		if to_edge<.12:
			var lift := 1.0-smoothstep(.008,.12,to_edge)
			floor_at = maxf(floor_at,lerpf(_treads.x,_treads.y,lift))
		var clearance := (low-_ground)/scale
		drop = minf(drop,floor_at)
		# A rolled toe can dip lower than its ankle during breakover.
		# Keep a small minimum swing arc on the actual gait phase.
		var swing := 0.0
		if cycling:
			var phase := fposmod(beat-CONTACT[i],1.0)
			swing = pow(sin(PI*maxf(0.0,phase-stance)/(1.0-stance)),2.0)*_stride
		var plant := clampf(.0015+.047*swing-clearance,0.0,.114)
		correction[i] = floor_at+plant
	if drop<0.0:
		var pelvis := sk.get_bone_global_pose(_hips)
		pelvis.origin += up*drop
		sk.set_bone_global_pose(_hips,pelvis)
	for i in 4:
		if visible_contacts & (1<<i):
			var lift := clampf(correction[i]-drop,-REACH,.16)
			if absf(lift)>.0002:
				_place(sk,_legs[i],up*lift)


func _yaw(sk: Skeleton3D, bone: int, amount: float) -> void:
	var pose_now := sk.get_bone_global_pose(bone)
	pose_now.basis = Basis(Vector3.UP,amount)*pose_now.basis
	sk.set_bone_global_pose(bone,pose_now)


# Solve the two effective links in the clip's bending plane. Preserve
# intermediate joints, the fetlock's orientation and every bone length.
func _place(sk: Skeleton3D, leg: Vector3i, offset: Vector3) -> void:
	var hip := sk.get_bone_global_pose(leg.x)
	var knee := sk.get_bone_global_pose(leg.y)
	var ankle := sk.get_bone_global_pose(leg.z)
	var a := knee.origin-hip.origin
	var b := ankle.origin-knee.origin
	var span := a+b+offset
	if span.length_squared()<.0001 or minf(a.length(),b.length())<.01: return
	var axis := span.normalized()
	var pole := a.slide((a+b).normalized()).slide(axis)
	# The real clips deliberately change the fore-knee's bend direction
	# during the swing. Follow that authored plane, not a global +Z rule.
	# At a nearly straight singularity, recover that particular limb's
	# mirrored anatomical pole in hip-local bind space.
	if pole.length_squared()<.00000001:
		var rest_hip := sk.get_bone_global_rest(leg.x)
		var rest_knee := sk.get_bone_global_rest(leg.y)
		var rest_ankle := sk.get_bone_global_rest(leg.z)
		var rest_span := rest_ankle.origin-rest_hip.origin
		if rest_span.length_squared()<.0001: return
		var rest_pole := (rest_knee.origin-rest_hip.origin).slide(rest_span.normalized())
		var local_pole := rest_hip.basis.inverse()*rest_pole
		pole = (hip.basis*local_pole).slide(axis)
		if pole.length_squared()<.00000001: return
	var a_len := a.length()
	var b_len := b.length()
	var limit := FRONT_FLEX_LIMIT if sk.get_bone_name(leg.x).begins_with("frontupper") else HIND_FLEX_LIMIT
	# A deliberate authored fold outside the limit remains legal; the
	# corrective solver simply cannot push it farther into flexion.
	limit = maxf(limit,a.angle_to(b))
	var min_span := sqrt(maxf(0.0,a_len*a_len+b_len*b_len+2.0*a_len*b_len*cos(limit)))
	var d := clampf(span.length(),maxf(absf(a_len-b_len)+.001,min_span),a_len+b_len-.0001)
	var along := (d*d+a.length_squared()-b.length_squared())/(2.*d)
	var first := axis*along+pole.normalized()*sqrt(maxf(0.,a.length_squared()-along*along))
	hip.basis = Basis(Quaternion(a.normalized(),first.normalized()))*hip.basis
	knee.basis = Basis(Quaternion(b.normalized(),(axis*d-first).normalized()))*knee.basis
	knee.origin = hip.origin+first
	ankle.origin = hip.origin+axis*d
	sk.set_bone_global_pose(leg.x,hip)
	sk.set_bone_global_pose(leg.y,knee)
	sk.set_bone_global_pose(leg.z,ankle)

