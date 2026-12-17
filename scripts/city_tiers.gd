extends Node3D
class_name CityTiers
## Jade Valley grows up the hill (docs/refs/world_map.jpg: the great city climbing the mountain's foot): three
## walled terraces stepping up the valley's east slope above the city, each a street of houses (red, green and
## gold roofs, two storeys) behind a stone retaining wall, stone stairs up the middle, lanterns strung along the
## fronts, and on the top terrace a tall pagoda you can see from all over the valley.

const TIERS := [[-92.0, -80.0, 4.5], [-80.0, -68.0, 9.0], [-68.0, -56.0, 13.5]]   # [x from, x to, height above the valley]
const Z0 := -94.0
const Z1 := -54.0
const STAIR_Z := -74.0                       # the stairs up, through the middle
const STAIR_W := 3.0

var houses: Array = []
var pagoda: Node3D


## The land: each terrace flat, a sheer step (the retaining wall hides it) between them.
static func shape(x: float, z: float, h: float) -> float:
	if z < Z0 - 6.0 or z > Z1 + 6.0 or x < TIERS[0][0] - 6.0 or x > TIERS[-1][1] + 8.0:
		return h
	var ez := 1.0 - smoothstep(0.0, 6.0, maxf(Z0 - z, z - Z1))           # (easing back into the hill at the ends)
	for t in TIERS:
		if x >= t[0] and x < t[1]:
			var y: float = Valley.Y + t[2]
			if absf(z - STAIR_Z) < STAIR_W:                              # the stairs: a ramp up through the tier
				var k: float = (x - t[0]) / (t[1] - t[0])
				var lo: float = Valley.Y + (t[2] - 4.5)
				y = lerpf(lo, y, smoothstep(0.0, 0.6, k))
			return lerpf(h, y, ez)
	if x >= TIERS[-1][1]:                                                 # behind the top: back into the hill
		var top: float = Valley.Y + TIERS[-1][2]
		return lerpf(h, maxf(h, top), ez * (1.0 - smoothstep(0.0, 8.0, x - TIERS[-1][1])))
	return h


static func clear(x: float, z: float) -> bool:
	return x > TIERS[0][0] - 1.0 and x < TIERS[-1][1] + 2.0 and z > Z0 - 1.0 and z < Z1 + 1.0


func build(level) -> CityTiers:
	name = "CityTiers"
	var stone := Mats.stone()
	var tiles := ["red", "green", "gold", "red", "grey"]
	var k := 0
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y: float = Valley.Y + t[2]
		var below: float = Valley.Y + (t[2] - 4.5)
		for seg in [[Z0, STAIR_Z - STAIR_W], [STAIR_Z + STAIR_W, Z1]]:      # the retaining wall (with a gap for the stairs)
			var len_: float = seg[1] - seg[0]
			var w := StaticBody3D.new(); w.position = Vector3(t[0] - 0.4, (y + below) * 0.5 + 0.3, (seg[0] + seg[1]) * 0.5)
			var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.9, y - below + 1.4, len_); bm.material = stone
			m.mesh = bm; w.add_child(m)
			var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = bm.size; cs.shape = bs; w.add_child(cs)
			add_child(w)
		for z in range(int(Z0) + 5, int(Z1) - 2, 8):                     # a street of houses along the back of the terrace
			if absf(z - STAIR_Z) < STAIR_W + 3.0:
				continue
			var h := Architecture.house(5.0, 4.6, 2 if (k % 3) != 1 else 1, tiles[k % tiles.size()])
			h.position = Vector3(t[1] - 3.6, y, z)
			h.rotation.y = -PI * 0.5                                    # (facing out over the valley)
			add_child(h)
			houses.append(h)
			k += 1
		for z in range(int(Z0) + 2, int(Z1), 6):                         # lanterns along the wall's top
			if absf(z - STAIR_Z) < STAIR_W + 1.0:
				continue
			add_child(HangingLantern.new().build(Vector3(t[0] + 0.6, y + 2.4, z), 0.35, z % 18 == 0))
			var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.12, 2.6, 0.12); pm.material = Mats.dark_wood()
			post.mesh = pm; post.position = Vector3(t[0] + 0.25, y + 1.3, z); add_child(post)
		var gate := Architecture.paifang(STAIR_W * 2.6, 4.8)               # a gate at the top of each flight of stairs
		gate.position = Vector3(t[0] + 2.0, y, STAIR_Z); gate.rotation.y = PI * 0.5
		add_child(gate)
	var top: Array = TIERS[-1]
	pagoda = Architecture.pagoda(6.0, 7)                                 # crowning the top terrace
	pagoda.position = Vector3((top[0] + top[1]) * 0.5 + 1.0, Valley.Y + top[2], STAIR_Z - 12.0)
	add_child(pagoda)
	return self
