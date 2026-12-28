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

const UNDERGROUND_LIGHT := preload("res://scripts/subterranean_lighting.gd")
const Bores := preload("res://scripts/jade_bores.gd")
const LongLine := preload("res://scripts/jade_long_line.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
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
var descent: StaticBody3D
var gate: Node3D
var mouth_end := Vector3.ZERO
var bees: Array = []
var crystals := 0
var _seams := {}
var line_hub: Node3D

var _jade: StandardMaterial3D
var _dirt: StandardMaterial3D
var _rock: Material
var _host: ShaderMaterial


func build(level) -> JadeMine:
	name = "JadeMine"
	_jade = Mats.jadeite().duplicate() as StandardMaterial3D
	# Use an ore-local projection on both cut geometry and native crystal meshes.
	_jade.uv1_triplanar = true
	_jade.uv1_scale = Vector3.ONE*0.68
	_jade.emission_energy_multiplier *= 0.56
	_jade.rim = 0.36
	_dirt = Mats.jade_mine_tread()
	line_hub=preload("res://scripts/jade_mine_hub.gd").new()
	_rock = line_hub.hall_material()
	_host = _lode_finish()
	_mouth(level)
	_shaft()
	_chamber()
	GALLERIES.new().build_shaft(self, INSIDE)
	line_hub.build(self,level.high)
	descent = LongLine.new().build(Bores.DESCENT,Color("6af4bf"),3)
	descent.name = "JadeIncline"
	add_child(descent)
	line_hub._shuttle(descent.track,5)
	add_child(line_hub)
	preload("res://scripts/jade_excavation_relief.gd").dress(self,line_hub.routes)
	_bees()
	_install_seams()
	preload("res://scripts/mine_wayfinding.gd").install(self,level.high)
	return self


func _ready() -> void:
	# Run after the world has entered the tree so baked world-space geometry
	# and locally offset fixtures are measured the same way.
	UNDERGROUND_LIGHT.shield_deep_meshes(self, Valley.CAVE_LAYER)


# ------------------------------------------------------------------ outside

func _mouth(level) -> void:
	gate = Node3D.new(); gate.name = "MineGate"; gate.position = MOUTH; gate.rotation.y = PI   # (opens east, onto the trail)
	add_child(gate)
	GALLERIES.new().build_mouth(gate,level.high)
	var m := Vector3.ZERO
	for p in [[Vector3(0.5, 0, -5.72), "rocks_b", 6.5], [Vector3(0.5, 0, 5.72), "rocks_c", 6.5], [Vector3(1.5, 5.0, 0), "rocks_a", 10.0]]:
		Kit.place(gate, p[1], m + p[0], 0.0, p[2], "box")
	var wood := Mats.market_architecture("joinery")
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
	# A low, beveled stone sill makes the original bore floor and outdoor
	# pad continuous in both directions. Its top stays below the rail datum.
	_mouth_threshold()
	# The old display wagon sat across the only straight way in.
	# Park it on a short loading siding beyond the walking lane.
	_mouth_siding(level.high)
	for k in 5:                                                        # jade lying about
		_gcrystal(m + Vector3(-2.5 - k * 1.7, 0, -3.2 + (k % 2) * 6.4), Vector3.UP, 0.5 + (k % 3) * 0.25)
	gate.add_child(Smoke.new().build(m + Vector3(-0.6, 3.6, 0), "chimney"))  # (the smell, wafting out)
	mouth_end = Bores.DESCENT[1]


func _mouth_threshold() -> void:
	const SECTION := [Vector2(-4.2,-.015),Vector2(-3.0,.052),Vector2(3.0,.052),Vector2(4.2,-.015)]
	const HALF_WIDTH := 2.28
	var body:=StaticBody3D.new()
	body.name="BeveledMineThreshold"
	gate.add_child(body)
	var verts:=PackedVector3Array()
	for row:Vector2 in SECTION:
		for side:float in [-1.,1.]:
			verts.append(Vector3(row.x,row.y,side*HALF_WIDTH))
			verts.append(Vector3(row.x,-.19,side*HALF_WIDTH))
	var col:=CollisionShape3D.new()
	var shape:=ConvexPolygonShape3D.new()
	shape.points=verts
	col.shape=shape
	body.add_child(col)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SECTION.size()-1:
		var row:Vector2=SECTION[i]
		var nxt:Vector2=SECTION[i+1]
		var a:=Vector3(row.x,row.y,-HALF_WIDTH)
		var b:=Vector3(row.x,row.y,HALF_WIDTH)
		var c:=Vector3(nxt.x,nxt.y,-HALF_WIDTH)
		var d:=Vector3(nxt.x,nxt.y,HALF_WIDTH)
		for v:Vector3 in [a,c,b,b,c,d]:
			st.add_vertex(v)
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=Mats.jade_mine_tread()
	body.add_child(mesh)


func _mouth_siding(terrain: HighMountain) -> void:
	if terrain == null:
		return
	const CART_BAY := Vector3(-6.12,0,3.58)
	var world: Vector3 = gate.transform * CART_BAY
	var height := maxf(terrain.ground_y(world.x-0.88,world.z),terrain.ground_y(world.x+0.88,world.z))
	var base := Vector3(CART_BAY.x,height-MOUTH.y+0.085,CART_BAY.z)
	var wood := Mats.market_architecture("joinery")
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

	var post := Vector3(-11.7,0,-4.05)
	var place: Vector3 = gate.transform * post
	post.y = terrain.ground_y(place.x,place.z)-MOUTH.y
	_gbeam(post+Vector3(0,0.98,0),Vector3(0.19,2.05,0.19),wood)
	_gbeam(post+Vector3(-0.08,1.49,0),Vector3(0.12,0.56,2.23),Mats.wood())
	_gbeam(post+Vector3(-0.10,0.99,0),Vector3(0.10,0.30,1.68),wood)
	for entry in [["JADEITE MINE",1.52,0.0058,Color(0.83,0.97,0.72)],["CART  •  EXCHANGE",1.00,0.0035,Color(0.95,0.82,0.59)]]:
		var line := Label3D.new()
		line.text=entry[0]
		line.font_size=31
		line.outline_size=5
		line.pixel_size=entry[2]
		line.modulate=entry[3]
		line.position=post+Vector3(-0.16,entry[1],0)
		line.rotation.y=-PI*0.5
		gate.add_child(line)


func _gbeam(at: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; bm.material = mat
	m.mesh = bm; m.position = at
	gate.add_child(m)


func _gcart(at: Vector3, yaw: float) -> void:
	_cart(gate.transform * at, yaw + gate.rotation.y)


func _gcrystal(at: Vector3, dir: Vector3, size: float) -> void:
	_crystal(gate.transform * at, dir, size)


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
	_floor(c + Vector3(0, 0, -SHAFT * 0.5 + 2.0), Vector2(9.0, SHAFT + 4.0))
	for side in [-1.0, 1.0]:                                            # walls, ceiling
		_wall(c + Vector3(side * 5.5, 3.5, -SHAFT * 0.5 + 2.0), Vector3(2.0, 9.0, SHAFT + 4.0))
	_wall(c + Vector3(0, 7.5, -SHAFT * 0.5 + 2.0), Vector3(13.0, 2.0, SHAFT + 4.0))
	# Riveted frames and diagonal braces from the mineshaft concepts.
	# Four bents share a draw, with local bounds for the two ends of the shaft.
	for section in 2:
		var timbers := PAINT.new()
		var anchor := c + Vector3.FORWARD*(1.0+20.8*section)
		for index in 4:
			var z := -index*5.2
			for x: float in [-3.9, 3.9]:
				timbers.box(Vector3(x,3,z),Vector3(0.4,6,0.4),Color("#845233"))
				for h in [0.34,4.66,5.78]:
					timbers.box(Vector3(x,h,z),Vector3(0.47,0.15,0.47),Color("#413e39"))
				timbers.beam(Vector3(x,4.5,z),Vector3(x*0.63,6.0,z),0.24,0.28,Color("#a86d3d"))
				timbers.box(Vector3(x,0.19,z),Vector3(0.56,0.38,0.56),Color("#514e45"))
			timbers.box(Vector3(0,6.1,z),Vector3(8.4,0.45,0.45),Color("#694128"))
			var hook := Vector3(-3.2 if index%2 else 3.2,5.49,z+0.31)
			timbers.beam(hook,Vector3(hook.x,6.13,z),0.07,0.07,Color("#593820"))
			var lantern := HangingLantern.new().build(anchor+hook,0.44,index%2==0)
			if lantern.lamp:
				lantern.lamp.name = "ShaftPathLantern"
				lantern.lamp.omni_range = 6.7
				lantern.lamp.light_energy = 1.16
			add_child(lantern)
		timbers.install(self,"TimberBents%d" % section).position = anchor
	_rails(c + Vector3(0, 0, 0), c + Vector3(0, 0, -SHAFT + 0.22))
	for k in 14:                                                       # jade growing out of the walls
		var side := -1.0 if k % 2 else 1.0
		var at := c + Vector3(side * 4.4, randf_range(0.8, 5.2), -3.0 - k * 2.7)
		_cluster(at, Vector3(-side, randf_range(-0.2, 0.4), 0).normalized(), randf_range(0.5, 1.0))
		if k % 3 == 1: # only selected clumps cast a small pool onto the rails
			var bounce := OmniLight3D.new()
			bounce.name = "ShaftJadeBounce%d" % k
			bounce.position = at + Vector3(-side * .84, -.62, .14)
			bounce.light_color = Color("#91ecc6")
			bounce.light_energy = 1.78
			bounce.omni_range = 7.5
			bounce.omni_attenuation = 1.08
			bounce.light_cull_mask = Valley.CAVE_LAYER | 1
			add_child(bounce)
	for k in 4:
		_cart(c + Vector3(-2.65 if k%2 else 2.65,0,-8.0-k*8.0),0.0)
	for k in 6:                                                        # barrels and crates along the sides
		var side := -1.0 if k % 2 else 1.0
		_barrel(c + Vector3(side * 3.1, 0, -5.5 - k * 6.0))
	var way := Label3D.new(); way.text = "CART  •  SURFACE"; way.font_size = 48; way.pixel_size = 0.008
	way.modulate = Color(1.0, 0.9, 0.6); way.outline_size = 10; way.position = c + Vector3(0, 4.6, 3.9); way.rotation.y = PI
	add_child(way)
	var fresh := OmniLight3D.new(); fresh.light_color = Color(0.9, 0.95, 1.0); fresh.light_energy = 1.2; fresh.omni_range = 8.0
	fresh.position = c + Vector3(0, 4.0, 2.5); add_child(fresh)


# The Exchange pools use the cut ore's warm amber, even beyond the
# lantern range. The relief and radius encoded by Valley.honey_pool
# drive a moving meniscus around the irregular lip in one opaque pass.
const LODE_SYRUP := """
shader_type spatial;
varying vec2 bed;
void vertex() {
	bed = VERTEX.xz;
	VERTEX.y += 0.017*sin(bed.x*3.3+sin(bed.y*2.7)+TIME*0.9)*(1.0-COLOR.g);
}
void fragment() {
	float bend = sin(bed.y*4.2+bed.x*2.1+TIME*0.64)*0.6+sin(bed.x*3.5-TIME*0.53)*0.4;
	float band = sin(COLOR.g*31.0+bend*1.5-TIME*0.5);
	float lip = smoothstep(0.64,0.99,COLOR.g);
	float glaze = smoothstep(0.92,1.0,band)*smoothstep(-0.2,0.65,bend)+lip*lip*0.65;
	float deep = clamp(COLOR.r*1.4+0.1*bend,0.0,1.0);
	ALBEDO = mix(vec3(0.89,0.39,0.035),vec3(0.36,0.097,0.008),deep);
	EMISSION = vec3(0.82,0.35,0.038)*(0.19+0.12*bend+0.33*lip)+vec3(1.0,0.73,0.22)*glaze*0.44;
	SPECULAR = 0.38;
	ROUGHNESS = 0.25+0.07*deep;
}
"""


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
	var syrup := ShaderMaterial.new()
	syrup.shader = Shader.new()
	syrup.shader.code = LODE_SYRUP
	for b in [[Vector3(-4.0, 0, -3.0), 3.4], [Vector3(6.0, 0, 4.0), 2.6], [Vector3(-9.0, 0, 8.0), 2.0]]:
		var at: Vector3 = c + b[0]
		_boulder(at,b[1],ore_key)
		ore_key += 1
		var pool := Valley.honey_pool(float(b[1]) * 1.2, 0.37, 110 + int(float(b[1]) * 10.0))
		pool.material_override = syrup
		pool.position = at + Vector3(b[1] * 0.4, 0.04, b[1] * 0.5)
		add_child(pool)
	for k in 28:                                                       # jade out of every wall and the roof
		var side := k % 4
		var along := randf_range(-HALL + 2.0, HALL - 2.0)
		var out: Vector3 = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)][side]
		var at := c - out * (HALL - 0.1) + Vector3(out.z, 0, out.x) * along + Vector3(0, randf_range(1.0, 12.0), 0)
		if side == 2 and absf(along) < 6.0:
			continue                                                     # (not across the way in)
		# All four arches have open air behind them. Slide misplaced
		# clusters onto the rock jamb without changing the random stream.
		if side == 3 and absf(along) < 6.2:
			at.x = c.x + (-6.2 if along < 0.0 else 6.2)
		elif side == 0 or side == 1:
			var gates := [-123.0,WORKS.GATE_Z] if side == 0 else [-107.0]
			for gate_z: float in gates:
				if absf(at.z-gate_z) < 5.7:
					at.z = gate_z + (-5.7 if at.z < gate_z else 5.7)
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
	# Keep the first pot accessible beside the Honeyvein portal but outside the
	# swept wagon basin. Its old position (z=-122) stood right on Line 1.
	for p in [c + Vector3(-HALL + 3.0, 1.2, -5.15), c + Vector3(3.0, 1.0, HALL - 3.0)]:   # honey to find
		add_child(HoneyPot.new().build(p))
	# Keep the hall's four local lights. Bounce the jade off the deposits
	# and pick out the gantry and raised platforms in lantern light.
	var lamps := [Vector3(-3,5,0),Vector3(7,4,7),Vector3(-9,5,11),Vector3(4,5,-12)]
	for i in lamps.size():
		var gl := OmniLight3D.new()
		gl.light_color = Color("#ffab60") if i == 3 else Color("#68ffc1")
		gl.light_energy = 3.4
		gl.omni_range = 14.0
		gl.omni_attenuation = 0.71
		gl.position = c + lamps[i]
		add_child(gl)
	# Bounce from the survey lantern into the adjacent walkway, not an
	# overhead flood across all three platforms. Local jade lamps still lead.
	var warm := OmniLight3D.new()
	warm.name = "SurveyLanternBounce"
	warm.light_color = Color("#ffce90")
	warm.light_energy = 0.65
	warm.omni_range = 12.5
	warm.position = c + Vector3(0, 4.2, 3.0)
	warm.omni_attenuation = 1.04
	warm.light_cull_mask = Valley.CAVE_LAYER | 1
	add_child(warm)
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
	var ties := PAINT.new()
	for k in int(len_ / 1.1):
		var at := dir*(k*1.1+0.5)+Vector3.UP*0.04
		ties.box(at,Vector3(1.8,0.08,0.25),Color("#815234").darkened(0.10*sin(k*7.1)),Basis(Vector3.UP,yaw))
		for edge in [-0.71,0.71]:
			ties.box(at+side*edge+Vector3.UP*0.05,Vector3(0.07,0.035,0.08),Color("#9f8d6f"))
	ties.install(self,"ShaftSleepers").position = a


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
	var sleepers := PAINT.new()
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
			sleepers.box(route[j]-c+Vector3.UP*0.047,Vector3(1.86,0.096,0.27),Color("#75472b"),
				Basis(Vector3.UP,atan2(along.x,along.z)))
	sleepers.install(self,"SidingTies").position = c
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


