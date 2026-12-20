extends Node3D
## Separate viscous honey: a low spreading puddle when seated, an elastic
## coat and free-falling drops in flight. No collisions or pickups.
const OUTLETS := [Vector3(-.119,.105,.075),Vector3(.126,.107,.102),Vector3(.027,.080,-.035)]
const SPANS := [1.83,2.27,2.41]
const STAGGER := [.24,1.66,.91]
const DETACH_AT := .66
const FALL_TIME := .32
const CLOSE := 7.0
var _drops: Array[Dictionary] = []
var _scan_left := 0.0
var _near := false
var _t := 0.0
var _floor_y := INF
var _spread := 0.0
var _puddle: MeshInstance3D
var _coat: MeshInstance3D
var _thread: MeshInstance3D
var _lift_from := Vector3.ZERO
var _energy := 0.0
var _prior_y := INF
var _settled := false
var _previous_anchor := Vector3.INF
var _lag := Vector3.ZERO
var _lag_velocity := Vector3.ZERO
var _belly: MeshInstance3D
var _sag_index := -1
var _spread_index := -1
var _spoon_index := -1
var _jar_index := -1
var _leg_rig: Skeleton3D
var _leg_left := -1
var _leg_right := -1
var _leg_pose := Vector2.ZERO
var _leg_speed := Vector2.ZERO
var _last_motion_pos := Vector3.INF
var _travel_speed := Vector3.ZERO
var _turn_force := Vector3.ZERO
var _overflow: Array[Dictionary] = []
var _overflow_clock := 0.0
var _spill_count := 0
var _spill_direction := Vector3.ZERO
const CAPE_CLOTH := preload("res://scripts/queen_cape_cloth.gd")
var _cape_cloth = CAPE_CLOTH.new()
const POT_SMOKE := preload("res://scripts/queen_pot_smoke.gd")
var _pot_smoke = null
const JAR_CENTER := Vector3(.042,.400,.339)
var _sag := .82
var _sag_speed := 0.0

func wing_flight_weight() -> float:
	return 1.0-smoothstep(.12,.88,_spread)

func set_seat_floor(y: float) -> void:
	_floor_y = y

static func add_to(model: Node3D) -> Node3D:
	var fx: Node3D = (load("res://scripts/queen_honey_drip.gd") as GDScript).new()
	fx.name = "QueenHoneyDrip"
	model.add_child(fx)
	return fx

func _ready() -> void:
	_cape_cloth.setup(get_parent() as Node3D)
	for candidate: MeshInstance3D in get_parent().find_children("*","MeshInstance3D",true,false):
		var sag := candidate.find_blend_shape_by_name(&"SoftSag")
		var flatten := candidate.find_blend_shape_by_name(&"SeatedSpread")
		if sag>=0 and flatten>=0:
			_belly=candidate
			_sag_index=sag
			_spread_index=flatten
			_spoon_index=candidate.find_blend_shape_by_name(&"SpoonAndGrip")
			_jar_index=candidate.find_blend_shape_by_name(&"JarAndGrip")
			break
	for rig: Skeleton3D in get_parent().find_children("*","Skeleton3D",true,false):
		var left := rig.find_bone(&"LooseLeg.L")
		var right := rig.find_bone(&"LooseLeg.R")
		if left>=0 and right>=0:
			_leg_rig=rig
			_leg_left=left
			_leg_right=right
			break
	if _belly!=null:
		_pot_smoke=POT_SMOKE.new()
		_pot_smoke.name="QueenHoneyWisps"
		add_child(_pot_smoke)
		_pot_smoke.bind(_belly)
		_pot_smoke.set_process(false)
	var surface := SphereMesh.new()
	surface.radial_segments = 10
	surface.rings = 5
	surface.radius = 1.0
	surface.height = 2.0
	var honey := StandardMaterial3D.new()
	honey.albedo_color = Color("#a95612")
	honey.roughness = .19
	honey.metallic_specular = .58
	honey.emission_enabled = true
	honey.emission = Color("#8d410b")
	honey.emission_energy_multiplier = .12
	_puddle = _make_drop(surface,honey)
	_puddle.mesh = _puddle_mesh()
	var wet:=honey.duplicate() as StandardMaterial3D
	wet.albedo_color=Color.WHITE
	wet.vertex_color_use_as_albedo=true
	wet.roughness=.12
	wet.clearcoat_enabled=true
	wet.clearcoat=.6
	wet.clearcoat_roughness=.15
	_puddle.material_override=wet
	_puddle.top_level = true
	_coat = _make_drop(surface,honey)
	_thread = _make_drop(surface,honey)
	_thread.top_level = true
	for i in 8:
		var splash := _make_drop(surface,honey)
		splash.top_level=true
		_overflow.append({"mesh":splash,"age":1.0,"birth":Vector3.ZERO,"velocity":Vector3.ZERO})
	for anchor: Vector3 in OUTLETS:
		var strand := _make_drop(surface,honey)
		var bead := _make_drop(surface,honey)
		bead.top_level = true
		_drops.append({"anchor":anchor,"strand":strand,"bead":bead,"born":Vector3.INF})

