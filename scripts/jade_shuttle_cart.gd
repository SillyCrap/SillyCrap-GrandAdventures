extends Node3D
## Bidirectional rail shuttle. Route points are world-space track-top coordinates.
## An actual moving floor keeps actors aboard via native platform velocity, with
## normal movement, jumping, camera, weather and other world systems untouched.

const FINISH := preload("res://scripts/jade_worksite_finishes.gd")
const CONTACT := preload("res://scripts/jade_wheel_contact.gd")
const FOLEY := preload("res://scripts/ambient/rail_bridge_foley.gd")
const SEAT_Y := 0.68
# A horizontal funicular cabin needs clearance over the rising rail, not
# merely at its centre. Keep its floor level and articulate the suspension.
const BASIN_HALF_LENGTH := 1.78
const CHASSIS_CLEARANCE := 0.38
const MAX_SPEED := 17.5
const DESCENT_SPEED := 27.0
const ACCEL := 5.8
const BRAKE := 6.4
const PLATFORM_APPROACH := 7.0
const PLATFORM_SPEED := 4.0
const GROUP_SETTLE := 0.58
const RETURN_WAIT := 14.0
const CALL_SPEED := 13.0
const CALL_ACCEL := 7.2
const CALL_BRAKE := 8.4
const PICKUP_WINDOW := 5.0

var current_stop := 0
var is_traveling := false
var trips := 0
var passenger_count := 0
var pickup_trips := 0

var _dispatch_enabled := false
var _station_sensors: Array[Area3D] = []
var _station_inside: Array[Dictionary] = [{},{}]
var _requests: Array[Dictionary] = []
var _pickup_stop := -1
var _visit_wait := 0.0
var _fetching := false
var _guest_sample: Array = []
var _wheel_contact: Node3D
var _rail_audio: Node3D
var _contact_idle := .85
var _last_contact_riders := 0

var _path := PackedVector3Array()
var _marks := PackedFloat32Array()
var _len := 0.0
var _distance := 0.0
var _speed := 0.0
var _limits := PackedFloat32Array()
var _dwell := 0.0
var _empty := 0.0
var _locked_at_arrival := false
var _incoming: Array[int] = []
var _cart: AnimatableBody3D
var _boarding: Area3D
var _wheels: Array[Node3D] = []
var _lift_struts: Array[MeshInstance3D] = []
var _path_ix := 0
var _frame := Basis.IDENTITY
var _level_deck := false
var _grade_clearance := false


func build(route: PackedVector3Array, station_a: Vector3 = Vector3.INF, station_b: Vector3 = Vector3.INF, level_deck: bool = false, grade_clearance: bool = false) -> Node3D:
	name = "JadeShuttleCart"
	top_level = true
	process_physics_priority = -45
	_level_deck = level_deck
	_grade_clearance = level_deck and grade_clearance
	for p: Vector3 in route:
		if not p.is_finite() or (not _path.is_empty() and p.distance_squared_to(_path[-1]) < 0.0004):
			continue
		if not _path.is_empty():
			_len += p.distance_to(_path[-1])
		_path.append(p)
		_marks.append(_len)
	if _path.size() < 2:
		push_warning("JadeShuttleCart requires at least two distinct track points.")
		set_physics_process(false)
		return self
	_cart = AnimatableBody3D.new()
	_cart.name = "RollingOreWagon"
	# Set by the shuttle on the physics tick before Pet. Moving platform velocity
	# is supplied by AnimatableBody3D; riders are never frozen or repositioned.
	# Deck transforms are synchronized for reliable Jolt moving-platform contact.
	_cart.sync_to_physics = _level_deck
	add_child(_cart)
	_wagon()
	express_profile()
	_wheel_contact = CONTACT.new().configure(_cart, _wheels, .31, OS.has_feature("mobile") or Mats.handheld_materials_enabled())
	_rail_audio=FOLEY.new()
	_rail_audio.configure_cart()
	_cart.add_child(_rail_audio)
	_rail_audio.position=Vector3(0,.31,0)
	_station_sign(station_a)
	_station_sign(station_b)
	_pose(0.0)
	return self


