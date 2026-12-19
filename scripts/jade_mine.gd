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
const WORKS := preload("res://scripts/jade_exchange_quarter.gd")
const HALL := 22.0                                  # the chamber's half size
const BEES := 7
const GALLERIES := preload("res://scripts/jade_mine_galleries.gd")
const ORE_ART := preload("res://scripts/jade_split_ore.gd")
const WORK_ROWS := [
	[Vector3(-50,-203,-129),Vector3(-48,-202.9,-132),Vector3(-44,-202.8,-132),Vector3(-43,-202.9,-130)],
	[Vector3(-36,-202.9,-113),Vector3(-32,-202.7,-114),Vector3(-30.2,-203,-116.1),Vector3(-31.5,-203.1,-114)],
	[Vector3(-52.7,-203,-111),Vector3(-55.5,-202.8,-111.3),Vector3(-54.3,-202.8,-115.8),Vector3(-52.8,-203,-116.4)],
	[Vector3(-33.7,-202.8,-129.4),Vector3(-32.8,-202.7,-133.5),Vector3(-29.3,-202.7,-133.7),Vector3(-30.2,-202.9,-131)],
	[Vector3(-37.2,-203,-76.3),Vector3(-37.1,-202.6,-81.2),Vector3(-37.2,-202.5,-87.3),Vector3(-37.25,-203,-84.1)],
	[Vector3(-127.7,-212.9,-132.8),Vector3(-130.5,-212.7,-135.4),Vector3(-135.6,-212.8,-135.4),Vector3(-134,-212.7,-133.7)],
	[Vector3(-43.35,-192.7,-207),Vector3(-44.55,-192,-210.1),Vector3(-44.7,-191.2,-215.8),Vector3(-42.9,-191.7,-213.1)]
]

var entry := Vector3.ZERO           # where you arrive inside
var mouth_area: Area3D
var exit_area: Area3D
var far_area: Area3D                # the far end of the great chamber: on out to Mount Gloom
var far_inside := Vector3.ZERO      # where you arrive coming back in from Mount Gloom
var gate: Node3D
var mouth_end := Vector3.ZERO
var bees: Array = []
var crystals := 0
var line_hub: Node3D
var visits := 0                     # (tests)
var _jade: StandardMaterial3D
var _dirt: StandardMaterial3D
var _rock: Material


func build(level) -> JadeMine:
	name = "JadeMine"
	_jade = Mats.jadeite().duplicate() as StandardMaterial3D
	# Use an ore-local projection on both cut geometry and native crystal meshes.
	_jade.uv1_triplanar = true
	_jade.uv1_scale = Vector3.ONE*0.68
	_jade.emission_energy_multiplier *= 0.56
	_jade.rim = 0.36
	_dirt = StandardMaterial3D.new(); _dirt.albedo_color = Color(0.32, 0.26, 0.2); _dirt.roughness = 0.95
	line_hub=preload("res://scripts/jade_mine_hub.gd").new()
	_rock = line_hub.hall_material()
	_mouth(level)
	_shaft()
	_chamber()
	GALLERIES.new().build_shaft(self, INSIDE)
	line_hub.build(self,level.high)
	add_child(line_hub)
	preload("res://scripts/jade_excavation_relief.gd").dress(self,line_hub.routes)
	far_area = line_hub.ash_exit
	far_inside = line_hub.ash.exit + Vector3(0.0,0.10,2.6)
	_wayfinding()
	_bees()
	return self


# ------------------------------------------------------------------ outside

func _mouth(level) -> void:
	gate = Node3D.new(); gate.name = "MineGate"; gate.position = MOUTH; gate.rotation.y = PI   # (opens east, onto the trail)
	add_child(gate)
	GALLERIES.new().build_mouth(gate,level.high)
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
	# The old display wagon sat across the only straight way in.
	# Park it on a short loading siding beyond the walking lane.
	_mouth_siding(level.high)
	for k in 5:                                                        # jade lying about
		_gcrystal(m + Vector3(-2.5 - k * 1.7, 0, -3.2 + (k % 2) * 6.4), Vector3.UP, 0.5 + (k % 3) * 0.25)
	gate.add_child(Smoke.new().build(m + Vector3(-0.6, 3.6, 0), "chimney"))  # (the smell, wafting out)
	mouth_area = Area3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.6, 4.0, 4.2); cs.shape = bs
	mouth_end = Passage.tunnel(self, MOUTH + Vector3(-0.3, 0, 0), Vector3(-1, 0, 0), 11.0, 4.4, 4.4, true)   # in under the rock, darker and darker
	mouth_area.add_child(cs); mouth_area.position = mouth_end + Vector3(0, 2.0, 0)
	mouth_area.body_entered.connect(_on_mouth)
	add_child(mouth_area)


