extends StaticBody3D
## The trees, rocks and bushes on a land: what's solid about them, and what they do when somebody bumps them. A knock sets a tree
## swinging and brings the snow off it; it whitens again in time.

const LIFE := preload("res://scripts/land/life.gd")
var land
var list := []                            # [kind, multimesh, the plain one, number in it, where, snow, bare for]
var _by_shape := {}
var _shapes := {}
var _grid := {}                           # 8 m squares -> numbers in the list, for bushes and trees
var bare := []                            # what's lost its snow and is waiting for more
var _t := 0.0


func _ready() -> void: add_to_group("land"); add_to_group("land_things"); LIFE.wake(get_tree())
func next() -> int: return list.size()


func add(k: Dictionary, mm: MultiMesh, plain: MultiMesh, n: int, at: Transform3D, snow: float, mesh: Mesh) -> void:
	var me := list.size(); list.append([k, mm, plain, n, at, snow, 0.0])
	if k.has("trees") or k.has("bush"): var c := Vector2i(floori(at.origin.x / 8.0), floori(at.origin.z / 8.0)); if not _grid.has(c): _grid[c] = []
	if k.has("trees") or k.has("bush"): _grid[Vector2i(floori(at.origin.x / 8.0), floori(at.origin.z / 8.0))].append(me)
	var solid: Variant = k.get("solid", ""); var s := at.basis.x.length()
	if solid is String and solid == "": return
	if solid is String:
		if not _shapes.has(mesh): _shapes[mesh] = mesh.create_convex_shape(true, true)
		if k.name in ["crag", "spire"]: if not _shapes.has([mesh]): _shapes[[mesh]] = mesh.create_trimesh_shape()
		_put(me, _shapes[[mesh]] if _shapes.has([mesh]) else _shapes[mesh], at)
	else:
		var key := snappedf(float(solid) * s, 0.05)
		if not _shapes.has(key): var c := CylinderShape3D.new(); c.radius = maxf(key, 0.05); c.height = 4.0; _shapes[key] = c
		_put(me, _shapes[key], Transform3D(Basis.IDENTITY, at.origin + Vector3.UP * 1.7))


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


## It shakes; and down comes what's on it.
func knock(i: int, shove: Vector3) -> void:
	var t: Array = list[i]; var at := to_global(t[4].origin); LIFE.poke(at, Vector3(shove.x, 0, shove.z)); var tree: bool = t[0].has("trees"); var s: float = t[4].basis.x.length(); var bits = load("res://scripts/effects/bits.gd")
	if is_inside_tree() and t[5] < 0.15 and not t[0].name in ["snag"]: bits.of(self).burst(at + Vector3.UP * (2.2 if tree else 0.5) * s, "leaf", Color("e79fb0") if t[0].name == "blossom" else Color("55703c"), 9 if tree else 6, Vector3.UP, Vector3.ONE * (1.4 if tree else 0.4) * s, 1.5)
	shed(i)


func shed(i: int) -> void:
	var t: Array = list[i]
	if t[5] < 0.15 or t[6] > 0.0: return
	t[6] = randf_range(60.0, 140.0); _white(t, 0.02); bare.append(i)
	if not is_inside_tree(): return
	var tree: bool = t[0].has("trees"); var s: float = t[4].basis.x.length(); var at := to_global(t[4].origin); var fx := get_tree().get_first_node_in_group("snowfx"); var bits = load("res://scripts/effects/bits.gd").of(self); var tall := (5.0 if t[0].name == "pine" else 3.0 if tree else 0.7) * s
	for k in (12 if tree else 5): var a := randf() * TAU; var q := sqrt(randf()) * (1.7 if tree else 0.5) * s; bits.throw(at + Vector3(cos(a) * q, tall * randf_range(0.4, 1.0), sin(a) * q), Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)), Vector3.ONE * randf_range(0.08, 0.26 if tree else 0.13), Color(0.93, 0.955, 0.99), "snow")
	if fx: for k in (3 if tree else 1): fx.puff(at + Vector3.UP * tall * (0.3 + 0.3 * k), 1.1 if tree else 0.4)
	var sfx = get_tree().root.get_node_or_null("Sfx"); if sfx: sfx.play("snow_step", at, -3.0 if tree else -9.0, 0.6 if tree else 1.2)


func _white(t: Array, snow: float) -> void:
	for mm in [t[1], t[2]]: if mm: var c: Color = mm.get_instance_custom_data(t[3]); c.g = snow; mm.set_instance_custom_data(t[3], c)


func _process(dt: float) -> void:
	_t += dt
	if _t < 1.0 or bare.is_empty(): return
	for q in bare.duplicate():
		var t: Array = list[q]; t[6] -= _t
		if t[6] < 40.0: _white(t, t[5] * (1.0 - maxf(t[6], 0.0) / 40.0))
		if t[6] <= 0.0: t[6] = 0.0; bare.erase(q)
	_t = 0.0
