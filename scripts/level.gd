extends Node3D
class_name MountainLevel
## Level 1, "The Goat Path", a 3D climb heading north (towards -Z) up the mountain:
##   A  the lantern town: a snowy plaza ringed by houses, then broad steps up to a terrace
##   B  the high shelf: a sheer cliff to a walled plateau. A rock path climbs the cliff face for everyone
##      (Stiffles can still bounce off Larry's back as a shortcut)
##   C  the ice canyon: a narrow gorge sealed by a wall of ice under a rock arch. Stiffles' head-butt
##      smashes it at once; anyone else can crack it with a few good shoves
##   D  the chasm: too wide to jump. A rope bridge crosses it; Larry's fart-glide reaches a rock pillar out
##      in the middle with a treat on it
##   E  the last climb to the summit flag
## Rock walls hem every part in, so each puzzle has to be solved together. Built from boxes in code
## (and tested in code, see tests/run_tests.gd).

const SNOW := 0.3

const STUMP_WOOD := preload("res://scripts/world/stump_wood.gd")
var home: Node3D                     # Stiffles and Larry's (stump_home.gd)
var bridge: RopeBridge
var pillar_treat: Node3D               # (tests)
var ice: IceBlock
var summit: Summit
var boulder: Boulder
var houses: Array[Node3D] = []
var snow_ground: SnowGround
var sky: SkyLanterns
var flock: Flock
var town_ext: TownExt
var terrain: Terrain
var weed: WeedField
var jui: JuiGrove
var shrine: MedusaShrine
var river: River
var terraces: Terraces
var ridge: Ridge
var valley: Valley
var hollow: MedusaHollow
var goat_shrine: GoatShrine
var mine: JadeMine
var gloom: MountGloom
var passenger_network: Node3D
var high: HighMountain
var floors: Array = []              # every ground() laid: [x0, z0, x1, z1, top] (the terrain fits round them)
## The fallen log's gap: Larry scooting (0.62 m) fits under, nobody standing does.
const LOG_GAP := 0.8
var campfires: Array[Campfire] = []

var rock_mat: Material
var snow_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D

## Named places (the tests use them too). Z runs north, negative.
const START := Vector3(0, 0, 6)
const TERRACE_TOP := 2.4
const CLIFF_Z := -44.0
const SHELF_TOP := 8.4
const CANYON_Z0 := -78.0           # the canyon runs from here...
const ICE_Z := -88.0
const CANYON_Z1 := -98.0           # ...to here
const CHASM_Z0 := -112.0           # the chasm's near edge
const CHASM_Z1 := -125.0           # and far edge
const BRIDGE_X := -7.0              # where the rope bridge crosses
const PILLAR := Vector3(8.0, 0.0, -118.5)   # the rock pillar out in the chasm (x, -, z)
const PATH_RISE := [Vector2(12.0, 2.4), Vector2(-12.0, 8.4)]   # the rock path: (x, height) at each end, along the cliff
const SUMMIT := Vector3(0, 13.0, -178.0)
const WALL_TOP := 32.0



## The ground as you see it at [x, z] (not the smoother solid shape under it). -INF off the edge of the map.
var _drawn := PackedVector3Array()
func drawn_ground_y(x: float, z: float) -> float:
	var wood: float = STUMP_WOOD.ground_y(x, z) if home and STUMP_WOOD.has(x, z) else -INF
	if z >= terrain.Z0 and z <= terrain.Z1 and x >= terrain.X0 and x <= terrain.X1:
		if _drawn.is_empty():
			_drawn = terrain.visual_surface_vertices()
		return maxf(wood, terrain.visual_surface_y(x, z, _drawn))
	if wood > -INF: return wood
	if high and z < high.Z1 and z > high.Z0 and x > high.X0 and x < high.X1:
		return high.land_face_y(x, z)
	return -INF


