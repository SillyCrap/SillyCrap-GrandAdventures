extends Node3D
class_name HoneyBog
## The honey bog, down in Jade Valley at the foot of the bee cave's cliff (docs/refs/honey_bog.jpg): honey
## seeping out of the mountain into golden pools, boardwalks on stilts with rope rails over them, little red
## houses and pavilions with lanterns, a pagoda, lily pads, reeds and bamboo. Frogs live here (folk.gd). Wade
## into the honey and it's sticky: you slow right down.

const POOLS := [Vector3(-172.0, -118.0, 9.0), Vector3(-184.0, -98.0, 7.0), Vector3(-166.0, -88.0, 9.0),
	Vector3(-180.0, -70.0, 8.0), Vector3(-163.0, -56.0, 7.0),
	Vector3(-202.4, -109.5, 11.8)]          # (x, z, radius)
const DEEP := 0.9                    # how far the pools sink below the valley floor
const SURFACE := 0.35                # the honey's surface, below the floor
# Sloped decks follow the main basins, with a wider crescent on the western rim.
const WALKS := [
	[Vector2(-159, -50), Vector2(-164, -56.8)],
	[Vector2(-154, -47), Vector2(-159, -50)],
	[Vector2(-164, -56.8), Vector2(-169, -63)],
	[Vector2(-169, -63), Vector2(-174, -66.5)],
	[Vector2(-174, -66.5), Vector2(-180, -70)],
	[Vector2(-180, -70), Vector2(-186, -73.8)],
	[Vector2(-186, -73.8), Vector2(-190, -77)],
	[Vector2(-166, -78.6), Vector2(-166, -88)],
	[Vector2(-166, -88), Vector2(-167, -97.5)],
	[Vector2(-188, -91), Vector2(-184, -98)],
	[Vector2(-184, -98), Vector2(-180, -105)],
	[Vector2(-171, -108), Vector2(-171, -114)],
	[Vector2(-171, -114), Vector2(-172, -121)],
	[Vector2(-172, -121), Vector2(-176, -127)],
	# A short actual sloped boardwalk ties the relocated village to the
	# original dry entry, crossing the coarse bank seam without a jump.
	[Vector2(-158.,-45.5),Vector2(-154.,-44.85)],
	[Vector2(-154.,-44.85),Vector2(-150.4,-44.5)],
]
const DECK_Y := {
	Vector2(-154, -47): 0.34,
	Vector2(-159, -50): 0.4,
	Vector2(-164, -56.8): 0.6,
	Vector2(-169, -63): 0.78,
	Vector2(-174, -66.5): 0.73,
	Vector2(-180, -70): 0.7,
	Vector2(-186, -73.8): 0.82,
	Vector2(-190, -77): 1.06,
	Vector2(-166, -78.6): 0.74,
	Vector2(-166, -88): 0.98,
	Vector2(-167, -97.5): 1.12,
	Vector2(-188, -91): 1.45,
	Vector2(-184, -98): 1.61,
	Vector2(-180, -105): 1.92,
	Vector2(-171, -108): 1.45,
	Vector2(-171, -114): 1.68,
	Vector2(-172, -121): 1.8,
	Vector2(-176, -127): 1.92,
	Vector2(-158.,-45.5): .17,
	Vector2(-154.,-44.85): .42,
	Vector2(-150.4,-44.5): .70,
}
const CAVE_SPINE := [Vector3(-176, 1.92, -127), Vector3(-178.7, 2.04, -131.0),
	Vector3(-181, 2.0, -134.8), Vector3(-181, 1.97, -135.65)]
const DRY_TRAILS := [
	[Vector3(-139, 0, -34), Vector3(-147.7, 1.82, -35), Vector3(-152, 1.62, -41.5), Vector3(-154, 0.34, -47)],
	[Vector3(-169, 0.78, -63), Vector3(-168, 0.85, -70), Vector3(-169, 0.9, -75), Vector3(-166, 0.74, -78.6)],
	[Vector3(-190, 1.06, -77), Vector3(-194.1, 1.23, -82), Vector3(-194.3, 1.36, -87.8), Vector3(-188, 1.45, -91)],
	[Vector3(-180, 1.92, -105), Vector3(-176, 1.75, -109), Vector3(-171, 1.45, -108)],
	[Vector3(-167, 1.12, -97.5), Vector3(-164, 1.32, -102.5), Vector3(-171, 1.45, -108)],
	[Vector3(-176, 1.92, -127), Vector3(-181, 2.18, -126.7), Vector3(-186, 2.3, -123)],
	[Vector3(-164, 1.32, -102.5), Vector3(-155, 0.95, -104), Vector3(-146, 0.54, -103), Vector3(-134, 0.24, -98), Vector3(-125, 0.02, -95), Vector3(-119, 0, -93.3)],
	CAVE_SPINE,
	[Vector3(-194.3, 1.36, -87.8), Vector3(-199.3, 2.20, -91.0), Vector3(-204.7, 3.17, -92.8), Vector3(-208.1, 3.56, -94.0)],
	# Willow village lane rises gently toward the original dry-bank entry,
	# rather than meeting the side of the boardwalk rail or coarse terrain lip.
	[Vector3(-162.2,.06,-45.4),Vector3(-158.,.17,-45.5)],
	[Vector3(-150.4,.70,-44.5),Vector3(-149.,1.18,-40.2),Vector3(-147.7,1.82,-35.)],
]
const SHORE_JOINS := [Vector2(-154, -47), Vector2(-190, -77), Vector2(-166, -78.6),
	Vector2(-167, -97.5), Vector2(-188, -91), Vector2(-180, -105), Vector2(-171, -108), Vector2(-176, -127), Vector2(-158.,-45.5), Vector2(-150.4,-44.5)]
const WALK_W := 2.12
# Keep a pair of huts at the western footpath, not one building on each pool.
const HOUSES := [Vector3(-188.6, -83.8, -1.34)]  # the other house moved to WillowBankVillage
const PAGODA := Vector2(-187.0, -119.0)

var walks: Array = []                # the boardwalk bodies (tests)
var y := 0.0
var willow_village:Node3D
var _willow_plan: GDScript

const SHORE := """
shader_type spatial;
render_mode cull_back, blend_mix;
// Local wet-film noise adapted from Wet Floor Overlay with Puddles,
// copyright (c) 2026 gennai (MIT). Full notice/source:
// docs/shader-reference-downloads/{MIT.txt,wet-floor.gdshader.txt}
instance uniform float bog_wet_apron = 0.0;
varying vec3 local_pos;
varying vec2 film_world;
void vertex() {
	local_pos = VERTEX;
	film_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
float wf_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float wf_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wf_hash(i), wf_hash(i + vec2(1.0,0.0)), f.x),
		mix(wf_hash(i + vec2(0.0,1.0)), wf_hash(i + vec2(1.0)), f.x), f.y);
}
float fn(vec2 p) {
	vec2 f = fract(p);
	vec2 k = floor(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 s = fract(sin(vec4(dot(k,vec2(123.1,39.3)), dot(k+vec2(1.0,0.0),vec2(123.1,39.3)), dot(k+vec2(0.0,1.0),vec2(123.1,39.3)), dot(k+vec2(1.0,1.0),vec2(123.1,39.3)))) * 17485.19);
	return mix(mix(s.x,s.y,f.x),mix(s.z,s.w,f.x),f.y);
}
void fragment() {
	float grain = fn(local_pos.xz * 6.0) * 0.26 + fn(local_pos.xz * 1.7) * 0.43 + fn(local_pos.xz * 0.47) * 0.31;
	float grit = fn(local_pos.xz * 10.0);
	float relief = grain * 0.62 + grit * 0.38;
	vec3 relief_p = vec3(local_pos.x, relief * 0.071, local_pos.z);
	vec3 dx = dFdx(relief_p);
	vec3 dy = dFdy(relief_p);
	vec3 bump = normalize(cross(dx, dy));
	if (bump.y < 0.0) { bump = -bump; }
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(bump, 0.0)).xyz, 0.28));
	vec3 mud = mix(vec3(0.135, 0.075, 0.027), vec3(0.260, 0.165, 0.059), grit);
	vec3 moss = vec3(0.19, 0.23, 0.068);
	vec3 honey_mud = mix(vec3(0.37,0.176,0.031), vec3(0.159,0.095,0.044), grit);
	float saturated = (1.0-smoothstep(0.23,0.70,COLOR.g))*(0.67+grain*0.33);
	ALBEDO = mix(mix(mud, moss, smoothstep(0.20,0.75,grain)),honey_mud,saturated)
		* (0.76 + grain * 0.55);
	ROUGHNESS = mix(0.29, 0.88, smoothstep(0.23, 0.72, COLOR.g + relief * 0.18));
	SPECULAR = 0.37;
	// Reuse the same surface/contact geometry and dry trail mask. Only the
	// east apron of the southern pool is wet; G describes distance from its
	// measured waterline and position.y is height relative to the basin.
	if (bog_wet_apron > 0.01) {
		float arc = smoothstep(0.882,0.974,dot(normalize(local_pos.xz),vec2(0.86,0.510294)));
		float fringe = smoothstep(0.15,0.28,COLOR.g) * (1.0-smoothstep(0.48,0.79,COLOR.g));
		float low = smoothstep(-0.31,-0.265,local_pos.y) * (1.0-smoothstep(0.08,0.43,local_pos.y));
		float contact = arc * fringe * low * COLOR.b;
		if (contact > 0.003) {
			vec2 p = film_world * 1.29 + vec2(12.7, -5.3);
			float field = wf_noise(p)*0.63 + wf_noise(p*2.03+11.7)*0.26 + wf_noise(p*4.12+23.3)*0.11;
			float film = contact * mix(0.69,1.0,smoothstep(0.34,0.66,field)) * bog_wet_apron;
			float depression = smoothstep(0.52,0.62,field) * film;
			// Darken existing sediment, don't place a separate water mesh.
			// Prefer a softened glint under the real lights, never a sky tint.
			ALBEDO *= mix(vec3(1.0),vec3(0.58,0.60,0.52),film);
			ROUGHNESS = mix(ROUGHNESS,0.35,film);
			ROUGHNESS = mix(ROUGHNESS,0.24,depression*0.76);
			SPECULAR = mix(SPECULAR,0.55,depression);
		}
	}
	ALPHA = COLOR.r * smoothstep(0.03, 0.31, grain);
}
"""
static var _shore_finish: ShaderMaterial




