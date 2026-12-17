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
var _dirt: StandardMaterial3D
var _rock: Material
var _wash: ShaderMaterial              # (darkens the rock: the sky's light doesn't reach down here)


func build(level) -> JadeMine:
	name = "JadeMine"
	_jade = StandardMaterial3D.new()
	_jade.albedo_color = Color(0.25, 0.85, 0.45, 0.92); _jade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_jade.emission_enabled = true; _jade.emission = Color(0.15, 0.8, 0.35); _jade.emission_energy_multiplier = 1.6
	_jade.roughness = 0.15; _jade.metallic_specular = 0.9; _jade.rim_enabled = true; _jade.rim = 0.6
	_dirt = StandardMaterial3D.new(); _dirt.albedo_color = Color(0.32, 0.26, 0.2); _dirt.roughness = 0.95
	_rock = Terrain.material()
	_wash = ShaderMaterial.new(); var wsh := Shader.new()
	wsh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_never, cull_disabled;\nvoid fragment() { ALBEDO = vec3(0.62, 0.56, 0.5); }"
	_wash.shader = wsh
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
		var pool := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = b[1] * 1.2; pm.bottom_radius = b[1] * 1.2; pm.height = 0.06
		pool.mesh = pm; pool.material_override = goop; pool.position = at + Vector3(b[1] * 0.4, 0.04, b[1] * 0.5)
		pool.set_instance_shader_parameter("len", 0.0)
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
	for i in towers.size():
		_lantern_string(towers[i] + Vector3(0, 8.2, 0), towers[(i + 1) % towers.size()] + Vector3(0, 8.2, 0))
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
	for p in [c + Vector3(-6, 6, -6), c + Vector3(8, 7, 8), c + Vector3(-12, 6, 12), c + Vector3(12, 6, -12)]:
		var gl := OmniLight3D.new(); gl.light_color = Color(0.3, 1.0, 0.45); gl.light_energy = 2.0; gl.omni_range = 16.0
		gl.position = p; add_child(gl)
	var warm := OmniLight3D.new(); warm.light_color = Color(1.0, 0.7, 0.35); warm.light_energy = 2.4; warm.omni_range = 34.0
	warm.position = c + Vector3(0, 9.0, 0); add_child(warm)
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
	m.mesh = bm; m.material_overlay = _wash; b.add_child(m)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = bm.size; cs.shape = bs; b.add_child(cs)
	add_child(b)


func _wall(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	bm.subdivide_width = clampi(int(size.x / 1.5), 1, 30); bm.subdivide_height = clampi(int(size.y / 1.5), 1, 30); bm.subdivide_depth = clampi(int(size.z / 1.5), 1, 30)
	m.mesh = bm; m.material_override = _rock; m.material_overlay = _wash; b.add_child(m)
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
	var g := StandardMaterial3D.new(); g.albedo_color = Color(0.85, 0.55, 0.15, 0.8); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = 0.1
	cm.material = g; m.mesh = cm; m.position = at + Vector3(0, 0.19, 0)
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
	var wood := Mats.dark_wood()
	for x in [-1.6, 1.6]:
		for z in [-1.6, 1.6]:
			_beam(at + Vector3(x, 4.5, z), Vector3(0.28, 9.0, 0.28), wood)
	for y in [3.0, 6.0, 8.6]:
		var deck := StaticBody3D.new(); deck.position = at + Vector3(0, y, 0)
		var dm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(3.6, 0.16, 3.6); bm.material = Mats.wood()
		dm.mesh = bm; deck.add_child(dm)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = bm.size; cs.shape = bs; deck.add_child(cs)
		add_child(deck)
		for s in [-1.0, 1.0]:                                          # cross braces
			var br := _beam(at + Vector3(s * 1.6, y - 1.4, 0), Vector3(0.12, 3.2, 0.12), wood)
			br.rotation.x = 0.8 * s
	for k in 9:                                                        # a ladder up the side
		_beam(at + Vector3(0, 0.5 + k, 1.95), Vector3(0.9, 0.08, 0.08), wood)
	for x in [-0.45, 0.45]:
		_beam(at + Vector3(x, 4.5, 1.95), Vector3(0.08, 9.0, 0.08), wood)


func _lantern_string(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 2.2)
	for k in n:
		var t := (k + 0.5) / n
		var p := a.lerp(b, t) + Vector3.DOWN * 1.2 * 4.0 * t * (1.0 - t)
		add_child(HangingLantern.new().build(p, 0.3, k % 4 == 0))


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
