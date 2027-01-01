extends Node3D
class_name HighMountain
## The real mountain, behind and above the old summit (now Summit Camp): the long climb to the Bear's Peak.
## Its own heightfield (coarser than the town's land; it's big), joined to the town's terrain at the seam, with
## a trail carved up it in long switchbacks, flat pads where the places along the way stand, and deep gorges
## between three rock spires that only rope bridges cross.
##   Summit Camp (the old top) -> up the switchbacks -> Lantern Pass (a village) -> up again -> the Spires
##   (two rope bridges, a lookout on the middle one) -> Frostbite Monastery -> the last climb -> the Bear's Peak
##   (the boxing ring, the bear's cave, the treasure), up above the clouds.
## The trail is shared with the town's terrain (trail_shape) so the way up from the camp runs straight on.

const SPIRES_GORGE := preload("res://scripts/visual/spires_gorge.gd")
const FORTRESS := preload("res://scripts/wind_bell_fortress.gd")
const HIGH_LAKE := preload("res://scripts/high_lake_landform.gd")
const CIRCUIT_DOCKS := preload("res://scripts/circuit_dock_landform.gd")
const CHICK_CAMP := preload("res://scripts/chick_camp_landform.gd")
const FROSTBITE:=preload("res://scripts/frostbite_monastery_plan.gd")
const MANSION:=preload("res://scripts/scary_mansion_plan.gd")
const SNOW_CITY:=preload("res://scripts/snow_city_plan.gd")
const BOOTS_CLUB:=preload("res://scripts/boots_pants_plan.gd")
const PIT_COLISEUM:=preload("res://scripts/pit_coliseum_plan.gd")

const X0 := -260.0
const X1 := 260.0
const Z0 := -1000.0
const Z1 := -240.0                   # (where the town's terrain ends: the seam)
const STEP := 4.0
const TRAIL_W := 3.4                 # half the trail's width
## the trail: (x, z, height) - from the camp's north edge up to the peak
const TRAIL := [Vector3(0, -191, 13), Vector3(33, -242, 21.3), Vector3(86.4, -262, 27.6), Vector3(130, -290, 35),
	Vector3(150, -335, 43), Vector3(95, -372, 52), Vector3(20, -392, 60), Vector3(-55, -405, 67),
	Vector3(-90, -418, 69), Vector3(-140, -452, 76), Vector3(-158, -508, 86), Vector3(-120, -552, 95),
	Vector3(-50, -570, 102), Vector3(-8, -576, 104),
	Vector3(118, -612, 106), Vector3(150, -650, 114), Vector3(132, -705, 125), Vector3(70, -735, 135),
	Vector3(-10, -742, 143), Vector3(-24, -739, 144.4), Vector3(-40, -743, 145.5), Vector3(-45, -754, 146),
	Vector3(-43, -765, 149), Vector3(-50, -776, 153.4),
	Vector3(-58, -784, 156.55), Vector3(-65, -792, 159.4),
	Vector3(-68, -797, 160.58), Vector3(-68, -837, 160.58),
	Vector3(-67.6, -842, 160.73), Vector3(-59.2, -851, 163.6),
	Vector3(-49.8, -866, 170), Vector3(-40.6, -876, 175.8),
	Vector3(-31.6, -886, 183.7), Vector3(-24, -895, 188.6), Vector3(0, -908, 192)]
# The public mine route bends around the south foot of Frostbite's
# mountain, rather than climbing through the steep lake-side backdrop.
const MINE_SPUR := [Vector3(-40,-743,145.5),Vector3(-45,-736.8,144.9),
	Vector3(-66,-738.,145.5),Vector3(-80,-737.5,147.2),Vector3(-94,-738.5,149.0),
	Vector3(-110,-741.5,151.2),Vector3(-117,-747.,152.),Vector3(-134,-750.,155.3),
	Vector3(-147,-757.,159.0),Vector3(-154,-766.,162.8),Vector3(-160,-775.,166.6),
	Vector3(-168,-784.,165.85),Vector3(-170,-789.,163.9),
	Vector3(-169,-794.,161.45),Vector3(-167,-798.,160.25),Vector3(-168,-800.,160.),
	Vector3(-174,-800.,160.)]

## places along the way: name -> [x, z, height, radius] (flat ground for them)
const PADS := {
	"lantern_pass": [-82.0, -418.0, 69.0, 24.0],
	"spire_a": [-8.0, -576.0, 104.0, 9.0],
	"spire_b": [55.0, -594.0, 105.0, 8.0],
	"spire_c": [118.0, -612.0, 106.0, 9.0],
	"monastery": [-75.0, -762.0, FROSTBITE.Y, 22.0],
	"bear_peak": [0.0, -925.0, 192.0, 26.0],
	"mine_gate": [-178.0, -800.0, 160.0, 9.0],                       # the jadeite mine's mouth, by the rockfall
	"gloom": [-205.0, -905.0, 172.0, 28.0],                          # Mount Gloom, where the mine comes out
}
## the gorges between the spires (the trail jumps them by rope bridge): [from pad, to pad]
const GORGES := [["spire_a", "spire_b"], ["spire_b", "spire_c"]]
const PEAK := Vector3(0.0, 192.0, -925.0)   # the Bear's Peak: the top of everything