## Authored, asymmetric shoulders surround the original bowls and the new western crescent.
## Local tree replacement footprint. Partners can exclude alpine conifers here
## while retaining distant snowy slopes and the grove east of the wetland.
static func wetland_planting(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return ((p - Vector2(-180.0, -91.0)) / Vector2(36.0, 53.0)).length_squared() < 1.0 \
		or ((p - Vector2(-179.0, -134.5)) / Vector2(27.0, 19.0)).length_squared() < 1.0 \
		or ((p - Vector2(-151.0, -70.0)) / Vector2(19.0, 37.0)).length_squared() < 1.0


# Player-view wind FX only: the snowy streaks ease off in the low, sheltered wetland.
static func vapor_zone(at: Vector3) -> float:
	var edge := ((Vector2(at.x, at.z) - Vector2(-178.0, -91.0)) / Vector2(38.0, 53.0)).length()
	var height := at.y - Valley.Y
	# Keep the distant ground mist. Deck-height air is much clearer,
	# especially on the long sightline from the pagoda up to the seep.
	var height_mix := smoothstep(-0.16, 1.18, height)
	var channel := 1.0 - smoothstep(4.0, 13.0, absf(at.x + 173.0))
	var density := lerpf(0.87, 0.52 - 0.19 * channel, height_mix)
	return density * (1.0 - smoothstep(0.76, 1.17, edge)) * smoothstep(-1.7, -0.75, height) \
		* (1.0 - smoothstep(5.5, 11.0, height))


static func shape(x: float, z: float, h: float) -> float:
	var vy: float = Valley.Y
	var q := Vector2(x, z)
	# Hills stay inside this stretch of Jade Valley and ease back into the unedited land.
	var mask := smoothstep(-216.0, -202.0, x) * (1.0 - smoothstep(-154.0, -149.0, x))
	mask *= smoothstep(-139.0, -127.0, z) * (1.0 - smoothstep(-48.0, -40.0, z))
	if mask > 0.0001:
		var side := _shoulder(q, Vector2(-185.0, -121.5), Vector2(13.8, 12.0), 2.85)
		side = maxf(side, _shoulder(q, Vector2(-194.0, -88.0), Vector2(8.4, 16.0), 2.24))
		side = maxf(side, _shoulder(q, Vector2(-159.5, -106.0), Vector2(9.6, 13.2), 1.46))
		side = maxf(side, _shoulder(q, Vector2(-173.0, -78.5), Vector2(12.5, 9.2), 1.33))
		side = maxf(side, _shoulder(q, Vector2(-186.5, -57.0), Vector2(10.2, 11.0), 1.71))
		side = maxf(side, _shoulder(q, Vector2(-205.0, -92.0), Vector2(12.0, 11.0), 4.02))
		side = maxf(side, _shoulder(q, Vector2(-205.5, -125.8), Vector2(10.0, 13.0), 2.82))
		h = maxf(h, vy + mask * side * _dry_edge(q))
	for p in POOLS:
		var d := q.distance_to(Vector2(p.x, p.y))
		if d < p.z:
			h = minf(h, lerpf(vy - DEEP, vy, smoothstep(p.z * 0.5, p.z, d)))
	# Smooth connections can grade the dry rim, but not the original sticky part of a bowl.
	var near := _nearest_dry(q)
	var rim := _route_rim(q)
	if near.x < 5.45:
		h = lerpf(h, vy + near.y, (1.0 - smoothstep(2.65, 5.45, near.x)) * rim)
	var deck := _nearest_deck(q)
	if deck.x < 3.25:
		h = lerpf(h, minf(h, vy + deck.y - 0.05), (1.0 - smoothstep(1.18, 3.25, deck.x)) * rim)
	# Dry fans meet the deck at floor height from every side, even on the coarser collision grid.
	# Leave the sticky part of each bowl untouched.
	if rim > 0.0 and x >= -195.0 and x <= -149.0 and z >= -133.0 and z <= -42.0:
		for shore: Vector2 in SHORE_JOINS:
			var distance := q.distance_to(shore)
			if distance < 4.9:
				var weight := (1.0 - smoothstep(2.55, 4.9, distance)) * rim
				if shore == Vector2(-176, -127):
					# The cave-side bank rises, so seat this final deck in a shallow
					# cut. A raised bank would hit the hooves before they reach the end.
					h = lerpf(h, vy + float(DECK_Y[shore]) - 0.12, weight)
				else:
					h = maxf(h, lerpf(h, vy + float(DECK_Y[shore]) + 0.04, weight))
	return h


static func _shoulder(p: Vector2, center: Vector2, radius: Vector2, height: float) -> float:
	var q := (p - center) / radius
	var edge := q.length()
	var folds := 0.08 * sin(p.x * 0.43 + p.y * 0.31) + 0.061 * cos(p.y * 0.66)
	var top := 1.0 - smoothstep(0.23, 1.05, edge + folds)
	var bench := 1.0 - smoothstep(0.76, 1.33, edge + folds * 0.5)
	return height * (0.69 * top + 0.31 * bench)


static func _dry_edge(p: Vector2) -> float:
	var edge := 1.0
	for pool: Vector3 in POOLS:
		var d := p.distance_to(Vector2(pool.x, pool.y)) / pool.z
		edge = minf(edge, smoothstep(0.94, 1.30, d))
	return edge


static func _route_rim(p: Vector2) -> float:
	var mask := 1.0
	for pool: Vector3 in POOLS:
		var d := p.distance_to(Vector2(pool.x, pool.y)) / pool.z
		mask = minf(mask, smoothstep(0.85, 0.96, d))
	return mask


static func _nearest_deck(p: Vector2) -> Vector2:
	if p.x < -198.0 or p.x > -150.0 or p.y < -133.0 or p.y > -41.0:
		return Vector2(INF, 0.0)
	var nearest := Vector2(INF, 0.0)
	for walk in WALKS:
		var a: Vector2 = walk[0]
		var b: Vector2 = walk[1]
		var v := b - a
		var t := clampf((p - a).dot(v) / v.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + v * t)
		if d < nearest.x:
			nearest = Vector2(d, lerpf(float(DECK_Y[a]), float(DECK_Y[b]), t))
	return nearest


static func _nearest_dry(p: Vector2) -> Vector2:
	# Cheap corridor bounds: Valley.shape is also queried for the rest of the world.
	if p.x < -216.0 or p.x > -113.0 or p.y < -144.0 or p.y > -27.0:
		return Vector2(INF, 0.0)
	var nearest := Vector2(INF, 0.0)
	for path in DRY_TRAILS:
		for i in path.size() - 1:
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var start := Vector2(a.x, a.z)
			var end := Vector2(b.x, b.z)
			var v := end - start
			var t := clampf((p - start).dot(v) / v.length_squared(), 0.0, 1.0)
			var d := p.distance_to(start + v * t)
			if d < nearest.x:
				nearest = Vector2(d, lerpf(a.y, b.y, t))
	return nearest


static func trail_near(p: Vector2, radius := 3.4) -> bool:
	return _nearest_dry(p).x < radius


static func _deck_y(p: Vector2) -> float:
	return Valley.Y + float(DECK_Y[p])


## In the honey (wading): sticky.
static func sticky(at: Vector3) -> bool:
	var vy: float = Valley.Y
	if at.y > vy - 0.05 or at.y < vy - 3.0:
		return false
	for p in POOLS:
		if Vector2(at.x, at.z).distance_to(Vector2(p.x, p.y)) < p.z * 0.85:
			return true
	return false


func build(level) -> HoneyBog:
	name = "HoneyBog"
	y = Valley.Y
	_willow_plan=load("res://scripts/bog_willow_village.gd")
	var goop := BogAtmosphere.pool_material()
	Liquid.sea(self, func(at: Vector3) -> Array: return ["honey", y - SURFACE + 0.051] if sticky(at) else [])
	var wet_lines: Array[PackedFloat32Array] = []
	for i in POOLS.size():
		var pool: Vector3 = POOLS[i]
		var edge := _shore_profile(pool, level.terrain)
		wet_lines.append(edge)
		_amber_basin(pool, i, goop, edge)
		_marsh_shore(pool, i, level.terrain, edge)
		BogAtmosphere.add_bank_mist(self, Vector2(pool.x, pool.y), pool.z, y - SURFACE, i)
	BogAtmosphere.add_valley_fog(self, y, POOLS)
	for w in WALKS:
		_boardwalk(w[0], w[1])
	_pavilion(Vector3(-166.0, _deck_y(Vector2(-166, -88)) - 0.16, -88.0), 0.0)
	_pavilion(Vector3(-180.0, _deck_y(Vector2(-180, -70)) - 0.16, -70.0), PI * 0.5)
	_walkable_deck_surface(level)
	_deck_landings()
	_bank_ramps(level)
	# Only Jade's wetward threshold is hooked here. Cave art takes the same
	# helper with the portal owner's dry centerline after the mouth is sited.
	BogAtmosphere.dress_dry_approach(self, level.terrain, DRY_TRAILS[0],
		[2.35, 2.72, 2.45, 2.12], false)
	preload("res://scripts/bee_route_signs.gd").install(self, level.terrain, Valley.TRAIL, DRY_TRAILS[6])
	# Keep the softer wetland finish at the verges, but let the dry
	# connecting banks read from one bridge landing to the next.
	for i in [1, 2, 3, 4, 5, 8]:
		var route: Array = DRY_TRAILS[i]
		var widths := []
		for wp in route.size():
			widths.append(1.35 if wp == 0 or wp == route.size() - 1 else 1.63)
		BogAtmosphere.guide_trail(self, level.terrain, route, widths, 0.85)
	_wayfinding()
	_fog_lanterns(level.terrain)
	_geothermal_margin(level.terrain)
	_bank_hamlet(level.terrain)
	willow_village=_willow_plan.new().build(level.terrain)
	add_child(willow_village)
	var pg := Architecture.pagoda(4.65, 6)
	pg.position = Vector3(PAGODA.x, shape(PAGODA.x, PAGODA.y, y), PAGODA.y)
	add_child(pg)
	_remap_roofs(pg, "grey", _bog_tiles(false))
	_remap_roofs(pg, "green", _bog_tiles(true))
	Architecture._box(pg, Vector3(5.55, 0.34, 5.55), Vector3(0.0, 0.71, 0.0), Mats.dark_wood())
	_bank_groves()
	_western_overlook(level)
	if level != null and level.terrain != null:
		BogAtmosphere.dress_dry_approach(self, level.terrain, CAVE_SPINE, [2.0, 2.1, 2.25, 2.4], true)
	_feeder_seep(level)
	if level != null and level.terrain != null:
		preload("res://scripts/cave_honey_outflow.gd").add_to(self, level.terrain, BeeCavePassage.MOUTH, y - SURFACE + 0.051)
	_wetland_groves(level.terrain)
	_lily_pads(wet_lines)
	_bank_stones(level.terrain, wet_lines)
	var reed_heads := _reeds(level.terrain, wet_lines)
	preload("res://scripts/bog_reed_bees.gd").add_to(self, reed_heads)
	for i in 14:                                                       # bamboo round the edge, and a few cherry trees
		var k := i / 14.0
		var at := Vector3(-196.0 + (i % 2) * 1.5, y, -132.0 + k * 90.0)
		if not trail_near(Vector2(at.x, at.z)) and not _willow_plan.clear_plant(Vector2(at.x,at.z),1.1):
			at.y = shape(at.x, at.z, y)
			Kit.place(self, "bamboo", at, i * 1.3, 3.2 + (i % 3) * 0.8)
	for s in [Vector2(-160.0, -96.0), Vector2(-176.0, -110.0), Vector2(-170.0, -62.0), Vector2(-186.0, -78.0)]:
		if not trail_near(s, 2.5) and not _near_deck(s, 1.8):
			_stone_lantern(Vector3(s.x, shape(s.x, s.y, y), s.y))
	var sign := Label3D.new(); sign.text = "THE HONEY BOG"; sign.font_size = 48; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.85, 0.4); sign.outline_size = 10
	sign.position = Vector3(-150.5, y + 2.8, -60.0); sign.rotation.y = PI * 0.5
	add_child(sign)
	return self




