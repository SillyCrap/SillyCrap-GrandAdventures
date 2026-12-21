extends Node3D
## Visual-only rail contact feedback. Existing wheel pivots, cart physics,
## standing deck and seat Area are never transformed by this helper.
const FIRE := Color(1.0,0.50,0.10)
const CORE := Color(1.0,0.91,0.58)
const GRAVITY := Vector3(0.0,-7.1,0.0)

var _wagon: Node3D
var _wheels: Array[Node3D] = []
var _skins: Array[Node3D] = []
var _wheel_pitch: float = 0.31
var _squeeze := PackedFloat32Array()
var _prior_forward := Vector3.ZERO
var _prior_speed := 0.0
var _lateral := 0.0
var _brake := 0.0
var _meter := 0.0
var _positions := PackedVector3Array()
var _velocities := PackedVector3Array()
var _life := PackedFloat32Array()
var _duration := PackedFloat32Array()
var _batch: MultiMesh
var _rng := RandomNumberGenerator.new()
var _seeded := false
var peak_visual_load := 0.0
var emitted_sparks := 0 # useful in native route regression tests

## Call after creating the production cart and its four wheel visuals,
## before normal playback. May be called while the cart is off-tree.
func configure(wagon: Node3D, wheels: Array[Node3D], radius := 0.31, handheld := false) -> Node3D:
	if _wagon != null or not is_instance_valid(wagon):
		return self
	name = "JadeWheelContact"
	_wagon = wagon
	_wheel_pitch = maxf(.08,radius)
	for wheel in wheels:
		if not is_instance_valid(wheel) or wheel.get_parent() != wagon:
			continue
		var visual_meshes: Array[MeshInstance3D] = []
		# Intentionally exclude bodies, shapes, rider anchors, and any
		# non-visual descendants an artist later adds to the wheel.
		for child in wheel.get_children():
			if child is MeshInstance3D:
				visual_meshes.append(child)
		if visual_meshes.is_empty():
			continue
		var sleeve := Node3D.new()
		sleeve.name = "RailLoadSkin"
		wheel.add_child(sleeve)
		for mesh in visual_meshes:
			mesh.reparent(sleeve,false)
		_skins.append(sleeve)
		_wheels.append(wheel)
	_squeeze.resize(_wheels.size())
	wagon.add_child(self)
	if _wheels.is_empty():
		return self
	var budget := 12 if handheld else 20
	_positions.resize(budget)
	_velocities.resize(budget)
	_life.resize(budget)
	_duration.resize(budget)
	var sparks := MultiMeshInstance3D.new()
	sparks.name = "SpentRailSparks"
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch = MultiMesh.new()
	_batch.transform_format = MultiMesh.TRANSFORM_3D
	_batch.use_colors = true
	_batch.mesh = _spark_shape()
	_batch.instance_count = budget
	_batch.visible_instance_count = 0
	# Lifetime and speed are bounded so recently emitted points never
	# outrun this local envelope, even when the cart itself is at top speed.
	_batch.custom_aabb = AABB(Vector3(-3.8,-2.8,-5.3),Vector3(7.6,6.0,10.6))
	sparks.multimesh = _batch
	add_child(sparks)
	return self

## Advance exactly once per movement/idle physics tick; call after the
## production wheel roll and track pose. track_forward is the cart's +Z
## track tangent; travel_sign is ±1 only during movement. cargo_bias can
## add a little load even when there are no passengers.
func step(dt: float, speed: float, travel_sign: float, track_forward: Vector3, riders: int, cargo_bias := 0.0) -> void:
	if _batch == null or not is_inside_tree() or dt <= 0.0:
		return
	var tick := minf(dt,.05)
	var v := maxf(speed,0.0)
	var moving := v > .54 and absf(travel_sign) > .1
	var forward := track_forward.slide(Vector3.UP).normalized()*signf(travel_sign)
	if forward.length_squared() < .1:
		moving = false
	if not _seeded:
		_rng.seed = hash(Vector2i(roundi(global_position.x*13.0),roundi(global_position.z*17.0))) ^ 83417
		_seeded = true
	var signed_accel := (v-_prior_speed) / maxf(dt,.008)
	# Ignore startup/reparent jumps. A real tangent change is local lateral
	# load; its sign selects the outer wheel, including on the return trip.
	var lateral_target := 0.0
	if moving and _prior_forward.length_squared()>.1 and _prior_forward.dot(forward)>.84:
		lateral_target = clampf((forward-_prior_forward).dot(_wagon.global_basis.x.normalized())*v/maxf(dt,.008)/6.2,-1.0,1.0)
	_lateral = lerpf(_lateral,lateral_target,1.0-exp(-tick*15.0))
	var wanted_brake := clampf(-signed_accel/5.1,0.0,1.0)*smoothstep(.52,2.4,v) if moving else 0.0
	_brake = lerpf(_brake,wanted_brake,1.0-exp(-tick*11.0))
	var load := clampf(float(riders)*.35+cargo_bias,0.0,1.2)
	var hauling := load*smoothstep(1.5,5.7,v)
	var pull := smoothstep(0.75,3.8,signed_accel)*load if moving else 0.0
	_prior_speed = v
	_prior_forward = forward if moving else Vector3.ZERO
	for i in _wheels.size():
		var wheel := _wheels[i]
		var outer := maxf(0.,-signf(wheel.position.x)*_lateral)
		var lead := travel_sign*signf(wheel.position.z)
		var nose_load := _brake*(.45+.55*maxf(0.0,lead))
		var pull_load := pull*(.48+.52*maxf(0.0,-lead))
		var target := clampf(.23*load+.23*hauling+.23*outer+.37*nose_load+.19*pull_load,0.0,1.0)
		if not moving:
			target = .15*load
		_squeeze[i] = lerpf(_squeeze[i],target,1.0-exp(-tick*13.5))
		_deform(i)
	var rush := smoothstep(10.0,17.0,v) * clampf(float(riders)*.55,0.0,1.0)
	var demand := clampf((rush*.36+_brake*.84 + absf(_lateral)*.95 + hauling*.235 + pull*.105)*smoothstep(1.28,3.3,v),0.0,1.0)
	_meter = minf(1.75,_meter+tick*pow(demand,1.30)*15.0) if moving and demand>.10 else 0.0
	if moving and _meter>=1.0:
		_meter-=1.0
		var w := _select_wheel(travel_sign)
		if w >= 0:
			_spawn(w,forward,demand)
			if (absf(_lateral)>.6 or _brake>.68) and _rng.randf()<.54:
				_spawn(w,forward,demand)
	_update_sparks(tick)

