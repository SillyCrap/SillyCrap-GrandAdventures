class_name Snow extends RefCounted
## Snow with some body to it. Make some and put it in the level:
##
##   add_child(Snow.bank({"size": Vector2(9, 2.4), "high": 0.8, "at": Vector3(0, 0, 4), "yaw": 0.3}))     a bank along a wall or a road, to plough through
##   add_child(Snow.heap({"radius": 1.6, "high": 1.3, "at": at}))                                          shovelled into a heap: this one you can climb
##   Snow.fall(any_node, where, 0.2)                                                                       0.2 cubic metres comes down there, and lies where it lands
##   add_child(Snow.ball(at, 0.25, Vector3(3, 0, 0)))                                                      roll it and it grows
##
## "on": func(x, z) -> how high the ground is there (from "at"), if it isn't flat. Snow.on(level, at, yaw) works it out from what's there.

static var _lumps := {}
static var _paint: ShaderMaterial


static func _new() -> SnowHeap: return load("res://scripts/snow/snow_heap.gd").new()


static func _noise(seed_: int) -> FastNoiseLite: var n := FastNoiseLite.new(); n.seed = seed_; n.frequency = 0.32; n.fractal_octaves = 3; return n


## Drifted up in a long bank: steep on one side ("lee": 1 or -1, 0 the same both sides), its top rising and falling.
static func bank(o := {}) -> SnowHeap:
	var size: Vector2 = o.get("size", Vector2(6.0, 2.2)); var high: float = o.get("high", 0.7); var n := _noise(o.get("seed", 1)); var lee: float = o.get("lee", 0.0)
	var depth := func(x: float, z: float) -> float:
		var u := x / size.x * 2.0; var v := z / size.y * 2.0 + 0.35 * n.get_noise_2d(x, 40.0); v -= lee * 0.35 * (1.0 - v * v)
		var ends := smoothstep(1.0, 0.72, absf(u) + 0.15 * n.get_noise_2d(z * 2.0, 9.0)); return high * ends * pow(maxf(1.0 - v * v, 0.0), 0.8) * (0.80 + 0.55 * n.get_noise_2d(x * 1.3, z * 1.3)) - 0.01
	return _put(_new().make(size + Vector2.ONE * 0.8, depth, o.get("on", Callable())), o)


static func heap(o := {}) -> SnowHeap:
	var r: float = o.get("radius", 1.2); var high: float = o.get("high", r * 0.75); var n := _noise(o.get("seed", 1))
	var depth := func(x: float, z: float) -> float: var d := Vector2(x, z).length() / r * (1.0 + 0.22 * n.get_noise_2d(x * 1.5, z * 1.5)); return high * (pow(maxf(cos(minf(d, 1.0) * PI * 0.5), 0.0), 1.25)) * (1.0 + 0.25 * n.get_noise_2d(x * 2.4 + 50.0, z * 2.4)) - 0.01
	return _put(_new().make(Vector2.ONE * (r * 2.0 + 1.2), depth, o.get("on", Callable())), o)


static func _put(it: SnowHeap, o: Dictionary) -> SnowHeap: it.position = o.get("at", Vector3.ZERO); it.rotation.y = o.get("yaw", 0.0); it.regrow = o.get("regrow", 240.0); it.melts = o.get("melts", 0.0); return it


## The lie of the land under a heap at [at], found by looking down at what's there.
static func on(level: Node3D, at: Vector3, yaw := 0.0, not_: Array[RID] = []) -> Callable:
	var turn := Basis(Vector3.UP, yaw)
	return func(x: float, z: float) -> float:
		var p := at + turn * Vector3(x, 0, z); var hit := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0, 1, not_)); return hit.position.y - at.y - 0.015 if not hit.is_empty() else -0.6


## [much] cubic metres of snow comes down at [where]: on to a heap that's there, or it starts one, which sinks away after a while.
static func fall(near: Node3D, where: Vector3, much: float) -> SnowHeap:
	if not near.is_inside_tree() or much < 0.01: return null
	for q in near.get_tree().get_nodes_in_group("snow_heap"):
		if q.inside(where, -0.4) and absf(q.top(where) - where.y) < 6.0: q.pour(where, much, 0.35 + 0.5 * much); return q
	var them: Array[RID] = []                                               # (whoever's under it: it lies round them, not up them)
	for g in ["pet", "folk", "twig", "snowball"]: for p in near.get_tree().get_nodes_in_group(g): if p is CollisionObject3D and p.global_position.distance_to(where) < 14.0: them.append(p.get_rid())
	var hit := near.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3.UP * 0.3, where + Vector3.DOWN * 12.0, 1, them))
	if hit.is_empty() or hit.normal.y < 0.6 or hit.collider is Snowball: return null
	var some := near.get_tree().get_nodes_in_group("fallen_snow"); if some.size() >= 14: some[0].remove_from_group("fallen_snow"); some[0].queue_free()
	var world: Node = near.get_viewport() if near.get_tree().current_scene == null else near.get_tree().current_scene; var r := clampf(pow(much * 2.2, 0.34) * 1.35, 0.5, 2.2); var it := _new(); it.make(Vector2.ONE * r * 2.4, func(_x, _z): return 0.0, on(near, hit.position, 0.0, them)); it.regrow = 0.0; it.melts = 150.0; it.add_to_group("fallen_snow"); world.add_child(it); it.global_position = hit.position; it.pour(hit.position, much, r * 0.5); return it


static func ball(at: Vector3, r := 0.2, going := Vector3.ZERO) -> Snowball: var b: Snowball = load("res://scripts/snow/snowball.gd").new(); b.make(r); b.position = at; b.linear_velocity = going; b.angular_velocity = Vector3.UP.cross(going) / maxf(r, 0.1); return b


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/snow_lump.gdshader")
	return _paint


## A lump of it, about 1 m each way from the middle.
static func lump(which: int) -> ArrayMesh:
	if not _lumps.has(which):
		var ball := SphereMesh.new(); ball.radial_segments = 28; ball.rings = 16; ball.radius = 1.0; ball.height = 2.0; var a := ball.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n := _noise(which * 31 + 5); n.frequency = 0.9; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
		for i in v.size(): v[i] *= 1.0 + 0.16 * n.get_noise_3dv(v[i])
		for i in a[Mesh.ARRAY_INDEX]: st.add_vertex(v[i])
		st.index(); st.generate_normals(); _lumps[which] = st.commit()
	return _lumps[which]
