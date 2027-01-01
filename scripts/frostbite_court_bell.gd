extends Node3D
## Courtyard bell with stable contact geometry and a small damped visual rig.
signal rang

const BRONZE := preload("res://shaders/frostbite_bell_bronze.gdshader")
const VOICE := preload("res://assets/sfx/bell_1.ogg")
const HANDLE_AT := Vector3(0.,.97,.0)
const COOLDOWN := 1.40
# Keep the bake and its receivers on separate render layers. Original
# camera/light masks remain intact: these bits are additive.
const BELL_REFLECTION_LAYER := 1 << 16
const PAVILION_CAPTURE_LAYER := 1 << 17
const PROFILE := [
	Vector2(.15,-.08),Vector2(.22,-.13),Vector2(.25,-.22),Vector2(.23,-.28),
	Vector2(.35,-.31),Vector2(.48,-.43),Vector2(.55,-.55),Vector2(.57,-.59),
	Vector2(.54,-.64),Vector2(.58,-.72),Vector2(.60,-.98),Vector2(.62,-1.23),
	Vector2(.68,-1.43),Vector2(.74,-1.53),Vector2(.80,-1.62),Vector2(.864,-1.65),
	Vector2(.872,-1.72),Vector2(.835,-1.78),Vector2(.75,-1.794),Vector2(.72,-1.75),
	Vector2(.70,-1.65),Vector2(.635,-1.54),Vector2(.59,-1.43),Vector2(.56,-1.22),
	Vector2(.53,-.99),Vector2(.51,-.73),Vector2(.43,-.51),Vector2(.31,-.40),
	Vector2(.19,-.35),Vector2(.15,-.29)]
var hang: Node3D
var clapper: Node3D
var handle: Node3D
var voice: AudioStreamPlayer3D
var _reach: Area3D
var _wind: Node
var _swing := Vector2.ZERO
var _speed := Vector2.ZERO
var _time := 0.0
var _elapsed := COOLDOWN
var _touched := {}
var _actions := {}
var _pulls := {}
var strike_count := 0


class ShellContact extends StaticBody3D:
	var bell: Node3D

	func shake() -> void:
		bell.push_ring(Vector3.FORWARD,true)


func build(at: Vector3) -> Node3D:
	name="TempleBell"
	position=at
	hang=Node3D.new()
	hang.name="Hang"
	hang.position.y=3.4
	add_child(hang)
	var metal:=ShaderMaterial.new()
	metal.shader=BRONZE
	var mesh:=MeshInstance3D.new()
	mesh.name="HollowCastBronze"
	mesh.mesh=_shell()
	mesh.material_override=metal
	mesh.layers |= BELL_REFLECTION_LAYER
	hang.add_child(mesh)
	var iron:=StandardMaterial3D.new()
	iron.albedo_color=Color("#514338")
	iron.metallic=.62
	iron.roughness=.65
	var cord:=Mats.fiber_finish(true)
	var yoke:=BoxMesh.new()
	yoke.size=Vector3(2.74,.22,.31)
	yoke.material=Mats.dark_wood()
	_piece(self,"Crossbeam",yoke,Vector3(0.,3.51,0.))
	var clevis:=TorusMesh.new()
	clevis.inner_radius=.108
	clevis.outer_radius=.17
	clevis.rings=20
	clevis.ring_segments=10
	clevis.material=iron
	_piece(hang,"Hanger",clevis,Vector3(0,-.01,0)).rotation.x=PI*.5
	clapper=Node3D.new()
	clapper.name="ClapperPivot"
	clapper.position.y=-.32
	hang.add_child(clapper)
	_piece(clapper,"ClapperRod",_cylinder(.043,1.16,iron),Vector3(0,-.58,0))
	var ball:=SphereMesh.new()
	ball.radius=.13
	ball.height=.23
	ball.radial_segments=16
	ball.rings=8
	ball.material=iron
	_piece(clapper,"ClapperHead",ball,Vector3(0,-1.22,0))
	_piece(clapper,"DrawRope",_cylinder(.026,.87,cord),Vector3(0,-1.70,0))
	var grip:=_cylinder(.073,.22,Mats.dark_wood())
	handle=_piece(clapper,"PullHandle",grip,Vector3(0,-2.11,0))
	handle.rotation.z=PI*.5
	# Preserve the original solid shell coordinates. The pull rope and
	# its contact detection remain non-solid so the route doesn't change.
	var body:=ShellContact.new()
	body.name="OriginalBellContact"
	body.bell=self
	var shape:=CylinderShape3D.new()
	shape.radius=.80
	shape.height=1.50
	var collider:=CollisionShape3D.new()
	collider.name="CollisionShape3D"
	collider.shape=shape
	collider.position.y=2.40
	body.add_child(collider)
	add_child(body)
	_reach=Area3D.new()
	_reach.name="BellInteractionReach"
	_reach.position.y=1.22
	_reach.collision_layer=0
	_reach.collision_mask=1
	_reach.monitorable=false
	var reach_shape:=SphereShape3D.new()
	reach_shape.radius=3.46
	var reach_collision:=CollisionShape3D.new()
	reach_collision.shape=reach_shape
	_reach.add_child(reach_collision)
	add_child(_reach)
	voice=AudioStreamPlayer3D.new()
	voice.name="CourtyardBellVoice"
	voice.stream=VOICE
	voice.bus=&"SFX"
	voice.volume_db=-7.
	voice.pitch_scale=.64
	voice.unit_size=6.0
	voice.max_distance=43.0
	voice.max_polyphony=1
	voice.position.y=2.3
	add_child(voice)
	return self


