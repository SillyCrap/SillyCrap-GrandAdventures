extends Node3D
class_name Dressing
## The world's furniture from the kit packs, set down round the mountain once everything else is built:
## market stalls, carts, wells and lantern posts in the towns; cherry trees, bamboo and flowers on the sunny
## terraces; the cargo dock's gear at Cloud Dock; a campsite on the way down to Jade Valley; signposts where
## the roads part; the boxing ring, the champion's belt and the treasure at the bear's summit; and the bee
## cave's honey stalactites, mushrooms and the Queen Bee's honeycomb throne.
## Every piece is only put down where it fits: nothing solid where it would stand, and the ground under its
## corners near enough level. If a spot's taken it tries a little way round, then gives up (and says so).

const JADE_IMPORTED_ROOMS := preload("res://scripts/visual/jade_sunny_interiors.gd")
const WALKING_ROUTES := preload("res://scripts/walking_routes.gd")
const JADE_BOG_GATE := [Vector2(-151.0, -60.0), Vector2(-133.0, -60.0)]
const JADE_DOCK_RAMP := [Vector2(-132.0, -47.0), Vector2(-132.0, -35.0)]

var main
var placed := {}                    # kit name -> how many went down (tests)
var skipped: Array = []             # [name, where] that found no room (tests, tuning)
var throne: Node3D
var bee_decoration: Node3D
var drips: WaterFx                  # honey dripping off the stalactites (tests)


func build(main_) -> Dressing:
	main = main_
	name = "Dressing"
	return self


## Lay everything out (once the level's in the tree, so the free-space checks see it).
func lay() -> void:
	var lv = main.level
	if main.sun:
		main.sun.light_cull_mask &= ~(1 << (Valley.CAVE_LAYER - 1))      # (no sunshine in the bee cave)
	_town(lv)
	_sunny(lv)
	_cloud_dock()
	_trail(lv)
	_valley()
	_summit()
	_bee_cave(lv)
	if bee_decoration:
		Valley._mark_bee_cave_lighting(bee_decoration)
	Valley.cave_layers(self)


# ------------------------------------------------------------------ placing

## [what] at [at] (y: roughly where the ground is), turned [yaw], [size] across, if it fits there (or close by).
func put(what: String, at: Vector3, yaw := 0.0, size := 2.0, solid := "box", sink := 0.0) -> Node3D:
	for off in [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5),
			Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
		var p: Vector3 = at + off
		var g = _ground(p)
		if g == null:
			continue
		p.y = g
		var n := Kit.place(self, what, p - Vector3(0, sink, 0), yaw, size, solid)
		if n == null:
			return null
		if _fits(n, p):
			placed[what] = placed.get(what, 0) + 1
			return n
		n.free()
	skipped.append([what, at])
	return null


## The ground under [p]: the first thing solid looking down from a little above it.
func _ground(p: Vector3):
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 16.0)
	var hit := space.intersect_ray(q)
	return hit.position.y if hit else null


## Does [n] (just put down at [p]) stand clear of everything solid, on near-level ground?
func _fits(n: Node3D, p: Vector3) -> bool:
	var box := _box(n)
	if box.size == Vector3.ZERO:
		return true
	if _in_patrol_lane(box) or _in_jade_footway(box):
		return false
	var space := get_world_3d().direct_space_state
	var ex := []
	if n is CollisionObject3D:
		ex.append(n.get_rid())
	# clear of walls, stalls, posts (a box over its footprint, from a little above the ground to head height)
	var shape := BoxShape3D.new()
	shape.size = Vector3(box.size.x * 0.8, minf(box.size.y, 2.2) - 0.3, box.size.z * 0.8)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = shape; q.exclude = ex
	q.transform = Transform3D(n.global_basis.orthonormalized(), Vector3(box.get_center().x, p.y + 0.3 + shape.size.y * 0.5, box.get_center().z))
	for h in space.intersect_shape(q, 4):
		if h.collider is StaticBody3D or h.collider is AnimatableBody3D:
			return false
	# the corners on the ground (not hanging over a drop)
	for c in [Vector3(-0.4, 0, -0.4), Vector3(0.4, 0, -0.4), Vector3(-0.4, 0, 0.4), Vector3(0.4, 0, 0.4)]:
		var w: Vector3 = box.get_center() + n.global_basis.orthonormalized() * (c * Vector3(box.size.x, 0, box.size.z))
		var r := PhysicsRayQueryParameters3D.create(Vector3(w.x, p.y + 1.5, w.z), Vector3(w.x, p.y - 1.5, w.z), 0xFFFFFFFF, ex)
		var hit := space.intersect_ray(r)
		if not hit or absf(hit.position.y - p.y) > 0.7:
			return false
	return true