func build() -> MountainLevel:
	Passage.zones.clear()
	_materials()
	Crag.clear = [AABB(Vector3(-15.0, TERRACE_TOP - 1.0, CLIFF_Z - 0.5), Vector3(30.0, SHELF_TOP - TERRACE_TOP + 3.0, 4.0)),   # (the rock path)
		AABB(Vector3(GoatShrine.LIFT.x - 2.2, -2.0, GoatShrine.LIFT.z - 2.2), Vector3(4.4, GoatShrine.TOP.y + 6.0, 4.4))]     # (the goats' lift)
	snow_ground = SnowGround.new()
	add_child(snow_ground)
	# A: the town plaza and the steps up
	ground(Vector3(-18, 0, -14), Vector3(18, 0, 16))
	ground(Vector3(-10, 0.8, -20), Vector3(10, 0.8, -14))
	ground(Vector3(-10, 1.6, -26), Vector3(10, 1.6, -20))
	ground(Vector3(-14, TERRACE_TOP, CLIFF_Z), Vector3(14, TERRACE_TOP, -26))
	# (no walls round the town any more: the land rises into hills, see Terrain)
	side_walls(-18.0, 18.0, CLIFF_Z, -26.0, 14.0)
	# B: the cliff and the walled plateau
	ground(Vector3(-14, SHELF_TOP, CANYON_Z0), Vector3(14, SHELF_TOP, CLIFF_Z))
	side_walls(-18.0, 18.0, CANYON_Z0, CLIFF_Z, 14.0)
	_rock_path()                                                        # up the cliff face, for everyone
	# C: the ice canyon (6 m wide) with a rock arch over the ice
	ground(Vector3(-3, SHELF_TOP, CANYON_Z1), Vector3(3, SHELF_TOP, CANYON_Z0))
	wall(Vector3(-18, -20, CANYON_Z1), Vector3(-3, WALL_TOP + 200.0, CANYON_Z0))   # (the terrain's cliffs make the canyon)
	wall(Vector3(3, -20, CANYON_Z1), Vector3(18, WALL_TOP + 200.0, CANYON_Z0))
	rock(Vector3(-11, SHELF_TOP + 2.8, ICE_Z - 1.6), Vector3(11, WALL_TOP, ICE_Z + 1.6), true)   # the arch, into the walls
	ice = IceBlock.new().build(Vector3(0, SHELF_TOP + 1.4, ICE_Z), Vector3(6.0, 2.8, 1.4))
	add_child(ice)
	# D: past the canyon, out onto a ledge, the chasm, the far side
	ground(Vector3(-12, SHELF_TOP, CHASM_Z0), Vector3(12, SHELF_TOP, CANYON_Z1))
	side_walls(-16.0, 16.0, CHASM_Z0, CANYON_Z1, 12.0)
	side_walls(-16.0, 16.0, CHASM_Z1, CHASM_Z0, 12.0)             # the chasm's sides
	ground(Vector3(-12, SHELF_TOP, -150), Vector3(12, SHELF_TOP, CHASM_Z1))
	side_walls(-16.0, 16.0, -150.0, CHASM_Z1, 12.0)
	bridge = RopeBridge.new().build(Vector3(BRIDGE_X, SHELF_TOP + 0.02, CHASM_Z0 + 0.1), Vector3(BRIDGE_X, SHELF_TOP + 0.02, CHASM_Z1 - 0.1), 0.35)
	add_child(bridge)                                                  # the rope bridge over the chasm
	for end in [[CHASM_Z0, -1.0], [CHASM_Z1, 1.0]]:                    # (unseen ramps from the edge down onto the deck:
		var ramp := StaticBody3D.new()                                  #  no lip to catch on)
		ramp.position = Vector3(BRIDGE_X, SHELF_TOP - 0.175, end[0] + end[1] * 0.8)
		ramp.rotation.x = 0.094 * end[1]
		var rcs := CollisionShape3D.new(); var rb := BoxShape3D.new(); rb.size = Vector3(1.8, 0.2, 1.6); rcs.shape = rb
		ramp.add_child(rcs)
		add_child(ramp)
	_pillar()                                                          # and out in the middle, a treat (Larry's glide)
	preload("res://scripts/public_chasm_landmarks.gd").install(self)
	# E: up to the top
	ground(Vector3(-12, 10.0, -158), Vector3(12, 10.0, -150))
	ground(Vector3(-12, 11.5, -166), Vector3(12, 11.5, -158))
	ground(Vector3(-12, SUMMIT.y, -190), Vector3(12, SUMMIT.y, -166), true) # weathered visual rim; same camp slab and collision
	side_walls(-16.0, 16.0, -190.0, -150.0, 12.0)
	wall(Vector3(-16, -20, -194), Vector3(-3, WALL_TOP, -190))          # (a gap in the back: the trail on up the mountain)
	wall(Vector3(5, -20, -194), Vector3(16, WALL_TOP, -190))
	summit = Summit.new().build(HighMountain.PEAK)                      # the top: the Bear's Peak, way up the mountain
	add_child(summit)

	for at in [Vector3(4, 0, 2), Vector3(6, TERRACE_TOP, -36), Vector3(8, SHELF_TOP, -60),
			Vector3(6, SHELF_TOP, -104), Vector3(-6, SHELF_TOP, -140)]:
		var c := Campfire.new().build(at)
		add_child(c)
		campfires.append(c)
	for p in [Vector3(-8.5, 1.2, 6.0), Vector3(12, 1.2, -6), Vector3(0, 2.4, -22), Vector3(-11, 3.8, -32),
			Vector3(-3, SHELF_TOP - 2.0, CLIFF_Z + 1.0), Vector3(-4, 9.6, -66), Vector3(10, 9.6, -56),
			Vector3(9, 9.6, -108), Vector3(-2.5, 9.2, CHASM_Z1 - 2.5),
			Vector3(-9, 9.6, -132), Vector3(0, 11.0, -155), Vector3(-8, 14.3, -184)]:
		if p == Vector3(0,2.4,-22):
			# Keep the original collectible/save key, but free the new central stair approach.
			add_child(HoneyPot.new().build(Vector3(2.15,2.4,-22.0),"pot:0:-2200"))
		else:
			add_child(HoneyPot.new().build(p))
	# Keep the reward after the ice, but not in the only straight walking lane.
	# Its original positional key keeps prior collection state valid.
	add_child(HoneyPot.new().build(Vector3(-2.05, 10.6, -94), "pot:0:-9400"))

	_town()
	preload("res://scripts/lantern_commons_ascent.gd").install(self,snow_ground)
	town_ext = TownExt.new()                                       # the lower street, the valley city, cliff temples
	add_child(town_ext)
	town_ext.build(self)
	_walkways()
	Terraces.lay(self)                                                  # the terraced hillside across the river
	Ridge.lay_ridge(self)                                               # and on up the east ridge to Cloud Dock
	terrain = Terrain.new().build(floors)                          # the land all round: hills, cliffs, forests
	add_child(terrain)
	preload("res://scripts/summit_shoulder_powder.gd").install(self,terrain)
	add_child(preload("res://scripts/glacier_tarn.gd").new().build(terrain))
	preload("res://scripts/glacier_parallax.gd").install(self,true,[],true)
	jui = JuiGrove.new().build(terrain)                                 # the jui jui bushes, round town
	add_child(jui)
	river = River.new().build(terrain)                                  # the glacier river, down past the town
	add_child(river)
	terraces = Terraces.new().build(self)
	add_child(terraces)
	if not river.bridges.is_empty():
		preload("res://scripts/east_terrace_bridge_tread.gd").install(terraces,river.bridges[0] as StaticBody3D)
	var visible_water := preload("res://scripts/terrace_meltwater_readable.gd").new()
	add_child(visible_water)
	visible_water.install(self)
	visible_water.active(true)
	var shallow_water := preload("res://scripts/terrace_shallow_water.gd").new()
	add_child(shallow_water)
	shallow_water.install(terraces, visible_water.stone_beds)
	shallow_water.active(true)
	var landing_fx := preload("res://scripts/terrace_water_impact.gd").new()
	landing_fx.install(terraces)
	landing_fx.active(true)
	var curtain_fx := preload("res://scripts/terrace_water_curtain.gd").new()
	curtain_fx.install(terraces)
	curtain_fx.active(true)
	add_child(EastTerraceCliffs.new().build(terrain, terraces.bridge))
	shrine = MedusaShrine.new().build()                                 # the abandoned shrine on the hidden ravine spur
	add_child(shrine)
	add_child(preload("res://scripts/props/hidden_shrine_approach.gd").new().build(terrain))
	ridge = Ridge.new().build(self)
	add_child(ridge)
	preload("res://scripts/cloud_dock_range.gd").install(self,true,true)
	preload("res://scripts/spires_parallax.gd").install(self,true,[],true)
	preload("res://scripts/cloud_dock_headwall.gd").install(self,terrain)
	valley = Valley.new().build(self)
	add_child(valley)
	preload("res://scripts/after_build.gd").do(preload("res://scripts/two_spoons_station.gd").install.bind(self,terrain))
	hollow = MedusaHollow.new().build(terrain)                          # Medusa's own nook, off the pass
	add_child(hollow)
	goat_shrine = GoatShrine.new().build(self)                          # Stiffles' secret shrine, up its pillar
	add_child(goat_shrine)
	high = HighMountain.new().build(self)                                # the real mountain, on up from Summit Camp
	add_child(high)
	preload("res://scripts/pirate_cat_docks.gd").install(self,high)
	preload("res://scripts/boots_pants_club.gd").install(self,high)
	preload("res://scripts/scary_mansion.gd").install(self,high)
	mine = JadeMine.new().build(self)                                   # the rockfall, and the way on: the jadeite mine
	add_child(mine)
	preload("res://scripts/route_landmarks.gd").install(self,terrain,high)
	gloom = MountGloom.new().build(self, BearWharf.SADDLE, BearWharf.LAND, true)                                # and out the other side, Mount Gloom
	add_child(gloom)
	add_child(preload("res://scripts/golden_honey_route.gd").new().build(self))
	add_child(BearWharf.new().build(high))
	passenger_network=load("res://scripts/passenger_dolphin_network.gd").new().build(self)
	add_child(passenger_network)
	_rockfall()
	preload("res://scripts/after_build.gd").do(Valley.cave_layers.bind(mine))                              # (no sunshine down the mine)
	_guru(Vector3(10.6, TERRACE_TOP, -32.0))                            # Stiffles, meditating, where she used to be
	var stump := preload("res://scripts/world/stump_home.gd"); home = stump.install(self)                                          # (somebody lives behind the bog)
	for b in stump.edges() + [[Vector3(-235, -60, 105), Vector3(170, 300, 120)]]:
		wall(b[0], b[1])                                            # (the edge of the world, unseen)
	# The new floating harbor crosses the former east edge x=155..170.
	# Follow its rounded guarded causeway with three local openings, not an
	# unguarded breach in the world perimeter. Bounds cover the mitered deck
	# plus both pet footprints and all 4.4m of the hinged bridge's bob; the
	# rest of the original side wall remains solid above, below and alongside.
	for gate in [[155.,160.,-84.,-72.],[160.,165.,-84.,-69.],[165.,170.,-82.,-61.]]:
		var x0:float=gate[0]
		var x1:float=gate[1]
		var z0:float=gate[2]
		var z1:float=gate[3]
		wall(Vector3(x0,-60.,-250.),Vector3(x1,300.,z0))
		wall(Vector3(x0,-60.,z1),Vector3(x1,300.,120.))
		wall(Vector3(x0,-60.,z0),Vector3(x1,30.,z1))
		wall(Vector3(x0,43.,z0),Vector3(x1,300.,z1))
	# The old north edge predates High Mountain. Its diagonal trail now
	# crosses this strip from Summit Camp, where the Cloud Dock ferry lands.
	# Keep the flank guards; leave the trail and its shoulders open.
	# A narrow, buried crossing for the enclosed Old Hive stair.
	wall(Vector3(-235, -60, -250), Vector3(-205, 300, -235))
	wall(Vector3(-205, -39, -250), Vector3(-190, 300, -235))
	wall(Vector3(-190, -60, -250), Vector3(10, 300, -235))
	wall(Vector3(57, -60, -250), Vector3(170, 300, -235))
	_trees()
	_details()
	load("res://scripts/summit_waystation.gd").attach(self,snow_ground)
	load("res://scripts/summit_cliff_relief.gd").install(self,terrain)
	_pockets()
	preload("res://scripts/trail_markets.gd").install(self)
	_far_mountains()
	var open_water: Node3D=load("res://scripts/world_water_contact.gd").new()
	add_child(open_water)
	preload("res://scripts/after_build.gd").do(open_water.install.bind(self))
	preload("res://scripts/camera_walls.gd").install(self)
	return self


