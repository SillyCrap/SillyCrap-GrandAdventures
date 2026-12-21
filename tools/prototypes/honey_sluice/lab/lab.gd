extends Node3D
## Interactive isolated pilot. No shared world terrain, saves or navigation.
const Water := preload("res://meltwater_solver.gd")
const CHANNEL := preload("res://channel_visual.gd")
const DISPLACED := preload("res://displaced_stone.gd")
const GATE_X := Water.DX * 0.5
const GATE_CLOSED_Y := 2.10
const GATE_TRAVEL := 2.10
const FLOAT_POINTS := [
	Vector3(-.182,-.052,-.106), Vector3(-.182,-.052,.106),
	Vector3(.182,-.052,-.106), Vector3(.182,-.052,.106),
]
var model := Water.new()
var gate_is_open := false
var gate_body: AnimatableBody3D
var wood: RigidBody3D
var stream: Node3D
var drops: Node3D
var inlet: MeshInstance3D
var outlet: MeshInstance3D
var hud: Label
var last_force := Vector3.ZERO
var wet_samples := 0
var foam_mat: StandardMaterial3D


func _ready() -> void:
	var stone := _mat("5d6d75",.84)
	var wood_mat := _mat("ce8d4c",.77)
	var trim := _mat("313f48",.83)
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
		_solid(Vector3(x,y-.27,0),Vector3(Water.DX,.54,2.03),null)
		for s in [-1.,1.]:
			var wall_height := 1.60 if i==0 else .76
			_solid(Vector3(x,y+wall_height*.36,s*1.12),Vector3(Water.DX,wall_height,.23),null)

	stream=CHANNEL.new()
	add_child(stream)
	stream.build()
	drops=DISPLACED.new()
	add_child(drops)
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
	hud.add_theme_font_size_override("font_size", 20)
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
	if material!=null:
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
	wood.angular_damp = 2.10
	wood.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	wood.center_of_mass = Vector3(0,-.018,0)
	wood.continuous_cd = true
	wood.position = Vector3(-.15,model.head(0)+.07,.02)
	_shape(wood,Vector3(.47,.16,.30))
	for i in 3:
		_box(wood,Vector3(0,0,(i-1)*.10),Vector3(.50,.16,.093),wood_mat)
	for x: float in [-.14,.14]:
		_box(wood,Vector3(x,.083,0),Vector3(.046,.019,.31),trim)
	add_child(wood)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_E:
			toggle_gate()
		elif event.keycode==KEY_R:
			drops.drop(model)


func _gate_click(_cam: Node, event: InputEvent, _at: Vector3, _normal: Vector3, _shape_id: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		toggle_gate()


func toggle_gate() -> void:
	gate_is_open = not gate_is_open


func _physics_process(dt: float) -> void:
	model.gate = move_toward(model.gate,1.0 if gate_is_open else 0.0,dt*1.75)
	gate_body.position.y = GATE_CLOSED_Y+model.gate*GATE_TRAVEL
	drops.tick(model,stream,dt)
	model.advance(dt)
	_apply_float_forces()
	_draw_water(dt)


func _apply_float_forces() -> void:
	last_force = Vector3.ZERO
	wet_samples = 0
	var body_frame := wood.global_transform
	for local: Vector3 in FLOAT_POINTS:
		var at := body_frame * local
		if absf(at.z) >= Water.WIDTH * .5:
			continue
		var wet := model.sample(at.x)
		if wet.y < .027:
			continue
		var fraction := clampf((wet.x-at.y+.013)/.14,0.0,1.0)
		if fraction <= 0.0:
			continue
		wet_samples += 1
		var arm := at-body_frame.origin
		var point_v := wood.linear_velocity+wood.angular_velocity.cross(arm)
		var lift := maxf(0.0,2.85-point_v.y*1.15)*fraction
		var drag := (Vector3(wet.z,0,0)-Vector3(point_v.x,0,point_v.z))*fraction*1.44
		var force := drag+Vector3(0,lift,0)
		wood.apply_force(force,arm)
		last_force += force


func _draw_water(dt: float = 1.0/60.0) -> void:
	stream.update(model,dt)
	var source_bottom := minf(2.55,model.head(0))
	inlet.position.y = (2.55+source_bottom)*.5
	inlet.scale.y = maxf(.01,2.55-source_bottom)
	inlet.visible = model.inlet_now>0.0 and source_bottom<2.54
	outlet.visible = model.volume[Water.N-1]>.03
	hud.text = "MELTWATER SLUICE LAB   [ E gate · R drop stone ]\n%s   |   held %.2f m³   |   outlet %.2f m³" % [
		"GATE OPEN" if gate_is_open else "GATE CLOSED", model.volume[0], model.outlet_total]
