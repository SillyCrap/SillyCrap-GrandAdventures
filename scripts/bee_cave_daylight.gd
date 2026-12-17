class_name BeeCaveDaylight
extends RefCounted
## Visual-only treatment for a daylight opening actually cut into the cave and surface.
## All positions passed to add_to() are local to the same parent as the cave geometry.

const FACETS := 13
const BEAM_PLANES := 6
const SLEEVE_BANDS := [0.0, 0.14, 0.38, 0.63, 0.87, 1.0]

# The crossed soft sheets are additive: they never make the cave air opaque.
# Their brightness is deliberately limited so the exit reads as the source.
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;

void fragment() {
	float t = UV.y;
	float u = (UV.x - 0.5) * 2.0;
	float core = exp(-4.6 * u * u) * (1.0 - smoothstep(0.77, 1.0, abs(u)));
	float ends = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.57, 1.0, t));
	ALBEDO = vec3(0.82, 0.90, 1.0);
	ALPHA = core * ends * mix(0.055, 0.015, t);
}
"""

static func add_to(parent: Node3D, ceiling: Vector3, surface: Vector3,
		receiving: Vector3, cave_light_layers: int, aperture_radius: float = 2.5, rim_pitch := 0.0) -> Node3D:
	var display := Node3D.new()
	display.name = "BeeCaveDaylight"
	parent.add_child(display)
	if aperture_radius <= 0.0 or surface.y <= ceiling.y + 0.4 or receiving.y >= ceiling.y - 0.4:
		push_warning("Bee cave daylight needs open roof and surface positions above its receiving patch.")
		return display
	# Open at both ends. Any solid terrain/ceiling still needs to be cut by the caller.
	_build_sleeve(display, ceiling, surface, aperture_radius, rim_pitch)
	_build_shaft(display, ceiling, receiving, aperture_radius)
	if cave_light_layers != 0:
		_add_spot(display, ceiling, receiving, cave_light_layers, aperture_radius)
	return display


static func _build_sleeve(parent: Node3D, ceiling: Vector3, surface: Vector3, radius: float, rim_pitch: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for band in range(SLEEVE_BANDS.size() - 1):
		for facet in range(FACETS):
			var a := _rim_point(ceiling, surface, radius, band, facet, rim_pitch)
			var b := _rim_point(ceiling, surface, radius, band + 1, facet, rim_pitch)
			var c := _rim_point(ceiling, surface, radius, band, facet + 1, rim_pitch)
			var d := _rim_point(ceiling, surface, radius, band + 1, facet + 1, rim_pitch)
			var color := _stone_color(facet, band)
			_vertex(st, a, color)
			_vertex(st, b, color)
			_vertex(st, c, color)
			_vertex(st, c, color.darkened(0.07))
			_vertex(st, b, color.darkened(0.07))
			_vertex(st, d, color.darkened(0.07))
	st.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rock := MeshInstance3D.new()
	rock.name = "OpenStoneFissure"
	rock.mesh = st.commit()
	rock.material_override = material
	# A stylized local spot is the source below; rock must not occlude it at the rim.
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rock)


static func _rim_point(ceiling: Vector3, surface: Vector3, radius: float, band: int, facet: int, rim_pitch: float) -> Vector3:
	var t: float = SLEEVE_BANDS[band]
	var i := facet % FACETS
	var phase := TAU * float(i) / float(FACETS)
	var warp := 0.9 + 0.065 * sin(phase * 3.0 + 0.44) + 0.055 * cos(phase * 5.0)
	warp += 0.075 * sin(phase * 4.0 + float(band) * 2.0) * sin(t * PI)
	# Join within the circular aperture at the two ends; narrow naturally inside.
	var scale := (1.0 - 0.25 * sin(t * PI)) * warp
	var center := ceiling.lerp(surface, t)
	center += Vector3(0.08, 0.0, -0.11) * radius * sin(t * PI)
	center.y += 0.16 * radius * sin(phase * 3.0 + float(band)) * (0.3 + sin(t * PI))
	var side := Vector3(cos(phase), 0.0, sin(phase)) * radius * scale
	center.y += side.z * rim_pitch * (1.0 - t)
	return center + side


static func _stone_color(facet: int, band: int) -> Color:
	var height := float(band) / float(SLEEVE_BANDS.size() - 1)
	var variance := 0.5 + 0.5 * sin(float(facet) * 2.9 + float(band) * 0.7)
	return Color(0.18, 0.20, 0.23).lerp(Color(0.36, 0.38, 0.39), 0.72 * height + 0.25 * variance)


static func _vertex(st: SurfaceTool, pos: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(pos)


static func _build_shaft(parent: Node3D, ceiling: Vector3, receiving: Vector3, radius: float) -> void:
	var delta := receiving - ceiling
	var axis := delta.normalized()
	var span := Vector3.RIGHT.cross(axis).normalized()
	if span.length_squared() < 0.01:
		span = Vector3.FORWARD.cross(axis).normalized()
	var side := axis.cross(span)
	var source_width := radius * 0.65
	# Wide at the landing. Keep clear of nearby walls in a small chamber.
	var target_width := minf(radius * 1.48, source_width + delta.length() * 0.11)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(BEAM_PLANES):
		var angle := PI * float(i) / float(BEAM_PLANES)
		var dir := span * cos(angle) + side * sin(angle)
		var a := ceiling - dir * source_width
		var b := ceiling + dir * source_width
		var c := receiving - dir * target_width
		var d := receiving + dir * target_width
		_uv_vertex(st, a, Vector2(0.0, 0.0))
		_uv_vertex(st, b, Vector2(1.0, 0.0))
		_uv_vertex(st, c, Vector2(0.0, 1.0))
		_uv_vertex(st, c, Vector2(0.0, 1.0))
		_uv_vertex(st, b, Vector2(1.0, 0.0))
		_uv_vertex(st, d, Vector2(1.0, 1.0))
	var shader := Shader.new()
	shader.code = BEAM_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var beam := MeshInstance3D.new()
	beam.name = "SoftDaylightShaft"
	beam.mesh = st.commit()
	beam.material_override = material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)


static func _uv_vertex(st: SurfaceTool, pos: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(pos)


static func _add_spot(parent: Node3D, ceiling: Vector3, receiving: Vector3,
		layers: int, radius: float) -> void:
	var origin := ceiling.lerp(receiving, 0.03)
	var delta := receiving - origin
	var dir := delta.normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.92 else Vector3.BACK
	var light := SpotLight3D.new()
	light.name = "ApertureDaylight"
	light.transform = Transform3D(Basis.looking_at(dir, up), origin)
	light.light_color = Color(0.89, 0.94, 1.0)
	light.light_energy = 2.1
	light.light_cull_mask = layers
	light.spot_range = delta.length() + 2.0
	light.spot_angle = clampf(rad_to_deg(atan2(radius * 1.45, delta.length())), 7.0, 32.0)
	light.spot_angle_attenuation = 1.4
	light.spot_attenuation = 0.45
	light.shadow_enabled = true
	parent.add_child(light)