static var bare := false              # true: the ground just as height_at() has it, without the baked rock (tools/land/survey_mountain.gd)
var heights := PackedFloat32Array()
const ROCK := preload("res://scripts/world/mountain_rock.gd")
const FALLS := preload("res://scripts/world/falls_land.gd")
const CITY := preload("res://scripts/world/city_land.gd")
const SADDLE := preload("res://scripts/world/saddle_land.gd")
const MONK := preload("res://scripts/world/monk_land.gd")
var rock: Resource                  # the sculpted mountain (land/baked_land.gd), or nothing: the ground as it's written
var fine := PackedFloat32Array()    # its ground, every 2 m, wider than this land by fine_x and fine_z squares
var fine_x := 0
var fine_z := 0
var w := 0
var d := 0
var terrain                         # the town's Terrain (for the seam)
var bridges: Array = []
var plants := 0
static var _noise: FastNoiseLite


func build(level,streamed:Dictionary={},spawn_interest:Dictionary={}) -> HighMountain:
	name = "HighMountain"
	terrain = level.terrain
	w = int((X1 - X0) / STEP) + 1
	d = int((Z1 - Z0) / STEP) + 1
	if bare or not ROCK.there():
		_as_written(level)
	elif not streamed.is_empty():
		load("res://scripts/world/high_stream_candidate.gd").install_built(self,streamed)
	else:
		rock = load(ROCK.FILE)
		ROCK.put_up(self)
	for g in GORGES:                                                          # rope bridges over the gorges
		var a: Array = PADS[g[0]]; var b: Array = PADS[g[1]]
		var pa := Vector3(a[0], a[2], a[1]); var pb := Vector3(b[0], b[2], b[1])
		var dir := (pb - pa); dir.y = 0; dir = dir.normalized()
		var rb := RopeBridge.new().build(pa + dir * (a[3] - 1.5) + Vector3(0, 0.05, 0), pb - dir * (b[3] - 1.5) + Vector3(0, 0.05, 0), 1.2)
		SPIRES_GORGE.thresholds(rb)
		add_child(rb)
		bridges.append(rb)
	_cairns()
	preload("res://scripts/visual/strata.gd").mountain(self)
	towns = ClimbTowns.new().build(level,self)                                      # the monastery, the Spires
	add_child(towns)
	var stream_permit:RefCounted=streamed.get("compiled_world_permit")
	var stream_review:RefCounted=streamed.get("source_native_review_context")
	if stream_permit!=null and stream_review!=null:
		stream_permit=null;stream_review=null
	var fixed:Dictionary=streamed.get("certified_fixed_choices",{}) if stream_permit!=null else (streamed.get("review_fixed_choices",{}) if stream_review!=null else streamed.get("source_qa_fixed_choices",{}))
	var saddle:Dictionary=fixed.get("saddle",{});var monk:Dictionary=fixed.get("monk",{});var city:Dictionary=fixed.get("city",{})
	add_child(load("res://scripts/world/saddle_place.gd").new().prepare(level,self,saddle.get("interest",spawn_interest),saddle))
	add_child(load("res://scripts/world/monk_place.gd").new().prepare(level,self,monk.get("interest",spawn_interest),monk))
	add_child(load("res://scripts/world/city_place.gd").new().prepare(self,city.get("interest",spawn_interest),city))
	if not fixed.is_empty():
		var manager=load("res://scripts/world/bound_fixed_high_owner_qa.gd").new();manager.name="OriginalFixedHighOwnersSourceQA"
		if manager.configure(level,self,fixed,stream_permit,stream_review):add_child(manager);print("COLD FIXED actual original far shells ",manager.records.keys())
		else:
			manager.free()
			if stream_permit!=null or stream_review!=null:
				# No unguarded compiled shell survives a failed configuration.
				for id in fixed:
					var names={"saddle":"Saddle","monk":"MonkForest","city":"Three Lantern City"}
					var old=get_node_or_null(names.get(id,""))
					if not is_instance_valid(old) or not is_instance_valid(old.land) or old.land.get_meta("source_qa_cold_fixed_land","")!=id:continue
					remove_child(old);old.free()
					load("res://scripts/world/bound_fixed_land_qa.gd").release(id)
					var original=load("res://scripts/world/"+id+"_place.gd").new()
					if id=="city":add_child(original.prepare(self,{}))
					else:add_child(original.prepare(level,self,{}))
	load("res://scripts/road_police_patrol.gd").install(self,true)
	add_child(preload("res://scripts/snowy_ridge_outpost.gd").new().build(self))
	alf_farm = AlfFarm.new().build(self)
	add_child(alf_farm)
	level.weed = alf_farm.weed
	var lake_choice:Dictionary=streamed.get("certified_highlake_choice",{}) if stream_permit!=null else (streamed.get("review_highlake_choice",{}) if stream_review!=null else streamed.get("source_qa_highlake_choice",{}))
	var lake_manager:Node3D=null
	if not lake_choice.is_empty() and (stream_permit!=null or stream_review!=null or (OS.is_debug_build() and not OS.has_feature("template"))):
		lake_manager=load("res://scripts/world/bound_highlake_owner_qa.gd").new()
		if not lake_manager.configure(level,self,lake_choice,stream_permit,stream_review):lake_manager.free();lake_manager=null
	if is_instance_valid(lake_manager):add_child(lake_manager)
	else:add_child(load("res://scripts/high_lake_adventure.gd").new().build(self))
	add_child(load("res://scripts/pit_coliseum.gd").new().build(self))
	return self



