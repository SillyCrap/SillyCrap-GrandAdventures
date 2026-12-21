extends Node3D
const SHADER := preload("ice_chip.gdshader")
const COLOR := preload("res://assets/shared/world_detail/snow_04_color.webp")
const NORMAL := preload("res://assets/shared/world_detail/snow_04_normal.webp")
const LIMIT:=2
var chips: Array[Dictionary]=[]
var spawned:=0
var max_drift:=0.0
var _delay:=.86
var _mesh: Mesh
var _material: ShaderMaterial
var _rng:=RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed=804072
	_material=ShaderMaterial.new()
	_material.shader=SHADER
	_material.set_shader_parameter("frost_detail",COLOR)
	_material.set_shader_parameter("frost_normal",NORMAL)

func tick(model,dt: float) -> void:
	if model.gate>.48 and model.flow[0]>.008:
		_delay-=dt
		var inlet:float=model.cell_span*.84
		var state:Vector3=model.sample(inlet)
		if _delay<=0.0 and chips.size()<LIMIT and state.y>.038:
			_spawn(Vector3(inlet+.08,state.x+.035,_rng.randf_range(-.58,.43)),state.z)
			_delay=_rng.randf_range(3.1,5.2)
	else:
		_delay=maxf(_delay,.72)
	for i in range(chips.size()-1,-1,-1):
		var row=chips[i]
		var chip:RigidBody3D=row.body
		if not is_instance_valid(chip):
			chips.remove_at(i)
			continue
		var at:=chip.position
		row.age+=dt
		max_drift=maxf(max_drift,at.x-float(row.x))
		if row.age>11.5 or at.x>model.cell_span*5.51 or at.y<-.22:
			chip.queue_free()
			chips.remove_at(i)
			continue
		var state:Vector3=model.sample(at.x)
		if state.y<.015:continue
		var v:=global_basis.inverse()*chip.linear_velocity
		var immersed:=clampf((state.x-(at.y-.026))/.048,0.0,1.0)
		var lift:=maxf(0.0,(1.55-v.y*.53)*immersed)
		var drag:=Vector3((state.z-v.x)*.81,lift,(-v.z-at.z*.11)*.65*immersed)
		chip.apply_central_force(global_basis*drag)
		var yaw_spin:=sin(float(row.age)*2.20+float(row.phase))*state.z*.035
		chip.apply_torque(global_basis*Vector3(-chip.rotation.x*.08,yaw_spin,-chip.rotation.z*.10))

func pause() -> void:
	for row in chips:
		if is_instance_valid(row.body): row.body.queue_free()
	chips.clear()

func _spawn(at: Vector3, downstream: float) -> void:
	if _mesh==null:_mesh=_crystal_mesh()
	var body:=RigidBody3D.new()
	body.name="DriftingIceChip"
	body.mass=.047
	# Bank/bed contact, but never collide with players or other floating props.
	body.collision_layer=0
	body.collision_mask=1
	body.linear_damp=.41
	body.angular_damp=2.4
	body.can_sleep=false
	var size:=_rng.randf_range(.75,1.18)
	var shape:=CollisionShape3D.new()
	var hull:=BoxShape3D.new()
	hull.size=Vector3(.27,.056,.205)*size
	shape.shape=hull
	body.add_child(shape)
	var visual:=MeshInstance3D.new()
	visual.mesh=_mesh
	visual.scale=Vector3.ONE*size
	visual.material_override=_material
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	add_child(body)
	body.position=at
	body.rotation.y=_rng.randf()*TAU
	body.linear_velocity=global_basis*Vector3(maxf(downstream*.75,.12),-.03,0.)
	chips.append({"body":body,"x":at.x,"age":0.0,"phase":_rng.randf()*TAU})
	spawned+=1

func _crystal_mesh() -> Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=9
	var crown:=PackedVector3Array()
	var rim:=PackedVector3Array()
	var bottom:=PackedVector3Array()
	for i in N:
		var t:=TAU*float(i)/N
		var notch:=1.0+sin(t*3.0+.7)*.14+cos(t*4.+.6)*.09
		var p:=Vector3(.156*cos(t)*notch,0,.112*sin(t)*notch)
		rim.append(p+Vector3.UP*(.018+.009*cos(t*2.0)))
		crown.append(p*.79+Vector3.UP*(.053+.012*sin(t*2.0+.3)))
		bottom.append(p*.87-Vector3.UP*(.039+.005*sin(t*3.0)))
	for i in N:
		var b:=(i+1)%N
		var hue:=.32+.39*(.5+.5*sin(float(i)*2.03))
		_tri(st,crown[b],crown[i],Vector3(.003,.066,-.002),hue)
		_tri(st,crown[i],crown[b],rim[b],hue)
		_tri(st,crown[i],rim[b],rim[i],hue*.79)
		_tri(st,rim[i],rim[b],bottom[b],hue*.67)
		_tri(st,rim[i],bottom[b],bottom[i],hue*.72)
		_tri(st,bottom[i],bottom[b],Vector3(0,-.051,0),hue*.66)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,hue: float) -> void:
	var normal := (b-a).cross(c-a)
	for p:Vector3 in [a,b,c]:
		var uv:=Vector2(p.x,p.z) if absf(normal.y)>.0004 else Vector2(p.x+.74*p.z,p.y)
		st.set_uv(uv*3.5+Vector2(.47,.45))
		st.set_color(Color(hue,0,0))
		st.add_vertex(p)