static var _wagon_box: ArrayMesh
static var _wagon_axles: ArrayMesh


static func _wagon_meshes() -> void:
	if _wagon_box:
		return
	var wood := PAINT.new()
	wood.box(Vector3(0,0.55,0),Vector3(1.4,0.15,2),Color("#63391d"))
	for side in [-1.0,1.0]:
		for tier in 4:
			var stain := Color("#975933").darkened(0.085*((tier+1)%3))
			var y := 0.657+tier*0.17
			wood.box(Vector3(side*0.68,y,0),Vector3(0.08,0.162,2),stain)
			wood.box(Vector3(0,y,side*0.98),Vector3(1.4,0.162,0.08),stain)
		for rail in [0.59,1.24]:
			wood.box(Vector3(side*0.69,rail,0),Vector3(0.12,0.07,2.09),Color("#554135"))
			wood.box(Vector3(0,rail,side*0.98),Vector3(1.40,0.07,0.12),Color("#554135"))
		for end in [-1.0,1.0]:
			wood.box(Vector3(side*0.71,0.91,end*0.85),Vector3(0.085,0.76,0.13),Color("#463831"))
			for h in [0.71,1.15]:
				wood.box(Vector3(side*0.756,h,end*0.85),Vector3(0.02,0.042,0.042),Color("#bb9049"))
	_wagon_box = wood.finish()
	var wheels := SurfaceTool.new()
	wheels.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wheel := CylinderMesh.new()
	wheel.radial_segments = 16
	wheel.rings = 0
	wheel.top_radius = 0.28
	wheel.bottom_radius = 0.28
	wheel.height = 0.1
	for z in [-0.6,0.6]:
		for x in [-0.72,0.72]:
			wheels.append_from(wheel,0,Transform3D(Basis(Vector3.BACK,PI*0.5),Vector3(x,0.28,z)))
	_wagon_axles = wheels.commit()
	_wagon_axles.surface_set_material(0,_steel())