## Would something this big here be in the Honey Patrol wagon's way (its route down the street and back)?
func _in_patrol_lane(box: AABB) -> bool:
	var pt = main.folk.patrol if main.folk and "patrol" in main.folk else null
	if pt == null:
		return false
	var c := Vector2(box.get_center().x, box.get_center().z)
	var reach: float = pt.WIDE * 0.5 + maxf(box.size.x, box.size.z) * 0.5 + 0.3
	var loop: Array = pt.LOOP
	for i in loop.size():
		var a := Vector2(loop[i].x, loop[i].z); var b := Vector2(loop[(i + 1) % loop.size()].x, loop[(i + 1) % loop.size()].z)
		var t := clampf((c - a).dot(b - a) / maxf(0.001, (b - a).length_squared()), 0.0, 1.0)
		if c.distance_to(a.lerp(b, t)) < reach:
			return true
	return false


# Relocate only dressing that intrudes on the lane; the underlying gates,
# structures and terrain are unmodified. Use a world-space footprint.
func _in_jade_footway(box: AABB) -> bool:
	var c := Vector2(box.get_center().x, box.get_center().z)
	var radius := Vector2(box.size.x, box.size.z).length() * 0.5
	if not Rect2(-151.0, -121.0, 61.0, 86.0).grow(radius + 2.0).has_point(c):
		return false
	for path in [WALKING_ROUTES.CITY_CROSSING, WALKING_ROUTES.FOREST, JADE_BOG_GATE, JADE_DOCK_RAMP]:
		var reach := radius + (1.45 if path == JADE_BOG_GATE or path == JADE_DOCK_RAMP else 1.12)
		for i in path.size() - 1:
			var foot := Geometry2D.get_closest_point_to_segment(c, path[i], path[i + 1])
			if foot.distance_to(c) < reach:
				return true
	return false


## [n]'s size and middle, in the world (axis-aligned to its own turn: x across, z along).
func _box(n: Node3D) -> AABB:
	var lo := Vector3(INF, INF, INF); var hi := -lo
	var inv := n.global_basis.orthonormalized().inverse()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb := m.get_aabb()
		for k in 8:
			var w: Vector3 = m.global_transform * bb.get_endpoint(k)
			var l: Vector3 = inv * (w - n.global_position)
			lo = lo.min(l); hi = hi.max(l)
	if lo.x == INF:
		return AABB()
	var mid: Vector3 = n.global_position + n.global_basis.orthonormalized() * ((lo + hi) * 0.5)
	return AABB(mid - (hi - lo) * 0.5, hi - lo)


# ------------------------------------------------------------------ the places

## The town (the snowy side): lantern posts down the main street, the market by the plaza, a well, a cart.
func _town(_lv) -> void:
	for z in [24.0, 33.0, 42.0, 51.0]:
		put("lantern_post", Vector3(-5.7, 0, 32.08) if z == 33.0 else Vector3(-4.6, 0, z), PI * 0.5, 0.8, "box")
		put("lantern_post", Vector3(4.6, 0, z + 4.5), -PI * 0.5, 0.8, "box")
	put("stall_veg", Vector3(-7.5, 0, 26.0), PI * 0.5, 3.0)
	put("stall_red", Vector3(10.45, 1.86, 34.3), -PI * 0.5, 2.6)
	put("market_goods", Vector3(-7.5, 0, 30.0), 0.4, 2.0)
	put("hand_cart", Vector3(7.0, 0, 44.0), 1.2, 2.6)
	put("well", Vector3(6.8, 0, 51.0), 0.3, 2.2)                        # (clear of where the rat kids play)
	put("wash_tub", Vector3(6.8, 0, 28.0), 0.0, 0.9)
	put("signpost", Vector3(-15.5, 0, 2.5), PI * 0.25, 1.2, "box")          # (the way down to Jade Valley)
	put("signpost", Vector3(14.0, 0, 20.0), -PI * 0.3, 1.2, "box")           # (out to the river and the terraces)


func _by_a_fall(lv, at: Vector3) -> bool:
	if lv == null or not ("terraces" in lv) or lv.terraces == null:
		return false
	for f in lv.terraces.falls:
		var base: Vector3 = f.global_position + Vector3(-2.4, 0, 0)
		if Vector2(at.x - base.x, at.z - base.z).length() < 5.5:
			return true
	return false


