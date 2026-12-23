extends Resource
## A land that's been worked out beforehand and saved: too big to be made while somebody waits. It holds the numbers, the ground's meshes
## and where everything strewn about on it goes; build() only has to put them up.
##
##   var it = BAKED.of(land)                       from a planned land (LandMaker.plan, or works.gd on numbers of your own)
##   ResourceSaver.save(it, "res://assets/land/my_land.res", ResourceSaver.FLAG_COMPRESS)
##   add_child(load("res://assets/land/my_land.res").build())
##
## The high mountain's made like this: tools/land/mountain.sh, scripts/world/mountain_rock.gd.

const SKIN := preload("res://scripts/land/skin.gd")
const DRESS := preload("res://scripts/land/dress.gd")
const GROUND := preload("res://scripts/land/ground.gd")

@export var w := 0
@export var d := 0
@export var step := 2.0
@export var from := Vector2.ZERO
@export var h := PackedFloat32Array()
@export var lies := {}                    # what's on it: a layer's name -> 0..1 at each point
@export var maps := {}                    # what dress.gd works out from that (how steep, the foot of a cliff...)
@export var order := {}                   # what doesn't fit in a file (functions) is left out of it
@export var cells: Array[Array] = []      # [near mesh, plain mesh] each
@export var strewn := {}                  # a kind's name -> [[which make, buffer], ...], a cell's worth each
@export var notes := {}                   # whatever else the one who made it wants kept
var _land


## [land] as a file. [with]: things for skin.points() to know ("grain"). Uses all the threads it can get.
static func of(land, with := {}, strew := true) -> Resource:
	var it = load("res://scripts/land/baked_land.gd").new(); var g = land.g; it.w = g.w; it.d = g.d; it.step = g.step; it.from = g.from; it.h = g.h; it.order = land.order.duplicate(); it.order["seed"] = land.seed_
	for k in it.order.keys(): if it.order[k] is Callable or k == "with": it.order.erase(k)
	var all := SKIN.points(land); all.merge(with, true); var where := []; for cz in range(0, g.d - 1, SKIN.CELL): for cx in range(0, g.w - 1, SKIN.CELL): where.append(Vector2i(cx, cz))
	var made := []; made.resize(where.size()); var job := WorkerThreadPool.add_group_task(func(i): made[i] = SKIN.cell(land, all, where[i].x, where[i].y), where.size()); WorkerThreadPool.wait_for_group_task_completion(job)
	for q in made: if not q.is_empty(): it.cells.append([small(q[0]), small(q[1])])
	for n in g.lies: it.lies[n] = fewer(g.lies[n])
	if strew: it.maps = DRESS.look(land).duplicate(); for n in it.maps: it.maps[n] = fewer(it.maps[n])
	if strew: it.strewn = DRESS.sow(land)
	return it


## Steps of 1/250: nobody can tell, and it packs far smaller.
static func fewer(a: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate(); for i in out.size(): out[i] = roundf(out[i] * 250.0) / 250.0
	return out


## The same mesh, at half the size on the card.
static func small(m: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return out


## The land itself, for anything that asks it questions: height(), g.layer(), place.
func land():
	if _land: return _land
	var g = GROUND.new(from, Vector2(w - 1, d - 1) * step, step); g.h = h; g.lies = lies.duplicate(); _land = load("res://scripts/land/works.gd").new(g, order)
	if not maps.is_empty(): _land.set_meta("maps", maps.duplicate())
	return _land


func build() -> Node3D:
	var it = land(); var root := Node3D.new(); root.name = "Land"; var body := StaticBody3D.new(); body.name = "Ground"; body.add_to_group("land"); root.add_child(body); var skin: Material = it.skin()
	for q in cells: SKIN.show(root, body, q, skin, SKIN.CELL * step)
	if not strewn.is_empty(): DRESS.dress(it, root, strewn)
	root.set_meta("land", it); return root