func install_reflection(court: MeshInstance3D) -> void:
	# Only the already-built roof/frame/posts and court are captured.
	# The bell and rope never enter their own cubemap and no actors bake in.
	for model: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if not hang.is_ancestor_of(model):
			model.layers |= PAVILION_CAPTURE_LAYER
	if court:
		court.layers |= PAVILION_CAPTURE_LAYER
	var probe:=ReflectionProbe.new()
	probe.name="CourtyardBronzeReflection"
	probe.position=Vector3(0.,2.46,0.)
	probe.size=Vector3(5.8,5.2,5.8)
	probe.blend_distance=.7
	probe.box_projection=true
	probe.max_distance=9.0
	probe.intensity=.70
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.enable_shadows=false
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.cull_mask=PAVILION_CAPTURE_LAYER
	probe.reflection_mask=BELL_REFLECTION_LAYER
	add_child(probe)


func _ready() -> void:
	_wind=get_node_or_null("/root/Wind")


func _physics_process(dt: float) -> void:
	var breeze:=Vector3.ZERO
	if is_instance_valid(_wind):
		breeze=_wind.at(global_position)
	_step(dt,breeze)
	var touch:={}
	var actions:={}
	var pulls:={}
	for body in _reach.get_overlapping_bodies():
		var pet:=body as Pet
		if not pet or not pet.controlled or pet.frozen:
			continue
		var id:=pet.get_instance_id()
		var flat:=Vector3(pet.global_position.x-global_position.x,0,pet.global_position.z-global_position.z)
		var distance:=flat.length()
		var relative:=pet.global_position-global_position
		var t:float=pet.last_interact_t
		if _pulls.has(id):
			pulls[id]=_pulls[id]
		if relative.length_squared()<3.4*3.4:
			preload("res://scripts/ui/context_interaction_offers.gd").publish(pet,self,"Ring the bell","interact",3.4)
		if relative.length_squared()<3.4*3.4 and pet.power_t-t<.18 and _pulls.get(id,-INF)!=t:
			pulls[id]=t
			push_ring(-flat,false)
		var reach_vector:=global_position+HANDLE_AT-(pet.global_position+Vector3.UP*pet.body_h*.6)
		var near_height:=absf(reach_vector.y)<.54
		var approach:=(-flat).normalized() if distance>.05 else pet.facing
		var action:=pet.butt>0. or pet.charging>0. or pet.scooting
		if _actions.has(id):
			actions[id]=_actions[id]
		if (near_height and distance<1.22 and action and pet.facing.dot(approach)>.38
				and _actions.get(id,-INF)!=pet.last_action_t):
			actions[id]=pet.last_action_t
			push_ring(approach,true)
		var held:bool=_touched.has(id) and distance<.98 and near_height
		if near_height and distance<.68 and not held:
			if pet.velocity.dot(approach)>2.15:
				held=true
				push_ring(approach,true)
		if held:
			touch[id]=true
	_touched=touch
	_actions=actions
	_pulls=pulls


func push_ring(direction: Vector3, hit: bool) -> bool:
	if _elapsed<COOLDOWN:
		return false
	var along:=Vector2(direction.x,direction.z).normalized()
	if along.is_zero_approx():
		along=Vector2(0,-1)
	_speed+=Vector2(-along.y,along.x)*(1.44 if hit else .95)
	_elapsed=0.
	strike_count+=1
	voice.pitch_scale=.64 if hit else .69
	voice.volume_db=-7.0 if hit else -10.0
	voice.play()
	rang.emit()
	return true


func _step(dt: float,breeze: Vector3) -> void:
	_elapsed+=dt
	_time+=dt
	var gust:=Vector2(-breeze.z,breeze.x).limit_length(13.0)*(.0019+.0005*sin(_time*2.7))
	_speed+=((gust-_swing)*29.0-_speed*1.30)*dt
	_swing=(_swing+_speed*dt).limit_length(.275)
	hang.rotation=Vector3(_swing.x,0,_swing.y)
	var relative:=(-_swing*.50-_speed*.05).limit_length(.20)
	clapper.rotation=Vector3(relative.x,0,relative.y)


static func _piece(parent: Node3D,label: String, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=mesh
	part.position=at
	parent.add_child(part)
	return part


static func _cylinder(radius: float,h: float,coat: Material) -> CylinderMesh:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.radial_segments=10
	mesh.rings=0
	mesh.height=h
	mesh.material=coat
	return mesh


static func _shell() -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES:=44
	for r in PROFILE.size():
		for j in SIDES:
			var a:=TAU*float(j)/float(SIDES)
			var p:Vector2=PROFILE[r]
			surface.add_vertex(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
	for i in PROFILE.size():
		for j in SIDES:
			var a:=i*SIDES+j
			var b:=i*SIDES+(j+1)%SIDES
			var c:=((i+1)%PROFILE.size())*SIDES+j
			var d:=((i+1)%PROFILE.size())*SIDES+(j+1)%SIDES
			for index in [a,c,b,c,d,b]:
				surface.add_index(index)
	surface.generate_normals()
	return surface.commit()
