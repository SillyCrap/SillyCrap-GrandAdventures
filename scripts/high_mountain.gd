extends Node3D
class_name HighMountain
## The real mountain, behind and above the old summit (now Summit Camp): the long climb to the Bear's Peak.
## Its own heightfield (coarser than the town's land; it's big), joined to the town's terrain at the seam, with
## a trail carved up it in long switchbacks, flat pads where the places along the way stand, and deep gorges
## between three rock spires that only rope bridges cross.
##   Summit Camp (the old top) -> up the switchbacks -> Lantern Pass (a village) -> up again -> the Spires
##   (two rope bridges, a lookout on the middle one) -> Frostbite Monastery -> the last climb -> the Bear's Peak
##   (the boxing ring, the bear's cave, the treasure), up above the clouds.
## The trail is shared with the town's terrain (trail_shape) so the way up from the camp runs straight on.

const FORTRESS := preload("res://scripts/wind_bell_fortress.gd")

const X0 := -260.0
const X1 := 260.0
const Z0 := -1000.0
const Z1 := -240.0                   # (where the town's terrain ends: the seam)
const STEP := 4.0
const TRAIL_W := 3.4                 # half the trail's width
## the trail: (x, z, height) - from the camp's north edge up to the peak
const TRAIL := [Vector3(0, -191, 13), Vector3(14, -232, 18), Vector3(70, -262, 27), Vector3(130, -290, 35),
	Vector3(150, -335, 43), Vector3(95, -372, 52), Vector3(20, -392, 60), Vector3(-55, -405, 67),
	Vector3(-90, -418, 69), Vector3(-140, -452, 76), Vector3(-158, -508, 86), Vector3(-120, -552, 95),
	Vector3(-50, -570, 102), Vector3(-8, -576, 104),
	Vector3(118, -612, 106), Vector3(150, -650, 114), Vector3(132, -705, 125), Vector3(70, -735, 135),
	Vector3(-10, -748, 143), Vector3(-62, -758, 147),
	Vector3(-110, -770, 152), Vector3(-160, -805, 160), Vector3(-140, -855, 171), Vector3(-75, -880, 181),
	Vector3(-20, -896, 189), Vector3(0, -908, 192)]
## places along the way: name -> [x, z, height, radius] (flat ground for them)
const PADS := {
	"lantern_pass": [-82.0, -418.0, 69.0, 24.0],
	"spire_a": [-8.0, -576.0, 104.0, 9.0],
	"spire_b": [55.0, -594.0, 105.0, 8.0],
	"spire_c": [118.0, -612.0, 106.0, 9.0],
	"monastery": [-75.0, -762.0, 148.0, 22.0],
	"bear_peak": [0.0, -925.0, 192.0, 26.0],
	"mine_gate": [-178.0, -800.0, 160.0, 9.0],                       # the jadeite mine's mouth, by the rockfall
	"gloom": [-205.0, -905.0, 172.0, 28.0],                          # Mount Gloom, where the mine comes out
}
## the gorges between the spires (the trail jumps them by rope bridge): [from pad, to pad]
const GORGES := [["spire_a", "spire_b"], ["spire_b", "spire_c"]]
const PEAK := Vector3(0.0, 192.0, -925.0)   # the Bear's Peak: the top of everything

var heights := PackedFloat32Array()
var face_heights := PackedFloat32Array() # render layer only; collision uses heights
var w := 0
var d := 0
var terrain                         # the town's Terrain (for the seam)
var bridges: Array = []
var plants := 0
static var _noise: FastNoiseLite


