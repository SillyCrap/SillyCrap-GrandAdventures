extends Node3D
## Local cooperative world pilot. No global keyboard events, routes, save
## flags, or references to the current river/water scene.
const WATER := preload("meltwater_solver.gd")
const CHANNEL := preload("channel_visual.gd")
const DISPLACED := preload("displaced_stone.gd")
const DRIFT_ICE := preload("drifting_ice.gd")
const BANK_ART := preload("res://scripts/glacier_asset_banks.gd")
const HOST_GROUP := &"stiffles_graphics_host"
const PORTAL_Y := 2.10
const GATE_TRAVEL := 2.10
const FLOAT_POINTS := [
	Vector3(-.133,-.027,-.083), Vector3(-.133,-.027,.083),
	Vector3(.133,-.027,-.083), Vector3(.133,-.027,.083),
]
const WAKE_RADIUS := 29.0
const LEAVE_RADIUS := 35.0
var model := WATER.new()
var stream: Node3D
var drops: Node3D
var ice: Node3D
var gate_body: AnimatableBody3D
var wooden_float: RigidBody3D
var gate_handle: Node3D
var drop_handle: Node3D
var inlet_water: MeshInstance3D
var outlet_water: MeshInstance3D
var runoff_sheet: MeshInstance3D
var runoff_finish: StandardMaterial3D
var gate_text: Label3D
var drop_text: Label3D
var seated := false
var running := false
var gate_is_open := false
var gate_commands := 0
var drop_commands := 0
var reset_commands := 0
var last_local_slot := -1
var _scan := 0.0
var _heat := 0.0
var _seen: Dictionary = {}
var _host: Node
var _gate_at := Vector3(.51,0,2.00)
var _drop_at := Vector3(2.74,0,2.00)
var _landing_height := .90
var _tailrace_end := Vector3(6.45,0.04,0)
var _signs: Node3D
var _terrain: Node
var _wood: StandardMaterial3D
var _iron: StandardMaterial3D
var _rough: StandardMaterial3D


func configure(place: Vector3, flow_direction: Vector3, width_factor: float,
		controls_y: float, control_side: float = 1.0, source_terrain: Node = null) -> Node3D:
	name="GlacierMeltwaterSluice"
	position=place
	rotation.y=atan2(-flow_direction.z,flow_direction.x)
	model.resize_run(width_factor)
	_terrain=source_terrain
	_landing_height=controls_y
	_gate_at=Vector3(model.cell_span*.50,controls_y,control_side*1.70)
	# The rock-release handle sits on the surveyed trail-side lead-in,
	# not across the sluice or past an older rail.
	_drop_at=Basis(Vector3.UP,rotation.y).inverse()*(Vector3(73.13,24.51,-2.66)-position)
	_tailrace_end=Vector3(5.5*model.cell_span+.63,.035,0.0)
	return self


func _ready() -> void:
	_wood=_material("#8e633e",.82)
	_wood.albedo_texture=preload("res://assets/textures/painted/timber.png")
	_wood.uv1_triplanar=true
	_wood.uv1_scale=Vector3(.84,.84,.84)
	_wood.normal_enabled=true
	_wood.normal_texture=preload("res://assets/textures/painted/timber_n.png")
	_wood.normal_scale=.52
	_iron=_material("#3d474e",.85)
	_rough=_material("#5a686e",.91)
	# Keep the surveyed natural approach as the only walking surface.
	# Each lever marker is visual; the channel collision is off the path.
	_signs=Node3D.new()
	add_child(_signs)
	for point in [_gate_at,_drop_at]:
		_box(_signs,point+Vector3(0,.47,0),Vector3(.15,.94,.15),_iron)
		_box(_signs,point+Vector3(.11,.92,0),Vector3(.27,.075,.09),_wood)
	gate_text=_label(_gate_at+Vector3(0,1.26,0),"OPEN GATE · G / B")
	drop_text=_label(_drop_at+Vector3(0,1.26,0),"DROP STONE · G / B")
	gate_text.hide()
	drop_text.hide()


