extends RefCounted
## The high mountain's own rock, snow and trees, worked out beforehand (tools/land/mountain.sh) and put up by scripts/high_mountain.gd.
##
## Moved a road, a town or a yard up there? The ground under it is still what high_mountain.gd's height_at() says, but the rock between
## places has to be sculpted round it again: run tools/land/mountain.sh and commit assets/land/high_mountain.res with your change.
## tests/mountain_rock_qa.gd (and a message in the log, in debug builds) says when that's been forgotten.

const FILE := "res://assets/land/high_mountain.res"
const ORDER := {"place": {"snow": 0.9, "green": 0.35}, "seed": 23, "scatter": {
	"pine": {"share": 1.9, "also": {"wood": [0.46, 0.60], "clump": [0.22, 0.48]}}, "tall pine": {"per": 0.012, "share": 1.0, "also": {"wood": [0.58, 0.70], "high": [0.66, 0.50]}}, "leaning pine": {"share": 1.1}, "crag": {"share": 0.7}, "boulder": {"share": 0.8}}, "stone": Color(0.90, 0.97, 1.06)}


static func there() -> bool: return ResourceLoader.exists(FILE)


## Puts it up in place of the ground [high] (high_mountain.gd) would make from what's written.
static func put_up(high) -> void:
	var it: Resource = high.rock; it.press(bee_lantis()); var n: PackedFloat32Array = it.h; high.fine = n; high.fine_x = roundi((high.X0 - it.from.x) / it.step); high.fine_z = roundi((high.Z0 - it.from.y) / it.step); high.heights.resize(high.w * high.d)
	for j in high.d: for i in high.w: high.heights[j * high.w + i] = n[(high.fine_z + j * 2) * it.w + high.fine_x + i * 2]
	var land: Node3D = it.build(); high.add_child(land); high.set_meta("land", it.land())
	var body := StaticBody3D.new(); body.name = "RockAroundMine"; body.add_to_group("land"); var m := MeshInstance3D.new(); m.mesh = it.notes.mouths; m.material_override = it.land().skin(); body.add_child(m)
	var shape := CollisionShape3D.new(); var solid := ConcavePolygonShape3D.new(); solid.set_faces(m.mesh.get_faces()); shape.shape = solid; body.add_child(shape); high.add_child(body)
	high.add_child(load("res://scripts/land_seam.gd").new().build(high.terrain, high))
	if DisplayServer.get_name() != "headless":
		var under := n.duplicate(); for z in range(high.fine_z + 381, it.d): for x in range(int((-220.0 - it.from.x) / 2.0), int((160.0 - it.from.x) / 2.0) + 1): under[z * it.w + x] = -300.0      # (the town's own land's there)
		load("res://scripts/land_cover.gd").install(high, under, it.w, it.d, it.from, it.step, 8, 1.6, load("res://scripts/jade_bores.gd").CLEAR)
	if OS.is_debug_build() and not fits(high): push_error("The high mountain's roads or yards have moved since its rock was sculpted: run tools/land/mountain.sh and commit assets/land/high_mountain.res")


## The room Bee-lantis needs, as [from, to, how far out the rock keeps away]: a wide bowl with cliffs round it, deep enough for the city to stand over its sea of cloud, and narrow
## where you come out of the tunnel, whose rock stays. The city's only there once the bear's been fed, so no survey of the mountain ever sees it.
static func bee_lantis() -> Array:
	var way = load("res://scripts/bee_latis_path.gd"); var there := Transform3D(Basis(Vector3.UP, way.YAW), way.ORIGIN) * Transform3D(Basis.IDENTITY, way.point(way.CREST + 4.0)); var out := []
	for q in [[Vector3(-6, -15, -15), Vector3(6, -15, -15), 9.0], [Vector3(0, -30, -32), Vector3(0, -34, -46), 24.0], [Vector3(-26, -38, -40), Vector3(26, -38, -40), 25.0], [Vector3(-46, -38, -20), Vector3(-30, -38, -20), 13.0], [Vector3(30, -38, -20), Vector3(46, -38, -20), 13.0], [Vector3(-16, -38, -60), Vector3(16, -38, -60), 42.0], [Vector3(-8, -38, -84), Vector3(8, -38, -100), 44.0]]: out.append([there * q[0], there * q[1], q[2]])
	return out


## Is the bake still about the ground that's written down? (every [skip]th spot of it)
static func fits(high, skip := 211) -> bool: return astray(high, skip).is_empty()


## Where it isn't: [[x, z, the height it was baked from, the height that's written now], ...]
static func astray(high, skip := 1) -> Array:
	var out := []; var was: PackedFloat32Array = high.rock.notes.written
	for k in range(0, was.size(), skip):
		var j: int = k / high.w; if j >= high.d - high.SEAM_ROWS - 14: continue                # (by the town the two lands ease into each other)
		var x: float = high.X0 + (k % high.w) * high.STEP; var z: float = high.Z0 + j * high.STEP; var now: float = high.height_at(x, z)
		if absf(now - was[k]) > 0.05: out.append([x, z, was[k], now])
	return out