func build(level) -> HighMountain:
	name = "HighMountain"
	terrain = level.terrain
	w = int((X1 - X0) / STEP) + 1
	d = int((Z1 - Z0) / STEP) + 1
	heights.resize(w * d)
	for j in d:
		for i in w:
			heights[j * w + i] = height_at(X0 + i * STEP, Z0 + j * STEP)
	# Reuse the CPU samples for the outer spurs and partition the same triangles
	# for per-view culling. Keep the original heightfield for all gameplay.
	var surface := _mesh()
	var land := Node3D.new()
	land.name = "Land"
	add_child(land)
	for cell in Terrain._split_render_surface(surface, 128.0):
		var mi := MeshInstance3D.new()
		mi.mesh = cell
		mi.material_override = Terrain.land_material()
		land.add_child(mi)
	_add_outer_spurs(surface)
	preload("res://scripts/land_cover.gd").install(self, heights, w, d, Vector2(X0, Z0), STEP, 4, 0.5, Rect2())
	var body := StaticBody3D.new(); body.name = "Ground"
	var cs := CollisionShape3D.new(); var hm := HeightMapShape3D.new()
	hm.map_width = w; hm.map_depth = d; hm.map_data = heights
	cs.shape = hm; cs.scale = Vector3(STEP, 1, STEP)
	body.position = Vector3((X0 + X1) * 0.5, 0, (Z0 + Z1) * 0.5)
	body.add_child(cs)
	add_child(body)
	for g in GORGES:                                                          # rope bridges over the gorges
		var a: Array = PADS[g[0]]; var b: Array = PADS[g[1]]
		var pa := Vector3(a[0], a[2], a[1]); var pb := Vector3(b[0], b[2], b[1])
		var dir := (pb - pa); dir.y = 0; dir = dir.normalized()
		var rb := RopeBridge.new().build(pa + dir * (a[3] - 1.5) + Vector3(0, 0.05, 0), pb - dir * (b[3] - 1.5) + Vector3(0, 0.05, 0), 1.2)
		add_child(rb)
		bridges.append(rb)
	_plant()
	_cairns()
	preload("res://scripts/visual/strata.gd").mountain(self)
	towns = ClimbTowns.new().build(level,self)                                      # Lantern Pass, the monastery
	add_child(towns)
	add_child(FORTRESS.new().build(self))
	alf_farm = AlfFarm.new().build(self)
	add_child(alf_farm)
	level.weed = alf_farm.weed
	return self


## Stone cairns at the trail's bends, on the outside: you can see the next one from the last.
var cairns: Array = []
var towns: ClimbTowns
var alf_farm: AlfFarm
func _cairns() -> void:
	for i in range(1, TRAIL.size() - 1):
		var p: Vector3 = TRAIL[i]
		var prev: Vector3 = TRAIL[i - 1]; var nxt: Vector3 = TRAIL[i + 1]
		var d0 := Vector2(p.x - prev.x, p.y - prev.y).normalized(); var d1 := Vector2(nxt.x - p.x, nxt.y - p.y).normalized()
		var out := (d0 - d1)                                                # (the outside of the bend)
		if out.length() < 0.2:
			out = Vector2(-d0.y, d0.x)
		out = out.normalized() * (TRAIL_W + 1.3)
		var at := Vector3(p.x + out.x, 0, p.y + out.y)
		at.y = land_face_y(at.x, at.z) - 0.075
		cairns.append(Paths.cairn(self, at, i))


# ------------------------------------------------------------------ the shape

static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new(); _noise.seed = 71; _noise.frequency = 0.012; _noise.fractal_octaves = 4
	return _noise


## The land's height at [x, z]: a massif rising north to the peak, falling away at the sides, joined to the
## town's terrain at the seam; then the trail, the pads and the gorges cut into it.
func height_at(x: float, z: float) -> float:
	var t := clampf((-z - 240.0) / 690.0, 0.0, 1.0)
	var h := 18.0 + t * 175.0 + noise().get_noise_2d(x, z) * 34.0 + absf(noise().get_noise_2d(x * 0.4 + 300.0, z * 0.4)) * 30.0
	h -= smoothstep(170.0, 255.0, absf(x)) * 150.0                            # the mountain falls away at its sides
	h += _eastern_summits(x, z)
	h -= smoothstep(-940.0, -995.0, z) * 160.0                               # and beyond the peak
	if z > -300.0 and terrain:                                                # the seam: into the town's terrain
		var k := smoothstep(-300.0, -244.0, z)
		h = lerpf(h, terrain.ground_y(x, -240.0), k)
	return AlfFarm.shape(x, z, shape(x, z, FORTRESS.grade(x,z,h)))