## Houses borrow the older fishing platforms' timber logic: raise the living
## floor on sills, open one side to the path, and throw a wide roof over it.
func _bank_hamlet(terrain: Terrain) -> void:
	var hamlet := Node3D.new()
	hamlet.name = "WillowBankHamlet"
	add_child(hamlet)
	var stone := Mats.snowy(Mats.stone_texture(),0.61,0.08,Color("#8c8974"),false,0.95,0.53)
	var wood := _wetland_timber()
	var reed := _wetland_weave(false)
	for i in HOUSES.size():
		var mark: Vector3=HOUSES[i]
		var width := 4.6 if i==0 else 3.7
		var depth := 3.40 if i==0 else 4.55
		var right:=Vector3.RIGHT.rotated(Vector3.UP,mark.z)
		var front:=Vector3.BACK.rotated(Vector3.UP,mark.z)
		var origin:=Vector3(mark.x,0,mark.y)
		var high:=terrain.ground_y(mark.x,mark.y)
		for x: float in [-1.0,1.0]:
			for z: float in [-1.0,1.0]:
				var sample:=origin+right*x*width*0.51+front*z*depth*0.51
				high=maxf(high,terrain.ground_y(sample.x,sample.z))
		var house:=Node3D.new()
		house.name="WaxWeighHouse" if i==0 else "WillowBankHouse"
		house.position=origin+Vector3.UP*(high+(0.27 if i==0 else 0.15))
		house.rotation.y=mark.z
		hamlet.add_child(house)
		var frame:=_wetland_run()
		var screen:=_wetland_run()
		var feet:=_wetland_run()
		var porch:=depth*0.5+0.84
		var back:float=-depth*0.5+0.12
		var knee:=1.22 if i==0 else 1.62
		var sill:=0.30
		var eave:=2.78 if i==0 else 2.57
		var front_legs:=porch-0.23
		# Visible end grain at the split-and-sistered sills; footing locations
		# are sampled on the real bank, not at the building's center height.
		for sign_:float in [-1.0,1.0]:
			var x:=sign_*width*0.43
			for z:float in [front_legs,back+0.10]:
				var mark3:=house.position+right*x+front*z
				var below:=terrain.ground_y(mark3.x,mark3.z)-house.position.y
				_wetland_pad(feet,Vector3(x,below+0.06,z),sign_*0.24+z*0.20)
				_wetland_beam(frame,Vector3(x,below+0.22,z),Vector3(x,eave+0.08,z),0.17)
				_wetland_beam(frame,Vector3(x,below+0.43,z),
					Vector3(x-sign_*0.54,0.25,z),0.10)
				_wetland_beam(frame,Vector3(x,eave-0.52,z),
					Vector3(x,eave,z+(-0.51 if z>0 else 0.51)),0.10)
			_wetland_beam(frame,Vector3(x,eave,back),Vector3(x,eave,front_legs),0.20)
			_wetland_block(screen,Vector3(0.068,knee-sill,depth*0.67),
				Vector3(x,(knee+sill)*0.5,back+depth*0.34))
			# Side panels stop below the eaves. A paired timber mullion and
			# actual air through the open bays read distinctly from a solid facade.
			_wetland_beam(frame,Vector3(x,knee,back),Vector3(x,knee,back+depth*0.67),0.09)
			_wetland_beam(frame,Vector3(x,sill,back+depth*0.40),Vector3(x,eave,back+depth*0.40),0.12)
		_wetland_block(frame,Vector3(width+0.18,0.20,porch-back+0.08),
			Vector3(0,sill-0.10,(porch+back)*0.5))
		_wetland_block(frame,Vector3(width+0.32,0.17,0.21),Vector3(0,eave,front_legs))
		_wetland_block(frame,Vector3(width+0.24,0.21,0.24),Vector3(0,0.12,porch-0.33))
		_wetland_block(screen,Vector3(width-0.39,eave-sill-0.28,0.07),Vector3(0,(eave+sill)*0.5,back))
		_wetland_block(frame,Vector3(width-0.30,0.14,0.12),Vector3(0,eave-0.19,back+0.02))
		if i==0:
			# Open wax-weigh counter, not a residential front door.
			_wetland_block(screen,Vector3(1.43,0.80,0.065),Vector3(-0.99,0.80,0.15))
			_wetland_block(frame,Vector3(1.61,0.16,0.44),Vector3(-0.99,1.23,0.16))
			_wetland_block(screen,Vector3(1.32,1.56,0.065),Vector3(0.99,1.15,back+0.31))
		else:
			# The bank cottage keeps privacy with reed shutters on one bay.
			# The next bay opens out along the narrow raised porch.
			_wetland_block(screen,Vector3(1.41,1.35,0.065),Vector3(0.63,1.06,0.63),Basis(Vector3.UP,-0.09))
			_wetland_beam(frame,Vector3(1.44,0.33,0.66),Vector3(1.44,1.98,0.66),0.09)
		if i==1:
			# Keep the high maintenance veranda closed at the downhill edge.
			# The lower workshop is the public porch; this is a private stilt house.
			var rail_z:=porch-0.10
			_wetland_beam(frame,Vector3(-width*0.46,1.12,rail_z),Vector3(width*0.46,1.12,rail_z),0.095)
			for x:float in [-0.41,-0.21,0.0,0.21,0.41]:
				_wetland_beam(frame,Vector3(width*x,sill,rail_z),Vector3(width*x,1.10,rail_z),0.074)
		_wetland_batch(house,frame,wood,"BracedTimber")
		_wetland_batch(house,screen,reed,"OpenReedPanels")
		_wetland_batch(house,feet,stone,"BankStoneFeet")
		var roof:=_wetland_roof(width+1.20,depth+1.78,1.23 if i==0 else 1.06,0.29 if i==0 else 0.14)
		roof.position=Vector3(0,eave+0.16,0.24)
		house.add_child(roof)
		# The contiguous landing is walkable; retain a rear bulk shape and
		# smaller side shapes rather than masking the whole open floor.
		_hamlet_porch_surface(house,Vector3(0,sill+0.89,back),Vector3(width,1.78,0.13))
		for x:float in [-1.0,1.0]:
			_hamlet_porch_surface(house,Vector3(x*width*0.43,(knee+sill)*0.5,back+depth*0.34),
				Vector3(0.13,knee-sill,depth*0.67))
		if i==0:
			_dry_bank_ramp(house,terrain,width,porch,back,sill)
			# Original asset-pack tub: a wet-tool wash basin in the open bay.
			Kit.place(house,"wash_tub",Vector3(1.19,sill,0.20),0.24,0.50,"")
			house.add_child(load("res://scripts/bog_wax_workshop.gd").new().build())
		else:
			# No route marker or speculative lower stair through the steep bank.
			_hamlet_porch_surface(house,Vector3(0,sill-0.04,(porch+back)*0.5),
				Vector3(width+0.18,0.08,porch-back+0.08))
			_hamlet_porch_surface(house,Vector3(0,0.72,porch-0.10),Vector3(width,0.84,0.09))
		add_child(HangingLantern.new().build(house.position+right*(width*0.28)+front*front_legs+Vector3.UP*(eave-0.35),0.30,false))


## The workshop's public porch is tied into the low bank by a smooth
## surface. Keep the porch and ramp limits exactly welded at their seam.
func _dry_bank_ramp(house: Node3D,terrain: Terrain,width: float,front: float,back: float,sill: float) -> void:
	var half_w:float=(width+0.18)*0.5
	var a:=Vector3(0,sill,front+0.04)
	var b:=Vector3(0,0,front+2.08)
	var toe:=house.transform*b
	b.y=terrain.ground_y(toe.x,toe.z)-house.position.y-0.025
	var run:=b-a
	var along:=run.normalized()
	var cross:=Vector3.UP.cross(along).normalized()
	var up:=along.cross(cross).normalized()
	var basis:=Basis(cross,up,along)
	var walkway:=Node3D.new()
	walkway.name="DryBankRamp0"
	walkway.transform=Transform3D(basis,(a+b)*0.5)
	house.add_child(walkway)
	var clear_width:=1.35
	var floor_faces:Array[Vector3]=[]
	var xs:=[-half_w,-clear_width*0.5,clear_width*0.5,half_w]
	for j in xs.size()-1:
		_deck_quad(floor_faces,Vector3(xs[j],sill,back-0.04),Vector3(xs[j+1],sill,back-0.04),
			Vector3(xs[j],sill,front+0.04),Vector3(xs[j+1],sill,front+0.04))
	var edge:=cross*(clear_width*0.5)
	_deck_quad(floor_faces,a-edge,a+edge,b-edge,b+edge)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(PackedVector3Array(floor_faces))
	var ground:=StaticBody3D.new()
	ground.name="OpenDeckFloor"
	var collision:=CollisionShape3D.new()
	collision.shape=shape
	ground.add_child(collision)
	house.add_child(ground)
	var timber:=_wetland_run()
	var count:=ceili(run.length()/0.30)
	for k in count:
		var z:=lerpf(-run.length()*0.5,run.length()*0.5,(k+0.5)/count)
		_wetland_block(timber,Vector3(clear_width+0.06*sin(k*3.16),0.13,run.length()/count-0.012),
			Vector3(0,-0.065,z))
	for x:float in [-0.5,0.5]:
		_wetland_beam(timber,Vector3(x,-0.17,-run.length()*0.51),Vector3(x,-0.17,run.length()*0.51),0.11)
	_wetland_batch(walkway,timber,_wetland_timber(),"RampPlanksAndStringers")