func _materials() -> void:
	var painted_rock := Mats.painted("rock")
	if painted_rock:
		rock_mat = Mats.snowy(painted_rock, 0.22, 0.75, Color.WHITE, false, 1.0, 1.4, 0.32)
	else:                                                              # (never make a NoiseTexture2D you might not use: it's painted by a thread
		var noise := FastNoiseLite.new(); noise.frequency = 0.06       #  of its own, and letting go of it while that's going on crashes the game)
		noise.fractal_octaves = 3
		var ramp := Gradient.new()                                       # gentle: weathered stone, not camouflage
		ramp.set_color(0, Color(0.72, 0.7, 0.72)); ramp.set_color(1, Color(1.0, 0.98, 0.97))
		var tex := NoiseTexture2D.new(); tex.noise = noise; tex.width = 256; tex.height = 256; tex.seamless = true
		tex.color_ramp = ramp
		rock_mat = Mats.snowy(tex, 0.25, 0.75, Color(0.62, 0.58, 0.6), false, 1.0, 1.4, 0.32)   # weathered, displaced, snow on the ledges
	snow_mat = Mats.world_powder_shell()
	wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.42, 0.26, 0.16)
	wood_mat.roughness = 0.88
	var trail_planks := Mats.painted("planks")
	if trail_planks:
		wood_mat.albedo_color = Color(0.83, 0.74, 0.62)
		wood_mat.albedo_texture = trail_planks
		wood_mat.uv1_triplanar = true
		wood_mat.uv1_scale = Vector3.ONE * 0.72
		var timber_detail := Mats.painted("planks_n")
		if timber_detail:
			wood_mat.normal_texture = timber_detail
			wood_mat.normal_enabled = true
			wood_mat.normal_scale = 0.5


## Snowy ground: solid rock from deep down up to [a].y, over the rectangle a.xz .. b.xz.
## A statue of Stiffles the goat guru, meditating, on a little plinth.
func _guru(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.name = "GuruStatue"; b.position = at
	var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.9; cyl.height = 2.6
	cs.shape = cyl; cs.position.y = 1.3; b.add_child(cs)
	var plinth := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 1.0; pm.bottom_radius = 1.15; pm.height = 0.5
	pm.material = Mats.stone(); plinth.mesh = pm; plinth.position.y = 0.25; b.add_child(plinth)
	var path := "res://assets/models/props/stiffles_guru.glb"
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate()
		m.scale = Vector3.ONE * 2.1; m.position.y = 0.5; m.rotation.y = PI     # (facing the town)
		Anime.toonify(m)
		b.add_child(m)
	add_child(b)


func ground(a: Vector3, b: Vector3, tapered_rim := false) -> void:
	var top := a.y
	floors.append([minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z), top])
	rock(Vector3(a.x, -20.0, a.z), Vector3(b.x, top - SNOW, b.z))
	var size := Vector3(b.x - a.x, SNOW, b.z - a.z)
	var sb := StaticBody3D.new()
	sb.position = Vector3((a.x + b.x) * 0.5, top - SNOW * 0.5, (a.z + b.z) * 0.5)
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size
	cs.shape = box
	sb.add_child(cs)
	if tapered_rim:
		var rim := MeshInstance3D.new()
		rim.mesh = _weathered_landing_rim(size, true)
		rim.material_override = snow_mat
		sb.add_child(rim)
		var skirt := MeshInstance3D.new()
		skirt.mesh = _weathered_landing_rim(size, false)
		skirt.material_override = rock_mat
		sb.add_child(skirt)
	else:
		var cap := MeshInstance3D.new(); var m := BoxMesh.new()
		m.size = size + Vector3(0.2, -0.04, 0.2); m.material = snow_mat      # the sides (the top is the powder below)
		cap.mesh = m
		cap.position.y = -0.02
		sb.add_child(cap)
	add_child(sb)
	add_child(snow_ground.surface(Vector3(a.x, top, a.z), Vector3(b.x, top, b.z)))   # powder you sink into


