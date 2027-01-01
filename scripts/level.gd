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
const ROCKS := preload("res://scripts/land/rocks.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")

const STUMP_WOOD := preload("res://scripts/world/stump_wood.gd")
var home: Node3D                     # Stiffles and Larry's (stump_home.gd)
var bridge: RopeBridge
var pillar_treat: Node3D               # (tests)
var ice: IceBlock
var summit: Summit
var boulder: Boulder
var houses: Array[Node3D] = []
var snow_ground: SnowGround
var town: Node3D                     # Lantern Town (scripts/world/lantern_place.gd)
var falls: Node3D                    # Two Falls Camp (scripts/world/falls_place.gd)
var canyon: Node3D                   # the Ice Canyon and the Chasm Settlements (scripts/world/canyon_place.gd)
var sky: SkyLanterns
var flock: Flock
var town_ext: TownExt
var terrain: Terrain
var weed: WeedField
var jui: JuiGrove
var shrine: MedusaShrine
var river: River
var farm: Node3D                     # the farm terraces (scripts/world/farm_place.gd)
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
# The Ice Canyon and the Chasm Settlements (scripts/world/canyon_place.gd): the slot through the ice runs from here to there, with the block that shuts it on the way,
const CANYON := preload("res://scripts/world/canyon_land.gd")
const CANYON_Z0 := -72.0
const ICE_Z := CANYON.GATE.z
const CANYON_Z1 := -103.0
const CHASM_Z0 := CANYON.LIP       # the chasm's near edge, where the frozen stream goes over,
const CHASM_Z1 := -133.0           # and its far one
const BRIDGE_X := -4.6             # the first of the two bridges
const PILLAR := Vector3(8.8, 0.0, -118.4)    # the rock that stands out in it (x, -, z)
const PATH_RISE := [Vector2(14.0, 2.4), Vector2(-10.8, 8.4)]   # the path up the cliff: (x, height) at each end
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


const MOBILE_STARTUP_GUARD = preload("res://scripts/mobile_startup_guard.gd")
# Both desktop's established detached build and Android's frame-yielding
# main-thread build execute the same exact ordered construction operations.
func _construction_steps(streamed:Dictionary) -> Array:
	return [
		["base paths and town extension", _build_base_paths],
		["terrain heightfield and render cells", _build_terrain.bind(streamed)],
		["Lantern Town", _build_lantern.bind(streamed)],
		["Ice Canyon and Chasm Settlements", _build_canyon.bind(streamed.get("spawn_interest",{}))],
		["Two Falls Camp", _build_falls],
		["river and grove", _build_river],
		["farm terraces", _build_farm.bind(streamed.get("spawn_interest",{}))],
		["shrine and ridge", _build_lower_approaches.bind(streamed.get("spawn_interest",{}))],
		["Jade Valley, queen cave and Honey Bog", _build_valley.bind(streamed)],
		["hollow and goat shrine", _build_hollow],
		["high mountain and towns", _build_high.bind(streamed)],
		["mansion, docks, club and mine", _build_upper_venues.bind(streamed.get("certified_mine_choice",streamed.get("review_mine_choice",streamed.get("source_qa_mine_choice",{}))),streamed.get("compiled_world_permit"),streamed.get("source_native_review_context"))],
		["gloom and honey route", _build_gloom],
		["harbor and ferries" if streamed.get("spawn_interest",{}).is_empty() else "local passenger route shell", _build_ferries.bind(streamed.get("spawn_interest",{}))],
		["stump home and boundary", _build_home],
	] + _final_detail_steps()

func build(streamed:Dictionary={}) -> MountainLevel:
	var profile=preload("res://scripts/startup_profile.gd").begin("mountain")
	for phase in _construction_steps(streamed):
		phase[1].call()
		profile.mark(phase[0])
	return self

func build_on_main(streamed:Dictionary, tree:SceneTree, status:Callable=Callable()) -> MountainLevel:
	assert(OS.get_thread_caller_id()==OS.get_main_thread_id())
	var profile=preload("res://scripts/startup_profile.gd").begin("mountain")
	for phase in _construction_steps(streamed):
		MOBILE_STARTUP_GUARD.mark("Building "+str(phase[0]))
		if status.is_valid():status.call(str(phase[0]))
		await tree.process_frame
		phase[1].call()
		profile.mark(phase[0])
	return self


