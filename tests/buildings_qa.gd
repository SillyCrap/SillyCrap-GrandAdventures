extends SceneTree
## Walks somebody Casey's size (the biggest of the townsfolk who go indoors) into made-up buildings, up every stair, out
## on to the balcony, down the outside stairs, and over every bridge in a street.
##   godot --headless --path . --fixed-fps 60 --script res://tests/buildings_qa.gd -- seeds=1-4 style=all
const TALL := 1.75
const ROUND := 0.49                      # (npc.gd: height * 0.28)
var opt := {"seeds": "1-3", "style": "all", "lane": "1", "tall": "3,4,6"}
var failed := 0
var walked := 0
var MAKER
var world: Node3D
var who: CharacterBody3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: opt[kv[0]] = kv[1]
	create_timer(500.0).timeout.connect(quit.bind(2))
	_go.call_deferred()


func _go() -> void:
	MAKER = load("res://scripts/buildings/building_maker.gd")
	world = Node3D.new(); root.add_child(world)
	var ground := StaticBody3D.new(); var g := CollisionShape3D.new(); g.shape = WorldBoundaryShape3D.new(); ground.add_child(g); world.add_child(ground)
	who = CharacterBody3D.new(); var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = ROUND; cap.height = TALL; c.shape = cap; c.position.y = TALL * 0.5; who.add_child(c); world.add_child(who)
	who.floor_snap_length = 0.35; who.floor_max_angle = deg_to_rad(46.0)
	var ab: PackedStringArray = opt.seeds.split("-")
	for style in (MAKER.STYLES.keys() if opt.style == "all" else Array(opt.style.split(","))):
		for s in range(int(ab[0]), int(ab[-1]) + 1):
			var n: Node3D = MAKER.make({"style": style, "seed": s}); world.add_child(n)
			await _building(n, "%s %d" % [style, s])
			_hiding(n, "%s %d" % [style, s])
			n.free()
	for tall in (opt.tall.split(",", false) as Array).map(func(q): return int(q)):
		for style in ["shop", "teahouse", "pagoda", "roundhouse", "house"]:
			var n: Node3D = MAKER.make({"style": style, "seed": tall, "storeys": tall, "walk_in": true, "shape": "plain", "balcony": true}); world.add_child(n)
			await _building(n, "%s of %d storeys" % [style, tall], tall)
			n.free()
	if opt.lane == "1":
		await _street()
	print("BUILDINGS %s: %d ways walked, %d blocked" % ["PASS" if failed == 0 else "FAIL", walked, failed])
	quit(1 if failed else 0)


func _building(n: Node3D, name: String, floors := 0) -> void:
	var p: Dictionary = n.get_meta("order") if n.has_meta("order") else {"walk_in": true, "open": false, "through": false, "balcony": false, "sides": 0, "storeys": 1}       # (one that draws itself)
	var route: PackedVector3Array = n.get_meta("route"); var spots: Dictionary = n.get_meta("sockets")
	if route.size() > 1 and p.walk_in and not p.open and not p.through:
		var out: String = await _walk(route)
		_note(name + ": in at the door" + (" and up the stairs" if route.size() > 4 else ""), out)
		var up := 0
		for l in n.get_meta("levels", []):
			if l.part == 0 and l.inside: up = maxi(up, l.floor)
		if floors > 0 and up < floors - 1:
			_note(name + ": stairs all the way to the top", "they stop at floor %d of %d" % [up + 1, floors])
		if out == "" and up > 0 and p.balcony:                       # from where the stairs came out
			var there := "balcony_%d" % up; var inside := "landing_%d" % up
			if spots.has(there) and spots.has(inside) and up == p.storeys - 1:
				var here := who.position; var past := -signf(here.z) * 0.35; var first := Vector3(here.x, here.y, past) if p.sides == 0 else here * Vector3(0.45, 1, 0.45); var via := Vector3(0, here.y, 0)
				if p.sides == 0: via = Vector3(spots[inside].x if absf(spots[inside].z) > absf(spots[inside].x) * 0.8 else 0.0, here.y, past)          # (round the rail they came up behind)
				_note(name + ": out on to the balcony", await _walk(PackedVector3Array([here, first, via, spots[inside], spots[there]])))
	if spots.has("stairs") and spots.has("stairs_top"):
		var top: Vector3 = spots.stairs_top
		_note(name + ": up the outside stairs", await _walk(PackedVector3Array([spots.stairs, top, Vector3(top.x, top.y, lerpf(top.z, 0.0, 0.42))])))


