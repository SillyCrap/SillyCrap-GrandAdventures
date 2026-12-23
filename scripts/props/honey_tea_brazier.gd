extends Node3D
## Small fictional mountain checkpoint prop; no collision or save/trigger behavior.
## The roll, its smoke and its gold glints; the bowl and the lantern are honey_censer.gd. Local footprint is under 1 m.
const FINISH := preload("res://scripts/visual/brazier_finish.gd")
const CENSER := preload("res://scripts/props/honey_censer.gd")
const HORNY_WEED := preload("res://assets/models/props/honey_blunt.glb")
const ROLL_FINISH := preload("res://shaders/horny_weed_roll.gdshader")
const VAPOR := preload("res://shaders/spatial_vapor.gdshader")
const GLINT := preload("res://shaders/checkpoint_steam_glint.gdshader")
const ROLL_TIP := Vector3(.107,.834,-.138)
const PLUME_SIZE := Vector3(2.10,1.62,2.10)
const PUFFS := 5
const LIFE := 1.70
const INTERVAL := .34
const BOX_CENTER := Vector3(0,.66,0)
static var _plume_mat: ShaderMaterial
static var _plume_mesh: BoxMesh
static var _spark_mesh: QuadMesh
static var _roll_material: ShaderMaterial
static var _hot_roll_material: ShaderMaterial
var _roll_surfaces: Array[MeshInstance3D] = []
var _lit: Node3D
var _cold: Node3D
var _vapor: MeshInstance3D
var _sparks: MultiMeshInstance3D
var _spark_light: OmniLight3D
var _spark_fill: OmniLight3D
var _spark_light_near := false
var _spark_light_index := -1
var _spark_sizes := PackedFloat32Array()
var _spark_points := PackedVector3Array()
var _wind_clock := 0.0
var _wind_target := Vector3.ZERO
var _steam_wind := Vector3.ZERO
var _gust := 0.0
var _spawn := 0.0
var _next_puff := 0
var _serial := 0
var _up_speed := .53
var _positions := PackedVector3Array()
var _shapes := PackedVector4Array()
var _ages := PackedFloat32Array()
var _mist := PackedFloat32Array()
var _puff_data := PackedVector4Array()
var _weight_data := PackedFloat32Array()
var _ignited := false

func _ready() -> void:
	name = "HoneyTeaBrazier"
	if _plume_mat == null:
		_make_steam()
	add_child(CENSER.bowl())
	_lit = CENSER.light(true); add_child(_lit)
	_cold = CENSER.light(false); add_child(_cold)
	_vapor = MeshInstance3D.new()
	_vapor.mesh = _plume_mesh
	_vapor.material_override = _plume_mat.duplicate()
	_vapor.position = ROLL_TIP + BOX_CENTER
	_vapor.scale = PLUME_SIZE
	_vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vapor.visibility_range_end = 28.0
	add_child(_vapor)
	_positions.resize(PUFFS)
	_shapes.resize(PUFFS)
	_ages.resize(PUFFS)
	_mist.resize(PUFFS)
	_puff_data.resize(PUFFS)
	_weight_data.resize(PUFFS)
	_spark_sizes.resize(PUFFS)
	_spark_points.resize(PUFFS)
	_add_steam_sparks()
	_vapor.material_override.set_shader_parameter("seed", _phase_seed())
	_add_rolled_horny_weed()
	add_child(FINISH.plinth())
	set_ignited(_ignited)

func set_ignited(on: bool) -> void:
	_ignited = on
	if _lit:
		_lit.visible = on
		_cold.visible = not on
	if _vapor:
		_vapor.visible = on
	if _sparks:
		_sparks.visible = on
	if not on:
		_spark_light_near = false
		_spark_light_index = -1
		_ages.fill(LIFE)
		_mist.fill(0.0)
		_spawn = 0.0
		_gust = 0.0
		_steam_wind = Vector3.ZERO
		_wind_target = Vector3.ZERO
		_supply_steam()
	if is_inside_tree():
		set_process(on)
		if on:
			_wind_clock = .1
	for mesh in _roll_surfaces:
		mesh.material_override = _hot_roll_material if on else _roll_material

func _process(dt: float) -> void:
	_wind_clock += dt
	if _wind_clock >= .1:
		_wind_clock = 0.0
		var wind = get_node_or_null("/root/Wind")
		_wind_target = wind.at(to_global(ROLL_TIP)) if wind else Vector3.ZERO
		_update_spark_light_range()
	_follow_wind(_wind_target, minf(dt,.066))


