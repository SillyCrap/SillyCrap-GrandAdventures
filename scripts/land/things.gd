extends StaticBody3D
## The trees, rocks and bushes on a land: what's solid about them, and what they do when somebody bumps them. A knock sets a tree
## swinging and brings the snow off it; it whitens again in time.

const LIFE := preload("res://scripts/land/life.gd")
var land
var list := []                            # [kind, multimesh, the plain one, number in it, where, snow, bare for, how big it is now, how white]
var _by_shape := {}
var _shapes := {}
var _grid := {}                           # 8 m squares -> numbers in the list, for bushes and trees
var _snow := {}                           # 4 m squares -> the loose snow in them
var going := []                           # what's about to go: [which, in how long]
var bare := []                            # what's lost its snow and is waiting for more
var _t := 0.0
var fallen := 0                           # (tests)
var coming := []                          # trees whose snow is on its way down: [which, from, to, how far through, how much there is, who hit it from where]
const TWIG := preload("res://scripts/land/twig.gd")


func _ready() -> void: add_to_group("land"); add_to_group("land_things"); LIFE.wake(get_tree())
func next() -> int: return list.size()


func add(k: Dictionary, mm: MultiMesh, plain: MultiMesh, n: int, at: Transform3D, snow: float, mesh: Mesh) -> void:
	var me := list.size(); list.append([k, mm, plain, n, at, snow, 0.0, 1.0, snow])
	if k.has("trees") or k.has("bush"): _note(_grid, me, at.origin, 8.0)
	elif k.has("loose"): _note(_snow, me, at.origin, 4.0); return
	var solid: Variant = k.get("solid", ""); var s := at.basis.x.length()
	if solid is String and solid == "": return
	if solid is String:
		if not _shapes.has(mesh): _shapes[mesh] = mesh.create_convex_shape(true, false)
		if k.name in ["crag", "spire"]: if not _shapes.has([mesh]): _shapes[[mesh]] = mesh.create_trimesh_shape()
		_put(me, _shapes[[mesh]] if _shapes.has([mesh]) else _shapes[mesh], at)
	else:
		var key := snappedf(float(solid) * s, 0.05)
		if not _shapes.has(key): var c := CylinderShape3D.new(); c.radius = maxf(key, 0.05); c.height = 4.0; _shapes[key] = c
		_put(me, _shapes[key], Transform3D(Basis.IDENTITY, at.origin + Vector3.UP * 1.7))


static func _note(grid: Dictionary, me: int, at: Vector3, side: float) -> void:
	var c := Vector2i(floori(at.x / side), floori(at.z / side))
	if not grid.has(c): grid[c] = []
	grid[c].append(me)


func _put(me: int, shape: Shape3D, at: Transform3D) -> void:
	_by_shape[PhysicsServer3D.body_get_shape_count(get_rid())] = me; PhysicsServer3D.body_add_shape(get_rid(), shape.get_rid(), at)


## What the pets look for before they call smash_at.
func smash(_charged := false) -> bool: return false


func smash_at(charged: bool, where: Vector3, normal: Vector3) -> bool:
	var me := nearest(where, 1.6)
	if me < 0: return false
	knock(me, -normal * (1.3 if charged else 0.6)); return true


func nearest(where: Vector3, reach: float) -> int:
	var here := to_local(where); var best := -1; var least := reach; var c := Vector2i(floori(here.x / 8.0), floori(here.z / 8.0))
	for z in range(-1, 2):
		for x in range(-1, 2):
			for i in _grid.get(c + Vector2i(x, z), []): var d := Vector2(list[i][4].origin.x - here.x, list[i][4].origin.z - here.z).length(); if d < least and here.y > list[i][4].origin.y - 1.0: least = d; best = i
	return best


## Everything that grows within reach of a swing.
func around(where: Vector3, reach: float) -> Array:
	var here := to_local(where); var out := []; var c := Vector2i(floori(here.x / 8.0), floori(here.z / 8.0))
	for z in range(-1, 2):
		for x in range(-1, 2):
			for i in _grid.get(c + Vector2i(x, z), []):
				var t: Array = list[i]; if t[0].get("rock", false) or here.y < t[4].origin.y - 1.0 or here.y > t[4].origin.y + 6.0 or out.has(i): continue
				if Vector2(t[4].origin.x - here.x, t[4].origin.z - here.z).length() < reach + (0.0 if t[0].has("trees") else 0.35 * t[4].basis.x.length()): out.append(i)
	return out


