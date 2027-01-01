extends RefCounted
## The land between and round the lower places: the ridge south of the bog and Jade Valley, the pass, the walls of the climb, the shoulders
## up to the high mountain and the foot of it all in the mist. Worked out beforehand (tools/land/lower.sh) and set into the old land
## (terrain.gd, SET_IN) like the bog, Jade Valley and Lantern Town, which it meets at their edges. All in the world's own metres.
##
## Moved a road, a floor or a building down here? Run tools/land/lower.sh and commit assets/land/lower_slopes.res with your change.
## tests/lower_slopes_qa.gd says when that's been forgotten.

const FILE := "res://assets/land/lower_slopes.res"
const BOX := Rect2(-220, -240, 380.1, 350)          # as much of it as lies in the old land (it goes on outside, to the east and south)
const ORDER := {"climate": true, "place": {"snow": 0.62, "green": 0.62}, "seed": 47, "stone": Color(0.95, 0.98, 1.03), "scatter": {
	"pine": {"share": 2.1, "also": {"wood": [0.42, 0.56], "clump": [0.20, 0.46]}}, "tall pine": {"per": 0.011, "also": {"wood": [0.54, 0.68]}}, "leaning pine": {"share": 1.3}, "crag": {"share": 0.7}, "boulder": {"share": 0.9}}}

static var old: Callable                            # how high the old land was (world x, z)
static var bare := false                            # (for the survey: the land without this)
static var _it: Resource
static var _there := -1
static var _source_qa_header:Resource
static var _certified_header:Resource
static var _certified_permit:RefCounted

static func set_source_qa_header(header:Resource)->void:
	if OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args():_source_qa_header=header

static func clear_certified_header()->void:
	_certified_header=null;_certified_permit=null

static func set_certified_header(permit:RefCounted,header:Resource)->bool:
	if not OS.has_feature("template") or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd" or not permit.owns_bound_header("lower",header):return false
	_certified_header=header;_certified_permit=permit
	return true

static func query_bake()->Resource:
	if _certified_permit!=null and _certified_permit.owns_bound_header("lower",_certified_header):return _certified_header
	return _source_qa_header if _source_qa_header!=null else baked()


static func there() -> bool:
	if _there < 0: _there = int(ResourceLoader.exists(FILE))
	return _there == 1 and not bare


static func baked() -> Resource:
	if _it == null: _it = load(FILE)
	return _it


## The rock, the snow, the trees and what you bump into, for the terrain to put up.
static func put_up(admission_ready := false, active_interest: Dictionary = {}) -> Node3D: var root: Node3D = baked().build_streamed_or_full(FILE,admission_ready,active_interest); root.name = "LowerSlopes"; return root


static func land(): return query_bake().land()




static func covers(x: float, z: float) -> bool: return there() and BOX.has_point(Vector2(x, z))


static func ground_y(x: float, z: float) -> float:
	var it := query_bake(); var fx := clampf((x - it.from.x) / it.step, 0.0, it.w - 1.001); var fz := clampf((z - it.from.y) / it.step, 0.0, it.d - 1.001); var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var k: int = j * it.w + i; var h: PackedFloat32Array = it.h
	if u + v <= 1.0: return h[k] + (h[k + 1] - h[k]) * u + (h[k + it.w] - h[k]) * v
	return h[k + it.w + 1] + (h[k + it.w] - h[k + it.w + 1]) * (1.0 - u) + (h[k + 1] - h[k + it.w + 1]) * (1.0 - v)


## How high the slopes are at the edge of a place that's set into them, without the bit they duck under it ([covers_]: the place's own). For the place, to meet them.
static func beside(x: float, z: float, covers_: Callable) -> float:
	var it := query_bake(); var was: PackedFloat32Array = it.notes.written; var fx := clampf((x - it.from.x) / it.step, 0.0, it.w - 1.001); var fz := clampf((z - it.from.y) / it.step, 0.0, it.d - 1.001); var i := int(fx); var j := int(fz); var y: Array[float] = []
	for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var k: int = (j + q.y) * it.w + i + q.x; y.append(was[k] if covers_.call(it.from.x + (i + q.x) * it.step, it.from.y + (j + q.y) * it.step) else it.h[k])
	return lerpf(lerpf(y[0], y[1], fx - i), lerpf(y[2], y[3], fx - i), fz - j)
