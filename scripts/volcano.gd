extends Node3D
class_name Volcano
## The volcano, far off to the west (docs/refs/world_map.jpg): a great smoking cone with lava running down
## its flanks and a glowing crater. Scenery for now; somewhere to go later.

const AT := Vector3(-620.0, -22.0, -480.0)
const HEIGHT := 300.0
const BASE_R := 270.0
const TOP_R := 34.0


var height := HEIGHT
var base_r := BASE_R
var top_r := TOP_R


func build(at := AT, h := HEIGHT, base := BASE_R, top := TOP_R) -> Volcano:
	name = "Volcano"
	position = at
	height = h; base_r = base; top_r = top
	var cone := MeshInstance3D.new()
	cone.mesh = _cone()
	var rock := StandardMaterial3D.new(); rock.albedo_color = Color(0.3, 0.26, 0.25); rock.roughness = 0.95
	rock.vertex_color_use_as_albedo = true
	cone.material_override = rock
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	var lava := StandardMaterial3D.new()
	lava.albedo_color = Color(1.0, 0.35, 0.05); lava.emission_enabled = true
	lava.emission = Color(1.0, 0.32, 0.04); lava.emission_energy_multiplier = 3.0
	lava.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var crater := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = top_r * 0.8; cm.bottom_radius = top_r * 0.8; cm.height = 2.0; cm.material = lava
	crater.mesh = cm; crater.position.y = height - 6.0
	add_child(crater)
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	for i in 7:                                                         # lava runs, down the side facing the valley
		var a := deg_to_rad(rng.randf_range(10.0, 140.0))
		var reach := rng.randf_range(0.35, 0.85)
		_run(a, reach, rng.randf_range(4.0, 9.0), lava)
	add_child(_smoke())
	return self


## A cone with a crater dip, rough and streaked (vertex colours: darker near the top, ash-grey low down).
func _cone() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 48; var rings := 16
	var noise := FastNoiseLite.new(); noise.seed = 9; noise.frequency = 0.9
	var pts := []
	for j in rings + 1:
		var t := j / float(rings)
		var row := []
		for i in seg + 1:
			var a := TAU * i / seg
			var r := lerpf(base_r, top_r, pow(t, 0.8)) * (1.0 + noise.get_noise_2d(cos(a) * 3.0, t * 6.0 + sin(a) * 3.0) * 0.14 * (1.0 - t * 0.6))
			var y := height * (1.0 - pow(1.0 - t, 1.6)) if t < 1.0 else height
			row.append(Vector3(cos(a) * r, y, sin(a) * r))
		pts.append(row)
	for j in rings:
		var t := j / float(rings)
		var c := Color(0.62, 0.6, 0.58).lerp(Color(0.24, 0.2, 0.2), t)
		for i in seg:
			var a: Vector3 = pts[j][i]; var b: Vector3 = pts[j][i + 1]; var cc: Vector3 = pts[j + 1][i]; var d: Vector3 = pts[j + 1][i + 1]
			for v in [a, cc, b, b, cc, d]:
				st.set_color(c)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A lava run: a glowing ribbon from the crater rim down the slope (at angle [a], [len] of the way down).
func _run(a: float, reach: float, w: float, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 12
	var dir := Vector3(cos(a), 0, sin(a)); var side := dir.cross(Vector3.UP)
	var prev_l := Vector3.ZERO; var prev_r := Vector3.ZERO
	for k in steps + 1:
		var t := 1.0 - reach * k / float(steps)
		var r := lerpf(base_r, top_r, pow(t, 0.8)) + 1.5
		var y := height * (1.0 - pow(1.0 - t, 1.6)) + 0.8
		var wig := sin(k * 1.3 + a * 5.0) * 6.0
		var c := dir * r + side * wig + Vector3(0, y, 0)
		var ww := w * (1.0 - k / float(steps) * 0.6)
		var l := c - side * ww; var rr := c + side * ww
		if k > 0:
			for v in [prev_l, l, prev_r, prev_r, l, rr]:
				st.add_vertex(v)
		prev_l = l; prev_r = rr
	st.generate_normals()
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## The smoke plume: big soft puffs rising and drifting.
func _smoke() -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.name = "Smoke"
	p.amount = 40; p.lifetime = 26.0; p.preprocess = 26.0
	p.position.y = height + 5.0
	p.visibility_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 700, 800))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.35, 1, 0.1); pm.spread = 12.0
	pm.initial_velocity_min = 9.0; pm.initial_velocity_max = 14.0
	pm.gravity = Vector3(1.2, 0.6, 0.3)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 18.0
	pm.scale_min = 1.0; pm.scale_max = 1.6
	var curve := Curve.new(); curve.add_point(Vector2(0, 0.5)); curve.add_point(Vector2(1, 2.4))
	var ct := CurveTexture.new(); ct.curve = curve; pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.35, 0.3, 0.3, 0.0)); grad.set_color(1, Color(0.55, 0.53, 0.55, 0.0))
	grad.add_point(0.12, Color(0.3, 0.27, 0.27, 0.75)); grad.add_point(0.7, Color(0.5, 0.48, 0.5, 0.45))
	var gt := GradientTexture1D.new(); gt.gradient = grad; pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(60, 60)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	q.material = m
	p.draw_pass_1 = q
	return p


static func _puff() -> Texture2D:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for yy in n:
		for xx in n:
			var d := Vector2(xx - n * 0.5, yy - n * 0.5).length() / (n * 0.5)
			img.set_pixel(xx, yy, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.6)))
	return ImageTexture.create_from_image(img)