func _update_spark_light_range() -> void:
	_spark_light_near = false
	var local_view := get_viewport().get_camera_3d()
	if local_view != null and local_view.global_position.distance_squared_to(global_position) < 25.0:
		_spark_light_near = true
		return
	# Main uses a separate camera per split-screen viewport.
	for view: Node in get_tree().get_nodes_in_group("player_cam"):
		if view is Camera3D and view.current and view.global_position.distance_squared_to(global_position) < 25.0:
			_spark_light_near = true
			return


func _follow_wind(world_gust: Vector3, elapsed: float) -> void:
	var local := global_basis.orthonormalized().inverse() * world_gust
	var target := Vector3(local.x,0,local.z).limit_length(3.5)
	_steam_wind = _steam_wind.lerp(target,1.0 - exp(-elapsed * 9.0))
	var gust_target := smoothstep(.88,2.72,_steam_wind.length())
	_gust = lerpf(_gust,gust_target,1.0 - exp(-elapsed * (13.0 if gust_target > _gust else 4.0)))
	for i in PUFFS:
		if _ages[i] >= LIFE:
			continue
		_ages[i] += elapsed
		var age := _ages[i]
		var breeze := _steam_wind * lerpf(.16,.69,_gust) * smoothstep(.00,.19,age)
		var bend := sin(age * 5.1 + i * .71) * .16 * smoothstep(.12,.44,age)
		var roll := Vector3(bend + .07 * sin(age * 9.0 + i * 1.6),0,.087 * cos(age * 5.9 + i * 1.4))
		_positions[i] += (Vector3.UP * _up_speed * (1.0 - .39 * _gust) + breeze + roll) * elapsed
		# Already-emitted steam is pushed out and mixes away. No respawn at the source mid-gust.
		_mist[i] *= exp(-elapsed * _gust * (2.5 + age * 2.1))
	_spawn -= elapsed
	if _spawn <= 0.0 and _gust < .60:
		var i := _next_puff
		_next_puff = (i + 1) % PUFFS
		_positions[i] = Vector3(sin(_serial * 2.39) * .037,.075,cos(_serial * 2.39) * .043)
		_ages[i] = 0.0
		_mist[i] = 1.0 - _gust * .64
		_serial += 1
		_spawn = INTERVAL + .025 * sin(_serial * 2.39)
	_supply_steam()


func _supply_steam() -> void:
	if _vapor == null or _sparks == null:
		return
	for i in PUFFS:
		var age := _ages[i]
		var p := _positions[i]
		var w := _mist[i] * smoothstep(.005,.165,age) * (1.0 - smoothstep(.86,LIFE,age))
		w *= 1.0 - smoothstep(.70,.98,maxf(absf(p.x),absf(p.z)))
		var phase := i * 2.39 + _phase_seed() * 3.0
		var crest := smoothstep(.34,.91,age)
		var r := lerpf(.113,.268,smoothstep(.0,1.25,age)) * (1.0 + .17 * sin(phase + age * 2.1))
		# Let some pockets broaden into a hooked crest while others pinch at the neck.
		var turn := sin(phase + age * 3.10) * crest
		var waist := cos(phase + age * 2.70)
		var shear := _steam_wind.x * _gust * .20
		_shapes[i] = Vector4(turn,waist,age,shear)
		_puff_data[i] = Vector4(p.x,p.y - BOX_CENTER.y,p.z,r)
		_weight_data[i] = w
		var glint_phase := fposmod(age * 1.92 + i * .381,1.0)
		var glint := smoothstep(.035,.105,glint_phase) * (1.0 - smoothstep(.145,.41,glint_phase))
		var size := .052 * glint * clampf(w * 1.55,0.0,1.0) * smoothstep(.24,.34,age)
		var offset := Vector3(cos(i * 2.3 + age * 2.4),.26 + glint_phase * .85,sin(i * 2.3 + age * 2.4)) * (r * .46)
		_spark_sizes[i] = size
		_spark_points[i] = p + offset
		_sparks.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE * maxf(.00001,size)),_spark_points[i]))
	_vapor.material_override.set_shader_parameter("steam_puffs",_puff_data)
	_vapor.material_override.set_shader_parameter("steam_weights",_weight_data)
	_vapor.material_override.set_shader_parameter("steam_shapes",_shapes)
	_update_spark_light()