## What tells the renderer not to draw what's behind a house (building_maker.gd, _hides) mustn't be anywhere you can see through: a hundred and fifty looks at it from all round,
## and wherever that's in the way, the house has to be, near and far. And with a window out it mustn't be there at all.
func _hiding(n: Node3D, name: String) -> void:
	var near: MeshInstance3D = n.get_node_or_null("Near"); var it: OccluderInstance3D = near.get_node_or_null("Hides") if near else null
	if it == null: return
	var those := TriangleMesh.new(); those.create_from_faces(it.occluder.get_vertices()); var shown := []
	for m in [near.mesh, n.get_node("Far").mesh]: var t := TriangleMesh.new(); t.create_from_faces(m.get_faces()); shown.append(t)
	var dice := RandomNumberGenerator.new(); dice.seed = hash(name); var box: AABB = near.mesh.get_aabb(); var mid := box.get_center(); var big := box.size.length(); var wrong := ""; var slivers := 0
	for k in 150:
		var turn := dice.randf() * TAU; var eye := Vector3(mid.x + cos(turn) * big, box.position.y + dice.randf_range(1.0, box.size.y * 1.3), mid.z + sin(turn) * big)
		var way := (box.position + Vector3(dice.randf(), dice.randf(), dice.randf()) * box.size - eye).normalized()
		if those.intersect_ray(eye, way).is_empty(): continue
		if shown[0].intersect_ray(eye, way).is_empty(): wrong = "nothing's there, looking from %s along %s" % [eye, way]
		if shown[1].intersect_ray(eye, way).is_empty(): slivers += 1
	if slivers > 2: wrong = "from far off nothing's there, %d looks out of 150" % slivers       # (the plain one's eaves are straight: a hand's breadth under them is nothing, from there)
	_note(name + ": hides only what it's in front of", wrong)
	for body in n.find_children("*", "StaticBody3D", true, false):
		if body.get("panes") == null or body.panes.is_empty(): continue
		for q in body.loose:
			if body.panes.has(q.id): body.shatter(q); break
		body._process(0.05); _note(name + ": with a window out it hides nothing", "" if not it.visible else "it still does"); break


func _note(what: String, wrong: String) -> void:
	walked += 1
	if wrong != "":
		failed += 1
		print("BLOCKED %s: %s" % [what, wrong])


## From the first point to each of the others in turn, on foot. Says what went wrong, or nothing.
func _walk(path: PackedVector3Array) -> String:
	who.position = path[0] + Vector3(0, 0.05, 0); who.velocity = Vector3.ZERO
	await physics_frame
	for i in range(1, path.size()):
		var to := path[i]; var left := 60.0 + 26.0 * Vector2(to.x - who.position.x, to.z - who.position.z).length()
		while Vector2(to.x - who.position.x, to.z - who.position.z).length() > 0.16:
			var way := Vector3(to.x - who.position.x, 0, to.z - who.position.z).limit_length(1.0) * 4.0
			who.velocity = Vector3(way.x, who.velocity.y - 0.35 if not who.is_on_floor() else 0.0, way.z)
			who.move_and_slide()
			if who.is_on_wall() and who.is_on_floor():                      # (scripts/step_up.gd's little lift, which everybody has)
				var lift := who.global_transform.translated(Vector3(0, 0.34, 0))
				if not who.test_move(who.global_transform, Vector3(0, 0.34, 0)) and not who.test_move(lift, way * 0.06):
					who.position += Vector3(0, 0.34, 0) + way * 0.03
			left -= 1.0
			if left < 0.0:
				var what := ""
				for k in who.get_slide_collision_count():
					var h := who.get_slide_collision(k)
					if absf(h.get_normal().y) < 0.75 and what.length() < 90: what += " against %s %s facing %s" % [str(h.get_collider().get_parent().name) + " " + str(h.get_collider_shape().shape.size if h.get_collider_shape().shape is BoxShape3D else "hull"), h.get_position().snappedf(0.01), h.get_normal().snappedf(0.1)]
				return "stuck%s at %s on the way to point %d of %d, %s" % [what, who.position.snappedf(0.01), i, path.size() - 1, to.snappedf(0.01)]
			if int(left) % 8 == 0: await physics_frame
		if absf(who.position.y - to.y) > 0.6:
			return "at the wrong height by point %d: %.2f, not %.2f" % [i, who.position.y, to.y]
	return ""


func _street() -> void:
	var over := 0
	for s in range(1, 6):
		var here := Node3D.new(); world.add_child(here)
		MAKER.lane(here, PackedVector3Array([Vector3(-26, 0, 0), Vector3(26, 0, 0)]), s, ["teahouse", "shop"], 8.0, {"storeys": 3, "balcony": true, "sides": 0}.merged({"shape": "plain"} if s < 3 else {}), Callable(), {"bridges": 1.0})
		await process_frame
		await physics_frame
		for n: Node3D in here.get_children():
			if n.name.begins_with("Bridge"):
				var x: Vector3 = n.transform.basis.x; var ends: PackedVector3Array = n.get_meta("ends"); over += 1
				_note("street %d, %s" % [s, n.name], await _walk(PackedVector3Array([ends[0] - x * 0.5, ends[0], ends[1], ends[1] + x * 0.5])))
		here.free()
	if over < 3:
		_note("bridges in three streets", "only %d of them" % over)
