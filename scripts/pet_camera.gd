extends Node3D
class_name PetCamera
## A third-person camera behind one pet. The right stick (or Q/E, [ ]) turns it; when the player
## is moving independently and leaves the camera alone, it eases behind the pet. Camera-relative
## rear/sideways movement keeps the chosen view; a spring arm keeps it from going through rock.

var target: Pet
# The body advances only at physics ticks; sample after its movement, then use
# the render fraction between ticks. No interpolation of the physics body or
# spring arm collision distance, and no extrapolation past the solved position.
const MAX_SAMPLE_STEP_SQ := 0.45 * 0.45
var _previous_target := Vector3.INF
var _current_target := Vector3.INF
var _rail_burst := 0.0
var _rail_feel := 0.0
# Rail travel is a moving reference frame, not a sprint. Keep the pivot
# carried with the rider rather than letting walking lag stretch it back
# several metres through nearby mine walls at express speed.
var _rail_body: AnimatableBody3D
var _rail_shuttle: Node3D
var _rail_grace := 0.0
var _rail_mix := 0.0
var _rail_follow_at := Vector3.INF
var _rail_manual := false
var _rail_pitch_before := -.1
var _rail_restore_pitch := false
const RAIL_CONTACT_GRACE := .14
## Only the camera someone's looking through steers its pet.
var active := true
var menu_input_blocked := false
var prefix := "p1_"
var yaw := 0.0
var pitch := -0.28
var distance := 5.0
var pivot_h := 1.3                      # how high over the pet the camera looks from
var side := 0.0                         # sideways shift (the over-the-shoulder view sits by the left ear)
## The camera setting (pause menu > Settings, a slider): [name, pivot height (< 0: the pet's ear height),
## pitch, distance, sideways]. Low is the default; Shoulder is right in beside the left ear.
## [name, pivot height (-1: their ear), pitch, distance, sideways, lens (vertical degrees)]
## "Adventure" is the default: over the shoulder, close behind with the hero off
## center and room ahead. The inherited 38-degree authored lens remains the
## transport base; ordinary exploration adaptively widens close planned views. The
## five existing framing presets retain their original positions and controls.
const VIEWS := [["Shoulder", -1.0, -0.06, 1.6, -0.55, 62.0], ["Adventure", -1.0, -0.1, 3.4, 0.75, 38.0],
	["Low", 0.85, -0.12, 4.3, 0.0, 62.0], ["Normal", 1.3, -0.28, 5.0, 0.0, 62.0], ["High", 1.9, -0.48, 6.2, 0.0, 62.0]]
const AHEAD := 0.3                     # (Adventure) how far ahead of them it looks, per m/s they're going
var view := 1
# The close lens is a projection change, not a post-process or camera-wall
# effect. Near views have deliberate wide-angle perspective; distant views
# use the original lens including the existing Adventure speed effect.
const LENS_NEAR := 1.6
const LENS_WIDE := 78.0
const LENS_NORMAL := 62.0
const LENS_NEUTRAL_DISTANCE := 5.0
const LENS_FULL_FAR := 5.6
const LENS_RATE := 42.0 # degrees/second of adaptive compensation
var _lens_bias := 0.0
var _lens_initialized := false
var idle_look := 0.0
var touch_look_held := false          # keep aim while a stationary finger is still on the look surface
var pending_drag := Vector2.ZERO       # a drag to turn by (touch: your finger; mouse: right button held), in pixels
const DRAG_YAW := 0.0065               # (radians per pixel dragged)
const DRAG_PITCH := 0.0045
const RECENTER_AFTER := 2.5            # leave the camera where you put it this long before easing back behind them
const STEER_SETTLE := 0.25            # wait for residual velocity/facing after releasing rear or side input
var _steer_hold := 0.0
const FIGHT_PREFS := preload("res://scripts/combat/preferences.gd")
var _fight_slot := 1
var _fight_look_left := 0.
var _fight_frame := preload("res://scripts/combat/fight_frame.gd").new()
var _combat_focus := preload("res://scripts/combat/soft_focus.gd").new()
var shake_t := 0.0
var arm: SpringArm3D
var cam: Camera3D
var ahead := Vector3.ZERO
const WEATHER_PARTICLES=preload("res://scripts/visual/weather_particles.gd")
const LANTERN_AIR = preload("res://scripts/props/lantern_air.gd")
const BEE_VIEW := preload("res://scripts/bee_latis_view_access.gd")
const SCREEN_IMPACT := preload("res://scripts/screen_impact.gd")
var _screen_impact: Control
const BANTER := preload("res://scripts/companion_banter.gd")
var _banter: CanvasLayer
var _banter_check := 0.0
var _banter_seen := {}
var _ride: Node3D
var _ride_mix := 0.0
var _ride_manual := false
var _ride_pitch_before := -0.28
var _ride_restore_pitch := false
var _ride_sweeping := false
var _ride_query := PhysicsShapeQueryParameters3D.new()
var _ride_probe := SphereShape3D.new()
var _ride_safe_eye := Vector3.INF
var frame_offset := Vector2.ZERO        # leaning the view off-centre (player 5's bubble covers the middle)


func setup(t: Pet, player_prefix: String, gpu_weather:=false) -> PetCamera:
	target = t
	_combat_focus.reset(t)
	_fight_frame.reset()
	_fight_look_left = 0.
	if not t.camera_rebase.is_connected(snap):t.camera_rebase.connect(snap)
	process_physics_priority = 100
	prefix = player_prefix
	_fight_slot = clampi(prefix.to_int(),1,5)
	arm = SpringArm3D.new()
	arm.spring_length = distance
	arm.margin = 0.3
	var probe := SphereShape3D.new(); probe.radius = 0.3
	arm.shape = probe
	_ride_probe.radius = .64
	_ride_query.shape = _ride_probe
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.add_to_group("player_cam")                                         # (speech bubbles size themselves to these)
	arm.add_child(cam)                                                    # (set_view sets the lens)
	arm.set_physics_process_internal(false)                               # (_place_eye puts the camera where it goes: the arm just holds it)
	_eye_probe.radius = EYE_ROOM
	_eye_query.shape = _eye_probe
	set_view(int(SaveGame.get_setting("camera")))
	_snowfall(gpu_weather)
	# The CanvasLayer belongs to this camera SubViewport only.
	var lens := CanvasLayer.new()
	lens.layer = 12
	add_child(lens)
	_screen_impact = SCREEN_IMPACT.new().setup(target,cam,self)
	lens.add_child(_screen_impact)
	_screen_impact.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return self


## Shoulder, Adventure, Low, Normal or High (see VIEWS).
func set_view(i: int) -> void:
	view = clampi(i, 0, VIEWS.size() - 1)
	var v: Array = VIEWS[view]
	pivot_h = v[1] if v[1] > 0.0 else (target.body_h * 0.85 if target else 0.9)
	pitch = v[2]; distance = v[3]; side = v[4]
	if cam:
		var authored: float = v[5] if v.size() > 5 else 62.0
		if not _lens_initialized:
			_lens_bias = planned_lens(authored,distance)-authored
			_lens_initialized = true
		else:
			# Keep the current optical angle as the existing framing preset
			# changes; the next frames settle toward its own requested lens.
			_lens_bias = clampf(cam.fov-authored,0.0,LENS_WIDE-authored)
		cam.fov = authored+_lens_bias