## The ground as it's written down here, and nothing done to it. What the game shows is this with the rock between the places sculpted
## (ROCK); this way in is for sculpting it, and for when there's no bake.
func _as_written(_level) -> void:
	heights.resize(w * d)
	for j in d:
		for i in w:
			heights[j * w + i] = height_at(X0 + i * STEP, Z0 + j * STEP)
	_meet_the_town()
	# Reuse the CPU samples for the outer spurs and partition the same triangles
	# for per-view culling. Keep the original heightfield for all gameplay.
	var surface := _mesh()
	var bores := preload("res://scripts/jade_bores.gd")
	var cut := bores.carve(self,surface)
	var land := Node3D.new()
	land.name = "Land"
	add_child(land)
	for cell in Terrain._split_render_surface(surface, 128.0):
		var mi := MeshInstance3D.new()
		mi.mesh = cell
		mi.material_override = Terrain.land_material()
		land.add_child(mi)
	_add_outer_spurs(surface)
	add_child(preload("res://scripts/land_seam.gd").new().build(terrain, self))
	preload("res://scripts/land_cover.gd").install(self, heights, w, d, Vector2(X0, Z0), STEP, 4, 0.5, bores.CLEAR)
	var body := StaticBody3D.new(); body.name = "Ground"
	var cs := CollisionShape3D.new(); var hm := HeightMapShape3D.new()
	hm.map_width = w; hm.map_depth = d; hm.map_data = cut
	cs.shape = hm; cs.scale = Vector3(STEP, 1, STEP)
	body.position = Vector3((X0 + X1) * 0.5, 0, (Z0 + Z1) * 0.5)
	body.add_child(cs)
	add_child(body)
	_plant()


## The town's land and this one are two height grids that meet at z = -240. Each cuts the trail for itself, and the two
## cuts didn't agree: up to ten metres of open air beside the trail. The first row takes the town's own heights, and the
## difference eases out over the next few rows. (land_seam.gd then closes what's left between their different spacings.)
const SEAM_ROWS := 6
func _meet_the_town() -> void:
	if not terrain:
		return
	var last := (d - 1) * w
	for i in w:
		var x := X0 + i * STEP
		if x < Terrain.X0 or x > Terrain.X1:
			continue
		var off: float = terrain.ground_y(x, Z1) - heights[last + i]
		for back in SEAM_ROWS:
			heights[last - back * w + i] += off * (1.0 - smoothstep(0.0, 1.0, float(back) / SEAM_ROWS))


## Stone cairns at the trail's bends, on the outside: you can see the next one from the last.
var cairns: Array = []
var towns: ClimbTowns
var alf_farm: AlfFarm
func _cairns() -> void:
	for i in range(1, TRAIL.size() - 1):
		var p: Vector3 = TRAIL[i]
		if p.y==-797. or p.y==-837.:continue
		var prev: Vector3 = TRAIL[i - 1]; var nxt: Vector3 = TRAIL[i + 1]
		var d0 := Vector2(p.x - prev.x, p.y - prev.y).normalized(); var d1 := Vector2(nxt.x - p.x, nxt.y - p.y).normalized()
		var out := (d0 - d1)                                                # (the outside of the bend)
		if out.length() < 0.2:
			out = Vector2(-d0.y, d0.x)
		out = out.normalized() * (TRAIL_W + 1.3)
		var at := Vector3(p.x + out.x, 0, p.y + out.y)
		if rebuilt(at.x, at.z): continue                                    # (Two Falls Camp and the city mark their own)
		at.y = land_face_y(at.x, at.z) - 0.075
		cairns.append(Paths.cairn(self, at, i))


# ------------------------------------------------------------------ the shape

static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new(); _noise.seed = 71; _noise.frequency = 0.012; _noise.fractal_octaves = 4
	return _noise


