extends Terraces
class_name Ridge
## From the terrace bridge, up the east ridge towards the summit side: a switchback of stone ledges and
## stairs climbing to the next peak, Cloud Dock: a windy plateau with a watchtower and a
## timber cargo dock hanging out over the drop (a crane, crates, the porters who work it).

# the ledges up the ridge: [x0, z0, x1, z1, top] (then the peak itself, last)
const LEDGES := [[51.0, -19.0, 58.0, -12.5, 17.5], [55.0, -27.0, 62.0, -20.0, 20.5], [49.0, -34.0, 56.0, -27.5, 23.5],
	[55.0, -41.5, 62.0, -34.5, 26.5], [49.0, -48.5, 56.0, -41.5, 29.5]]
const PEAK := [44.0, -70.0, 66.0, -48.5, 32.0]
const BRIDGE_CLEAR := Rect2(36.0, -12.0, 32.0, 32.0) # preserve the existing clear bridge approach
const FIRST_STAIR := Vector3(54.0, 16.2, -8.5)
# The old waterfall pointed across the ledge it was supposed to drain.
# Keep the runoff on the exposed mountain flank, east of the stair rail.
const SPRING_HEAD := Vector2(69.20,-32.30)
const SPRING_DRAIN := Vector2(62.30,-22.55)

var tower: Node3D
var dock: Node3D
var crane: Node3D
var ferry: DolphinFerry
var terminal: CloudDock


static func lay_ridge(level) -> void:
	for t in LEDGES:
		level.ground(Vector3(t[0], t[4], t[1]), Vector3(t[2], t[4], t[3]))
	level.ground(Vector3(PEAK[0], PEAK[4], PEAK[1]), Vector3(PEAK[2], PEAK[4], PEAK[3]))


## The open bridge landing and the path behind it, fitted into the heightfield under the deck.
static func shape_landing(x: float, z: float, h: float) -> float:
	if x < 46.5 or x > 62.5 or z < -14.0 or z > 11.0:
		return h
	var center := lerpf(FIRST_STAIR.x, BRIDGE_LANDING.x, smoothstep(FIRST_STAIR.z, BRIDGE_LANDING.z, z))
	var width := 1.0 - smoothstep(3.25, 6.3, absf(x - center))
	var near_end := 1.0 - smoothstep(7.55, 10.7, z)
	var far_end := smoothstep(-14.0, -12.5, z)
	var grade := lerpf(17.35, FIRST_STAIR.y - 0.03, clampf((z + 13.3) / 4.8, 0.0, 1.0))
	# Keep the last suspended deck spans above the shore until they meet the trail.
	grade -= clampf((z - 6.05) * 0.36, 0.0, 1.45)
	return lerpf(h, grade, width * near_end * far_end)


func build(level) -> Terraces:
	name = "Ridge"
	# The old shrine landing is a normal trail now; the stairs no longer depend on a model's collider.
	_stairs(FIRST_STAIR, Vector3(54.5, LEDGES[0][4], LEDGES[0][3] - 0.8), 2.4)
	for i in LEDGES.size() - 1:
		var a: Array = LEDGES[i]; var b: Array = LEDGES[i + 1]
		var ax := clampf((b[0] + b[2]) * 0.5, a[0] + 1.6, a[2] - 1.6)
		var bx := clampf((a[0] + a[2]) * 0.5, b[0] + 1.6, b[2] - 1.6)
		_stairs(Vector3(ax, a[4], a[1] + 0.9), Vector3(bx, b[4], b[3] - 0.8), 2.2)
	var last: Array = LEDGES[-1]
	_stairs(Vector3(52.5, last[4], last[1] + 0.9), Vector3(52.5, PEAK[4], PEAK[3] - 0.8), 2.6)
	_ledge_spring(level.terrain)
	for t in LEDGES:                                                       # a lantern on each ledge
		_lantern(Vector3(t[0] + 0.8, t[4], (t[1] + t[3]) * 0.5))
	var y: float = PEAK[4]
	var berth := Vector3(58.0, y + 0.15, PEAK[1] - 9.0)
	var destination := Vector3(2.0, MountainLevel.SUMMIT.y + 17.0, -172.0)
	terminal = CloudDock.new().build(berth, destination, level.terrain)
	add_child(terminal)
	tower = terminal.tower
	dock = terminal.dock
	crane = terminal.crane
	ferry = DolphinFerry.new().build(null, berth, destination,           # existing stations and trip stay put
		Vector3(58.0, y, PEAK[1] + 1.5), Vector3(4.0, MountainLevel.SUMMIT.y, -171.0))
	add_child(ferry)
	return self


## The stream hugs the visible rock all the way down the snow gully, then
## enters a small covered stone drain on the cliff side of the back ledge.
## It has no collision or impact on the stairs/embarkation.
func _ledge_spring(terrain: Terrain) -> void:
	var water: Node3D = load("res://scripts/glacier_tarn.gd").new()
	water.name = "RidgeSnowmeltGully"
	add_child(water)
	var floor := terrain.visual_surface_vertices()
	var anchors := []
	var across := (SPRING_DRAIN-SPRING_HEAD).orthogonal().normalized()
	var last := INF
	for i in 22:
		var t := float(i)/21.0
		var p := SPRING_HEAD.lerp(SPRING_DRAIN,t)
		p += across*sin(t*PI)*sin(t*8.5)*0.36
		var h := terrain.visual_surface_y(p.x,p.y,floor)
		var surface := minf(last-.018,h+.27)
		anchors.append(Vector3(p.x,surface,p.y))
		last=surface
	var lip: Vector3 = anchors[-2]
	var out := Vector3((SPRING_HEAD-SPRING_DRAIN).x,0,(SPRING_HEAD-SPRING_DRAIN).y).normalized()
	River.CULVERT.place(water, lip, out, .62, "SnowmeltRailDrain")
	var source: Vector3=anchors[0]
	Kit.place(water, "rocks_b", source + out * .79 -Vector3.UP*.20, .68, 2.65)
	Kit.place(water, "rocks_d", lip + Vector3(across.x,-.24,across.y)*1.22, 1.89, 1.40)
	Kit.place(water, "rocks_c", lip - Vector3(across.x,.2,across.y)*1.19, .4, 1.23)
	water._run(anchors,.54,"RidgeMeltwaterStream",terrain,floor)
	var foam := WaterFx.current_spray(water,lip+out*.55,0.74,-out,1.02)
	foam.amount=8
	water.set_meta("stream_head",source)
	water.set_meta("covered_sink",lip)


func _lantern(p: Vector3) -> void:
	var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.16, 2.8, 0.16)
	pm.material = Mats.dark_wood(); post.mesh = pm; post.position = p + Vector3(0, 1.4, 0)
	add_child(post)
	var arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.7, 0.1, 0.1)
	am.material = Mats.dark_wood(); arm.mesh = am; arm.position = p + Vector3(0.3, 2.75, 0)
	add_child(arm)
	add_child(HangingLantern.new().build(p + Vector3(0.6, 2.7, 0), 0.4, false))
