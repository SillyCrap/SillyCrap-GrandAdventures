extends Node3D
class_name MountGloom
## Mount Gloom: where the jadeite mine comes out, high on the far side of the mountain. Black rock and ash, rivers
## of lava (step in one and you'll know about it), a smoking volcano behind, and a dark tower crowned with a great
## flaming Eye of Honey that turns to watch you. One does not simply walk to the Bear: a sky dolphin waits at the
## edge to fly you up to the Bear's Peak.

const PAD := "gloom"
const HOT := 9.0                     # how hard the lava bounces you out

var c := Vector3.ZERO                # the plateau's middle
var r := 0.0
var arrive := Vector3.ZERO           # where you come out of the mine
var facing := Vector3.ZERO
var mine_area: Area3D
var tunnel_end := Vector3.ZERO
var eye: Node3D
var ferry: DolphinFerry
var lava_pools: Array = []           # [centre, radius]
var scorched := 0                    # (tests)
var _ow := {}                        # pet -> when it last got burned


func build(level) -> MountGloom:
	name = "MountGloom"
	var pd: Array = HighMountain.PADS[PAD]
	c = Vector3(pd[0], pd[2], pd[1]); r = pd[3]
	var peak: Vector3 = HighMountain.PEAK
	var to_peak := Vector3(peak.x - c.x, 0, peak.z - c.z).normalized()
	# the ground: black basalt over the plateau, cracked with glowing seams
	var ground := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r * 0.95; cm.bottom_radius = r * 0.95; cm.height = 0.08
	cm.radial_segments = 40; cm.material = _basalt(); ground.mesh = cm; ground.position = c + Vector3(0, 0.04, 0)
	add_child(ground)
	# the mine's way out, in the back of the plateau (away from the peak)
	var back := c - to_peak * (r * 0.8)
	facing = to_peak
	_mine_door(back, to_peak, level)
	arrive = tunnel_end + to_peak * 2.6                                # (you come to in the tunnel's dark end, and walk out)
	# lava: a river across the plateau and pools
	for p in [[c + Vector3(-to_peak.z, 0, to_peak.x) * 9.0, 3.4], [c - Vector3(-to_peak.z, 0, to_peak.x) * 11.0 + to_peak * 4.0, 2.6],
			[c - to_peak * 6.0 + Vector3(-to_peak.z, 0, to_peak.x) * 3.0, 2.0]]:
		_lava_pool(p[0], p[1])
	_lava_river(c + Vector3(-to_peak.z, 0, to_peak.x) * r * 0.9, c - Vector3(-to_peak.z, 0, to_peak.x) * r * 0.9 + to_peak * 6.0)
	# the volcano behind, smoking
	add_child(Volcano.new().build(c - to_peak * (r + 40.0) + Vector3(0, -25.0, 0), 90.0, 60.0, 10.0))
	# the dark tower and its Eye
	_tower(c + Vector3(-to_peak.z, 0, to_peak.x) * -(r * 0.55) - to_peak * 6.0)
	# ash falling, embers rising, a red glow over everything
	add_child(_ash())
	add_child(_embers())
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.35, 0.12); glow.light_energy = 2.5; glow.omni_range = r * 1.4
	glow.position = c + Vector3(0, 6.0, 0); add_child(glow)
	var sign := Label3D.new(); sign.text = "MOUNT GLOOM\\none does not simply walk to the Bear"; sign.font_size = 64; sign.pixel_size = 0.01
	sign.modulate = Color(1.0, 0.55, 0.3); sign.outline_size = 12; sign.outline_modulate = Color(0.1, 0.02, 0.0)
	sign.position = arrive + to_peak * 6.0 + Vector3(0, 3.2, 0); sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; sign.pixel_size = 0.007
	add_child(sign)
	# the sky dolphin, waiting at the edge nearest the peak, to fly you up to the Bear
	var edge := c + to_peak * (r - 3.0)
	var top := peak + Vector3(0, 18.0, 6.0)
	ferry = DolphinFerry.new().build(null, edge + Vector3(0, 0.15, 0), top, edge - to_peak * 3.0, peak + Vector3(4.0, 0, 4.0))
	ferry.beat_name = "gloom_ride"; ferry.cutscene = 9.0
	add_child(ferry)
	var ride := Label3D.new(); ride.text = "TO THE BEAR  (hop on)"; ride.font_size = 48; ride.pixel_size = 0.009
	ride.modulate = Color(0.75, 0.9, 1.0); ride.outline_size = 10; ride.position = edge - to_peak * 4.0 + Vector3(0, 3.6, 0)
	ride.rotation.y = atan2(-to_peak.x, -to_peak.z)
	add_child(ride)
	return self