## Active public routes opt into platform calls. The room has five distinct
## rail lines/carts, each carrying a single chronological station queue.
func enable_dispatch(station_a: Vector3 = Vector3.INF, station_b: Vector3 = Vector3.INF) -> void:
	if not is_instance_valid(_cart) or _dispatch_enabled:
		return
	_dispatch_enabled = true
	for stop in 2:
		var rail: Vector3 = _path[0] if stop == 0 else _path[-1]
		var neighbor: Vector3 = _path[1] if stop == 0 else _path[-2]
		var forward := (neighbor - rail).slide(Vector3.UP).normalized()
		var platform := station_a if stop == 0 else station_b
		var has_platform := platform.is_finite()
		if not has_platform:
			platform = rail
		var sensor := Area3D.new()
		sensor.name = "WatchBoardingPlatform%d" % stop
		sensor.monitoring = true
		sensor.monitorable = false
		sensor.collision_layer = 0
		sensor.collision_mask = 0xFFFFFFFF
		sensor.position = platform + Vector3.UP * .76 + forward * .16
		if forward.length_squared() > .5:
			sensor.basis = Basis.looking_at(forward,Vector3.UP,true)
		var slab := BoxShape3D.new()
		slab.size = Vector3(3.85 if has_platform else 6.40, 2.62, 3.75)
		var trigger := CollisionShape3D.new()
		trigger.shape = slab
		sensor.add_child(trigger)
		sensor.body_entered.connect(_station_enter.bind(stop))
		sensor.body_exited.connect(_station_exit.bind(stop))
		_station_sensors.append(sensor)
		add_child(sensor)


func _owned_simulation() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return true
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and multiplayer.is_server()


func _eligible_caller(actor: Node3D) -> bool:
	return actor is Pet and actor.controlled and not actor.puppet and not actor.fainted and not actor.frozen and not actor.has_meta("passing")


func _station_enter(actor: Node3D, stop: int) -> void:
	if not _dispatch_enabled or not _owned_simulation() or not _eligible_caller(actor):
		return
	var id := actor.get_instance_id()
	if _station_inside[stop].has(id):
		return
	_station_inside[stop][id] = true
	_requests.append({"stop":stop,"id":id,"actor":weakref(actor)})


func _station_exit(actor: Node3D, stop: int) -> void:
	if not _dispatch_enabled:
		return
	var id := actor.get_instance_id()
	_station_inside[stop].erase(id)
	for i in range(_requests.size()-1,-1,-1):
		if _requests[i].stop == stop and _requests[i].id == id:
			_requests.remove_at(i)


func _prune_calls() -> void:
	for i in range(_requests.size()-1,-1,-1):
		var actor: Node3D = _requests[i].actor.get_ref()
		if not is_instance_valid(actor) or not _eligible_caller(actor):
			# A cancelled call can be reissued if control returns in this pad.
			_station_inside[int(_requests[i].stop)].erase(int(_requests[i].id))
			_requests.remove_at(i)


func _consume_stop(stop: int) -> void:
	# One pickup can board everyone currently waiting on this same platform.
	# A sent request doesn't repeat until a player has actually left and reentered.
	for i in range(_requests.size()-1,-1,-1):
		if int(_requests[i].stop) == stop:
			_requests.remove_at(i)


func queued_stops() -> Array[int]:
	var order: Array[int] = []
	for req: Dictionary in _requests:
		if int(req.stop) not in order:
			order.append(int(req.stop))
	return order


func network_state() -> Array:
	return [_distance, _speed, is_traveling, current_stop, passenger_count]


func apply_network_state(sample: Array) -> void:
	if sample.size() == 5:
		_guest_sample = sample