## It shakes; and down comes what's on it.
func knock(i: int, shove: Vector3) -> void:
	var t: Array = list[i]; var at := to_global(t[4].origin); LIFE.poke(at, Vector3(shove.x, 0, shove.z)); var tree: bool = t[0].has("trees"); var s: float = t[4].basis.x.length(); var bits = load("res://scripts/effects/bits.gd")
	if is_inside_tree() and (t[5] < 0.15 or t[6] > 0.0) and not t[0].name in ["snag"] and not t[0].get("rock", false): bits.of(self).burst(at + Vector3.UP * (2.2 if tree else 0.5) * s, "leaf", Color("e79fb0") if t[0].name == "blossom" else Color("55703c"), 9 if tree else 6, Vector3.UP, Vector3.ONE * (1.4 if tree else 0.4) * s, 1.5)
	if tree: _down(i, shove); _twigs(i, shove)
	else: shed(i)


## A tree that's been hit: some of its snow comes down, from the top; hit it again, or hard, and the rest does.
func _down(i: int, shove: Vector3) -> void:
	var t: Array = list[i]; var most: float = t[5]; var now: float = t[8]
	if most < 0.15 or now < 0.05: return
	for q in coming: if q[0] == i: q[2] = 0.02; return
	var to := 0.02 if shove.length() > 0.9 or now < most * 0.6 else now * 0.45; coming.append([i, now, to, 0.0, shove]); t[6] = randf_range(60.0, 140.0); if not bare.has(i): bare.append(i)
	set_process(true)


## How high and how wide it is where its boughs are: [bottom of them, top, how far they reach].
static func _crown(t: Array) -> Vector3:
	var s: float = t[4].basis.x.length(); match t[0].name:
		"tall pine": return Vector3(9.0, 21.0, 3.4) * s
		"pine": return Vector3(1.2, 9.0, 2.4) * s
	return Vector3(1.6, 4.0, 1.7) * s


func _coming(q: Array, dt: float) -> bool:
	var t: Array = list[q[0]]; var secs := 0.9 if t[0].name == "tall pine" else 0.65; var was: float = q[3]; q[3] = minf(was + dt / secs, 1.0); _white(t, lerpf(q[1], q[2], q[3])); if not is_inside_tree(): return q[3] >= 1.0
	var c := _crown(t); var at := to_global(t[4].origin); var bits = load("res://scripts/effects/bits.gd").of(self); var fx := get_tree().get_first_node_in_group("snowfx"); var much: float = clampf((q[1] - q[2]) * 1.6, 0.05, 1.0)
	for k in maxi(1, int(26.0 * much * dt / secs + randf())):
		var a := randf() * TAU; var h := lerpf(c.y, c.x, clampf(q[3] + randf_range(-0.2, 0.2), 0.0, 1.0)); var far := c.z * randf_range(0.25, 1.0) * lerpf(0.35, 1.0, (c.y - h) / maxf(c.y - c.x, 0.1)); var big := randf_range(0.10, 0.34)
		bits.throw(at + Vector3(cos(a) * far, h, sin(a) * far), Vector3(cos(a) * 0.5, randf_range(-0.8, 0.0), sin(a) * 0.5), Vector3(big, big * 0.7, big), Color(0.93, 0.955, 0.99), "snow")
	if fx and int(was * 4.0) != int(q[3] * 4.0): fx.puff(at + Vector3.UP * lerpf(c.y, c.x, q[3]), 0.7 + 0.9 * much)
	if q[3] < 1.0: return false
	var way := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(); way = (way - Vector3(q[4].x, 0, q[4].z).normalized() * 0.8).normalized()      # (mostly on whoever it was)
	load("res://scripts/snow/snow.gd").fall(self, at + way * clampf(c.z * 0.55, 0.9, 1.6) + Vector3.UP * 1.4, 0.30 * much * minf(c.z / 2.4, 1.3))
	var sfx = get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", at, -2.0, 0.55)
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < c.z * 0.8 and much > 0.35 and absf(p.global_position.y - at.y) < 3.0:
			if "squash" in p: p.squash = 0.35
			if fx: fx.puff(p.global_position + Vector3.UP, 0.8)
	return true