## Snow falling round this player wherever they go: big soft flakes close by, a fine haze further out,
## and every so often a gust that sends it all sideways.
var flakes
var haze
var gust_t := 0.0


var wind_fx: WindFx
var glints
var lantern_air: MultiMeshInstance3D
static var _snow_textures: Dictionary = {}
var weather_snow_alpha := 0.85
var weather_glint_color := Color(1.0, 1.0, 1.0, 0.85)
var _outside_far := 0.0
const SUBTERRANEAN_LIGHT := preload("res://scripts/subterranean_lighting.gd")
var _cave_blend := 0.0
var _mine_light_blend := 0.0
var _gloom_there := 1.0      # how dark that cave is: 1 is the mine (Weather.gloom)
var _cave_environment: Environment
var _cave_source: Environment
var _bog_blend := 0.0
var _indoors := 0.0                 # in a house: no snow in front of the lens
var _cliff_blend := 0.0
var _gloom_blend := 0.0


func _snowfall(gpu_weather:=false) -> void:
	var layer := LANTERN_AIR.private_layer(prefix)
	cam.cull_mask = (cam.cull_mask & ~LANTERN_AIR.PRIVATE_MASK) | layer
	cam.set_cull_mask_value(BEE_VIEW.LAYER, false)
	# Layer 19 is reserved for the cave theft cinematic only. Ordinary
	# split-seat and LAN play cameras must never see its private props.
	cam.set_cull_mask_value(19,false)
	# Tighter staggered depth bands read denser without more active flakes.
	flakes = _flakes(252, Vector3(11.5, 1.9, 11.5), 0.061, 1.22)
	flakes.position.y = 6.6
	haze = _flakes(540, Vector3(29, 2.4, 29), 0.029, 1.94)
	haze.position.y = 11.3
	lantern_air = LANTERN_AIR.new().build(layer)
	add_child(lantern_air)
	# the wind you can see: powder streaming along the ground, billows in the gusts, tumbling clumps
	wind_fx = WindFx.new().setup(target, layer, gpu_weather)
	add_child(wind_fx)
	# sparkles: tiny ice crystals hanging in the air, drifting slowly on the wind and twinkling as they turn
	glints = _flakes(112, Vector3(10, 3.5, 10), 0.045, 0.15)
	glints.position = Vector3(0, 0.6, 0)
	glints.lifetime = 5.0
	glints.preprocess = 5.0
	glints.spread = 180
	glints.initial_velocity_min = 0.02
	glints.initial_velocity_max = 0.15
	glints.damping_min = 0.4; glints.damping_max = 0.8
	var gm := glints.mesh.surface_get_material(0) as StandardMaterial3D
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = _snow_tex(&"crystal")
	var tw := Gradient.new()                                      # a twinkle or two in each crystal's life
	tw.set_color(0, Color(1, 1, 1, 0))
	tw.add_point(0.18, Color(1, 1, 1, 0.1)); tw.add_point(0.24, Color(1.0, 1.0, 0.95, 1.0)); tw.add_point(0.3, Color(1, 1, 1, 0.12))
	tw.add_point(0.62, Color(0.9, 0.95, 1.0, 0.1)); tw.add_point(0.68, Color(0.85, 0.95, 1.0, 1.0)); tw.add_point(0.75, Color(1, 1, 1, 0.1))
	tw.set_color(tw.get_point_count() - 1, Color(1, 1, 1, 0))
	glints.color_ramp = tw
	gm.vertex_color_use_as_albedo = true
	for p in [flakes, haze, glints]:
		p.layers = layer
	flakes=WEATHER_PARTICLES.promote(flakes,gpu_weather)
	haze=WEATHER_PARTICLES.promote(haze,gpu_weather)
	glints=WEATHER_PARTICLES.promote(glints,gpu_weather)


func _flakes(n: int, box: Vector3, size: float, fall: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	GameGraphics.mark_snow_shadow(p)
	p.amount = n
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3(0, -1, 0)
	p.spread = 15
	p.initial_velocity_min = fall * 0.6
	p.initial_velocity_max = fall
	p.gravity = Vector3(0, -0.4, 0)
	p.damping_min = 0.2; p.damping_max = 0.6
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.5
	p.angular_velocity_min = -90; p.angular_velocity_max = 90
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.85)
	mat.albedo_texture = _snow_tex(&"soft" if size < 0.04 else &"flake")
	q.material = mat
	p.mesh = q
	p.position = Vector3(0, 9, 0)
	add_child(p)
	return p


## One copy of each small look-up texture, shared by all local views.
func _snow_tex(kind: StringName) -> ImageTexture:
	if _snow_textures.has(kind):
		return _snow_textures[kind]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := (Vector2(x, y) - Vector2(15.5, 15.5)) / 15.5
			var r := d.length()
			var alpha := 0.0
			match kind:
				&"crystal":
					var core := 1.0 - smoothstep(0.0, 0.34, r)
					var u := (1.0 - smoothstep(0.025, 0.11, absf(d.x))) * (1.0 - smoothstep(0.0, 1.0, absf(d.y)))
					var v := (1.0 - smoothstep(0.025, 0.11, absf(d.y))) * (1.0 - smoothstep(0.0, 1.0, absf(d.x)))
					alpha = clampf(core + maxf(u, v) * 0.72, 0.0, 1.0)
				&"flake":
					var edge := 0.77 + cos(atan2(d.y, d.x) * 6.0) * 0.093
					alpha = 1.0 - smoothstep(0.13, edge, r)
				_:
					alpha = 1.0 - smoothstep(0.0, 0.94, r)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	var texture := ImageTexture.create_from_image(img)
	_snow_textures[kind] = texture
	return texture


