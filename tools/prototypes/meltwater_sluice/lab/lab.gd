extends Node3D
## Interactive isolated pilot. No shared world terrain, saves or navigation.
const Water := preload("res://meltwater_solver.gd")
const GATE_X := Water.DX * 0.5
const GATE_CLOSED_Y := 2.10
const GATE_TRAVEL := 2.10
var model := Water.new()
var gate_is_open := false
var gate_body: AnimatableBody3D
var wood: RigidBody3D
var pools: Array[MeshInstance3D] = []
var spills: Array[MeshInstance3D] = []
var inlet: MeshInstance3D
var outlet: MeshInstance3D
var hud: Label
var last_force := Vector3.ZERO
var water_mat: StandardMaterial3D
var foam_mat: StandardMaterial3D


func _ready() -> void:
	var stone := _mat("5d6d75",.84)
	var bed := _mat("454f58",.91)
	var wood_mat := _mat("ce8d4c",.77)
	var trim := _mat("313f48",.83)
	water_mat = _mat("218ec1",.24)
	water_mat.metallic = .25
	foam_mat = _mat("91d7ed",.26)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("253349")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("bed8f0")
	env.environment.ambient_light_energy = .76
	add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50,-20,0)
	light.light_energy = 1.40
	add_child(light)
	_solid(Vector3(5.5,-.63,0),Vector3(17,.58,9),trim)
	for i in Water.N:
		var x := float(i)*Water.DX
		var y: float = Water.BEDS[i]
		_solid(Vector3(x,y-.27,0),Vector3(Water.DX,.54,2.03),bed)
		for s in [-1.,1.]:
			var wall_height := 1.60 if i==0 else .76
			_solid(Vector3(x,y+wall_height*.36,s*1.12),Vector3(Water.DX,wall_height,.23),stone)
			_box(self,Vector3(x,y+wall_height*.86,s*1.12),Vector3(Water.DX-.025,.09,.285),trim)
		var sheet := _box(self,Vector3(x,y,0),Vector3(Water.DX-.012,.045,1.986),water_mat)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pools.append(sheet)
		if i<Water.N-1:
			spills.append(_box(self,Vector3(x+Water.DX*.5,y,0),Vector3(.041,1.,1.94),foam_mat))
	_solid(Vector3(-1.23,1.66,0),Vector3(.24,1.23,2.19),stone)
	_solid(Vector3(12.21,.21,0),Vector3(.20,.57,2.22),stone)
	_box(self,Vector3(-1.18,2.64,0),Vector3(.66,.52,.58),trim)
	_box(self,Vector3(12.17,-.19,0),Vector3(.61,.36,.68),trim)
	inlet = _box(self,Vector3(-.87,2.38,0),Vector3(.20,1.,.28),foam_mat)
	outlet = _box(self,Vector3(12.35,.0,0),Vector3(.14,.43,.23),foam_mat)
	_setup_gate(wood_mat, trim)
	_setup_float(wood_mat, trim)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.4
	add_child(camera)
	camera.position = Vector3(11.6,10.2,12.7)
	camera.look_at(Vector3(5.45,.96,0),Vector3.UP)
	camera.make_current()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud = Label.new()
	hud.position = Vector2(24,24)
	hud.add_theme_font_size_override("font_size", 22)
	overlay.add_child(hud)
	_draw_water()