## The eastern skyline is a single folded ridge, not two cones. Four
## weathered crests run down into shared saddles and broad, attached roots.
static func _eastern_summits(x: float, z: float) -> float:
	if x < 123.0 or x > 255.0 or z < -879.0 or z > -395.0:
		return 0.0
	const CRESTS := [
		Vector3(192.0,-473.0,109.0), Vector3(205.0,-570.0,134.0),
		Vector3(171.0,-683.0,118.0), Vector3(204.0,-787.0,151.0)]
	var p := Vector2(x,z)
	var best := 0.0
	var crest_y := 0.0
	for i in CRESTS.size():
		var c: Vector3 = CRESTS[i]
		var dx := x-c.x
		var dz := z-c.y
		var cross := (dx + dz * (.23 if i%2 == 0 else -.19)) / (84.0 if dx < 0.0 else 61.0)
		var along := dz / (91.0 if dz < 0.0 else 104.0)
		var r := sqrt(cross*cross+along*along)
		if r >= 1.0:
			continue
		# A rounded shoulder first, then a narrower broken crag above it.
		var shoulder := pow(maxf(1.0-r*r,0.0),1.4)
		var crown := pow(maxf(1.0-r,0.0),1.55)
		var face := (shoulder*.55+crown*.45) * c.z
		if face > best:
			best = face
			crest_y = dz
	var spine_x := 188.0 + 13.0 * sin((z+534.0)*.015) + 6.0 * sin((z+727.0)*.032)
	var saddle := 33.0 * (1.0-smoothstep(14.0,74.0,absf(x-spine_x)))
	var roots := smoothstep(-879.0,-817.0,z) * (1.0-smoothstep(-454.0,-395.0,z))
	roots *= smoothstep(123.0,148.0,x) * (1.0-smoothstep(239.0,255.0,x))
	if roots < .001:
		return 0.0
	var n := noise()
	var split := n.get_noise_2d(z*4.7 + .68*x + crest_y*.034,x*.68-z*.13)
	var tributary := smoothstep(.41,.72,absf(split))
	# The steeper outer flank erodes into broad hollowed valleys below the
	# peaks while the saddles keep a continuous silhouette behind them.
	var outer := smoothstep(18.0,52.0,absf(x-spine_x))
	var erosion := tributary * outer * minf(best*.38,27.0)
	var shoulder_detail := n.get_noise_2d(p.x*1.8+74.0,p.y*1.77) * minf(best*.16,10.5)
	return (maxf(best,saddle)+saddle*.43-erosion+shoulder_detail) * roots


## The trail, the pads and the gorges, cut into any land at [x, z] of height [h] (the town's terrain uses this
## too, so the way up out of Summit Camp runs straight on).
static func shape(x: float, z: float, h: float) -> float:
	if z > -186.0:
		return h
	var p := Vector2(x, z)
	for key in PADS:                                                          # flat ground for the places
		var pd: Array = PADS[key]
		var dd := p.distance_to(Vector2(pd[0], pd[1]))
		if dd < pd[3] * 1.7:
			var k := 1.0 - smoothstep(pd[3], pd[3] * 1.7, dd)
			if dd < pd[3]:
				if key == "lantern_pass" or key == "monastery":
					return ClimbTowns.settlement_grade(p,pd[2],pd[2],key == "lantern_pass")
				return pd[2]
			h = lerpf(h, pd[2], k)
	for g in GORGES:                                                          # the gorges: deep, between the spires
		var a: Array = PADS[g[0]]; var b: Array = PADS[g[1]]
		var pa := Vector2(a[0], a[1]); var pb := Vector2(b[0], b[1])
		var tt := clampf((p - pa).dot(pb - pa) / (pb - pa).length_squared(), 0.0, 1.0)
		var dg := p.distance_to(pa.lerp(pb, tt))
		var outer_pad := minf(p.distance_to(pa)-a[3],p.distance_to(pb)-b[3])
		if outer_pad > 1.0 and dg < 36.0:
			var bridge_y := lerpf(a[2], b[2], tt)
			var core := (1.0-smoothstep(5.0,17.0,dg)) * 44.0
			var canyon := pow(1.0-smoothstep(0.0,36.0,dg),1.35) * (14.0+7.0*sin(tt*PI))
			var runoff_bed := noise().get_noise_2d(p.x*1.7,p.y*1.9)*7.5*(1.0-smoothstep(18.0,36.0,dg))
			var shoulder := maxf(0.0, minf(1.0,smoothstep(1.0,9.0,outer_pad)*(1.0-smoothstep(29.0,36.0,dg))))
			h = lerpf(h,minf(h,bridge_y-core-canyon+runoff_bed),shoulder)
	var best := INF; var ty := 0.0
	for i: int in Paths.upper_segments(p):
		if _bridged(i):
			continue
		var a2 := Vector2(TRAIL[i].x, TRAIL[i].y); var b2 := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t2 := clampf((p - a2).dot(b2 - a2) / (b2 - a2).length_squared(), 0.0, 1.0)
		var dd2 := p.distance_to(a2.lerp(b2, t2))
		if dd2 < best:
			best = dd2; ty = lerpf(TRAIL[i].z, TRAIL[i + 1].z, t2)
	if best < TRAIL_W * 3.2:
		h = lerpf(h, ty, 1.0 - smoothstep(TRAIL_W, TRAIL_W * 3.2, best))
	return MountGloomWharf.gorge_height(x, z, h)


