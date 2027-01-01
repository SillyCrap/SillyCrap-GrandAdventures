extends Node3D
## Three Lantern City (docs/WORLD_ROUTE.md, stop 7; docs/three-lantern-city.md): puts it all into the game, and answers for it.
## What's where: city_land.gd (the ground and the river), city_town.gd (the houses, the streets, the walls and the bridges), city_yard.gd (Barrel Alley, and what hangs over the streets),
## city_brewery.gd (the flume and the fountain), city_sights.gd (the spring with its three lanterns, the high bridge), city_folk.gd (who lives there), city_life.gd (what they get up to).
##
## The ground's always there. The houses go up when somebody comes near (LEAD), one a frame, the ones that hold you up (streets, bridges, walls) first and then the nearest;
## until then you see them all from far off as one light thing (city_town.gd, FAR). high_mountain.gd puts this up; the land's set into it: tools/land/open_mountain.gd.
##
## The monks' forest over the city is still the old one: snow_city.gd plants it (_forest). It goes when the forest's rebuilt.

const LAND := preload("res://scripts/world/city_land.gd")
const TOWN := preload("res://scripts/world/city_town.gd")
const DRESSING := ["res://scripts/world/city_over.gd", "res://scripts/world/city_yard.gd", "res://scripts/world/city_brewery.gd", "res://scripts/world/city_sights.gd"]      # what goes on, over and between the houses, once they stand
const SITE := "three_lantern_city"
const HERE := Rect2(-92, -492, 252, 182)       # the town and the forest over it
const ARRIVAL := Vector2(121.0, -337.2)        # just inside the East Gate
const SITTERS := [Vector2(73.8, -408.8), Vector2(73.2, -404.6), Vector2(50.8, -408.2), Vector2(51.2, -404.4)]      # by the spring
const LEAD := 95.0                             # how near you've to be for it all to be put up
const LOW := 22.0                              # (from the bottom of Two Falls Camp you only see it: you've still to come up)
const HIGH := 130.0

var terrain: Node                              # the high mountain
var land: Node3D
var made := {}                                 # what's been built, by name
var vendor_spots := []                         # [[whose, where they stand, which way they look (degrees)], ...]
var meditation_spots: Array[Vector3] = []      # in the park, by the spring
var _resident := false
var _building := false
var _proxy: Node3D
var _poll := 0.0


static func point_near(at: Vector3) -> bool:
	return at.is_finite() and at.y >= LOW and at.y <= HIGH and HERE.grow(LEAD).has_point(Vector2(at.x, at.z))
func is_resident() -> bool: return _resident
func cold_checkpoint_sites() -> Array: return [] if _resident else [SITE]


## Ready for the game: all of it at once if anybody's going to wake up near it (or nobody knows where they will), else the ground and the view.
func prepare(ground: Node, interest: Dictionary,fixed:Dictionary={}) -> Node3D:
	name = "Three Lantern City"; terrain = ground
	var source=load("res://scripts/world/bound_fixed_land_qa.gd") if not fixed.is_empty() else null
	var full_proxy:Node3D=null
	if source!=null and source.full_choice(fixed):
		full_proxy=source.skyline(fixed)
		if not is_instance_valid(full_proxy):
			source.release(fixed.id);source=null;fixed={};interest={}
	land=source.shell(fixed) if source!=null else null
	var fixed_valid:=is_instance_valid(land)
	if not fixed_valid:
		if source!=null:source.release(fixed.id)
		if is_instance_valid(full_proxy):full_proxy.free();full_proxy=null;interest={}
		_ground()
	else:add_child(land)
	_fall_rock(); meditation_spots.assign(SITTERS.map(func(p): return on(p)))
	var arrival := Node3D.new(); arrival.name = "Arrival"; arrival.position = on(ARRIVAL, 0.0); add_child(arrival)
	if not fixed_valid and (interest.is_empty() or Array(interest.get("points", [])).any(func(at): return point_near(at))):
		for q in _steps(): q[1].call()
		_resident = true
	else:
		if is_instance_valid(full_proxy):_proxy=full_proxy
		elif fixed_valid and fixed.get("defer_far",false)==true and source.FAR_FLAG in OS.get_cmdline_user_args():
			_proxy=Node3D.new();_proxy.name="OriginalCityVistaPendingSourceQA";_proxy.set_meta("source_qa_far_deferred",true)
		else:_proxy = load(TOWN.FAR).show()
		add_child(_proxy)
	return self