func _mat(hex: String, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	return m


func _box(parent: Node3D, p: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	node.mesh = mesh
	node.position = p
	parent.add_child(node)
	return node


func _solid(p: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = p
	_shape(body,size)
	_box(body,Vector3.ZERO,size,material)
	add_child(body)


func _shape(body: CollisionObject3D, size: Vector3) -> void:
	var ice := BoxShape3D.new()
	ice.size = size
	var c := CollisionShape3D.new()
	c.shape = ice
	body.add_child(c)


func _setup_gate(wood_mat: Material, trim: Material) -> void:
	gate_body = AnimatableBody3D.new()
	gate_body.name = "WorkingSluiceGate"
	gate_body.position = Vector3(GATE_X,GATE_CLOSED_Y,0)
	_shape(gate_body,Vector3(.20,1.89,2.05))
	for i in 7:
		_box(gate_body,Vector3(0,0,(i-3)*.29),Vector3(.23,1.89,.277),wood_mat)
	for y: float in [-.50,.52]:
		_box(gate_body,Vector3(.136,y,0),Vector3(.096,.14,2.09),trim)
	add_child(gate_body)
	gate_body.input_event.connect(_gate_click)
	for s: float in [-1.,1.]:
		_box(self,Vector3(GATE_X,2.52,s*1.17),Vector3(.3,2.9,.29),trim)
	_box(self,Vector3(GATE_X,3.90,0),Vector3(.41,.26,2.63),wood_mat)


func _setup_float(wood_mat: Material, trim: Material) -> void:
	wood = RigidBody3D.new()
	wood.mass = .54
	wood.can_sleep = false
	wood.linear_damp = .25
	wood.angular_damp = 2.5
	wood.axis_lock_linear_z = true
	wood.axis_lock_angular_x = true
	wood.axis_lock_angular_z = true
	wood.position = Vector3(-.15,model.head(0)+.07,.02)
	_shape(wood,Vector3(.47,.16,.30))
	for i in 3:
		_box(wood,Vector3(0,0,(i-1)*.10),Vector3(.50,.16,.093),wood_mat)
	for x: float in [-.14,.14]:
		_box(wood,Vector3(x,.083,0),Vector3(.046,.019,.31),trim)
	add_child(wood)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		toggle_gate()


func _gate_click(_cam: Node, event: InputEvent, _at: Vector3, _normal: Vector3, _shape_id: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		toggle_gate()


func toggle_gate() -> void:
	gate_is_open = not gate_is_open


func _physics_process(dt: float) -> void:
	model.gate = move_toward(model.gate,1.0 if gate_is_open else 0.0,dt*1.75)
	gate_body.position.y = GATE_CLOSED_Y+model.gate*GATE_TRAVEL
	model.advance(dt)
	var p := wood.global_position
	var wet := model.sample(p.x)
	last_force = Vector3.ZERO
	if wet.y > 0.035:
		var fraction := clampf((wet.x-(p.y-.08))/.16,0.0,1.0)
		var v := wood.linear_velocity
		last_force = Vector3((wet.z-v.x)*fraction*5.2,maxf(0.0,(10.0-v.y*3.4)*fraction),0.0)
		wood.apply_central_force(last_force)
	_draw_water()


func _draw_water() -> void:
	for i in pools.size():
		var depth := model.volume[i]/Water.AREA
		var sheet := pools[i]
		sheet.visible = depth>0.012
		sheet.position.y = model.head(i)-.023
		if i>=spills.size(): continue
		var spill := spills[i]
		var flow: float = model.flow[i]
		var y0 := minf(model.head(i),model.head(i+1))
		var y1 := maxf(model.head(i),model.head(i+1))
		spill.visible = absf(flow)>.045 and y1-y0>.045
		spill.position.y = (y1+y0)*.5
		spill.scale.y = maxf(.01,y1-y0)
	var source_bottom := minf(2.55,model.head(0))
	inlet.position.y = (2.55+source_bottom)*.5
	inlet.scale.y = maxf(.01,2.55-source_bottom)
	inlet.visible = model.inlet_now>0.0 and source_bottom<2.54
	outlet.visible = model.volume[Water.N-1]>.03
	hud.text = "MELTWATER SLUICE LAB    [ E / click gate ]\n%s   |   held %.2f m³   |   outlet %.2f m³\nGravity transfers water; the wooden float samples local current." % [
		"GATE OPEN" if gate_is_open else "GATE CLOSED", model.volume[0], model.outlet_total]