func _guest_tick(dt:float) -> void:
	if _guest_sample.is_empty():
		return
	var target := clampf(float(_guest_sample[0]),0.0,_len)
	_speed = maxf(0.0,float(_guest_sample[1]))
	is_traveling = bool(_guest_sample[2])
	current_stop = int(_guest_sample[3])
	passenger_count = int(_guest_sample[4])
	var last := _distance
	var catch_up := maxf(3.0,_speed*.17)
	# Normal 20 Hz world snapshots; reduce visual stepping, but snap if a
	# client enters mid-trip rather than dragging a whole cart up the track.
	_distance = target if absf(target-last)>catch_up else move_toward(last,target,dt*maxf(3.0,_speed*1.32))
	if absf(_distance-last)>.00001:
		_pose(0.0 if absf(target-last)>catch_up else _distance-last)
	_contact_tick(dt, _speed, (1.0 if current_stop==0 else -1.0) if is_traveling else 0.0, passenger_count)
	# Only the received continuous pose supplies sound, not a join snap.
	_rail_audio.cart_step(dt,_speed,is_traveling,absf(_distance-last),absf(target-last)>catch_up)


func _physics_process(dt: float) -> void:
	if not is_instance_valid(_cart):
		return
	if not _owned_simulation():
		_guest_tick(dt)
		return
	if _dispatch_enabled:
		# Signals preserve distinct arrival ticks. Also catch a character
		# becoming controlled while already standing inside a platform.
		for i in _station_sensors.size():
			for actor in _station_sensors[i].get_overlapping_bodies():
				_station_enter(actor,i)
		_prune_calls()
	var aboard := _occupants()
	passenger_count = aboard.size()
	if is_traveling:
		_advance(dt, aboard)
		return
	_contact_tick(dt,0.0,0.0,passenger_count)
	_rail_audio.cart_step(dt,0.,false,0.)
	# Let the complete arriving party get off before serving another call.
	if _locked_at_arrival:
		for id in _incoming:
			if _arrival_rider_present(id):
				return
		_locked_at_arrival = false
		_incoming.clear()
	if not aboard.is_empty():
		_empty = 0.0
		_dwell += dt
		if _dwell >= GROUP_SETTLE:
			_consume_stop(current_stop)
			_pickup_stop = -1
			_depart()
		return
	_dwell = 0.0
	if not _requests.is_empty():
		_empty = 0.0
		var first_stop := int(_requests[0].stop)
		if first_stop == current_stop:
			if _pickup_stop != current_stop:
				_pickup_stop = current_stop
				_visit_wait = PICKUP_WINDOW
			_visit_wait -= dt
			if _visit_wait <= 0.0:
				_consume_stop(current_stop)
				_pickup_stop = -1
			return
		_pickup_stop = -1
		_depart(true)
		return
	_pickup_stop = -1
	if current_stop == 1:
		_empty += dt
		if _empty >= RETURN_WAIT:
			_depart()
	else:
		_empty = 0.0


func _depart(fetching := false) -> void:
	is_traveling = true
	_fetching = fetching
	_dwell = 0.0
	_empty = 0.0
	_speed = 0.0


## Build a two-way speed envelope: tight bends and vertical crests keep
## the old lateral-load limit, and both directions brake for the platforms.
func express_profile() -> void:
	var ceiling := DESCENT_SPEED if _len>300.0 else MAX_SPEED
	_limits.resize(_path.size())
	_limits.fill(ceiling)
	for i in range(1,_path.size()-1):
		var a := _path[i]-_path[i-1]
		var b := _path[i+1]-_path[i]
		var bend := (a.normalized()-b.normalized()).length()
		if bend>.001:
			_limits[i] = minf(ceiling,sqrt(3.55*(a.length()+b.length())/bend))
	_limits[0]=0.0
	_limits[-1]=0.0
	for step in [1,-1]:
		for i in range(1,_path.size()) if step==1 else range(_path.size()-2,-1,-1):
			var j:int=i-step
			var max_v:=sqrt(_limits[j]*_limits[j]+1.86*BRAKE*absf(_marks[i]-_marks[j]))
			_limits[i]=minf(_limits[i],max_v)