## The terraces, round on the sunny side: blossom, bamboo, flowers; a pavilion up top; washing out to dry.
func _sunny(_lv) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 31
	var plants := [["cherry_tree", 4.0], ["bamboo", 2.4], ["flower_bush", 2.0], ["grass_patch", 2.2], ["flower_patch", 2.2]]
	for t in Terraces.TIERS:
		for k in 4:
			var pl: Array = plants[rng.randi() % plants.size()]
			var at := Vector3(rng.randf_range(t[0] + 2.0, t[2] - 2.0), t[4], rng.randf_range(t[1] + 2.0, t[3] - 2.0))
			if _by_a_fall(_lv, at):
				continue                                                      # (not in a waterfall's pool)
			put(pl[0], at, rng.randf() * TAU, pl[1], "")                    # (plants you walk through: no big blocks)
	var top: Array = Terraces.TIERS[Terraces.TIERS.size() - 1]
	put("pavilion", Vector3((top[0] + top[2]) * 0.5, top[4], (top[1] + top[3]) * 0.5), PI * 0.5, 5.0, "mesh")
	var t2: Array = Terraces.TIERS[1]
	put("laundry_line", Vector3((t2[0] + t2[2]) * 0.5, t2[4], t2[3] - 3.0), 0.0, 4.0, "box")
	put("garden_fence", Vector3(t2[0] + 4.0, t2[4], t2[1] + 3.0), 0.0, 3.5, "mesh")
	# (the water wheel is the river's own: in the water, by the bank)


## Cloud Dock's vessels, roofs and gangway are in CloudDock. Dress the edges, not the passenger lanes.
func _cloud_dock() -> void:
	var y: float = Ridge.PEAK[4]
	# Set the chandlery back to leave a through-lane from the new freight return.
	put("dock_shop", Vector3(60.80, y, -54.78), PI * 0.57, 3.6)
	put("bell_post", Vector3(55.8, y, -54.1), 0.0, 1.45)
	put("anchor_ropes", Vector3(63.25, y, -68.55), 0.6, 1.75, "")
	put("mooring_posts", Vector3(60.9, y, -67.6), 0.0, 1.25, "")
	put("crane_pulley", Vector3(64.25, y, -66.4), PI * 0.75, 1.4, "")


## Halfway down the west pass: somebody's camp, by the trail.
func _trail(lv) -> void:
	var c: Vector3 = Valley.CAMP                                       # (a clearing the valley's shaped for it)
	put("tent", c, 0.4, 2.8)
	put("cook_pot", c + Vector3(2.6, 0, 0.6), 0.0, 1.0)
	put("bedroll", c + Vector3(-2.2, 0, 1.0), 1.2, 1.4, "")
	put("backpack", c + Vector3(0.8, 0, 2.2), 2.0, 0.7)
	put("firewood", c + Vector3(3.4, 0, -1.4), 0.7, 1.2)
	put("signpost", Vector3(-48.5, -5.0, -1.0), PI, 1.2, "box")      # (on the trail: down to Jade Valley)
	var fire := OmniLight3D.new(); fire.light_color = Color(1.0, 0.6, 0.3); fire.light_energy = 1.6; fire.omni_range = 6.0
	fire.position = c + Vector3(2.6, 1.0, 0.6)
	add_child(fire)


## Jade Valley: market stalls and goods, a well, a cart, lantern posts, a couple of sunny houses, a water wheel.
func _valley() -> void:
	var y: float = Valley.Y
	var f: Array = Valley.FLOOR
	var cx: float = Valley.CITY.get_center().x                            # (the city's middle street)
	put("stall_veg", Vector3(cx - 8.0, y, -60.0), 0.0, 3.0)
	put("stall_red", Vector3(cx + 8.0, y, -60.0), PI, 2.6)
	put("market_goods", Vector3(cx - 4.0, y, -62.0), 0.8, 2.0)
	# The market well belongs to the west-side pocket, not the spine.
	put("well", Vector3(-127.0, y, -72.0), 0.0, 2.2)
	put("hand_cart", Vector3(cx + 12.0, y, -48.0), 2.2, 2.6)
	for z in [-50.0, -80.0, -110.0]:
		put("lantern_post", Vector3(cx - 3.0, y, z), 0.0, 0.8, "box")
		put("lantern_post", Vector3(cx + 3.0, y, z + 6.0), PI, 0.8, "box")
	# Keep the westbound forest-to-bog trail clear of the cottage and its collider.
	var cottage:=put("house_sunny", Vector3(Valley.CITY.position.x + 7.0, y, -111.0), PI * 0.5, 7.0)
	var tall_home:=put("house_sunny_tall", Vector3(f[2] - 9.0, y, -95.0), -PI * 0.5, 7.0)
	if cottage:
		JADE_IMPORTED_ROOMS.install(cottage.get_child(0) as Node3D,false)
	if tall_home:
		JADE_IMPORTED_ROOMS.install(tall_home.get_child(0) as Node3D,true)
	put("cherry_tree", Vector3(cx + 6.0, y, -88.0), 0.0, 4.5)
	put("cherry_tree", Vector3(cx - 7.0, y, -118.0), 1.0, 4.0)
	put("bamboo", Vector3(Valley.CITY.position.x + 2.0, y, -64.0), 0.0, 2.4)
	put("signpost", Vector3(-90.0, y, -40.0), -PI * 0.5, 1.2, "box")