func _mouth_siding(terrain: HighMountain) -> void:
	if terrain == null:
		return
	const CART_BAY := Vector3(-6.12,0,3.58)
	var world: Vector3 = gate.transform * CART_BAY
	var height := maxf(terrain.ground_y(world.x-0.88,world.z),terrain.ground_y(world.x+0.88,world.z))
	var base := Vector3(CART_BAY.x,height-MOUTH.y+0.085,CART_BAY.z)
	var wood := Mats.dark_wood()
	for k in 7:
		var x := float(k-3)*0.49
		var step := base + Vector3(x,-0.075,0)
		var at: Vector3 = gate.transform * step
		var bed := terrain.ground_y(at.x,at.z)
		var drop := maxf(0.17,at.y-bed+0.088)
		_gbeam(step-Vector3.UP*(drop*0.5-0.06),Vector3(0.28,drop,1.86),wood)
	for z in [-0.60,0.60]:
		_gbeam(base+Vector3(0,0.012,z),Vector3(3.30,0.065,0.075),_steel())
	for x in [-1.52,1.54]:
		_gbeam(base+Vector3(x,0.21,0),Vector3(0.16,0.23,1.62),wood)
	_gcart(base+Vector3.UP*0.039,PI*0.5)
	_route_board(gate, "DisplayWagonNotice", base + Vector3(-1.56,0.58,0), -PI*0.5,
		Vector2(1.34,0.51), "DISPLAY WAGON", "REAL CARTS INSIDE", Color(0.94,0.80,0.55))
	_gbeam(base + Vector3(-1.52,0.28,0), Vector3(0.11,0.49,0.14), Mats.dark_wood())

	var post := Vector3(-11.7,0,-4.05)
	var place: Vector3 = gate.transform * post
	post.y = terrain.ground_y(place.x,place.z)-MOUTH.y
	_gbeam(post+Vector3(0,0.98,0),Vector3(0.19,2.05,0.19),wood)
	_gbeam(post+Vector3(-0.08,1.49,0),Vector3(0.12,0.56,2.23),Mats.wood())
	_gbeam(post+Vector3(-0.10,0.99,0),Vector3(0.10,0.30,1.68),wood)
	for entry in [["JADEITE MINE",1.52,0.0058,Color(0.83,0.97,0.72)],["WALK IN TO THE GREAT HALL",1.00,0.0034,Color(0.95,0.82,0.59)]]:
		var line := Label3D.new()
		line.text=entry[0]
		line.font_size=31
		line.outline_size=5
		line.pixel_size=entry[2]
		line.modulate=entry[3]
		line.position=post+Vector3(-0.16,entry[1],0)
		line.rotation.y=-PI*0.5
		gate.add_child(line)


## Fixed timber signs only: never add collision or interact areas.
func _wayfinding() -> void:
	var amber := Color(1.0,0.78,0.49)
	# On the first shaft frame the player sees facing forward on arrival.
	_route_board(self, "ShaftProgressBoard", INSIDE + Vector3(-1.85,2.78,-6.0), 0.0,
		Vector2(3.48,1.12), "3  MOUNT GLOOM", "AHEAD VIA THE GREAT HALL", amber)
	_beam(INSIDE + Vector3(-3.61,2.78,-6.15), Vector3(0.63,0.16,0.19), Mats.dark_wood())
	# Repeat the destination at the final shaft frame, before the giant jade
	# seam divides the view. This bay sits straight across from the shaft.
	_route_board(self, "HallProgressBoard", INSIDE + Vector3(-2.02,2.78,-37.19), 0.0,
		Vector2(3.16,1.12), "3  ASH ADIT", "AT THE FAR END OF THIS HALL", amber)
	_beam(INSIDE + Vector3(-3.61,2.78,-37.34), Vector3(0.63,0.16,0.19), Mats.dark_wood())
	# Mounted on the existing north tunnel crossbeam, not a floating waypoint.
	_route_board(self, "AshAditWalkingBoard", Vector3(-40.0,-200.13,-142.60), 0.0,
		Vector2(4.10,0.96), "3  ASH ADIT  /  MOUNT GLOOM", "WALK BESIDE THE RAILS   •   CART OPTIONAL", amber)
	for side: float in [-1.0,1.0]:
		var brace := _beam(Vector3(-40.0+side*1.42,-199.72,-143.16), Vector3(0.11,0.14,1.16), Mats.dark_wood())
		brace.rotation.x = 0.29