## The stretch of trail from point [i] that the rope bridges carry (not carved: it's over the gorges).
static func _bridged(i: int) -> bool:
	return TRAIL[i].y == -576 and TRAIL[i + 1].y == -612


## Is [x, z] on the trail or a pad (no trees)?
static func clear(x: float, z: float) -> bool:
	if AlfFarm.clear(x, z):
		return true
	var p := Vector2(x, z)
	for key in PADS:
		var pd: Array = PADS[key]
		if p.distance_to(Vector2(pd[0], pd[1])) < pd[3] + 2.0:
			return true
	for i: int in Paths.upper_segments(p):
		var a := Vector2(TRAIL[i].x, TRAIL[i].y); var b := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < TRAIL_W * 1.8:
			return true
	return false


func ground_y(x: float, z: float) -> float:
	var fx := clampf((x - X0) / STEP, 0.0, w - 1.001); var fz := clampf((z - Z0) / STEP, 0.0, d - 1.001)
	var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j
	return lerpf(lerpf(heights[j * w + i], heights[j * w + i + 1], u), lerpf(heights[(j + 1) * w + i], heights[(j + 1) * w + i + 1], u), v)


## Exact piecewise triangular surface drawn by _mesh, for wide timber decks
## and materials laid a few centimeters above the real ground.
func land_face_y(x:float,z:float)->float:
	var fx:=clampf((x-X0)/STEP,0.0,w-1.001)
	var fz:=clampf((z-Z0)/STEP,0.0,d-1.001)
	var i:=int(fx); var j:=int(fz); var u:=fx-i; var v:=fz-j
	var a:=j*w+i
	var face := heights if face_heights.is_empty() else face_heights
	if u+v<=1.0:
		return face[a]+(face[a+1]-face[a])*u+(face[a+w]-face[a])*v
	return face[a+1+w]+(face[a+w]-face[a+1+w])*(1.0-u)+(face[a+1]-face[a+1+w])*(1.0-v)


## Where a pad is (on its ground).
static func pad(key: String) -> Vector3:
	var pd: Array = PADS[key]
	return Vector3(pd[0], pd[2], pd[1])


## The trail's length (m), end to end, bridges and all.
static func trail_length() -> float:
	var l := 0.0
	for i in TRAIL.size() - 1:
		l += Vector3(TRAIL[i].x, TRAIL[i].z, TRAIL[i].y).distance_to(Vector3(TRAIL[i + 1].x, TRAIL[i + 1].z, TRAIL[i + 1].y))
	return l


