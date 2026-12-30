extends Node3D
## The nook off the West Pass where Medusa used to live, till too many people found it. She's behind the running fall at Two Falls Camp now (medusa_hollow.gd).
## Her old hut's still here with the door nailed up, a note, and the one who came about the rent. The ground is pass_land.gd's; the sums below are the old
## ground's under it (valley.gd, paths.gd).

const CENTER := Vector3(-50.0, -12.0, -33.0)             # the nook's floor
const R := 7.0
const PATH := [Vector3(-58.6, -17.5, -18.7), Vector3(-56.6, -16.1, -22.2), Vector3(-54.0, -14.2, -26.0)]   # off the trail, up
const PATH_W := 1.4
const IN := {"style": "house", "seed": 12, "place": {"wet": 0.5, "green": 0.6, "cold": 0.4, "snow": 0.35}, "snow": 0.35}


static func _way() -> Array: return PATH + [Vector3(CENTER.x, CENTER.y, CENTER.z + R * 0.6)]


## How far it is to the path, and how high the path is there.
static func _beside(p: Vector2) -> Vector2:
	var best := INF; var y := 0.0; var way := _way()
	for i in way.size() - 1:
		var a := Vector2(way[i].x, way[i].z); var b := Vector2(way[i + 1].x, way[i + 1].z); var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var d := p.distance_to(a.lerp(b, t))
		if d < best: best = d; y = lerpf(way[i].y, way[i + 1].y, t)
	return Vector2(best, y)


static func shape(x: float, z: float, h: float) -> float:
	var p := Vector2(x, z); var d := p.distance_to(Vector2(CENTER.x, CENTER.z)); var by := _beside(p)
	if d < R * 1.8: h = lerpf(CENTER.y, h, smoothstep(R, R * 1.8, d))
	return h if by.x >= PATH_W * 2.6 else lerpf(h, by.y, 1.0 - smoothstep(PATH_W, PATH_W * 2.6, by.x))


## No trees on the floor or the path.
static func clear(x: float, z: float) -> bool: var p := Vector2(x, z); return p.distance_to(Vector2(CENTER.x, CENTER.z)) < R + 1.0 or _beside(p).x < PATH_W * 1.5


func build() -> Node3D:
	name = "OldHollow"; var MAKER = load("res://scripts/buildings/building_maker.gd"); var T = load("res://scripts/world/medusa_things.gd"); var back := CENTER + Vector3(0, 0, -3.6)
	var order := {"style": "house", "seed": 12, "place": IN.place, "snow": IN.snow, "storeys": 1, "bays": 3, "deep": 2, "bay": 1.75, "high": 2.5, "porch": 0.9, "tiles": "green", "walk_in": false, "garden": 0.0, "shape": "plain", "eaves": 0.7, "trade": "", "stairs": false, "age": 0.95,
		"has": {"path": false, "street": false, "chimney": false, "drape": false, "hung": false, "plant": false, "goods": false}}; var plan: Dictionary = MAKER.roll(order); var hut: Node3D = MAKER.make(order); hut.name = "OldHut"; hut.position = back; add_child(hut)
	var front: float = MAKER._spans(plan).d * 0.5
	var nailed: Node3D = MAKER.own("old hut boards", IN, T.nailed_up, 30.0); nailed.name = "NailedUp"; nailed.position = back + Vector3(0, plan.base, front); add_child(nailed)
	var post: Node3D = MAKER.own("old hut note", IN, T.notice.bind(1.45, [[1.56, 1.0, 0.44], [1.12, 0.94, 0.36]]), 30.0); post.name = "Forwarding"; post.position = CENTER + Vector3(2.3, 0, 1.2); post.rotation.y = -0.35; add_child(post)
	var says = load("res://scripts/world/canyon_needle.gd"); says._says(post, "MOVED. TOO MANY\nVISITORS.", Vector3(0, 1.56, 0.065), 0.0021); says._says(post, "NOT TELLING YOU WHERE.\n(IT'S DAMP AND IT'S LOUD.)", Vector3(0, 1.12, 0.065), 0.0014)
	var one: Node3D = load("res://scripts/medusa_hollow.gd").stone_guest(self, CENTER + Vector3(-1.5, 0, 0.4), 0.95, PI - 0.2, "badger", "fidget", 0.3, 1.0); one.name = "AboutTheRent"
	return self
