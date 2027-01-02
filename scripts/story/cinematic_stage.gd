extends Node3D
## Isolated cinematic mountain. Uses the authentic Stiffles and Larry rigs,
## original map art, and procedural snow, rock, cloud, and fire built for this stage.

const STIFFLES := preload("res://assets/models/stiffles.glb")
const LARRY := preload("res://assets/models/larry.glb")
const MAP_ART := "res://assets/textures/map_piece_1.png"

var camera: Camera3D
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var fire: OmniLight3D
var stiffles: Node3D
var larry: Node3D
var map_card: MeshInstance3D
var snow: CPUParticles3D
var blizzard: CPUParticles3D
var clouds: Node3D
var ridge: MeshInstance3D
var quality := 2
var hold_actors := false

func build(quality_level := 2) -> Node3D:
	quality = clampi(quality_level, 0, 2)
	_sky()
	_lights()
	_ground()
	_peaks()
	_clouds()
	_cave()
	_actors()
	_map()
	_weather()
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.08
	camera.far = 420.0
	add_child(camera)
	camera.current = true
	camera.position = Vector3(0.4, 4.6, 11.5)
	camera.look_at(Vector3(0.2, 3.2, 1.0))
	set_mood("sunrise")
	return self

func set_mood(mood: String) -> void:
	var env := world_env.environment
	match mood:
		"blizzard":
			sun.light_color = Color("#d5e2f2")
			sun.light_energy = 0.55
			sun.rotation_degrees = Vector3(-28, 40, 0)
			env.fog_light_color = Color("#c5d2e2")
			env.fog_density = 0.018 if quality > 0 else 0.01
			env.background_color = Color("#8ea0b5")
			env.adjustment_saturation = 0.82
			blizzard.emitting = true
			snow.emitting = false
			fire.light_energy = 0.0
		"camp":
			sun.light_color = Color("#ffb15a")
			sun.light_energy = 0.35
			sun.rotation_degrees = Vector3(-12, -30, 0)
			env.fog_light_color = Color("#6a4630")
			env.fog_density = 0.012
			env.background_color = Color("#2a1a16")
			env.adjustment_saturation = 1.05
			blizzard.emitting = false
			snow.emitting = quality > 0
			fire.light_energy = 3.4
		"sunset":
			sun.light_color = Color("#ff9a4a")
			sun.light_energy = 1.35
			sun.rotation_degrees = Vector3(-8, -55, 0)
			env.fog_light_color = Color("#e7a56a")
			env.fog_density = 0.006
			env.background_color = Color("#f0a15a")
			env.adjustment_saturation = 1.12
			blizzard.emitting = false
			snow.emitting = quality > 0
			fire.light_energy = 0.0
		"summit":
			sun.light_color = Color("#ffe2b0")
			sun.light_energy = 1.45
			sun.rotation_degrees = Vector3(-22, 25, 0)
			env.fog_light_color = Color("#d7e4f2")
			env.fog_density = 0.004
			env.background_color = Color("#9ec4ea")
			env.adjustment_saturation = 1.08
			blizzard.emitting = false
			snow.emitting = quality > 0
			fire.light_energy = 0.0
		_:
			sun.light_color = Color("#ffd2a0")
			sun.light_energy = 0.95
			sun.rotation_degrees = Vector3(-14, 48, 0)
			env.fog_light_color = Color("#f0c49a")
			env.fog_density = 0.0055
			env.background_color = Color("#f2b27a")
			env.adjustment_saturation = 1.1
			blizzard.emitting = false
			snow.emitting = quality > 0
			fire.light_energy = 0.0

func play(actor: Node3D, clip: StringName) -> void:
	var anim := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(clip):
		anim.play(clip, 0.18)

func place_heroes(stiffles_at: Vector3, larry_at: Vector3, face := Vector3(0, 0, -1)) -> void:
	stiffles.global_position = stiffles_at
	larry.global_position = larry_at
	if face.length() > 0.01:
		stiffles.look_at(stiffles.global_position + face, Vector3.UP)
		larry.look_at(larry.global_position + face, Vector3.UP)