func _gusts(dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	if wind == null or flakes == null:
		return
	# The mine is a sealed layer below the map. A shorter far plane there
	# keeps the surface world out of this view, even in local split-screen.
	var below := Weather.underground(target.global_position)
	# The Bee Cave has a real skylight. Keep it and the entire ramp in
	# range, and release the shorter view well before the tunnel mouth.
	var feet := target.global_position
	var hive := feet.y < -42.0 and BeeCavePassage.protects_fall(feet)
	var enclosed := below or hive or target.bubble_visit != null or target.has_meta("dungeon_visual_lease") or is_instance_valid(target._wonderland_test_visit())
	if enclosed and _outside_far == 0.0:
		_outside_far = cam.far
		cam.far = minf(cam.far,140.0)
	elif not enclosed and _outside_far > 0.0:
		cam.far = _outside_far
		_outside_far = 0.0
	var feet_cover: float = 1.0 if below else wind.shelter_at(target.global_position)
	var eye_below := Weather.underground(cam.global_position)
	var eye_cover: float = 1.0 if eye_below else wind.shelter_at(cam.global_position)
	if below: _gloom_there = lerpf(_gloom_there, Weather.gloom(target.global_position), 1.0 if _cave_blend < 0.05 else 1.0 - exp(-dt * 5.0))
	elif _cave_blend < 0.05: _gloom_there = 1.0
	var mine_target := (0.0 if not below else 0.76) + (0.24 if eye_below else 0.0)
	_mine_light_blend = lerpf(_mine_light_blend, mine_target, 1.0 - exp(-dt * 5.0))
	_cave_blend = lerpf(_cave_blend, feet_cover * 0.72 + eye_cover * 0.28, 1.0 - exp(-dt * 5.0))
	var cover := smoothstep(0.14, 0.94, _cave_blend)
	var foot_mist := HoneyBog.vapor_zone(target.global_position)
	var eye_mist := HoneyBog.vapor_zone(cam.global_position)
	var bog := (foot_mist * 0.84 + eye_mist * 0.16) * (1.0 - cover)
	_bog_blend = lerpf(_bog_blend, bog, 1.0 - exp(-dt * 2.9))
	var squalls := get_tree().get_first_node_in_group("jade_cliff_squalls")
	var local_cliff := 0.0
	if squalls != null and cover < 0.55:
		local_cliff = squalls.exposure_at(target.global_position)*0.79 			+ squalls.exposure_at(cam.global_position)*0.21
	_cliff_blend = lerpf(_cliff_blend,local_cliff,1.0-exp(-dt*2.1))
	var canopy:=get_tree().get_first_node_in_group("gloom_ashen_ceiling")
	var ash_cover := 0.0
	if canopy != null and cover < 0.45:
		ash_cover=canopy.cover_at(target.global_position)*0.76+canopy.cover_at(cam.global_position)*0.24
	_gloom_blend=lerpf(_gloom_blend,ash_cover,1.0-exp(-dt*2.75))
	_local_view(cover * _gloom_there, _bog_blend, _cliff_blend, _gloom_blend, _mine_light_blend * _gloom_there)
	var local_melt := Paths.thermal(target.global_position)
	_indoors = lerpf(_indoors, 1.0 if wind.indoors(cam.global_position) else 0.0, 1.0 - exp(-dt * 6.0))
	var air := (1.0 - _indoors) * (0.0 if target.bubble_visit else 1.0 - smoothstep(0.02, 0.64, _cave_blend)) * (1.0 - maxf(_gloom_blend * 0.97, maxf(_bog_blend * 0.94, local_melt * 0.91)))
	if target.has_meta("dungeon_visual_lease") or is_instance_valid(target._wonderland_test_visit()):air=0.0
	for particle in [flakes, haze, glints]:
		var layer_alpha := (weather_glint_color.a if particle == glints else weather_snow_alpha) * air
		particle.emitting = layer_alpha > 0.025
		var material := WEATHER_PARTICLES.mesh(particle).surface_get_material(0) as StandardMaterial3D
		if particle == glints:
			var color := weather_glint_color
			color.a *= air
			material.albedo_color = color
		else:
			material.albedo_color.a = weather_snow_alpha * air
	var w: Vector3 = wind.at(target.global_position)
	WEATHER_PARTICLES.gravity(flakes,w * 0.35 + Vector3(0, -0.4, 0))                    # flakes ride the wind
	WEATHER_PARTICLES.gravity(haze,w * 0.45 + Vector3(0, -0.3, 0))
	WEATHER_PARTICLES.gravity(glints,w * 0.12 + Vector3(0, -0.02, 0))                  # sparkles drift, slowly
	if lantern_air:
		lantern_air.tick(dt, cam.global_position, target.global_position, weather_snow_alpha * air, w)


# Each camera has its own atmosphere; one player can be in the Bog while
# another is outside or in the cave. No shared sky, weather or light gets mutated.
func _local_view(blend: float, bog: float, cliff := 0.0, gloomy := 0.0, mine := 0.0) -> void:
	if is_instance_valid(target) and target.has_meta("dungeon_visual_lease"):return
	var wonder=target._wonderland_test_visit() if is_instance_valid(target) else null
	if is_instance_valid(wonder):
		cam.environment=wonder.environment_for(target)
		return
	# Review-only mirror owns only this real target camera. Hall lease remains ahead.
	if target.has_meta("xianhe_mirror_review") and target.has_meta("xianhe_mirror_review_environment"):
		cam.environment=target.get_meta("xianhe_mirror_review_environment");return
	if target.has_meta("fengxi_mirror_review") and target.has_meta("fengxi_mirror_review_environment"):
		cam.environment=target.get_meta("fengxi_mirror_review_environment");return
	var mirror_env=target.get_meta("niu_mirror_review_environment") if target.has_meta("niu_mirror_review_environment") else null
	if target.has_meta("niu_mirror_review") and mirror_env is Environment:
		cam.environment=mirror_env;return
	if blend <= 0.001 and bog <= 0.001 and cliff <= 0.001 and gloomy <= 0.001 and mine <= 0.001:
		cam.environment = null
		return
	var world := cam.get_world_3d()
	if world == null or world.environment == null:
		return
	var outside := world.environment
	if _cave_environment == null or outside != _cave_source:
		_cave_source = outside
		_cave_environment = outside.duplicate() as Environment
		cam.environment = _cave_environment
	elif cam.environment == null:
		cam.environment = _cave_environment
	if _cave_environment.ssr_enabled != outside.ssr_enabled:
		_cave_environment.ssr_enabled = outside.ssr_enabled
	# Regional environment is cached and reused. Keep the actual local
	# renderer options current even after leaving/re-entering a region.
	_cave_environment.glow_enabled = outside.glow_enabled
	_cave_environment.ssao_enabled = outside.ssao_enabled
	_cave_environment.ssil_enabled = outside.ssil_enabled
	var deep_court := 0.0
	if blend > 0.01:
		var rel := target.global_position - Valley.CAVE
		deep_court = blend * (1.0-smoothstep(44.0,58.0,Vector2(rel.x,rel.z).length()))
	Valley.QUEEN_CAVE.air_for(_cave_environment, target.global_position, blend)
	SUBTERRANEAN_LIGHT.apply(_cave_environment, outside, blend, mine, deep_court)
	_cave_environment.tonemap_exposure = outside.tonemap_exposure * lerpf(1.0, 0.95, blend) * lerpf(1.0,0.94,deep_court)
	_cave_environment.background_energy_multiplier = outside.background_energy_multiplier
	_cave_environment.fog_enabled = outside.fog_enabled
	_cave_environment.fog_mode = Environment.FOG_MODE_DEPTH if maxf(bog,maxf(cliff,gloomy)) > 0.01 else outside.fog_mode
	_cave_environment.fog_density = outside.fog_density * lerpf(1.0, 0.17, blend)
	_cave_environment.fog_light_color = outside.fog_light_color.lerp(Color(0.67, 0.45, 0.27), blend * 0.48)
	_cave_environment.fog_sky_affect = outside.fog_sky_affect
	_cave_environment.fog_light_energy = outside.fog_light_energy
	_cave_environment.fog_sun_scatter = outside.fog_sun_scatter
	if bog > 0.01:
		# Everything further off is in the honey's gold (honey_bog.gd vapor_zone: thickest by the cave). Near you it's clear; the smoke
		# you can see rolling about is honey_haze.gd. The banks of it drift, so the clear part breathes as you walk.
		var p := target.global_position
		var banks := 0.5 + 0.5 * sin(p.x * 0.21 + sin(p.z * 0.17) * 1.96)
		var opacity := smoothstep(0.02, 0.94, bog)
		var day := clampf(outside.fog_light_color.get_luminance() / 0.72, 0.16, 1.0)
		_cave_environment.fog_enabled = true
		_cave_environment.fog_depth_begin = lerpf(6.0, 11.0, banks) + distance
		_cave_environment.fog_depth_end = lerpf(150.0, lerpf(78.0, 96.0, banks), opacity)
		_cave_environment.fog_depth_curve = 0.9
		_cave_environment.fog_density = lerpf(outside.fog_density * 9.0, 0.74, opacity)
		_cave_environment.fog_light_color = outside.fog_light_color.lerp(Color(0.96, 0.76, 0.44) * day, minf(1.0, opacity * 1.32))
		_cave_environment.fog_light_energy = lerpf(outside.fog_light_energy, 0.92, opacity)
		_cave_environment.fog_sun_scatter = 0.18 * opacity
		_cave_environment.fog_sky_affect = lerpf(outside.fog_sky_affect, 0.62, opacity)
		_cave_environment.ambient_light_energy *= lerpf(1.0, 0.92, opacity)
	elif gloomy > 0.015 and blend < 0.53:
		var ash:=smoothstep(0.0,0.94,gloomy)
		_cave_environment.background_energy_multiplier = outside.background_energy_multiplier*lerpf(1.0,0.20,ash)
		_cave_environment.ambient_light_energy *= lerpf(1.0,0.31,ash)
		_cave_environment.tonemap_exposure *= lerpf(1.0,0.86,ash)
		_cave_environment.fog_enabled = true
		_cave_environment.fog_depth_begin = 7.5+distance*0.66
		_cave_environment.fog_depth_end = lerpf(175.0,86.0,ash)
		_cave_environment.fog_depth_curve = 0.91
		_cave_environment.fog_density = lerpf(outside.fog_density*6.0,0.39,ash)
		_cave_environment.fog_light_color = outside.fog_light_color.lerp(Color(0.31,0.25,0.22),ash*0.88)
		_cave_environment.fog_light_energy=lerpf(outside.fog_light_energy,0.61,ash)
		_cave_environment.fog_sky_affect=lerpf(outside.fog_sky_affect,0.70,ash)
	elif cliff > 0.02 and blend < 0.50:
		var whiten := smoothstep(0.025,0.90,cliff)
		_cave_environment.fog_enabled = true
		_cave_environment.fog_depth_begin = 4.1 + distance*0.63
		_cave_environment.fog_depth_end = lerpf(110.0,31.0,whiten)
		_cave_environment.fog_depth_curve = 1.08
		_cave_environment.fog_density = lerpf(outside.fog_density*7.0,0.72,whiten)
		_cave_environment.fog_light_color = outside.fog_light_color.lerp(Color(0.72,0.79,0.87),whiten*0.83)
		_cave_environment.fog_light_energy = lerpf(outside.fog_light_energy,0.84,whiten)
		_cave_environment.fog_sun_scatter = 0.18
		_cave_environment.fog_sky_affect = lerpf(outside.fog_sky_affect,0.76,whiten)
	_cave_environment.adjustment_brightness = outside.adjustment_brightness
	_cave_environment.adjustment_saturation = outside.adjustment_saturation
	_cave_environment.adjustment_contrast = outside.adjustment_contrast


## Point at another pet (solo play, switching).
func follow(t: Pet) -> void:
	# A former companion can still be camera-faded when the player switches.
	if not t.death_active and not t.fainted:
		t.fade(0.0)
	if is_instance_valid(_screen_impact): _screen_impact.bind_target(t)
	if is_instance_valid(target) and target.camera_rebase.is_connected(snap):target.camera_rebase.disconnect(snap)
	target = t
	_combat_focus.reset(t)
	_fight_frame.reset()
	_fight_look_left = 0.
	if not t.camera_rebase.is_connected(snap):t.camera_rebase.connect(snap)
	_ride = null; _ride_mix = 0.0; _ride_restore_pitch = false
	_reset_rail()
	_reset_target_sample(t.global_position)
	if VIEWS[view][1] < 0.0:
		pivot_h = t.body_h * 0.85                                       # (the new pet's ear height)
	yaw = atan2(-t.facing.x, -t.facing.z)
	# A switched pet may replace an old one without changing the group count.
	# Refresh exclusion RIDs before the first sweep from the new target.
	_eye_crowd = -1
	_steer_hold = 0.0
	if wind_fx:
		wind_fx.target = t


## A jolt (the shotgun going off).
func shake(seconds: float) -> void:
	shake_t = seconds


func snap() -> void:
	if is_instance_valid(_screen_impact): _screen_impact.rebase()
	if target:
		_combat_focus.reset(target)
		_fight_frame.reset()
		_fight_look_left = 0.
		_reset_rail()
		_reset_target_sample(target.global_position)
		global_position = target.global_position + Vector3(0, pivot_h, 0)
		yaw = atan2(-target.facing.x, -target.facing.z)
		_apply()
		_eye_reach = INF; _eye_side = INF
		_eye_crowd = -1
		_steer_hold = 0.0
		if is_inside_tree() and cam:
			_place_eye(0.0)


func _reset_target_sample(at: Vector3) -> void:
	_previous_target = at
	_current_target = at


func _physics_process(_dt: float) -> void:
	if not is_instance_valid(target):
		return
	_rail_burst=_contact_rail_burst(_dt)
	var at := target.global_position
	# Over 27 m/s is still continuous platform motion at 60 Hz, not a teleport.
	# Use the actual deck, not its speed-line threshold, for sampling.
	var max_step_sq:=.74*.74 if is_instance_valid(_rail_body) else MAX_SAMPLE_STEP_SQ
	if not _current_target.is_finite() or _current_target.distance_squared_to(at) > max_step_sq:
		_reset_target_sample(at)       # respawn, scripted move or fast correction: do not sweep through walls
		return
	_previous_target = _current_target
	_current_target = at


func _reset_rail() -> void:
	_rail_body = null
	_rail_shuttle = null
	_rail_grace = 0.0
	_rail_mix = 0.0
	_rail_feel = 0.0
	_rail_burst = 0.0
	_rail_follow_at = Vector3.INF
	_rail_manual = false
	_rail_restore_pitch = false


func _contact_rail_burst(dt: float) -> float:
	var body: AnimatableBody3D
	if target.is_on_floor() and not target.fainted and not target.frozen:
		for i in target.get_slide_collision_count():
			var hit:=target.get_slide_collision(i)
			if hit.get_normal().dot(Vector3.UP)<.65:
				continue
			var deck:=hit.get_collider() as AnimatableBody3D
			if is_instance_valid(deck) and deck.name==&"RollingOreWagon" and deck.get_parent().has_method("anime_intensity"):
				body=deck
				break
	if is_instance_valid(body):
		if body != _rail_body:
			_rail_follow_at=Vector3.INF
			_rail_manual=false
			_rail_pitch_before=pitch
			_rail_restore_pitch=false
		_rail_body=body
		_rail_shuttle=body.get_parent()
		_rail_grace=RAIL_CONTACT_GRACE
	elif is_instance_valid(_rail_body) and not target.fainted and not target.frozen:
		# A platform contact may disappear for a tick at a lip or while
		# changing slope. Keep only the rider still physically in its basin.
		_rail_grace=maxf(0.,_rail_grace-dt)
		var local:=_rail_body.to_local(target.global_position)
		if _rail_grace>0. and absf(local.x)<1.05 and absf(local.z)<1.84 and absf(local.y-.68)<.36:
			return float(_rail_shuttle.anime_intensity())
	if not is_instance_valid(body):
		if is_instance_valid(_rail_body):
			_rail_restore_pitch=not _rail_manual
		_rail_body=null
		_rail_shuttle=null
		_rail_follow_at=Vector3.INF
		_rail_grace=0.0
		return 0.0
	return float(_rail_shuttle.anime_intensity())


## When riding hands-free, use the cart's actual direction of travel; the
## pet's stance may be sideways from boarding, which is not travel heading.
## Reverse journeys are explicit; do not flip at the stationary arrival.
func _rail_shot(dt: float, on_rail: bool, aimed: bool, has_grip: bool) -> void:
	if aimed or has_grip:
		if on_rail:_rail_manual=true
		_rail_restore_pitch=false
		return
	if not on_rail:
		if _rail_restore_pitch:
			pitch=lerpf(pitch,_rail_pitch_before,1.-exp(-dt*5.0))
			if absf(pitch-_rail_pitch_before)<.002:
				pitch=_rail_pitch_before
				_rail_restore_pitch=false
		return
	if _rail_manual or idle_look<.45 or not bool(_rail_shuttle.get("is_traveling")):
		return
	var dir:=_rail_body.global_basis.z * (1.0 if int(_rail_shuttle.get("current_stop"))==0 else -1.0)
	var goal_yaw:=atan2(-dir.x,-dir.z)
	var goal_pitch:=clampf(_rail_pitch_before,-.26,-.08)
	# Preserve the authored waterfall reveal, but blend it into one shot
	# instead of composing two competing yaw controls each render frame.
	if _rail_shuttle.has_meta("waterfall_show") and _rail_shuttle.has_meta("waterfall_section"):
		var section:Vector2=_rail_shuttle.get_meta("waterfall_section")
		var z:=target.global_position.z
		var blend:float=smoothstep(section.x,section.x+8.,z)*(1.-smoothstep(section.y-8.,section.y,z))
		if blend>.01:
			var focus:Vector3=_rail_shuttle.get_meta("waterfall_show")
			var sight:=focus-(target.global_position+Vector3.UP*pivot_h)
			goal_yaw=lerp_angle(goal_yaw,atan2(-sight.x,-sight.z),blend*.72)
			goal_pitch=lerpf(goal_pitch,clampf(atan2(sight.y,Vector2(sight.x,sight.z).length()),-.14,.22),blend)
	# Exponential ease with a capped angular speed prevents abrupt turns at
	# sharp curves or the 180-degree transition onto the opposite journey.
	yaw+=clampf(angle_difference(yaw,goal_yaw)*(1.-exp(-dt*2.4)),-dt*2.1,dt*2.1)
	pitch=lerpf(pitch,goal_pitch,1.-exp(-dt*2.0))


func _target_for_render() -> Vector3:
	# An idle-frame teleport (e.g. a doorway tween) can arrive after this tick.
	var at := target.global_position
	if not _current_target.is_finite() or not _current_target.is_equal_approx(at):
		_reset_target_sample(at)
	return _previous_target.lerp(_current_target, Engine.get_physics_interpolation_fraction())


## Pet._read_input uses view_yaw to turn left-stick / keyboard / touch
## intent into world movement, and facing is that movement direction. Feeding
## that facing straight back into yaw during a held rear or sideways move forms
## a feedback loop (at 180 degrees the shortest-angle turn can alternate sign).
## Hold the view for a camera-relative strafe/backpedal; genuine world-space
## movement and straight forward play retain the existing auto-follow.
func _can_recenter(dt: float) -> bool:
	if target.face_pose and target.face_pose.action=="spicy":
		_steer_hold=STEER_SETTLE
		return false
	if not target.controlled or not target.forced.is_empty():
		_steer_hold = 0.0
		return true
	var steering := Vector2.ZERO if target.menu_input_blocked else Input.get_vector(prefix + "left", prefix + "right", prefix + "up", prefix + "down")
	# InputMap already applies the movement deadzone, including touch input.
	if steering != Vector2.ZERO and (steering.y >= 0.0 or absf(steering.x) >= 0.001):
		_steer_hold = STEER_SETTLE
		return false
	# Input can release between physics ticks, leaving the old rear-facing
	# velocity for another render. Don't turn for that stale one-frame sample.
	_steer_hold = maxf(0.0, _steer_hold - dt)
	return _steer_hold <= 0.0


func sync_bee_latis_view() -> void:
	if not is_instance_valid(target) or not target.has_meta("dungeon_visual_lease"):BEE_VIEW.apply_view(cam,target)


func _process(dt: float) -> void:
	sync_bee_latis_view()
	if not is_instance_valid(target):
		return
	if not active:
		_combat_focus.reset(target)
		_fight_frame.reset()
		_fight_look_left = 0.
		global_position = target.global_position + Vector3(0, pivot_h, 0)
		return
	var look := Vector2.ZERO if menu_input_blocked else Input.get_vector(prefix + "look_left", prefix + "look_right", prefix + "look_up", prefix + "look_down")
	var drag := Vector2.ZERO if menu_input_blocked else pending_drag                                              # a finger or the mouse: turn with it, one to one
	pending_drag = Vector2.ZERO
	var aimed := look.length() > 0.1 or drag != Vector2.ZERO
	_fight_look_left = maxf(0.,_fight_look_left-dt)
	if _combat_focus.active or (target.moves.footwork or target.moves.defense.braced(target.power_t)):
		_fight_look_left = 2.5
	var has_grip := not menu_input_blocked and (touch_look_held or (prefix == "p1_" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)))
	var ferry := target.get_meta("dolphin_ride",null) as Node3D if target.has_meta("dolphin_ride") else null
	if is_instance_valid(ferry) and not ("at_stop" in ferry): ferry = null       # (carried by something that isn't a dolphin: the wind at the flying club)
	var handed_off := false
	if is_instance_valid(ferry) and ferry != _ride:
		_ride = ferry
		_ride_pitch_before = pitch
		_ride_restore_pitch = false
		_ride_manual = false
	elif not is_instance_valid(ferry) and is_instance_valid(_ride):
		_ride_restore_pitch = not _ride_manual
		_ride = null
		handed_off = true
	var ferry_progress := clampf(float(_ride.get("flying")),0.,1.) if is_instance_valid(_ride) else 0.0
	var panoramic := smoothstep(.015,.24,ferry_progress)*(1.-smoothstep(.73,.98,ferry_progress))
	_ride_mix = lerpf(_ride_mix,panoramic,1.-exp(-dt*5.0))
	if aimed or has_grip:
		if is_instance_valid(_ride):
			_ride_manual = true
		_ride_restore_pitch = false
		if aimed:
			var rate := 1.
			if _fight_look_left>0. and not is_instance_valid(_ride) and not is_instance_valid(_rail_body):
				rate = FIGHT_PREFS.RATES[FIGHT_PREFS.read(_fight_slot,"aim")]
				_fight_look_left = 2.5
			yaw -= (look.x * 2.8 * dt + drag.x * DRAG_YAW)*rate
			pitch = clampf(pitch - (look.y * 1.7 * dt + drag.y * DRAG_PITCH)*rate, -1.1, 0.35)
		# A stationary touch still holds the shot rather than steering back.
		idle_look = 0.0
	else:
		idle_look += dt
		if is_instance_valid(_ride) and not _ride_manual:
			var dir := _ride.global_basis.z
			var from_behind := atan2(-dir.x,-dir.z)
			# One measured sweep: behind the vessel on departure, out
			# over the valley mid-flight, back in behind it at the berth.
			var side_of_trip := -1.0 if int(_ride.get("at_stop"))==0 else 1.0
			var arc := side_of_trip * lerpf(.25,1.17,smoothstep(.11,.62,ferry_progress))*panoramic
			yaw = lerp_angle(yaw,from_behind+arc,1.-exp(-dt*2.7))
			pitch = lerpf(pitch,lerpf(_ride_pitch_before,-.30,panoramic),1.-exp(-dt*3.1))
		elif _ride_restore_pitch:
			pitch = lerpf(pitch,_ride_pitch_before,1.-exp(-dt*6.0))
			if absf(pitch-_ride_pitch_before)<.002:
				pitch = _ride_pitch_before
				_ride_restore_pitch = false
	# Walking recenter never competes with the ride's own tangent camera.
	var flat := Vector2(target.velocity.x, target.velocity.z)
	var on_rail:=is_instance_valid(_rail_body) and not is_instance_valid(_ride)
	_rail_mix=lerpf(_rail_mix,1.0 if on_rail else 0.0,1.-exp(-dt*8.0))
	var can_recenter := _can_recenter(dt)
	var steer := Input.get_vector(prefix+"left",prefix+"right",prefix+"up",prefix+"down") if not menu_input_blocked else Vector2.ZERO
	var fight_view := FIGHT_PREFS.read(_fight_slot,"view")
	var focus_blocked := fight_view == 2 or menu_input_blocked or on_rail or _rail_mix>=.05 or is_instance_valid(_ride) or _ride_mix>.05
	var focus_turn: float = _combat_focus.step(target,dt,yaw,steer,aimed or has_grip,focus_blocked)
	yaw += focus_turn
	if not _combat_focus.active and _combat_focus.retreat_left <= 0. and not on_rail and _rail_mix<.05 and not is_instance_valid(_ride) and idle_look > RECENTER_AFTER and flat.length() > 2.0 and can_recenter:
		var behind := atan2(-target.facing.x, -target.facing.z)
		yaw = lerp_angle(yaw, behind, minf(1.0, 0.9 * dt))
	if not is_instance_valid(_ride):
		_rail_shot(dt,on_rail,aimed,has_grip)
	var render_at:=_target_for_render()
	if focus_blocked or target.bubble_visit or target.death_active or target.fainted or target.frozen:
		_fight_frame.reset()
		if fight_view!=2 or menu_input_blocked:_fight_look_left = 0.
	elif _combat_focus.active or _fight_frame.weight > 0.:
		var foe := _combat_focus.current() if _combat_focus.active else null
		_fight_frame.step(dt,render_at,foe,yaw,cam.get_viewport().get_visible_rect().size,fight_view==1)
	var want := render_at + Vector3(0, pivot_h + _ride_mix*2.8 + _rail_mix*.24, 0)
	if VIEWS[view][0] == "Adventure":
		# Platform impulses aren't ordinary running input. The existing
		# rail speed feel adds its own FOV & line effect below.
		ahead = ahead.lerp(Vector3(flat.x, 0, flat.y) * AHEAD * (1.-_rail_mix), minf(1.0, 2.0 * dt))
		want += ahead * (1.-_fight_frame.weight)
		_speed_feel(dt, flat.length()*(1.-_rail_mix))
	else:
		cam.fov = VIEWS[view][5]
	_update_exploration_lens(dt)
	_floor_rush(dt,not is_instance_valid(_ride))
	want += _fight_frame.offset * _fight_frame.weight
	cam.fov = lerpf(_fight_frame.fov(cam.fov),65.0,_ride_mix)
	if target.bubble_visit:
		cam.fov = 71.0
		want -= ahead
		want.y += .43
		if speed_lines:
			speed_lines.hide()
	# The landing moves the pet from saddle to platform. Rebase the
	# spring-arm origin there rather than dragging it through the dock wall.
	if handed_off:
		global_position = want
	elif on_rail:
		# Carry the camera's *existing* smoothed offset with the interpolated
		# rider position. Smooth only changes to that offset; do not lag a
		# 27 m/s train by the ordinary walking time constant.
		if _rail_follow_at.is_finite():
			var travel:=render_at-_rail_follow_at
			if travel.length()<=maxf(1.0,dt*36.0+.55):
				global_position += travel
			else:
				global_position = want
		_rail_follow_at=render_at
		global_position=global_position.lerp(want,1.-exp(-dt*16.0))
	else:
		_rail_follow_at=Vector3.INF
		global_position = global_position.lerp(want, minf(1.0, (22.0 if is_instance_valid(_ride) else 10.0) * dt))
	_gusts(dt)
	_apply()
	_ferry_camera_clearance()
	if not _ride_sweeping:
		_place_eye(dt)
	target.view_yaw = yaw
	_show_peripheral_banter(dt)