func _hamlet_porch_surface(host: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "PorchFooting"
	body.position = at
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape_node.shape = box
	body.add_child(shape_node)
	host.add_child(body)


static var _wetland_unit: BoxMesh
static var _wetland_rock: CylinderMesh
static var _wetland_finishes: Dictionary = {}


## Single indexed mesh per finish instead of a draw for each leg, rail or shutter.
static func _wetland_run() -> SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _wetland_block(st: SurfaceTool,size: Vector3,at: Vector3,basis: Basis=Basis.IDENTITY) -> void:
	if _wetland_unit==null:
		_wetland_unit=BoxMesh.new()
		_wetland_unit.size=Vector3.ONE
	st.append_from(_wetland_unit,0,Transform3D(basis.scaled_local(size),at))


static func _wetland_pad(st: SurfaceTool, at: Vector3, turn: float) -> void:
	if _wetland_rock==null:
		_wetland_rock=CylinderMesh.new()
		_wetland_rock.radial_segments=6
		_wetland_rock.rings=0
		_wetland_rock.top_radius=0.25
		_wetland_rock.bottom_radius=0.43
		_wetland_rock.height=0.43
	var basis:=Basis(Vector3.UP,turn).scaled_local(Vector3(1.0+0.12*sin(turn*18.0),1.0,0.86))
	st.append_from(_wetland_rock,0,Transform3D(basis,at))


static func _wetland_beam(st: SurfaceTool,a: Vector3,b: Vector3,width: float) -> void:
	var v:=b-a
	_wetland_block(st,Vector3(width,v.length(),width),(a+b)*0.5,Basis(Quaternion(Vector3.UP,v.normalized())))


static func _wetland_batch(host: Node3D,st: SurfaceTool,mat: Material,label: String) -> void:
	st.set_material(mat)
	var body:=MeshInstance3D.new()
	body.name=label
	body.mesh=st.commit()
	host.add_child(body)


static func _wetland_timber() -> Material:
	if not _wetland_finishes.has("timber"):
		var wood:=StandardMaterial3D.new()
		wood.albedo_color=Color("#b39570")
		wood.albedo_texture=Mats.wood_texture()
		wood.uv1_triplanar=true
		wood.uv1_scale=Vector3.ONE*0.72
		wood.roughness=0.87
		_wetland_finishes["timber"]=wood
	return _wetland_finishes["timber"]


## Bake the reed pattern once at startup. Shaders need only a mipmapped
## color sample (no displacement, transparency, or lighting per stalk).
static func _wetland_weave(roof: bool) -> Material:
	if not _wetland_finishes.has(roof):
		var img:=Image.create(96,96,false,Image.FORMAT_RGB8)
		for iy in 96:
			for ix in 96:
				var column:=floori(ix/3.0)
				var row:=floori(iy/12.0)
				var strand:=0.86+0.13*sin(column*2.139)+0.10*cos(column*0.49+row*1.72)
				strand+=0.062*sin(float(ix)*2.31+cos(float(iy)*0.137+column*1.6)*0.88)
				var reed:=Color("#af955e").lerp(Color("#675032"),0.12) if roof else Color("#aaa477").lerp(Color("#675032"),0.10)
				if roof:
					strand*=0.79+0.21*smoothstep(0.0,2.4,float(iy%12))
				else:
					strand*=0.77 if (ix+floori(iy/6.0))%3==0 else 1.03
					strand*=0.78 if iy%6==0 else 1.0
				img.set_pixel(ix,iy,reed*strand)
		img.generate_mipmaps()
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(img)
		mat.roughness=0.96
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if not roof: mat.uv1_scale=Vector3(2.05,1.45,1)
		_wetland_finishes[roof]=mat
	return _wetland_finishes[roof]


## Long, low thatch ridges with a ridge offset so the weather side can carry
## a deeper porch. Three broad stepped bands echo hand-laid bundles.
static func _wetland_roof(width: float,depth: float,rise: float,crest: float) -> Node3D:
	const U:=12
	const V:=10
	var host:=Node3D.new()
	host.name="DeepReedRoof"
	var st:=_wetland_run()
	for side:float in [-1.0,1.0]:
		var start:=(0 if side<0 else (U+1)*(V+1))
		for j in V+1:
			var v:=float(j)/V
			for i in U+1:
				var u:=float(i)/U
				var x:=(u-0.5)*width*(1.0-0.19*v)
				var curl:=0.38*pow(absf(u*2.0-1.0),3.6)*(1.0-v)
				var ridge:=0.16*absf(u*2.0-1.0)
				var bundle:=0.043*(1.0-v)*sin(j*1.89+i*0.37)
				var y0:=rise*pow(v,1.32)+curl+ridge*v+bundle
				var z:=lerpf(side*depth*0.5,crest,v)
				st.set_uv(Vector2(u*width*0.42,v*depth*0.38))
				st.add_vertex(Vector3(x,y0,z))
		for j in V:
			for i in U:
				var k:=start+j*(U+1)+i
				var r:=k+U+1
				var inds:=[k,r,k+1,k+1,r,r+1] if side>0 else [k,k+1,r,k+1,r+1,r]
				for key in inds: st.add_index(key)
	st.generate_normals()
	_wetland_batch(host,st,_wetland_weave(true),"ReedBundleSurface")
	var timber:=_wetland_run()
	var high:=rise+0.025
	_wetland_beam(timber,Vector3(-width*0.415,high+0.16,crest),Vector3(0,high,crest),0.12)
	_wetland_beam(timber,Vector3(0,high,crest),Vector3(width*0.415,high+0.16,crest),0.12)
	for side:float in [-1.0,1.0]:
		var z:=side*depth*0.498
		for j in 6:
			var lo:float=float(j)/6.0
			var hi:float=float(j+1)/6.0
			_wetland_beam(timber,
				Vector3((lo-0.5)*width,0.38*pow(absf(lo*2.0-1.0),3.6)-0.046,z),
				Vector3((hi-0.5)*width,0.38*pow(absf(hi*2.0-1.0),3.6)-0.046,z),0.115)
		for x:float in [-width*0.30,width*0.30]:
			# At each end, the visible timber angle follows the reed pitch.
			_wetland_beam(timber,Vector3(x,-0.015,z*0.81),
				Vector3(x,rise*0.45,lerpf(z,crest,0.54)),0.14)
			_wetland_beam(timber,Vector3(x,rise*0.45,lerpf(z,crest,0.54)),
				Vector3(x,rise+0.10,crest),0.14)

	_wetland_batch(host,timber,_wetland_timber(),"SplitRidgeAndEaves")
	return host


## Sloped box decks share their authored top elevations. Visual boards stay flush with the floor.
func _boardwalk(a: Vector2, b: Vector2) -> void:
	var pa := Vector3(a.x, _deck_y(a), a.y)
	var pb := Vector3(b.x, _deck_y(b), b.y)
	var ab := pb - pa
	var span := ab.length()
	var right := ab / span
	var across := right.cross(Vector3.UP).normalized()
	var up := across.cross(right).normalized()
	var body := StaticBody3D.new()
	body.name = "BogRamp"
	body.position = (pa + pb) * 0.5 - up * 0.16
	body.basis = Basis(right, up, across)
	var deck := MeshInstance3D.new()
	var wood := BoxMesh.new()
	wood.size = Vector3(span, 0.12, WALK_W)
	wood.material = Mats.wood()
	deck.mesh = wood
	deck.position.y = 0.086
	body.add_child(deck)
	var trestle := _wetland_run()
	_walk_details(body, span, trestle)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(span + 0.06, 0.30, WALK_W)
	cs.shape = box
	cs.position.y = 0.01
	cs.disabled = true  # visual boards use the continuous authored floor strip
	body.add_child(cs)
	# Each run is culled independently. The posts, braces and piers share
	# one timber surface. Sagged rope and lashings share one painted surface.
	var cord := preload("res://scripts/visual/painted_mesh.gd").new()
	var n := maxi(1, int(span / 2.1))
	var reach := span * 0.76
	for side: float in [-1.0, 1.0]:
		var previous := Vector3.ZERO
		for i in n + 1:
			var x := (float(i) / n - 0.5) * reach
			var at := Vector3(x, 0.84, side * 1.02)
			_wetland_block(trestle, Vector3(0.127, 0.93, 0.13), at - Vector3.UP * 0.31)
			cord.box(at + Vector3.UP * 0.145, Vector3(0.154,0.043,0.154), Color("#a47543"))
			for h in [-0.052,0.0,0.052]:
				cord.box(at + Vector3.UP * h, Vector3(0.152,0.04,0.154), Color("#b58a53"))
			if i > 0:
				var last := previous
				for j in range(1,5):
					var f := j * 0.25
					var point := previous.lerp(at, f) - Vector3.UP * (0.32 * f * (1.0-f))
					cord.beam(last,point,0.058,0.058,Color("#93683e"))
					last = point
			previous = at
		# Only the rope between the end posts is solid. Keep the gaps at
		# the bank ramps, bends and crossing shelters open for entry.
		var guard := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(reach+.12, .86, .13)
		guard.name = "RopeLeft" if side < 0. else "RopeRight"
		guard.shape = rail_box
		guard.position = Vector3(0.,.55,side * 1.02)
		body.add_child(guard)
	# Long piers support raised sections down to the basin land rather than hanging in the air.
	for u in [0.26, 0.72]:
		var here := pa.lerp(pb, u)
		for side: float in [-1.0, 1.0]:
			var post := here + across * side * 0.72
			var ground := shape(post.x, post.z, y)
			var drop := maxf(0.32, post.y - ground + 0.20)
			var foot := body.transform.affine_inverse() * (post - Vector3.UP * (drop * 0.5))
			_wetland_block(trestle, Vector3(0.21, drop, 0.23), foot, body.basis.inverse())
	_wetland_batch(body, trestle, Mats.dark_wood(), "TimberTrestle")
	cord.install(body, "SisalAndBindings")
	add_child(body)
	walks.append(body)


func _walkable_deck_surface(level) -> void:
	var links := {}
	for run in WALKS:
		for i in 2:
			var a: Vector2 = run[i]
			var b: Vector2 = run[1 - i]
			var row: Array = links.get(a, [])
			row.append(b)
			links[a] = row
	var touched := {}
	var faces: Array[Vector3] = []
	for first: Vector2 in links:
		if links[first].size() != 1 or touched.has(first):
			continue
		var run: Array[Vector3] = []
		var next := first
		while not touched.has(next):
			touched[next] = true
			run.append(Vector3(next.x, _deck_y(next), next.y))
			var advance := false
			for adj: Vector2 in links[next]:
				if not touched.has(adj):
					next = adj
					advance = true
					break
			if not advance:
				break
		if run.size() >= 2:
			_extend_deck_to_shore(run, true, level)
			_extend_deck_to_shore(run, false, level)
			_deck_strip(run, faces)
	if faces.is_empty():
		return
	var surface := StaticBody3D.new()
	surface.name = "BogDeckJointContinuous"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(PackedVector3Array(faces))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	surface.add_child(collider)
	add_child(surface)


func _extend_deck_to_shore(run: Array[Vector3], first: bool, level) -> void:
	var end: Vector3 = run.front() if first else run.back()
	var end_xz := Vector2(end.x, end.z)
	var best := Vector2.INF
	var length := INF
	for path in DRY_TRAILS:
		for i in path.size():
			var a: Vector3 = path[i]
			if not Vector2(a.x, a.z).is_equal_approx(end_xz):
				continue
			for j in [i - 1, i + 1]:
				if j < 0 or j >= path.size():
					continue
				var b: Vector3 = path[j]
				var toward := Vector2(b.x, b.z) - end_xz
				if toward.length_squared() > 0.00001 and toward.length() < length:
					length = toward.length()
					best = toward.normalized()
	if best == Vector2.INF:
		return
	var tap := end_xz + best * minf(length * 0.82, 4.0)
	var bank_height := shape(tap.x, tap.y, y)
	if level != null and level.terrain != null:
		bank_height = level.terrain.ground_y(tap.x, tap.y)
	var tip := Vector3(tap.x, minf(end.y, bank_height) - 0.105, tap.y)
	if first:
		run.push_front(tip)
	else:
		run.push_back(tip)


func _deck_strip(run: Array[Vector3], faces: Array[Vector3]) -> void:
	var stations: Array[Vector3] = []
	for i in run.size() - 1:
		var a := run[i]
		var b := run[i + 1]
		stations.append(a)
		var dist := Vector2(a.x - b.x, a.z - b.z).length()
		if dist <= 3.35:
			continue
		if is_equal_approx(_pavilion_margin(a), 0.0):
			for edge: float in [2.35, 3.1]:
				stations.append(a.lerp(b, edge / dist))
		elif is_equal_approx(_pavilion_margin(b), 0.0):
			for edge: float in [3.1, 2.35]:
				stations.append(b.lerp(a, edge / dist))
	stations.append(run.back())
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in stations.size():
		var p := stations[i]
		var prev := stations[maxi(0, i - 1)]
		var following := stations[mini(i + 1, stations.size() - 1)]
		var along := following - prev
		along.y = 0.0
		var half_width := lerpf(2.35, WALK_W * 0.52, smoothstep(2.35, 3.10, _pavilion_margin(p)))
		var across := Vector3(-along.z, 0, along.x).normalized() * half_width
		left.append(p - across)
		right.append(p + across)
	for i in stations.size() - 1:
		_deck_quad(faces, left[i], right[i], left[i + 1], right[i + 1])


func _pavilion_margin(p: Vector3) -> float:
	var at := Vector2(p.x, p.z)
	return minf(at.distance_to(Vector2(-166, -88)), at.distance_to(Vector2(-180, -70)))


func _deck_quad(faces: Array[Vector3], a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([a, b, c, b, d, c])


func _deck_landings() -> void:
	var joints := {}
	for span in WALKS:
		for p in span:
			joints[p] = int(joints.get(p, 0)) + 1
	for p in joints:
		# The pavilion decks already provide a broad and level junction.
		if p == Vector2(-166, -88) or p == Vector2(-180, -70):
			continue
		var end := int(joints[p]) == 1
		var size := 2.70 if int(joints[p]) > 2 or end else 2.41
		var at := Vector3(p.x, _deck_y(p), p.y)
		var landing := StaticBody3D.new()
		landing.name = "BogShoreLanding" if end else "BogDeckJoint"
		landing.position = at - Vector3.UP * 0.16
		var cs := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(size, 0.30, size)
		cs.shape = block
		cs.position.y = 0.01
		cs.disabled = true
		landing.add_child(cs)
		# Dark joints beneath individual boards. Match the direction of
		# the adjoining span instead of laying a square snowy slab over it.
		var direction := Vector2.ZERO
		for span in WALKS:
			if p == span[0] or p == span[1]:
				var v: Vector2 = (span[1]-span[0]).normalized()
				direction += v if direction.dot(v) >= 0.0 else -v
		landing.rotation.y = -direction.angle()
		var joints_wood := _wetland_run()
		var deck_wood := _wetland_run()
		_wetland_block(joints_wood,Vector3(size,0.105,size),Vector3(0,0.079,0))
		for d: float in [-1.0, 1.0]:
			_wetland_block(joints_wood,Vector3(0.25,0.28,size+0.06),Vector3(d*(size*0.5-0.19),-0.10,0))
		for i in 8:
			_wetland_block(deck_wood,Vector3(size/8.0-0.018,0.052,size),Vector3((i-3.5)*size/8.0,0.147,0))
		_wetland_batch(landing,joints_wood,Mats.dark_wood(),"LandingJoists")
		_wetland_batch(landing,deck_wood,_wetland_timber(),"LandingBoards")
		add_child(landing)


## A short stone ramp joins each deck end to the actual sampled land, removing grid seam lips.
func _bank_ramps(level) -> void:
	var degree := {}
	for walk in WALKS:
		for p in walk:
			degree[p] = int(degree.get(p, 0)) + 1
	for route in DRY_TRAILS:
		for i in route.size():
			var a: Vector3 = route[i]
			var at := Vector2(a.x, a.z)
			if int(degree.get(at, 0)) != 1:
				continue
			for n in [i - 1, i + 1]:
				if n < 0 or n >= route.size():
					continue
				var b: Vector3 = route[n]
				var ray := Vector2(b.x, b.z) - at
				var dist := minf(3.25, ray.length() * 0.62)
				var near := at + ray.normalized() * dist
				var yy := shape(near.x, near.y, y)
				if level != null and level.terrain != null:
					yy = level.terrain.ground_y(near.x, near.y)
				var low := Vector3(near.x, yy + 0.018, near.y)
				var high := Vector3(at.x, _deck_y(at) - 0.025, at.y)
				var length := low.distance_to(high)
				var along := (low - high) / length
				var across := along.cross(Vector3.UP).normalized()
				var up := across.cross(along).normalized()
				var ramp := StaticBody3D.new()
				ramp.name = "BogBankRamp"
				ramp.basis = Basis(along, up, across)
				ramp.position = (high + low) * 0.5 - up * 0.11
				var hit := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(length + 0.12, 0.22, WALK_W)
				hit.shape = box
				hit.disabled = true
				ramp.add_child(hit)
				_slate_landing(ramp, box.size.x, box.size.z, at.x + at.y)
				add_child(ramp)


# One mesh per former white slab, with uneven fitted slate bands and dry
# feathered termini. Kept on the same old ramp origin; no collision edits.
static var _wet_slate: StandardMaterial3D


func _slate_landing(parent: Node3D, length: float, width: float, seed_: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(3, ceili(length / 0.48))
	var dx := length / rows
	for i in rows:
		var left := width * (-0.47 + sin(seed_ + i * 1.84) * 0.051)
		var right := width * (0.47 + cos(seed_ + i * 1.17) * 0.037)
		var seam := sin(seed_ + i * 2.19) * 0.39
		var x := -length * 0.5 + dx * i
		var skew := cos(seed_ + i * 3.17) * 0.063
		var top := 0.104 + sin(seed_ + i * 3.07) * 0.012
		for j in 2:
			var za := left if j == 0 else seam + 0.022
			var zb := seam - 0.022 if j == 0 else right
			var a := Vector3(x + 0.018, top, za)
			var b := Vector3(x + dx - 0.014, top, za + skew)
			var c := Vector3(x + dx - 0.016, top, zb)
			var d := Vector3(x + 0.019, top, zb - skew)
			_slate_quad(st, a, b, c, d)
			_slate_quad(st, d, c, c + Vector3.DOWN * 0.13, d + Vector3.DOWN * 0.13)
			_slate_quad(st, b, a, a + Vector3.DOWN * 0.13, b + Vector3.DOWN * 0.13)
			_slate_quad(st, a, d, d + Vector3.DOWN * 0.13, a + Vector3.DOWN * 0.13)
	st.generate_normals()
	var stone := MeshInstance3D.new()
	stone.name = "WetSlateTail"
	stone.mesh = st.commit()
	if _wet_slate == null:
		_wet_slate = StandardMaterial3D.new()
		_wet_slate.albedo_color = Color(0.42, 0.43, 0.34)
		_wet_slate.albedo_texture = Mats.stone_texture()
		_wet_slate.roughness = 0.84
		_wet_slate.uv1_scale = Vector3(1.8, 1.8, 1.8)
	stone.material_override = _wet_slate
	parent.add_child(stone)


static func _slate_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		st.set_uv(Vector2(p.x, p.z + p.y * 0.43))
		st.add_vertex(p)


## A small dry promontory above the expanded amber bend; the pavilion sits beside the path, not across it.
func _western_overlook(level) -> void:
	var spot := Vector3(-208.1, y, -94.0)
	if level != null and level.terrain != null:
		spot.y = level.terrain.ground_y(spot.x, spot.z)
	var view := Node3D.new()
	view.name = "AmberCrescentOverlook"
	view.position = spot
	add_child(view)
	for offset: Vector3 in [Vector3(-1.14, 0, -0.78), Vector3(1.02, 0, -0.78), Vector3(-1.14, 0, 0.78), Vector3(1.02, 0, 0.78)]:
		Architecture._pillar(view, offset, 2.24, 0.10, Mats.lacquer())
	var roof := Architecture.roof(2.70, 2.05, 0.89, 0.63, 0.48, _bog_tiles(true))
	roof.position.y = 2.21
	view.add_child(roof)
	view.add_child(HangingLantern.new().build(Vector3(-0.97, 2.07, -0.52), 0.31, false))


func _wayfinding() -> void:
	for row in [[Vector2(-171.5, -62.3), "HONEY PAVILIONS"],
		[Vector2(-199.5, -92.5), "WESTERN OVERLOOK"]]:
		var p: Vector2 = row[0]
		var yy := shape(p.x, p.y, y)
		var at := Vector3(p.x, yy, p.y)
		Architecture._box(self, Vector3(0.13, 1.75, 0.13), at + Vector3.UP * 0.87, Mats.dark_wood())
		var label := Label3D.new()
		label.text = row[1]
		label.font_size = 42
		label.outline_size = 9
		label.pixel_size = 0.0047
		label.modulate = Color(0.96, 0.80, 0.43)
		label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		label.position = at + Vector3.UP * 1.60
		add_child(label)


# Put lights at the decisions, not in the middle of the pools. Ghosted
# halos tell you where to walk; short-range actual lights show the decking.
func _fog_lanterns(terrain) -> void:
	var markers := [
		[Vector2(-155.5, -47.9), -1.03], [Vector2(-165.0, -62.6), 0.9],
		[Vector2(-173.5, -68.1), -0.9], [Vector2(-187.3, -75.2), 0.4],
		[Vector2(-193.2, -87.6), 0.6], [Vector2(-177.8, -103.8), -1.0],
		[Vector2(-164.4, -79.0), -0.9], [Vector2(-164.5, -95.9), -1.15],
		[Vector2(-163.6, -104.2), -1.8], [Vector2(-169.5, -111.0), -0.85],
		[Vector2(-173.4, -122.1), 1.15], [Vector2(-179.65, -128.2), 0.18],
		[Vector2(-199.0, -93.0), 0.2], [Vector2(-207.0, -94.4), -0.9],
		[Vector2(-153.0, -103.4), 0.3]]
	for i in markers.size():
		var p: Vector2 = markers[i][0]
		var at := Vector3(p.x, terrain.ground_y(p.x,p.y) - 0.06, p.y)
		var post := Node3D.new()
		post.name = "BogGuideLantern_%02d" % i
		post.position = at
		post.rotation.y = markers[i][1]
		add_child(post)
		Architecture._pillar(post, Vector3.ZERO, 2.04, 0.082, Mats.dark_wood())
		Architecture._box(post,Vector3(0.59,0.075,0.075),Vector3(0.20,1.97,0),Mats.dark_wood())
		var hook := Vector3(0.45, 1.93, 0)
		var lantern := HangingLantern.new().build(hook, 0.19, true)
		lantern.lamp.omni_range = 5.5 if i not in [10,11] else 6.7
		lantern.lamp.omni_attenuation = 1.18
		post.add_child(lantern)
		BogAtmosphere.add_beacon(lantern.body, Vector3(0,-0.49,0), 2.34, float(i) * 1.63)


# Spring mouths mark a geothermal feeder in the west valley, not molten lava
# in the wetland. Keep them decorative and off the navigable paths.
func _geothermal_margin(terrain) -> void:
	var basalt := StandardMaterial3D.new()
	basalt.albedo_color = Color(0.23,0.205,0.184)
	basalt.albedo_texture = Mats.stone_texture()
	basalt.roughness = 0.77
	var mineral := StandardMaterial3D.new()
	mineral.albedo_color = Color(0.58,0.47,0.28)
	mineral.albedo_texture = Mats.stone_texture()
	mineral.roughness = 0.65
	var rock := SphereMesh.new()
	rock.radius = 0.50; rock.height = 0.68
	rock.radial_segments = 7; rock.rings = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 50712
	var vents := [Vector3(-129.4,-33.5,2.05), Vector3(-147.6,-40.1,2.0),
		Vector3(-159.1,-50.2,2.75), Vector3(-153.0,-96.4,2.35), Vector3(-200.0,-125.1,2.8)]
	for i in vents.size():
		var mark: Vector3 = vents[i]
		var p := Vector2(mark.x,mark.y)
		var floor_y: float = terrain.ground_y(p.x,p.y)
		if floor_y < y-0.13 or floor_y > y+5.6 or trail_near(p,2.0):
			continue
		var root := Node3D.new()
		root.name = "GeothermalSpring_%02d" % i
		root.position = Vector3(p.x,floor_y,p.y)
		add_child(root)
		for j in 13:
			var a := float(j)*2.399 + float(i)
			var range_ := rng.randf_range(0.31,1.36)
			var off := Vector2(cos(a)*range_,sin(a)*range_*0.57)
			var world := p + off
			var hy: float = terrain.ground_y(world.x,world.y)
			var slab := MeshInstance3D.new()
			slab.mesh = rock
			slab.material_override = mineral if j % 5 == 0 else basalt
			slab.rotation = Vector3(rng.randf_range(-0.32,0.34),a,rng.randf_range(-0.32,0.34))
			slab.scale = Vector3(rng.randf_range(0.32,0.76),rng.randf_range(0.17,0.55),rng.randf_range(0.32,0.62))
			slab.position = Vector3(off.x,hy-floor_y+0.03,off.y)
			root.add_child(slab)
		BogAtmosphere.add_steam(root,Vector3(0,0.08,0),mark.z,2.31*i+5.2,0.95)
		BogAtmosphere.add_steam(root,Vector3(0.39,0.16,-0.13),mark.z*1.28,3.52*i-1.3,0.79)
	_ash_overhead()


# Distant Gloom ash crosses above the Bog from the northwest. Small grey flecks
# drift horizontally, visually distinct from white falling snow and rising vapor.
func _ash_overhead() -> void:
	var ash := CPUParticles3D.new()
	ash.name = "HighMountGloomAsh"
	ash.position = Vector3(-190.0,y+8.35,-106.0)
	ash.amount = 165
	ash.lifetime = 10.0
	ash.preprocess = 9.0
	ash.randomness = 0.39
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(27.0,1.55,25.0)
	ash.direction = Vector3(0.78,0.012,0.62)
	ash.spread = 11.0
	ash.gravity = Vector3(0,-0.018,0)
	ash.initial_velocity_min = 2.2
	ash.initial_velocity_max = 4.3
	ash.scale_amount_min = 0.28
	ash.scale_amount_max = 1.00
	var card := QuadMesh.new()
	card.size = Vector2(0.34,0.15)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = WindFx.puff_texture()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	card.material = mat
	ash.mesh = card
	var life := Gradient.new()
	life.set_color(0,Color(0.28,0.265,0.24,0))
	life.add_point(0.21,Color(0.21,0.203,0.197,0.92))
	life.add_point(0.72,Color(0.32,0.302,0.288,0.74))
	life.set_color(life.get_point_count()-1,Color(0.51,0.47,0.43,0))
	ash.color_ramp = life
	add_child(ash)


## The two crossing pavilions have a swept jade cap and red brackets.
## The stilt houses on the bank keep their smaller woven reed roofs.
func _pavilion(at: Vector3, yaw: float) -> void:
	_pavilion_island(at,yaw)
	var shelter:=Node3D.new()
	shelter.name="ReedCrossingShelter"
	shelter.position=at
	shelter.rotation.y=yaw
	add_child(shelter)
	var timbers:=_wetland_run()
	var reed:=_wetland_run()
	_wetland_block(timbers,Vector3(5.0,0.14,5.0),Vector3(0,0.10,0))
	for x:float in [-2.05,2.05]:
		_wetland_beam(timbers,Vector3(x,3.02,-2.05),Vector3(x,3.02,2.05),0.17)
		for z:float in [-2.05,2.05]:
			_wetland_beam(timbers,Vector3(x,0.12,z),Vector3(x,3.12,z),0.17)
			_wetland_beam(timbers,Vector3(x,2.37,z),Vector3(x,3.02,z-signf(z)*0.80),0.11)
			_wetland_beam(timbers,Vector3(x,2.37,z),Vector3(x-signf(x)*0.78,3.02,z),0.11)
	for z:float in [-2.05,2.05]:
		_wetland_beam(timbers,Vector3(-2.05,3.02,z),Vector3(2.05,3.02,z),0.18)
	# The off-axis outer screens are above head clearance and off the route.
	for x:float in [-1.1,1.06]:
		var z:=signf(x)*2.02
		_wetland_block(reed,Vector3(1.36,0.47,0.08),Vector3(x,2.76,z))
		_wetland_beam(timbers,Vector3(x-0.7,2.53,z),Vector3(x+0.7,2.53,z),0.075)
	_wetland_batch(shelter,timbers,_wetland_timber(),"BargeFrame")
	_wetland_batch(shelter,reed,_wetland_weave(false),"WindbreakMats")
	var roof := Architecture.roof(4.55,4.18,1.39,0.96,0.57,_bog_tiles(false))
	roof.position.y = 3.12
	shelter.add_child(roof)
	var trim := preload("res://scripts/visual/painted_mesh.gd").new()
	var red := Color("#a13124")
	var gold := Color("#e2a047")
	# Short stacked brackets sit on the four existing posts. Gold hip
	# rolls follow the same concave profile as Architecture.roof.
	for x: float in [-1.0,1.0]:
		for z: float in [-1.0,1.0]:
			var post := Vector3(x*2.05,0,z*2.05)
			trim.box(post+Vector3.UP*1.49,Vector3(0.19,2.64,0.19),red)
			trim.box(post+Vector3.UP*0.41,Vector3(0.23,0.10,0.23),gold)
			for k in 3:
				var span := 0.46+k*0.21
				var size := Vector3(span,0.11,0.30) if k%2 == 0 else Vector3(0.30,0.11,span)
				trim.box(post+Vector3.UP*(2.81+0.106*k),size,red if k != 1 else gold)
			var last := Vector3(3.235*x,3.69,3.05*z)
			for k in range(1,8):
				var t := float(k)/7.0
				var y0 := 3.12+1.39*pow(t,1.8)+0.57*(1.0-t)*(1.0-t)
				var peak := Vector3(x*lerpf(3.235,0.80875,t),y0,z*3.05*(1.0-t))
				trim.beam(last,peak,0.092,0.089,gold)
				last = peak
		trim.box(Vector3(0,2.99,x*2.05),Vector3(4.63,0.21,0.21),red)
		trim.box(Vector3(x*2.05,2.99,0),Vector3(0.21,0.21,4.63),red)
	trim.install(shelter,"VermilionBrackets")
	for c in [Vector3(1.55,2.90,2.05),Vector3(-1.55,2.90,-2.05)]:
		shelter.add_child(HangingLantern.new().build(c,0.34,false))


func _pavilion_island(at: Vector3, yaw: float) -> void:
	# An irregular rocky pier entirely below the existing deck and its collision.
	var floor_y := shape(at.x, at.z, y)
	var shell := CylinderMesh.new()
	shell.radial_segments = 9
	shell.top_radius = 2.16
	shell.bottom_radius = 2.79
	shell.height = maxf(0.30, at.y - floor_y + 0.18)
	shell.material = Mats.snowy(Mats.stone_texture(), 0.42, 0.13, Color(0.59, 0.58, 0.39), false, 0.93, 0.75)
	var core := MeshInstance3D.new()
	core.mesh = shell
	core.position = at - Vector3.UP * (shell.height * 0.51)
	core.scale.z = 0.74
	core.rotation.y = yaw
	add_child(core)
	var ledge := CylinderMesh.new()
	ledge.radial_segments = 9
	ledge.top_radius = 2.32
	ledge.bottom_radius = 2.21
	ledge.height = 0.21
	ledge.material = Mats.dark_wood()
	var edge := MeshInstance3D.new()
	edge.mesh = ledge
	edge.position = at - Vector3.UP * 0.15
	edge.scale.z = 0.79
	edge.rotation.y = yaw
	add_child(edge)


func _feeder_seep(level) -> void:
	# Sediment-stained, paper-thin wet trails connect the deep pools visually.
	# These are deliberately darker and duller than the traversably sticky honey.
	const COURSES := [
		[Vector2(-174, -116), Vector2(-178, -112), Vector2(-178.8, -108), Vector2(-181.5, -104), Vector2(-184, -99)],
		[Vector2(-182, -98), Vector2(-178, -94), Vector2(-175, -89), Vector2(-174, -83), Vector2(-177, -77), Vector2(-180, -71)],
		[Vector2(-166, -88), Vector2(-164, -82), Vector2(-160, -78), Vector2(-162, -72), Vector2(-161, -66), Vector2(-163, -57)]
	]
	var finish := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, blend_mix;
#include "res://shaders/world_honey_optics.gdshaderinc"
varying vec2 bank;
void vertex() { bank = VERTEX.xz; }
void fragment() {
	float mottled = 0.52 + 0.27 * sin(bank.x * 0.51 + sin(bank.y * 0.28)) + 0.18 * sin(bank.y * 0.63 - bank.x * 0.21);
	float creep = honey_fold(bank*.71,TIME*.34);
	float fres = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),2.6);
	ALBEDO = honey_body(.37+.54*mottled,fres*.23)*vec3(.70,.67,.57);
	ROUGHNESS = mix(.65,.28,creep*COLOR.r);
	SPECULAR = .39+.14*fres;
	EMISSION = honey_cream_light(fres*creep*.057)*COLOR.r;
	ALPHA = COLOR.r*clamp(mottled+.16,.0,.81);
}
"""
	finish.shader = sh
	for k in COURSES.size():
		var path: Array = COURSES[k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var row := 0
		for j in path.size() - 1:
			var a: Vector2 = path[j]
			var b: Vector2 = path[j + 1]
			var along_in: Vector2 = b - (path[j - 1] as Vector2) if j > 0 else b - a
			var along_out: Vector2 = (path[j + 2] as Vector2) - a if j + 2 < path.size() else b - a
			var n0 := Vector2(-along_in.y, along_in.x).normalized()
			var n1 := Vector2(-along_out.y, along_out.x).normalized()
			var divisions := maxi(2, ceili(a.distance_to(b) * 1.45))
			for i in divisions + 1:
				if j > 0 and i == 0:
					continue
				var t := float(i) / divisions
				var normal := n0.lerp(n1, t).normalized()
				var width := 1.15 + 1.15 * absf(sin(row * 0.31 + k * 0.6)) + 0.37 * sin(row * 0.44)
				for v: float in [-1.0, -0.60, 0.0, 0.61, 1.0]:
					var p := a.lerp(b, t) + normal * v * width
					var yy := shape(p.x, p.y, y)
					if level != null and level.terrain != null:
						yy = level.terrain.ground_y(p.x, p.y)
					st.set_color(Color((1.0 - pow(absf(v), 2.5)) * 0.82, 0, 0))
					st.add_vertex(Vector3(p.x, yy + 0.072, p.y))
				row += 1
		for u in row - 1:
			for j in 4:
				var a := u * 5 + j
				st.add_index(a)
				st.add_index(a + 1)
				st.add_index(a + 5)
				st.add_index(a + 1)
				st.add_index(a + 6)
				st.add_index(a + 5)
		st.generate_normals()
		var mesh := MeshInstance3D.new()
		mesh.name = "ThinAmberSeep"
		mesh.mesh = st.commit()
		mesh.material_override = finish
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)


func _wetland_groves(terrain) -> void:
	# Wet forest at the edges, clear silhouettes between pagoda and cave.
	for spec: Vector3 in [
		Vector3(-173.9, -56.4, 5.6), Vector3(-160.5,-67.5,5.1),
		Vector3(-189, -112, 6.5), Vector3(-155, -91.5, 5.8), Vector3(-190, -61.5, 5.1),
		Vector3(-207, -117, 6.8), Vector3(-191, -130, 5.9), Vector3(-171, -137, 4.9),
		Vector3(-151, -75, 5.7), Vector3(-172, -50, 4.5), Vector3(-196, -101, 5.3),
		Vector3(-153, -112, 6.3), Vector3(-154, -64, 4.8), Vector3(-162, -127, 6.2)]:
		var p := Vector2(spec.x, spec.y)
		if trail_near(p, 2.95) or _near_deck(p, 2.83) or (_willow_plan and _willow_plan.clear_plant(p,2.0)):
			continue
		var ground_y: float = terrain.ground_y(p.x, p.y)
		if ground_y > y - 0.34 and ground_y < y + 4.4:
			_willow(p, spec.z, int(-p.x * 19.0 - p.y * 31.0), terrain)
	var rng := RandomNumberGenerator.new()
	rng.seed = 414907
	var bamboo: Array = []
	var sprouts: Array = []
	var sedge: Array = []
	# Clumps on the inner shore and on the way to the mouth: never a uniform ring.
	for cluster: Vector3 in [
		Vector3(-153, -57, 1.0), Vector3(-174, -51, 0.8), Vector3(-182, -59, 1.0),
		Vector3(-188, -68, 0.8), Vector3(-159, -78, 0.8), Vector3(-178, -81, 0.82),
		Vector3(-195, -86, 0.95), Vector3(-194, -96, 1.05), Vector3(-153, -93, 1.1),
		Vector3(-199, -99, 0.9), Vector3(-211, -110, 0.83), Vector3(-207, -120, 0.65),
		Vector3(-158, -112, 1.0), Vector3(-166, -125, 0.84), Vector3(-170, -132, 0.61),
		Vector3(-187, -132, 0.92), Vector3(-195, -121, 1.0), Vector3(-161, -136, 0.80)]:
		var c := Vector2(cluster.x, cluster.y)
		for k in 11:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * (2.2 if k < 5 else 3.65)
			var p := c + Vector2(cos(a), sin(a)) * r
			if trail_near(p, 1.55) or _near_deck(p, 1.72) or (_willow_plan and _willow_plan.clear_plant(p,1.1)):
				continue
			var gy: float = terrain.ground_y(p.x, p.y)
			if absf(gy - y) > 4.4:
				continue
			var o := Vector3(p.x, gy - 0.06, p.y)
			if k < 5 and gy > y - 0.39:
				var h := cluster.z * rng.randf_range(2.1, 4.30)
				var lean := Basis(Vector3(cos(a), 0.0, sin(a)), rng.randf_range(-0.16, 0.13))
				bamboo.append(Transform3D(lean * Basis.from_scale(Vector3(1.0, h, 1.0)), o + lean.y * (h * 0.5)))
				for j in 3:
					var b := a + j * 2.21
					var partial := rng.randf_range(0.74, 1.25)
					var shift := Vector3(cos(b), 0.0, sin(b))
					var tip := o + lean.y * h * (0.57 + j * 0.13) + shift * 0.21
					sprouts.append(Transform3D(Basis(Vector3.UP, -b) * Basis.from_scale(Vector3.ONE * partial), tip))
			else:
				var spread := rng.randf_range(0.46, 1.02)
				sedge.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(spread, spread * 1.21, spread)), o))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.052
	stem.height = 1.0
	stem.radial_segments = 5
	stem.rings = 0
	stem.cap_bottom = false
	stem.material = _wetland_leaf(Color(0.29, 0.42, 0.16))
	_multi(stem, bamboo, "MarshBambooStems")
	_multi(_leaf_fan(false), sprouts, "BambooLeafSprays")
	_multi(_leaf_fan(true), sedge, "SedgeAndReedLeaves")


static func _wetland_leaf(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	return m


static func _leaf_fan(sedge: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (6 if sedge else 7):
		var a := i * 2.40 if sedge else -0.82 + i * 0.27
		var along := Vector3(cos(a), 0.0, sin(a))
		var across := along.cross(Vector3.UP)
		var height := (0.46 + sin(i * 2.38) * 0.17) if sedge else (0.14 + sin(i * 1.94) * 0.105)
		var length := (0.45 + 0.12 * cos(i * 1.74)) if sedge else (0.67 + 0.24 * sin(i * 1.40))
		var base := along * 0.016
		var mid := along * length * 0.49 + Vector3.UP * height
		var tip := along * length + Vector3.UP * height * (0.79 if sedge else 0.52)
		var w := ((0.035 if sedge else 0.067) + 0.012 * sin(i * 0.69)) * across
		for p: Vector3 in [base, mid - w, mid + w, mid - w, tip, mid + w]:
			var shade := 0.72 + float(i % 4) * 0.075
			st.set_color(Color(shade * 1.02, shade, shade * 0.86))
			st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _wetland_leaf(Color(0.56, 0.69, 0.28) if sedge else Color(0.48, 0.65, 0.24)))
	return mesh


# Reusable geometry for the hanging branchlets. Leaf blades are folded in 3D
# rather than cut out of a rounded clump, with a tiny vein normal in the shader.
const WILLOW_LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying float hanging;
void vertex() {
	float phase = dot(MODEL_MATRIX[3].xz, vec2(0.14,0.17));
	hanging = clamp(-VERTEX.y / 1.20,0.0,1.0);
	float flex = hanging * hanging;
	float drift = sin(TIME*0.71 + phase) * 0.69 + sin(TIME*0.36 + phase*1.9) * 0.31;
	VERTEX.x += drift * flex * 0.17;
	VERTEX.z += cos(TIME*0.56 + phase*1.16) * flex * 0.082;
	VERTEX.y += sin(TIME*1.01 + phase + hanging*1.7) * flex * 0.022;
}
void fragment() {
	float midrib = 1.0-smoothstep(0.028,0.086,abs(UV.x-0.5));
	float veins = pow(max(0.0,cos(UV.y*40.0-abs(UV.x-0.5)*12.0)), 8.0);
	float blade = 0.5+0.5*cos(UV.y*21.0 + UV.x*11.0);
	NORMAL_MAP = vec3(0.5 + sign(UV.x-0.5)*midrib*0.09,0.5+veins*0.043,1.0);
	NORMAL_MAP_DEPTH = 0.42;
	ALBEDO = COLOR.rgb * (0.81 + 0.20*blade + 0.09*midrib + 0.048*veins);
	ROUGHNESS = 0.68 + 0.17*blade;
	SPECULAR = 0.24;
	BACKLIGHT = COLOR.rgb * vec3(0.25,0.22,0.10);
}
"""

static var _willow_spray: ArrayMesh


static func _willow_branchlets() -> ArrayMesh:
	if _willow_spray != null:
		return _willow_spray
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 65791
	for stem in 4:
		var az := stem * 2.36
		var radial := Vector3(cos(az), 0.0, sin(az))
		var len := rng.randf_range(0.94, 1.34)
		var tint_wood := Color(0.23,0.16,0.070)
		# Two narrow, tapered ribbons join each hanging branchlet to the crown.
		# They use the same deformation as each attached blade at that height.
		for segment in 3:
			var lo := float(segment) / 3.0
			var hi := float(segment+1) / 3.0
			var first := radial * (0.08 + 0.22 * lo) + Vector3.DOWN * lo * len
			var next := radial * (0.08 + 0.22 * hi) + Vector3.DOWN * hi * len
			for side: Vector3 in [radial, Vector3.UP.cross(radial)]:
				var a0 := side * lerpf(0.016,0.003,lo)
				var a1 := side * lerpf(0.016,0.003,hi)
				var strip := [first-a0, first+a0, next+a1, first-a0, next+a1, next-a1]
				var uv_strip := [Vector2(0,lo),Vector2(1,lo),Vector2(1,hi),Vector2(0,lo),Vector2(1,hi),Vector2(0,hi)]
				for v in strip.size():
					st.set_smooth_group(-1)
					st.set_uv(uv_strip[v])
					st.set_color(tint_wood)
					st.add_vertex(strip[v])
		for leaf in 13:
			var t := (leaf + 0.4) / 13.0
			var tip_at := radial * (0.08 + 0.22 * t) + Vector3.DOWN * t * len
			var a := az + leaf * 2.17
			var length := rng.randf_range(0.19,0.32) * lerpf(1.0,0.67,t)
			var direction := Vector3(cos(a), -rng.randf_range(0.45,0.95), sin(a)).normalized()
			var leaf_side := Vector3.UP.cross(direction).normalized()
			var fold := direction.cross(leaf_side).normalized() * length * 0.060
			var tint := Color(0.20,0.33,0.090).lerp(Color(0.53,0.62,0.24),rng.randf_range(0.12,0.95))
			var heel := tip_at
			var left := heel + direction*length*0.40 - leaf_side*length*0.20
			var right := heel + direction*length*0.41 + leaf_side*length*0.19
			var point := heel + direction*length
			# The crease runs from heel to point. Lower both edges instead of
			# splitting each half of every small blade around a fifth vertex.
			var verts := [heel,left-fold,point, heel,point,right-fold]
			var uv := [Vector2(0.5,0),Vector2(0,0.41),Vector2(0.5,1),
				Vector2(0.5,0),Vector2(0.5,1),Vector2(1,0.41)]
			for k in verts.size():
				st.set_smooth_group(-1)
				st.set_uv(uv[k])
				st.set_color(tint.lerp(Color(0.60,0.66,0.28),uv[k].y*0.30))
				st.add_vertex(verts[k])
	st.generate_normals()
	st.generate_tangents()
	_willow_spray = st.commit()
	var shader := Shader.new()
	shader.code = WILLOW_LEAF_SHADER
	var finish := ShaderMaterial.new()
	finish.shader = shader
	_willow_spray.surface_set_material(0, finish)
	return _willow_spray


func _willow(p: Vector2, tall: float, seed_value: int, terrain) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = seed_value
	var origin := Vector3(p.x, terrain.ground_y(p.x, p.y) - 0.18, p.y)
	var root := Node3D.new()
	root.name = "MarshWillow_%d" % seed_value
	root.position = origin
	add_child(root)
	var bark := Mats.fiber_finish(false)
	# One branching silhouette per tree, including the roots on the shore.
	# Keep each tree independently culled and keep the moving leaves separate.
	var limbs := SurfaceTool.new()
	limbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := CylinderMesh.new()
	stem.radial_segments = 8
	stem.rings = 0
	stem.top_radius = 0.58
	stem.bottom_radius = 1.0
	stem.height = 1.0
	var elbow := Vector3(0.23,tall*0.29,-0.17)
	var fork := Vector3(0,tall*0.54,0)
	_limb(limbs,stem,Vector3.DOWN*0.09,elbow,0.38)
	_limb(limbs,stem,elbow-Vector3.UP*0.13,fork,0.245)
	for k in 5:
		var radial := Vector3(cos(k*2.44),0,sin(k*2.44))
		var foot := origin + radial*1.16
		foot.y = terrain.ground_y(foot.x,foot.z)-0.08
		_limb(limbs,stem,Vector3.UP*0.54,foot-origin,0.205)
	var sprays: Array = []
	for i in 6:
		var a := TAU * i / 6.0 + rand.randf_range(-0.25, 0.25)
		var dy := rand.randf_range(-0.12, 0.13)
		var start := Vector3(0, tall * 0.51, 0)
		var end := Vector3(cos(a) * tall * 0.35, tall * (0.82 + dy), sin(a) * tall * 0.31)
		var bend := start.lerp(end,0.60)-Vector3.UP*0.20
		_limb(limbs,stem,start,bend,0.177)
		_limb(limbs,stem,bend-Vector3.UP*0.045,end,0.113)
		# Compact angular leaf layers soften branch junctions, without sphere caps.
		for j in 3:
			var along := 0.96-float(j)*0.19
			var top := start.lerp(end,along) + Vector3.UP*rand.randf_range(0.31,0.64)
			var heading := Basis(Vector3.UP,a+j*2.05).rotated(Vector3.FORWARD,(j-1.0)*0.18)
			sprays.append(Transform3D(heading * Basis.from_scale(Vector3(1.32,0.66,1.17)),origin+top))
		for j in 9:
			var sideways := Vector3(-sin(a),0.0,cos(a)) * rand.randf_range(-1.04,1.04)
			var crown_at := start.lerp(end,rand.randf_range(0.42,1.20)) + sideways
			crown_at.y += rand.randf_range(-0.34,0.24)
			var reach := rand.randf_range(0.70,1.09)
			var droop := rand.randf_range(1.10,1.98) * minf(tall / 5.2,1.16)
			var heading := Basis(Vector3.UP,a+rand.randf_range(-PI,PI))
			sprays.append(Transform3D(heading * Basis.from_scale(Vector3(reach,droop,reach)),origin+crown_at))
	_wetland_batch(root,limbs,bark,"WillowStemAndBoughs")
	_multi(_willow_branchlets(), sprays, "WillowHangingLeafSprays")


static func _limb(st: SurfaceTool, mesh: Mesh, a: Vector3, b: Vector3, radius: float) -> void:
	var turn := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	var size := Vector3(radius,a.distance_to(b),radius)
	st.append_from(mesh,0,Transform3D(turn.scaled_local(size),a.lerp(b,0.5)))


static func _bog_tiles(gold: bool) -> Material:
	var tint := Color(0.81, 0.54, 0.21) if gold else Color(0.21, 0.33, 0.32)
	var painted := Mats.painted("tiles")
	if painted:
		return Mats.snowy(painted, 0.68, 0.17, Color(tint.r / 0.55, tint.g / 0.55, tint.b / 0.55), true, 0.55, 0.85)
	return Mats.snowy(Mats.tile_texture(tint), 1.33, 0.22, Color.WHITE, true, 0.57, 0.82)


static func _remap_roofs(root: Node3D, key: String, finish: Material) -> void:
	var original := Mats.roof(key)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.material_override == original:
			m.material_override = finish


func _walk_details(body: Node3D, span: float, trestle: SurfaceTool) -> void:
	# Seams, cross beams and braced trestles are visual; the walk keeps its single smooth collider.
	var board := BoxMesh.new()
	board.size = Vector3.ONE
	board.material = Mats.snowy(Mats.wood_texture(), 1.08, 0.12, Color(0.87, 0.72, 0.47), false, 0.87, 0.73)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = board
	batch.instance_count = int(ceil(span / 0.36))
	var step := span / batch.instance_count
	for i in batch.instance_count:
		var z := 0.025 * sin(i * 2.151)
		var x := -span * 0.5 + (i + 0.5) * step
		var sx := Basis.from_scale(Vector3(step - 0.035, 0.046, WALK_W - 0.028 + absf(z)))
		batch.set_instance_transform(i, Transform3D(sx, Vector3(x, 0.137 + 0.006 * cos(i * 1.52), z)))
		batch.set_instance_color(i, Color.WHITE.lerp(Color(0.57, 0.43, 0.30), 0.30 + 0.24 * sin(i * 2.32)))
	var beam := MultiMeshInstance3D.new()
	beam.multimesh = batch
	body.add_child(beam)
	var legs := maxi(2, int(span / 4.6))
	for i in legs:
		var x := -span * 0.43 + (span * 0.86) * i / float(legs - 1)
		_wetland_block(trestle, Vector3(0.29, 0.18, WALK_W + 0.34), Vector3(x, -0.15, 0.0))
		for side in [-1.0, 1.0]:
			_wetland_block(trestle, Vector3(0.19, 0.95, 0.19), Vector3(x, -0.49, side * 0.66))
			_wetland_block(trestle, Vector3(0.13, 0.82, 0.14), Vector3(x, -0.42, side * 0.40), Basis(Vector3.RIGHT, -side * 0.73))


const SHORE_SAMPLES := 64


## The pool and its wet fringe use the same intersection with the real ground.
## Find the first dry rise from the center, including the actual uneven bowl rim.
func _shore_profile(pool: Vector3, terrain) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var surface := y - SURFACE + 0.051
	for j in SHORE_SAMPLES:
		var a := TAU * j / SHORE_SAMPLES
		var ray := Vector2(cos(a), sin(a))
		var start := Vector2(pool.x, pool.y)
		var low := 0.0
		var high := pool.z * 1.03
		for k in range(1,17):
			var distance := pool.z * 1.03 * k / 16.0
			var p := start + ray * distance
			if terrain.ground_y(p.x,p.y) >= surface:
				high = distance
				break
			low = distance
		for k in 6:
			var distance := (high + low) * 0.5
			var p := start + ray * distance
			if terrain.ground_y(p.x,p.y) >= surface:
				high = distance
			else:
				low = distance
		result.append((high+low)*0.5)
	return result


func _amber_basin(pool: Vector3, key: int, tex: ShaderMaterial, shore: PackedFloat32Array) -> void:
	const RINGS := 14
	const SIDES := SHORE_SAMPLES
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		var radius := float(ring) / RINGS
		for j in SIDES:
			var a := float(j) / SIDES * TAU
			var distance := (shore[j] + 0.62) * radius
			var xz := Vector2(cos(a), sin(a)) * distance
			var body := clampf(1.0 - radius + sin(xz.x * 0.67 + xz.y * 0.31) * 0.12, 0.0, 1.0)
			var wet_edge := smoothstep(shore[j] - 1.10, shore[j] + 0.05, distance)
			st.set_color(Color(body, radius, wet_edge))
			st.add_vertex(Vector3(xz.x, -0.013 * wet_edge, xz.y))
	for ring in RINGS:
		for j in SIDES:
			var n := (j + 1) % SIDES
			var a := ring * SIDES + j
			var b := (ring + 1) * SIDES + j
			var c := (ring + 1) * SIDES + n
			var d := ring * SIDES + n
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			if ring > 0:
				st.add_index(a)
				st.add_index(c)
				st.add_index(d)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "AmberBasin" + str(key + 1)
	m.mesh = st.commit()
	m.position = Vector3(pool.x, y - SURFACE + 0.051, pool.y)
	m.material_override = tex
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("seed", float(key) * 3.1)
	add_child(m)


func _marsh_shore(pool: Vector3, key: int, terrain, shore: PackedFloat32Array) -> void:
	if _shore_finish == null:
		var sh := Shader.new()
		sh.code = SHORE
		_shore_finish = ShaderMaterial.new()
		_shore_finish.shader = sh
	const SIDES := SHORE_SAMPLES
	const RINGS := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		var t := float(ring) / RINGS
		for j in SIDES:
			var a := TAU * j / SIDES
			var scallop := 0.37 * sin(a*5.0+key*2.13) + 0.23 * cos(a*9.0-key*1.46)
			var r := shore[j] + lerpf(-0.57, 1.77 + scallop, t)
			var off := Vector2(cos(a), sin(a)) * r
			var h: float = terrain.ground_y(pool.x + off.x, pool.y + off.y)
			var fade := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.38, 0.99, t))
			var upland := 1.0 - smoothstep(y+0.05,y+0.75,h)
			var track := 0.32 if trail_near(Vector2(pool.x,pool.y)+off,1.25) else 1.0
			st.set_color(Color(fade * upland * track, t, 1.0 if track > 0.9 else 0.0))
			st.add_vertex(Vector3(off.x, h - y + 0.038, off.y))
	for ring in RINGS:
		for j in SIDES:
			var n := (j + 1) % SIDES
			var a := ring * SIDES + j
			var b := (ring + 1) * SIDES + j
			var c := (ring + 1) * SIDES + n
			var d := ring * SIDES + n
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(a)
			st.add_index(c)
			st.add_index(d)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "MarshShore" + str(key + 1)
	mi.mesh = st.commit()
	mi.material_override = _shore_finish
	mi.set_instance_shader_parameter("bog_wet_apron",1.0 if key == 0 else 0.0)
	mi.position = Vector3(pool.x, y, pool.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func _near_deck(p: Vector2, radius: float) -> bool:
	for seg in WALKS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var dir := b - a
		if p.distance_to(a + dir * clampf((p - a).dot(dir) / dir.length_squared(), 0.0, 1.0)) < radius:
			return true
	return false


func _bank_groves() -> void:
	# A few clustered banks and rocky bamboo fingers interrupt the long flat shores.
	for patch in [[Vector2(-181, -111), 2.8], [Vector2(-169, -100), 3.1], [Vector2(-175, -80), 2.2],
			[Vector2(-190, -60), 2.65], [Vector2(-157, -62), 2.30], [Vector2(-171, -127), 2.05]]:
		var p: Vector2 = patch[0]
		if trail_near(p) or _near_deck(p, 2.3) or (_willow_plan and _willow_plan.clear_plant(p,2.0)):
			continue
		var yy := shape(p.x, p.y, y)
		Kit.place(self, "rocks_a", Vector3(p.x, yy - 0.24, p.y), p.x * 0.17, patch[1])
		Kit.place(self, "bamboo", Vector3(p.x - 0.54, yy - 0.10, p.y + 0.36), p.y * 0.19, patch[1] + 0.38)


static func dress_cave_flanks(parent: Node3D, at: Vector3) -> void:
	# Frame the existing tunnel in warm wax without changing the trigger or playable bounds.
	var cliff := Terrain.material()
	for i in 9:
		var a := PI * float(i) / 8.0
		var piece := MeshInstance3D.new()
		var rock := SphereMesh.new()
		rock.radius = 1.0
		rock.height = 2.0
		rock.radial_segments = 9
		rock.rings = 6
		rock.material = cliff
		piece.mesh = rock
		piece.position = at + Vector3(cos(a) * 3.06, 1.23 + sin(a) * 3.62, 2.52 + 0.29 * sin(i * 1.71))
		piece.scale = Vector3(0.75 + 0.19 * cos(i * 1.31), 1.03 + 0.24 * sin(i * 1.75), 0.68)
		piece.rotation.z = (PI * 0.5 - a) * 0.40
		parent.add_child(piece)
	for side: float in [-1.0, 1.0]:
		var flank := Node3D.new()
		flank.position = at + Vector3(side * 3.95, 0.0, 2.32)
		parent.add_child(flank)
		Architecture._box(flank, Vector3(0.82, 0.24, 0.76), Vector3(0.0, 0.12, 0.0), Mats.stone())
		Architecture._pillar(flank, Vector3(0, 0.24, 0), 2.94, 0.13, Mats.dark_wood())
		Architecture._box(flank, Vector3(0.79, 0.17, 0.16), Vector3(-side * 0.26, 3.12, 0.0), Mats.dark_wood())
		flank.add_child(HangingLantern.new().build(Vector3(-side * 0.65, 3.12, 0.13), 0.34, false))
	for j in 7:
		var side := -1.0 if j < 3 else 1.0
		var x := side * (2.47 + (j % 4) * 0.37)
		var length := 1.00 + (j % 3) * 0.33
		var strand := MeshInstance3D.new()
		var wax := CylinderMesh.new()
		wax.top_radius = 0.16 + 0.032 * (j % 3)
		wax.bottom_radius = 0.11
		wax.height = length
		wax.radial_segments = 9
		wax.rings = 10
		strand.mesh = wax
		strand.position = at + Vector3(x, 4.20 - length * 0.42 + (j % 2) * 0.14, 3.34 + (j % 3) * 0.11)
		strand.material_override = Valley.goop_material()
		strand.set_instance_shader_parameter("len", length)
		strand.set_instance_shader_parameter("shift", float(j) * 1.31)
		strand.set_instance_shader_parameter("lands", 0.0)
		parent.add_child(strand)


func _stone_lantern(at: Vector3) -> void:
	var stone := Mats.stone()
	var parts := [[Vector3(0.5, 0.2, 0.5), 0.1], [Vector3(0.22, 0.6, 0.22), 0.5], [Vector3(0.45, 0.35, 0.45), 0.98], [Vector3(0.6, 0.12, 0.6), 1.21]]
	var root := StaticBody3D.new(); root.position = at
	for p in parts:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = p[0]; bm.material = stone
		m.mesh = bm; m.position.y = p[1]
		root.add_child(m)
	var glow := MeshInstance3D.new(); var gm := BoxMesh.new(); gm.size = Vector3(0.3, 0.2, 0.46); gm.material = Mats.paper(2.2)
	glow.mesh = gm; glow.position.y = 0.98
	root.add_child(glow)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.5, 1.3, 0.5); cs.shape = bs; cs.position.y = 0.65
	root.add_child(cs)
	add_child(root)