func _build_base_paths() -> void:
	Passage.zones.clear()
	_materials()
	snow_ground = SnowGround.new()
	add_child(snow_ground)
	# A: Lantern Town. Its land's its own (scripts/world/lantern_land.gd), set into the old: this is only how high that is, for it to meet.
	for f in [[-18.0, -14.0, 18.0, 16.0, 0.0], [-10.0, -20.0, 10.0, -14.0, 0.8], [-10.0, -26.0, 10.0, -20.0, 1.6], [-14.0, 16.0, 14.0, 62.0, 0.0]]: floors.append(f)
	# From the terrace to Summit Camp the land's its own as well (canyon_land.gd): again, only how high it is.
	for f in [[-14.0, CLIFF_Z, 14.0, -26.0, TERRACE_TOP], [-14.0, -78.0, 14.0, CLIFF_Z, SHELF_TOP], [-3.0, -98.0, 3.0, -78.0, SHELF_TOP], [-12.0, -112.0, 12.0, -98.0, SHELF_TOP], [-12.0, -150.0, 12.0, -125.0, SHELF_TOP],
			[-12.0, -158.0, 12.0, -150.0, 10.0], [-12.0, -166.0, 12.0, -158.0, 11.5], [-12.0, -190.0, 12.0, -166.0, SUMMIT.y]]: floors.append(f)
	summit = Summit.new().build(HighMountain.PEAK)                      # the top: the Bear's Peak, way up the mountain
	add_child(summit)

	for at in [Vector3(4, 0, 2), Vector3(6, TERRACE_TOP, -36), Vector3(8, SHELF_TOP, -60),
			Vector3(6, SHELF_TOP, -104), Vector3(-6, SHELF_TOP, -140)]:
		var c := Campfire.new().build(at)
		add_child(c)
		campfires.append(c)
	for old in [[Vector3(-7.0, 0.6, 7.6), "pot:-850:600"], [Vector3(8.2, 0.6, -8.2), "pot:1200:-600"], [Vector3(3.1, 2.6, -21.4), "pot:0:-2200"]]: add_child(HoneyPot.new().build(old[0], old[1]))      # (moved with the town; the save knows them by where they used to be)
	for p in [Vector3(5.6, 0.6, 38.6), Vector3(-5.4, 0.6, 45.4)]: add_child(HoneyPot.new().build(p))            # (on Canal Street, where Chef Whiskers can get at them. The canyon has its own: canyon_place.gd)

	town_ext = TownExt.new()                                       # the valley city, the sky
	add_child(town_ext)
	town_ext.build(self)


func _build_terrain(streamed:Dictionary) -> void:
	Ridge.lay_ridge(self)                                               # Cloud Dock's plateau, up the east ridge
	terrain = Terrain.new().build(floors,streamed.get("low"))                          # the land all round: hills, cliffs, forests
	add_child(terrain)


func _build_lantern(streamed:Dictionary) -> void:
	_town(streamed.get("building_options",{}))


func _build_canyon(interest:Dictionary={}) -> void:
	canyon = preload("res://scripts/world/canyon_place.gd").new().prepare(self,interest); add_child(canyon)


func _build_falls() -> void:
	falls = preload("res://scripts/world/falls_place.gd").new().build(self); add_child(falls)


func _build_river() -> void:
	jui = JuiGrove.new().build(terrain)                                 # the jui jui bushes, round town
	add_child(jui)
	river = River.new().build(terrain)                                  # the glacier river, down past the town
	add_child(river)


func _build_farm(interest:Dictionary={}) -> void:
	farm = preload("res://scripts/world/farm_place.gd").new().prepare(self,interest)    # the farm terraces, over the river: the cow folk's
	add_child(farm)


func _build_lower_approaches(interest:Dictionary={}) -> void:
	shrine = MedusaShrine.new().build()                                 # the abandoned shrine on the hidden ravine spur
	add_child(shrine)
	add_child(preload("res://scripts/props/hidden_shrine_approach.gd").new().build(terrain))
	ridge = Ridge.new().build(self,false,interest)
	add_child(ridge)
	preload("res://scripts/spires_parallax.gd").install(self,true,[],true)


func _build_valley(streamed:Dictionary) -> void:
	valley = Valley.new().build(self,streamed.get("cave_artifact"),streamed.get("cave_host_verified",false),streamed.get("building_options",{}),streamed.get("spawn_interest",{}),streamed.get("cold_bog_qa",{}),streamed.get("cold_jade_qa",{}),streamed.get("compiled_world_permit"),streamed.get("source_native_review_context"))
	add_child(valley)


func ensure_home_lowland_arrival(at:Vector3)->void:
	if is_instance_valid(valley):valley.ensure_home_lowland_arrival(at)


func _build_hollow() -> void:
	if not is_instance_valid(valley) or not is_instance_valid(valley.cold_bog_qa):
		preload("res://scripts/after_build.gd").do(preload("res://scripts/two_spoons_station.gd").install.bind(self,terrain))
	hollow = MedusaHollow.new().build(terrain)                          # Medusa's, behind the running fall
	add_child(hollow)