## Only the upper hiking path's visual ink is broken up. Keep painted
## fortress/yards and all trail grade, collision, and planting rules.
static func _trail_wear(x:float,z:float)->float:
	var old:=Paths.weight(x,z)
	var worn:=old
	if old>0.0 and old<1.0:
		var scuff:=sin(x*.17+z*.49)*.52+sin(x*.55-z*.23)*.34+sin(x*1.73+z*.88)*.14
		worn=clampf(old-.11*sin(old*PI)+scuff*.19*sin(old*PI),0.0,1.0)
	return maxf(worn,FORTRESS.path_ink(x,z))


## Route rainfall down the authored landscape. Softly share flow among
## lower neighbours so successive cuts branch instead of tracing grid axes.
func _rain_runoff() -> PackedFloat32Array:
	var flux := PackedFloat32Array()
	flux.resize(w*d)
	flux.fill(1.0)
	var order: Array[int] = []
	order.resize(w*d)
	for k in range(w*d):
		order[k] = k
	order.sort_custom(func(a: int,b: int): return heights[a] > heights[b] if heights[a] != heights[b] else a < b)
	var targets := PackedInt32Array()
	var downhill := PackedFloat32Array()
	targets.resize(8)
	downhill.resize(8)
	for k in order:
		var j := k / w
		var i := k % w
		if i <= 0 or i >= w-1 or j <= 0 or j >= d-1:
			continue
		var source := heights[k]
		var count := 0
		var total := 0.0
		for oz in range(-1,2):
			for ox in range(-1,2):
				if ox == 0 and oz == 0:
					continue
				var next := k + oz*w + ox
				var drop := source - heights[next]
				if drop <= .003:
					continue
				var rate := pow(drop * (.70710678 if ox != 0 and oz != 0 else 1.0),2.25)
				targets[count] = next
				downhill[count] = rate
				count += 1
				total += rate
		if total > .00001:
			for n in count:
				flux[targets[n]] += flux[k] * downhill[n] / total
	return flux


## Coarse raincut gullies and worn beds across the upper ranges. Leave
## loaded walkways, settlements and the two heights at the lower seam alone.
func _eroded_faces() -> PackedFloat32Array:
	var result := heights.duplicate()
	var rainfall := _rain_runoff()
	var n := Crag.noise()
	for j in range(1, d - 1):
		var z := Z0 + j * STEP
		var seam := 1.0 - smoothstep(-295.0, -248.0, z)
		if seam < .001:
			continue
		for i in range(1, w - 1):
			var k := j * w + i
			var dx := (heights[k+1] - heights[k-1]) / (2.0 * STEP)
			var dz := (heights[k+w] - heights[k-w]) / (2.0 * STEP)
			var slope := smoothstep(1.10, 2.05, Vector2(dx,dz).length())
			if slope < .001:
				continue
			var x := X0 + i * STEP
			if clear(x,z) or FORTRESS.clear(x,z) or ClimbTowns.market_clear(x,z) or ClimbTowns.shelves_clear(x,z):
				continue
			var weight := slope * seam * (1.0 - smoothstep(.04,.24,Paths.weight(x,z)))
			if weight < .001:
				continue
			var h := heights[k]
			var fold := n.get_noise_3d(x * .045, h * .026, z * .051)
			# Incised channels branch and vary in width with world position.
			# Each area inherits the same process, not the same repeated cut.
			var bank := n.get_noise_3d(x*.12 + fold*1.55, h*.033, z*.16 - fold*1.55)
			var raw := n.get_noise_3d(x*.24, h*.095, z*.22)
			var runoff := 1.0 - smoothstep(.025,.32,absf(bank + .18*fold))
			var toe := smoothstep(.21,.65,runoff) * (1.0-smoothstep(.64,.94,runoff))
			var f := fposmod((h + x*.18 - z*.13 + fold * 13.0) / 10.5,1.0)
			var bed := smoothstep(.08,.31,f) * (1.0-smoothstep(.61,.86,f))
			# Cross-slope neighbours define the two shoulders of the gully.
			# Subtract the surrounding discharge, so valleys do not all drop
			# by a constant amount. The result is geometry, not a dark stripe.
			var lateral := w if absf(dx) > absf(dz) else 1
			var flow := log(maxf(rainfall[k],1.0))
			var shoulder := .5*(log(maxf(rainfall[k-lateral],1.0))+log(maxf(rainfall[k+lateral],1.0)))
			var catchment := smoothstep(1.15,3.0,flow)
			var crease := smoothstep(.12,1.34,flow-shoulder) * catchment
			var notch := smoothstep(1.24,2.55,Vector2(dx,dz).length()) * crease
			var wash := lerpf(2.7,7.9,notch) * crease
			result[k] = h + weight * clampf(3.05 * bed - 1.96 * runoff + 1.07 * toe + 1.32 * raw - wash, -8.0, 3.1)
	return result