## (Adventure) The faster they go, the further back the camera pulls. The
## original speed lens still provides the far/transport baseline; the close
## exploration lens above it gives a wide view at walking distance.
## A charge/glide retains the authored speed-line effect.
var rush := 0.0                        # 0 walking .. 1 flat out
var speed_lines: MeshInstance3D
const CLOSE := 3.0                     # walking distance
const FAR := 5.6                       # flat-out distance
const WIDE := 64.0                     # original flat-out lens (vertical degrees)
func _speed_feel(dt: float, spd: float) -> void:
	var top: float = target.speed if "speed" in target else 6.5
	var want := clampf((spd - top * 0.45) / (top * 0.6), 0.0, 1.0)
	if target.get("charging") and target.charging > 0.0 or target.get("glide") and target.glide > 0.0:
		want = 1.2                                                         # (a charge or a glide: the big rush)
	rush = lerpf(rush, want, minf(1.0, dt * (2.5 if want > rush else 1.2)))   # (quick to rush out, slow to settle)
	distance = lerpf(CLOSE, FAR, clampf(rush, 0.0, 1.0))
	cam.fov = lerpf(VIEWS[view][5], WIDE, clampf(rush, 0.0, 1.2))

	_show_speed_lines(clampf((rush-0.65)/0.45,0.0,1.0),0.0)