## A gently irregular fluid edge, rounded by five radial rings. The puddle
## stays level in world space rather than banking with the Queen.
func _puddle_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array([Vector3(0,1,0)])
	const SEGS := 32
	const RINGS := 6
	for ring in range(1,RINGS+1):
		var r := float(ring)/RINGS
		for seg in SEGS:
			var a := TAU*seg/SEGS
			var edge := 1.0+.135*sin(a*3.0+.6)+.09*cos(a*5.0+.4)+.035*sin(a*8.0)
			points.append(Vector3(cos(a)*r*edge,pow(1.0-r*r,.76),sin(a)*r*edge))
	for p in points:
		st.set_smooth_group(0)
		var radius:=clampf(Vector2(p.x,p.z).length(),0.0,1.0)
		var glint:=.09*sin(p.x*19.0+p.z*11.0)*radius
		st.set_color(Color("#88440b").lerp(Color("#e5a23a"),clampf(pow(radius,1.4)+glint,0.0,1.0)))
		st.add_vertex(p)
	for i in range(1,RINGS+1):
		for seg in SEGS:
			var a := 1+(i-1)*SEGS+seg
			var b := 1+(i-1)*SEGS+(seg+1)%SEGS
			if i == 1:
				for index in [0,a,b]: st.add_index(index)
			else:
				for index in [a-SEGS,a,b,a-SEGS,b,b-SEGS]: st.add_index(index)
	st.generate_normals()
	return st.commit()

# Keep the viscous roots on the same patch of belly the asset morph moves.
func _belly_anchor(p: Vector3) -> Vector3:
	var m := (1.0-smoothstep(.123,.330,p.y))*smoothstep(-.26,-.13,p.z) \
		* (1.0-smoothstep(.222,.36,p.z))*(1.0-smoothstep(.172,.312,absf(p.x)))
	return p+Vector3(p.x*.18,-.202,-.057)*m*_sag

func _deform(dt: float,size: float) -> void:
	var anchor := to_global(_belly_anchor(Vector3(0,.058,.084)))
	var grounded := is_finite(_floor_y)
	var target_lag := Vector3.ZERO
	if not grounded and _previous_anchor.is_finite():
		var step := anchor-_previous_anchor
		if step.length()<size*2.0:
			var wind := global_basis.orthonormalized().inverse()*step/maxf(dt,.001)
			target_lag = Vector3(-wind.x,0,-wind.z).limit_length(1.2)*.16
	_previous_anchor=anchor
	# Small, damped driven spring, independent of the wing animation clock.
	var tick := minf(dt,.033)
	_lag_velocity += (target_lag-_lag)*95.0*tick
	_lag_velocity *= exp(-8.0*tick)
	_lag += _lag_velocity*tick
	var vertical := 0.0 if not is_finite(_prior_y) else (anchor.y-_prior_y)/maxf(dt,.001)
	_prior_y = anchor.y
	_energy = lerpf(_energy,clampf(vertical*.20,-.35,.55),1.0-exp(-8.0*dt))
	_spread = move_toward(_spread,1.0 if grounded else 0.0,dt*(1.75 if grounded else 1.30))
	var pose := smoothstep(0.0,1.0,_spread)
	_sag_speed += ((.81+_energy*.78)*(1.0-pose)-_sag)*62.0*tick
	_sag_speed *= exp(-6.5*tick)
	var max_sag := 1.0
	if grounded or _settled:
		var seat_y := _floor_y if grounded else _lift_from.y-.003
		# Pressure as the belly touches down, not clipping into the floor.
		max_sag = clampf(((global_position.y-seat_y)/size+.007)/.202,0.0,1.0)
	_sag = clampf(_sag+_sag_speed*tick,0.0,max_sag)
	if _belly != null:
		_belly.set_blend_shape_value(_sag_index,_sag)
		_belly.set_blend_shape_value(_spread_index,pose*.83)
	if grounded:
		_lift_from = Vector3(anchor.x,_floor_y+.003,anchor.z)
	_puddle.global_position = _lift_from
	var wobble := sin(_t*12.0)*.025*(1.0-pose)*pose
	_puddle.scale = Vector3(.43*(pose+wobble),.095*pose,.34*(pose-wobble))*size
	_puddle.visible = _near and _spread>.035
	_coat.position = _belly_anchor(Vector3(0,.073,.084))+_lag*.28
	_coat.scale = Vector3(lerpf(.16,.19,pose),.043+maxf(0.0,_energy)*.055,.152)
	_coat.visible = _near and pose<.91
	var use_thread := _near and not grounded and _settled and _spread>.07 and anchor.y>_lift_from.y+.014 and anchor.distance_to(_lift_from)<size*.95
	_thread.visible=use_thread
	if use_thread:
		var end := _lift_from+Vector3.UP*(_puddle.scale.y*.7)
		var axis := anchor-end
		_thread.global_position = (anchor+end)*.5
		_thread.global_basis = Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(.065*pose*size,axis.length()*.54,.060*pose*size))
	if grounded: _settled=true
	elif _spread<=.0: _settled=false

