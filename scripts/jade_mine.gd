extends Node3D
class_name JadeMine
## The jadeite mine (docs/refs: the Jadeite Mineshaft concepts): near the end of the grand climb a rockfall
## blocks the trail, and beside it is the mine's timber-framed mouth. The only way on is through: the mine cuts
## through the mountain and comes out at Mount Gloom (mount_gloom.gd), where a dolphin flies you to the peak.
## Inside (its own space, deep under everything, like the bee cave) a long shaft that opens into a
## great chamber. Glowing green jadeite grows out of the walls; split open, the stones ooze honey. Rails, carts
## heaped with jade, scaffolds and ladders, strings of red lanterns, barrels of mine-honey booze. And the
## Stinky Mine Bees: chipping at the jade to get the honey out, and farting. A lot. Stand too close and you'll
## keel over.

const MOUTH := Vector3(-174.0, 160.0, -800.0)       # the way in, beside the trail past the monastery (facing east)
const INSIDE := Vector3(-40.0, -205.0, -60.0)       # the mine itself (its own space, deep under everything)
const SHAFT := 40.0                                 # the shaft's length (along -z), then the chamber
const HALL := 22.0                                  # the chamber's half size
const BEES := 7

const ORE_SURFACE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_tint : source_color = vec4(0.40, 0.32, 0.26, 1.0);
uniform float tex_scale = 0.37;
uniform float bounce = 0.18;
uniform float rough_base = 0.89;
uniform bool from_vertex = false;
uniform bool wood_grain = false;
varying vec3 world_p;
varying vec3 world_n;
void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 w = pow(abs(normalize(world_n)), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.00001);
	vec3 at = world_p * tex_scale;
	vec2 x_proj = wood_grain ? at.yz * vec2(0.56, 1.25) : at.yz;
	vec2 z_proj = wood_grain ? at.yx * vec2(0.56, 1.25) : at.xy;
	vec3 texel = texture(grit, x_proj).rgb * w.x + texture(grit, at.xz).rgb * w.y + texture(grit, z_proj).rgb * w.z;
	float grit_value = dot(texel, vec3(0.21, 0.72, 0.07));
	vec3 tint = from_vertex ? COLOR.rgb : base_tint.rgb;
	float strata = sin(world_p.y * 1.1 + 0.22 * world_p.x + 0.28 * sin(world_p.z * 0.73));
	float patches = sin(world_p.x * 0.38 + world_p.z * 0.56) * sin(world_p.z * 0.74 - world_p.x * 0.19);
	float weather = wood_grain ? 0.92 + 0.11 * patches : 0.94 + 0.105 * strata + 0.13 * patches;
	vec3 layer = tint * (0.58 + texel * 1.12) * weather;
	ALBEDO = layer;
	EMISSION = layer * bounce * vec3(1.0, 0.92, 0.78);
	ROUGHNESS = clamp(rough_base + 0.13 * (0.37 - grit_value) + 0.065 * patches, 0.46, 0.97);
}
"""

var entry := Vector3.ZERO           # where you arrive inside
var mouth_area: Area3D
var exit_area: Area3D
var far_area: Area3D                # the far end of the great chamber: on out to Mount Gloom
var far_inside := Vector3.ZERO      # where you arrive coming back in from Mount Gloom
var gate: Node3D
var mouth_end := Vector3.ZERO
var bees: Array = []
var crystals := 0
var visits := 0                     # (tests)
var _jade: StandardMaterial3D
var _dirt: Material
var _rock: Material
var _ore_surface_shader: Shader
var _work_bays: Dictionary = {}
var _strata: SurfaceTool
var _veins: SurfaceTool


func build(level) -> JadeMine:
	name = "JadeMine"
	_jade = Mats.jadeite().duplicate() as StandardMaterial3D
	_jade.emission_energy_multiplier = 0.48
	_jade.rim = 0.32
	var stone := Mats.painted("rock")
	if stone == null:
		stone = Mats.stone_texture()
	_dirt = _ore_surface(stone, Color(0.44, 0.35, 0.26), 0.46, 0.39, 0.84)
	_rock = _ore_surface(stone, Color(0.36, 0.33, 0.28), 0.29, 0.24, 0.87)
	_mouth(level)
	_shaft()
	_chamber()
	_bees()
	return self


# ------------------------------------------------------------------ outside

func _mouth(level) -> void:
	gate = Node3D.new(); gate.name = "MineGate"; gate.position = MOUTH; gate.rotation.y = PI   # (opens east, onto the trail)
	add_child(gate)
	var m := Vector3.ZERO
	for p in [[Vector3(0.5, 0, -4.4), "rocks_b", 6.5], [Vector3(0.5, 0, 4.4), "rocks_c", 6.5], [Vector3(1.5, 5.0, 0), "rocks_a", 10.0]]:
		Kit.place(gate, p[1], m + p[0], 0.0, p[2], "box")
	var wood := Mats.dark_wood()
	for z in [-2.4, 2.4]:                                              # the timber frame
		_gbeam(m + Vector3(-0.4, 2.1, z), Vector3(0.35, 4.2, 0.35), wood)
	_gbeam(m + Vector3(-0.4, 4.3, 0), Vector3(0.45, 0.45, 5.6), wood)
	var glow := OmniLight3D.new(); glow.light_color = Color(0.3, 1.0, 0.45); glow.light_energy = 2.2; glow.omni_range = 9.0
	glow.position = m + Vector3(-1.0, 2.0, 0); gate.add_child(glow)
	var sign := Label3D.new(); sign.text = "JADEITE MINE\n(mind the smell)"; sign.font_size = 52; sign.pixel_size = 0.008
	sign.modulate = Color(0.55, 1.0, 0.6); sign.outline_size = 10; sign.position = m + Vector3(-0.8, 5.4, 0)
	sign.rotation.y = -PI * 0.5
	gate.add_child(sign)
	for k in 6:                                                        # rails out of the mouth
		_gbeam(m + Vector3(-1.5 - k * 1.2, 0.05, 0), Vector3(0.25, 0.1, 2.0), wood)
	for z in [-0.6, 0.6]:
		_gbeam(m + Vector3(-4.5, 0.14, z), Vector3(7.5, 0.08, 0.08), _steel())
	_gcart(m + Vector3(-6.0, 0.0, 0.0), PI * 0.5)
	for k in 5:                                                        # jade lying about
		_gcrystal(m + Vector3(-2.5 - k * 1.7, 0, -3.2 + (k % 2) * 6.4), Vector3.UP, 0.5 + (k % 3) * 0.25)
	gate.add_child(Smoke.new().build(m + Vector3(-0.6, 3.6, 0), "chimney"))  # (the smell, wafting out)
	mouth_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.6, 4.0, 4.2); cs.shape = bs
	mouth_end = Passage.tunnel(self, MOUTH + Vector3(-0.3, 0, 0), Vector3(-1, 0, 0), 11.0, 4.4, 4.4)   # in under the rock, darker and darker
	mouth_area.add_child(cs); mouth_area.position = mouth_end + Vector3(0, 2.0, 0)
	mouth_area.body_entered.connect(_on_mouth)
	add_child(mouth_area)


func _gbeam(at: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; bm.material = mat
	m.mesh = bm; m.position = at
	gate.add_child(m)


func _gcart(at: Vector3, yaw: float) -> void:
	_cart(gate.transform * at, yaw + gate.rotation.y)


func _gcrystal(at: Vector3, dir: Vector3, size: float) -> void:
	_crystal(gate.transform * at, dir, size)


func _on_mouth(b) -> void:
	if b is Pet and not b.puppet and not b.has_meta("passing"):
		visits += 1
		_through(b, entry + Vector3(randf_range(-1, 1), 0.6, 0), Vector3(0, 0, -1))


func _on_exit(b) -> void:
	if b is Pet and not b.puppet and not b.has_meta("passing"):
		_through(b, mouth_end + Vector3(2.6, 0.6, randf_range(-0.8, 0.8)), Vector3(1, 0, 0))


func _on_far(b) -> void:
	if b is Pet and not b.puppet and not b.has_meta("passing"):
		var g = get_parent().get("gloom") if get_parent() else null
		var to: Vector3 = g.arrive if g else MOUTH + Vector3(4.0, 0.6, 0)
		_through(b, to + Vector3(randf_range(-1, 1), 0.6, 0), g.facing if g else Vector3(1, 0, 0))


## Back in from Mount Gloom: arrive at the chamber's far end.
func come_in_far(b) -> void:
	if b is Pet and not b.puppet and not b.has_meta("passing"):
		_through(b, far_inside + Vector3(randf_range(-1, 1), 0.6, 0), Vector3(0, 0, 1))


func _through(p, to: Vector3, look: Vector3) -> void:
	var m = get_tree().root.get_node_or_null("Main")
	if m and m.has_method("pass_through"):
		m.pass_through(p, to, look)
		var f = p.get("friend")
		if f and is_instance_valid(f) and not f.controlled and not f.has_meta("passing"):
			m.pass_through(f, to + Vector3(1.5, 0, 0.5), look)
	else:
		p.global_position = to
		p.velocity = Vector3.ZERO


# ------------------------------------------------------------------ inside: the shaft

func _shaft() -> void:
	var c := INSIDE
	entry = c + Vector3(0, 0, 1.6)                                     # (the dark back end of the shaft: walk on in)
	Passage.zone(c + Vector3(0, 0, -9.0), c + Vector3(0, 0, 2.8), 4.5)
	_floor(c + Vector3(0, 0, -SHAFT * 0.5 + 2.0), Vector2(9.0, SHAFT + 4.0))
	for side in [-1.0, 1.0]:                                            # walls, ceiling
		_wall(c + Vector3(side * 5.5, 3.5, -SHAFT * 0.5 + 2.0), Vector3(2.0, 9.0, SHAFT + 4.0))
	_wall(c + Vector3(0, 7.5, -SHAFT * 0.5 + 2.0), Vector3(13.0, 2.0, SHAFT + 4.0))
	_wall(c + Vector3(0, 3.5, 4.5), Vector3(13.0, 9.0, 1.0))           # the back, behind where you come in
	var wood := Mats.dark_wood()
	for k in 8:                                                        # timber frames down the shaft, lanterns on them
		var z := -1.0 - k * 5.2
		for x in [-3.9, 3.9]:
			_beam(c + Vector3(x, 3.0, z), Vector3(0.4, 6.0, 0.4), wood)
		_beam(c + Vector3(0, 6.1, z), Vector3(8.4, 0.45, 0.45), wood)
		add_child(HangingLantern.new().build(c + Vector3(-3.2 if k % 2 else 3.2, 5.4, z + 0.3), 0.35, k % 2 == 0))
	_rails(c + Vector3(0, 0, 0), c + Vector3(0, 0, -SHAFT - HALL * 0.6))
	for k in 14:                                                       # jade growing out of the walls
		var side := -1.0 if k % 2 else 1.0
		var at := c + Vector3(side * 4.4, randf_range(0.8, 5.2), -3.0 - k * 2.7)
		_cluster(at, Vector3(-side, randf_range(-0.2, 0.4), 0).normalized(), randf_range(0.5, 1.0))
	for k in 4:
		_cart(c + Vector3(0, 0, -8.0 - k * 8.0), 0.0)
	for k in 6:                                                        # barrels and crates along the sides
		var side := -1.0 if k % 2 else 1.0
		_barrel(c + Vector3(side * 3.1, 0, -5.5 - k * 6.0))
	exit_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(8.0, 4.0, 1.2); cs.shape = bs
	exit_area.add_child(cs); exit_area.position = c + Vector3(0, 2.0, 3.2)
	exit_area.body_entered.connect(_on_exit)
	add_child(exit_area)
	var way := Label3D.new(); way.text = "WAY OUT  ^"; way.font_size = 48; way.pixel_size = 0.008
	way.modulate = Color(1.0, 0.9, 0.6); way.outline_size = 10; way.position = c + Vector3(0, 4.6, 3.9); way.rotation.y = PI
	add_child(way)
	var fresh := OmniLight3D.new(); fresh.light_color = Color(0.9, 0.95, 1.0); fresh.light_energy = 1.2; fresh.omni_range = 8.0
	fresh.position = c + Vector3(0, 4.0, 2.5); add_child(fresh)


# ------------------------------------------------------------------ inside: the great chamber

func _chamber() -> void:
	var c := INSIDE + Vector3(0, 0, -SHAFT - HALL)
	_floor(c, Vector2(HALL * 2.0, HALL * 2.0))
	for side in [-1.0, 1.0]:
		_wall(c + Vector3(side * (HALL + 1.0), 7.0, 0), Vector3(2.0, 16.0, HALL * 2.0 + 2.0))
	_wall(c + Vector3(-HALL * 0.5 - 4.0, 7.0, HALL + 1.0), Vector3(HALL - 4.0, 16.0, 2.0))     # the front (the shaft comes in between)
	_wall(c + Vector3(HALL * 0.5 + 4.0, 7.0, HALL + 1.0), Vector3(HALL - 4.0, 16.0, 2.0))
	_wall(c + Vector3(0, 11.0, HALL + 1.0), Vector3(10.0, 8.0, 2.0))
	_wall(c + Vector3(-HALL * 0.5 - 3.0, 7.0, -HALL - 1.0), Vector3(HALL - 2.0, 16.0, 2.0))   # the back, with a way on through
	_wall(c + Vector3(HALL * 0.5 + 3.0, 7.0, -HALL - 1.0), Vector3(HALL - 2.0, 16.0, 2.0))
	_wall(c + Vector3(0, 10.5, -HALL - 1.0), Vector3(8.0, 9.0, 2.0))
	_floor(c + Vector3(0, 0, -HALL - 4.0), Vector2(8.0, 8.0))
	_wall(c + Vector3(0, 3.0, -HALL - 8.5), Vector3(8.0, 6.0, 1.0))
	far_inside = c + Vector3(0, 0, -HALL - 5.4)                         # (the far tunnel's black end)
	Passage.zone(c + Vector3(0, 0, -HALL + 1.0), c + Vector3(0, 0, -HALL - 7.0), 4.0)
	far_area = Area3D.new()
	var fcs := CollisionShape3D.new(); var fbs := BoxShape3D.new(); fbs.size = Vector3(6.0, 4.0, 1.2); fcs.shape = fbs
	far_area.add_child(fcs); far_area.position = c + Vector3(0, 2.0, -HALL - 7.4)
	far_area.body_entered.connect(_on_far)
	add_child(far_area)
	var daylight := OmniLight3D.new(); daylight.light_color = Color(1.0, 0.45, 0.2); daylight.light_energy = 3.0; daylight.omni_range = 10.0
	daylight.position = c + Vector3(0, 3.0, -HALL - 5.0); add_child(daylight)   # (a red glow from the far end: Mount Gloom)
	var on := Label3D.new(); on.text = "THIS WAY: OUT THE OTHER SIDE"; on.font_size = 44; on.pixel_size = 0.008
	on.modulate = Color(1.0, 0.6, 0.35); on.outline_size = 10; on.position = c + Vector3(0, 6.0, -HALL + 0.1)
	add_child(on)
	_wall(c + Vector3(0, 15.0, 0), Vector3(HALL * 2.0 + 2.0, 2.0, HALL * 2.0 + 2.0))
	# the great jade boulders in the middle, split open and running with honey
	var goop := Valley.goop_material()
	for b in [[Vector3(-4.0, 0, -3.0), 3.4], [Vector3(6.0, 0, 4.0), 2.6], [Vector3(-9.0, 0, 8.0), 2.0]]:
		var at: Vector3 = c + b[0]
		_boulder(at, b[1])
		var pool := Valley.honey_pool(float(b[1]) * 1.2, 0.37, 110 + int(float(b[1]) * 10.0))
		pool.position = at + Vector3(b[1] * 0.4, 0.04, b[1] * 0.5)
		add_child(pool)
		for k in 4:                                                    # honey oozing out of the cracks, down its sides
			var a := TAU * k / 4.0 + 0.4
			var blob := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = b[1] * 0.07; sm.height = b[1] * 0.8
			blob.mesh = sm; blob.material_override = goop
			blob.position = at + Vector3(cos(a) * b[1] * 0.78, b[1] * 0.45, sin(a) * b[1] * 0.78)
			add_child(blob)
	for k in 28:                                                       # jade out of every wall and the roof
		var side := k % 4
		var along := randf_range(-HALL + 2.0, HALL - 2.0)
		var out: Vector3 = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][side]
		var at := c - out * (HALL - 0.1) + Vector3(out.z, 0, out.x) * along + Vector3(0, randf_range(1.0, 12.0), 0)
		if side == 2 and absf(along) < 6.0:
			continue                                                     # (not across the way in)
		_cluster(at, out, randf_range(0.7, 1.6))
	for k in 10:
		_cluster(c + Vector3(randf_range(-HALL + 3, HALL - 3), 13.9, randf_range(-HALL + 3, HALL - 3)), Vector3.DOWN, randf_range(0.6, 1.2))
	# scaffolds, with platforms and ladders, and red lanterns strung between them
	var towers := [c + Vector3(-HALL + 4.0, 0, -HALL + 4.0), c + Vector3(HALL - 4.0, 0, -HALL + 4.0), c + Vector3(HALL - 4.0, 0, 6.0)]
	for t in towers:
		_scaffold(t)
	_ore_works(c)
	_ore_geology(c)
	_flush_works(c)
	_rails(c + Vector3(0, 0, HALL), c + Vector3(-12.0, 0, -12.0))
	_rails(c + Vector3(0, 0, HALL - 6.0), c + Vector3(12.0, 0, -10.0))
	for k in 3:
		_cart(c + Vector3(-4.0 - k * 2.6, 0, -2.0 - k * 3.0), -0.78)
	# honey vats and a booze table
	for k in 4:
		_vat(c + Vector3(10.0 + (k % 2) * 2.6, 0, -6.0 - (k / 2) * 2.6))
	var table := c + Vector3(-HALL + 4.0, 0, 6.0)
	_beam(table + Vector3(0, 0.9, 0), Vector3(3.2, 0.12, 1.2), Mats.wood())
	for x in [-1.4, 1.4]:
		_beam(table + Vector3(x, 0.45, 0), Vector3(0.12, 0.9, 1.0), Mats.wood())
	for k in 5:                                                        # MINE HONEY BOOZE
		_bottle(table + Vector3(-1.2 + k * 0.55, 0.96, randf_range(-0.3, 0.3)))
	var lbl := Label3D.new(); lbl.text = "MINE HONEY BOOZE"; lbl.font_size = 40; lbl.pixel_size = 0.006
	lbl.modulate = Color(1.0, 0.8, 0.35); lbl.outline_size = 8; lbl.position = table + Vector3(0, 1.9, 0); lbl.rotation.y = PI * 0.5
	add_child(lbl)
	for p in [c + Vector3(-HALL + 3.0, 1.2, 0.0), c + Vector3(3.0, 1.0, HALL - 3.0)]:   # honey to find
		add_child(HoneyPot.new().build(p))
	for p in [Vector3(-16, 5, -10), Vector3(16, 6, -2), Vector3(-13, 7.0, 12), Vector3(11.5, 9.0, -16)]:
		_work_light(c + p, Color(0.36, 0.92, 0.58), 1.25, 12.5)
	_work_light(c + Vector3(0, 7.2, 3), Color(1.0, 0.72, 0.43), 2.15, 30.0)
	_work_light(c + Vector3(-11.6, 6.5, -12), Color(1.0, 0.63, 0.35), 1.12, 13.0)
	_work_light(c + Vector3(12.8, 6.5, 4.0), Color(1.0, 0.67, 0.41), 1.20, 16.0)
	add_child(_dust(c))


# ------------------------------------------------------------------ the bees

func _bees() -> void:
	var c := INSIDE + Vector3(0, 0, -SHAFT - HALL)
	var spots := [c + Vector3(-4.0, 0, -3.0), c + Vector3(6.0, 0, 4.0), c + Vector3(-9.0, 0, 8.0), c + Vector3(HALL - 3.0, 0, -6.0),
		c + Vector3(-HALL + 3.0, 0, -8.0), INSIDE + Vector3(3.0, 0, -18.0), INSIDE + Vector3(-3.0, 0, -30.0)]
	var names := ["Buzzwell", "Old Stinger", "Pip", "Gassy Gus", "Nectarine", "Big Mo", "Whiffy"]
	for i in BEES:
		var b := MineBee.new().build(spots[i % spots.size()], names[i], i)
		add_child(b)
		bees.append(b)


# ------------------------------------------------------------------ pieces

func _floor(at: Vector3, size: Vector2) -> void:
	var b := StaticBody3D.new(); b.position = at + Vector3(0, -0.5, 0)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(size.x, 1.0, size.y); bm.material = _dirt
	m.mesh = bm; b.add_child(m)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = bm.size; cs.shape = bs; b.add_child(cs)
	add_child(b)


func _wall(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	bm.subdivide_width = clampi(int(size.x / 1.5), 1, 30); bm.subdivide_height = clampi(int(size.y / 1.5), 1, 30); bm.subdivide_depth = clampi(int(size.z / 1.5), 1, 30)
	m.mesh = bm; m.material_override = _rock; b.add_child(m)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; b.add_child(cs)
	add_child(b)


func _beam(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; bm.material = mat
	m.mesh = bm; m.position = at
	add_child(m)
	return m


static var _steel_mat: StandardMaterial3D
static func _steel() -> StandardMaterial3D:
	if _steel_mat == null:
		_steel_mat = StandardMaterial3D.new(); _steel_mat.albedo_color = Color(0.4, 0.38, 0.36); _steel_mat.metallic = 0.8; _steel_mat.roughness = 0.4
	return _steel_mat


func _rails(a: Vector3, b: Vector3) -> void:
	var d := b - a; d.y = 0
	var len_ := d.length(); var dir := d / len_
	var yaw := atan2(dir.x, dir.z)
	var side := Vector3(dir.z, 0, -dir.x)
	for s in [-0.6, 0.6]:
		var r := _beam((a + b) * 0.5 + side * s + Vector3(0, 0.12, 0), Vector3(0.08, 0.08, len_), _steel())
		r.rotation.y = yaw
	var wood := Mats.wood()
	for k in int(len_ / 1.1):
		var t := _beam(a + dir * (k * 1.1 + 0.5) + Vector3(0, 0.04, 0), Vector3(1.8, 0.08, 0.25), wood)
		t.rotation.y = yaw


func _cart(at: Vector3, yaw: float) -> void:
	var root := StaticBody3D.new(); root.position = at; root.rotation.y = yaw
	var wood := Mats.wood()
	for p in [[Vector3(0, 0.55, 0), Vector3(1.4, 0.15, 2.0)], [Vector3(-0.68, 0.9, 0), Vector3(0.08, 0.7, 2.0)], [Vector3(0.68, 0.9, 0), Vector3(0.08, 0.7, 2.0)],
			[Vector3(0, 0.9, -0.98), Vector3(1.4, 0.7, 0.08)], [Vector3(0, 0.9, 0.98), Vector3(1.4, 0.7, 0.08)]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = p[1]; bm.material = wood
		m.mesh = bm; m.position = p[0]; root.add_child(m)
	for x in [-0.72, 0.72]:
		for z in [-0.6, 0.6]:
			var w := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.28; cm.bottom_radius = 0.28; cm.height = 0.1
			cm.material = _steel(); w.mesh = cm; w.position = Vector3(x, 0.28, z); w.rotation.z = PI * 0.5
			root.add_child(w)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.5, 1.3, 2.1); cs.shape = bs; cs.position.y = 0.65
	root.add_child(cs)
	add_child(root)
	for k in 5:                                                        # heaped with jade
		_crystal(at + Vector3(randf_range(-0.4, 0.4), 1.1, randf_range(-0.7, 0.7)).rotated(Vector3.UP, 0.0), Vector3(randf_range(-0.5, 0.5), 1, randf_range(-0.5, 0.5)).normalized(), randf_range(0.35, 0.55))


func _barrel(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.42; cm.height = 1.0
	cm.material = Mats.wood(); m.mesh = cm; m.position = at + Vector3(0, 0.5, 0)
	add_child(m)
	for y in [0.2, 0.8]:
		var band := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.44; bm.bottom_radius = 0.44; bm.height = 0.06
		bm.material = _steel(); band.mesh = bm; band.position = at + Vector3(0, y, 0)
		add_child(band)


func _vat(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.0; cm.bottom_radius = 0.9; cm.height = 1.1
	cm.material = Mats.wood(); m.mesh = cm; m.position = at + Vector3(0, 0.55, 0)
	add_child(m)
	var top := MeshInstance3D.new(); var tm := CylinderMesh.new(); tm.top_radius = 0.92; tm.bottom_radius = 0.92; tm.height = 0.04
	top.mesh = tm; top.material_override = Valley.goop_material(); top.position = at + Vector3(0, 1.06, 0)
	top.set_instance_shader_parameter("len", 0.0)
	add_child(top)


func _bottle(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.12; cm.height = 0.38
	cm.material = Mats.honey(); m.mesh = cm; m.position = at + Vector3(0, 0.19, 0)
	add_child(m)


## One jadeite crystal: a six-sided green prism, glowing a little, pointing [dir].
func _crystal(at: Vector3, dir: Vector3, size: float) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = size * 0.08; cm.bottom_radius = size * 0.32; cm.height = size * 1.4; cm.radial_segments = 6; cm.rings = 1
	cm.material = _jade; m.mesh = cm
	m.position = at + dir * size * 0.6
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.01:
		m.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	crystals += 1


func _cluster(at: Vector3, out: Vector3, size: float) -> void:
	for k in 5:
		var d := (out + Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))).normalized()
		_crystal(at, d, size * randf_range(0.6, 1.2))


## A great split boulder of jade.
func _boulder(at: Vector3, r: float) -> void:
	var b := StaticBody3D.new(); b.position = at
	var cs := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = r * 0.85; cs.shape = sp; cs.position.y = r * 0.6
	b.add_child(cs)
	add_child(b)
	for k in 7:
		var a := TAU * k / 7.0
		var d := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
		_crystal(at + Vector3(cos(a) * r * 0.35, 0, sin(a) * r * 0.35), d, r * randf_range(0.75, 1.05))
	var core := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = r * 0.8; sm.height = r * 1.3; sm.radial_segments = 7; sm.rings = 4
	sm.material = _jade; core.mesh = sm; core.position = at + Vector3(0, r * 0.55, 0)
	add_child(core)


func _scaffold(at: Vector3) -> void:
	# The original three standing colliders are retained at their exact elevations and sizes.
	for y in [3.0, 6.0, 8.6]:
		var deck := StaticBody3D.new(); deck.position = at + Vector3(0, y, 0)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(3.6, 0.16, 3.6)
		cs.shape = bs; deck.add_child(cs); add_child(deck)
		var base: Vector3 = deck.position
		for k in 10:
			_work_box("unplaned", base + Vector3(0.0, 0.008 * sin(k * 2.7), (k - 4.5) * 0.353), Vector3(3.57, 0.16, 0.336))
		for s in [-1.0, 1.0]:
			_work_box("hewn", base + Vector3(s * 1.56, -0.16, 0.0), Vector3(0.29, 0.34, 3.80))
			_work_box("hewn", base + Vector3(0.0, -0.16, s * 1.56), Vector3(3.80, 0.34, 0.29))
	for x in [-1.60, 1.60]:
		for z in [-1.60, 1.60]:
			var foot := at + Vector3(x, 0.0, z)
			_work_box("hewn", foot + Vector3.UP * 4.64, Vector3(0.44, 9.28, 0.43))
			_work_box("iron", foot + Vector3.UP * 0.30, Vector3(0.48, 0.60, 0.46))
			for y in [2.82, 5.82, 8.42]:
				_work_box("iron", foot + Vector3.UP * float(y), Vector3(0.47, 0.14, 0.46))
	for s in [-1.0, 1.0]:
		var side: float = s
		for y in [0.35, 3.15, 6.18]:
			var level_y: float = y
			for d in [-1.0, 1.0]:
				var slope: float = d
				_work_bar("hewn", at + Vector3(side * 1.65, level_y, slope * 1.45),
					at + Vector3(side * 1.65, level_y + 2.42, -slope * 1.45), 0.18, 0.19)
			_work_bar("hewn", at + Vector3(-1.48, level_y, side * 1.65),
				at + Vector3(1.48, level_y + 2.45, side * 1.65), 0.16, 0.19)
	for x in [-0.50, 0.50]:
		_work_bar("hewn", at + Vector3(x, 0.15, 1.98), at + Vector3(x, 9.12, 1.98), 0.11, 0.13)
	for k in 24:
		_work_box("unplaned", at + Vector3(0, 0.29 + k * 0.365, 2.00), Vector3(1.03, 0.09, 0.12))


func _ore_works(c: Vector3) -> void:
	# Salvage gantries step up around the whole back; the central rail crossing is visibly open.
	_catwalk(c + Vector3(-16.2, 8.6, -18), c + Vector3(16.2, 8.6, -18), 2.63)
	_catwalk(c + Vector3(18, 8.6, -16.2), c + Vector3(18, 8.6, 4.2), 2.79)
	_catwalk(c + Vector3(-18, 6.0, -16.2), c + Vector3(-18, 6.0, 1.1), 2.41)
	_catwalk(c + Vector3(18, 6.0, -15.3), c + Vector3(18, 6.0, 3.2), 2.34)
	# Suspended diagonal ore braces load onto the towers, not onto the crossing below.
	for side in [-1.0, 1.0]:
		var s: float = side
		for k in 5:
			var z := -16.5 + k * 5.05
			_work_bar("hewn", c + Vector3(s * 20.4, 4.6, z), c + Vector3(s * 16.45, 8.40, z), 0.28, 0.33)
			_work_bar("hewn", c + Vector3(s * 20.5, 11.6, z), c + Vector3(s * 17.0, 8.50, z), 0.21, 0.28)
		for k in 4:
			var x := s * (3.0 + k * 4.2)
			_work_bar("hewn", c + Vector3(x, 5.5, -21.3), c + Vector3(x, 8.5, -16.86), 0.28, 0.32)
	# Heavy entry timbers frame the open hall, without changing the original opening or ceiling.
	for z in [19.0, 15.5]:
		var rz: float = z
		for side in [-1.0, 1.0]:
			var s: float = side
			_work_box("hewn", c + Vector3(s * 4.67, 3.62, rz), Vector3(0.63, 7.24, 0.62))
			_work_bar("hewn", c + Vector3(s * 4.7, 5.39, rz), c + Vector3(s * 2.52, 7.24, rz), 0.42, 0.46)
			_work_box("iron", c + Vector3(s * 4.68, 0.36, rz), Vector3(0.67, 0.72, 0.65))
		_work_box("hewn", c + Vector3(0, 7.31, rz), Vector3(10.53, 0.55, 0.68))
	# Ore hoist: a timber derrick, cable drop and hanging loaded tray away from the playable rails.
	var pivot := c + Vector3(-17.1, 6.0, -1.1)
	_work_bar("hewn", pivot, pivot + Vector3(0, 5.2, 0), 0.45, 0.51)
	_work_bar("hewn", pivot + Vector3(-2.5, 3.7, 1.7), pivot + Vector3(5.05, 5.95, -0.65), 0.35, 0.48)
	_work_bar("hewn", pivot + Vector3(0.0, 2.05, 0.0), pivot + Vector3(3.06, 5.40, -0.44), 0.26, 0.28)
	var hook := pivot + Vector3(4.78, 5.78, -0.58)
	_work_bar("cable", hook, hook + Vector3.DOWN * 5.48, 0.037, 0.037)
	var basket := hook + Vector3.DOWN * 5.90
	_work_box("unplaned", basket, Vector3(1.52, 0.16, 1.11))
	for x in [-0.68, 0.68]:
		_work_box("hewn", basket + Vector3(x, 0.22, 0), Vector3(0.14, 0.46, 1.2))
	for z in [-0.51, 0.51]:
		_work_box("hewn", basket + Vector3(0, 0.22, z), Vector3(1.53, 0.46, 0.13))
	for u in [-1.0, 1.0]:
		var s: float = u
		_work_bar("cable", basket + Vector3(s * 0.60, 0.35, s * 0.47), basket + Vector3.UP * 1.04, 0.029, 0.029)
		_work_bar("cable", basket + Vector3(s * 0.60, 0.35, -s * 0.47), basket + Vector3.UP * 1.04, 0.029, 0.029)
	_crystal(basket + Vector3(-0.24, 0.19, -0.05), Vector3(-0.28, 0.94, -0.12).normalized(), 0.64)
	_crystal(basket + Vector3(0.34, 0.20, 0.10), Vector3(0.14, 0.90, 0.13).normalized(), 0.54)

	_lantern_string(c + Vector3(-17.4, 8.35, -15.2), c + Vector3(17.3, 8.35, -15.1), 1.00)
	_lantern_string(c + Vector3(-17.8, 8.8, -13.6), c + Vector3(17.8, 9.0, 5.1), 2.25)
	_lantern_string(c + Vector3(-19.3, 8.5, 7.9), c + Vector3(17.8, 8.9, 5.6), 2.57)
	_lantern_string(c + Vector3(-4.4, 7.2, 15.4), c + Vector3(4.4, 7.2, 15.4), 0.86)


func _catwalk(a: Vector3, b: Vector3, width: float) -> void:
	var along := (b - a).normalized()
	var across := Vector3.UP.cross(along)
	var length := a.distance_to(b)
	var planks := maxi(1, int(ceil(length / 0.42)))
	var pitch := length / planks
	var deck_axes := Basis(across, Vector3.UP, along)
	for i in planks:
		var p := a + along * ((float(i) + 0.5) * pitch)
		_work_box("unplaned", p + Vector3.UP * (0.015 * sin(i * 2.19)),
			Vector3(width + 0.075 * sin(i * 1.65), 0.18, pitch * 0.89), deck_axes)
	for side in [-1.0, 1.0]:
		var s: float = side
		var edge := across * s * (width * 0.5 - 0.16)
		_work_bar("hewn", a + edge - Vector3.UP * 0.22, b + edge - Vector3.UP * 0.22, 0.33, 0.34)
		_work_bar("hewn", a + edge + Vector3.UP * 0.95, b + edge + Vector3.UP * 0.95, 0.13, 0.15)
		_work_bar("unplaned", a + edge + Vector3.UP * 0.46, b + edge + Vector3.UP * 0.46, 0.095, 0.105)
		for k in maxi(2, int(ceil(length / 2.05))) + 1:
			var q := a + along * minf(float(k) * 2.05, length)
			_work_box("hewn", q + edge + Vector3.UP * 0.47, Vector3(0.14, 1.09, 0.14))
			_work_box("iron", q + edge + Vector3.UP * 0.07, Vector3(0.16, 0.11, 0.16))
	for k in maxi(1, int(length / 2.1)):
		var p := a + along * ((float(k) + 0.45) * 2.1) - Vector3.UP * 0.31
		_work_bar("hewn", p - across * (width * 0.65), p + across * (width * 0.65), 0.35, 0.26)


func _lantern_string(a: Vector3, b: Vector3, sag: float) -> void:
	var segments := maxi(7, int(ceil(a.distance_to(b) / 1.45)))
	for i in segments:
		var p := _catenary(a, b, float(i) / segments, sag)
		var q := _catenary(a, b, float(i + 1) / segments, sag)
		_work_bar("cable", p, q, 0.025, 0.025)
	var n := maxi(2, int(a.distance_to(b) / 2.6))
	for k in n:
		var t := (float(k) + 0.5) / n
		var p := _catenary(a, b, t, sag)
		# Crisper red points, but don't overfill a mobile scene with individual light sources.
		add_child(HangingLantern.new().build(p, 0.28 + 0.085 * sin(k * 2.17), k % 5 == 2))


static func _catenary(a: Vector3, b: Vector3, t: float, sag: float) -> Vector3:
	return a.lerp(b, t) - Vector3.UP * (sag * 4.0 * t * (1.0 - t))


func _work_box(key: String, at: Vector3, size: Vector3, rotation := Basis.IDENTITY) -> void:
	if not _work_bays.has(key):
		_work_bays[key] = []
	_work_bays[key].append(Transform3D(rotation * Basis.from_scale(size), at))


func _work_bar(key: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
	var axis := (b - a).normalized()
	var right := (Vector3.FORWARD if absf(axis.z) < 0.92 else Vector3.RIGHT).cross(axis).normalized()
	var basis := Basis(right, axis, right.cross(axis))
	_work_box(key, (a + b) * 0.5, Vector3(width, b.distance_to(a), depth), basis)


func _work_light(at: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new(); light.light_color = color; light.light_energy = energy
	light.omni_range = radius; light.omni_attenuation = 1.35; light.position = at
	add_child(light)


func _ore_surface(tex: Texture2D, tint: Color, uv: float, bounce: float, roughness: float, vertex := false, timber := false) -> ShaderMaterial:
	if _ore_surface_shader == null:
		_ore_surface_shader = Shader.new()
		_ore_surface_shader.code = ORE_SURFACE
	var material := ShaderMaterial.new()
	material.shader = _ore_surface_shader
	material.set_shader_parameter("grit", tex)
	material.set_shader_parameter("base_tint", tint)
	material.set_shader_parameter("tex_scale", uv)
	material.set_shader_parameter("bounce", bounce)
	material.set_shader_parameter("rough_base", roughness)
	material.set_shader_parameter("from_vertex", vertex)
	material.set_shader_parameter("wood_grain", timber)
	return material


func _flush_works(center: Vector3) -> void:
	var ore_works := Node3D.new()
	ore_works.name = "OreWorks"
	ore_works.position = center
	add_child(ore_works)
	var timber := Mats.painted("timber")
	if timber == null:
		timber = Mats.wood_texture()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.061, 0.066, 0.056)
	black.roughness = 0.96
	var surfaces := {"hewn":_ore_surface(timber, Color(0.39, 0.25, 0.15), 0.91, 0.32, 0.88, false, true),
		"unplaned":_ore_surface(Mats.wood_texture(), Color(0.53, 0.38, 0.23), 0.88, 0.31, 0.86, false, true),
		"iron":_steel(), "cable":black}
	for key: String in _work_bays:
		var batch: Array = _work_bays[key]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		var piece := BoxMesh.new(); piece.size = Vector3.ONE; piece.material = surfaces[key]
		mm.mesh = piece; mm.instance_count = batch.size()
		for i in batch.size():
			var pose: Transform3D = batch[i]
			pose.origin -= center
			mm.set_instance_transform(i, pose)
		var inst := MultiMeshInstance3D.new(); inst.multimesh = mm; inst.name = key.capitalize()
		ore_works.add_child(inst)
	_work_bays.clear()


func _ore_geology(c: Vector3) -> void:
	_strata = SurfaceTool.new()
	_strata.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strata.set_smooth_group(-1)
	_veins = SurfaceTool.new()
	_veins.begin(Mesh.PRIMITIVE_TRIANGLES)
	_veins.set_smooth_group(-1)
	for side in [-1.0, 1.0]:
		var s: float = side
		for k in 6:
			var z := -19.0 + k * 6.3 + 1.4 * sin(k * 1.6 + s)
			_stratum(Vector3(s * 21.90, 0.48, z), Vector3(-s, 0.0, 0.0),
				Vector3.BACK, 2.2 + 1.05 * (1.0 + sin(k * 2.1)), 12.75, k * 1.43 + s)
	for k in 4:
		var x := (-1.0 if k < 2 else 1.0) * (6.5 + (k % 2) * 8.0)
		_stratum(Vector3(x, 1.06, -21.83), Vector3.BACK, Vector3.RIGHT,
			3.05 + (k % 2) * 1.09, 12.40, k * 1.33)
	var source := Mats.painted("rock")
	if source == null:
		source = Mats.stone_texture()
	var strata := _ore_surface(source, Color.WHITE, 0.53, 0.30, 0.88, true)
	var jade := StandardMaterial3D.new()
	jade.vertex_color_use_as_albedo = true
	jade.cull_mode = BaseMaterial3D.CULL_DISABLED
	jade.roughness = 0.36
	jade.metallic_specular = 0.55
	jade.emission_enabled = true
	jade.emission = Color(0.06, 0.45, 0.23)
	jade.emission_energy_multiplier = 0.22
	for data in [["_Strata", _strata, strata], ["JadeSeams", _veins, jade]]:
		var surface: SurfaceTool = data[1]
		surface.generate_normals()
		surface.set_material(data[2])
		var geometry := MeshInstance3D.new(); geometry.mesh = surface.commit()
		geometry.name = data[0]
		geometry.position = c
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(geometry)


func _stratum(start: Vector3, inward: Vector3, along: Vector3, width: float, height: float, seed_: float) -> void:
	var previous := PackedVector3Array()
	var seam_prev := PackedVector3Array()
	for i in 11:
		var t := float(i) / 10.0
		var displacement := 1.4 * sin(seed_ + t * 5.5) + 0.69 * sin(seed_ * 1.8 + i * 1.91)
		var thickness := width * (0.76 + 0.25 * sin(1.6 + seed_ + i * 1.73))
		var jut := 0.36 + (0.7 + 0.54 * sin(i * 2.11 + seed_)) * (0.72 + 0.29 * sin(t * PI))
		var center := start + Vector3.UP * height * t + along * displacement
		var row := PackedVector3Array([
			center - along * thickness * 0.50,
			center - along * thickness * 0.22 + inward * jut * 0.57,
			center + along * thickness * 0.05 + inward * jut,
			center + along * thickness * 0.34 + inward * jut * 0.42,
			center + along * thickness * 0.58])
		var vein := 0.27 + (0.3 + 0.3 * sin(t * TAU * 1.4 + seed_)) * (0.85 + 0.41 * sin(i * 2.1))
		var seam := PackedVector3Array([row[2] - along * vein * 0.59 + inward * 0.045,
			row[2] + inward * (0.12 + 0.24 * absf(sin(i * 1.87 + seed_))),
			row[2] + along * vein * 0.64 + inward * 0.054])
		if i > 0:
			for k in 4:
				var tone := 0.26 + 0.17 * sin(seed_ + (i + k * 0.6) * 2.12) + k * 0.078
				var color := Color(0.168, 0.191, 0.156).lerp(Color(0.33, 0.36, 0.29), clampf(tone, 0.0, 1.0))
				_ore_face(_strata, previous[k], previous[k + 1], row[k + 1], row[k], color)
			if i % 6 != 4:
				var glow := 0.36 + 0.27 * sin(i * 2.3 + seed_)
				var tone := Color(0.067, 0.29, 0.18).lerp(Color(0.23, 0.77, 0.44), glow)
				_ore_face(_veins, seam_prev[0], seam_prev[1], seam[1], seam[0], tone)
				_ore_face(_veins, seam_prev[1], seam_prev[2], seam[2], seam[1], tone.lightened(0.21))
		previous = row
		seam_prev = seam


static func _ore_face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for p in [a,b,c,a,c,d]:
		s.set_color(col)
		s.add_vertex(p)


func _dust(c: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.name = "Dust"
	p.position = c + Vector3(0, 6, 0); p.amount = 120; p.lifetime = 8.0
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1, 0.95, 0.75, 0.6); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(HALL, 6, HALL)
	p.gravity = Vector3(0, -0.02, 0); p.initial_velocity_min = 0.05; p.initial_velocity_max = 0.2; p.spread = 180.0
	return p