## (What's behind the rock of the terraces isn't drawn.)
func _ground() -> void: land = LAND.put_up(); add_child(land); load("res://scripts/land_cover.gd").beneath(land)


## What the river comes down over, and the ice its spray has put on it (tools/land/sculpt_city_fall.py): part of the ground, so it's there from far off too.
func _fall_rock() -> void:
	var fine = load("res://scripts/visual/how_fine.gd"); var stone: ShaderMaterial = load("res://scripts/land/skin.gd").material(LAND.HOW, "", false, {"climate": true}); load("res://scripts/land/tread.gd").tell(stone)
	for name_ in ["rock", "ice"]:
		var body := StaticBody3D.new(); body.name = "Ground_fall_" + name_; body.add_to_group("land"); add_child(body); made["Fall_" + name_] = body
		var c := CollisionShape3D.new(); c.shape = load("res://assets/models/city_fall/%s_solid.res" % name_); body.add_child(c)
		for light: bool in ([true] if fine.lite else [false, true]):
			for q in load("res://assets/models/city_fall/%s%s.res" % [name_, "_light" if light else ""]).get_meta("blocks"):
				var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = stone if name_ == "rock" else load("res://scripts/world/falls_place.gd").ice(); body.add_child(m)
				if fine.lite: continue
				if light: m.visibility_range_begin = 60.0
				else: m.visibility_range_end = 60.0


## Only the town, for looking at (tools/look_at.gd and the like).
func build(_level, whole := true) -> Node3D:
	name = "ThreeLanternCity"
	if whole: _ground()
	_fall_rock()
	for q in TOWN.steps(self, LAND.ground_y, made): q[1].call()
	for path in DRESSING: for q in load(path).steps(self, LAND.ground_y, made): q[1].call()
	return self


func _process(dt: float) -> void:
	if _resident or _building or has_meta("source_qa_fixed_managed") or not is_instance_valid(_proxy): return
	_poll -= dt
	if _poll > 0.0: return
	_poll = 0.25; var host = get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing(): return
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and point_near(pet.global_position): _building = true; _hydrate.call_deferred(host); return


## The houses, one a frame: what holds you up first, then the nearest to whoever's coming.
func _hydrate(host: Node, source_assembly=null, native_step:Callable=Callable(), publish_folk:=true) -> void:
	if not is_instance_valid(host) or not is_inside_tree(): return
	var todo := _steps()
	while not todo.is_empty():
		var best := 0; var near := INF; var who: Array = host.all_pets().filter(func(p): return is_instance_valid(p) and not p.roster_dormant).map(func(p): return Vector2(p.global_position.x, p.global_position.z))
		for i in todo.size():
			var far := -1.0 if todo[i][2] == null else 1.0e6
			if todo[i][2] != null: for p: Vector2 in who: far = minf(far, p.distance_to(todo[i][2]))
			if far < near: near = far; best = i
		var next:Array=todo[best];var label:String=next[0]
		var cached:Node3D=null
		if source_assembly!=null and source_assembly.wanted(label):
			await source_assembly.await_row(label,self)
			if not is_instance_valid(host) or not is_inside_tree():return
		var stage_start:=Time.get_ticks_msec() if native_step.is_valid() else 0
		if source_assembly!=null and source_assembly.wanted(label):cached=source_assembly.materialize(label,LAND.ground_y)
		if is_instance_valid(cached):add_child(cached);made[label]=cached
		else:next[1].call()
		if native_step.is_valid():native_step.call(label+ (" [native assembly]" if is_instance_valid(cached) else ""),stage_start)
		todo.remove_at(best)
		await get_tree().process_frame
		if not is_instance_valid(host) or not is_inside_tree(): return
	if is_instance_valid(_proxy): _proxy.queue_free(); _proxy = null
	_resident = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(host) or not is_inside_tree(): return
	await load("res://scripts/upper_route_checkpoints.gd").install(host.level, [SITE])
	if publish_folk and is_instance_valid(host.folk): host.folk.install_snow_city_locals(self)
	_building = false


## All there is to do: [[what, func(), where (Vector2) or null: before anything else], ...]
func _steps() -> Array:
	var out := []; var spots := {}
	for h in TOWN.HOUSES + TOWN.BIG + TOWN.HUNG: spots[h[0]] = h[1]
	for q in TOWN.steps(self, LAND.ground_y, made): out.append([q[0], q[1], spots.get(q[0])])
	for path in DRESSING: for q in load(path).steps(self, LAND.ground_y, made): out.append([q[0], q[1], Vector2(1.0e5, 1.0e5)])      # (last, and in this order)
	return out


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
