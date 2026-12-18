extends Node3D
class_name SnowFx
## Everything the snow does when you move through it:
##   footprints (they slowly fill back in), grooves where Larry scoots, puffs kicked up by feet,
##   landings and charges, clumps falling from trees, and breath clouds in the cold air.
## Pets find it in the "snowfx" group. Pieces are recycled from pools, so it never grows without limit.

const MAX_PRINTS := 260
const MAX_PUFFS := 24
const PRINT_LIFE := 14.0
const MAX_BREATH := 8
const MAX_CHIPS := 32
const CHIP_MAX_REST := 0.44
const CHIP_MAX_AIR := 0.72

class Chip:
	var pos: Vector3
	var vel: Vector3
	var rot: Vector3
	var spin: Vector3
	var radius: float
	var age := 0.0
	var settle := -1.0
	var has_floor := false
	var floor_y := 0.0
	var air_limit := CHIP_MAX_AIR
	var canopy := false
	var bond := 0.0
	var rest_time := 0.36
	var skipped := false


var print_mesh: QuadMesh
var groove_mesh: QuadMesh
var print_mat: StandardMaterial3D
var prints: Array = []          # [MeshInstance3D, born]
var next_print := 0
var puffs: Array[CPUParticles3D] = []
var next_puff := 0
var breaths: Array[CPUParticles3D] = []
var next_breath := 0
var chips: Array[Chip] = []
var chip_batch: MultiMeshInstance3D
var chip_rng := RandomNumberGenerator.new()
var ground: SnowGround



func _ready() -> void:
	add_to_group("snowfx")
	print_mat = StandardMaterial3D.new()
	print_mat.albedo_color = Color(0.65, 0.70, 0.80, 0.43)          # quiet, cool contact rather than blue ink
	print_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	print_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	print_mat.albedo_texture = _soft_dot()
	print_mat.vertex_color_use_as_albedo = false
	print_mat.disable_receive_shadows = true
	print_mat.render_priority = -1
	print_mesh = QuadMesh.new()
	print_mesh.size = Vector2(0.22, 0.3)
	print_mesh.orientation = PlaneMesh.FACE_Y
	print_mesh.material = print_mat
	groove_mesh = QuadMesh.new()
	groove_mesh.size = Vector2(0.75, 0.6)
	groove_mesh.orientation = PlaneMesh.FACE_Y
	groove_mesh.material = print_mat
	var powder_mesh := _sprite_mesh(0.235, 0.92, true)
	var powder_life := _scale_curve(0.34, 0.95, 1.55)
	var powder_alpha := _fade(0.085, 0.92)
	for i in MAX_PUFFS:
		puffs.append(_make_puff(powder_mesh, powder_life, powder_alpha, false))
	var breath_mesh := _sprite_mesh(0.24, 0.75, false)
	var breath_growth := _scale_curve(0.4, 1.0, 1.6)
	var breath_alpha := _fade(0.13, 0.73)
	for i in MAX_BREATH:
		breaths.append(_make_puff(breath_mesh, breath_growth, breath_alpha, true))
	_make_chip_batch()
	set_physics_process(false)


## A soft-edged blob, so prints and grooves have no hard square corners.
func _soft_dot() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _scale_curve(first: float, middle: float, last: float) -> Curve:
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0, first))
	grow.add_point(Vector2(0.26, middle))
	grow.add_point(Vector2(1, last))
	return grow


func _fade(peak: float, opacity: float) -> Gradient:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(peak, Color(1, 1, 1, opacity))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	return fade