## And a twig or two, when it's been hit properly.
func _twigs(i: int, shove: Vector3) -> void:
	var t: Array = list[i]; if t[0].name in ["blossom", "leafy", "maple", "bamboo", "snag"] or not is_inside_tree(): return
	var hard := shove.length() > 0.9; var many := randi_range(1, 2) if hard else 1 if randf() < 0.55 else 0; var c := _crown(t); var at := to_global(t[4].origin)
	for k in many: var a := randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); TWIG.off(self, at + o * c.z * randf_range(0.45, 0.8) + Vector3.UP * minf(lerpf(c.x, c.y, randf_range(0.10, 0.45)), 7.5), o * randf_range(0.5, 1.8) + shove * 0.8 + Vector3.UP * randf_range(0.0, 1.2), clampf(t[4].basis.x.length(), 0.7, 1.2))


func shed(i: int) -> void:
	var t: Array = list[i]
	if t[5] < 0.15 or t[6] > 0.0: return
	t[6] = randf_range(60.0, 140.0); _white(t, 0.02); bare.append(i); set_process(true)
	if not is_inside_tree(): return
	var tree: bool = t[0].has("trees"); var s: float = t[4].basis.x.length(); var at := to_global(t[4].origin); var fx := get_tree().get_first_node_in_group("snowfx"); var bits = load("res://scripts/effects/bits.gd").of(self); var tall := (5.0 if t[0].name == "pine" else 3.0 if tree else 0.7) * s
	for k in (12 if tree else 5): var a := randf() * TAU; var q := sqrt(randf()) * (1.7 if tree else 0.5) * s; bits.throw(at + Vector3(cos(a) * q, tall * randf_range(0.4, 1.0), sin(a) * q), Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)), Vector3.ONE * randf_range(0.08, 0.26 if tree else 0.13), Color(0.93, 0.955, 0.99), "snow")
	if fx: for k in (3 if tree else 1): fx.puff(at + Vector3.UP * tall * (0.3 + 0.3 * k), 1.1 if tree else 0.4)
	var sfx = get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", at, -3.0 if tree else -9.0, 0.6 if tree else 1.2)


# ---------------------------------------------------------------- loose snow

func _loose(where: Vector3, reach: float) -> Array:
	var here := to_local(where); var out := []; var c := Vector2i(floori(here.x / 4.0), floori(here.z / 4.0)); var far := ceili(reach / 4.0)
	for z in range(-far, far + 1):
		for x in range(-far, far + 1):
			for i in _snow.get(c + Vector2i(x, z), []):
				var t: Array = list[i]; var d: float = t[4].origin.distance_to(here); if t[6] <= 0.0 and d < reach + t[4].basis.x.length() * 0.7: out.append([d, i])
	out.sort_custom(func(a, b): return a[0] < b[0]); return out


## Somebody's trodden here. It holds, or it doesn't.
func trod(where: Vector3, tall := 1.0) -> void:
	for q in _loose(where, 0.35 + tall * 0.2): if randf() < 0.4 + 0.25 * tall: drop(q[1])


## Somebody's come down on it out of the air.
func landed(where: Vector3, fast: float, heavy := 1.0) -> void: shaken(where, clampf(fast * heavy / 24.0, 0.08, 1.0))


## Something heavy's landed. [hard] 0..1.
func shaken(where: Vector3, hard: float) -> void:
	for q in _loose(where, 0.8 + 5.0 * hard): if randf() < 1.1 - 0.16 * q[0]: drop(q[1], q[0] * 0.07)