func _update_spark_light() -> void:
	var brightest := -1
	var size := .013
	if _spark_light_near and _ignited:
		if _spark_light_index >= 0 and _spark_sizes[_spark_light_index] > size:
			brightest = _spark_light_index
			size = _spark_sizes[brightest]
		for i in PUFFS:
			if _spark_sizes[i] > size * (1.35 if brightest >= 0 else 1.0):
				brightest = i
				size = _spark_sizes[i]
	_spark_light_index = brightest
	_set_particle_light(_spark_light,brightest)
	var second := -1
	if brightest >= 0:
		var runner_up := .022
		for i in PUFFS:
			if i != brightest and _spark_sizes[i] > runner_up:
				second = i
				runner_up = _spark_sizes[i]
	_set_particle_light(_spark_fill,second)


func _set_particle_light(light: OmniLight3D, i: int) -> void:
	light.visible = i >= 0
	if i >= 0:
		light.position = ROLL_TIP + _spark_points[i]
		light.light_energy = .43 * smoothstep(.013,.052,_spark_sizes[i])
	else:
		light.light_energy = 0.0


func set_summit_steam() -> void:
	_up_speed = .57


func _phase_seed() -> float:
	return fposmod(global_position.x * .29 + global_position.z * .43,1.0)


func _add_steam_sparks() -> void:
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new()
		_spark_mesh.size = Vector2.ONE
		var mat := ShaderMaterial.new()
		mat.shader = GLINT
		mat.render_priority = 1
		_spark_mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _spark_mesh
	batch.instance_count = PUFFS
	batch.custom_aabb = AABB(Vector3(-1.1,-.15,-1.1),Vector3(2.2,1.68,2.2))
	_sparks = MultiMeshInstance3D.new()
	_sparks.name = "SteamGlints"
	_sparks.multimesh = batch
	_sparks.position = ROLL_TIP
	_sparks.visibility_range_end = 10.0
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sparks)
	# At most two hot droplets cast light near the camera. No shadow budget.
	_spark_light = _add_droplet_light("SteamGlintLight")
	_spark_fill = _add_droplet_light("SteamGlintFill")


func _add_droplet_light(label: String) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = label
	light.light_color = Color("#ffbd6a")
	light.light_energy = 0.0
	light.omni_range = .72
	light.omni_attenuation = 1.35
	light.shadow_enabled = false
	light.hide()
	add_child(light)
	return light


func _add_rolled_horny_weed() -> void:
	# This is the existing rolled prop, not another hand-built comb or sprig.
	var roll := HORNY_WEED.instantiate() as Node3D
	roll.name = "RolledHornyWeed"
	roll.position = Vector3(.005,.548,.005)
	roll.scale = Vector3.ONE * .33
	roll.rotation.y = -.31
	add_child(roll)
	for mesh: MeshInstance3D in roll.find_children("*","MeshInstance3D",true,false):
		if _roll_material == null:
			var source := mesh.mesh.surface_get_material(0) as StandardMaterial3D
			if source == null or source.albedo_texture == null:
				continue
			_roll_material = ShaderMaterial.new()
			_roll_material.shader = ROLL_FINISH
			_roll_material.set_shader_parameter("original_albedo",source.albedo_texture)
			_hot_roll_material = _roll_material.duplicate() as ShaderMaterial
			_hot_roll_material.set_shader_parameter("honey_ignited",1.0)
		_roll_surfaces.append(mesh)
		mesh.material_override = _roll_material
		mesh.visibility_range_end = 27.0


func _make_steam() -> void:
	_plume_mat = ShaderMaterial.new()
	_plume_mat.shader = VAPOR
	_plume_mat.set_shader_parameter("column", true)
	_plume_mat.set_shader_parameter("checkpoint_steam",true)
	_plume_mat.set_shader_parameter("steam_extent",PLUME_SIZE)
	_plume_mat.set_shader_parameter("shade", Color("#bb986c"))
	_plume_mat.set_shader_parameter("light_tint", Color("#fff1c8"))
	_plume_mat.set_shader_parameter("density", 5.7)
	_plume_mat.set_shader_parameter("rise", .78)
	_plume_mat.set_shader_parameter("view_end", 28.0)
	_plume_mesh = BoxMesh.new()
	_plume_mesh.size = Vector3.ONE