func _sprite_mesh(size: float, alpha: float, powder: bool) -> QuadMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.98, 1.0, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	if powder:
		# A fine bright core and diffuse halo; no hard circle or extra texture pass.
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var uv := Vector2(x - 15.5, y - 15.5) / 15.5
				var r := uv.length()
				var halo := maxf(1.0 - r, 0.0)
				var lobe_a := maxf(1.0 - (uv - Vector2(-0.14, 0.09)).length() * 1.73, 0.0)
				var lobe_b := maxf(1.0 - (uv - Vector2(0.22, -0.20)).length() * 2.12, 0.0)
				var lobe_c := maxf(1.0 - (uv - Vector2(0.20, 0.26)).length() * 2.25, 0.0)
				var alpha_ := (halo * 0.55 + lobe_a * 0.30 + lobe_b * 0.18 + lobe_c * 0.16) * (1.0 - smoothstep(0.81, 1.0, r))
				img.set_pixel(x, y, Color(1, 1, 1, alpha_))
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
	else:
		mat.albedo_texture = print_mat.albedo_texture
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = mat
	return q


func _make_puff(mesh: Mesh, grow: Curve, fade: Gradient, is_breath: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	GameGraphics.mark_snow_shadow(p)
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.82
	p.amount = 6 if is_breath else 16
	p.lifetime = 1.6 if is_breath else 0.73
	p.lifetime_randomness = 0.22 if is_breath else 0.30
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 16.0 if is_breath else 37.0
	p.initial_velocity_min = 0.25 if is_breath else 0.75
	p.initial_velocity_max = 0.7 if is_breath else 2.4
	p.gravity = Vector3.UP * 0.24 if is_breath else Vector3.DOWN * 1.75
	p.damping_min = 0.60 if is_breath else 1.35
	p.damping_max = 1.15 if is_breath else 2.55
	p.scale_amount_min = 0.5 if is_breath else 0.38
	p.scale_amount_max = 1.5 if is_breath else 1.45
	p.scale_amount_curve = grow
	p.color_ramp = fade
	p.mesh = mesh
	add_child(p)
	return p


func _make_chip_batch() -> void:
	# Small crumbs use one pass and no contact shadows. Non-emissive,
	# dielectric roughness gives a little grazing light rather than flashing dots.
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 0.78
	m.radial_segments = 5
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.94, 0.96, 0.99)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.roughness = 0.76
	mat.metallic_specular = 0.21
	m.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = MAX_CHIPS
	mm.visible_instance_count = 0
	chip_batch = MultiMeshInstance3D.new()
	chip_batch.name = "SettlingSnow"
	chip_batch.multimesh = mm
	chip_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chip_batch)


func _throw_chips(at: Vector3, amount: float, flat: Vector3, ring: bool, canopy: bool, bond: float, cover: float) -> void:
	var loose_count := 3.0 + amount * 2.0
	var count := 4 if canopy else clampi(roundi((loose_count - bond * 1.35) * cover), 1, 7)
	var impulse := sqrt(amount)
	for i in count:
		if chips.size() >= MAX_CHIPS:
			chips.remove_at(0)
		var c := Chip.new()
		c.bond = bond
		c.rest_time = lerpf(0.26, CHIP_MAX_REST, bond) if not canopy else 0.36
		var fan := lerpf(0.63, 0.30, bond)
		var angle := chip_rng.randf_range(-fan, fan) if not ring else chip_rng.randf_range(-PI, PI)
		var across := (Vector3.FORWARD if ring else flat).rotated(Vector3.UP, angle)
		c.radius = chip_rng.randf_range(0.035, 0.079) * clampf(amount + 0.49, 0.75, 1.32) * lerpf(0.82, 1.60, bond)
		c.pos = at + across * chip_rng.randf_range(0.035, 0.15) + Vector3.UP * (c.radius + 0.02)
		c.vel = across * chip_rng.randf_range(0.84, 2.40) * impulse * lerpf(1.0, 0.76, bond)
		c.vel.y = chip_rng.randf_range(1.26, 2.11) * lerpf(1.0, 0.72, bond)
		if canopy:
			c.canopy = true
			c.air_limit = 1.25
			c.vel = across * chip_rng.randf_range(0.14, 0.70) + Vector3.DOWN * chip_rng.randf_range(0.74, 1.48)
		c.rot = Vector3.ONE * chip_rng.randf_range(0.0, TAU)
		c.spin = Vector3(chip_rng.randf_range(-12, 12), chip_rng.randf_range(-6, 6), chip_rng.randf_range(-10, 10)) * lerpf(1.0, 0.67, bond)
		chips.append(c)
	set_physics_process(true)


func _physics_process(dt: float) -> void:
	# One short ground query per chip, when descending. Effects pass through
	# characters and never make colliders or write the depth/footprint map.
	var space := get_world_3d().direct_space_state
	var mm := chip_batch.multimesh
	var shown := 0
	var i := 0
	while i < chips.size():
		var c := chips[i]
		c.age += dt
		if (c.settle >= 0.0 and c.age - c.settle >= c.rest_time) or (c.settle < 0.0 and c.age >= c.air_limit) or c.age >= c.air_limit + c.rest_time:
			chips.remove_at(i)
			continue
		if c.settle < 0.0:
			c.vel.y -= 8.8 * dt
			c.pos += c.vel * dt
			c.rot += c.spin * dt
			if c.vel.y <= -0.1 and not c.has_floor:
				# End near the point a typical chip reaches the surface. Query
				# just below/above this short flight, never distant level geometry.
				var aim := c.pos + Vector3(c.vel.x, 0, c.vel.z) * 0.14
				var ray := PhysicsRayQueryParameters3D.create(aim + Vector3.UP * 0.14, aim - Vector3.UP * (7.0 if c.canopy else 0.92))
				var hit := space.intersect_ray(ray)
				c.has_floor = true
				c.floor_y = (hit.position as Vector3).y + 0.012 if hit.get("collider") is StaticBody3D else -INF
			if c.has_floor and c.pos.y <= c.floor_y + c.radius * 0.38:
				c.pos.y = c.floor_y + c.radius * 0.38
				# Loose grains retain enough energy for one tiny skip. The
				# broader bonded crumbs hit dead, then slump flatter in place.
				if c.bond < 0.28 and not c.canopy and not c.skipped and c.vel.y < -1.1:
					c.skipped = true
					c.vel *= Vector3(0.40, -0.25, 0.40)
				else:
					var slide := lerpf(0.26, 0.10, c.bond)
					c.vel *= Vector3(slide, 0.0, slide)
					c.settle = c.age
		var shrink := 1.0 - smoothstep(c.air_limit - 0.18, c.air_limit, c.age) if c.settle < 0.0 else 1.0 - smoothstep(lerpf(0.0, 0.12, c.bond), c.rest_time, c.age - c.settle)
		if c.settle >= 0.0:
			c.pos += c.vel * dt
			c.vel *= maxf(1.0 - dt * 11.0, 0.0)
			c.rot += c.spin * dt * (0.26 * shrink)
		if shrink > 0.025:
			var scale_ := c.radius * 2.0 * shrink
			var slump := smoothstep(0.0, 0.11, c.age - c.settle) * c.bond if c.settle >= 0.0 else 0.0
			var foot := Vector3(1.15 + slump * 0.28, 0.84 - slump * 0.33, 1.0 + slump * 0.24)
			var pose := c.rot
			pose.x = lerp_angle(pose.x, 0.0, slump)
			pose.z = lerp_angle(pose.z, 0.0, slump)
			var basis_ := Basis.from_euler(pose).scaled(foot * scale_)
			# Sink the last millimeters as the crumb settles/dissolves.
			var sink := c.radius * (1.0 - shrink) * 0.36 if c.settle >= 0.0 else 0.0
			mm.set_instance_transform(shown, Transform3D(basis_, to_local(c.pos - Vector3.UP * sink)))
			shown += 1
		i += 1
	mm.visible_instance_count = shown
	if chips.is_empty():
		set_physics_process(false)


## A hoof (or pad) print at [at] (on the snow), pointing [facing].
func footprint(at: Vector3, facing: Vector3, big := false) -> void:
	_mark(at, facing, print_mesh, 1.25 if big else 1.0)


## Larry's bum scoot: a smooth groove.
func groove(at: Vector3, facing: Vector3) -> void:
	_mark(at, facing, groove_mesh, 1.0)


func _mark(at: Vector3, facing: Vector3, mesh: Mesh, scale_: float) -> void:
	var mi: MeshInstance3D
	if prints.size() < MAX_PRINTS:
		mi = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		prints.append([mi, 0.0])
		next_print = prints.size() - 1
	else:
		next_print = (next_print + 1) % MAX_PRINTS
		mi = prints[next_print][0]
	mi.mesh = mesh
	mi.global_position = at + Vector3(0, 0.012, 0)
	mi.rotation = Vector3(0, atan2(facing.x, facing.z), 0)
	mi.scale = Vector3.ONE * scale_
	mi.transparency = 0.0
	prints[next_print][1] = Time.get_ticks_msec() / 1000.0


## Snow kicked up: [amount] 0..2 (a step is ~0.4, a landing ~1, a charge ~1.5), thrown towards [dir].
func puff(at: Vector3, amount := 1.0, dir := Vector3.UP) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var ring := flat.length_squared() < 0.01
	var canopy := dir.y < -0.7
	var cover := 1.0
	var bond := 0.0
	# Sample real marked depth/cleared state once per directional ground kick,
	# not aerial or generic effect callers (weather, breakables, story, land).
	if not canopy and not ring and absf(dir.y) < 0.25:
		if not is_instance_valid(ground):
			ground = get_tree().get_first_node_in_group("snowground") as SnowGround
		if ground:
			var state := ground.contact_state_at(at)
			cover = 1.0 - state.y
			# A strong impact fractures the packed surface back into more fines.
			bond = smoothstep(0.18, 0.88, state.x) * (1.0 - smoothstep(0.65, 2.0, amount) * 0.62)
	if cover <= 0.055:
		return

	var p := puffs[next_puff]
	next_puff = (next_puff + 1) % MAX_PUFFS
	p.global_position = at + Vector3.UP * 0.042
	var amount_ := clampi(roundi((8.0 + amount * 15.0) * cover * lerpf(1.0, 0.45, bond)), 1, 34)
	if p.amount != amount_:
		p.amount = amount_
	p.lifetime = 1.23 if canopy else lerpf(0.73, 0.39, bond)
	p.spread = 72.0 if ring else lerpf(36.0, 19.0, bond)
	var launch_lift := 0.23 if dir.y < -0.2 else lerpf(0.58, 0.36, bond)
	p.direction = (dir.normalized() + Vector3.UP * launch_lift).normalized()
	p.initial_velocity_max = (0.95 + amount * 2.3) * lerpf(1.0, 0.78, bond)
	p.gravity = _wind_at(at) * lerpf(0.52, 0.28, bond) + Vector3.DOWN * lerpf(1.55, 2.1, bond)
	p.restart()
	p.emitting = true
	if amount >= 0.34 and cover >= 0.22 and (dir.y >= -0.2 or canopy):
		_throw_chips(at, amount, flat, ring, canopy, bond, cover)


func _wind_at(at: Vector3) -> Vector3:
	var w = get_node_or_null("/root/Wind")
	return w.at(at) if w else Vector3.ZERO


## A clump of snow sliding off a branch.
func clump(at: Vector3) -> void:
	puff(at, 1.4, Vector3.DOWN)


## A breath cloud from a mouth at [at], drifting the way they face.
func breath(at: Vector3, facing: Vector3) -> void:
	var p := breaths[next_breath]
	next_breath = (next_breath + 1) % MAX_BREATH
	p.global_position = at
	p.direction = (facing + Vector3.UP * 0.3).normalized()
	p.gravity = Vector3.UP * 0.24 + _wind_at(at) * 0.28
	p.restart()
	p.emitting = true


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for e in prints:                                                  # prints fill back in with fresh snow
		var age: float = now - e[1]
		if age > PRINT_LIFE * 0.5:
			(e[0] as MeshInstance3D).transparency = clampf((age - PRINT_LIFE * 0.5) / (PRINT_LIFE * 0.5), 0.0, 1.0)


## How many prints are showing (tests).
func print_count() -> int:
	var now := Time.get_ticks_msec() / 1000.0
	return prints.filter(func(e): return now - e[1] < PRINT_LIFE).size()