func _build_high(streamed:Dictionary) -> void:
	high = HighMountain.new().build(self,streamed.get("high",{}),streamed.get("spawn_interest",{}))                                # the real mountain, on up from Summit Camp
	add_child(high)
	goat_shrine=GoatShrine.new().build(self) # secluded ruin and real bridge on native high mountain
	add_child(goat_shrine)


func _build_upper_venues(mine_choice:Dictionary={},permit:RefCounted=null,review:RefCounted=null) -> void:
	preload("res://scripts/pirate_cat_docks.gd").install(self,high)
	preload("res://scripts/boots_pants_club.gd").install(self,high)
	preload("res://scripts/scary_mansion.gd").install(self,high)
	var delayed:Node3D=null
	if not mine_choice.is_empty() and (permit!=null or review!=null or (OS.is_debug_build() and not OS.has_feature("template"))):
		mine=JadeMine.new();delayed=load("res://scripts/world/bound_mine_owner_qa.gd").new()
		if not delayed.configure(self,mine,mine_choice,permit if permit!=null else review):delayed.free();delayed=null;mine.free()
	if is_instance_valid(delayed):add_child(mine);add_child(delayed)
	else:mine=JadeMine.new().build(self);add_child(mine)


func _build_gloom() -> void:
	preload("res://scripts/route_landmarks.gd").install(self,terrain,high)
	gloom = MountGloom.new().build(self, BearWharf.SADDLE, BearWharf.LAND, true,false)                                # and out the other side, Mount Gloom
	add_child(gloom)
	if not mine.has_meta("source_qa_cold_mine"):add_child(preload("res://scripts/golden_honey_route.gd").new().build(self))


func _build_ferries(spawn_interest:Dictionary={}) -> void:
	if spawn_interest.is_empty():add_child(BearWharf.new().build(high))
	passenger_network=load("res://scripts/passenger_dolphin_network.gd").new().build(self,spawn_interest)
	add_child(passenger_network)


func _build_home() -> void:
	_rockfall()
	preload("res://scripts/after_build.gd").do(Valley.cave_layers.bind(mine))                              # (no sunshine down the mine)
	var stump := preload("res://scripts/world/stump_home.gd"); home = stump.install(self)                                          # (somebody lives behind the bog)
	for b in stump.edges() + [[Vector3(-235, -60, 105), Vector3(170, 300, 120)]]:
		wall(b[0], b[1])                                            # (the edge of the world, unseen)
	# The rope bridge to the floating harbour (world/sky_harbour.gd, ASHORE) crosses the east edge, x 155..170. Three openings follow it, as wide as it is and as high as
	# somebody jumping on it at the top of its rise; the rest of the wall stays, above, below and beside it.
	for gate in [[155.,160.,-72.2,-65.1],[160.,165.,-70.5,-63.4],[165.,170.,-68.8,-61.7]]:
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
	wall(Vector3(-190, -60, -250), Vector3(-20, 300, -235))        # (between them: Two Falls Camp, with rock all round it)
	wall(Vector3(106, -60, -250), Vector3(170, 300, -235))


# These were one late stage, "final details and paths". Keep precisely
# the same order on both desktop and Android, but give the latter's
# build_on_main loop a visible frame and crash breadcrumb between each
# original constructor. No scenery or collision is skipped or downgraded.
func _final_detail_steps() -> Array:
	return [
		["plaza details and paths", _details],
		["authored honey pots", _build_final_honey],
		["trail markets", _build_trail_markets],
		["distant mountain ranges", _build_far_ranges],
		["eastern valley scenery", _build_eastern_vista],
		["eastern outlook cards and range detail", _build_vista_cards],
		["distant volcano", _build_far_volcano],
		["Bear Peak backdrop", _build_far_bear],
		["valley backdrop floor", _add_valley_backdrop],
		["water contact setup", _build_water_contact],
		["camera collision walls", _build_camera_walls],
	]

func _build_details() -> void:
	for phase in _final_detail_steps():
		phase[1].call()

func _build_final_honey() -> void:
	load("res://scripts/finite_honey_sites.gd").install(self)

func _build_trail_markets() -> void:
	preload("res://scripts/trail_markets.gd").install(self)

func _build_water_contact() -> void:
	var open_water: Node3D=load("res://scripts/world_water_contact.gd").new()
	add_child(open_water)
	preload("res://scripts/after_build.gd").do(open_water.install.bind(self))

func _build_camera_walls() -> void:
	preload("res://scripts/camera_walls.gd").install(self)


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
	add_child(sb)
	if not arch:                                                    # (the land's own stone, cut to size)
		var place := {"snow": 0.62, "green": 0.35}; var hewn := ROCKS.one(ROCKS.hewn(size, sb.position, size.x * size.z < 90.0), place, Vector4(0.4, 0.75, 0.1, 0.35), LOWER.ORDER.stone); hewn.name = "Hewn"; sb.add_child(hewn)
		if size.y > 1.5 and size.x > 2.5 and size.z > 2.5: sb.add_child(ROCKS.fringe(size, int(a.x * 13.0 + a.z * 7.0)))
		return
	var amp := minf(1.4, minf(size.x, size.z) * 0.3)
	var crag := MeshInstance3D.new()                                # the arch is all crag: no box showing
	crag.mesh = Crag.sides(a, b, amp, 1000.0, true)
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
	add_child(Crag.arch_frost(a,b,amp))