func deck_center() -> Vector3:
	return to_global((_gate_at+_drop_at)*.5)


func gate_operating_point() -> Vector3:
	return to_global(_gate_at)


func drop_operating_point() -> Vector3:
	return to_global(_drop_at)


func _start_race() -> void:
	seated=true
	var span:float=model.cell_span
	var gx:=span*.50
	for i in WATER.N:
		var x:=i*span
		var y:float=WATER.BEDS[i]
		_static_box(Vector3(x,y-.21,0),Vector3(span,.42,2.03))
		if i in [0,2,5]:
			_support_column(Vector3(x,y-.14,.70),Vector2(.23,.24))
			_support_column(Vector3(x,y-.14,-.64),Vector2(.23,.24))
		for s:float in [-1.,1.]:
			var wall_height:=1.58 if i==0 else .70
			_static_box(Vector3(x,y+wall_height*.36,s*1.12),Vector3(span,wall_height,.23))
	stream=CHANNEL.new()
	stream.scale.x=model.span_scale
	stream.bank_inner_extent=1.40
	stream.bank_outer_extent=1.73
	if OS.has_feature("mobile") or bool(_host.get("force_mobile_budget")):
		stream.update_period=1.0/12.0
	add_child(stream)
	stream.build()
	if BANK_ART.race(stream,span/model.span_scale):
		stream.get_node("WeatheredBankStones").hide()
	if OS.has_feature("mobile") or bool(_host.get("force_mobile_budget")):
		stream.bed_mat.set_shader_parameter("caustic_strength",.24)
	drops=DISPLACED.new()
	add_child(drops)
	ice=DRIFT_ICE.new()
	add_child(ice)
	_static_box(Vector3(-span*.56,1.51,0),Vector3(.18,1.34,2.18),BANK_ART.finish())
	_static_box(Vector3(5.53*span,.26,0),Vector3(.15,.62,2.18),BANK_ART.finish())
	_box(self,Vector3(-span*.45,2.55,0),Vector3(.48,.29,.50),BANK_ART.finish())
	_box(self,_tailrace_end,Vector3(.62,.31,.61),BANK_ART.finish())
	var water:=_material("#80aabd",.31)
	inlet_water=_box(self,Vector3(-span*.37,2.43,0),Vector3(.16,.43,.24),water)
	outlet_water=_box(self,_tailrace_end+Vector3(.21,-.09,0),Vector3(.18,.24,.23),water)
	_make_outfall()
	gate_body=AnimatableBody3D.new()
	gate_body.name="MeltwaterGate"
	gate_body.position=Vector3(gx,PORTAL_Y,0)
	_shape(gate_body,Vector3(.19,1.89,2.05))
	for i in 7:
		_box(gate_body,Vector3(0,0,(i-3)*.29),Vector3(.22,1.89,.273),_wood)
	for y:float in [-.50,.51]:
		_box(gate_body,Vector3(.12,y,0),Vector3(.088,.13,2.08),_iron)
	add_child(gate_body)
	for side: float in [-1.,1.]:
		_box(self,Vector3(gx,2.61,side*1.17),Vector3(.25,2.91,.24),_iron)
	_box(self,Vector3(gx,4.04,0),Vector3(.34,.23,2.57),_wood)
	wooden_float=RigidBody3D.new()
	wooden_float.name="MeltwaterFloat"
	wooden_float.mass=.24
	wooden_float.can_sleep=false
	wooden_float.linear_damp=.25
	wooden_float.angular_damp=2.10
	wooden_float.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	wooden_float.center_of_mass=Vector3(0,-.018,0)
	wooden_float.continuous_cd=true
	wooden_float.position=Vector3(-.10,model.head(0)+.07,-.09)
	_shape(wooden_float,Vector3(.32,.065,.23))
	for i in 3:
		_box(wooden_float,Vector3(0,0,(i-1)*.076),Vector3(.34,.065,.069),_wood)
	for x:float in [-.128,.128]:
		_box(wooden_float,Vector3(x,.038,0),Vector3(.036,.016,.235),_iron)
	add_child(wooden_float)