func _speed_target(direction: float, left: float, express: bool) -> float:
	var brake:=CALL_BRAKE if express else BRAKE
	var top:=CALL_SPEED if express else (DESCENT_SPEED if _len>300.0 else MAX_SPEED)
	var desired:=minf(top,sqrt(2.0*brake*left))
	# Crawl into the last seven metres, regardless of the sampling density.
	# Begin bleeding off speed well ahead of the slow zone.
	desired=minf(desired,sqrt(PLATFORM_SPEED*PLATFORM_SPEED+1.86*brake*maxf(0.0,left-PLATFORM_APPROACH)))
	if not _limits.is_empty():
		_sample(_distance) # _pose also samples either side of the axles.
		var i:=_path_ix if direction>0 else _path_ix+1
		var j:=i+1 if direction>0 else i-1
		var approaching:=sqrt(_limits[j]*_limits[j]+1.86*brake*absf(_marks[j]-_distance))
		var leaving:=sqrt(_limits[i]*_limits[i]+2.0*ACCEL*absf(_marks[i]-_distance))+.4
		desired=minf(desired,minf(approaching,leaving))
	return desired


## Used by the rider's camera only after a real deck contact.
func anime_intensity() -> float:
	return smoothstep(9.5,16.5,_speed) if is_traveling else 0.0


func _advance(dt: float, aboard: Array[CharacterBody3D]) -> void:
	var target := _len if current_stop == 0 else 0.0
	var direction := 1.0 if current_stop == 0 else -1.0
	var left := absf(target - _distance)
	# Fetching is a separate, capped service; carrying a rider takes priority.
	var express := _fetching and aboard.is_empty()
	var brake := CALL_BRAKE if express else BRAKE
	var desired:=_speed_target(direction,left,express)
	_speed = move_toward(_speed, desired, dt * ((CALL_ACCEL if express else ACCEL) if _speed < desired else brake))
	var step := minf(left, _speed*dt)
	_distance += direction * step
	_pose(step * direction)
	_contact_tick(dt,_speed,direction,aboard.size())
	if left - step > 0.0005:
		_rail_audio.cart_step(dt,_speed,true,step)
		return
	_distance = target
	_pose(0.0)
	current_stop = 1 - current_stop
	is_traveling = false
	trips += 1
	if _fetching:
		pickup_trips += 1
	_fetching = false
	_speed = 0.0
	_rail_audio.cart_step(dt,0.,false,step)
	_incoming.clear()
	for p: CharacterBody3D in aboard:
		_incoming.append(p.get_instance_id())
	_locked_at_arrival = not _incoming.is_empty()


func _contact_tick(dt:float,speed:float,direction:float,riders:int) -> void:
	if not is_instance_valid(_wheel_contact):
		return
	if speed > .005 or riders != _last_contact_riders:
		_contact_idle = 0.0
	elif _contact_idle >= .85:
		return
	else:
		_contact_idle += dt
	_last_contact_riders = riders
	_wheel_contact.step(dt,speed,direction,_frame.z,riders,.52)


## Match the deck used for boarding, including on a guest where the
## host sends the rider count but local pets are still simulated here.
func has_rider(pet: Pet) -> bool:
	return pet in _occupants()


## Arrival is latched to the real rider, not just grounded contact.
## A jump over the same cabin is not disembarking; leaving its footprint is.
func _arrival_rider_present(id: int) -> bool:
	var p = instance_from_id(id)
	if not is_instance_valid(p) or not p is Pet or p.puppet or p.fainted or p.roster_dormant:
		return false
	var seat := _cart.to_local(p.global_position)
	return absf(seat.x)<=1.05 and absf(seat.z)<=1.84 and seat.y>=SEAT_Y-.44 and seat.y<=SEAT_Y+5.0