## Solid but unseen, corner [a] to corner [b].
func wall(a: Vector3, b: Vector3) -> void:
	# (the Queen's hall is deep in the mountain, right through the old edge of the world: whatever would stand in it is left out, the rest goes round)
	var hall := Valley.QUEEN_CAVE.ROOM; var from := a.max(hall.position); var to := b.min(hall.end)
	if from.x < to.x and from.y < to.y and from.z < to.z:
		if a.y < from.y: wall(a, Vector3(b.x, from.y, b.z))
		if b.y > to.y: wall(Vector3(a.x, to.y, a.z), b)
		if a.x < from.x: wall(Vector3(a.x, from.y, a.z), Vector3(from.x, to.y, b.z))
		if b.x > to.x: wall(Vector3(to.x, from.y, a.z), Vector3(b.x, to.y, b.z))
		if a.z < from.z: wall(Vector3(from.x, from.y, a.z), Vector3(to.x, to.y, from.z))
		if b.z > to.z: wall(Vector3(from.x, from.y, to.z), Vector3(to.x, to.y, b.z))
		return
	var sb := StaticBody3D.new()
	# Traversal-only wall: keep player collision, but don't treat it like
	# visible rock in the ferry's aerial camera clearance checks.
	sb.add_to_group("invisible_traversal_wall")
	sb.position = (a + b) * 0.5
	var cs := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = b - a
	cs.shape = box
	sb.add_child(cs)
	add_child(sb)


## Lantern Town: scripts/world/lantern_place.gd.
func _town(stream_options:Dictionary={}) -> void:
	town = preload("res://scripts/world/lantern_place.gd").new().build(self,stream_options); add_child(town)
	houses.assign(town.houses()); sky = town.sky; flock = town.flock


## The little things on the plaza and at the top.
func _details() -> void:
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
	# prayer flags: over the plaza and at the top
	Decor.flags(self, Vector3(-13, 6.5, 0), Vector3(13, 6.5, 0))
	Decor.flags(self, Vector3(-13, 6.5, -8), Vector3(13, 6.5, 4))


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


func _build_far_ranges() -> void:
	var rings := Mountains.new().build(Vector3(0,0,-90.0),-36.0)
	add_child(rings)

func _build_eastern_vista() -> void:
	var eastern := preload("res://scripts/eastern_vale_vista.gd").new().build()
	add_child(eastern)

func _build_vista_cards() -> void:
	var eastern = get_node("EasternValeVista")
	var rings = get_node("Mountains")
	eastern.add_fold_cards(self)
	preload("res://scripts/alf_east_parallax.gd").install(self,true,[],true)
	eastern.dress_neighbor_ranges(rings)

func _build_far_volcano() -> void:
	add_child(Volcano.new().build())                                  # and the volcano, smoking away out west

func _build_far_bear() -> void:
	# The bear: a great dark crag with two round ears, rising right behind the Bear's Peak: you can see where
	# you're headed from all the way down in town.
	add_child(BearCrag.new().build(Vector3(0.0, 60.0, -1010.0)))         # (scripts/bear_crag.gd)

func _far_mountains() -> void:
	_build_far_ranges()
	_build_eastern_vista()
	_build_vista_cards()
	_build_far_volcano()
	_build_far_bear()
	_add_valley_backdrop()


func _add_valley_backdrop() -> void:
	# A flat sheet of snow under what's out to the west of the bee cave, where the land we have stops (you only see it from high up).
	# It used to be 900 m across, from before there was any ground down there. Since the lower slopes, everything east of here has
	# a valley floor of its own, and a sheet through it only buried that: the river, the woods and the rocks under Cloud Dock.
	const WEST := Rect2(-450.0, -550.0, 214.0, 900.0); const Y := -36.5
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(snow_mat)
	var a := WEST.position
	var c := WEST.end
	for point: Vector2 in [a, Vector2(c.x, a.y), c, a, c, Vector2(a.x, c.y)]:
		surface.set_normal(Vector3.UP)
		surface.set_tangent(Plane(1., 0., 0., 1.))
		surface.set_uv((point - a) / 900.0)
		surface.add_vertex(Vector3(point.x, 0.0, point.y))
	var valley := MeshInstance3D.new()
	valley.name = "ValleyBackdropFloor"
	valley.mesh = surface.commit()
	valley.position.y = Y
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