## The land's height at [x, z]: a massif rising north to the peak, falling away at the sides, joined to the
## town's terrain at the seam; then the trail, the pads and the gorges cut into it.
func height_at(x: float, z: float) -> float:
	var t := clampf((-z - 240.0) / 690.0, 0.0, 1.0)
	var h := 18.0 + t * 175.0 + noise().get_noise_2d(x, z) * 34.0 + absf(noise().get_noise_2d(x * 0.4 + 300.0, z * 0.4)) * 30.0
	h -= smoothstep(170.0, 255.0, absf(x)) * 150.0                            # the mountain falls away at its sides
	h += _eastern_summits(x, z)
	h -= smoothstep(-940.0, -995.0, z) * 160.0                               # and beyond the peak
	if z > -300.0 and terrain:                                                # the seam: into the town's terrain
		var k := smoothstep(-300.0, -244.0, z)
		h = lerpf(h, terrain.ground_y(x, -240.0), k)
	var bed:=AlfFarm.shape(x, z, shape(x, z, FORTRESS.grade(x,z,h)))
	var at:=Vector2(x,z)
	bed=SNOW_CITY.grade(x,z,bed)
	bed=CHICK_CAMP.grade(x,z,bed)
	bed=HIGH_LAKE.grade_backdrop(at,bed)
	if not HIGH_LAKE.BOUNDS.has_point(at): return MountGloomWharf.freight_clearance(x,z,PIT_COLISEUM.grade(x,z,MANSION.grade(x,z,BOOTS_CLUB.grade(x,z,CIRCUIT_DOCKS.grade(x,z,bed)))))
	var main_clear:=INF
	for i: int in Paths.upper_segments(at):
		if _bridged(i):continue
		var a:=Vector2(TRAIL[i].x,TRAIL[i].y)
		var b:=Vector2(TRAIL[i+1].x,TRAIL[i+1].y)
		main_clear=minf(main_clear,at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b)))
	main_clear=minf(main_clear,mine_spur_at(at).x)
	return MountGloomWharf.freight_clearance(x,z,FROSTBITE.grade(at,PIT_COLISEUM.grade(x,z,MANSION.grade(x,z,CIRCUIT_DOCKS.grade(x,z,_market_approach_grade(at,_mine_spur_approach_grade(at,HIGH_LAKE.grade(at,bed,main_clear))))))))


## Keep a walkable 4m-grid shoulder along the signed south bench. Exclude
## the shared market fork (x >= -45), the actual mine cut, and the steep
## Frostbite mountain itself; the new route runs below its southern face.
static func _mine_spur_approach_grade(p:Vector2,bed:float)->float:
	if p.x>=-45. or p.x<-179. or p.y<-807. or p.y>-727.:
		return bed
	var spur:=mine_spur_at(p)
	var shoulder:=1.-smoothstep(4.35,8.2,spur.x)
	shoulder*=smoothstep(-179.,-174.,p.x)*(1.-smoothstep(-50.,-45.,p.x))
	# Keep the final approach on the real mountain ABOVE the intact Falls
	# rail tunnel, not under its solid descending stone cheeks. Its crest
	# clears the crown; the road then descends gently to the original mouth.
	# The western Falls transfer is open before the actual cut begins
	# at x=-172. Never raise the hill into those rail air-envelope cells;
	# the overpass crosses farther east, where the real bore is carved.
	var rail:=HIGH_LAKE.sample(p,HIGH_LAKE.RAIL.TRACK)
	var transfer_keep:float=(1.-smoothstep(4.1,7.9,rail.x))*(1.-smoothstep(-172.,-169.8,p.x))
	shoulder*=1.-transfer_keep
	var graded:=lerpf(bed,spur.y,shoulder)
	# The existing mouth and loading lane are at exactly 160m. Feather
	# the descending roof path into the whole pad before its carved edge.
	var threshold:float=(1.-smoothstep(3.8,6.8,absf(p.y+800.)))*(1.-smoothstep(-165.,-160.,p.x))
	threshold*=smoothstep(-183.,-178.,p.x)
	return lerpf(graded,160.,threshold)


## The old hiking line crossed the higher market ramp's terrain cells.
## Separate the public hiking approach from the raised arcade without
## changing either entrance height or the mine spur. Keep the four-metre
## heightfield cells across the lower walking bench at their road datum.
static func _market_approach_grade(p:Vector2,bed:float)->float:
	if p.x < -58. or p.x > -14. or p.y < -775. or p.y > -728.:
		return bed
	var route:Array=[Vector3(-24.,144.4,-739.),Vector3(-40.,145.5,-743.),Vector3(-45.,146.,-754.),Vector3(-43.,149.,-765.)]
	var low:=HIGH_LAKE.sample(p,route)
	var raised:=HIGH_LAKE.sample(p,HIGH_LAKE.MARKET.SOUTH_JOIN[0])
	var bend:=1.-smoothstep(4.8,8.8,low.x)
	bend*=smoothstep(-775.,-769.,p.y)*(1.-smoothstep(-22.,-14.,p.x))
	# Near the fork both surfaces start at 149m. Beyond it retain the
	# arcade's higher grade where it is closer than the hiking lane.
	bend*=1.-smoothstep(0.3,3.6,low.x-raised.x)*smoothstep(.06,.22,raised.z)
	return lerpf(bed,low.y,bend)