## Split slate shelves settle into the actual sampled banks. Keep the
## walk, shore ramps and dry trails clear. All stones share a single draw.
func _bank_stones(terrain: Terrain, profiles: Array[PackedFloat32Array]) -> void:
	var slate := preload("res://scripts/visual/painted_mesh.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	var ring: Array[Vector3] = []
	for i in 8:
		var angle := TAU * i / 8.0
		ring.append(Vector3(cos(angle),0,sin(angle)) * rng.randf_range(0.83,1.14))
	var cap := Vector3(-0.12,0.94,0.09)
	for i in 8:
		ring[i].y = cap.y + rng.randf_range(-0.16,0.06)
	for i in 8:
		var a := ring[i]
		var b := ring[(i+1)%8]
		var u := Vector3(a.x*0.72+cap.x,a.y,a.z*0.72+cap.z)
		var v := Vector3(b.x*0.72+cap.x,b.y,b.z*0.72+cap.z)
		var foot_a := Vector3(a.x,-1.2,a.z)
		var foot_b := Vector3(b.x,-1.2,b.z)
		slate.tri(cap,u,v,Color("#778160").darkened(0.13*sin(i*3.5)))
		slate.quad(u,foot_a,foot_b,v,Color("#51463a").lightened(0.035*(i%3)))
	var stones: Array = []
	var fringe: Array = []
	# Broken, mossy backs break up the bare slopes between basins. Reuse the
	# shoreline slate and reed blades instead of placing individual models.
	for shoulder: Vector2 in [Vector2(-173,-56),Vector2(-162,-65.8),Vector2(-171.8,-74),
			Vector2(-189,-84),Vector2(-180,-86),Vector2(-183,-113),Vector2(-161,-97),Vector2(-184,-126)]:
		for i in 9:
			var point := shoulder+Vector2(cos(2.4*i),sin(2.4*i))*sqrt(i)*0.89
			if trail_near(point,2.6) or _near_deck(point,2.78):
				continue
			var level := terrain.ground_y(point.x,point.y)
			if level < y-SURFACE or level > y+3.8:
				continue
			var size := 1.0-0.061*i
			var pivot := Vector3(point.x,level-0.12,point.y)
			var tilt := Basis(Vector3.UP,1.4*i).rotated(Vector3.RIGHT,0.11*sin(i))
			if i%3 != 2:
				stones.append(Transform3D(tilt.scaled_local(Vector3(0.87,0.74,1.20)*size),pivot))
			for j in 5:
				var angle := i*2.16+j*1.27
				var base := pivot+Vector3(sin(angle),0,cos(angle))*size*1.07
				if trail_near(Vector2(base.x,base.z),1.5) or _near_deck(Vector2(base.x,base.z),1.62):
					continue
				base.y = terrain.ground_y(base.x,base.z)-0.013
				var scale_ := Vector3(1.16,1.23+0.61*sin(i*1.7+j*2.3),1.16)
				fringe.append(Transform3D(Basis(Vector3.UP,angle).scaled_local(scale_),base))
	var bank_grass := _leaf_fan(true)
	bank_grass.surface_set_material(0,_wetland_leaf(Color("#738d3e")))
	_multi(bank_grass,fringe,"BankGrasses")
	for key in POOLS.size():
		var pool: Vector3 = POOLS[key]
		for group in 8:
			var angle := TAU * (group + rng.randf_range(-0.3,0.3)) / 8.0
			for k in 4:
				var a := fposmod(angle+0.10*k,TAU)
				var dist := profiles[key][int(SHORE_SAMPLES*a/TAU)] + rng.randf_range(-0.14,0.51)
				var pt := Vector2(pool.x,pool.y) + Vector2(cos(a),sin(a)) * dist
				if trail_near(pt,1.95) or _near_deck(pt,2.0):
					continue
				var base := terrain.ground_y(pt.x,pt.y)
				if absf(base - (y-SURFACE)) > 0.43:
					continue
				var s := rng.randf_range(0.31,0.72) * (0.68 if k%2 else 1.0)
				var turn := Basis(Vector3.UP,-a+rng.randf_range(-0.53,0.53))
				stones.append(Transform3D(turn.scaled_local(Vector3(0.81,0.48,1.33)*s),Vector3(pt.x,base-0.035,pt.y)))
	_multi(slate.finish(),stones,"MossyBankSlate")


## Two tiers of cupped petals, blush outside and cream inside. Reuse the
## pad shader so both halves ride exactly the same swell in each basin.
static func _lotus(finish: Material) -> ArrayMesh:
	var flower := preload("res://scripts/visual/painted_mesh.gd").new()
	for layer in 2:
		var count := 8 if layer == 0 else 5
		for k in count:
			var a := TAU * (k + 0.31 * layer) / count
			var ray := Vector3(cos(a), 0, sin(a))
			var side := ray.cross(Vector3.UP) * (0.067 - 0.02 * layer)
			var mid := ray * (0.126 - 0.04 * layer) + Vector3.UP * (0.077 + 0.044 * layer)
			var tip := ray * (0.206 - 0.073 * layer) + Vector3.UP * (0.152 + 0.064 * layer)
			var fold := mid - Vector3.UP * 0.026
			for wing: float in [-1.0, 1.0]:
				var edge := mid + side * wing
				flower.tri(Vector3.UP * 0.02, edge, fold, Color("#f07573") if layer == 0 else Color("#ffbc72"))
				flower.tri(fold, edge, tip, Color("#ffcab8") if layer == 0 else Color("#fff3c8"))
			var seed := ray * 0.035 + Vector3.UP * 0.148
			flower.tri(Vector3.ZERO, seed - side * 0.31, seed + side * 0.31, Color("#ffb123"))
	return flower.finish(finish)


## A cupped leaf with a cut to the center and a pale edge. Use the same
## wave equation as the pool so the leaves ride the surface near the deck.
func _lily_pads(profiles: Array[PackedFloat32Array]) -> void:
	var leaf := preload("res://scripts/visual/painted_mesh.gd").new()
	for i in 14:
		var a := 0.22 + i * (TAU - 0.44) / 14.0
		var b := 0.22 + (i+1) * (TAU - 0.44) / 14.0
		var u := Vector3(cos(a)*0.36,0.017+0.009*sin(3*a),sin(a)*0.30)
		var v := Vector3(cos(b)*0.36,0.017+0.009*sin(3*b),sin(b)*0.30)
		leaf.tri(Vector3.ZERO,u*0.89,v*0.89,Color("#547d41") if i%2 else Color("#638743"))
		leaf.quad(u*0.89,u,v,v*0.89,Color("#9caf56"))
	var finish := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = BogAtmosphere.LEAF_SHADER
	finish.shader = shader
	var mesh := leaf.finish(finish)
	var flower := _lotus(finish)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	for key in POOLS.size():
		var p: Vector3 = POOLS[key]
		var xs: Array = []
		var blooms: Array = []
		for i in int(p.z * 3.9):
			var a := rng.randf()*TAU
			var r := sqrt(rng.randf()) * profiles[key][int(a*SHORE_SAMPLES/TAU)] * 0.86
			var at := Vector3(cos(a)*r,0,sin(a)*r)
			var s := rng.randf_range(0.65,1.42)
			var center := Vector2(p.x + at.x, p.y + at.z)
			if _near_deck(center, 1.46):
				continue
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			xs.append(Transform3D(turn.scaled(Vector3(s,1,s)), at))
			if i % 3 == 0:
				blooms.append(Transform3D(turn.scaled(Vector3.ONE * s), at))
		var pads := _multi(mesh,xs,"LilyPads%d" % key)
		pads.position = Vector3(p.x,y-SURFACE+0.063,p.y)
		pads.set_instance_shader_parameter("pool_origin",Vector3(p.x,key*3.1,p.y))
		pads.extra_cull_margin = 0.06
		if not blooms.is_empty():
			var lotus := _multi(flower, blooms, "HoneyLotus%d" % key)
			lotus.position = pads.position
			lotus.set_instance_shader_parameter("pool_origin", Vector3(p.x,key*3.1,p.y))
			lotus.extra_cull_margin = 0.06


## Reeds (cattails) round the pools' edges.
func _reeds(terrain, profiles: Array[PackedFloat32Array]) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = 2231
	var stalk := CylinderMesh.new(); stalk.top_radius = 0.02; stalk.bottom_radius = 0.035; stalk.height = 1.4; stalk.radial_segments = 4
	stalk.rings = 0
	stalk.cap_bottom = false
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.42, 0.55, 0.25); stalk.material = sm
	var head := CapsuleMesh.new(); head.radius = 0.06; head.height = 0.34; head.radial_segments = 6; head.rings = 2
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.4, 0.24, 0.12); head.material = hm
	var stalks: Array = []; var heads: Array = []
	var fans: Array = []
	for key in POOLS.size():
		var p: Vector3 = POOLS[key]
		var shore := profiles[key]
		var groups := int(ceil(p.z * 0.79))
		for clump in groups:
			var seed_a := (float(clump) + rng.randf_range(-0.34,0.34)) * TAU / groups
			for i in rng.randi_range(4,8):
				var a := fposmod(seed_a + rng.randf_range(-0.135,0.135),TAU)
				var idx := a * SHORE_SAMPLES / TAU
				var j := floori(idx) % SHORE_SAMPLES
				var waterline := lerpf(shore[j],shore[(j+1) % SHORE_SAMPLES],fposmod(idx,1.0))
				var r := waterline + rng.randf_range(-0.56,1.00)
				var at := Vector2(p.x + cos(a)*r, p.y + sin(a)*r)
				if trail_near(at,1.35) or _near_deck(at,1.72):
					continue
				var floor_y: float = terrain.ground_y(at.x,at.y)
				if floor_y < y - 0.90 or floor_y > y + 0.55:
					continue
				var base := Vector3(at.x,floor_y-0.022,at.y)
				var turn := rng.randf_range(0.0,TAU)
				var tilt := Basis(Vector3(cos(turn),0,sin(turn)),rng.randf_range(0.0,0.22))
				var h := rng.randf_range(0.65,1.26)
				if i % 3 != 0:
					stalks.append(Transform3D(tilt.scaled(Vector3(1,h,1)),base+tilt*Vector3(0,0.70*h,0)))
					heads.append(Transform3D(tilt,base+tilt*Vector3(0,1.30*h,0)))
				fans.append(Transform3D(Basis(Vector3.UP,turn)*Basis.from_scale(Vector3(h,h*0.64,h)),base))
	_multi(_leaf_fan(true), fans, "ShoreSedgeSkirts")
	_multi(stalk, stalks, "Reeds")
	_multi(head, heads, "ReedHeads")
	return heads


func _multi(mesh: Mesh, xs: Array, nm: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