func _cart(at: Vector3, yaw: float) -> void:
	_wagon_meshes()
	var root := StaticBody3D.new()
	root.position = at
	root.rotation.y = yaw
	for part in [_wagon_box,_wagon_axles]:
		var view := MeshInstance3D.new()
		view.mesh = part
		root.add_child(view)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.5, 1.3, 2.1); cs.shape = bs; cs.position.y = 0.65
	root.add_child(cs)
	add_child(root)
	for k in 5:                                                        # heaped with jade
		_crystal(at + Vector3(randf_range(-0.4, 0.4), 1.1, randf_range(-0.7, 0.7)).rotated(Vector3.UP, yaw), Vector3(randf_range(-0.5, 0.5), 1, randf_range(-0.5, 0.5)).normalized(), randf_range(0.35, 0.55))


func _barrel(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.42; cm.height = 1.0
	cm.radial_segments = 16
	cm.rings = 0
	cm.material = Mats.wood(); m.mesh = cm; m.position = at + Vector3(0, 0.5, 0)
	add_child(m)
	for y in [0.2, 0.8]:
		var band := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.44; bm.bottom_radius = 0.44; bm.height = 0.06
		bm.radial_segments = 16
		bm.rings = 0
		bm.cap_top = false
		bm.cap_bottom = false
		bm.material = _steel(); band.mesh = bm; band.position = at + Vector3(0, y, 0)
		add_child(band)


func _vat(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.0; cm.bottom_radius = 0.9; cm.height = 1.1
	cm.radial_segments = 16
	cm.rings = 0
	cm.material = Mats.wood(); m.mesh = cm; m.position = at + Vector3(0, 0.55, 0)
	add_child(m)
	var top := MeshInstance3D.new(); var tm := CylinderMesh.new(); tm.top_radius = 0.92; tm.bottom_radius = 0.92; tm.height = 0.04
	tm.radial_segments = 16
	tm.rings = 0
	top.mesh = tm; top.material_override = Valley.goop_material(); top.position = at + Vector3(0, 1.06, 0)
	top.set_instance_shader_parameter("len", 0.0)
	add_child(top)


func _bottle(at: Vector3) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.12; cm.height = 0.38
	cm.radial_segments = 8
	cm.rings = 0
	cm.material = Mats.honey(); m.mesh = cm; m.position = at + Vector3(0, 0.19, 0)
	add_child(m)


## One jadeite crystal: a six-sided green prism, glowing a little, pointing [dir].
func _crystal(at: Vector3, dir: Vector3, size: float) -> void:
	# One mineral cut, grouped by vein location for independent culling.
	var cell := Vector3i((at / 13.0).floor())
	if not _seams.has(cell):
		_seams[cell] = []
	var turn := Basis(Quaternion(Vector3.UP,dir.normalized()))
	_seams[cell].append(Transform3D(turn.scaled(Vector3.ONE*size), at+dir*size*0.6))
	crystals += 1


func _install_seams() -> void:
	var gem := CylinderMesh.new()
	gem.top_radius = 0.08
	gem.bottom_radius = 0.32
	gem.height = 1.4
	gem.radial_segments = 6
	gem.rings = 1
	gem.material = _jade
	for stones: Array in _seams.values():
		# Keep each batch origin in its own light layer. Valley.cave_layers
		# classifies above-ground gate and buried hall by global position.
		var anchor: Vector3 = stones[0].origin
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = gem
		batch.instance_count = stones.size()
		for i in stones.size():
			var xf: Transform3D = stones[i]
			xf.origin -= anchor
			batch.set_instance_transform(i,xf)
		var vein := MultiMeshInstance3D.new()
		vein.position = anchor
		vein.multimesh = batch
		vein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(vein)
	_seams.clear()


func _cluster(at: Vector3, out: Vector3, size: float) -> void:
	for k in 5:
		var d := (out + Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))).normalized()
		_crystal(at, d, size * randf_range(0.6, 1.2))