## Native Camera3D rectilinear lens: near edges have a natural wide-angle
## perspective stretch without a distortion pass, UI warp or extra viewport.
## planned_distance is the intended dolly/preset, never the collision solution,
## so brushing a rock or wall cannot pulse the FOV.
static func planned_lens(authored: float, planned_distance: float) -> float:
	var close := 1.0-smoothstep(LENS_NEAR,LENS_NEUTRAL_DISTANCE,planned_distance)
	var wide := lerpf(LENS_NORMAL,LENS_WIDE,close)
	var fade := 1.0-smoothstep(4.25,LENS_FULL_FAR,planned_distance)
	return lerpf(authored,maxf(authored,wide),fade)


func _update_exploration_lens(dt:float) -> void:
	var authored:=cam.fov
	# The solved rail shot is an intentional compact cinematic, not user
	# zoom. Fade back to its original lens before rail burst/ferry/bubble
	# overrides, without a hard jump as the player boards or dismounts.
	var transport := maxf(_rail_mix,1.0 if is_instance_valid(_ride) else _ride_mix)
	var desired := (planned_lens(authored,distance)-authored)*(1.0-transport)
	_lens_bias=move_toward(_lens_bias,desired,LENS_RATE*maxf(0.0,dt))
	cam.fov=minf(LENS_WIDE,authored+_lens_bias)


