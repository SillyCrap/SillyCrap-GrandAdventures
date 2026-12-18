extends Node3D
## Bidirectional rail shuttle. Route points are world-space track-top coordinates.
## An actual moving floor keeps actors aboard via native platform velocity, with
## normal movement, jumping, camera, weather and other world systems untouched.

const FINISH := preload("res://scripts/jade_worksite_finishes.gd")
const SEAT_Y := 0.68
const MAX_SPEED := 8.0
const ACCEL := 3.8
const BRAKE := 5.0
const GROUP_SETTLE := 0.58
const RETURN_WAIT := 14.0

var current_stop := 0
var is_traveling := false
var trips := 0
var passenger_count := 0

var _path := PackedVector3Array()
var _marks := PackedFloat32Array()
var _len := 0.0
var _distance := 0.0
var _speed := 0.0
var _dwell := 0.0
var _empty := 0.0
var _locked_at_arrival := false
var _incoming: Array[int] = []
var _cart: AnimatableBody3D
var _boarding: Area3D
var _wheels: Array[Node3D] = []
var _path_ix := 0
var _frame := Basis.IDENTITY
var _level_deck := false


func build(route: PackedVector3Array, station_a: Vector3 = Vector3.INF, station_b: Vector3 = Vector3.INF, level_deck: bool = false) -> Node3D:
	name = "JadeShuttleCart"
	top_level = true
	process_physics_priority = -45
	_level_deck = level_deck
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
	_station_sign(station_a, 0)
	_station_sign(station_b, 1)
	_pose(0.0)
	return self


func _physics_process(dt: float) -> void:
	if not is_instance_valid(_cart):
		return
	var aboard := _occupants()
	passenger_count = aboard.size()
	if is_traveling:
		_advance(dt, aboard)
		return
	# Let the complete arriving party get off. A cart never leaves again with an
	# unready rider because the second character was still lining up a hop.
	if _locked_at_arrival:
		var leaving := false
		for p: CharacterBody3D in aboard:
			if p.get_instance_id() in _incoming:
				leaving = true
				break
		if leaving:
			return
		_locked_at_arrival = false
		_incoming.clear()
	if not aboard.is_empty():
		_empty = 0.0
		_dwell += dt
		if _dwell >= GROUP_SETTLE:
			_depart()
	elif current_stop == 1:
		_dwell = 0.0
		_empty += dt
		if _empty >= RETURN_WAIT:
			_depart()
	else:
		_dwell = 0.0


func _depart() -> void:
	is_traveling = true
	_dwell = 0.0
	_empty = 0.0
	_speed = 0.0


func _advance(dt: float, aboard: Array[CharacterBody3D]) -> void:
	var target := _len if current_stop == 0 else 0.0
	var direction := 1.0 if current_stop == 0 else -1.0
	var left := absf(target - _distance)
	var desired := minf(MAX_SPEED, sqrt(2.0 * BRAKE * left))
	_speed = move_toward(_speed, desired, dt * (ACCEL if _speed < desired else BRAKE))
	var step := minf(left, _speed*dt)
	_distance += direction * step
	_pose(step * direction)
	if left - step > 0.0005:
		return
	_distance = target
	_pose(0.0)
	current_stop = 1 - current_stop
	is_traveling = false
	trips += 1
	_incoming.clear()
	for p: CharacterBody3D in aboard:
		_incoming.append(p.get_instance_id())
	_locked_at_arrival = not _incoming.is_empty()


func _occupants() -> Array[CharacterBody3D]:
	var people: Array[CharacterBody3D] = []
	for actor: Node3D in _boarding.get_overlapping_bodies():
		if not actor is CharacterBody3D or not actor.is_in_group("pet"):
			continue
		var p := actor as CharacterBody3D
		if p.get("puppet") == true or p.get("fainted") == true or p.get("frozen") == true:
			continue
		var seat := _cart.to_local(p.global_position)
		if absf(seat.x) > 0.61 or absf(seat.z) > 1.19 or absf(seat.y - SEAT_Y) > 0.18:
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
	_cart.transform = Transform3D(_frame,at)
	if _cart.is_inside_tree():
		_cart.force_update_transform()
	for wheel in _wheels:
		# Axle heights follow the rails without tilting the standing deck.
		if _level_deck:
			wheel.position.y = 0.31 + wheel.position.z * facing.y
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
	for side in [-1.0,1.0]:
		var s := float(side)
		_plate(_cart,Vector3(s*0.875,0.84,0),Vector3(0.125,0.34,3.41),wood,true)
		_plate(_cart,Vector3(0,0.85,s*1.67),Vector3(1.71,0.37,0.13),wood,true)
		_plate(_cart,Vector3(s*0.875,1.02,0),Vector3(0.164,0.085,3.46),iron)
		_plate(_cart,Vector3(0,1.04,s*1.67),Vector3(1.80,0.073,0.16),iron)
		for z in [-0.73,0.0,0.73]:
			_plate(_cart,Vector3(s*0.939,0.81,float(z)),Vector3(0.047,0.43,0.105),iron)
			_plate(_cart,Vector3(s*0.969,0.90,float(z)),Vector3(0.019,0.054,0.074),gilt)
		for z in [-0.68,0.68]:
			var wheel := Node3D.new()
			wheel.position = Vector3(s*0.72,0.31,z)
			_cart.add_child(wheel)
			_wheels.append(wheel)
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


func _station_sign(at: Vector3, index: int) -> void:
	if not at.is_finite():
		return
	var tag := Label3D.new()
	tag.text = "ORE CART\nHop inside to ride" if index == 0 else "ORE CART\nHop out onto the siding"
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