## Raise two distinct summits out of the east face itself, not as detached
## scenery. Their footprints end before the climb, the Spires and Alf's farm.
## h is still sampled for both render and physics.
static func _eastern_summits(x: float, z: float) -> float:
	if x < 123.0 or x > 255.0:
		return 0.0
	var p := Vector2(x, z)
	var relief := 0.0
	for i in 2:
		var c := Vector2(198.0, -482.0) if i == 0 else Vector2(198.0, -772.0)
		var d := p - c
		var u := (d.x + d.y * (0.26 if i == 0 else -0.24)) / 58.0
		var v := d.y / (66.0 if d.y < 0.0 else 72.0)
		var radial := sqrt(u * u + v * v)
		if radial >= 1.0:
			continue
		var wedges := 0.95 + 0.10 * sin(atan2(v, u) * 5.0 + float(i) * 0.75)
		var knife := pow(maxf(0.0, 1.0 - radial * wedges), 0.84)
		var falloff := 1.0 - smoothstep(0.72, 1.0, radial)
		var rock := noise().get_noise_2d(x * 2.1 + 74.0, z * 2.2)
		relief += (knife * (118.0 if i == 0 else 150.0) + rock * 17.0 * radial) * falloff
	return relief * smoothstep(123.0, 144.0, x) * (1.0 - smoothstep(238.0, 255.0, x))


## The trail, the pads and the gorges, cut into any land at [x, z] of height [h] (the town's terrain uses this
## too, so the way up out of Summit Camp runs straight on).
static func shape(x: float, z: float, h: float) -> float:
	if z > -186.0:
		return h
	var p := Vector2(x, z)
	for key in PADS:                                                          # flat ground for the places
		var pd: Array = PADS[key]
		if key == "monastery": pd=[pd[0],pd[1],148.0,pd[3]]
		var dd := p.distance_to(Vector2(pd[0], pd[1]))
		if dd < pd[3] * 1.7:
			var k := 1.0 - smoothstep(pd[3], pd[3] * 1.7, dd)
			if dd < pd[3]:
				if key == "lantern_pass" or key == "monastery":
					return ClimbTowns.settlement_grade(p,pd[2],pd[2],key == "lantern_pass")
				return pd[2]
			h = lerpf(h, pd[2], k)
	for g in GORGES:                                                          # the gorges: deep, between the spires
		var a: Array = PADS[g[0]]; var b: Array = PADS[g[1]]
		var pa := Vector2(a[0], a[1]); var pb := Vector2(b[0], b[1])
		var tt := clampf((p - pa).dot(pb - pa) / (pb - pa).length_squared(), 0.0, 1.0)
		var dg := p.distance_to(pa.lerp(pb, tt))
		var inside: bool = p.distance_to(pa) > a[3] + 1.0 and p.distance_to(pb) > b[3] + 1.0
		if inside and dg < 16.0:
			h = minf(h, lerpf(a[2], b[2], tt) - 48.0 * (1.0 - smoothstep(6.0, 16.0, dg)))
	var best := INF; var ty := 0.0
	for i: int in Paths.upper_segments(p):
		if _bridged(i):
			continue
		var a2 := Vector2(TRAIL[i].x, TRAIL[i].y); var b2 := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t2 := clampf((p - a2).dot(b2 - a2) / (b2 - a2).length_squared(), 0.0, 1.0)
		var dd2 := p.distance_to(a2.lerp(b2, t2))
		if dd2 < best:
			best = dd2; ty = lerpf(TRAIL[i].z, TRAIL[i + 1].z, t2)
	var spur:=mine_spur_at(p)
	if spur.x<best:
		best=spur.x; ty=spur.y
	if best < TRAIL_W * 3.2:
		h = lerpf(h, ty, 1.0 - smoothstep(TRAIL_W, TRAIL_W * 3.2, best))
	return MountGloomWharf.gorge_height(x, z, SPIRES_GORGE.grade(x,z,h))


## The stretch of trail from point [i] that the rope bridges carry (not carved: it's over the gorges).
static func _bridged(i: int) -> bool:
	return (TRAIL[i].y == -576 and TRAIL[i + 1].y == -612) or (TRAIL[i].y == -797 and TRAIL[i + 1].y == -837)


static func mine_spur_at(p: Vector2) -> Vector2:
	var hit:=Vector2(INF,0.0)
	if p.x < -189. or p.x > -14. or p.y < -812. or p.y > -727.:return hit
	for i in MINE_SPUR.size()-1:
		var a:Vector3=MINE_SPUR[i];var b:Vector3=MINE_SPUR[i+1]
		var u:=Vector2(a.x,a.y);var v:=Vector2(b.x,b.y)-u
		var f:=clampf((p-u).dot(v)/v.length_squared(),0.,1.)
		var d:=p.distance_to(u+v*f)
		if d<hit.x:hit=Vector2(d,lerpf(a.z,b.z,f))
	return hit


## Is [x, z] on the trail or a pad (no trees)?
static func clear(x: float, z: float) -> bool:
	if AlfFarm.clear(x, z) or mine_spur_at(Vector2(x,z)).x<TRAIL_W*1.55:
		return true
	var p := Vector2(x, z)
	for key in PADS:
		var pd: Array = PADS[key]
		if p.distance_to(Vector2(pd[0], pd[1])) < pd[3] + 2.0:
			return true
	for i: int in Paths.upper_segments(p):
		var a := Vector2(TRAIL[i].x, TRAIL[i].y); var b := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < TRAIL_W * 1.8:
			return true
	return false