func _mesh() -> Array:
	face_heights = _eroded_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in d:
		for i in w:
			# Alpha is Terrain's geothermal channel, not opacity. The
			# upper mountain is cold; Gloom's soot is independent.
			st.set_color(Color(_trail_wear(X0 + i * STEP, Z0 + j * STEP),
				Paths.scorch(X0 + i * STEP, Z0 + j * STEP), 0.0, 0.0))
			st.add_vertex(Vector3(X0 + i * STEP, face_heights[j * w + i], Z0 + j * STEP))
	for j in d - 1:
		for i in w - 1:
			var a := j * w + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + w)
			st.add_index(a + 1); st.add_index(a + w + 1); st.add_index(a + w)
	st.generate_normals()
	return st.commit_to_arrays()


## Extend the look of the high ridge beyond its playable heightfield. Follow
## the exact edge samples and normals, then drop into non-walkable rock ribs.
## Leaving the existing grid alone preserves the many authored connections
## (mine, ferry and farm) while hiding the straight survey-grid silhouette.
func _add_outer_spurs(surface: Array) -> void:
	var heights_3d: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
	# SurfaceTool may reorder indexed vertices when it generates normals.
	# Gather the geometric boundary by grid coordinates, not buffer order.
	var grid := PackedInt32Array()
	grid.resize(w * d)
	for i in heights_3d.size():
		var p := heights_3d[i]
		var x := roundi((p.x - X0) / STEP)
		var z := roundi((p.z - Z0) / STEP)
		grid[z * w + x] = i
	var edge := PackedInt32Array()
	for j in range(d - 1, 0, -1):
		edge.append(grid[j * w])
	for i in w:
		edge.append(grid[i])
	for j in range(1, d):
		edge.append(grid[j * w + w - 1])
	# West shoulder, north cirque and east shoulder, each split for view culling.
	# The corner directions agree between adjacent patches.
	for a in range(0, edge.size() - 1, 48):
		var b := mini(a + 48, edge.size() - 1)
		var patch := _spur_patch(edge.slice(a, b + 1), heights_3d, normals, colors)
		var piece := MeshInstance3D.new()
		piece.name = "OuterRockRibs%d" % a
		piece.mesh = patch
		piece.material_override = Terrain.land_material()
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)


