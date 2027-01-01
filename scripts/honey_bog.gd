extends Node3D
class_name HoneyBog
## The honey bog, at the foot of the bee cave's cliff (docs/WORLD_ROUTE.md, stop 2): puts it all into the game, and answers for it.
## What's where: scripts/world/bog_land.gd (the ground and the lake), bog_town.gd (what's built on it).
##
## The land's set into the old one: terrain.gd leaves a hole where bog_land.covers() says, and shape() here only levels the
## ways that lead to it from outside.

const LAND := preload("res://scripts/world/bog_land.gd")
const TOWN := preload("res://scripts/world/bog_town.gd")

## The dry ways in from outside our land: (x, how high above the valley's floor, z).
const DRY_TRAILS := [
	[Vector3(-146.2, 0.05, -59.6), Vector3(-146.5, 0.05, -52), Vector3(-147, 0.10, -44.5), Vector3(-152.5, 0.10, -50)],
	[Vector3(-150.5, 0.10, -101), Vector3(-146, 0.10, -102.6), Vector3(-144, 0.10, -108), Vector3(-144.2, 0.10, -121)],
	[Vector3(-176, 1.92, -130), Vector3(-178.7, 1.95, -132.4), Vector3(-181, 1.97, -134.8), Vector3(-181, 1.97, -135.65)],
]

## What there is to hear, all day long: which loop, where, how loud, how near you've got to be to hear it properly, and at all.
const SOUNDS := [
	["swamp_bed_loop", Vector3(-181, -31, -92), -13.0, 16.0, 78.0], ["frog_chorus_loop", Vector3(-201, -31.5, -82), -11.0, 7.0, 46.0], ["frog_chorus_loop", Vector3(-158, -31.5, -114), -12.0, 7.0, 46.0], ["honey_pour_loop", Vector3(-186.3, -32, -129.6), -9.0, 4.5, 30.0]]

## Lily pads: [middle, how far, how many]; and the big ones, that hold you for a moment. Those make short cuts: from the road over the little
## island to the Giggle Pavilion and the south walk, and from the Lily Pagoda to the cave walk, or to the north bank.
const PADS := [[Vector2(-161.6, -75.4), 3.2, 15], [Vector2(-170.6, -72.4), 2.6, 11], [Vector2(-186.6, -86.0), 2.4, 11], [Vector2(-201.4, -98.4), 2.8, 13], [Vector2(-186.2, -72.4), 2.8, 13], [Vector2(-163.2, -104.4), 2.6, 11],
	[Vector2(-160.8, -110.0), 2.6, 11], [Vector2(-175.2, -124.2), 3.0, 14], [Vector2(-169.6, -121.6), 2.6, 11], [Vector2(-186.4, -104.8), 2.0, 9], [Vector2(-171.0, -91.6), 2.4, 10], [Vector2(-160.6, -94.0), 2.0, 9], [Vector2(-199.2, -83.4), 2.2, 9], [Vector2(-187.6, -117.0), 2.0, 8]]
const BIG_PADS := [Vector2(-160.6, -79.0), Vector2(-163.6, -80.1), Vector2(-172.5, -81.6), Vector2(-180.4, -83.2), Vector2(-171.8, -109.6), Vector2(-166.2, -113.2), Vector2(-165.2, -115.6), Vector2(-175.3, -110.1)]

var land: Node3D
var haze: Node3D                     # world/honey_haze.gd: breath(0..1), sneeze()
var cave: Node3D                     # world/bog_cave.gd: the mouth of the bee cave
var cold: Node3D                     # world/bog_sneeze.gd: sneeze_now()
var pads: Node3D                     # liquid/lily_pads.gd
var _home_pending:Array=[]
var made := {}                       # what bog_town.gd built, by name


func build(level,stream_options:Dictionary={},defer_detail:=false) -> HoneyBog:
	_land_phase()
	_town_phase(stream_options,defer_detail)
	_cave_phase(defer_detail)
	_life_phase(level)
	return self

