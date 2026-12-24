extends RefCounted
## Scoped native baked cave geometry ONLY. World placements are copied from
## QueenCave.HOME, _rock, _lake, _asleep, QueenCourt._quilt/_wax, and _light.
## Not the full scene: no gate/quests/actors/shops/honey simulation, no map build.
const HOME := Vector3(-181,-58.5,-204)
const AT := "res://assets/models/hive/"
const SLEEPING := preload("res://scripts/visual/sleeping_turtle_motion.gd")

static func available() -> bool:
	for p in ["rock_hall.res","rock_down.res","solid.res","lake.res","court_solid.res","turtle.res","quilt.res","quilt_patches.res","throne.res","spots.res"]:
		if not ResourceLoader.exists(AT+p):
			return false
	return ResourceLoader.exists("res://assets/models/props/turtle_rigged.glb")

static func _mesh(parent: Node3D, name_: String, source: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = name_
	m.mesh = source
	if material:
		m.material_override = material
	parent.add_child(m)
	return m

static func _solid(parent: Node3D, name_: String, resource: Shape3D) -> void:
	var b := StaticBody3D.new()
	b.name = name_
	var c := CollisionShape3D.new()
	c.shape = resource
	b.add_child(c)
	parent.add_child(b)

static func install(stage: Node3D, render: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "SourceBakedCaveScope"
	root.position = HOME
	stage.add_child(root)
	_solid(root,"ExactBakedCaveCollision",load(AT+"solid.res"))
	var court: ConcavePolygonShape3D = load(AT+"court_solid.res").duplicate()
	court.backface_collision = true
	_solid(root,"ExactTurtleCourtCollision",court)
	if not render:
		return root
	var rock := StandardMaterial3D.new()
	# Original source rock texture on exact baked geometry. The isolated
	# grade approximates Skin.material (terrain texture array not loaded).
	rock.albedo_texture = load("res://assets/textures/painted/rock.png")
	rock.normal_enabled = true
	rock.normal_texture = load("res://assets/textures/painted/rock_n.png")
	rock.normal_scale = 0.72
	rock.uv1_triplanar = true
	rock.uv1_triplanar_sharpness = 4.0
	rock.uv1_scale = Vector3.ONE*0.59
	rock.albedo_color = Color(0.95,0.86,0.72)
	rock.roughness = 0.84
	for filename in ["rock_hall.res","rock_down.res"]:
		var resource: Resource = load(AT+filename)
		for block in resource.get_meta("blocks"):
			_mesh(root,"ExactRock",block,rock)
	var honey := ShaderMaterial.new()
	honey.shader = load("res://shaders/honey_pool.gdshader")
	honey.set_shader_parameter("lake",1.0)
	honey.set_shader_parameter("waves",load("res://assets/textures/liquid/waves.png"))
	honey.set_shader_parameter("foam_tex",load("res://assets/textures/liquid/foam.png"))
	honey.set_shader_parameter("ice_tex",load("res://assets/textures/liquid/ice.png"))
	var lake := _mesh(root,"ExactHoneyLake",load(AT+"lake.res"),honey)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var turtle: Node3D = load("res://assets/models/props/turtle_rigged.glb").instantiate()
	turtle.name = "ExactSleepingTurtle"
	turtle.position = Vector3(0,-1.05,-4)
	turtle.scale = Vector3(12.6,10.5,12.6)
	turtle.rotation.y = PI*0.25
	for item in turtle.find_children("*","MeshInstance3D",true,false):
		var m := item as MeshInstance3D
		var skin := m.get_active_material(0)
		m.mesh = load(AT+"turtle.res")
		m.set_surface_override_material(0,skin)
	root.add_child(turtle)
	SLEEPING.attach(turtle)
	var quilt := ShaderMaterial.new()
	quilt.shader = load("res://shaders/quilt.gdshader")
	quilt.set_shader_parameter("patches",load(AT+"quilt_patches.res"))
	_mesh(root,"ExactPatchworkQuilt",load(AT+"quilt.res"),quilt)
	var tri := TriangleMesh.new()
	tri.create_from_faces(load(AT+"court_solid.res").get_faces())
	var seat := Vector2(-3.3,-7.9)
	var point := tri.intersect_ray(Vector3(seat.x,20,seat.y),Vector3.DOWN)
	if not point.is_empty():
		var wax := ShaderMaterial.new()
		wax.shader = load("res://shaders/old_wax.gdshader")
		var throne := _mesh(root,"ExactWaxThrone",load(AT+"throne.res"),wax)
		throne.transform = Transform3D(Basis(Vector3.UP,0.62),Vector3(seat.x,point.position.y,seat.y))
		if ResourceLoader.exists(AT+"cushion.res"):
			var fabric := StandardMaterial3D.new()
			fabric.albedo_color = Color("8e1d1a")
			fabric.roughness = 0.80
			var cushion := _mesh(throne,"ExactSeatCushion",load(AT+"cushion.res"),fabric)
			cushion.transform = Transform3D(Basis.from_scale(Vector3(.84,1,.84)),Vector3(0,.93,.18))
	var day := SpotLight3D.new()
	day.name = "SourceRoofLight"
	day.light_color = Color(1,.93,.78)
	day.light_energy = 9.0
	day.spot_range = 62.0
	day.spot_angle = 19.0
	day.spot_attenuation = .35
	day.spot_angle_attenuation = .7
	day.shadow_enabled = true
	root.add_child(day)
	day.look_at_from_position(HOME+Vector3(11,46,-16.5),HOME+Vector3(-1.6,8.1,-7))
	var spots: Resource = load(AT+"spots.res")
	var ways: Dictionary = spots.get_meta("ways")
	for i in [1,3,5]:
		var p: Vector3 = ways.down[i+1]
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1,.6,.27)
		lamp.light_energy = 1.6
		lamp.omni_range = 11.0
		lamp.position = p+Vector3(1.5,3,0)
		root.add_child(lamp)
	# Small scope-only fill at the verified overlook, to judge acting against
	# the actual rock and not pretend to reproduce the complete world's lamps.
	var fill := OmniLight3D.new()
	fill.name = "ScopeActingFill"
	fill.position = Vector3(0,11.2,22.5)
	fill.light_color = Color(1,.79,.46)
	fill.light_energy = .8
	fill.omni_range = 8.5
	root.add_child(fill)
	return root