## The bear's summit: the boxing ring where the fight is, the champion's belt on its stand, the treasure.
func _summit() -> void:
	var b: Vector3 = main.folk.by_name["The Bear"].home if main.folk and main.folk.by_name.has("The Bear") else MountainLevel.SUMMIT
	var ring := put("boxing_ring", b + Vector3(0, 0, 3.5), 0.0, 9.0, "", 0.35)
	if ring == null:                                                   # (it's the centrepiece: in it goes)
		ring = Kit.place(self, "boxing_ring", b + Vector3(0, -0.35, 3.5), 0.0, 9.0, "")
		placed["boxing_ring"] = 1
	var ring_physics = preload("res://scripts/bear_ring_collision.gd")
	ring_physics.install(ring)
	var bear = main.folk.by_name.get("The Bear") if main.folk else null
	if ring and bear:
		# His old ground-level home is under the solid canvas, close to the
		# back ropes. Seat him inside the arena before physics starts.
		var stand := ring.to_local(bear.home)
		if Rect2(-2.8,-4.0,6.4,6.9).has_point(Vector2(stand.x,stand.z)):
			stand.x = clampf(stand.x,-1.25,2.0)
			stand.z = clampf(stand.z,-2.45,1.43)
			stand.y = ring_physics.DECK_TOP + .07
			bear.home = ring.to_global(stand)
			bear.global_position = bear.home
			bear.target = bear.home
	var belt := put("champ_belt", b + Vector3(6.5, 0, -1.0), -0.5, 1.6)
	var finish = preload("res://scripts/bear_summit_dressing.gd")
	finish.weather_kit(ring, false)
	finish.weather_kit(belt, true)
	if main.folk and not main.folk.by_name.has("Ringside Rocco"):          # the referee, ringside
		var at := b + Vector3(5.5, 0.3, 8.0)
		main.folk._add({"name": "Ringside Rocco", "role": "referee", "model": "rat", "height": 0.95, "at": at,
			"voice": "rat", "pitch": 1.15, "roam": 2.0, "speed": 0.9})
	put("treasure_pile", b + Vector3(-5.5, 0, -2.0), 0.3, 3.2, "")
	preload("res://scripts/bear_summit_dressing.gd").summit(self, b)


## The bee cave: honey stalactites hanging from the roof, glowing mushroom clumps, the rope bridge out over the
## honey lake to the turtle, and the Queen Bee's honeycomb throne on the nest.
func _bee_cave(lv) -> void:
	var val = lv.valley if "valley" in lv else null
	if val == null:
		return
	var c: Vector3 = Valley.CAVE
	bee_decoration = Node3D.new()
	bee_decoration.name = "BeeCaveDressing"
	add_child(bee_decoration)
	drips = WaterFx.dripper(bee_decoration, "honey")
	for k in 6:
		var a := TAU * k / 6.0 + 0.3; var r := 17.0 if k % 2 else 11.0
		var st := Kit.place(bee_decoration, "honey_stalactites", Vector3.ZERO, a, 6.0, "")
		if st:
			var bb := _box(st)
			var anchor := Vector2(cos(a),sin(a))*r
			var ceiling := Valley.CHAMBER_FORMS.roof_surface(anchor)
			st.position = c + Vector3(anchor.x, ceiling - bb.size.y + 0.5, anchor.y)
			placed["honey_stalactites"] = placed.get("honey_stalactites", 0) + 1
			for j in 3:                                                  # honey gathering at the tips, dropping
				var tip: Vector3 = st.position + Vector3(randf_range(-1.2, 1.2), 0.25, randf_range(-1.2, 1.2))
				drips.add_drip(tip, c.y + (0.14 if Vector2(tip.x - c.x, tip.z - c.z).length() < 13.0 else 0.02), randf_range(2.5, 5.0))
	for k in 5:
		var a := TAU * k / 5.0 + 0.9
		var mushroom := put("cave_mushrooms", c + Vector3(cos(a) * 22.0, 0, sin(a) * 22.0), a, 3.0, "")
		if mushroom:
			mushroom.reparent(bee_decoration)
	throne = Kit.place(bee_decoration, "honey_throne", val.nest + Vector3(0, -0.4, 0), PI, 2.4, "")
	if throne:
		placed["honey_throne"] = 1
		var comb = val.cave_chamber.get_node_or_null("Comb")
		if comb:
			comb.visible = false