func _physics_process(dt: float) -> void:
	_heat = maxf(0.0,_heat-dt)
	_scan-=dt
	if _scan<=0.0:
		_scan=.20
		if not is_instance_valid(_host):
			_host=get_tree().get_first_node_in_group(HOST_GROUP)
		_nearby()
	if not running:
		return
	_controls()
	model.gate=move_toward(model.gate,1.0 if gate_is_open else 0.0,dt*1.75)
	gate_body.position.y=PORTAL_Y+model.gate*GATE_TRAVEL
	drops.tick(model,stream,dt)
	model.advance(dt)
	_buoy_float()
	ice.tick(model,dt)
	var source_y:=minf(2.49,model.head(0))
	inlet_water.position.y=(2.49+source_y)*.5
	inlet_water.scale.y=maxf(.01,(2.49-source_y)/.43)
	inlet_water.visible=model.inlet_now>0.0 and source_y<2.47
	outlet_water.visible=model.volume[WATER.N-1]>.015
	if is_instance_valid(runoff_sheet):
		runoff_sheet.visible=outlet_water.visible
		var tint:=Color("#78b8cd")
		tint.a=clampf((model.volume[WATER.N-1]/model.surface_area)*3.2,.18,.78)
		runoff_finish.albedo_color=tint
	stream.update(model,dt)


func _nearby() -> void:
	var distance_sq:=INF
	if is_instance_valid(_host) and _host.is_playing():
		for seat in _host.players:
			var pet = seat.pet
			if is_instance_valid(pet):
				distance_sq=minf(distance_sq,pet.global_position.distance_squared_to(global_position))
	var limit := LEAVE_RADIUS if running else WAKE_RADIUS
	var hot:=distance_sq<limit*limit
	if hot and not seated:
		_start_race()
	if hot!=running and seated:
		wooden_float.freeze=not hot
		if is_instance_valid(drops.stone):
			drops.stone.freeze=not hot
		if not hot:ice.pause()
		stream.visible=hot
		gate_text.visible=hot
		drop_text.visible=hot
	running=hot


func _controls() -> void:
	if not is_instance_valid(_host) or not _host.is_playing(): return
	for seat in _host.players:
		var pet = seat.pet
		if not is_instance_valid(pet) or not pet.controlled or pet.frozen or pet.menu_input_blocked or not pet.is_on_floor():
			continue
		if pet.power_t-pet.last_interact_t>.14:
			continue
		var id: int=pet.get_instance_id()
		if _seen.get(id,-INF)==pet.last_interact_t:
			continue
		_seen[id]=pet.last_interact_t
		if _heat>0.0:
			continue
		var here:=to_local(pet.global_position)
		var a:=Vector2(here.x-_gate_at.x,here.z-_gate_at.z).length_squared()
		var b:=Vector2(here.x-_drop_at.x,here.z-_drop_at.z).length_squared()
		if a<1.38 and a<b and absf(here.y-_gate_at.y)<.92:
			gate_is_open=not gate_is_open
			gate_commands+=1
			last_local_slot=seat.slot
			_heat=.48
			gate_text.text="CLOSE GATE · G / B" if gate_is_open else "OPEN GATE · G / B"
		elif b<1.10 and absf(here.y-_drop_at.y)<.92:
			if is_instance_valid(drops.stone):
				drops.reset(model)
				reset_commands+=1
				last_local_slot=seat.slot
				_heat=.48
				drop_text.text="DROP STONE · G / B"
			elif drops.drop(model):
				drop_commands+=1
				last_local_slot=seat.slot
				_heat=.48
				drop_text.text="CLEAR STONE · G / B"