func _deform(i: int) -> void:
	var wheel := _wheels[i]
	var sleeve := _skins[i]
	var compression := _squeeze[i]
	peak_visual_load = maxf(peak_visual_load,compression)
	# Rotate first (as always); squash in wagon/rail up-space rather
	# than scaling a spinning axis and introducing a wobbling tread.
	var turn := wheel.basis.orthonormalized()
	var amount := .135*compression
	var squash := Basis.from_scale(Vector3(1.0+.042*compression,1.0-amount,1.0+.036*compression))
	sleeve.basis = turn.transposed()*squash*turn
	# Shrink from the existing bottom point, not from the axle center, so
	# the contact patch remains exactly on the original rail plane.
	sleeve.position = turn.transposed()*Vector3.DOWN*(_wheel_pitch*amount)

func _select_wheel(travel_sign: float) -> int:
	var best := -INF
	var at := -1
	for i in _wheels.size():
		var p := _wheels[i].position
		var placement := _rng.randf()*.42 - signf(p.x)*_lateral*.89
		placement += signf(p.z)*travel_sign*_brake*.32
		if placement>best:
			best=placement
			at=i
	return at

func _spawn(index: int, direction: Vector3, demand: float) -> void:
	var spot := -1
	for i in _life.size():
		if _life[i]<=0.0:
			spot=i
			break
	if spot<0:
		return
	var wheel := _wheels[index]
	var up := _wagon.global_basis.y.normalized()
	var side := _wagon.global_basis.x.normalized()*signf(wheel.position.x)
	_positions[spot] = wheel.global_position-up*(_wheel_pitch-.035)+side*.045-direction*.09
	_velocities[spot] = direction*_rng.randf_range(-1.95,-.24) + side*_rng.randf_range(.45,1.37) + up*_rng.randf_range(.43,1.72)
	_duration[spot] = _rng.randf_range(.15,.26)*lerpf(.80,1.0,clampf(demand,0.0,1.0))
	_life[spot] = _duration[spot]
	emitted_sparks += 1

func _update_sparks(dt: float) -> void:
	var index := 0
	for i in _life.size():
		if _life[i]<=0.0:
			continue
		var alive := float(_life[i])/_duration[i]
		var v := _velocities[i]
		var end := to_local(_positions[i])
		var axis := (to_local(_positions[i]+v)-end).normalized()
		if axis.length_squared()>.5:
			var up := Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT
			var streak := Basis.looking_at(axis,up,true)
			var width := lerpf(.013,.034,alive)
			var long := lerpf(.072,.265,alive)*clampf(v.length()*.59,.65,1.24)
			_batch.set_instance_transform(index,Transform3D(streak.scaled_local(Vector3(width,width,long)),end))
			_batch.set_instance_color(index,FIRE.lerp(CORE,smoothstep(.40,.82,alive))*lerpf(.38,1.0,alive))
			index+=1
		_positions[i] += v*dt
		_velocities[i] += GRAVITY*dt
		_life[i] -= dt
	_batch.visible_instance_count=index

static func _spark_shape() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := StandardMaterial3D.new()
	finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.vertex_color_use_as_albedo=true
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(finish)
	# Crossed triangles are visible in both player views without materials
	# using billboard direction, global camera state, or additive overdraw.
	for p:Vector3 in [Vector3(-1,0,-.37),Vector3(1,0,-.37),Vector3(0,0,.63),
		Vector3(0,-1,-.37),Vector3(0,1,-.37),Vector3(0,0,.63)]:
		st.set_color(Color.WHITE)
		st.add_vertex(p)
	st.generate_normals()
	return st.commit()