# Same order and original constructors for all ordinary builds. Explicit
# source-only regional QA may budget these detached owner steps over frames.
func _land_phase(native_cache:Dictionary={})->void:
	name = "HoneyBog"
	var plan=LAND.land()
	land=_native_land(plan,native_cache) if not native_cache.is_empty() else null
	if land==null:land=plan.build()
	land.name = "BogLand"; add_child(land); no_shade(land)


# Only the exact typed Bog artifact can supply this payload. Reuse the same
# original Works publication methods; no world-wide cache policy or lower
# terrain source identity changes. The live plan still owns water and roads.
func _native_land(plan,payload:Dictionary)->Node3D:
	var prepared:=_prepare_native_land(plan,payload)
	if prepared.is_empty():return null
	var output:Node3D=prepared.output
	_native_land_water(plan,output)
	_native_land_dress(plan,output,prepared)
	_native_land_finish(plan,output)
	return output

# Share the exact same native publication stages between synchronous legacy
# creation and the frame-paced selected owner. No warm-cache bypass.
func _prepare_native_land(plan,payload:Dictionary)->Dictionary:
	if not is_same(LAND._land,plan) or plan.has_meta("meshes") and not plan.get_meta("meshes").is_empty():return {}
	var header:Variant=payload.get("header");var rows:Variant=payload.get("cells")
	if not header is Dictionary or not rows is Array or rows.is_empty() or not header.get("notes") is Dictionary:return {}
	var context:Variant=header.notes.get("context",{})
	if not context is Dictionary or not context.get("source") is Dictionary:return {}
	var shared=load("res://scripts/land/cache/region_cache_context.gd").new()
	var exact:Dictionary=shared.context(plan,"bog",context.source)
	if exact.is_empty() or not shared._header_matches(plan,exact,header):return {}
	var pairs:Array[Array]=[]
	for pair in rows:
		if not pair is Array or pair.size()!=2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh:return {}
		pairs.append(pair)
	var data:Dictionary=shared._assemble(exact,header,pairs)
	var proof=load("res://scripts/land/region_cache_runtime.gd").new()
	var output:=Node3D.new();output.name="Land"
	if not proof.cover(plan,output,data):output.free();return {}
	output.set_meta("region_cache_geometry",true)
	return {"output":output,"data":data,"proof":proof}

func _native_land_water(plan,output:Node3D)->void:
	load("res://scripts/land/features/water.gd").surface(plan,output)
	for bridge in plan.bridges:load("res://scripts/land/bridge.gd").build(plan,bridge,output)

func _native_land_dress(plan,output:Node3D,prepared:Dictionary)->void:
	if not plan.order.get("dress",true):return
	var sown:Dictionary=prepared.proof.scatter(plan,prepared.data)
	if not sown.is_empty():output.set_meta("region_cache_scatter",true)
	load("res://scripts/land/dress.gd").dress(plan,output,sown)
	load("res://scripts/land/wayside.gd").build(plan,output)
	load("res://scripts/land/mist.gd").build(plan,output,plan.order.get("mist",0.0))

func _native_land_finish(plan,output:Node3D)->void:
	for how in plan._after:how.call(output)
	output.set_meta("land",plan)
	if not plan.caves.is_empty() or plan.order.has("roof"):
		var weather=load("res://scripts/weather.gd")
		output.tree_entered.connect(func():weather.caves.append(output));output.tree_exiting.connect(func():weather.caves.erase(output))

