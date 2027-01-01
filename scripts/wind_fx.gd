extends Node3D
class_name WindFx
## Making the wind something you can see, round one player (each camera gets one):
##  - spindrift: long thin wisps of powder (with a little grey grit) racing along just above the snow,
##    thicker and faster as the wind picks up;
##  - billows: soft clouds of snow rolling across the ground in a gust;
##  - clumps: little snowballs that tumble along in the gusts, picking up snow and growing as they go,
##    until they hit something or fall apart in a puff;
##  - air lines: the anime touch: long, crisp white streaks slicing through the air at head height,
##    a few in a breeze and a rush of them in a gust.
## (The snow surface itself streams with moving streaks in the ground shader, and roofs smoke snow off
## their ridges: see ridge().)

const MAX_CLUMPS := 10
var target: Node3D
var spindrift: CPUParticles3D
var billows: CPUParticles3D
var air_lines: CPUParticles3D
var lines := 0.0                   # how many wind lines show, 0..1 (more in a gust)
var clumps: Array = []              # {node, vel, r, life}
var rolled := 0                     # clumps that have rolled (tests)
var t := 0.0
var next_clump := 1.0
var _threaded_physics := bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false))
var _clump_wind := Vector3.ZERO
var _clump_gust := 0.0

static var _wisp_tex: Texture2D
static var _puff_tex: Texture2D
static var _line_tex: Texture2D
static var _snow_mat: StandardMaterial3D


func setup(follow: Node3D, camera_layer := 1) -> WindFx:
	target = follow
	top_level = true                                   # world-aligned, whatever the camera's doing
	name = "WindFx"
	spindrift = _spindrift()
	add_child(spindrift)
	billows = _billows()
	add_child(billows)
	air_lines = _air_lines()
	add_child(air_lines)
	# Each player already owns private snowfall. Keep their moving wind
	# sheets on the same layer, especially when all five stand together.
	for emitter: CPUParticles3D in [spindrift, billows, air_lines]:
		emitter.layers = camera_layer
	return self


## A wisp of blown snow: a long soft streak, as two crossed ribbons so it reads from any angle.
static func wisp_mesh(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var side := Vector3(width * 0.5, 0, 0) if k == 0 else Vector3(0, 0, width * 0.5)
		var a := Vector3(0, -length * 0.5, 0); var b := Vector3(0, length * 0.5, 0)
		var quad := [[a - side, Vector2(0, 0)], [a + side, Vector2(1, 0)], [b + side, Vector2(1, 1)],
			[a - side, Vector2(0, 0)], [b + side, Vector2(1, 1)], [b - side, Vector2(0, 1)]]
		for v in quad:
			st.set_uv(v[1]); st.add_vertex(v[0])
	return st.commit()


static func wisp_texture() -> Texture2D:
	if _wisp_tex == null:
		var w := 16; var h := 64
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var u := absf(x - 7.5) / 7.5
				var v := float(y) / (h - 1)
				var along := sin(v * PI) * (0.55 + 0.45 * v)          # a fat head, a long fading tail
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - u * u) * along, 0.0, 1.0)))
		_wisp_tex = ImageTexture.create_from_image(img)
	return _wisp_tex


