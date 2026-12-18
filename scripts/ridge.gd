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
const DOCK_STAIR_START := Vector3(52.5, 29.5, -43.85)
const DOCK_STAIR_END := Vector3(52.5, 32.025, -47.65)
const SPRING_HEAD := Vector2(69.20,-32.30)
const SPRING_DRAIN := Vector2(62.30,-22.55)
# Crest and toe of each rock shelf (upstream to downstream). The trough
# all along the side of the ridge is shaped relative to these water levels.
const RUN_Y := [34.32,33.76,33.22,32.50,31.17,29.54,27.78,25.91,24.20,23.03,22.28,21.64,20.77]

static func meltwater_grade(x: float,z: float, base: float) -> float:
	if x < 62.05 or x > 73.0 or z < -36.0 or z > -20.0:
		return base
	var p := Vector2(x,z)
	var a := SPRING_HEAD
	var axis := SPRING_DRAIN-a
	var t := clampf((p-a).dot(axis)/axis.length_squared(),0.0,1.0)
	var d := p.distance_to(a+axis*t)
	var row := t*12.0
	var i := mini(floori(row),11)
	var surface := lerpf(RUN_Y[i],RUN_Y[i+1],row-i)
	# Bed is lowered under midstream scenery; the wet grade is separate
	# from the landside footway, which is entirely west of x=62.
	var bed := surface-.67+smoothstep(1.02,2.95,d)*1.66
	var lip := (1.0-smoothstep(1.11,3.0,d))*smoothstep(62.05,63.20,x)
	return lerpf(base,minf(base,bed),lip)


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
	_build_dock_stair()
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
func _build_dock_stair() -> void:
	_stairs(DOCK_STAIR_START, DOCK_STAIR_END, 2.72)
	# Reach the top of the cliff before meeting its vertical side; then bridge the seam.
	var cap := StaticBody3D.new()
	cap.name = "CloudDockStairLanding"
	cap.position = Vector3(DOCK_STAIR_END.x, 31.85, -48.48)
	var box := BoxShape3D.new()
	box.size = Vector3(2.72, 0.30, 1.84)
	var collision := CollisionShape3D.new()
	collision.shape = box
	cap.add_child(collision)
	var slab := BoxMesh.new()
	slab.size = box.size
	slab.material = Mats.stone()
	var mesh := MeshInstance3D.new()
	mesh.mesh = slab
	cap.add_child(mesh)
	add_child(cap)


func _ledge_spring(terrain: Terrain) -> void:
	var water: Node3D = load("res://scripts/glacier_tarn.gd").new()
	water.name = "RidgeSnowmeltGully"
	add_child(water)
	var floor := terrain.visual_surface_vertices()
	var anchors := []
	var across := (SPRING_DRAIN-SPRING_HEAD).orthogonal().normalized()
	for i in RUN_Y.size():
		var t := float(i)/float(RUN_Y.size()-1)
		var p := SPRING_HEAD.lerp(SPRING_DRAIN,t)
		p += across*sin(t*PI)*sin(t*8.5)*0.22
		anchors.append(Vector3(p.x,RUN_Y[i],p.y))
	var lip: Vector3 = anchors[-2]
	var out := Vector3((SPRING_HEAD-SPRING_DRAIN).x,0,(SPRING_HEAD-SPRING_DRAIN).y).normalized()
	River.CULVERT.place(water, lip - out * .25 + Vector3.UP * .037, out, .70, "SnowmeltRailDrain")
	var source: Vector3=anchors[0]
	Kit.place(water, "rocks_b", source + out * .79 -Vector3.UP*.20, .68, 2.65)
	Kit.place(water, "rocks_d", lip + Vector3(across.x,-.24,across.y)*1.22, 1.89, 1.40)
	Kit.place(water, "rocks_c", lip - Vector3(across.x,.2,across.y)*1.19, .4, 1.23)
	water._run(anchors,.73,"RidgeMeltwaterStream",terrain,floor)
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
