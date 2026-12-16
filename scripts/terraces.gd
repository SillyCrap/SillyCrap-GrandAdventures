extends Node3D
class_name Terraces
## The terraced hillside across the river (from the cliff-town concepts): five stone tiers stepping up the
## east bank towards Medusa's shrine, each a real level you can walk on, their cliffs the same sculpted rock
## as everywhere else (with icicles). Stone stairs climb from tier to tier; waterfalls spill off each lip into
## a pool on the tier below, and the last one drops into the river. A house on the middle tier, a pagoda on top.

# [x0, z0, x1, z1, top]
const TIERS := [[41.0, 22.0, 49.0, 44.0, 3.0], [49.0, 23.0, 56.5, 43.0, 6.5], [56.5, 24.0, 64.0, 42.0, 10.0],
	[64.0, 25.0, 71.5, 41.0, 13.5], [71.5, 26.0, 79.0, 40.0, 17.0]]
# waterfalls: [x of the lip, z, from tier (index), width] (down the middle of each cliff; the stairs zigzag
# up either side)
const FALLS := [[71.5, 33.0, 4, 2.8], [64.0, 33.0, 3, 2.6], [56.5, 33.0, 2, 2.4], [49.0, 33.0, 1, 2.4], [41.0, 33.0, 0, 2.8]]
const STAIR_Z := [27.0, 39.5, 27.5, 38.5, 28.5]   # river -> tier 1, then tier to tier (zigzagging)

var falls: Array = []               # (tests)
var stairs: Array = []
var bridge: RopeBridge


## The tiers are ground, laid before the land is shaped round them (the terrain sits under floors).
static func lay(level) -> void:
	for t in TIERS:
		level.ground(Vector3(t[0], t[4], t[1]), Vector3(t[2], t[4], t[3]))


func build(level) -> Terraces:
	name = "Terraces"
	var terrain = level.terrain
	# up from the bridge's far end onto the first tier, then zigzagging up tier to tier
	var bx: float = 38.6
	var by: float = terrain.ground_y(bx - 2.0, STAIR_Z[0])
	_stairs(Vector3(bx - 3.0, by, STAIR_Z[0]), Vector3(TIERS[0][0] + 0.8, TIERS[0][4], STAIR_Z[0]), 2.6)
	for i in TIERS.size() - 1:
		var z: float = STAIR_Z[i + 1]
		_stairs(Vector3(TIERS[i][2] - 5.2, TIERS[i][4], z), Vector3(TIERS[i + 1][0] + 0.8, TIERS[i + 1][4], z), 2.4)
	for f in FALLS:
		var tier: Array = TIERS[f[2]]
		var top: float = tier[4]
		var below: float = TIERS[f[2] - 1][4] if f[2] > 0 else terrain.ground_y(f[0] - 3.0, f[1]) - 0.6
		_fall(Vector3(f[0], top, f[1]), below, f[3])
	# from the top tier, a rope bridge over the gorge to Medusa's shrine
	var top: Array = TIERS[4]
	bridge = RopeBridge.new().build(Vector3(73.0, top[4], top[1] + 0.4), Vector3(55.0, 16.2, 5.5), 0.9)
	add_child(bridge)
	# who lives up here: houses on the middle tiers, a pagoda at the top
	for h in [[1, 40.5, "red"], [2, 26.5, "grey"], [3, 39.0, "grey"]]:
		var t: Array = TIERS[h[0]]
		var house := Architecture.house(4.6, 3.6, 1, h[2])
		house.position = Vector3((t[0] + t[2]) * 0.5 + 0.5, t[4], h[1]); house.rotation.y = -PI * 0.5
		add_child(house)
	var pag := Architecture.pagoda(3.6, 4)
	pag.position = Vector3(76.0, TIERS[4][4], 33.0)
	add_child(pag)
	for p in [Vector3(44.0, TIERS[0][4], 24.5), Vector3(46.5, TIERS[0][4], 42.0), Vector3(51.5, TIERS[1][4], 25.0),
			Vector3(59.0, TIERS[2][4], 40.0), Vector3(66.5, TIERS[3][4], 27.0), Vector3(74.0, TIERS[4][4], 38.0)]:
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.16, 2.8, 0.16)
		pm.material = Mats.dark_wood(); post.mesh = pm; post.position = p + Vector3(0, 1.4, 0)
		add_child(post)
		var arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.7, 0.1, 0.1)
		am.material = Mats.dark_wood(); arm.mesh = am; arm.position = p + Vector3(0.3, 2.75, 0)
		add_child(arm)
		add_child(HangingLantern.new().build(p + Vector3(0.6, 2.7, 0), 0.4, p.z < 26.0))
	Kit.place(self, "pine_clump", Vector3(45.0, TIERS[0][4], 35.0), 0.4, 3.2)
	Kit.place(self, "bush_snow", Vector3(53.0, TIERS[1][4], 30.5), 1.3, 1.6)
	Kit.place(self, "rocks_b", Vector3(61.0, TIERS[2][4], 35.5), 2.0, 2.6, "box")
	Kit.place(self, "pine_clump", Vector3(69.5, TIERS[3][4], 31.0), 1.1, 2.8)
	Kit.place(self, "fence", Vector3(44.5, TIERS[0][4], 43.4), 0.0, 3.0)
	return self