func _land_phase_paced(tree:SceneTree,native_cache:Dictionary)->int:
	if native_cache.is_empty():
		var fallback_start:=Time.get_ticks_msec();_land_phase();return Time.get_ticks_msec()-fallback_start
	name="HoneyBog"
	var plan=LAND.land()
	var start:=Time.get_ticks_msec()
	var prepared:=_prepare_native_land(plan,native_cache)
	var worst:=Time.get_ticks_msec()-start
	print("COLD BOG native land cover ms=",worst)
	if prepared.is_empty():_land_phase();return Time.get_ticks_msec()-start
	land=prepared.output
	# Child is owned by detached Bog immediately so cancellation frees it.
	land.name="BogLand";add_child(land)
	await tree.process_frame
	start=Time.get_ticks_msec();_native_land_water(plan,land)
	worst=maxi(worst,Time.get_ticks_msec()-start)
	print("COLD BOG native land water ms=",Time.get_ticks_msec()-start)
	await tree.process_frame
	start=Time.get_ticks_msec();_native_land_dress(plan,land,prepared)
	worst=maxi(worst,Time.get_ticks_msec()-start)
	print("COLD BOG native land dress ms=",Time.get_ticks_msec()-start)
	await tree.process_frame
	start=Time.get_ticks_msec();_native_land_finish(plan,land);no_shade(land)
	worst=maxi(worst,Time.get_ticks_msec()-start)
	print("COLD BOG native land finish ms=",Time.get_ticks_msec()-start)
	return worst

func _town_phase(stream_options:Dictionary,defer_detail:bool,native_scenes:Dictionary={},include_banks:=true)->void:
	made=TOWN.build(self,LAND.ground_y,stream_options,defer_detail,_home_pending,native_scenes)
	if include_banks:_bank_phase(native_scenes)

func _bank_phase(native_scenes:Dictionary)->void:
	made.merge(preload("res://scripts/world/bog_banks.gd").build(self,LAND.ground_y,native_scenes))

func _cave_phase(defer_detail:bool)->void:
	cave = preload("res://scripts/world/bog_cave.gd").build(defer_detail); add_child(cave)

func _life_phase(level)->void:
	haze = preload("res://scripts/world/honey_haze.gd").build(); add_child(haze)
	cold = preload("res://scripts/world/bog_sneeze.gd").on(self)
	pads = preload("res://scripts/liquid/lily_pads.gd").new().build({"level": LAND.HONEY, "patches": PADS, "big": BIG_PADS, "free": _room.bind(_lily_clearance_inputs()), "seed": 6}); add_child(pads)
	for s in SOUNDS: _hum(s)
	preload("res://scripts/bee_route_signs.gd").install(self, level.terrain)


func home_detail_pending()->bool:return not _home_pending.is_empty()

func home_detail_step()->void:
	if _home_pending.is_empty():return
	_home_pending.pop_front().call()
	if not _home_pending.is_empty():return
	# Restore original authored sibling and dictionary order after the deferred
	# detailed structures. The land, dry paths, docks and boardwalks never moved.
	var order:Array=Array(TOWN.WALKS.keys())
	for h in TOWN.HOUSES:
		order.append(h[0])
		if h[0] in TOWN.OVER:order.append(h[0]+"Lounge")
	for h in TOWN.HUTS:
		order.append(h[0])
		if h[4].get("rocker",false):order.append(h[0]+"Rocker")
	for d in TOWN.DOCKS:order.append(d[0])
	order.append_array(["TeaStall","RopeBridge"])
	var start:int=made[order[0]].get_index()
	for i in order.size():move_child(made[order[i]],start+i)
	for key in made:
		if not key in order:order.append(key)
	var all:=made.duplicate(false);made.clear()
	for key in order:made[key]=all[key]


## How much open honey there is round [q]: none in the shallows, under a boardwalk, or where people swim in to a dock.
# Lily generation asks the same immutable boardwalk and landing geometry
# hundreds of times. Derive its exact points once for this native build.
func _lily_clearance_inputs()->Dictionary:
	var points:=PackedVector2Array()
	for w in TOWN.WALKS:
		for p in TOWN.way(w,1.0):points.append(Vector2(p.x,p.z))
	var slips:Array[PackedVector2Array]=[]
	for d in made:
		if made[d] is Array:continue
		if not made[d].has_meta("sockets") or not made[d].get_meta("sockets").has("slip"):continue
		var a:Vector3=made[d].global_position if made[d].is_inside_tree() else made[d].position
		var b:Vector3=made[d].transform*(made[d].get_meta("sockets").slip as Vector3)
		slips.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))
	return {"points":points,"slips":slips}