func _occupants() -> Array[CharacterBody3D]:
	var people: Array[CharacterBody3D] = []
	for actor: Node3D in _boarding.get_overlapping_bodies():
		if not actor is CharacterBody3D or not actor.is_in_group("pet"):
			continue
		var p := actor as CharacterBody3D
		if p.get("puppet") == true or p.get("fainted") == true or p.get("frozen") == true:
			continue
		var seat := _cart.to_local(p.global_position)
		# A steep express run can put an arriving rider on the rim.
		# Keep the departure lock until they actually step off.
		var returning := _len>300.0 and (_locked_at_arrival or is_traveling)
		if returning:
			if absf(seat.x)>1.05 or absf(seat.z)>1.84 or absf(seat.y-SEAT_Y)>.44:
				continue
		elif absf(seat.x) > 0.61 or absf(seat.z) > 1.19 or absf(seat.y - SEAT_Y) > 0.18:
			continue
		# A running player beside the cart and someone jumping OVER it are not
		# passengers. A physically settled floor contact is what arms departure.
		if p.is_on_floor():
			people.append(p)
	return people


func _sample(meters: float) -> Vector3:
	var cursor := clampf(meters,0.0,_len)
	var i := _path_ix
	while i > 0 and _marks[i] > cursor:
		i -= 1
	while i < _path.size()-2 and _marks[i+1] < cursor:
		i += 1
	_path_ix = i
	return _path[i].lerp(_path[i+1],clampf((cursor-_marks[i])/(_marks[i+1]-_marks[i]),0.0,1.0))


## True rail height under the level cabin's longitudinal footprint.
## Ceiling and track checks use the same native sampled route as movement.
## No credit to a visual-only offset: the actual physics basin moves together.
func clearance_lift(meters: float, at: Vector3, facing: Vector3) -> float:
	if not _grade_clearance:
		return 0.0
	var reach := BASIN_HALF_LENGTH / maxf(.45, facing.slide(Vector3.UP).length())
	var a := _sample(maxf(0.0, meters - reach))
	var b := _sample(minf(_len, meters + reach))
	return maxf(0.0, maxf(a.y, b.y) - at.y - CHASSIS_CLEARANCE)


func _pose(wheel_delta: float) -> void:
	var at := _sample(_distance)
	var ahead := _sample(minf(_len,_distance+0.44))
	var behind := _sample(maxf(0.0,_distance-0.44))
	var facing := (ahead-behind).normalized()
	# Stay oriented along the track and reverse as a real rail wagon would.
	if facing.length_squared() > 0.01 and absf(facing.y) < 0.96:
		# Keep the exposed track wagon floor level over uneven grades. Pitching
		# the collision floor here can lift a rider off the moving platform.
		var deck_forward := Vector3(facing.x,0.0,facing.z).normalized() if _level_deck else facing
		_frame = Basis.looking_at(deck_forward,Vector3.UP,true).orthonormalized()
	var lift := clearance_lift(_distance, at, facing)
	_cart.transform = Transform3D(_frame,at+Vector3.UP*lift)
	if _cart.is_inside_tree():
		_cart.force_update_transform()
	var run_scale := maxf(.45, facing.slide(Vector3.UP).length())
	for i in _wheels.size():
		var wheel := _wheels[i]
		# Sample the actual rail at each axle. Cabin elevation never lifts
		# wheels off the rails; they move inside articulated visual struts.
		if _level_deck:
			if not _grade_clearance:
				wheel.position.y = 0.31 + wheel.position.z * facing.y
			else:
				var rail := _sample(clampf(_distance + wheel.position.z/run_scale,0.0,_len))
				wheel.position.y = 0.31+rail.y-at.y-lift
				var arm := _lift_struts[i]
				var bottom := wheel.position.y+.1
				var top := .53
				arm.visible = lift>.02 and top-bottom>.04
				arm.position = Vector3(wheel.position.x,(bottom+top)*.5,wheel.position.z)
				arm.scale.y = maxf(.04,top-bottom)
		wheel.rotate_x(wheel_delta / 0.30)