func ground_y(x: float, z: float) -> float:
	if rock:
		if z > -306.0 and FALLS.covers(x, z): return FALLS.ground_y(x, z)      # (Two Falls Camp has its own ground there,
		if z > -432.0 and z < -254.0 and CITY.covers(x, z): return CITY.ground_y(x, z)      # and Three Lantern City,
		if z > -614.0 and z < -480.0 and SADDLE.covers(x, z): return SADDLE.ground_y(x, z)      # and the saddle, with Lantern Pass on it,
		if x < 8.0 and z > -504.0 and z < -370.0 and MONK.covers(x, z): return MONK.ground_y(x, z)      # and the monks' forest)
		var gx := clampf((x - X0) * 0.5, 0.0, 259.999) + fine_x; var gz := clampf((z - Z0) * 0.5, 0.0, 379.999) + fine_z; var a: int = int(gz) * rock.w + int(gx); var s := gx - int(gx); var t := gz - int(gz)
		return lerpf(lerpf(fine[a], fine[a + 1], s), lerpf(fine[a + rock.w], fine[a + rock.w + 1], s), t)
	var fx := clampf((x - X0) / STEP, 0.0, w - 1.001); var fz := clampf((z - Z0) / STEP, 0.0, d - 1.001)
	var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j
	return lerpf(lerpf(heights[j * w + i], heights[j * w + i + 1], u), lerpf(heights[(j + 1) * w + i], heights[(j + 1) * w + i + 1], u), v)


## Exact piecewise triangular surface drawn by _mesh, for wide timber decks
## and materials laid a few centimeters above the real ground.
func land_face_y(x:float,z:float)->float:
	if rock:
		if z > -306.0 and FALLS.covers(x, z): return FALLS.ground_y(x, z)
		if z > -432.0 and z < -254.0 and CITY.covers(x, z): return CITY.ground_y(x, z)
		if z > -614.0 and z < -480.0 and SADDLE.covers(x, z): return SADDLE.ground_y(x, z)
		if x < 8.0 and z > -504.0 and z < -370.0 and MONK.covers(x, z): return MONK.ground_y(x, z)
		var gx := clampf((x - X0) * 0.5, 0.0, 259.999) + fine_x; var gz := clampf((z - Z0) * 0.5, 0.0, 379.999) + fine_z; var o: int = int(gz) * rock.w + int(gx); var s := gx - int(gx); var t := gz - int(gz); var n: int = rock.w
		return fine[o] + (fine[o + 1] - fine[o]) * s + (fine[o + n] - fine[o]) * t if s + t <= 1.0 else fine[o + n + 1] + (fine[o + n] - fine[o + n + 1]) * (1.0 - s) + (fine[o + 1] - fine[o + n + 1]) * (1.0 - t)
	var fx:=clampf((x-X0)/STEP,0.0,w-1.001)
	var fz:=clampf((z-Z0)/STEP,0.0,d-1.001)
	var i:=int(fx); var j:=int(fz); var u:=fx-i; var v:=fz-j
	var a:=j*w+i
	if u+v<=1.0:
		return heights[a]+(heights[a+1]-heights[a])*u+(heights[a+w]-heights[a])*v
	return heights[a+1+w]+(heights[a+w]-heights[a+1+w])*(1.0-u)+(heights[a+1]-heights[a+1+w])*(1.0-v)


## Is this one of the places that have ground of their own, set into the mountain?
static func rebuilt(x: float, z: float) -> bool: return z > -306.0 and FALLS.covers(x, z) or z > -432.0 and z < -254.0 and CITY.covers(x, z) or z > -614.0 and z < -480.0 and SADDLE.covers(x, z) or x < 8.0 and z > -504.0 and z < -370.0 and MONK.covers(x, z)


## How high the mountain was there before anything was set into it. (Fengxi's board game still has the old city on it: story/fengxi_tabletop_mirror_review.gd.)
func former_y(x: float, z: float) -> float: return CITY.mountain(x, z) if rock else land_face_y(x, z)


## Where a pad is (on its ground).
static func pad(key: String) -> Vector3:
	if key == "lantern_pass": return Vector3(-99.0, 96.6, -553.4)                       # (up on the saddle: PADS has the shelf it stood on, which is still there)
	var pd: Array = PADS[key]
	return Vector3(pd[0], pd[2], pd[1])


## The trail's length (m), end to end, bridges and all.
static func trail_length() -> float:
	var l := 0.0
	for i in TRAIL.size() - 1:
		l += Vector3(TRAIL[i].x, TRAIL[i].z, TRAIL[i].y).distance_to(Vector3(TRAIL[i + 1].x, TRAIL[i + 1].z, TRAIL[i + 1].y))
	return l