func _floor_rush(dt: float, allow_rail: bool) -> void:
	var burst:=_rail_burst if allow_rail else 0.0
	_rail_feel=lerpf(_rail_feel,burst,1.0-exp(-dt*(7.5 if burst>_rail_feel else 10.0)))
	var is_adventure: bool=VIEWS[view][0]=="Adventure"
	if _rail_feel>.001:
		cam.fov=minf(cam.fov+12.0*_rail_feel,76.0)
		if is_adventure:
			distance+=.62*_rail_feel
	_show_speed_lines(maxf(_rail_feel,clampf((rush-.65)/.45,0.0,1.0) if is_adventure else 0.0),_rail_feel)


func _show_speed_lines(k: float, rail: float) -> void:
	if speed_lines==null and k<=.01:
		return
	if speed_lines == null:
		speed_lines = MeshInstance3D.new(); speed_lines.name = "SpeedLines"
		var q := QuadMesh.new(); q.size = Vector2(4.0, 2.4)
		speed_lines.mesh = q
		# Every split-screen camera shares World3D; parentage alone does not
		# stop another player from rendering this near-camera quad.
		speed_lines.layers = LANTERN_AIR.private_layer(prefix)
		speed_lines.material_override = _lines_material()
		speed_lines.position = Vector3(0, 0, -0.6)
		speed_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cam.add_child(speed_lines)
	speed_lines.visible = k > 0.01
	speed_lines.set_instance_shader_parameter("amount", k)
	speed_lines.set_instance_shader_parameter("rail", rail)