func _wagon() -> void:
	var wood := _surface_material(Color(0.69,0.56,0.39),0.0,0.88)
	wood.albedo_texture = Mats.wood_texture()
	FINISH.wood(wood,0.63)
	var trim := _surface_material(Color(0.14,0.094,0.056),0.0,0.92)
	var iron := _surface_material(Color(0.16,0.21,0.22),0.67,0.48)
	FINISH.rail(iron)
	var gilt := _surface_material(Color(0.66,0.36,0.12),0.54,0.59)
	# The basin clears two 1.1 m actor hulls even on diagonal track; trim
	# and axles/struts/wheels cannot snag a runner.
	_plate(_cart, Vector3(0, SEAT_Y-0.09,0), Vector3(1.79,0.18,3.40), trim, true)
	var lip := .62 if _len>300. else .34
	for side in [-1.0,1.0]:
		var s := float(side)
		_plate(_cart,Vector3(s*.875,.67+lip*.5,0),Vector3(.125,lip,3.41),wood,true)
		_plate(_cart,Vector3(0,.67+lip*.5,s*1.67),Vector3(1.71,lip+.03,.13),wood,true)
		_plate(_cart,Vector3(s*0.875,.68+lip,0),Vector3(0.164,0.085,3.46),iron)
		_plate(_cart,Vector3(0,.70+lip,s*1.67),Vector3(1.80,0.073,0.16),iron)
		for z in [-0.73,0.0,0.73]:
			_plate(_cart,Vector3(s*0.939,0.81,float(z)),Vector3(0.047,0.43,0.105),iron)
			_plate(_cart,Vector3(s*0.969,0.90,float(z)),Vector3(0.019,0.054,0.074),gilt)
		for z in [-0.68,0.68]:
			var wheel := Node3D.new()
			wheel.position = Vector3(s*0.72,0.31,z)
			_cart.add_child(wheel)
			_wheels.append(wheel)
			if _grade_clearance:
				var arm := _plate(_cart, Vector3(wheel.position.x,.46,wheel.position.z),Vector3(.14,1.0,.20),iron)
				arm.visible = false
				_lift_struts.append(arm)
			var flange := _cylinder(wheel,Vector3.ZERO,0.31,0.114,iron)
			flange.rotation.z = PI * 0.5
			var rim := _cylinder(wheel,Vector3(s*0.067,0,0),0.244,0.087,trim)
			rim.rotation.z = PI * 0.5
			var cap := _cylinder(wheel,Vector3(s*0.110,0,0),0.092,0.062,gilt)
			cap.rotation.z = PI * 0.5
			for spoke in 3:
				_plate(wheel,Vector3(s*0.117,0,0),Vector3(0.036,0.416,0.044),iron).rotation.x = PI * float(spoke)/3.0
	_plate(_cart,Vector3(0,0.53,0),Vector3(1.29,0.145,3.49),iron)
	for i in 8:
		var z := (float(i)-3.5)*0.38
		_plate(_cart,Vector3(0,SEAT_Y-0.012,z),Vector3(1.59,0.027,0.365),wood)
	_boarding = Area3D.new()
	_boarding.name = "SettleInsideOreBasin"
	_boarding.monitoring = true
	_boarding.monitorable = false
	_boarding.collision_layer = 0
	_boarding.collision_mask = 0xFFFFFFFF
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.22,0.52,2.36)
	cs.shape = box
	cs.position.y = SEAT_Y+0.24
	_boarding.add_child(cs)
	_cart.add_child(_boarding)


func _station_sign(at: Vector3) -> void:
	if not at.is_finite():
		return
	var tag := Label3D.new()
	tag.text = "ORE CART\nHop in to ride • Hop out at stop"
	tag.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	tag.font_size = 56
	tag.pixel_size = 0.0041
	tag.outline_size = 8
	tag.modulate = Color(0.93,0.82,0.48)
	tag.position = at + Vector3.UP*1.70
	add_child(tag)


static func _surface_material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


static func _plate(parent: Node3D, at: Vector3, size: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	if solid:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		cs.position = at
		parent.add_child(cs)
	return instance


static func _cylinder(parent: Node3D, at: Vector3, radius: float, length_: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length_
	mesh.radial_segments = 12
	mesh.material = mat
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance
