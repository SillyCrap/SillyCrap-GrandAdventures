extends CPUParticles3D
class_name Smoke
## Soft smoke (chimneys, incense, campfires) that rises and leans over with the wind.
## kind: "chimney" (grey, slow, big), "incense" (thin, curling), "campfire" (wood smoke), "embers" (orange sparks).

var kind := "chimney"
var lift := 1.0


func build(at: Vector3, k := "chimney") -> Smoke:
	kind = k
	position = at
	local_coords = false
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var alpha := clampf(1.0 - d * d, 0.0, 1.0)
			if kind == "campfire":
				var wisps := 0.86 + 0.14 * sin(float(x) * 0.51 + cos(float(y) * 0.33) * 1.9)
				alpha = alpha * alpha * wisps
			img.set_pixel(x, y, Color(1, 1, 1, alpha))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var ramp := Gradient.new()
	var grow := Curve.new()
	match kind:
		"chimney":
			amount = 26; lifetime = 6.0; q.size = Vector2(0.7, 0.7)
			initial_velocity_min = 0.5; initial_velocity_max = 0.9; lift = 0.6
			ramp.set_color(0, Color(0.82, 0.82, 0.86, 0.0)); ramp.add_point(0.1, Color(0.85, 0.85, 0.88, 0.35)); ramp.set_color(ramp.get_point_count() - 1, Color(0.95, 0.95, 0.98, 0.0))
			grow.add_point(Vector2(0, 0.4)); grow.add_point(Vector2(1, 2.6))
		"campfire":
			amount = 19; lifetime = 3.1; q.size = Vector2(0.33, 0.33)
			# A faint scattering layer avoids dark alpha-sorted disks crossing the flame.
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.disable_receive_shadows = true
			initial_velocity_min = 0.40; initial_velocity_max = 0.69; lift = 0.23
			lifetime_randomness = 0.23
			ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.48, 1.0])
			ramp.colors = PackedColorArray([Color(0.40, 0.30, 0.24, 0), Color(0.65, 0.61, 0.58, 0.14), Color(0.66, 0.68, 0.72, 0.09), Color(0.69, 0.70, 0.76, 0)])
			grow.max_value = 3.0
			grow.add_point(Vector2(0, 0.45)); grow.add_point(Vector2(0.63, 1.9)); grow.add_point(Vector2(1, 2.8))
			angular_velocity_min = -25; angular_velocity_max = 26
		"incense":
			amount = 30; lifetime = 4.0; q.size = Vector2(0.18, 0.18)
			initial_velocity_min = 0.3; initial_velocity_max = 0.5; lift = 0.25
			ramp.set_color(0, Color(0.85, 0.85, 0.9, 0.0)); ramp.add_point(0.15, Color(0.85, 0.85, 0.9, 0.5)); ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 0.9, 0.95, 0.0))
			grow.add_point(Vector2(0, 0.5)); grow.add_point(Vector2(1, 3.0))
			angular_velocity_min = -60; angular_velocity_max = 60
		"embers":
			amount = 24; lifetime = 1.8; q.size = Vector2(0.05, 0.05)
			initial_velocity_min = 1.2; initial_velocity_max = 2.6; lift = 1.4
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ramp.set_color(0, Color(1.0, 0.8, 0.3, 1.0)); ramp.add_point(0.5, Color(1.0, 0.4, 0.1, 0.9)); ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.1, 0.0, 0.0))
			grow.add_point(Vector2(0, 1.0)); grow.add_point(Vector2(1, 0.3))
			spread = 25
	q.material = mat
	mesh = q
	color_ramp = ramp
	scale_amount_curve = grow
	direction = Vector3.UP
	if kind != "embers":
		spread = 12
	return self


func _process(_dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	var w: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	var curl := Vector3(sin(t * 1.7), 0, cos(t * 1.3)) * (0.4 if kind == "incense" else (0.27 if kind == "campfire" else 0.1))
	gravity = Vector3(0, lift, 0) + w * (0.35 if kind != "embers" else 0.5) + curl