## Now and then a bit goes by itself, where somebody's near enough to see.
func creak() -> void:
	for p in get_tree().get_nodes_in_group("pet"):
		if not p is Node3D: continue
		var near := _loose(p.global_position, 22.0).filter(func(q): return q[0] > 4.0)
		if not near.is_empty(): drop(near.pick_random()[1])
		var trees := around(p.global_position, 16.0).filter(func(i): return list[i][0].has("trees") and list[i][8] > 0.3 and list[i][5] > 0.3)      # (and a gust takes a little off a tree)
		if not trees.is_empty(): var i: int = trees.pick_random(); if not coming.any(func(q): return q[0] == i): coming.append([i, list[i][8], maxf(list[i][8] - 0.10, 0.1), 0.0, Vector3.ZERO]); list[i][6] = randf_range(60.0, 140.0); if not bare.has(i): bare.append(i)
		set_process(true)


## Let that piece go, in a moment. Its neighbours may go with it.
func drop(i: int, wait := 0.0) -> void:
	if list[i][6] > 0.0: return
	list[i][6] = randf_range(90.0, 170.0); going.append([i, wait]); set_process(true)


func _fall(i: int) -> void:
	var t: Array = list[i]; var at: Transform3D = global_transform * t[4]; var s := at.basis.x.length(); var out := (at.basis.z * Vector3(1, 0, 1)).normalized() if t[0].get("out", false) else Vector3.ZERO; _size(t, 0.0); bare.append(i); fallen += 1
	if not is_inside_tree(): return
	var bits = load("res://scripts/effects/bits.gd").of(self); var fx := get_tree().get_first_node_in_group("snowfx"); var sfx = get_tree().root.get_node_or_null("Sfx")
	var ice: bool = t[0].get("bits", "snow") == "ice"
	for n in clampi(int(7 * s), 5, 12): var big := randf_range(0.05, 0.11) * s if ice else randf_range(0.14, 0.42) * s; bits.throw(at * Vector3(randf_range(-0.9, 0.9), randf_range(0.05, 0.35), randf_range(-0.2, 0.7)), out * randf_range(0.5, 1.8) + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.8), randf_range(-0.4, 0.4)), Vector3(big, big * (4.0 if ice else 0.85), big), Color(0.72, 0.86, 0.94) if ice else Color(0.90, 0.93, 0.97), "ice" if ice else "snow")
	if fx and not ice: fx.puff(at.origin + out * 0.3, 0.8 + 0.7 * s, out)
	if sfx: sfx.play("ice_shatter" if ice else "snow_step", at.origin, -11.0 if ice else -5.0, randf_range(1.5, 2.0) if ice else randf_range(0.5, 0.7))
	for q in _loose(at.origin, 1.4): if randf() < 0.45: drop(q[1], randf_range(0.08, 0.35))


func _size(t: Array, much: float) -> void:
	t[7] = much
	for mm in [t[1], t[2]]: if mm: mm.set_instance_transform(t[3], Transform3D(t[4].basis.scaled_local(Vector3.ONE * maxf(much, 0.001)), t[4].origin - Vector3.UP * 0.4 * (1.0 - much)))


# ---------------------------------------------------------------- and in time

func _white(t: Array, snow: float) -> void:
	t[8] = snow
	for mm in [t[1], t[2]]: if mm: var c: Color = mm.get_instance_custom_data(t[3]); c.g = snow; mm.set_instance_custom_data(t[3], c)


func _process(dt: float) -> void:
	var k := 0
	while k < going.size():
		going[k][1] -= dt
		if going[k][1] > 0.0: k += 1; continue
		var i: int = going[k][0]; going.remove_at(k); _fall(i)
	for q in coming.duplicate(): if _coming(q, dt): coming.erase(q)
	_t += dt
	if _t < 0.5: return
	for q in bare.duplicate():
		var t: Array = list[q]; t[6] -= _t
		if t[6] < 40.0: var back := 1.0 - maxf(t[6], 0.0) / 40.0; if t[0].has("loose"): _size(t, back)
		if t[6] < 40.0 and not t[0].has("loose"): _white(t, maxf(t[8], t[5] * (1.0 - maxf(t[6], 0.0) / 40.0)))
		if t[6] <= 0.0: t[6] = 0.0; bare.erase(q)
	_t = 0.0; if bare.is_empty() and going.is_empty() and coming.is_empty(): set_process(false)