func _route_board(parent: Node3D, title: String, at: Vector3, yaw: float,
		size: Vector2, heading: String, detail: String, accent: Color) -> void:
	var sign := Node3D.new()
	sign.name = title
	sign.position = at
	sign.rotation.y = yaw
	parent.add_child(sign)
	var backing := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(size.x,size.y,0.10)
	backing.mesh = slab
	backing.material_override = Mats.dark_wood()
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.add_child(backing)
	for i in 2:
		var lettering := Label3D.new()
		lettering.name = "Heading" if i == 0 else "Hint"
		lettering.text = heading if i == 0 else detail
		lettering.font_size = 64
		lettering.pixel_size = size.y * (0.0061 if i == 0 else 0.0037)
		# Clamp against the actual font measurement, so even the long hall
		# subtitle fits comfortably without smaller text on the short boards.
		var width := ThemeDB.fallback_font.get_string_size(lettering.text,HORIZONTAL_ALIGNMENT_LEFT,-1.0,64).x
		lettering.pixel_size = minf(lettering.pixel_size,(size.x-0.22) / maxf(width,1.0))
		lettering.outline_size = 8
		lettering.modulate = accent if i == 0 else Color(0.96,0.89,0.72)
		lettering.no_depth_test = false
		lettering.double_sided = false
		lettering.position = Vector3(0, size.y * (0.165 if i == 0 else -0.205), 0.058)
		sign.add_child(lettering)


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


func _on_gloom_from_hub(b) -> void:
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
	_rails(c + Vector3(0, 0, 0), c + Vector3(0, 0, -SHAFT + 0.22))
	for k in 14:                                                       # jade growing out of the walls
		var side := -1.0 if k % 2 else 1.0
		var at := c + Vector3(side * 4.4, randf_range(0.8, 5.2), -3.0 - k * 2.7)
		_cluster(at, Vector3(-side, randf_range(-0.2, 0.4), 0).normalized(), randf_range(0.5, 1.0))
	for k in 4:
		_cart(c + Vector3(-2.65 if k%2 else 2.65,0,-8.0-k*8.0),0.0)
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
	_hub_side_wall(c,-1.0,-123.0)
	_hub_side_wall(c,1.0,-107.0)
	_wall(c + Vector3(-HALL * 0.5 - 4.0, 7.0, HALL + 1.0), Vector3(HALL - 4.0, 16.0, 2.0))     # the front (the shaft comes in between)
	_wall(c + Vector3(HALL * 0.5 + 4.0, 7.0, HALL + 1.0), Vector3(HALL - 4.0, 16.0, 2.0))
	_wall(c + Vector3(0, 11.0, HALL + 1.0), Vector3(10.0, 8.0, 2.0))
	_wall(c + Vector3(-HALL * 0.5 - 3.0, 7.0, -HALL - 1.0), Vector3(HALL - 2.0, 16.0, 2.0))   # the back, with a way on through
	_wall(c + Vector3(HALL * 0.5 + 3.0, 7.0, -HALL - 1.0), Vector3(HALL - 2.0, 16.0, 2.0))
	_wall(c + Vector3(0, 10.5, -HALL - 1.0), Vector3(8.0, 9.0, 2.0))
	_floor(c + Vector3(0, 0, -HALL - 2.25),Vector2(8.0,4.50))
	_wall(c + Vector3(0, 15.0, 0), Vector3(HALL * 2.0 + 2.0, 2.0, HALL * 2.0 + 2.0))
	# Work faces, not loose emerald props: separate host rock and exposed
	# jade seams near the largest deposits.
	var ore_key := 0
	for b in [[Vector3(-4.0, 0, -3.0), 3.4], [Vector3(6.0, 0, 4.0), 2.6], [Vector3(-9.0, 0, 8.0), 2.0]]:
		var at: Vector3 = c + b[0]
		_boulder(at,b[1],ore_key)
		ore_key += 1
		var pool := Valley.honey_pool(float(b[1]) * 1.2, 0.37, 110 + int(float(b[1]) * 10.0))
		pool.position = at + Vector3(b[1] * 0.4, 0.04, b[1] * 0.5)
		add_child(pool)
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
	var towers: Array[Vector3] = [c + Vector3(-HALL + 4.0, 0, -HALL + 4.0), c + Vector3(HALL - 4.0, 0, -HALL + 4.0), c + Vector3(HALL - 4.0, 0, 6.0)]
	for t in towers:
		_scaffold(t)
	for i in towers.size():
		_lantern_string(towers[i] + Vector3(0, 8.2, 0), towers[(i + 1) % towers.size()] + Vector3(0, 8.2, 0))
	var galleries := GALLERIES.new()
	galleries.build_hall(self,c,towers,_rock)
	galleries.join_lantern_catenary(self,towers)
	# Former proposed side rails did not connect to anything. The three
	# scheduled lines now have separate bays just around this central seam.
	_freight_siding(c)
	_cart(c + Vector3(-6.6,0,5.8),-0.42) # broken load cart off the active way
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