func _make_drop(surface: SphereMesh, honey: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = surface
	instance.material_override = honey
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	instance.visibility_range_end = CLOSE+.8
	instance.visible=false
	add_child(instance)
	return instance

## She lifts the dipper and steadies the pot with the other hand.
## This quiet gesture keeps its own clock, rather than tracking the wingbeat.
func _hand_motion(dt: float) -> void:
	if _belly==null:
		return
	var phase := fposmod(_t+1.65,5.80)
	var gain := lerpf(.79,1.0,_spread) if _near else 0.0
	if _spoon_index>=0:
		var lift := smoothstep(.30,.94,phase)*(1.0-smoothstep(1.41,2.30,phase))
		var value := _belly.get_blend_shape_value(_spoon_index)
		_belly.set_blend_shape_value(_spoon_index,lerpf(value,lift*gain*.86,1.0-exp(-10.0*dt)))
	if _jar_index>=0:
		var brace := smoothstep(.20,.65,phase)*(1.0-smoothstep(1.75,2.61,phase))
		var value := _belly.get_blend_shape_value(_jar_index)
		_belly.set_blend_shape_value(_jar_index,lerpf(value,brace*gain*.82,1.0-exp(-8.0*dt)))

## Drive the feet by softened inertia, with different spring timings so they
## trail the body instead of marching in sync. Seated geometry stays planted.
func _leg_motion(dt: float) -> void:
	if _leg_rig==null:
		return
	var local_force := global_basis.orthonormalized().inverse()*_turn_force
	var air := 1.0-smoothstep(.06,.65,_spread)
	var flight := clampf(_travel_speed.length()/.42,0.0,1.0)
	var kick := clampf(local_force.z*.13,-.42,.53)
	var side := clampf(local_force.x*.09,-.35,.35)
	var target := Vector2(
		.27+flight*.29+kick+side+sin(_t*8.8)*(.14+flight*.29),
		.24+flight*.29+kick-side+sin(_t*8.8+2.35)*(.14+flight*.29))*air
	var tick := minf(.033,dt)
	_leg_speed += (target-_leg_pose)*Vector2(64.0,49.0)*tick
	_leg_speed *= exp(-5.4*tick)
	_leg_pose += _leg_speed*tick
	var tilt := clampf(side*.23,-.08,.08)*air
	_leg_rig.set_bone_pose_rotation(_leg_left,Quaternion(Vector3.RIGHT,clampf(_leg_pose.x*.49,-.18,.40)*air)*Quaternion(Vector3.BACK,tilt))
	_leg_rig.set_bone_pose_rotation(_leg_right,Quaternion(Vector3.RIGHT,clampf(_leg_pose.y*.49,-.18,.40)*air)*Quaternion(Vector3.BACK,tilt*.8))

func _motion_sample(dt: float) -> void:
	var p := global_position
	if not _last_motion_pos.is_finite() or p.distance_to(_last_motion_pos)>1.0:
		_last_motion_pos=p
		_travel_speed=Vector3.ZERO
		_turn_force=Vector3.ZERO
		return
	var inst := (p-_last_motion_pos)/maxf(dt,.001)
	_last_motion_pos=p
	var next := _travel_speed.lerp(inst,1.0-exp(-12.0*dt))
	var acceleration := (next-_travel_speed)/maxf(dt,.001)
	_travel_speed=next
	_turn_force=_turn_force.lerp(acceleration.limit_length(8.0),1.0-exp(-12.0*dt))

## A mostly full pot sheds a small splash over its outside rim on sharp
## horizontal acceleration. Once airborne the droplets do not follow her.
func _jar_overflow(dt: float, size: float) -> void:
	_overflow_clock=maxf(0.0,_overflow_clock-dt)
	var outside := -Vector3(_turn_force.x,0.0,_turn_force.z)
	if _near and _jar_index>=0 and _overflow_clock<=0.0 and outside.length()>1.15 and _spread<.58:
		_spill_direction=outside.normalized()
		var jar := JAR_CENTER
		if _jar_index>=0:
			jar += Vector3(.006,.019,.008)*_belly.get_blend_shape_value(_jar_index)
		var rim := to_global(jar)+_spill_direction*.102*size
		for i in 3:
			var drop := _overflow[(_spill_count*3+i)%_overflow.size()]
			var scatter := _spill_direction.rotated(Vector3.UP,(float(i)-1.0)*.32)
			drop.birth=rim+Vector3.UP*(float(i)*.009*size)
			drop.velocity=scatter*(.36+float(i)*.18)*size + Vector3.UP*(.45+float(i)*.08)*size+_travel_speed*.20
			drop.age=0.0
		_spill_count+=1
		_overflow_clock=.32
	for drop in _overflow:
		drop.age += dt
		var time: float=drop.age
		var dot_mesh := drop.mesh as MeshInstance3D
		dot_mesh.visible=_near and time<.43
		if dot_mesh.visible:
			dot_mesh.global_position=drop.birth+drop.velocity*time+Vector3.DOWN*(1.7*time*time)
			var diameter := (.011+.013*(1.0-time/.43))*size
			dot_mesh.scale=Vector3(diameter,diameter*(1.25+1.4*time),diameter)

func _process(dt: float) -> void:
	_scan_left -= dt
	if _scan_left<=0.0:
		_scan_left=.24
		_near=false
		if is_visible_in_tree():
			for p in get_tree().get_nodes_in_group("pet"):
				if p.get("controlled") and p.visible and p.global_position.distance_squared_to(global_position)<CLOSE*CLOSE:
					_near=true
					break
	_t+=dt
	var size:=maxf(.01,global_basis.y.length())
	_deform(dt,size)
	_hand_motion(dt)
	if _pot_smoke!=null:
		_pot_smoke.step(dt,_near)
	_motion_sample(dt)
	_cape_cloth.step(dt,_travel_speed,_turn_force,_spread,_near)
	_leg_motion(dt)
	_jar_overflow(dt,size)
	for i in _drops.size():
		var trail:=_drops[i]
		var strand:=trail.strand as MeshInstance3D
		var bead:=trail.bead as MeshInstance3D
		var anchor := _belly_anchor(trail.anchor)
		var phase:=fposmod(_t+STAGGER[i],SPANS[i])
		var grow:=smoothstep(.08,DETACH_AT,phase)
		var length:=lerpf(.025,.219+maxf(.0,_energy)*.22,grow)
		strand.visible = _near and _spread<.6 and phase>.08 and phase<DETACH_AT
		bead.visible = _near and _spread<.6 and phase>=DETACH_AT and phase<DETACH_AT+FALL_TIME
		if not bead.visible:
			trail.born=Vector3.INF
		if strand.visible:
			var tip := Vector3.DOWN*length+_lag*grow
			strand.position=anchor+tip*.50
			var width := .021-.012*grow
			strand.basis=Basis(Quaternion(Vector3.UP,-tip.normalized())).scaled_local(Vector3(width,tip.length()*.50,width))
		if bead.visible:
			if not trail.born.is_finite():
				trail.born=to_global(anchor+Vector3.DOWN*(.205+maxf(.0,_energy)*.22)+_lag)
			var fall:=phase-DETACH_AT
			bead.global_position=trail.born+Vector3.DOWN*(fall*.20+fall*fall*2.2)*size
			bead.scale=Vector3(.022,.034+.022*fall/FALL_TIME,.022)*size
