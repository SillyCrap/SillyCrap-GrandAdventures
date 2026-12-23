extends "res://scripts/world/fun_clouds.gd"
## What the rest of the world sees of Bee-lantis: a ring of peaks with cloud lying in it. It's a holy place and nobody's to see it from outside, but "if there's a little
## peek it's fine, it makes you curious": so there's the tip of something golden sticking out, and a glow under the cloud. Only cameras of whoever hasn't come in by the
## gate have this layer (bee_latis_view_access.gd). Tumble in off the mountain and it brings you back to where you last stood.
const BOWL := preload("res://scripts/world/bee_bowl.gd")
const TIP := Vector3(0.25, 21.0, -51.6)      # over the palace
const MIDDLE := Vector2(0, -58)
const DIPPER := [Vector2(3.4, -3.0), Vector2(2.9, -0.6), Vector2(2.2, 0.2), Vector2(1.5, 0.5), Vector2(0.62, 0.9), Vector2(0.52, 1.9), Vector2(0.95, 2.2), Vector2(1.05, 2.5), Vector2(0.9, 2.8), Vector2(0.46, 3.1), Vector2(0.42, 4.0)]
var cloth: ShaderMaterial


static func put(parent: Node3D) -> Node3D:
	var it: Node3D = load("res://scripts/world/hollow_cloud.gd").new(); it.name = "HollowCloud"; it.transform = BOWL.there(); parent.add_child(it); return it


func _init() -> void: seen = VIEW.OUTSIDE; first = Vector3(100, 66.5, -99)


func _ready() -> void:
	cloth = ShaderMaterial.new(); cloth.shader = load("res://shaders/hollow_cloud.gdshader"); cloth.set_shader_parameter(&"gold_at", to_global(TIP)); var r := RandomNumberGenerator.new(); r.seed = 41; var where := [[], [], []]
	for i in 15: for j in 15:
		var p := MIDDLE + Vector2(-6 + (i - 7) * 11.6 + r.randf_range(-4, 4), (j - 7) * 11.6 + r.randf_range(-4, 4)); var d := p - MIDDLE; var a := fposmod(rad_to_deg(d.angle()), 360.0); if d.length() > 76.0 + 9.0 * cos(deg_to_rad(a - 205.0)): continue
		var gap := smoothstep(24.0, 8.0, absf(a - 201.0)) * smoothstep(25.0, 60.0, d.length()); var size := Vector3(r.randf_range(12, 17), r.randf_range(8, 12), r.randf_range(12, 17)); var top := lerpf(16.0 + 5.0 * smoothstep(8.0, 45.0, d.length()) + r.randf_range(-2.5, 3.5), 8.0, gap)
		where[r.randi() % 3].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(size), Vector3(p.x, top - size.y * 0.85, p.y)))
	for k in 7:                                                  # and out through the gap it goes, and down the mountain
		var far := 72.0 + k * 9.0; var a := deg_to_rad(201.0 + r.randf_range(-3, 3)); var size := Vector3(r.randf_range(10, 13), r.randf_range(6, 8), r.randf_range(10, 13)) * (1.0 - 0.07 * k); where[k % 3].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(size), Vector3(cos(a) * far, 5.0 - pow(k, 1.6) * 1.6, MIDDLE.y + sin(a) * far)))
	for k in 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _plainer("heap_%d" % (k + 1), 170 if HOW.lite else 700); mm.instance_count = where[k].size(); for i in where[k].size(): mm.set_instance_transform(i, where[k][i])
		var m := MultiMeshInstance3D.new(); m.name = "Bank%d" % (k + 1); m.multimesh = mm; m.material_override = cloth; _only_outside(m)
	var spire := MeshInstance3D.new(); spire.name = "GoldenTip"; spire.mesh = dipper(16 if HOW.lite else 28); var gold := BOWL.gilt().duplicate() as StandardMaterial3D; gold.albedo_color = Color(1.0, 0.76, 0.28); gold.emission = Color(0.62, 0.33, 0.06); spire.material_override = gold; spire.position = TIP; spire.scale = Vector3.ONE * 1.4; _only_outside(spire)
	var star := MeshInstance3D.new(); star.name = "Glint"; star.mesh = QuadMesh.new(); star.scale = Vector3.ONE * 12.0; star.position = TIP + Vector3(1.4, 11.0, 0.8); var shine := ShaderMaterial.new(); shine.shader = load("res://shaders/gold_glint.gdshader"); star.material_override = shine; _only_outside(star)


func _only_outside(m: GeometryInstance3D) -> void: m.layers = VIEW.OUTSIDE; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)


## What's on top of the palace: a honey dipper, all gold.
static func dipper(sides := 28) -> ArrayMesh:
	var line: Array = DIPPER.duplicate()
	for k in 7: var y := 4.2 + k * 0.78; var fat := 0.75 + 1.15 * sin(PI * (k + 0.9) / 8.0); line.append_array([Vector2(0.55, y), Vector2(fat * 0.86, y + 0.06), Vector2(fat, y + 0.22), Vector2(fat, y + 0.36), Vector2(fat * 0.86, y + 0.52), Vector2(0.55, y + 0.60)])
	line.append_array([Vector2(0.42, 9.8), Vector2(0.30, 10.6), Vector2(0.0, 12.0)]); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in line.size(): for i in sides + 1: var a := TAU * i / sides; st.add_vertex(Vector3(cos(a) * line[j].x, line[j].y, sin(a) * line[j].x))
	for j in line.size() - 1: for i in sides: var q := j * (sides + 1) + i; for v in [q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]: st.add_index(v)
	st.generate_normals(); return st.commit()


func _process(dt: float) -> void: clock += dt
func _dress() -> Material: return cloth
func _dress_puff(p: CPUParticles3D) -> void: p.mesh = _plainer("heap_2", 80); p.material_override = _dress(); p.scale_amount_min *= 0.45; p.scale_amount_max *= 0.5
func _mine(p: Node3D, at: Vector3) -> bool: return not p.has_meta(VIEW.CAME_IN) and Vector2(at.x, at.z).distance_squared_to(MIDDLE) < 19600.0 and at.y > -70.0
func _sunk(at: Vector3) -> bool: return at.y < 13.0 and Vector2(at.x, at.z).distance_squared_to(MIDDLE) < 2500.0