## Draw mineral veins in stone coordinates so they continue across facets.
## Only the three cut deposits use this finish.
const LODE_STONE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D host_photo : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D host_normal : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float relief_strength : hint_range(0.0,1.0) = .58;
varying vec3 point;
void vertex() {
	point = VERTEX;
}
void fragment() {
	vec3 p = point;
	float fold = sin(dot(p,vec3(2.3,-1.32,3.17)));
	float grain = sin(dot(p,vec3(7.1,3.8,-4.26))+1.6*fold);
	float bed = dot(p,vec3(0.62,1.48,0.39)) + 0.29*fold + 0.08*grain;
	float aa = clamp(fwidth(bed),0.008,0.22);
	float cut = abs(fract(bed*0.81+0.3)-0.5);
	float vein = (1.0-smoothstep(0.04,0.13+aa,cut))*smoothstep(-0.6,0.45,fold+0.34*grain);
	float fleck = (1.0-smoothstep(0.006,0.015+aa,cut))*smoothstep(0.45,0.8,grain);
	vec3 stone = mix(vec3(0.092,0.102,0.097),vec3(0.32,0.37,0.31),0.51+0.27*fold+0.21*grain);
	// Mineral veins remain in their exact continuous original stone
	// coordinates. Replace only the matrix's visibly periodic color
	// with genuine weathered stone from the authored newer terrain kit.
	// Dominant geometric plane is stable on each actual split rock
	// facet, giving one matching color/normal lookup, not an expensive
	// whole-scene triplanar or new geometry.
	vec3 dp1=dFdx(p),dp2=dFdy(p);
	vec3 side=abs(normalize(cross(dp1,dp2)));
	vec2 rock_uv=(side.y>max(side.x,side.z) ? p.xz : (side.x>side.z ? p.zy : p.xy))*.68;
	vec3 photo=texture(host_photo,rock_uv).rgb;
	float mineral=dot(photo,vec3(.30,.56,.14));
	vec3 matrix=mix(vec3(0.092,0.102,0.097),vec3(0.32,0.37,0.31),0.51+0.10*fold+0.065*grain);
	matrix*=mix(.72,1.37,smoothstep(.15,.63,mineral));
	matrix*=mix(vec3(1.),photo/max(mineral,.08),.12);
	ALBEDO = mix(matrix,vec3(0.08,0.55,0.36),vein);
	EMISSION = stone*0.18 + vein*vec3(0.035,0.29,0.13) + fleck*vec3(0.64,0.42,0.09);
	ROUGHNESS = clamp(0.83+(mineral-.42)*.12-0.58*vein,.22,.95);
	// Keep the source vein/glint and original self emission untouched.
	// Recover tangent directions from the same actual projected color
	// coordinates; suppress mineral relief on the glossy jade seams.
	vec3 n=normalize(NORMAL);
	vec3 d1=dFdx(VERTEX),d2=dFdy(VERTEX);
	vec2 u1=dFdx(rock_uv),u2=dFdy(rock_uv);
	vec3 a=cross(d2,n),b=cross(n,d1);
	vec3 t=a*u1.x+b*u2.x;
	vec3 bi=a*u1.y+b*u2.y;
	float denom=max(dot(t,t),dot(bi,bi));
	if (denom>0.00000001 && relief_strength>0.0) {
		vec3 mapped=texture(host_normal,rock_uv).xyz*2.0-1.0;
		float fade=1.0-smoothstep(.12,.32,length(fwidth(rock_uv)));
		NORMAL=normalize(n+(t*mapped.x+bi*mapped.y)*inversesqrt(denom)*relief_strength*fade*(1.0-.88*vein));
	}
}
"""

static func _lode_finish() -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code=LODE_STONE
	m.shader=sh
	m.set_shader_parameter("host_photo",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	m.set_shader_parameter("host_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	m.set_shader_parameter("relief_strength",.58)
	return m



## A great split boulder of jade.
func _boulder(at: Vector3,r:float,key:int) -> void:
	var b := StaticBody3D.new(); b.position = at
	var cs := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = r * 0.85; cs.shape = sp; cs.position.y = r * 0.6
	b.add_child(cs)
	add_child(b)
	for k in 9:
		var a := TAU * k / 9.0 + key*0.76
		var radial := Vector3(cos(a),0,sin(a))
		var axis := (radial*0.74+Vector3.UP).normalized()
		var size := r*(0.29+0.14*sin(k*2.9+key))
		_crystal(at + (radial*0.42+Vector3.UP*0.77)*r,axis,size)
	ORE_ART.dress(self,at,r,key,_host,_jade)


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