## Only the upper hiking path's visual ink is broken up. Keep painted
## fortress/yards and all trail grade, collision, and planting rules.
static func _trail_wear(x:float,z:float)->float:
	var old:=Paths.weight(x,z)
	var worn:=old
	if old>0.0 and old<1.0:
		var scuff:=sin(x*.17+z*.49)*.52+sin(x*.55-z*.23)*.34+sin(x*1.73+z*.88)*.14
		worn=clampf(old-.11*sin(old*PI)+scuff*.19*sin(old*PI),0.0,1.0)
	# Paint the public mine and relocated camp trails onto the same terrain.
	var mine_wear := .92*(1.-smoothstep(2.75,5.15,mine_spur_at(Vector2(x,z)).x))
	return maxf(PIT_COLISEUM.ink(Vector2(x,z)),maxf(CHICK_CAMP.ink(Vector2(x,z)),maxf(mine_wear,maxf(maxf(worn*(1.-HIGH_LAKE.retired_road_mask(Vector2(x,z))),FORTRESS.path_ink(x,z)),CIRCUIT_DOCKS.ink(Vector2(x,z))))))


func _mesh() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in d:
		for i in w:
			# Alpha is Terrain's geothermal channel, not opacity. The
			# upper mountain is cold; Gloom's soot is independent.
			var at:=Vector2(X0+i*STEP,Z0+j*STEP)
			st.set_color(Color(maxf(maxf(FROSTBITE.ink(at),MANSION.ink(at)),maxf(SNOW_CITY.ink(at),maxf(BOOTS_CLUB.ink(at),maxf(maxf(_trail_wear(at.x,at.y),HIGH_LAKE.trail_ink(at)),HIGH_LAKE.wet_stone(at)*.55)))),
				Paths.scorch(at.x,at.y),0.0,0.0))
			st.add_vertex(Vector3(X0 + i * STEP, heights[j * w + i], Z0 + j * STEP))
	for j in d - 1:
		for i in w - 1:
			var a := j * w + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + w)
			st.add_index(a + 1); st.add_index(a + w + 1); st.add_index(a + w)
	st.generate_normals()
	return st.commit_to_arrays()


## Extend the look of the high ridge beyond its playable heightfield. Follow
## the exact edge samples and normals, then drop into non-walkable rock ribs.
## Leaving the existing grid alone preserves the many authored connections
## (mine, ferry and farm) while hiding the straight survey-grid silhouette.
func _add_outer_spurs(surface: Array) -> void:
	var heights_3d: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
	# SurfaceTool may reorder indexed vertices when it generates normals.
	# Gather the geometric boundary by grid coordinates, not buffer order.
	var grid := PackedInt32Array()
	grid.resize(w * d)
	for i in heights_3d.size():
		var p := heights_3d[i]
		var x := roundi((p.x - X0) / STEP)
		var z := roundi((p.z - Z0) / STEP)
		grid[z * w + x] = i
	var edge := PackedInt32Array()
	for j in range(d - 1, 0, -1):
		edge.append(grid[j * w])
	for i in w:
		edge.append(grid[i])
	for j in range(1, d):
		edge.append(grid[j * w + w - 1])
	# West shoulder, north cirque and east shoulder, each split for view culling.
	# The corner directions agree between adjacent patches.
	for a in range(0, edge.size() - 1, 48):
		var b := mini(a + 48, edge.size() - 1)
		var patch := _spur_patch(edge.slice(a, b + 1), heights_3d, normals, colors)
		var piece := MeshInstance3D.new()
		piece.name = "OuterRockRibs%d" % a
		piece.mesh = patch
		piece.material_override = Terrain.land_material()
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)