func _hub_side_wall(c: Vector3, side: float, gate_z: float) -> void:
	var x := c.x+side*(HALL+1.0)
	var low := c.z-HALL-1.0
	var high := c.z+HALL+1.0
	var half := 4.56
	var spans: Array[Vector2] = [Vector2(low,gate_z-half),Vector2(gate_z+half,high)]
	if side<0.0:
		var mouth:=WORKS.GATE_Z
		var apron:=WORKS.GATE_HALF
		spans.assign([Vector2(low,gate_z-half),Vector2(gate_z+half,mouth-apron),Vector2(mouth+apron,high)])
		_wall(Vector3(x,c.y+9.94,mouth),Vector3(2.0,10.7,apron*2.0))
	for span: Vector2 in spans:
		if span.y-span.x > 0.05:
			_wall(Vector3(x,c.y+7.0,(span.x+span.y)*0.5),Vector3(2.0,16.0,span.y-span.x))
	_wall(Vector3(x,c.y+11.0,gate_z),Vector3(2.0,8.0,half*2.0))


# ------------------------------------------------------------------ the bees

func _bees() -> void:
	var names := ["Buzzwell", "Old Stinger", "Pip", "Gassy Gus", "Nectarine", "Big Mo", "Whiffy"]
	for i in BEES:
		var steps := PackedVector3Array(WORK_ROWS[i])
		var bee := MineBee.new().build(steps[0]-Vector3.UP*1.6,names[i],i)
		bee.set_work_route(steps)
		add_child(bee)
		bees.append(bee)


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


# Smooth historical freight siding; the running public carts still use the
# three original branch rails. Set the pair continuously and cap at the
# abandoned loaded cart instead of leaving a floating gap at the bend.
func _freight_siding(c: Vector3) -> void:
	var steel := SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curve := Curve3D.new()
	curve.bake_interval=0.48
	curve.add_point(c+Vector3(0,0,22.17),Vector3.ZERO,Vector3(0,0,-4))
	curve.add_point(c+Vector3(-0.45,0,10.2),Vector3(0.63,0,2.7),Vector3(-0.65,0,-2.7))
	curve.add_point(c+Vector3(-5.57,0,6.9),Vector3(2.6,0,1.05))
	var route := curve.get_baked_points()
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for j in route.size():
		var a := route[maxi(0,j-1)]
		var b := route[mini(route.size()-1,j+1)]
		var along := (b-a).normalized()
		var side := Vector3(along.z,0,-along.x)
		left.append(route[j]-side*0.60)
		right.append(route[j]+side*0.60)
		if j%2==0:
			var joint:=_beam(route[j]+Vector3.UP*0.047,Vector3(1.86,0.096,0.27),Mats.dark_wood())
			joint.rotation.y=atan2(along.x,along.z)
	for line in [left,right]:
		for j in range(line.size()-1):
			var a: Vector3 = line[j]+Vector3.UP*0.156
			var b: Vector3 = line[j+1]+Vector3.UP*0.156
			var across:= (b-a).normalized().cross(Vector3.UP)*0.043
			var refs: Array[Vector3] = [a-across,b-across,a+across,b-across,b+across,a+across]
			for point in refs:
				steel.set_normal(Vector3.UP)
				steel.add_vertex(point)
	var rails:=MeshInstance3D.new()
	rails.name="ContinuousFreightSiding"
	rails.mesh=steel.commit()
	var finish:=_steel().duplicate() as StandardMaterial3D
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.albedo_color=Color(0.45,0.37,0.28)
	finish.roughness=0.54
	rails.material_override=finish
	add_child(rails)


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
func _boulder(at: Vector3,r:float,key:int) -> void:
	var b := StaticBody3D.new(); b.position = at
	var cs := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = r * 0.85; cs.shape = sp; cs.position.y = r * 0.6
	b.add_child(cs)
	add_child(b)
	for k in 3:
		var a := TAU * k / 3.0 + key*0.76
		var d := Vector3(cos(a)*0.60,1.0,sin(a)*0.60).normalized()
		_crystal(at + Vector3(cos(a)*r*0.48,0.64*r,sin(a)*r*0.48),d,r*(0.26+0.07*sin(k*2.9+key)))
	ORE_ART.dress(self,at,r,key,_rock,_jade)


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
