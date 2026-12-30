extends Node3D
## The monks' forest: puts it into the game, on its own piece of ground (monk_land.gd). high_mountain.gd puts this up. (docs/monk-forest.md)
## What's where: monk_halls.gd (halls, pagoda, gallery, bridge, walls), monk_grove.gd (the bath, what's carved, flags, lanterns, honey), monk_folk.gd (who lives here).

const LAND := preload("res://scripts/world/monk_land.gd")
const TREES := preload("res://scripts/land/old_trees.gd")
const PARTS := ["res://scripts/world/monk_halls.gd", "res://scripts/world/monk_grove.gd"]
var land: Node3D
var meditation_guru: Node3D              # the big one under the trees (monk_forest_guru.gd): there's only one of him
var made := {}


## [whole]: with the ground. [high]: the mountain it's on.
func build(_level, whole := true, _high = null) -> Node3D:
	name = "MonkForest"
	if whole: land = LAND.put_up(); add_child(land); load("res://scripts/land_cover.gd").beneath(land)
	_old_ones()
	for path in PARTS: for q in load(path).steps(self, LAND.ground_y, made): q[1].call()
	meditation_guru = load("res://scripts/world/monk_forest_guru.gd").build(self); if meditation_guru: add_child(meditation_guru); made["Guru"] = meditation_guru
	return self


func land_face_y(x: float, z: float) -> float: return LAND.ground_y(x, z)
func is_resident() -> bool: return true                # (it's always there)


## The big trees. The one over the yard has bees in it.
func _old_ones() -> void:
	made["trees"] = []
	for i in LAND.OLD.size():
		var o: Array = LAND.OLD[i]; var p: Vector2 = o[1]; var y := INF
		for k in 8: var q := p + Vector2(2.6 * float(o[4]), 0.0).rotated(k * TAU / 8.0); y = minf(y, LAND.ground_y(q.x, q.y))
		var t := TREES.put(self, o[0], Transform3D(Basis(Vector3.UP, deg_to_rad(o[2])).scaled(Vector3.ONE * float(o[4])), Vector3(p.x, y - 0.06, p.y)), o[3], 1.0 if o[0] == "grandfather" else 0.0); t.name = "Old%d" % (i + 1); made.trees.append(t)


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