func ground_height(x: float, z: float) -> float:
	var ridge_z := -z
	var base := 1.6 + ridge_z * 0.085
	var roll := sin(x * 0.17) * 0.55 + cos(z * 0.11) * 0.4
	var crest := exp(-pow((x - 1.5) / 7.5, 2.0)) * 1.8
	return base + roll + crest

func _sky() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#f2b27a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9d7ea")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.82
	env.ambient_light_energy = 0.72
	env.glow_enabled = quality > 0
	env.glow_intensity = 0.42
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.1
	if quality >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus":
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color("#f3d7b4")
	world_env.environment = env
	add_child(world_env)

func _lights() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = quality > 0
	sun.directional_shadow_max_distance = 70.0
	sun.light_angular_distance = 1.4
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.light_color = Color("#9eb6d8")
	fill.light_energy = 0.28
	fill.rotation_degrees = Vector3(-40, -140, 0)
	add_child(fill)
	fire = OmniLight3D.new()
	fire.light_color = Color("#ff9a3c")
	fire.light_energy = 0.0
	fire.omni_range = 9.0
	fire.position = Vector3(-6.5, 2.2, 8.0)
	add_child(fire)

func _ground() -> void:
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 72 if quality >= 2 else (48 if quality == 1 else 28)
	var extent := 46.0
	for z in steps:
		for x in steps:
			var x0 := lerpf(-extent, extent, float(x) / steps)
			var x1 := lerpf(-extent, extent, float(x + 1) / steps)
			var z0 := lerpf(-extent, extent, float(z) / steps)
			var z1 := lerpf(-extent, extent, float(z + 1) / steps)
			_tri(st, x0, z0, x1, z0, x0, z1)
			_tri(st, x1, z0, x1, z1, x0, z1)
	st.generate_normals()
	st.commit(mesh)
	ridge = MeshInstance3D.new()
	ridge.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#c5d0dc")
	mat.roughness = 0.92
	mat.roughness = 0.78
	mat.metallic = 0.0
	ridge.material_override = mat
	add_child(ridge)

func _tri(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, x2: float, z2: float) -> void:
	for p in [Vector3(x0, ground_height(x0, z0), z0), Vector3(x1, ground_height(x1, z1), z1), Vector3(x2, ground_height(x2, z2), z2)]:
		var snow_mix := clampf((p.y - 1.2) / 6.0, 0.0, 1.0)
		st.set_color(Color("#d5dde8").lerp(Color("#f4f7fb"), snow_mix))
		st.set_uv(Vector2(p.x, p.z) * 0.08)
		st.add_vertex(p)

func _peaks() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8ea0b4")
	mat.roughness = 0.92
	for i in 7:
		var peak := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.4
		cone.bottom_radius = 7.0 + float(i % 3) * 2.2
		cone.height = 16.0 + float(i) * 1.7
		cone.radial_segments = 10 if quality > 0 else 6
		peak.mesh = cone
		peak.material_override = mat
		peak.position = Vector3(-34.0 + i * 11.0, 4.0 + float(i % 2), -62.0 - float(i % 3) * 6.0)
		add_child(peak)
		var cap := MeshInstance3D.new()
		var snow_cap := CylinderMesh.new()
		snow_cap.top_radius = 0.15
		snow_cap.bottom_radius = cone.bottom_radius * 0.42
		snow_cap.height = cone.height * 0.28
		cap.mesh = snow_cap
		var snow_mat := StandardMaterial3D.new()
		snow_mat.albedo_color = Color("#f7fbff")
		snow_mat.roughness = 0.7
		cap.material_override = snow_mat
		cap.position = peak.position + Vector3(0, cone.height * 0.36, 0)
		add_child(cap)

