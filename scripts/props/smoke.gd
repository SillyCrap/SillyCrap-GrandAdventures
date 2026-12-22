extends CPUParticles3D
class_name Smoke
## Soft smoke (chimneys, incense, campfires) that rises and leans over with the wind.
## Smoke and warm embers; campfires use a lighter, staggered spark layer.

const PLUME := preload("res://scripts/props/smoke_plume.gd")
var plume: SmokePlume                      # chimneys, fires, incense, kilns and breath: simulated (smoke_plume.gd)

var kind := "chimney"
var lift := 1.0


func build(at: Vector3, k := "chimney") -> Smoke:
	kind = k
	position = at
	var soft := "campfire" if kind == "summit_campfire" else kind
	if PLUME.KINDS.has(soft):
		emitting = false
		plume = PLUME.new().build(Vector3.ZERO, soft); add_child(plume)
		if plume.how.has("burst"): plume.tree_exited.connect(queue_free)
		return self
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
			img.set_pixel(x, y, Color(1, 1, 1, alpha))
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var ramp := Gradient.new()
	var grow := Curve.new()
	match kind:
		"campfire_sparks":
			amount = 17; lifetime = 1.18; q.size = Vector2(0.027, 0.067)
			lifetime_randomness = 0.51
			emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			emission_box_extents = Vector3(0.30, 0.05, 0.22)
			initial_velocity_min = 1.12; initial_velocity_max = 2.35; lift = 0.38
			angle_min = -25.0; angle_max = 25.0
			angular_velocity_min = -18; angular_velocity_max = 18
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			ramp.offsets = PackedFloat32Array([0.0, 0.11, 0.38, 0.66, 1.0])
			ramp.colors = PackedColorArray([Color(1.0, 0.76, 0.31, 0), Color(1.0, 0.83, 0.47, 0.95), Color(1.0, 0.52, 0.14, 0.68), Color(0.97, 0.23, 0.055, 0.49), Color(0.65, 0.09, 0.01, 0)])
			grow.add_point(Vector2(0, 0.87)); grow.add_point(Vector2(0.43, 0.69)); grow.add_point(Vector2(1, 0.13))
			spread = 28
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
	return self


func _process(_dt: float) -> void:
	if plume != null:
		set_process(false)
		return
	var wind = get_node_or_null("/root/Wind")
	var w: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
	var t := Time.get_ticks_msec() / 1000.0
	var curl := Vector3(sin(t * 1.7), 0, cos(t * 1.3)) * .1
	gravity = Vector3(0, lift, 0) + w * .52 + curl