static var _lines: ShaderMaterial
static func _lines_material() -> ShaderMaterial:
	if _lines:
		return _lines
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, cull_disabled, shadows_disabled;
instance uniform float amount = 0.0;
instance uniform float rail = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.x *= 1.6;
	float r = length(p);
	float a = atan(p.y, p.x);
	float lane = floor(a * 40.0);
	float streak = step(mix(0.72,0.54,rail), h(lane + floor(TIME * 14.0)));            // which lines are showing this instant
	float along = fract(r * 1.5 - TIME * 3.0 + h(lane) * 7.0);
	float line = streak * smoothstep(0.0, 0.25, along) * (1.0 - smoothstep(0.25, 0.9, along));
	float edge = smoothstep(mix(0.55,0.68,rail), 1.15, r);                            // only round the edges: the middle stays clear
	vec3 ink = mix(vec3(0.83,0.95,1.0),vec3(1.0,0.53,0.21),step(0.72,h(lane + 3.0)));
	ALBEDO = mix(vec3(1.0),ink,rail) * line * edge * amount * mix(0.55,0.83,rail);
}
"""
	_lines = ShaderMaterial.new(); _lines.shader = sh
	return _lines


func _show_peripheral_banter(dt: float) -> void:
	if not Speech.peripheral_mode():
		if is_instance_valid(_banter):
			_banter.queue_free()
			_banter = null
		return
	_banter_check -= dt
	if _banter_check > 0.0:
		return
	_banter_check = 0.075
	var speaker: Pet
	var rank := -INF
	for p: Pet in get_tree().get_nodes_in_group("pet"):
		if not is_instance_valid(p.speech) or not p.speech.peripheral or p.fainted or not p.speech.speaking():
			continue
		var distance := p.global_position.distance_to(target.global_position)
		if p != target and distance > 11.0:
			continue
		if p.speech.revision <= int(_banter_seen.get(p.get_instance_id(),0)):
			continue
		_banter_seen[p.get_instance_id()] = p.speech.revision
		var priority := 16.0 if p == target else 11.0-distance
		if priority > rank:
			rank = priority
			speaker = p
	if speaker == null:
		return
	if not is_instance_valid(_banter):
		_banter = BANTER.new()
		_banter.name = "TouchBanter"
		add_child(_banter)
	_banter.call("pop_line",speaker.char_name,speaker.speech.text,speaker.speech.pace)


## Anyone else (Larry, mostly) standing right in front of this camera fades out so you can see past them.
func _see_past() -> void:
	if cam == null or not cam.is_inside_tree():
		return
	var eye := cam.global_position
	for p in get_tree().get_nodes_in_group("pet"):
		if not is_instance_valid(p) or not p.has_method("fade"):
			continue
		# A companion can acquire control during a switch while still faded.
		# Restore its opaque source surfaces before following it. Do not
		# interfere with the separate leaving/death animation.
		if p == target or p.controlled:
			if not p.death_active and not p.fainted:
				p.fade(0.0)
			continue
		if p.death_active or p.fainted:
			continue
		var center: Vector3 = p.global_position + Vector3.UP * 0.5
		var d: float = eye.distance_to(center)
		# Only a companion actually in the camera's path toward the
		# controlled actor should become transparent, not one off to a side.
		var toward: Vector3 = target.global_position + Vector3.UP * 0.5 - eye
		var along: float = (center - eye).dot(toward.normalized())
		var in_lane: bool = along > 0.0 and along < toward.length() and center.distance_to(eye + toward.normalized() * along) < 0.75
		p.fade(clampf((3.2 - d) / 1.6, 0.0, 0.75) if in_lane else 0.0)


func _apply() -> void:
	_see_past()
	rotation = Vector3(_fight_frame.pitch(pitch), yaw, 0)
	# Keep the express view compact inside the mine. The normal collision
	# sweeps still shorten this length further against real walls.
	var rail_distance:=lerpf(_fight_frame.distance(distance),minf(distance,3.25),_rail_mix)
	arm.spring_length = 5.9 if target.bubble_visit else rail_distance + _ride_mix * 18.0
	var lens_shift := 1.0 - _ride_mix
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - get_process_delta_time())
		var kick := shake_t * shake_t
		cam.h_offset = frame_offset.x*lens_shift + sin(shake_t * 46.0) * 0.16 * kick
		cam.v_offset = frame_offset.y*lens_shift + cos(shake_t * 39.0) * 0.12 * kick
	else:
		cam.h_offset = frame_offset.x*lens_shift
		cam.v_offset = frame_offset.y*lens_shift


## The normal spring camera remains unchanged on foot. During the
## wider view, use a sphere sweep from the current rider pivot instead
## of waiting one physics tick for a long spring-arm change to catch up.
func _ferry_camera_clearance() -> void:
	var sweeping := is_instance_valid(_ride) or _ride_mix > .012
	if sweeping != _ride_sweeping:
		_ride_sweeping = sweeping
		_eye_reach = maxf(_eye_reach, cam.global_position.distance_to(global_position))
		if sweeping:
			_ride_safe_eye = cam.global_position
			var exclusions: Array[RID] = [target.get_rid()]
			for wall in get_tree().get_nodes_in_group("invisible_traversal_wall"):
				if wall is CollisionObject3D:
					exclusions.append(wall.get_rid())
			_ride_query.exclude = exclusions
	if not sweeping:
		return
	var world := get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	var from := arm.global_position
	var back := global_basis.z.normalized()
	var reach := distance + _ride_mix*18.0
	_ride_query.collision_mask = arm.collision_mask
	_ride_query.motion = Vector3.ZERO
	# cast_motion does not report an obstacle already overlapping the
	# starting sphere. Move the pivot up clear before doing the sweep.
	var found := false
	for lift in 6:
		_ride_query.transform = Transform3D(Basis.IDENTITY,from)
		if space.intersect_shape(_ride_query,1).is_empty():
			found = true
			break
		from.y += .65
	if not found:
		if _ride_safe_eye.is_finite():
			cam.global_position = _ride_safe_eye
		return
	_ride_query.motion = back * reach
	var safe := space.cast_motion(_ride_query)
	var available := reach
	if safe.size() >= 2 and safe[0] < 1.0:
		available = maxf(0.0,reach*safe[0]-.15)
	cam.global_position = from + back*available
	_ride_safe_eye = cam.global_position


# ------------------------------------------------------------------ keeping the camera out of the mountain

const CAMERA_WALLS := preload("res://scripts/camera_walls.gd")
const EYE_ROOM := 0.27                 # clear air wanted all round the lens (m)
const EYE_LIFT := 0.6                  # over a bump in the ground this high, rise; over anything more, come in closer
var _eye_query := PhysicsShapeQueryParameters3D.new()
var _eye_probe := SphereShape3D.new()
var _eye_reach := INF                  # how far back it is now (comes in at once, eases back out)
var _eye_side := INF                   # and how far to the side
var _eye_crowd := -1
var _land: Node


## Where the camera goes: from the pet's chest up to the point it looks from, out over the shoulder, then back; each leg
## swept through the solid world with a ball of clear air round it, so nothing it passes can end up between you and the
## pet, or round the lens. Then the ground as it's DRAWN: the crags stand up to a metre proud of the solid shape.
func _place_eye(dt: float) -> void:
	var world := get_world_3d()
	if world == null or not is_instance_valid(target):
		return
	var space := world.direct_space_state
	_eye_query.collision_mask = arm.collision_mask | CAMERA_WALLS.LAYER
	var crowd := get_tree().get_node_count_in_group("pet") + get_tree().get_node_count_in_group("invisible_traversal_wall")
	if crowd != _eye_crowd:
		_eye_crowd = crowd
		var skip: Array[RID] = []
		for group in ["pet", "invisible_traversal_wall"]:
			for n in get_tree().get_nodes_in_group(group):
				if n is CollisionObject3D:
					skip.append(n.get_rid())
		_eye_query.exclude = skip
	var chest := _target_for_render() + Vector3.UP * clampf(target.body_h * 0.55, 0.35, 1.1)
	var pivot := _reach_out(space, chest, global_position)
	var right := global_basis.x.normalized()
	# Over-the-shoulder offset squeezes against tunnel sides at bends;
	# blend toward the deck center, preserving all world collision sweeps.
	var rail_side:=side*(1.-_fight_frame.weight*.9)*lerpf(1.0,.15,_rail_mix)
	var aside := _reach_out(space, pivot, pivot + right * rail_side)
	var got := (aside - pivot).dot(right)
	_eye_side = got if absf(got) < absf(_eye_side) or not is_finite(_eye_side) else move_toward(_eye_side, got, dt * 2.0)
	var from := pivot + right * _eye_side
	var back := global_basis.z.normalized()
	var eye := _clear_of_the_land(from, _reach_out(space, from, from + back * arm.spring_length))
	var room := eye.distance_to(from)
	_eye_reach = room if room < _eye_reach else minf(room, lerpf(_eye_reach, room, 1.0 - exp(-dt * 6.0)))
	cam.global_position = from + (eye - from) * (_eye_reach / room if room > 0.01 else 1.0)
	cam.rotation = Vector3.ZERO


## Straight to where it'd be from here, without easing (a cut, a respawn, the tests).
func place_now() -> void:
	global_position = _target_for_render() + Vector3.UP * pivot_h
	_apply()
	_eye_reach = INF; _eye_side = INF
	_place_eye(0.0)


func _reach_out(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Vector3:
	var way := to - from
	var far := way.length()
	if far < 0.005:
		return from
	_eye_query.transform = Transform3D(Basis.IDENTITY, from)
	_eye_query.motion = way
	var safe := space.cast_motion(_eye_query)
	return from + way * maxf(0.0, safe[0] - 0.02 / far) if safe and safe[0] < 1.0 else to


## Out of the drawn ground: up over a small bump, or in closer until it's clear. (Not when the pet's under the land
## itself: in a cave or the mine, the hill overhead isn't in the way.)
func _clear_of_the_land(from: Vector3, eye: Vector3) -> Vector3:
	var here := _drawn_land(from)
	if here > from.y + 0.2 or here == -INF:
		return eye
	var under := _drawn_land(eye) + EYE_ROOM - eye.y
	if under <= 0.0:
		return eye
	if under < EYE_LIFT:
		return eye + Vector3.UP * under
	for k in range(7, 0, -1):
		var p := from.lerp(eye, k / 8.0)
		if p.y >= _drawn_land(p) + EYE_ROOM:
			return p
	return from


func _drawn_land(p: Vector3) -> float:
	if _land == null or not is_instance_valid(_land):
		var main := get_tree().root.get_node_or_null("Main")
		_land = main.level if main and "level" in main else null
		if _land == null:
			return -INF
	return _land.drawn_ground_y(p.x, p.z)