func _basalt() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var n := FastNoiseLite.new(); n.frequency = 0.03; n.fractal_octaves = 4
	var img := n.get_image(256, 256)
	for y in 256:
		for x in 256:
			var v := img.get_pixel(x, y).r
			var seam := 1.0 - smoothstep(0.0, 0.018, absf(v - 0.52))
			img.set_pixel(x, y, Color(0.06 + v * 0.06, 0.05 + v * 0.05, 0.05 + v * 0.05).lerp(Color(1.0, 0.35, 0.05), seam))
	var t := ImageTexture.create_from_image(img)
	m.albedo_texture = t; m.uv1_scale = Vector3(7, 7, 7); m.roughness = 0.9
	var glow := Image.create(256, 256, false, Image.FORMAT_RGB8)       # (only the seams glow)
	for y in 256:
		for x in 256:
			var v := img.get_pixel(x, y)
			glow.set_pixel(x, y, Color(v.r, v.g * 0.6, 0.0) if v.r > 0.3 else Color(0, 0, 0))
	m.emission_enabled = true; m.emission_texture = ImageTexture.create_from_image(glow); m.emission_energy_multiplier = 1.5
	return m


static var _lava: ShaderMaterial
static func lava_material() -> ShaderMaterial:
	if _lava == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz * 0.35 + vec2(TIME * 0.15, TIME * 0.07);
	float n = vn(p) * 0.6 + vn(p * 2.7 - TIME * 0.1) * 0.4;
	float crust = smoothstep(0.55, 0.75, n);
	vec3 hot = mix(vec3(1.0, 0.85, 0.3), vec3(1.0, 0.35, 0.05), n);
	ALBEDO = mix(hot * 1.8, vec3(0.12, 0.05, 0.03), crust * 0.8);
}
"""
		_lava = ShaderMaterial.new(); _lava.shader = sh
	return _lava


func _lava_pool(at: Vector3, rad: float) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = rad; cm.bottom_radius = rad; cm.height = 0.1; cm.radial_segments = 24
	m.mesh = cm; m.material_override = lava_material(); m.position = at + Vector3(0, 0.08, 0)
	add_child(m)
	lava_pools.append([at, rad])
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.45, 0.1); l.light_energy = 2.0; l.omni_range = rad * 3.0
	l.position = at + Vector3(0, 1.2, 0); add_child(l)
	var sm := Smoke.new().build(at + Vector3(0, 0.2, 0), "embers")
	add_child(sm)


func _lava_river(a: Vector3, b: Vector3) -> void:
	var n := 10
	var prev := a
	for k in range(1, n + 1):
		var t := float(k) / n
		var p := a.lerp(b, t) + Vector3((b - a).z, 0, -(b - a).x).normalized() * sin(t * 6.0) * 3.0
		var seg := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.8, 0.1, prev.distance_to(p) + 0.6)
		seg.mesh = bm; seg.material_override = lava_material()
		seg.position = (prev + p) * 0.5 + Vector3(0, 0.07, 0)
		seg.rotation.y = atan2(p.x - prev.x, p.z - prev.z)
		add_child(seg)
		lava_pools.append([(prev + p) * 0.5, 1.0])
		prev = p


## The dark tower: a tall black spire with two horns, and between them the great flaming Eye of Honey.
func _tower(at: Vector3) -> void:
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.06, 0.05, 0.06); dark.roughness = 0.6; dark.metallic = 0.3
	var y := 0.0
	var body := StaticBody3D.new(); body.position = at
	var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 3.0; cyl.height = 30.0; cs.shape = cyl; cs.position.y = 15.0
	body.add_child(cs); add_child(body)
	for seg in [[3.4, 2.6, 10.0], [2.6, 1.9, 10.0], [1.9, 1.3, 9.0], [1.3, 1.0, 4.0]]:
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.bottom_radius = seg[0]; cm.top_radius = seg[1]; cm.height = seg[2]
		cm.radial_segments = 7; cm.material = dark; m.mesh = cm; m.position = at + Vector3(0, y + seg[2] * 0.5, 0)
		add_child(m)
		y += seg[2]
	for s in [-1.0, 1.0]:                                              # the horns
		var h := MeshInstance3D.new(); var hm := CylinderMesh.new(); hm.bottom_radius = 0.5; hm.top_radius = 0.02; hm.height = 6.0
		hm.material = dark; h.mesh = hm; h.position = at + Vector3(s * 1.6, y + 2.6, 0); h.rotation.z = -s * 0.25
		add_child(h)
	eye = Node3D.new(); eye.name = "EyeOfHoney"; eye.position = at + Vector3(0, y + 2.6, 0)
	add_child(eye)
	var ball := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.6; sm.height = 2.2
	var fire := StandardMaterial3D.new(); fire.albedo_color = Color(1.0, 0.55, 0.1); fire.emission_enabled = true
	fire.emission = Color(1.0, 0.5, 0.08); fire.emission_energy_multiplier = 4.0; fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = fire; ball.mesh = sm; ball.scale = Vector3(1.0, 0.6, 1.0)
	eye.add_child(ball)
	var pupil := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.22, 1.2, 0.2)
	var black := StandardMaterial3D.new(); black.albedo_color = Color(0, 0, 0); black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = black; pupil.mesh = pm; pupil.position = Vector3(0, 0, 1.55)
	eye.add_child(pupil)
	var flame := Smoke.new().build(Vector3(0, 0.6, 0), "embers")
	eye.add_child(flame)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.5, 0.1); l.light_energy = 4.0; l.omni_range = 30.0
	eye.add_child(l)


func _mine_door(at: Vector3, out: Vector3, level) -> void:
	var yaw := atan2(out.x, out.z)
	for p in [[Vector3(-3.6, 0, -0.5), "rocks_b", 6.0], [Vector3(3.6, 0, -0.5), "rocks_c", 6.0], [Vector3(0, 4.4, -1.2), "rocks_a", 9.0]]:
		Kit.place(self, p[1], at + (p[0] as Vector3).rotated(Vector3.UP, yaw), yaw, p[2], "box")
	tunnel_end = Passage.tunnel(self, at - out * 0.3, -out, 11.0, 4.4, 4.4)   # in under the rock, darker and darker
	var green := OmniLight3D.new(); green.light_color = Color(0.3, 1.0, 0.45); green.light_energy = 1.6; green.omni_range = 7.0
	green.position = at + out * 0.8 + Vector3(0, 2.0, 0); add_child(green)
	mine_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4.0, 4.0, 1.4); cs.shape = bs
	mine_area.add_child(cs); mine_area.position = tunnel_end + Vector3(0, 2.0, 0); mine_area.rotation.y = yaw
	mine_area.body_entered.connect(_into_mine)
	add_child(mine_area)


func _into_mine(b) -> void:
	var mine = get_parent().get("mine") if get_parent() else null
	if mine:
		mine.come_in_far(b)


func _ash() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.name = "Ash"
	p.position = c + Vector3(0, 16.0, 0); p.amount = 260; p.lifetime = 9.0
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.35, 0.33, 0.33, 0.9); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(r, 2, r)
	p.direction = Vector3(0.3, -1, 0.1); p.spread = 20.0; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.4
	p.gravity = Vector3(0.2, -0.6, 0)
	return p


func _embers() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.name = "Embers"
	p.position = c; p.amount = 140; p.lifetime = 4.0
	var q := QuadMesh.new(); q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.55, 0.15); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(r * 0.8, 0.5, r * 0.8)
	p.direction = Vector3.UP; p.spread = 25.0; p.initial_velocity_min = 1.0; p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, 0.4, 0)
	return p


func _process(dt: float) -> void:
	var m = get_tree().root.get_node_or_null("Main")
	if m == null or not m.has_method("all_pets"):
		return
	var near: Node3D = null; var nd := INF
	for p in m.all_pets():
		if not is_instance_valid(p):
			continue
		var d: float = p.global_position.distance_to(c)
		if d < nd:
			nd = d; near = p
		for pool in lava_pools:                                          # step in the lava: OW, up you go
			var q: Vector3 = pool[0]
			if Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < pool[1] and p.global_position.y < c.y + 0.6:
				var t := Time.get_ticks_msec() / 1000.0
				if t - _ow.get(p, -9.0) > 0.6:
					_ow[p] = t
					scorched += 1
					p.velocity.y = HOT
					var out := Vector3(p.global_position.x - q.x, 0, p.global_position.z - q.z).normalized()
					p.velocity.x = out.x * 5.0; p.velocity.z = out.z * 5.0
					if p.speech:
						p.speech.say(["HOT HOT HOT!", "OW OW OW!", "My hooves!", "*sizzle*"][randi() % 4])
	if eye and near and nd < r * 3.0:                                     # the Eye turns to watch the nearest of you
		var want := near.global_position - eye.global_position
		var yaw := atan2(want.x, want.z)
		eye.rotation.y = lerp_angle(eye.rotation.y, yaw, minf(1.0, dt * 1.5))
