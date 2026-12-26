extends RefCounted
## Ordinary lowland road for real adventures, NOT the scripted Jade-town opening.
## Jade Valley/Bog are mild/green; do not emit snow bursts there.
const KEY := "snow_lowland_west_pass"
const FLAG := "--experimental-lowland-snow"
const ROUTE_A := Vector3(-42.0,-3.5,-7.0) # Valley.TRAIL stores x,z,y
const ROUTE_B := Vector3(-53.0,-8.0,-12.0)
const OPENING := Rect2(-134.0,-59.2,17.8,4.8)
const JADE_TOWN := Rect2(-140.7,-133.7,41.4,90.2)
const CORRIDOR := Rect2(-56.0,-12.5,17.0,14.0)
const SNOW_MIN := 0.18


static func windows(route: Array) -> Array:
	# Never relocate a zone based on a guess if the authored pass changes.
	for i in range(route.size()-1):
		if route[i] != ROUTE_A or route[i+1] != ROUTE_B: continue
		var a := Vector2(ROUTE_A.x,ROUTE_A.y)
		var b := Vector2(ROUTE_B.x,ROUTE_B.y)
		# Native source lane survey found the negative shoulder and nominal
		# center cut through the cliff. Positive offsets .65,1,1.45,2m
		# remained contiguous with <=.33m step. This is a new candidate,
		# not a relaxed clearance tolerance or guessed floor.
		var side := (b-a).normalized().orthogonal()
		var shift := side*1.32
		a+=shift;b+=shift
		var box := Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(a.x-b.x),absf(a.y-b.y))).grow_individual(0.,1.5,0.,1.5)
		return [{"key":"lantern_west_pass_snow_road","bounds":box,"center":a.lerp(b,.5),
			"axis":b-a,"jitter":Vector2.ZERO,"surface":"lowland_west_pass","narrow_stagger":true,"lane_offsets":[-.67,.68]}]
	return []


static func is_window(data: Dictionary) -> bool:
	return data.get("surface","") == "lowland_west_pass"


static func near(at: Vector3) -> bool:
	return at.is_finite() and CORRIDOR.has_point(Vector2(at.x,at.z))


static func authored_safe(data: Dictionary) -> bool:
	if not is_window(data): return false
	var bounds: Rect2 = data.bounds
	return CORRIDOR.encloses(bounds.grow(1.5)) and not bounds.grow(2.0).intersects(OPENING) \
		and not bounds.grow(2.0).intersects(JADE_TOWN)


static func flag_enabled() -> bool:
	var args:=OS.get_cmdline_user_args()
	if "--full-world-startup-reference" in args:return FLAG in args
	return OS.has_feature("template") or DisplayServer.get_name()!="headless" or "--spawn-local-production-qa" in args or FLAG in args


static func actual_host(main: Node3D) -> bool:
	# No fixture or detached test producer may enroll a real zone.
	return flag_enabled() and is_instance_valid(main) and main.get_script()!=null \
		and main.get_script().resource_path=="res://scripts/main.gd"


static func actual_windows(main: Node3D) -> Array:
	if not actual_host(main): return []
	var valley: Script = load("res://scripts/valley.gd")
	return windows(valley.pass_trail())


static func story_allows(chapter) -> bool:
	# If an authentic opening chapter has enrolled its initial ambush,
	# ordinary lowland packs must not compete with that chapter.
	return chapter == null or chapter.stage() != "initial_ambush"


static func provider(main: Node3D, at: Vector3) -> Node3D:
	if not actual_host(main) or not near(at) or not is_instance_valid(main.level):return null
	var terrain = main.level.terrain
	if not is_instance_valid(terrain) or not terrain.is_inside_tree():return null
	var piece = terrain.set_in(at.x,at.z)
	if piece==null:return null
	match String(piece.resource_path):
		"res://scripts/world/lower_slopes.gd":
			return terrain.get_node_or_null("LowerSlopes")
		"res://scripts/world/lantern_land.gd":
			if is_instance_valid(main.level.town):return main.level.town.get_node_or_null("LanternLand")
	return null


static func ground_owner(main: Node3D, at: Vector3) -> Node3D:
	var land := provider(main,at)
	return land.get_node_or_null("Ground") if is_instance_valid(land) and land.is_inside_tree() else null


static func nominal_y(main: Node3D, at: Vector3) -> float:
	var land:=provider(main,at)
	if not is_instance_valid(land):return INF
	if not is_instance_valid(ground_owner(main,at)) and not (land.has_meta("cell_stream") and is_instance_valid(land.get_meta("cell_stream"))):return INF
	return float(main.level.terrain.ground_y(at.x,at.z))


static func snow_at(land: Node3D, at: Vector3) -> bool:
	# BakedLand.build / Works land expose the actual ground grid and snow.
	# A missing or non-snow layer is a reason to withhold emergence.
	if not is_instance_valid(land) or not land.has_meta("land"):return false
	var data = land.get_meta("land")
	if data==null or not ("g" in data):return false
	var grid = data.g
	if grid==null or not grid.box().has_point(Vector2(at.x,at.z)):return false
	var snow: PackedFloat32Array = grid.lies.get("snow",PackedFloat32Array())
	if snow.size()!=grid.w*grid.d:return false
	var wet: PackedFloat32Array = grid.lies.get("wet",PackedFloat32Array())
	return grid.read(snow,at.x,at.z)>=SNOW_MIN and (wet.size()!=snow.size() or grid.read(wet,at.x,at.z)<.4)


static func snowy(main: Node3D, at: Vector3) -> bool:
	return snow_at(provider(main,at),at)