func _spur_patch(edge: PackedInt32Array, verts: PackedVector3Array,
		normals: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	const SHELVES := [0.0, 0.08, 0.25, 0.52, 0.77, 1.0]
	const SINK := [0.0, 0.09, 0.31, 0.52, 0.73, 1.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in SHELVES.size():
		for index in edge:
			var p := verts[index]
			var side := signf(p.x) * smoothstep(155.0, 260.0, absf(p.x))
			var north := 1.0 - smoothstep(Z0, Z0 + 84.0, p.z)
			var spread := Vector3(side, 0.0, -north).normalized()
			var chain := p.z + p.x * (1.5 * north)
			var cut := pow(absf(sin(chain * 0.032 + sin(chain * 0.010) * 1.3)), 3.0)
			var rock := noise().get_noise_2d(p.x + 142.0, p.z - 26.0)
			var lee := maxf(0.0, spread.x)
			var crown := maxf(_horn(p.z, -490.0, 42.0) * 36.0,
				maxf(_horn(p.z, -690.0, 53.0) * 66.0, _horn(p.z, -852.0, 44.0) * 48.0)) * lee
			var skirt := 52.0 + lee * 21.0 + cut * 33.0 + rock * 24.0 + crown * 0.26
			# The roots taper into the existing lower mountains at Summit Camp.
			skirt *= lerpf(0.10, 1.0, 1.0 - smoothstep(Z1 - 126.0, Z1, p.z))
			var v: Vector3 = p + spread * (skirt * SHELVES[layer])
			var foot := -93.0 + 24.0 * cut + rock * 18.0
			var strata := sin(chain * 0.081 + float(layer) * 0.72) * 7.0
			v.y = lerpf(p.y, minf(foot, p.y - 13.0), SINK[layer]) + strata * sin(PI * SHELVES[layer])
			# Three high horns on the east horizon, not a second walkable route.
			var ridge := 1.0 - smoothstep(0.06, 0.48, absf(SHELVES[layer] - 0.52))
			v.y += crown * ridge
			st.set_color(colors[index].lerp(Color(0, 0, 0, 0), minf(SHELVES[layer] * 4.0, 1.0)))
			st.add_vertex(v)
	var width := edge.size()
	for layer in SHELVES.size() - 1:
		for i in width - 1:
			var a := layer * width + i
			var b := a + width
			st.add_index(a); st.add_index(b); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	st.generate_normals()
	var arrays := st.commit_to_arrays()
	var face_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var seam := {}
	for i in edge:
		seam[verts[i]] = normals[i]
	var patch_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in patch_verts.size():
		if seam.has(patch_verts[i]):
			face_normals[i] = seam[patch_verts[i]]
	arrays[Mesh.ARRAY_NORMAL] = face_normals
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return patch


static func _horn(z: float, center: float, half_width: float) -> float:
	var d_: float = (z - center) / (half_width * (1.0 if z < center else 1.45))
	return pow(maxf(0.0, 1.0 - absf(d_)), 0.82)


## Snowy pines, bushes and rocks over the slopes (never on the trail or the pads), thinning out up high.
func _plant() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 91
	var kinds := {"pines": [], "bush_snow": [], "boulders": [], "rocks_b": [], "rocks_d": []}
	for k in 3200:
		var x := rng.randf_range(X0 + 10, X1 - 10); var z := rng.randf_range(Z0 + 10, Z1 - 10)
		if clear(x, z):
			continue
		var y := ground_y(x, z)
		var gx := ground_y(x + 2.0, z) - ground_y(x - 2.0, z); var gz := ground_y(x, z + 2.0) - ground_y(x, z - 2.0)
		if Vector2(gx, gz).length() > 2.6 or y < 0.0:
			continue
		var up := clampf((y - 20.0) / 170.0, 0.0, 1.0)                       # higher: fewer trees, more rock
		var r := rng.randf()
		var kind: String = "pines" if r < 0.55 * (1.0 - up * 0.8) else ("bush_snow" if r < 0.7 else ["boulders", "rocks_b", "rocks_d"][rng.randi() % 3])
		var hgt: float = {"pines": rng.randf_range(4.5, 8.0), "bush_snow": rng.randf_range(0.8, 1.6)}.get(kind, rng.randf_range(0.6, 2.4))
		var orientation := Basis(Vector3.UP, rng.randf() * TAU)
		# Reject after drawing the height and rotation to preserve the seeded
		# trees and rocks everywhere beyond the street and return walkway.
		if preload("res://scripts/ridge_main_street.gd").planting_clear(Vector2(x,z)):
			continue
		if HIGH_LAKE.clear_plants(Vector2(x,z)) or CIRCUIT_DOCKS.clear_plants(Vector2(x,z)) or CHICK_CAMP.clear_plants(Vector2(x,z)) or BOOTS_CLUB.clear(Vector2(x,z)) or SNOW_CITY.clear(Vector2(x,z)) or MANSION.clear(Vector2(x,z)) or PIT_COLISEUM.clear(Vector2(x,z)) or FROSTBITE.clear(Vector2(x,z)):
			continue
		if SADDLE.BOX.has_point(Vector2(x,z)) and SADDLE.covers(x,z) or MONK.BOX.has_point(Vector2(x,z)) and MONK.covers(x,z): continue         # (the saddle and the monks have trees of their own)
		kinds[kind].append([orientation, hgt, Vector3(x, y - hgt * 0.04, z)])
	for kind in kinds:
		var km := Terrain.kit_mesh(kind)
		if km.is_empty() or kinds[kind].is_empty():
			continue
		var transforms: Array[Transform3D] = []
		for e: Array in kinds[kind]:
			var at:Vector3=e[2]
			var scale:float=float(km[1])*float(e[1])
			if kind=="pines" and HIGH_LAKE.BOUNDS.has_point(Vector2(at.x,at.z)):
				var h:=land_face_y(at.x,at.z)
				var lo:=h;var hi:=h
				for off:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(.71,.71),Vector2(-.71,-.71)]:
					var y:=land_face_y(at.x+off.x,at.z+off.y)
					lo=minf(lo,y);hi=maxf(hi,y)
				if hi-lo>1.55 or hi-h>.86:continue
				at.y=h-(km[0] as Mesh).get_aabb().position.y*scale-.053
			transforms.append(Transform3D((e[0] as Basis).scaled(Vector3.ONE * scale), at))
		plants += transforms.size()
		# Keep the original broad horizontal cells, with independent elevation
		# cells so the mountain's stacked ledges do not render as one grove.
		preload("res://scripts/pine_render_chunks.gd").add_to(self, km[0], transforms, "Plants_" + kind, 160.0, 48.0)