func _clouds() -> void:
	clouds = Node3D.new()
	clouds.name = "CloudSea"
	add_child(clouds)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.95, 0.98, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	var count := 18 if quality >= 2 else (10 if quality == 1 else 5)
	for i in count:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 3.2 + float(i % 4)
		sphere.height = sphere.radius * 1.15
		sphere.radial_segments = 12
		sphere.rings = 8
		puff.mesh = sphere
		puff.material_override = mat
		puff.position = Vector3(-24.0 + float(i) * 2.8, -1.4 + sin(float(i)) * 0.4, 10.0 + float(i % 5) * 2.2)
		puff.scale = Vector3(1.6, 0.45, 1.3)
		clouds.add_child(puff)

func _cave() -> void:
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color("#5c534c")
	rock.roughness = 0.95
	var mouth := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(5.4, 3.2, 3.6)
	mouth.mesh = box
	mouth.material_override = rock
	mouth.position = Vector3(-6.5, ground_height(-6.5, 8.0) + 1.3, 8.0)
	add_child(mouth)
	var logs := MeshInstance3D.new()
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.12
	log_mesh.bottom_radius = 0.14
	log_mesh.height = 1.1
	logs.mesh = log_mesh
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6a3d22")
	logs.material_override = wood
	logs.rotation_degrees = Vector3(0, 0, 90)
	logs.position = fire.position + Vector3(0, -0.7, 0)
	add_child(logs)
	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.28
	flame_mesh.height = 0.7
	flame.mesh = flame_mesh
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color("#ffb24a")
	flame_mat.emission_enabled = true
	flame_mat.emission = Color("#ff8a2a")
	flame_mat.emission_energy_multiplier = 2.4
	flame.material_override = flame_mat
	flame.position = fire.position + Vector3(0, -0.35, 0)
	add_child(flame)

func _actors() -> void:
	stiffles = _actor(STIFFLES, 1.55)
	larry = _actor(LARRY, 1.95)
	place_heroes(Vector3(-0.7, 0, 2.2), Vector3(1.1, 0, 2.4), Vector3(0.2, 0, -1))
	play(stiffles, &"idle")
	play(larry, &"idle")

func _actor(art: PackedScene, height: float) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var model := art.instantiate() as Node3D
	holder.add_child(model)
	var bounds := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local := holder.global_transform.affine_inverse() * mesh.global_transform if holder.is_inside_tree() and mesh.is_inside_tree() else mesh.transform
		var box: AABB = local * mesh.get_aabb()
		bounds = box if not bounds.has_volume() else bounds.merge(box)
	if bounds.size.y > 0.01:
		var factor := height / bounds.size.y
		model.scale *= factor
		model.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	var anim := holder.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(&"idle"):
		anim.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	return holder

func _map() -> void:
	map_card = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, 2.1)
	map_card.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	if ResourceLoader.exists(MAP_ART):
		mat.albedo_texture = load(MAP_ART)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		mat.albedo_color = Color("#e6d3a4")
	map_card.material_override = mat
	map_card.visible = false
	add_child(map_card)

func _weather() -> void:
	snow = _flakes(180 if quality >= 2 else (80 if quality == 1 else 28), 0.045, 1.1, Vector3(0.2, -1, 0.1))
	blizzard = _flakes(420 if quality >= 2 else (180 if quality == 1 else 60), 0.07, 4.6, Vector3(1.4, -0.4, 0.3))
	blizzard.emitting = false

func _flakes(amount: int, size: float, speed: float, direction: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 6.0
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(16, 6, 16)
	p.direction = direction
	p.spread = 18.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -0.3, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.85)
	quad.material = mat
	p.mesh = quad
	p.position = Vector3(0, 8, 0)
	add_child(p)
	return p

func _process(dt: float) -> void:
	if clouds:
		clouds.position.x = sin(Time.get_ticks_msec() * 0.00008) * 1.4
	if hold_actors:
		return
	if stiffles:
		stiffles.position.y = ground_height(stiffles.position.x, stiffles.position.z)
	if larry:
		larry.position.y = ground_height(larry.position.x, larry.position.z)
	if map_card and map_card.visible:
		map_card.rotate_y(dt * 0.15)