## Stone stairs from [a] up to [b] (a ramp underneath to walk up, steps on top to look at), [w] wide.
func _stairs(a: Vector3, b: Vector3, w: float) -> void:
	var run := Vector2(b.x - a.x, b.z - a.z)
	var length := run.length()
	var rise := b.y - a.y
	var yaw := atan2(run.x, run.y)
	var root := StaticBody3D.new(); root.name = "Stairs"
	root.position = a; root.rotation.y = yaw
	var slope := Vector3(0, rise, length)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	bs.size = Vector3(w, 0.3, slope.length())
	cs.shape = bs
	cs.position = slope * 0.5 + Vector3(0, -0.15, 0)
	cs.rotation.x = -atan2(rise, length)
	root.add_child(cs)
	var n := maxi(3, int(rise / 0.32))
	var stone := Mats.stone()
	for k in n:                                                          # the steps
		var m := MeshInstance3D.new(); var bm := BoxMesh.new()
		var y0 := rise * k / n; var z0 := length * k / n
		bm.size = Vector3(w, y0 + rise / n + 0.4, length / n + 0.05)
		bm.material = stone
		m.mesh = bm
		m.position = Vector3(0, (y0 + rise / n - 0.4) * 0.5, z0 + length / n * 0.5)
		root.add_child(m)
	for side in [-1.0, 1.0]:                                             # low stone walls either side
		var wall := MeshInstance3D.new(); var wm := BoxMesh.new()
		wm.size = Vector3(0.3, 0.5, slope.length()); wm.material = stone
		wall.mesh = wm
		wall.position = slope * 0.5 + Vector3(side * (w * 0.5 + 0.15), 0.3, 0)
		wall.rotation.x = -atan2(rise, length)
		root.add_child(wall)
	add_child(root)
	stairs.append(root)


## A waterfall off a lip at [lip] (x of the cliff edge, the top, z) down to [bottom], [w] wide, facing west
## (towards the river): a curtain of falling water, a pool and a cloud of mist where it lands.
func _fall(lip: Vector3, bottom: float, w: float) -> void:
	var root := Node3D.new(); root.name = "Waterfall"
	root.position = lip
	var h := lip.y - bottom
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 10
	for j in rows:                                                       # a curtain bowing out from the lip
		var t0 := float(j) / rows; var t1 := float(j + 1) / rows
		var x0 := -0.6 - sin(t0 * PI * 0.5) * 1.6; var x1 := -0.6 - sin(t1 * PI * 0.5) * 1.6
		var y0 := 0.05 - h * t0 * t0 * 0.15 - h * t0 * 0.85; var y1 := 0.05 - h * t1 * t1 * 0.15 - h * t1 * 0.85
		var quad := [[Vector3(x0, y0, -w * 0.5), Vector2(0, t0)], [Vector3(x0, y0, w * 0.5), Vector2(1, t0)], [Vector3(x1, y1, w * 0.5), Vector2(1, t1)],
			[Vector3(x0, y0, -w * 0.5), Vector2(0, t0)], [Vector3(x1, y1, w * 0.5), Vector2(1, t1)], [Vector3(x1, y1, -w * 0.5), Vector2(0, t1)]]
		for v in quad:
			st.set_uv(Vector2(v[1].x, v[1].y * h * 0.25)); st.set_normal(Vector3(-1, 0, 0)); st.add_vertex(v[0])
	var curtain := MeshInstance3D.new()
	curtain.mesh = st.commit()
	curtain.material_override = _fall_material()
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(curtain)
	var pool := MeshInstance3D.new(); var pm := CylinderMesh.new()     # the pool it lands in
	pm.top_radius = w * 0.9 + 0.8; pm.bottom_radius = w * 0.9 + 0.8; pm.height = 0.1
	pool.mesh = pm
	pool.material_override = _fall_material(true)
	pool.position = Vector3(-2.4, -h + 0.06, 0)
	root.add_child(pool)
	var mist := CPUParticles3D.new()                                      # and the mist
	mist.amount = 26; mist.lifetime = 2.2
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; mist.emission_box_extents = Vector3(0.8, 0.1, w * 0.5)
	mist.direction = Vector3(-0.4, 1, 0); mist.spread = 40.0; mist.gravity = Vector3(0, 0.3, 0)
	mist.initial_velocity_min = 0.6; mist.initial_velocity_max = 1.6
	mist.scale_amount_min = 0.8; mist.scale_amount_max = 1.8
	var q := QuadMesh.new(); q.size = Vector2(0.9, 0.9)
	var qm := StandardMaterial3D.new(); qm.albedo_color = Color(0.92, 0.96, 1.0, 0.3)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = qm; mist.mesh = q
	mist.position = Vector3(-2.2, -h + 0.3, 0)
	root.add_child(mist)
	add_child(root)
	falls.append(root)


static var _fall_mats := {}
func _fall_material(still := false) -> ShaderMaterial:
	if _fall_mats.has(still):
		return _fall_mats[still]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always, unshaded;
uniform bool still = false;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV;
	float speed = still ? 0.15 : 2.4;
	float streak = vn(vec2(uv.x * 18.0, uv.y * 2.0 - TIME * speed)) * 0.6 + vn(vec2(uv.x * 40.0, uv.y * 5.0 - TIME * speed * 1.4)) * 0.4;
	float edge = still ? 1.0 : smoothstep(0.0, 0.15, uv.x) * smoothstep(1.0, 0.85, uv.x);
	vec3 col = mix(vec3(0.55, 0.8, 0.92), vec3(0.97, 0.99, 1.0), smoothstep(0.35, 0.8, streak));
	ALBEDO = col;
	ALPHA = (still ? 0.85 : (0.78 + streak * 0.22)) * edge;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter("still", still)
	_fall_mats[still] = m
	return m