func _spur_patch(edge: PackedInt32Array, verts: PackedVector3Array,
		normals: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	const SHELVES := [0.0, 0.08, 0.25, 0.52, 0.77, 1.0]
	const SINK := [0.0, 0.09, 0.31, 0.52, 0.73, 1.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in SHELVES.size():
		for index in edge:
			var p := verts[index]
			var side := signf(p.x) * smoothstep(155.0, 260.0, absf(p.x))
			var north := 1.0 - smoothstep(Z0, Z0 + 84.0, p.z)
			var spread := Vector3(side, 0.0, -north).normalized()
			var chain := p.z + p.x * (1.5 * north)
			var cut := pow(absf(sin(chain * 0.032 + sin(chain * 0.010) * 1.3)), 3.0)
			var rock := noise().get_noise_2d(p.x + 142.0, p.z - 26.0)
			var lee := maxf(0.0, spread.x)
			var crown := maxf(_horn(p.z, -490.0, 42.0) * 36.0,
				maxf(_horn(p.z, -690.0, 53.0) * 66.0, _horn(p.z, -852.0, 44.0) * 48.0)) * lee
			var skirt := 52.0 + lee * 21.0 + cut * 33.0 + rock * 24.0 + crown * 0.26
			# The roots taper into the existing lower mountains at Summit Camp.
			skirt *= lerpf(0.10, 1.0, 1.0 - smoothstep(Z1 - 126.0, Z1, p.z))
			var v: Vector3 = p + spread * (skirt * SHELVES[layer])
			var foot := -93.0 + 24.0 * cut + rock * 18.0
			var strata := sin(chain * 0.081 + float(layer) * 0.72) * 7.0
			v.y = lerpf(p.y, minf(foot, p.y - 13.0), SINK[layer]) + strata * sin(PI * SHELVES[layer])
			# Three high horns on the east horizon, not a second walkable route.
			var ridge := 1.0 - smoothstep(0.06, 0.48, absf(SHELVES[layer] - 0.52))
			v.y += crown * ridge
			st.set_color(colors[index].lerp(Color(0, 0, 0, 0), minf(SHELVES[layer] * 4.0, 1.0)))
			st.add_vertex(v)
	var width := edge.size()
	for layer in SHELVES.size() - 1:
		for i in width - 1:
			var a := layer * width + i
			var b := a + width
			st.add_index(a); st.add_index(b); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	st.generate_normals()
	var arrays := st.commit_to_arrays()
	var face_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var seam := {}
	for i in edge:
		seam[verts[i]] = normals[i]
	var patch_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in patch_verts.size():
		if seam.has(patch_verts[i]):
			face_normals[i] = seam[patch_verts[i]]
	arrays[Mesh.ARRAY_NORMAL] = face_normals
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return patch


static func _horn(z: float, center: float, half_width: float) -> float:
	var d_: float = (z - center) / (half_width * (1.0 if z < center else 1.45))
	return pow(maxf(0.0, 1.0 - absf(d_)), 0.82)


## Snowy pines, bushes and rocks over the slopes (never on the trail or the pads), thinning out up high.
func _plant() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 91
	var kinds := {"pines": [], "bush_snow": [], "boulders": [], "rocks_b": [], "rocks_d": []}
	for k in 3200:
		var x := rng.randf_range(X0 + 10, X1 - 10); var z := rng.randf_range(Z0 + 10, Z1 - 10)
		if clear(x, z):
			continue
		var y := ground_y(x, z)
		var gx := ground_y(x + 2.0, z) - ground_y(x - 2.0, z); var gz := ground_y(x, z + 2.0) - ground_y(x, z - 2.0)
		if Vector2(gx, gz).length() > 2.6 or y < 0.0:
			continue
		var up := clampf((y - 20.0) / 170.0, 0.0, 1.0)                       # higher: fewer trees, more rock
		var r := rng.randf()
		var kind: String = "pines" if r < 0.55 * (1.0 - up * 0.8) else ("bush_snow" if r < 0.7 else ["boulders", "rocks_b", "rocks_d"][rng.randi() % 3])
		var hgt: float = {"pines": rng.randf_range(4.5, 8.0), "bush_snow": rng.randf_range(0.8, 1.6)}.get(kind, rng.randf_range(0.6, 2.4))
		var orientation := Basis(Vector3.UP, rng.randf() * TAU)
		if not ClimbTowns.market_clear(x, z) and not ClimbTowns.shelves_clear(x,z) and not FORTRESS.clear(x,z):
			kinds[kind].append([orientation, hgt, Vector3(x, y - hgt * 0.04, z)])
	for kind in kinds:
		var km := Terrain.kit_mesh(kind)
		if km.is_empty() or kinds[kind].is_empty():
			continue
		var transforms: Array[Transform3D] = []
		for e: Array in kinds[kind]:
			transforms.append(Transform3D((e[0] as Basis).scaled(Vector3.ONE * (km[1] as float) * e[1]), e[2]))
		plants += transforms.size()
		# The approach spans several valleys. Let each viewport reject
		# off-camera trees and boulders just as it does for the shrubs.
		if Terrain._foliage_cells_supported():
			preload("res://scripts/pine_render_chunks.gd").add_to(self, km[0], transforms, "Plants_" + kind, 160.0)
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = km[0]
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i, transforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "Plants_" + kind
		add_child(mmi)