## Thin, broken snow lip on the ridge landing. Walkable powder/collider
## stay rectangular; the render-only lip curves inward into the cliff face.
func _weathered_landing_rim(size: Vector3, snow: bool) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim_y := size.y * .5
	var half := Vector2(size.x, size.z) * .5
	var corners := [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var inward := (b-a).normalized().orthogonal() * -1.0
		var rings: Array[PackedVector3Array] = []
		for row in 3:
			var ring := PackedVector3Array()
			for j in 14:
				var t := j/13.0
				var pt := a.lerp(b,t)
				var fade := sin(PI*t)
				var wave := sin(j*1.53+side*.81)*.04 + cos(j*.73-side)*.03
				# The top stays exactly on the existing ledge edge. At the
				# bottom, cut back under the platform with an uneven depth.
				var seam := .075 + wave*1.2*fade
				var bite: float = [0.0,.015,.04][row] + wave*.38*row*fade
				if not snow:
					bite = [.005,.017,.115][row] + wave*row*fade
				pt += inward*bite
				var y: float = rim_y - [.005,seam*.60,seam][row]
				if not snow:
					y = rim_y - [seam*.54,.27,.95][row] + wave*row*fade
				ring.append(Vector3(pt.x,y,pt.y))
			rings.append(ring)
		for row in 2:
			for j in 13:
				for v: Vector3 in [rings[row][j],rings[row+1][j],rings[row][j+1],rings[row][j+1],rings[row+1][j],rings[row+1][j+1]]:
					mesh.set_uv(Vector2((v.x+v.z)*.24,v.y*.24))
					mesh.add_vertex(v)
	mesh.generate_normals()
	return mesh.commit()


## A plain rock box from corner [a] to corner [b], solid.
func rock(a: Vector3, b: Vector3, arch := false) -> void:
	var size := b - a
	var sb := StaticBody3D.new()
	sb.position = (a + b) * 0.5
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size
	cs.shape = box
	sb.add_child(cs)
	if not arch:
		var mi := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = size; m.material = rock_mat
		m.subdivide_width = clampi(int(size.x / 1.1), 1, 60)           # enough vertices for the rock to be displaced
		m.subdivide_height = clampi(int(size.y / 1.1), 1, 60)
		m.subdivide_depth = clampi(int(size.z / 1.1), 1, 60)
		mi.mesh = m
		sb.add_child(mi)                                            # (the arch is all crag: no box showing)
	add_child(sb)
	var amp := minf(1.4, minf(size.x, size.z) * 0.3)
	if size.y > 1.5 and amp > 0.15:                                # the sides sculpted into crags (just the look)
		var crag := MeshInstance3D.new()
		crag.mesh = Crag.sides(a, b, amp, 1000.0 if arch else Crag.BAND, arch)
		crag.material_override = Terrain.material()
		if arch:
			# Native close-up stone scan: the terrain palette remains on the
			# surrounding cliff, but the fitted lintel uses a real relief map.
			# No shader displacement here; the stitched edge cannot reopen.
			var finish:=Mats.snowy(preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"),.54,.78,Color("#bcbfc3"),false,.94,.80).duplicate() as ShaderMaterial
			finish.set_shader_parameter("organic",true)
			finish.set_shader_parameter("detail_normal",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
			finish.set_shader_parameter("has_normal_map",true)
			finish.set_shader_parameter("parallax",.014)
			crag.material_override=finish
		sb.add_child(crag)
		if arch:
			add_child(Crag.arch_frost(a,b,amp))
		if not arch and size.x > 2.5 and size.z > 2.5:              # icicles off the lip
			var pts := Crag.lip_points(a, b, amp)
			if not pts.is_empty():
				add_child(Crag.icicles(pts))


## The sides of a stretch of the climb: from x_left to -inner and from inner to x_right, z0 to z1. You see
## the cliffs of the terrain there; these are just the solid bounds behind them (so no puzzle can be walked
## round from the mountainside).
func side_walls(x_left: float, x_right: float, z0: float, z1: float, inner: float) -> void:
	wall(Vector3(x_left, -20, z0), Vector3(-inner, WALL_TOP + 200.0, z1))      # (tall: nobody drops in from the mountains)
	wall(Vector3(inner, -20, z0), Vector3(x_right, WALL_TOP + 200.0, z1))


## Solid but unseen, corner [a] to corner [b].
func wall(a: Vector3, b: Vector3) -> void:
	var sb := StaticBody3D.new()
	# Traversal-only wall: keep player collision, but don't treat it like
	# visible rock in the ferry's aerial camera clearance checks.
	sb.add_to_group("invisible_traversal_wall")
	sb.position = (a + b) * 0.5
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = b - a
	cs.shape = box
	sb.add_child(cs)
	add_child(sb)


func _town() -> void:
	var lantern_mat := Mats.lantern_paper()
	# houses round the plaza: [position, which way the front faces (yaw), storeys]
	var profiles := ["Inn","Cookshop","Lodge","Teahouse","Granary","Teahouse","Lodge"]
	var facade := 0
	# Working homes higher on the perimeter, commercial plaza unchanged.
	# Small yaw differences follow the foothill rather than a single wall grid.
	for h in [[Vector3(-15.25, 0.70, 10.1), 1.36, 2], [Vector3(-14.2, 0, 1.1), 1.79, 1],
			[Vector3(-15.40, 1.06, -8.2), 1.74, 2], [Vector3(15.1, 0.27, 10.2), -1.49, 1],
			[Vector3(15.2, 0.55, 0.45), -1.73, 2], [Vector3(-6.8, 0, 13.15), 3.01, 1],
			[Vector3(6.72, 0, 13.0), 3.29, 2]]:
		var is_tavern := facade==0
		var house: Node3D = preload("res://scripts/casey_tumbledown_tavern.gd").build_tavern() if is_tavern else TownExt.market_house(6.0,profiles[facade],h[2]==2)
		facade += 1
		house.position = h[0]; house.rotation.y = h[1]
		if is_tavern:
			house.position.y = .0
			house.clear_shelter(snow_ground)
		add_child(house)
		houses.append(house)
		if house.position.y > 0.0:
			_seat_town_house(house)
		var ridge_y: float = house.get_meta("roof_ridge")
		house.add_child(WindFx.ridge(Vector3(-2.6, ridge_y, 0), Vector3(2.6, ridge_y, 0)))
	var tower := Architecture.pagoda(4.6, 5)                      # the landmark in the corner of the plaza
	tower.position = Vector3(14.2, 0, -8.5)
	add_child(tower)
	var gate := Architecture.paifang(11.0, 5.8)                   # the gateway at the foot of the steps
	gate.position = Vector3(0, 0, -12.5)
	add_child(gate)
	# lanterns: strung across the plaza, and hanging under the eaves (swinging in the wind)
	var lines := preload("res://scripts/visual/painted_mesh.gd").new()
	const HEMP := Color("#4b2b1c")
	for row in [[Vector3(-11, 5.6, 9), Vector3(11, 5.6, 9)], [Vector3(-11, 5.6, -3), Vector3(11, 5.6, -3)]]:
		var a: Vector3 = row[0]; var b: Vector3 = row[1]
		# Tie each catenary to a mast on the nearest existing roof.
		var left: Node3D = houses[0] if a.z > 0 else houses[2]
		var right: Node3D = houses[3] if a.z > 0 else houses[4]
		for house: Node3D in [left,right]:
			var p := house.position + Vector3.UP * float(house.get_meta("roof_ridge"))
			var end := Vector3(p.x,maxf(p.y+.3,5.85),p.z)
			lines.beam(p-Vector3.UP*.3,end+Vector3.UP*.15,.14,.14,HEMP)
			lines.beam(end,a if house == left else b,.041,.041,HEMP)
		var prev := a
		for k in 6:
			var t := (k + 0.5) / 6.0
			var at := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.8, 0)
			lines.beam(prev,at,.041,.041,HEMP)
			prev = at
			var lighting:=HangingLantern.new().build(at,randf_range(.3,.7),k==2)
			if lighting.lamp:
				lighting.lamp.light_color=Color("#ffc58c")
				preload("res://scripts/visual/dusk_spill.gd").tag(lighting.lamp,.94,2.6,6.65)
			add_child(lighting)
		lines.beam(prev,b,.041,.041,HEMP)
	lines.install(self,"PlazaLanternLines")
	for hs in houses:
		var eave: Vector3 = hs.get_meta("eave_anchor")
		for sx in [-2.34, 2.34]:
			add_child(HangingLantern.new().build(hs.transform * (eave+Vector3.RIGHT*sx), 0.35))
	sky = SkyLanterns.new().build(Vector3(0, 0, 2)).with_near_spill()                # paper lanterns drifting up and away
	add_child(sky)
	var hit_spots: Array = []                                       # what a stray bird might fly into
	for hs in houses:
		hit_spots.append(hs.transform * Vector3(randf_range(-2, 2), 2.0, 2.3))     # a wall
		hit_spots.append(hs.transform * Vector3(randf_range(-2, 2), 3.6, 2.6))     # the eaves
	hit_spots.append(Vector3(14.2, 6.0, -6.0))                                     # the pagoda
	hit_spots.append(Vector3(0, 5.2, -12.4))                                       # the gate
	for n in get_children():
		if n is HangingLantern:
			hit_spots.append(n.global_position if n.is_inside_tree() else n.position + Vector3(0, -0.9, 0))
	flock = Flock.new().build(Vector3(0, 0, 0), hit_spots)
	add_child(flock)
	# washing lines between the houses, the clothes flapping in the wind
	add_child(Laundry.new().build(Vector3(-10.4, 2.7, 7.6), Vector3(-10.4, 2.7, 3.4), 4))
	add_child(Laundry.new().build(Vector3(10.4, 2.7, 7.4), Vector3(10.4, 2.7, 3.6), 3))
	# a bronze incense burner by the pagoda
	var censer := StaticBody3D.new(); censer.position = Vector3(9.0, 0, -6.0)
	var bowl := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.55; bm.bottom_radius = 0.4; bm.height = 0.6
	bm.material = Mats.gold(); bowl.mesh = bm; bowl.position.y = 0.75
	censer.add_child(bowl)
	for k in 3:
		var leg := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 0.06; lm.bottom_radius = 0.08; lm.height = 0.5
		lm.material = Mats.gold(); leg.mesh = lm
		leg.position = Vector3(cos(k * TAU / 3) * 0.35, 0.25, sin(k * TAU / 3) * 0.35)
		censer.add_child(leg)
	var ccs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.55; cyl.height = 1.1
	ccs.shape = cyl; ccs.position.y = 0.55
	censer.add_child(ccs)
	for k in 3:
		censer.add_child(Smoke.new().build(Vector3(randf_range(-0.2, 0.2), 1.1, randf_range(-0.2, 0.2)), "incense"))
	add_child(censer)
	for at in [Vector3(0, 4.0, 6), Vector3(0, 4.0, -6)]:
		var lt := OmniLight3D.new(); lt.light_color = Color(1, 0.45, 0.25); lt.omni_range = 12; lt.light_energy = 1.0
		lt.position = at
		add_child(lt)


## Seat each skewed shop on solid, embedded masonry, not visual stilts
## hanging over the plaza. The little outer ledge doesn't alter shop NPCs.
func _seat_town_house(house: Node3D) -> void:
	var height:float=house.position.y
	var base := StaticBody3D.new()
	base.name="PlazaHouseMasonry"
	var size:=Vector3(6.91,height+.68,5.12)
	var centre:=Vector3(0,-size.y*.5,.02)
	Architecture._box(base,size,centre,Mats.town_footing())
	var cs:=CollisionShape3D.new()
	var shape:=BoxShape3D.new();shape.size=size
	cs.shape=shape;cs.position=centre
	base.add_child(cs)
	# A sill under the upper wall and individual buttress ends read from street level.
	Architecture._box(base,Vector3(6.95,.19,.24),Vector3(0,-.22,2.58),Mats.town_footing())
	for x in [-2.82, 2.62]:
		Architecture._box(base,Vector3(.33,height+.09,.23),Vector3(x,-height*.52,2.62),Mats.town_footing())
	house.add_child(base)


## The walkways people keep swept: across the plaza, up the steps and along the main way up the mountain.
func _walkways() -> void:
	var g := snow_ground
	g.walkway([Vector3(0, 0, 14), Vector3(0, 0, 4), Vector3(0, 0, -12), Vector3(0, 0.8, -17), Vector3(0, 1.6, -23), Vector3(0, TERRACE_TOP, -30)], 2.6)
	g.walkway([Vector3(-11, 0, 5), Vector3(11, 0, 5)], 2.2)
	# The actual western exit skirts the solid market counter and lodge.
	# Sweep only the snow along the verified public alley; terrain grade
	# then continues the route across the plaza's outer lip.
	g.walkway([Vector3(-8.8,0,6.75),Vector3(-13.4,0,6.75),Vector3(-15.8,0,5.65),Vector3(-17.6,0,5.35),Vector3(-18.5,0,5.50)],1.35)
	g.walkway([Vector3(-11, 0, -4), Vector3(0, 0, -4), Vector3(9, 0, -6)], 2.0)
	g.walkway([Vector3(0, TERRACE_TOP, -30), Vector3(7, TERRACE_TOP, -37), Vector3(11, TERRACE_TOP, -41.5)], 2.0)   # to the rock path
	g.walkway([Vector3(-8, SHELF_TOP, -47), Vector3(-2, SHELF_TOP, -54), Vector3(0, SHELF_TOP, -64), Vector3(0, SHELF_TOP, CANYON_Z0)], 2.2)
	g.walkway([Vector3(0, SHELF_TOP, CANYON_Z0), Vector3(0, SHELF_TOP, CANYON_Z1), Vector3(0, SHELF_TOP, CHASM_Z0 + 1)], 2.0)
	g.walkway([Vector3(0, SHELF_TOP, CHASM_Z1 - 1), Vector3(2, SHELF_TOP, -138), Vector3(0, SHELF_TOP, -150),
		Vector3(0, 10.0, -156), Vector3(0, 11.5, -163), Vector3(0, SUMMIT.y, -170), Vector3(0, SUMMIT.y, -178)], 2.2)

	# Continue the brushed tread through the uphill gap. The separate taps
	# leave powder at both shoulders instead of a straight cut across the camp.
	for tread: Vector2 in [Vector2(-.12,-178.0),Vector2(-.55,-179.5),Vector2(-.74,-181.1),
			Vector2(-.71,-182.7),Vector2(-.43,-184.3),Vector2(-.13,-185.9),
			Vector2(.25,-187.5),Vector2(.53,-189.1),Vector2(.57,-190.2)]:
		g.sweep(Vector3(tread.x, SUMMIT.y, tread.y), 2.4 if tread.y < -184.0 else 2.1)


func _trees(summit_detail := true) -> void:
	var pine := StandardMaterial3D.new(); pine.albedo_color = Color(0.13, 0.32, 0.22); pine.roughness = 0.9
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var spots := []
	for z in range(-30, -190, -8):                              # along both sides of the path
		if (z < CANYON_Z0 + 3 and z > CANYON_Z1 - 3) or (z < CHASM_Z0 + 2 and z > CHASM_Z1 - 2):
			continue
		for side in [-1.0, 1.0]:
			var inner := 14.0 if z > CANYON_Z0 else 12.0
			var at := Vector3(side * rng.randf_range(inner - 3.2, inner - 1.5), _top_at(z), z + rng.randf_range(-2, 2))
			if z < -54 and z > CANYON_Z0 - 2:
				continue                                         # keep clear of the corner pockets and their ways in
			if side < 0 and z > CLIFF_Z and z < -24:
				continue                                         # (the mountain path climbs the terrace's west wall)
			spots.append(at)
	for at in [Vector3(-16, 0, -11), Vector3(16, 0, -11), Vector3(-16.5, 0, 15), Vector3(16.5, 0, 15)]:   # the plaza corners
		spots.append(at)
	for at in spots:
		add_child(PineTree.new().build(at, rng.randf_range(3.0, 5.5), pine, snow_mat, summit_detail and at.z < -165.5 and at.z > -190. and absf(at.y-SUMMIT.y)<.01))


## The little things: rock outcrops on the walls, drifts at their feet, icicles, fences, prayer flags.
func _details() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var ice_mat := Mats.icicle()
	# rocks stuck out of the walls, so they're not flat boxes, and drifts piled at their feet
	var stretches := [[-26.0, CLIFF_Z, 14.0, TERRACE_TOP], [CLIFF_Z, CANYON_Z0, 14.0, SHELF_TOP],
		[CANYON_Z1, CHASM_Z0, 12.0, SHELF_TOP], [CHASM_Z1, -150.0, 12.0, SHELF_TOP], [-150.0, -190.0, 12.0, SUMMIT.y]]
	var k := 0
	for st in stretches:
		var z: float = st[0]
		while z > st[1]:
			for side in [-1.0, 1.0]:
				var size := rng.randf_range(1.6, 3.6)
				var x: float = side * (st[2] + size * 0.15)
				Decor.rock(self, Vector3(x, st[3] + rng.randf_range(-0.6, 3.0), z), size, rock_mat, snow_mat, k, true)
				if rng.randf() < 0.6:
					Decor.drift(self, Vector3(side * (st[2] - 0.7), st[3] - 0.1, z + rng.randf_range(-1, 1)), rng.randf_range(2.5, 5.0), snow_mat)
				k += 1
			z -= rng.randf_range(4.0, 7.0)
	for x in range(-12, 13, 4):                                    # the cliff face
		Decor.rock(self, Vector3(x + rng.randf_range(-1, 1), rng.randf_range(3.0, 7.0), CLIFF_Z - 0.5), rng.randf_range(1.5, 2.8), rock_mat, snow_mat, k, false)   # sunk into the face: no ledges on the cliff
		k += 1
	# loose rocks about the plateau and the far side (solid: walk round or jump them)
	for p in [Vector3(-6, SHELF_TOP, -52), Vector3(9, SHELF_TOP, -64), Vector3(-9, SHELF_TOP, -108), Vector3(8, SHELF_TOP, -146),
			Vector3(-7, SUMMIT.y, -172), Vector3(10, 0, 6), Vector3(-10, TERRACE_TOP, -38)]:
		Decor.rock(self, p, rng.randf_range(1.0, 1.6), rock_mat, snow_mat, k)
		k += 1
	# icicles: under the arch over the ice, and along the house roofs
	Decor.icicles(self, Vector3(-3, SHELF_TOP + 2.8, ICE_Z + 1.0), Vector3(3, SHELF_TOP + 2.8, ICE_Z + 1.0), ice_mat, rng)
	for h in houses:
		var a: Vector3 = h.transform * Vector3(-3.5, 3.35, 3.05)
		var b: Vector3 = h.transform * Vector3(3.5, 3.35, 3.05)
		Decor.icicles(self, a, b, ice_mat, rng)
	# fences along the chasm's lip (the middle left open for the bridge and the glide)
	Decor.fence(self, Vector3(-11.5, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(BRIDGE_X - 2.0, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(BRIDGE_X + 2.0, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(-3.0, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(3.0, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(5.5, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(10.5, SHELF_TOP, CHASM_Z0 + 0.4), Vector3(11.5, SHELF_TOP, CHASM_Z0 + 0.4), wood_mat)
	Decor.fence(self, Vector3(-13.5, TERRACE_TOP, -27.0), Vector3(-10.5, TERRACE_TOP, -27.0), wood_mat)
	Decor.fence(self, Vector3(10.5, TERRACE_TOP, -27.0), Vector3(13.5, TERRACE_TOP, -27.0), wood_mat)
	# a fingerpost on the plaza: which way to everything (Medusa's not on it)
	var post := MeshInstance3D.new(); var pbm := BoxMesh.new(); pbm.size = Vector3(0.16, 2.8, 0.16); pbm.material = wood_mat
	post.mesh = pbm; post.position = Vector3(-5.0, 1.4, 1.0)                      # (by where you start, facing you)
	add_child(post)
	for e in [["<-  JADE VALLEY", 2.45, Color(0.75, 1.0, 0.8)], ["CLIMB / MINE  ^", 2.05, Color(1.0, 0.92, 0.75)], ["CLOUD DOCK  ->", 1.65, Color(0.8, 0.9, 1.0)]]:
		var board := MeshInstance3D.new(); var bbm := BoxMesh.new(); bbm.size = Vector3(1.9, 0.32, 0.06); bbm.material = wood_mat
		board.mesh = bbm; board.position = Vector3(-5.0, e[1], 1.07)
		add_child(board)
		var lab := Label3D.new(); lab.text = e[0]; lab.font_size = 36; lab.pixel_size = 0.0065
		lab.modulate = e[2]; lab.outline_size = 8; lab.outline_modulate = Color(0.15, 0.1, 0.08)
		lab.position = Vector3(-5.0, e[1], 1.11)
		add_child(lab)
	# prayer flags: over the plaza, across the canyon, at the top
	Decor.flags(self, Vector3(-13, 6.5, 0), Vector3(13, 6.5, 0))
	Decor.flags(self, Vector3(-13, 6.5, -8), Vector3(13, 6.5, 4))
	Decor.flags(self, Vector3(-3, SHELF_TOP + 9, CANYON_Z0 - 2), Vector3(3, SHELF_TOP + 9, CANYON_Z0 - 6))
	Decor.flags(self, Vector3(-10, SUMMIT.y + 5, -182), Vector3(10, SUMMIT.y + 5, -186))


## The rock path: a ledge cut into the cliff face, climbing gently from the terrace's east end to the shelf's
## west end, with a low wall on the open side and a few boulders. Everyone can walk it, side by side.
func _rock_path() -> void:
	var a := Vector3(PATH_RISE[0].x, PATH_RISE[0].y, CLIFF_Z + 1.4)
	var b := Vector3(PATH_RISE[1].x, PATH_RISE[1].y, CLIFF_Z + 1.4)
	var run := a.distance_to(b)
	var tilt := atan2(b.y - a.y, absf(b.x - a.x))
	var body := StaticBody3D.new(); body.name = "RockPath"
	body.position = (a + b) * 0.5 + Vector3(0, -1.5, 0)
	body.rotation.z = -tilt                                             # (rising to the west)
	var mi := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(run + 0.6, 3.0, 2.8); m.material = rock_mat
	m.subdivide_width = 20
	mi.mesh = m
	body.add_child(mi)
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = m.size; cs.shape = box
	body.add_child(cs)
	var lip := MeshInstance3D.new(); var lm := BoxMesh.new(); lm.size = Vector3(run, 0.5, 0.35); lm.material = rock_mat
	lip.mesh = lm; lip.position = Vector3(0, 1.75, 1.25)                # a low wall on the open side
	body.add_child(lip)
	var lcs := CollisionShape3D.new(); var lb := BoxShape3D.new(); lb.size = lm.size; lcs.shape = lb; lcs.position = lip.position
	body.add_child(lcs)
	add_child(body)
	# a landing at the top, onto the shelf, and one at the bottom
	var top := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(3.0, 0.3, 4.4); tm.material = rock_mat
	top.mesh = tm; top.position = Vector3(b.x - 1.2, SHELF_TOP - 0.15, CLIFF_Z + 0.4)
	add_child(top)
	for k in 3:                                                        # boulders along the foot, for looks
		Kit.place(self, "rocks_b", Vector3(lerpf(a.x, b.x, 0.2 + k * 0.3), TERRACE_TOP - 0.2, CLIFF_Z + 3.6), k * 1.7, 1.6)
	var sign := Label3D.new(); sign.text = "UP  ->"; sign.font_size = 40; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.9, 0.7); sign.outline_size = 8
	sign.position = Vector3(a.x + 1.0, TERRACE_TOP + 1.6, CLIFF_Z + 3.0)
	add_child(sign)


## A rock pillar out in the chasm, flat on top, with honey and gold on it: only a glide gets you there.
func _pillar() -> void:
	rock(Vector3(PILLAR.x - 1.6, -20.0, PILLAR.z - 1.6), Vector3(PILLAR.x + 1.6, SHELF_TOP - 0.3, PILLAR.z + 1.6))
	var deck := StaticBody3D.new(); deck.position = Vector3(PILLAR.x, SHELF_TOP - 0.15, PILLAR.z)
	var dm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(3.4, 0.3, 3.4); bm.material = wood_mat
	dm.mesh = bm; deck.add_child(dm)
	var dcs := CollisionShape3D.new(); var db := BoxShape3D.new(); db.size = bm.size; dcs.shape = db; deck.add_child(dcs)
	add_child(deck)
	add_child(HoneyPot.new().build(Vector3(PILLAR.x - 0.6, SHELF_TOP + 0.6, PILLAR.z)))
	pillar_treat = GoldNugget.new().build(Vector3(PILLAR.x + 0.7, SHELF_TOP + 0.5, PILLAR.z + 0.4))
	add_child(pillar_treat)


## The old rockfall remains a landmark beside the mine spur, not a blocker on the new lake crossing.
func _rockfall() -> void:
	var a := Vector3(-185.,160.,-788.); var b := Vector3(-178.,161.,-783.)
	var at := a.lerp(b, 0.3)
	var dir := (b - a); dir.y = 0; dir = dir.normalized()
	var across := Vector3(-dir.z, 0, dir.x)
	at.y = high.ground_y(at.x, at.z)
	var wall := StaticBody3D.new(); wall.name = "Rockfall"; wall.position = at
	wall.rotation.y = atan2(dir.x, dir.z)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(HighMountain.TRAIL_W * 2.0 + 6.0, 8.0, 3.0); cs.shape = bs; cs.position.y = 3.0
	wall.add_child(cs)
	add_child(wall)
	for k in 7:
		var off := across * (k - 3) * 1.6 + dir * (randf_range(-1.0, 1.0))
		Kit.place(self, ["boulders", "rocks_a", "rocks_b", "rocks_c"][k % 4], at + off, k * 0.9, 3.0 + (k % 3), "")
	var sign := Label3D.new(); sign.text = "ROCKFALL!\nJADEITE MINE NEARBY"; sign.font_size = 52; sign.pixel_size = 0.009
	sign.modulate = Color(1.0, 0.85, 0.5); sign.outline_size = 10; sign.position = at - dir * 3.0 + Vector3(0, 3.2, 0)
	sign.rotation.y = atan2(-dir.x, -dir.z)
	add_child(sign)


## Two pockets in the plateau's back corners, each with a treat: one sealed by a cracked boulder
## (Stiffles' charge), one only reachable under a fallen log (Larry's scoot).
func _pockets() -> void:
	var y := SHELF_TOP
	# east: walls round x 8..14, z -78..-70, the way in blocked by a boulder
	rock(Vector3(7.5, y - 0.5, CANYON_Z0), Vector3(8.5, y + 5.0, -70.5))
	rock(Vector3(8.5, y - 0.5, -71.0), Vector3(9.6, y + 5.0, -70.0))
	rock(Vector3(12.6, y - 0.5, -71.0), Vector3(14.0, y + 5.0, -70.0))
	boulder = Boulder.new().build(Vector3(11.1, y, -70.5), 2.7, rock_mat, snow_mat, 2)
	add_child(boulder)
	add_child(HoneyPot.new().build(Vector3(11, y + 1.0, -75)))
	# west: the same, but the way in is under a fallen log, low to the ground
	rock(Vector3(-8.5, y - 0.5, CANYON_Z0), Vector3(-7.5, y + 5.0, -70.5))
	rock(Vector3(-9.6, y - 0.5, -71.0), Vector3(-8.5, y + 5.0, -70.0))
	rock(Vector3(-14.0, y - 0.5, -71.0), Vector3(-12.6, y + 5.0, -70.0))
	rock(Vector3(-12.6, y + LOG_GAP + 0.6, -71.0), Vector3(-9.6, y + 5.0, -70.0))   # rock over the log
	var log_ := StaticBody3D.new()
	log_.position = Vector3(-11.1, y + LOG_GAP + 0.3, -70.5)
	var lm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.3; cm.bottom_radius = 0.32; cm.height = 3.4
	cm.material = wood_mat; lm.mesh = cm; lm.rotation.z = PI * 0.5
	log_.add_child(lm)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(3.4, 0.6, 0.8); cs.shape = bs
	log_.add_child(cs)
	add_child(log_)
	Decor.drift(self, Vector3(-11.1, y + LOG_GAP + 0.65, -70.5), 3.2, snow_mat)
	add_child(HoneyPot.new().build(Vector3(-11, y + 0.6, -75)))


func _top_at(z: float) -> float:
	if z > -26: return 0.0
	if z > CLIFF_Z: return TERRACE_TOP
	if z > -150: return SHELF_TOP
	if z > -158: return 10.0
	if z > -166: return 11.5
	return SUMMIT.y


func _far_mountains() -> void:
	var rings := Mountains.new().build(Vector3(0,0,-90.0),-36.0)
	add_child(rings)
	var eastern := preload("res://scripts/eastern_vale_vista.gd").new().build()
	add_child(eastern)
	eastern.add_fold_cards(self)
	preload("res://scripts/alf_east_parallax.gd").install(self,true,[],true)
	eastern.dress_neighbor_ranges(rings)
	add_child(Volcano.new().build())                                  # and the volcano, smoking away out west
	# The bear: a great dark crag with two round ears, rising right behind the Bear's Peak: you can see where
	# you're headed from all the way down in town.
	add_child(BearCrag.new().build(Vector3(0.0, 60.0, -1010.0)))         # (scripts/bear_crag.gd)
	_add_valley_backdrop()


func _add_valley_backdrop() -> void:
	# This 900m scenery plane has no physics. The continuous Bee Cave ramp
	# passes through its elevation just beyond the skylight; leave that
	# buried crossing open instead of drawing a snow sheet through it.
	const HALF := 450.0
	const CENTER := Vector3(0., -36.5, -100.)
	const CAVE_CUT := Rect2(-188.0, -163.0, 16.0, 18.0)
	var gap := CAVE_CUT
	gap.position -= Vector2(CENTER.x, CENTER.z)
	var panels: Array[Rect2] = [
		Rect2(-HALF, -HALF, gap.position.x + HALF, HALF * 2.0),
		Rect2(gap.end.x, -HALF, HALF - gap.end.x, HALF * 2.0),
		Rect2(gap.position.x, -HALF, gap.size.x, gap.position.y + HALF),
		Rect2(gap.position.x, gap.end.y, gap.size.x, HALF - gap.end.y),
	]
	# Keep the same UVs on both sides of the second buried crossing.
	var stair := preload("res://scripts/bee_latis_path.gd").SNOW_CUT
	stair.position -= Vector2(CENTER.x,CENTER.z)
	var west: Rect2 = panels.pop_front()
	panels.append(Rect2(west.position, Vector2(stair.position.x-west.position.x, west.size.y)))
	panels.append(Rect2(stair.end.x, west.position.y, west.end.x-stair.end.x, west.size.y))
	panels.append(Rect2(stair.position.x, west.position.y, stair.size.x, stair.position.y-west.position.y))
	panels.append(Rect2(stair.position.x, stair.end.y, stair.size.x, west.end.y-stair.end.y))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(snow_mat)
	for panel in panels:
		var a := panel.position
		var b := Vector2(panel.end.x, panel.position.y)
		var c := panel.end
		var d := Vector2(panel.position.x, panel.end.y)
		# Keep the original upward winding, flat normal and continuous UVs.
		for point: Vector2 in [a,b,c,a,c,d]:
			surface.set_normal(Vector3.UP)
			surface.set_tangent(Plane(1.,0.,0.,1.))
			surface.set_uv((point+Vector2(HALF,HALF))/(HALF*2.0))
			surface.add_vertex(Vector3(point.x,0.,point.y))
	var valley := MeshInstance3D.new()
	valley.name = "ValleyBackdropFloor"
	valley.mesh = surface.commit()
	valley.position = CENTER
	add_child(valley)


func _peak(at: Vector3, h: float, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.0; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 7; cm.material = mat
	m.mesh = cm; m.position = at + Vector3(0, h * 0.5, 0)
	add_child(m)
	var cap := MeshInstance3D.new(); var sm := CylinderMesh.new()
	sm.top_radius = 0.0; sm.bottom_radius = r * 0.36; sm.height = h * 0.36; sm.radial_segments = 7; sm.material = snow_mat
	cap.mesh = sm; cap.position = at + Vector3(0, h * 0.82 + 0.3, 0)
	add_child(cap)