func _room(q:Vector2,clearance:Dictionary={})->float:
	if LAND.HONEY-LAND.ground_y(q.x,q.y)<0.18 or q.y<-127.0:return -1.0
	var data:=clearance if not clearance.is_empty() else _lily_clearance_inputs()
	var gap:=9.0
	for p:Vector2 in data.points:gap=minf(gap,p.distance_to(q)-1.4)
	for segment:PackedVector2Array in data.slips:
		gap=minf(gap,Geometry2D.get_closest_point_to_segment(q,segment[0],segment[1]).distance_to(q)-2.4)
	return gap


func _hum(s: Array) -> void:
	var p := AudioStreamPlayer3D.new(); var clip: AudioStreamOggVorbis = load("res://assets/audio/bog/%s.ogg" % s[0]); clip.loop = true; p.stream = clip; p.bus = &"Ambience"; p.position = s[1]; p.volume_db = s[2]; p.unit_size = s[3]; p.max_distance = s[4]; add_child(p)
	p.ready.connect(func(): p.play(randf() * clip.get_length()))


## The mountain round the bog doesn't shade it (what grows on it does): it's the warm end, and the sun's low half the day.
static func no_shade(piece: Node3D, east_of := -INF) -> void:
	for c in piece.get_children(): if c is MeshInstance3D and c.position.x + c.get_aabb().get_center().x > east_of: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Is this where the bog grows its own things? (Nothing old gets planted here: no snowy pines in the warm.)
static func wetland_planting(x: float, z: float) -> bool:
	return LAND.covers(x, z) or (x > -216.0 and x < -141.0 and z > -146.0 and z < -30.0) or (x > -214.0 and x < -150.0 and z > -178.0 and z < -140.0)


## How much honey haze there is at [at], 0..1: snowflakes melt in it, and it makes you giggle. Thickest where it comes out of the cave.
static func vapor_zone(at: Vector3) -> float:
	var edge := ((Vector2(at.x, at.z) - Vector2(-181.0, -91.0)) / Vector2(36.0, 50.0)).length(); var up := at.y - LAND.HONEY
	var thick := lerpf(1.0, 0.62, smoothstep(14.0, 70.0, Vector2(at.x + 181.0, at.z + 134.6).length()))
	return thick * (1.0 - smoothstep(0.70, 1.12, edge)) * smoothstep(-1.5, -0.5, up) * lerpf(0.87, 0.42, smoothstep(0.2, 1.8, up)) * (1.0 - smoothstep(6.0, 12.0, up))


## Wading in the lake.
static func sticky(at: Vector3) -> bool:
	return at.y < LAND.HONEY - 0.12 and at.y > LAND.HONEY - 3.0 and LAND.covers(at.x, at.z) and LAND.ground_y(at.x, at.z) < LAND.HONEY - 0.12


## The old land round the edge of ours: level where the ways come in.
static func shape(x: float, z: float, h: float) -> float:
	var near := _nearest_dry(Vector2(x, z))
	return lerpf(h, Valley.Y + near.y, 1.0 - smoothstep(2.65, 5.45, near.x)) if near.x < 5.45 else h


static func trail_near(p: Vector2, radius := 3.4) -> bool: return _nearest_dry(p).x < radius


## How far it is to the nearest dry way in, and how high the way is there.
static func _nearest_dry(p: Vector2) -> Vector2:
	var best := Vector2(INF, 0.0)
	if p.x < -190.0 or p.x > -110.0 or p.y < -145.0 or p.y > -25.0: return best      # (Valley.shape asks for the whole world)
	for way in DRY_TRAILS:
		for i in way.size() - 1:
			var a := Vector2(way[i].x, way[i].z); var v := Vector2(way[i + 1].x, way[i + 1].z) - a; var t := clampf((p - a).dot(v) / v.length_squared(), 0.0, 1.0); var d := p.distance_to(a + v * t)
			if d < best.x: best = Vector2(d, lerpf(way[i].y, way[i + 1].y, t))
	return best