func _buoy_float() -> void:
	var world_basis:=global_basis.orthonormalized()
	var xf:=wooden_float.global_transform
	for point:Vector3 in FLOAT_POINTS:
		var world_point:=xf*point
		var at:=to_local(world_point)
		if absf(at.z)>=WATER.WIDTH*.5:continue
		var fluid:Vector3=model.sample(at.x)
		if fluid.y<.016:continue
		var fraction:=clampf((fluid.x-at.y+.006)/.065,0.0,1.0)
		if fraction<=0.0:continue
		var arm:=world_point-xf.origin
		var v:=world_basis.inverse()*(wooden_float.linear_velocity+wooden_float.angular_velocity.cross(arm))
		var lift:=maxf(0.0,2.4-v.y*1.08)*fraction
		var drag:=(Vector3(fluid.z,0,0)-Vector3(v.x,0,v.z))*fraction*2.4
		wooden_float.apply_force(world_basis*(drag+Vector3(0,lift,0)),arm)


func _make_outfall() -> void:
	if not is_instance_valid(_terrain):return
	var start:=to_global(_tailrace_end+Vector3(.26,-.05,0.0))
	var receiver:=Vector3(78.60,19.36,4.38)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STATIONS:=15
	var h:=start.y
	for i in STATIONS+1:
		var t:=float(i)/STATIONS
		var p:=start.lerp(receiver,t)
		p.x+=.43*sin(PI*t)
		if i>0:
			var ground:float=_terrain.ground_y(p.x,p.z)+.05
			# Visible discharge drapes down the existing slope. It is an
			# outfall effect from the metered drain, not a second water sim.
			var candidate:=maxf(receiver.y,maxf(ground,p.y-.39*sin(PI*t)))
			h=minf(h,candidate)
		p.y=h
		var width:=lerpf(.17,.28,t)
		st.add_vertex(to_local(p+Vector3(-width,0,0)))
		st.add_vertex(to_local(p+Vector3(width,0,0)))
	for i in STATIONS:
		var k:=i*2
		st.add_index(k);st.add_index(k+2);st.add_index(k+1)
		st.add_index(k+1);st.add_index(k+2);st.add_index(k+3)
	st.generate_normals()
	runoff_finish=_material("#78b8cd",.29)
	runoff_finish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	runoff_finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	runoff_sheet=MeshInstance3D.new()
	runoff_sheet.name="MeteredOutfallToChasmCatchpool"
	runoff_sheet.mesh=st.commit()
	runoff_sheet.material_override=runoff_finish
	runoff_sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	runoff_sheet.hide()
	add_child(runoff_sheet)


func _support_column(top: Vector3, size: Vector2) -> void:
	if not is_instance_valid(_terrain): return
	var at:=to_global(top)
	var ground:float=_terrain.ground_y(at.x,at.z)
	var height:=clampf(at.y-ground+.09,.07,2.65)
	_box(self,top-Vector3.UP*height*.5,Vector3(size.x,height,size.y),BANK_ART.finish())


func _material(hex: String, roughness: float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=roughness
	return m


func _shape(body: CollisionObject3D, size: Vector3) -> void:
	var solid:=BoxShape3D.new()
	solid.size=size
	var c:=CollisionShape3D.new()
	c.shape=solid
	body.add_child(c)


func _static_box(at: Vector3,size: Vector3,finish: Material = null) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.position=at
	_shape(body,size)
	if finish!=null:_box(body,Vector3.ZERO,size,finish)
	add_child(body)
	return body


func _box(parent: Node3D,at: Vector3,size: Vector3,finish: Material) -> MeshInstance3D:
	var model_node:=MeshInstance3D.new()
	var chunk:=BoxMesh.new()
	chunk.size=size
	chunk.material=finish
	model_node.mesh=chunk
	model_node.position=at
	parent.add_child(model_node)
	return model_node


func _label(at: Vector3, words: String) -> Label3D:
	var sign:=Label3D.new()
	sign.position=at
	sign.text=words
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size=32
	sign.pixel_size=.006
	sign.outline_size=6
	_signs.add_child(sign)
	return sign