static func puff_texture() -> Texture2D:
	if _puff_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var noise := FastNoiseLite.new(); noise.frequency = 0.08
		for y in n:
			for x in n:
				var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (0.6 + 0.4 * (noise.get_noise_2d(x, y) * 0.5 + 0.5))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func _soft(tex: Texture2D, billboard: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	return m


func _spindrift() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 420
	p.lifetime = 1.4
	p.preprocess = 1.4
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 0.06, 11)
	p.particle_flag_align_y = true                     # each wisp points the way it's blowing
	p.spread = 6
	p.gravity = Vector3(0, -0.15, 0)
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.4
	var m := wisp_mesh(0.9, 0.07)
	m.surface_set_material(0, _soft(wisp_texture(), false))
	p.mesh = m
	var ramp := Gradient.new()                         # fade in, race along, fade out
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.2, Color(1, 1, 1, 1)); ramp.add_point(0.75, Color(1, 1, 1, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	var tint := Gradient.new()                         # mostly powder, a little grit and dust
	tint.set_color(0, Color(1, 1, 1)); tint.add_point(0.8, Color(0.97, 0.98, 1.0)); tint.set_color(tint.get_point_count() - 1, Color(0.72, 0.68, 0.62))
	p.color_initial_ramp = tint
	return p


## Anime wind lines: a crisp streak, thin and sharp in the middle, tapering to nothing at both ends.
static func line_texture() -> Texture2D:
	if _line_tex == null:
		var w := 8; var h := 128
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for y in h:
			for x in w:
				var u := absf(x - 3.5) / 3.5
				var v := float(y) / (h - 1)
				var taper := pow(sin(v * PI), 0.6)
				var edge := clampf((taper - u) * 4.0, 0.0, 1.0)              # hard-edged, like an ink stroke
				img.set_pixel(x, y, Color(1, 1, 1, edge))
		_line_tex = ImageTexture.create_from_image(img)
	return _line_tex


func _air_lines() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.7
	p.preprocess = 0.7
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 1.8, 9)
	p.particle_flag_align_y = true
	p.spread = 3
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.5
	var m := wisp_mesh(4.5, 0.06)
	m.surface_set_material(0, _soft(line_texture(), false))
	p.mesh = m
	var ramp := Gradient.new()                         # snap in, slice past, gone
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.15, Color(1, 1, 1, 1)); ramp.add_point(0.6, Color(1, 1, 1, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


func _billows() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 36
	p.lifetime = 3.2
	p.preprocess = 3.2
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13, 0.2, 13)
	p.spread = 10
	p.gravity = Vector3(0, 0.12, 0)
	p.scale_amount_min = 1.0; p.scale_amount_max = 2.4
	p.angular_velocity_min = -20; p.angular_velocity_max = 20
	var q := QuadMesh.new(); q.size = Vector2(1.8, 1.2)
	q.material = _soft(puff_texture(), true)
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.35, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


func _process(dt: float) -> void:
	t += dt
	var wind = get_node_or_null("/root/Wind")
	if target == null or not is_instance_valid(target) or wind == null:
		return
	var feet := target.global_position
	var w: Vector3 = wind.at(feet)
	var flat := Vector3(w.x, 0, w.z)
	var speed := flat.length()
	var shelter: float = 1.0 if Weather.underground(feet) or wind.indoors(feet) else wind.shelter_at(feet)
	var warmth := maxf(HoneyBog.vapor_zone(feet),Paths.thermal(feet)*0.91)
	var ash := get_tree().get_first_node_in_group("gloom_ashen_ceiling")
	if ash != null:
		warmth = maxf(warmth,clampf(ash.cover_at(feet)*0.97,0.0,1.0))
	var air := (1.0 - smoothstep(0.02, 0.72, shelter)) * (1.0 - warmth)
	var exposure: float = wind.local_exposure(feet,wind.t)
	var gust: float = wind.gust * air * exposure * exposure
	# Stop spawning invisible moving effects in ordinary sheltered areas.
	spindrift.emitting = air > 0.025 and speed > 1.2
	billows.emitting = air > 0.025 and gust > 0.18
	var dir := flat / maxf(speed, 0.01)
	# the emitters sit a little upwind so what they blow covers the player's patch
	global_position = feet - dir * speed * 0.5
	spindrift.position = Vector3(0, 0.1, 0)
	spindrift.direction = Vector3(dir.x, 0.03, dir.z)
	spindrift.initial_velocity_min = speed * 0.9
	spindrift.initial_velocity_max = speed * 1.5 + 1.0
	var calm := clampf((speed - 1.0) / 6.0, 0.0, 1.0)
	(spindrift.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = (0.18 + calm * 0.35 + gust * 0.4) * air * exposure
	spindrift.speed_scale = 0.8 + gust * 0.6
	billows.position = Vector3(0, 0.45, 0)
	billows.direction = Vector3(dir.x, 0.08, dir.z)
	billows.initial_velocity_min = speed * 0.6
	billows.initial_velocity_max = speed * 1.0
	(billows.mesh.material as StandardMaterial3D).albedo_color.a = clampf(pow(gust, 1.4) * 0.55, 0.0, 0.55) * air
	air_lines.position = Vector3(0, 2.2, 0)
	air_lines.direction = Vector3(dir.x, 0.02, dir.z)
	air_lines.initial_velocity_min = speed * 2.2 + 6.0
	air_lines.initial_velocity_max = speed * 3.0 + 9.0
	lines = clampf(0.15 + calm * 0.25 + gust * 0.9, 0.0, 1.0) * exposure
	air_lines.emitting = air > 0.025 and lines * air > 0.09
	(air_lines.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = lines * 0.85 * air
	air_lines.speed_scale = 0.7 + gust * 0.6
	if _threaded_physics:
		_clump_wind = w
		_clump_gust = gust
	else:
		_clumps(dt, feet, w, gust)


func _physics_process(dt: float) -> void:
	if _threaded_physics and is_instance_valid(target):
		_clumps(dt, target.global_position, _clump_wind, _clump_gust)


## Snowballs tumbling in the gusts.
func _clumps(dt: float, feet: Vector3, w: Vector3, gust: float) -> void:
	next_clump -= dt * (0.15 + gust * 1.6)
	if next_clump <= 0.0 and clumps.size() < MAX_CLUMPS and gust > 0.15:
		next_clump = randf_range(0.6, 1.4)
		var flat := Vector3(w.x, 0, w.z).normalized()
		var side := flat.cross(Vector3.UP)
		var at := feet - flat * randf_range(5.0, 9.0) + side * randf_range(-6.0, 6.0)
		_spawn_clump(at)
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for c in clumps.duplicate():
		var n: MeshInstance3D = c.node
		c.life -= dt
		var push: Vector3 = Vector3(w.x, 0, w.z) * (0.45 + gust * 0.35)
		c.vel = c.vel.lerp(push, minf(1.0, dt * 1.5))
		var step: Vector3 = c.vel * dt
		var pos := n.global_position + step
		var hit := false
		if space:
			var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.5, 0), pos + Vector3(0, -2.5, 0))
			var r := space.intersect_ray(q)
			if r:
				pos.y = r.position.y + c.r                  # rolling over the ground
			var ahead := PhysicsRayQueryParameters3D.create(n.global_position, n.global_position + step.normalized() * (c.r + 0.05))
			var r2 := space.intersect_ray(ahead) if step.length() > 0.001 else {}
			hit = not r2.is_empty() and r2.normal.y < 0.5
		var dist := step.length()
		c.r = minf(c.r + dist * 0.02, 0.22)                    # picking up snow as it goes
		n.scale = Vector3.ONE * c.r
		var axis := Vector3.UP.cross(step.normalized()) if dist > 0.0001 else Vector3.RIGHT
		n.global_position = pos
		if dist > 0.0001:
			n.rotate(axis.normalized(), dist / c.r)
		if c.life <= 0.0 or hit:
			_burst(c)
	if clumps.size() > 0:
		rolled = maxi(rolled, 1)


func _spawn_clump(at: Vector3) -> void:
	if _snow_mat == null:
		_snow_mat = StandardMaterial3D.new()
		_snow_mat.albedo_color = Color(0.93, 0.95, 1.0)
		_snow_mat.roughness = 0.9
	var n := MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 1.7; s.radial_segments = 10; s.rings = 6   # a bit lumpy-flat
	s.material = _snow_mat
	n.mesh = s
	add_child(n)
	n.top_level = true
	n.global_position = at
	var r := randf_range(0.05, 0.1)
	n.scale = Vector3.ONE * r
	clumps.append({"node": n, "vel": Vector3.ZERO, "r": r, "life": randf_range(3.0, 7.0)})


func _burst(c: Dictionary) -> void:
	clumps.erase(c)
	var n: MeshInstance3D = c.node
	var fx = _snow_fx()
	if fx:
		fx.puff(n.global_position, c.r * 4.0, c.vel.normalized())
	n.queue_free()


func _snow_fx():
	var nodes := get_tree().get_nodes_in_group("snowfx") if is_inside_tree() else []
	return nodes[0] if nodes.size() > 0 else null


## Snow smoking off a roof ridge (or any edge) in the gusts: a line of emitters from [a] to [b].
static func ridge(a: Vector3, b: Vector3) -> CPUParticles3D:
	var p: CPUParticles3D = load("res://scripts/wind_fx_ridge.gd").new()
	p.position = (a + b) * 0.5
	p.amount = 60
	p.lifetime = 2.2
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3((b - a).length() * 0.5, 0.05, 0.3)
	p.rotation.y = atan2(-(b - a).z, (b - a).x)
	p.spread = 15
	p.gravity = Vector3(0, -0.6, 0)
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.6
	var q := QuadMesh.new(); q.size = Vector2(0.7, 0.45)
	q.material = _soft(puff_texture(), true)
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.15, Color(1, 1, 1, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p
