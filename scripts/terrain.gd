extends Node3D
class_name Terrain
## The land itself, instead of boxes of rock: one big sculpted heightfield all round the town and the climb.
##  - Round the town it's rolling snowy hills you can wander up into: dotted with pines, bushes and rocks,
##    rising gently and then steeply into mountainsides (too steep to climb out over).
##  - South past the lookout it falls away down to the valley city.
##  - Along the climb (the shelf, the canyon, the chasm, the summit) it rises as sheer cliffs from the edges
##    of the path into the mountains (the old walls are still there as invisible collision, so no puzzle
##    can be walked round from above).
## Heights come from the level's floors (every ground() it laid): inside a floor the land sits just below it;
## outside it rises with the distance from the nearest floor, plus noise. Built once and cached.

const STEP := 2.5                    # metres between grid points (the collision's)
const SUB := 2                      # the mesh you see is finer: this many per step
const X0 := -220.0                  # (out west past Jade Valley: the honey bog)
const X1 := 160.0
const Z0 := -240.0
const Z1 := 110.0
const TOWN_Z := -26.0               # south of this: town hills; north: the climb's cliffs
const LOOKOUT_Z := 62.0             # south of this the land drops to the valley
const VALLEY_Y := -21.0


const STUMP_WOOD := preload("res://scripts/world/stump_wood.gd")
const LOWER := preload("res://scripts/world/lower_slopes.gd")
## New pieces of land, set into this one: where covers(x, z) says so theirs is the ground (ground_y(x, z)), and this one has a hole.
## Each has a BOX (all of it lies inside) and an `old` it's told how high this land was, to meet it at the edge.
const SET_IN := [preload("res://scripts/world/bog_land.gd"), preload("res://scripts/world/jade_land.gd"), preload("res://scripts/world/lantern_land.gd"), preload("res://scripts/world/farm_land.gd"), preload("res://scripts/world/dock_land.gd"), LOWER]

const RENDER_CELL := 60.0
const START_CACHE := preload("res://scripts/terrain_startup_cache.gd")
var _legacy_basis := PackedFloat32Array()
# Preserve the full render samples for shoreline fitting and keep terrain
# collision unchanged. On Android the original GPU mesh is not retained.
static var _cache := {} # key -> [single mesh or null, heights, w, d, render vertices?, chunks?]

var heights := PackedFloat32Array()
var w := 0
var d := 0
var floors: Array = []              # [x0, z0, x1, z1, y]
var noise: FastNoiseLite
var trees: Node3D
var bushes: Node3D
var glacier_grounding := {"reseated":0,"culled":0,"pine_stands":0}
const PROP_SEATING := preload("res://scripts/terrain_prop_seating.gd")
var rocks: Node3D
var plants := 0                     # (tests)


## Extend foliage cells to desktop Compatibility/fallback. Land surface
## cells work on every renderer; Forward+ foliage keeps its existing batching.
static func _foliage_cells_supported() -> bool:
	return OS.has_feature("android") or RenderingServer.get_current_rendering_method() == &"gl_compatibility"


func build(floors_: Array, streamed_low:Node3D=null) -> Terrain:
	name = "Terrain"
	floors = floors_
	noise = FastNoiseLite.new()
	noise.seed = 9; noise.frequency = 0.018; noise.fractal_octaves = 4
	var fingerprint := START_CACHE.signature(floors,River.levels(_raw_height)) if LOWER.there() else ""
	var key := str(floors.hash())+":"+str(LOWER.there())+":"+fingerprint
	if not _cache.has(key):
		var data := _startup_data(fingerprint)
		# Partition on the CPU. Upload each cell once, without uploading
		# and reading back a temporary mesh of the entire mountain.
		var source: Array = data[0]
		var bare: bool = source.is_empty() or not source[Mesh.ARRAY_VERTEX] or not source[Mesh.ARRAY_INDEX]          # (every bit of it has a new piece of land on it: nothing to draw)
		var cells: Array[ArrayMesh] = []
		if not bare: cells = _split_render_surface(source)
		if cells.is_empty() and not bare:
			var fallback := ArrayMesh.new()
			fallback.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source)
			data[0] = fallback
		else:
			data.append(cells)
			data[0] = null
		_cache[key] = data
	var c: Array = _cache[key]
	heights = c[1]; w = c[2]; d = c[3]
	var finish := land_material()
	if c.size() >= 6:
		var draw_surface := Node3D.new()
		draw_surface.name = "TerrainSurfaceCells"
		add_child(draw_surface)
		for cell: ArrayMesh in c[5]:
			var mi := MeshInstance3D.new()
			mi.mesh = cell
			mi.material_override = finish
			draw_surface.add_child(mi)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = c[0]
		mi.material_override = finish
		add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = w; hm.map_depth = d; var collision_heights := heights.duplicate()
	# Keep the sampled landscape intact; only the collision mesh has the portal opening.
	for j in range(maxi(0, floori((-154.0 - Z0) / STEP)), mini(d, ceili((-135.0 - Z0) / STEP) + 1)):
		for i in range(maxi(0, floori((-190.0 - X0) / STEP)), mini(w, ceili((-172.0 - X0) / STEP) + 1)):
			if BeeCavePassage.terrain_opening(X0 + i * STEP, Z0 + j * STEP):
				collision_heights[j * w + i] = NAN
	_open_collision(collision_heights)
	hm.map_data = collision_heights
	cs.shape = hm
	cs.scale = Vector3(STEP, 1, STEP)
	body.position = Vector3((X0 + X1) * 0.5, 0, (Z0 + Z1) * 0.5)
	body.add_child(cs)
	add_child(body)
	_fill_bee_portal_fringe(collision_heights)
	preload("res://scripts/land_cover.gd").install(self, heights, w, d, Vector2(X0, Z0), STEP, 4, 1.5, Rect2(-204, -228, 50, 110))
	if LOWER.there(): add_child(streamed_low if is_instance_valid(streamed_low) else LOWER.put_up())
	_plant()
	return self


## Where new land's set in it has its own collider. This one's left out there, and along the edge it goes in underneath.
func _open_collision(hs: PackedFloat32Array) -> void:
	for piece in SET_IN:
		var box: Rect2 = piece.BOX; var ours := {}
		for j in range(maxi(0, int((box.position.y - Z0) / STEP)), mini(d, int((box.end.y - Z0) / STEP) + 2)):
			for i in range(maxi(0, int((box.position.x - X0) / STEP)), mini(w, int((box.end.x - X0) / STEP) + 2)):
				if piece.covers(X0 + i * STEP, Z0 + j * STEP): ours[Vector2i(i, j)] = true
		for c: Vector2i in ours:
			var inside := true
			for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				if not ours.has(c + q): inside = false; break
			var k := c.y * w + c.x
			if inside: hs[k] = NAN
			elif not is_nan(hs[k]): hs[k] = minf(hs[k], piece.old.call(X0 + c.x * STEP, Z0 + c.y * STEP)) - 0.15


## Partition intact triangles by centroid. Copy the existing attributes
## exactly, including border normals, so neither terrain detail nor shadow
## coverage depends on which cell the camera is looking at.
static func _split_render_surface(src: Array, cell_size := RENDER_CELL) -> Array[ArrayMesh]:
	var positions: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = src[Mesh.ARRAY_COLOR]
	var source_indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var result: Array[ArrayMesh] = []
	if positions.is_empty() or normals.size() != positions.size() or colors.size() != positions.size() or source_indices.is_empty():
		return result
	var buckets := {}
	for j in range(0, source_indices.size(), 3):
		var center := (positions[source_indices[j]] + positions[source_indices[j + 1]] + positions[source_indices[j + 2]]) / 3.0
		var key := Vector2i(floori(center.x / cell_size), floori(center.z / cell_size))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(j)
	for offsets: Array in buckets.values():
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var tint := PackedColorArray()
		var indices := PackedInt32Array()
		var remap := {}
		for start: int in offsets:
			for face_vertex in 3:
				var i := source_indices[start + face_vertex]
				if not remap.has(i):
					remap[i] = verts.size()
					verts.append(positions[i])
					norms.append(normals[i])
					tint.append(colors[i])
				indices.append(remap[i])
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = tint
		arrays[Mesh.ARRAY_INDEX] = indices
		var cell := ArrayMesh.new()
		cell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.append(cell)
	return result


## HeightMap holes discard whole 2.5 m triangles when one vertex is NaN.
## Put back the unaffected part of those triangles at the visual mesh's
## 1.25 m spacing. The tunnel and skylight cuts stay open, but the solid
## shoulders no longer have invisible gutters beside their rock.
func _fill_bee_portal_fringe(cut: PackedFloat32Array) -> void:
	var faces := PackedVector3Array()
	for j in range(floori((-154.0 - Z0) / STEP), ceili((-135.0 - Z0) / STEP)):
		for i in range(floori((-190.0 - X0) / STEP), ceili((-172.0 - X0) / STEP)):
			var k := j * w + i
			var a := Vector3(X0 + i * STEP, heights[k], Z0 + j * STEP)
			var b := Vector3(a.x + STEP, heights[k + 1], a.z)
			var c := Vector3(a.x, heights[k + w], a.z + STEP)
			var d := Vector3(b.x, heights[k + w + 1], c.z)
			if is_nan(cut[k]) or is_nan(cut[k + 1]) or is_nan(cut[k + w]):
				_bee_portal_small_faces(faces, a, b, c)
			if is_nan(cut[k + 1]) or is_nan(cut[k + w]) or is_nan(cut[k + w + 1]):
				_bee_portal_small_faces(faces, b, d, c)
	if faces.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "BeePortalTerrainFringe"
	var hit := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.set_faces(faces)
	hit.shape = mesh
	body.add_child(hit)
	add_child(body)


static func _bee_portal_small_faces(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var ab := a.lerp(b, 0.5)
	var bc := b.lerp(c, 0.5)
	var ac := a.lerp(c, 0.5)
	for tri: Array in [[a, ab, ac], [ab, b, bc], [ac, bc, c], [ab, bc, ac]]:
		var center: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
		if not BeeCavePassage.terrain_opening(center.x, center.z):
			faces.append_array(PackedVector3Array(tri))


# ------------------------------------------------------------------ the shape of the land

## The floor nearest [x, z]: [distance outside it (0 inside), its height].
func _nearest(x: float, z: float) -> Array:
	var best_sq := INF; var y := 0.0
	for f in floors:
		var dx := maxf(maxf(f[0] - x, x - f[2]), 0.0)
		var dz := maxf(maxf(f[1] - z, z - f[3]), 0.0)
		var d_sq := dx * dx + dz * dz
		if d_sq == 0.0: # the first overlapping floor won ties before too
			return [0.0, f[4]]
		if d_sq < best_sq:
			best_sq = d_sq; y = f[4]
	return [sqrt(best_sq), y]


## The land's height, with the river's channel cut in.
func height_at(x: float, z: float) -> float:
	var nearest := _nearest(x, z)
	var h := _raw_height_near(x, z, nearest)
	if nearest[0] <= 0.0:
		# Bring the hidden terrain up to the north lip of the Summit Camp floor.
		# Taper into the trail shoulders; the surrounding boundary guards stay put.
		var summit_y := MountainLevel.SUMMIT.y
		if is_equal_approx(nearest[1], summit_y) and z >= -190.0 and z < -184.75 and x > -6.0 and x < 8.5:
			var across := smoothstep(-6.0, -2.5, x) * (1.0 - smoothstep(5.0, 8.5, x))
			var seam := 1.0 - smoothstep(-190.0, -184.75, z)
			return lerpf(h, summit_y - 0.06, across * seam)
		# Match the heightfield to the far edge of Cloud Dock underneath the hidden path,
		# rather than leaving the normal 1.2 m terrain-to-floor drop at the trail mouth.
		if z > -54.5 and z < -46.5 and x > 63.0 and x <= 66.0:
			var guide := smoothstep(63.0, 65.0, x) * (1.0 - smoothstep(2.5, 4.0, absf(z + 50.5)))
			return lerpf(h, 31.97, guide)
		return Valley.west_entry_grade(x,z,h)
	h = HighMountain.shape(x, z, Valley.shape(x, z, _gorges(x, z, River.carve(x, z, h))))
	return Valley.west_entry_grade(x, z, MedusaShrine.shape_land(x, z, h) + _cloud_dock_escarpment(x, z))


## One connected headwall behind the east quay, sampled by both terrain
## collision and the visible mesh. Leave the pier, boarding corridor and
## shrine approach unchanged. The existing rock lip supplies its overhang.
static func _cloud_dock_escarpment(x: float, z: float) -> float:
	if x < 77.0 or x > 146.0 or z <= -66.0 or z >= -47.0:
		return 0.0
	# Broad, skewed shoulders instead of narrow tips. The front first
	# rises through broken strata, then runs across a rounded rock crown.
	var north_edge := -65.65 + .44*sin(x*.38) + .22*cos(x*.81)
	var shoulder_lip := -59.15 + 1.1*sin((x-85.0)*.15)
	var front := smoothstep(north_edge,shoulder_lip,z)
	var back := 1.0-smoothstep(-53.2+.93*cos(x*.17),-47.0,z)
	var sides := smoothstep(77.0,87.6,x)*(1.0-smoothstep(129.0,146.0,x))
	var collar := 7.5 + 15.8*(1.0-smoothstep(3.5,13.5,absf(x-89.6)))
	collar += 16.9*(1.0-smoothstep(4.8,15.3,absf(x-108.2)))
	collar += 16.5*(1.0-smoothstep(3.4,14.5,absf(x-127.5)))
	# Erosion follows the fall line. Gully size stays small relative to
	# the shoulder; the main silhouette doesn't inherit the fine pattern.
	var fall := x - z*.34 + 1.1*sin(z*.42)
	var cuts := smoothstep(.76,.98,sin(fall*.66+1.45*cos(fall*.15)))
	var deep := smoothstep(.04,.42,front)*(1.0-smoothstep(.67,.95,front))
	# Wide cut-back benches in the actual slope, not props on the face.
	# Their grade drifts sideways along the bedding rather than stepping
	# the whole mountain at one common altitude.
	var bed := front + .10*sin(x*.217) + .064*sin(x*.419+z*.11)
	var ribs := smoothstep(.14,.28,bed)*.31 + smoothstep(.44,.56,bed)*.33
	ribs += .36*smoothstep(.69,.84,bed)
	var stepped := lerpf(front,ribs,.47*deep)
	var strata := sin((z-north_edge)*2.04+x*.154) + sin(z*.97-x*.29)*.55
	var benches := .91 + .09*smoothstep(.25,.83,front) + .042*strata*deep
	var top_wear := 1.06*sin(x*.42+z*.18) + .62*sin(x*.62-z*.19)
	var rock := maxf(0.0,(collar*benches - cuts*(1.25+2.98*deep) + top_wear)
		*stepped*back*sides)
	# The existing cantilever roots into a broad back shoulder. Rise
	# behind the covered walk, with its solid lip and headroom untouched.
	var peg := x-87.1+(z+62.7)*.46
	var outcrop := 3.0*(1.0-smoothstep(3.0,8.0,absf(peg)))
	outcrop *= smoothstep(-66.0,-62.8,z)*(1.0-smoothstep(-60.7,-53.8,z))
	# The old shrine path and temple platform must cut through the rock,
	# not intersect it. Full protection extends past the rendered/collision
	# sampling offsets at their shoulders.
	var p := Vector2(x,z)
	var trail_gap := MedusaShrine.trail_at(p).x
	var route_mask := smoothstep(3.5,6.9,trail_gap)
	var area := MedusaShrine.AREA
	var temple_gap := p.distance_to(p.clamp(area.position,area.end))
	var temple_mask := smoothstep(1.25,4.35,temple_gap)
	return (rock + outcrop)*route_mask*temple_mask



## Gorges: deep cuts between peaks (the rope bridges cross them). [from, to, half-width, floor height]
const GORGES := [[Vector2(40.0, -86.0), Vector2(149.5, -86.0), 14.0, -6.0]]   # (the ravine north of Cloud Dock: the dolphin ferry's berth)

func _gorges(x: float, z: float, h: float) -> float:
	for g in GORGES:
		var a: Vector2 = g[0]; var b: Vector2 = g[1]
		var p := Vector2(x, z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var d := p.distance_to(a.lerp(b, t))
		var w: float = g[2]
		if d < w * 1.6:
			var cut: float = g[3] + maxf(0.0, d - w * 0.5) * 2.2              # (steep walls up from the floor)
			h = lerpf(h, minf(h, cut), 1.0 - smoothstep(w * 1.1, w * 1.6, d))
	# Only the east extension gets a wider flight pocket. Preserve the
	# original near berth, paths and all southern streams; cut a true cliff
	# under the new two hulls rather than sinking them into snowy rock.
	if x>69.0 and x<159.5 and z<-66.5 and z>-120.0:
		# The north throat widens gradually; leave the west timber ferry
		# basin unchanged near its edge instead of cutting a fin in the rim.
		var east_shelf:=lerpf(83.8,69.0,smoothstep(96.0,109.0,-z))
		var side:=smoothstep(east_shelf,85.0,x)*(1.0-smoothstep(154.0,159.5,x))
		var distance:=absf(z+93.0)
		var harbor:float=-7.8+maxf(0.0,distance-12.0)*2.18
		h=lerpf(h,minf(h,harbor),side*(1.0-smoothstep(22.0,26.5,distance)))
	return h


func _raw_height(x: float, z: float) -> float:
	return _raw_height_near(x, z, _nearest(x, z))


func _raw_height_near(x: float, z: float, nf: Array) -> float:
	var dist: float = nf[0]
	var floor_y: float = nf[1]
	if dist <= 0.0:
		return floor_y - 1.2                                                  # (tucked under the floor)
	if absf(x) < 12.5 and z < MountainLevel.CHASM_Z0 and z > MountainLevel.CHASM_Z1:
		return -40.0                                                          # the chasm: a long way down
	var n := noise.get_noise_2d(x, z)                                        # -1..1
	var h: float
	if z > TOWN_Z:
		# hills round the town: a soft rise, lumpy, then steep mountainsides from ~45 m out
		var edge := 40.0 + n * 14.0                                          # (where the hills turn to mountain wanders)
		var soft := 12.0 * pow(smoothstep(0.0, 40.0, dist), 1.2)
		var steep := 48.0 * smoothstep(edge, edge + 55.0, dist)
		var ridges := absf(noise.get_noise_2d(x * 2.3, z * 2.3)) * 10.0 * smoothstep(20.0, 60.0, dist)
		h = floor_y + soft + steep + ridges + n * 4.0 * smoothstep(0.0, 8.0, dist) + 1.6 * smoothstep(0.0, 2.0, dist)
		if z > LOOKOUT_Z:                                                     # down to the valley beyond the lookout
			var fall := smoothstep(LOOKOUT_Z, LOOKOUT_Z + 30.0, z)
			h = lerpf(h, VALLEY_Y + n * 2.0 + 30.0 * smoothstep(60.0, 120.0, absf(x)), fall)
	else:
		# the climb: sheer cliffs from the path's edge up past the old wall tops, then the mountains
		var cliff := pow(smoothstep(1.0, 9.0, dist), 0.7)                 # (steep, but a face with some depth to it)
		if z > -44.0 and x < 0.0:
			cliff = pow(smoothstep(3.2, 10.0, dist), 0.7)                              # (room for the terrace's mountain path)
		h = floor_y + (34.0 - floor_y) * cliff + 45.0 * smoothstep(10.0, 90.0, dist) + n * 6.0 * smoothstep(2.0, 12.0, dist)
	return h


## Only cache the current fully covered old render field. The source land
## itself is still built/registered exactly as before. Cache restores the
## original pre-set-in grid callbacks required by adjoining land and river.
func _startup_data(fingerprint: String) -> Array:
	var width:=int((X1-X0)/STEP)+1
	var depth:=int((Z1-Z0)/STEP)+1
	var probe_count:=((width-1)*SUB+1)*((depth-1)*SUB+1)
	var hit:=START_CACHE.read(fingerprint,width,depth,probe_count)
	if not hit.is_empty() and LOWER.there():
		w=width;d=depth;_legacy_basis=hit.legacy_basis
		River.levels(_raw_height)
		for piece in SET_IN:
			var mw:=w;var was:=_legacy_basis
			piece.old=func(x: float,z: float)->float:return LOWER.ground_y(x,z) if piece!=LOWER and LOWER.there() else _grid_at(was,mw,x,z)
		if "--startup-profile" in OS.get_cmdline_user_args():print("STARTUP PROFILE terrain exact disk cache hit")
		return [[],hit.collision_heights,w,d,hit.visual_probes]
	var data:=_make()
	if not fingerprint.is_empty() and data[0].is_empty() and LOWER.there():
		var saved:=START_CACHE.write(fingerprint,w,d,_legacy_basis,data[1],data[4])
		if "--startup-profile" in OS.get_cmdline_user_args():print("STARTUP PROFILE terrain exact disk cache written=",saved)
	return data


func _make() -> Array:
	River.levels(_raw_height)                                                 # (where the river's water runs)
	w = int((X1 - X0) / STEP) + 1
	d = int((Z1 - Z0) / STEP) + 1
	var hs := PackedFloat32Array(); hs.resize(w * d)
	for j in d:
		var z := Z0 + j * STEP
		for i in w:
			hs[j * w + i] = height_at(X0 + i * STEP, z)
	var was := hs.duplicate()                                                  # (as it was, before anything was set into it: what's drawn, and what the new land meets)
	for piece in SET_IN:                                                        # (they meet the new slopes where those are the neighbour, this land where it still is)
		var mw := w; piece.old = func(x: float, z: float) -> float: return LOWER.ground_y(x, z) if piece != LOWER and LOWER.there() else _grid_at(was, mw, x, z)
		var box: Rect2 = piece.BOX
		for j in range(maxi(0, int((box.position.y - Z0) / STEP)), mini(d, int((box.end.y - Z0) / STEP) + 2)):
			for i in range(maxi(0, int((box.position.x - X0) / STEP)), mini(w, int((box.end.x - X0) / STEP) + 2)):
				if piece.covers(X0 + i * STEP, Z0 + j * STEP): hs[j * w + i] = piece.ground_y(X0 + i * STEP, Z0 + j * STEP)
	_legacy_basis=was
	# the mesh: a finer grid than the collision's (SUB per step), and on the steep faces the rock pushed in
	# and out along its layers (crags, ledges, gullies) instead of smooth smeared slabs
	var rw := (w - 1) * SUB + 1; var rd := (d - 1) * SUB + 1
	var rs := STEP / SUB
	var verts := PackedVector3Array(); verts.resize(rw * rd)
	var cn := Crag.noise()
	for j in rd:
		for i in rw:
			var x := X0 + i * rs; var z := Z0 + j * rs
			var y := _grid_y(was, x, z)
			var gx := _grid_y(was, x + 1.0, z) - _grid_y(was, x - 1.0, z)
			var gz := _grid_y(was, x, z + 1.0) - _grid_y(was, x, z - 1.0)
			var g := Vector2(gx, gz) * 0.5                                    # rise per metre
			var steep := smoothstep(0.9, 2.2, g.length())
			var p := Vector3(x, y, z)
			if steep > 0.0 and y > -30.0:
				var out := -g.normalized()                                    # (downhill, out of the face)
				var lump := cn.get_noise_3d(x * 0.35, y * 0.5, z * 0.35)
				var f := fposmod(y * 0.28 + cn.get_noise_3d(x * 0.05, 0.0, z * 0.05) * 1.5, 1.0)
				var ledge := smoothstep(0.4, 0.75, f) * (1.0 - smoothstep(0.85, 1.0, f))
				var gully := smoothstep(0.55, 0.85, absf(cn.get_noise_3d(x * 0.18, y * 0.04, z * 0.18)))
				var push := clampf(lump * 1.3 + ledge * 1.4 - gully * 1.6, -1.6, 1.2) * steep
				p += Vector3(out.x, 0, out.y) * push
				p.y += (ledge - 0.5) * 0.6 * steep
			# Rock profile only: keep the walkable collider and both cave holes intact.
			if x > -212.0 and x < -152.0 and z > -179.0 and z < -120.0:
				var relief := _bee_headwall_relief(Vector3(x, y, z), g, cn)
				var drift := Vector2(p.x - x, p.z - z) + Vector2(relief.x, relief.z)
				drift = drift.limit_length(1.6)
				p = Vector3(x + drift.x, p.y + relief.y, z + drift.y)
			# Keep the render surface a single-valued heightfield in plan.
			# At 0.32 of a grid step adjacent vertices cannot exchange
			# winding, even across two differently oriented rock grooves.
			var bounded := Vector2(p.x-x,p.z-z).limit_length(rs*0.32)
			var visual_xz := Vector2(x,z)+bounded
			verts[j * rw + i] = Vector3(visual_xz.x,p.y,visual_xz.y)
	# Keep the indexed source grid intact. SurfaceTool.generate_normals on
	# this shared grid (85,705 vertices, not a multiple of three) can reject
	# normal generation. Determine surviving faces first: the fully baked
	# lower mountain currently covers this legacy render field, so do not
	# waste time allocating/painting a duplicate render surface underneath it.
	var indices:=PackedInt32Array();indices.resize((rw-1)*(rd-1)*6)
	var cursor:=0
	for j in rd - 1:
		for i in rw - 1:
			var a := j * rw + i
			var x := X0 + (float(i) + 0.5) * rs
			var z := Z0 + (float(j) + 0.5) * rs
			if x > -187.0 and x < -175.0 and z > -152.0 and z < -138.0 and BeeCavePassage.terrain_opening(x, z):
				continue
			if set_in(x, z) != null: continue
			indices[cursor]=a;indices[cursor+1]=a+1;indices[cursor+2]=a+rw
			indices[cursor+3]=a+1;indices[cursor+4]=a+rw+1;indices[cursor+5]=a+rw
			cursor+=6
	if cursor==0:
		# Keep the exact visual height samples for shoreline/prop probes and
		# the collision heights; only the nonexistent render surface is skipped.
		return [[],hs,w,d,verts]
	indices.resize(cursor)
	var colors:=PackedColorArray();colors.resize(verts.size())
	for i in verts.size():
		var v:=verts[i]
		colors[i]=Color(Paths.weight(v.x,v.z),0,Paths.lush(v.x,v.z),Paths.thermal(v))
	return [_indexed_render_arrays(verts,colors,indices),hs,w,d,verts]


## Smooth area-weighted vertex normals over only surviving indexed faces.
## Godot uses clockwise front faces; reverse cross keeps flat land +Y.
## Omitted cave/land cells contribute nothing. Collision uses hs unchanged.
static func _indexed_render_arrays(positions: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> Array:
	var normals:=PackedVector3Array()
	normals.resize(positions.size())
	for i in range(0,indices.size(),3):
		var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
		var face:Vector3=(positions[c]-positions[a]).cross(positions[b]-positions[a])
		normals[a]+=face;normals[b]+=face;normals[c]+=face
	for i in normals.size():
		if normals[i].length_squared()>1e-12:normals[i]=normals[i].normalized()
		else:normals[i]=Vector3.UP # unreferenced sample left by a cave or carved-out land cell
	var out:Array=[]
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=positions
	out[Mesh.ARRAY_NORMAL]=normals
	out[Mesh.ARRAY_COLOR]=colors
	out[Mesh.ARRAY_INDEX]=indices
	return out


## Distinct broken beds wrap the low headwall. Do not alter the land collider.
static func _bee_headwall_relief(p: Vector3, slope: Vector2, cn: FastNoiseLite) -> Vector3:
	var strength := smoothstep(-212.0, -201.0, p.x) * (1.0 - smoothstep(-163.0, -152.0, p.x))
	strength *= smoothstep(-179.0, -157.0, p.z) * (1.0 - smoothstep(-129.0, -120.0, p.z))
	strength *= smoothstep(-30.0, -22.0, p.y) * (1.0 - smoothstep(41.0, 73.0, p.y))
	strength *= smoothstep(1.0, 1.9, slope.length())
	# Keep x=-181 facade/route and skylight unobstructed over their full span.
	strength *= smoothstep(5.8, 11.2, absf(p.x + 181.0))
	if strength < 0.001:
		return Vector3.ZERO
	var ramp := p.y * 0.22 + p.x * 0.043 - p.z * 0.025
	ramp += cn.get_noise_3d(p.x * 0.36, p.y * 0.33, p.z * 0.28) * 1.25
	var bed := fposmod(ramp, 1.0)
	var shelf := smoothstep(0.22, 0.51, bed) * (1.0 - smoothstep(0.67, 0.94, bed))
	var seam := smoothstep(0.32, 0.75, absf(cn.get_noise_3d(p.x * 0.62, p.y * 0.08, p.z * 0.54)))
	var fracture := cn.get_noise_3d(p.x * 0.91, p.y * 0.47, p.z * 0.85)
	var push := (shelf * 1.54 - seam * 1.05 + fracture * 1.01 - 0.46) * strength
	var downhill := -slope.normalized()
	return Vector3(downhill.x * push, (shelf - seam * 0.7 - 0.2) * 0.33 * strength, downhill.y * push)


## The new piece of land that's the ground at (x, z), or null: it's this one.
static func set_in(x: float, z: float):
	for piece in SET_IN:
		if piece.covers(x, z): return piece
	return null


## Bilinear height from a height grid [hs] (while it's being made).
func _grid_y(hs: PackedFloat32Array, x: float, z: float) -> float: return _grid_at(hs, w, x, z)
static func _grid_at(hs: PackedFloat32Array, w: int, x: float, z: float) -> float:
	var d := hs.size() / w
	var fx := clampf((x - X0) / STEP, 0.0, w - 1.001); var fz := clampf((z - Z0) / STEP, 0.0, d - 1.001)
	var i := int(fx); var j := int(fz); var tx := fx - i; var tz := fz - j
	return lerpf(lerpf(hs[j * w + i], hs[j * w + i + 1], tx), lerpf(hs[(j + 1) * w + i], hs[(j + 1) * w + i + 1], tx), tz)


## The ground's height at [x, z] (bilinear, from the grid).
func ground_y(x: float, z: float) -> float:
	var piece = set_in(x, z)
	if piece != null: return piece.ground_y(x, z)
	var fx := clampf((x - X0) / STEP, 0.0, w - 1.001); var fz := clampf((z - Z0) / STEP, 0.0, d - 1.001)
	var i := int(fx); var j := int(fz); var tx := fx - i; var tz := fz - j
	var a := heights[j * w + i]; var b := heights[j * w + i + 1]
	var c := heights[(j + 1) * w + i]; var e := heights[(j + 1) * w + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, e, tx), tz)


var _over := {}                      # small square of ground -> the drawn triangles over it (see visual_surface_y)
var _over_src := PackedVector3Array()


static func _touches(box: Rect2, a: Vector3, b: Vector3, c: Vector3) -> bool:
	return maxf(a.x, maxf(b.x, c.x)) >= box.position.x and minf(a.x, minf(b.x, c.x)) <= box.end.x \
		and maxf(a.z, maxf(b.z, c.z)) >= box.position.y and minf(a.z, minf(b.z, c.z)) <= box.end.y


## Shoreline builders can seat timber in the rock that is actually drawn. Crag relief
## offsets that mesh horizontally, so sample the local triangles, not just the collider grid.
func visual_surface_y(x: float, z: float, vertices: PackedVector3Array) -> float:
	if vertices.is_empty() or set_in(x, z) != null:
		return ground_y(x, z)
	var rw := (w - 1) * SUB + 1
	var rd := (d - 1) * SUB + 1
	var step := STEP / SUB
	var ix := floori((x - X0) / step)
	var iz := floori((z - Z0) / step)
	if not is_same(vertices, _over_src):
		_over_src = vertices
		_over = {}
	var cell := Vector2i(ix, iz)
	var near = _over.get(cell)
	if near == null:                                             # the few triangles that lie over this little square
		near = PackedVector3Array()
		var radius := ceili(1.6 / step) + 1
		var box := Rect2(X0 + ix * step, Z0 + iz * step, step, step).grow(0.02)
		for j in range(maxi(0, iz - radius), mini(rd - 1, iz + radius + 1)):
			for i in range(maxi(0, ix - radius), mini(rw - 1, ix + radius + 1)):
				var n := j * rw + i
				var a := vertices[n]; var b := vertices[n + 1]; var c := vertices[n + rw]; var e := vertices[n + rw + 1]
				if _touches(box, a, b, c):
					near.append(a); near.append(b); near.append(c)
				if _touches(box, b, e, c):
					near.append(b); near.append(e); near.append(c)
		_over[cell] = near
	var point := Vector2(x, z)
	var top := -INF
	for k in range(0, near.size(), 3):
		top = maxf(top, _triangle_y(point, near[k], near[k + 1], near[k + 2]))
	return top if is_finite(top) else ground_y(x, z)


func visual_surface_vertices() -> PackedVector3Array:
	var c: Array = _cache.get(str(floors.hash()), [])
	if c.is_empty():
		return PackedVector3Array()
	if c.size() >= 5:
		return c[4]
	var mesh := c[0] as ArrayMesh
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


static func _triangle_y(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> float:
	var u := Vector2(b.x - a.x, b.z - a.z)
	var v := Vector2(c.x - a.x, c.z - a.z)
	var q := p - Vector2(a.x, a.z)
	var det := u.cross(v)
	if absf(det) < 0.00001:
		return -INF
	var u_weight := q.cross(v) / det
	var v_weight := u.cross(q) / det
	if u_weight < -0.0001 or v_weight < -0.0001 or u_weight + v_weight > 1.0001:
		return -INF
	return a.y + (b.y - a.y) * u_weight + (c.y - a.y) * v_weight


func _slope_up(x: float, z: float) -> float:
	var hl := ground_y(x - STEP, z); var hr := ground_y(x + STEP, z)
	var hd := ground_y(x, z - STEP); var hu := ground_y(x, z + STEP)
	return Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized().y


# ------------------------------------------------------------------ what grows on it

## Trees, bushes, rocks and flowers over the land: by the side of the mountain. The snowy side gets snowy pines,
## snowy bushes, boulders and rocks; round on the sunny side it's blossom, bamboo, flowering bushes and grass
## and flower patches among the pines; and along the edges of the paths, stones. Kept off the paths and streets,
## the river, the gorges, the shrine and the valley's clearings.
# Keep the same assets and exact transforms. The artwork spans both sides of
# town, so Android uses local 48 m bounds, not a fake distance cutoff.
const CULLED_SCATTER := [&"cherry_tree", &"bamboo", &"flower_bush",
	&"rocks_a", &"rocks_b", &"rocks_c", &"rocks_d", &"grass_patch", &"flower_patch"]
var extras := {}                   # kit name -> scenery node (one batch or a group of cells)
func _plant() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 33
	var pine_xf: Array = []; var bush_xf: Array = []; var rock_xf: Array = []
	var more := {}                                                          # kit name -> [Transform3D] (by height in metres)
	var add := func(kit: String, h: float, x: float, y: float, z: float, turn: Basis, sink := 0.0) -> void:
		if not more.has(kit):
			more[kit] = []
		more[kit].append([turn, h, Vector3(x, y - h * sink, z)])
	var stones := ["rocks_a", "rocks_b", "rocks_c", "rocks_d"]
	for k in 4600:
		var x := rng.randf_range(X0 + 5, X1 - 5)
		var z := rng.randf_range(Z0 + 5, Z1 - 5)
		var nf := _nearest(x, z)
		if River.nearest(x, z)[0] < River.WIDTH * 2.4 or _gorges(x, z, 999.0) < 900.0 or Valley.clear(x, z) \
				or (z < -186.0 and HighMountain.clear(x, z)):
			continue                                                           # (not in the river, the gorges...)
		var y := ground_y(x, z)
		var up := _slope_up(x, z)
		if up < 0.72 or y > 70.0:
			continue
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if nf[0] < 3.5:
			continue                                                           # (not on the paths and streets)
		if nf[0] < 6.5:                                                        # the edges of the paths: stones
			if rng.randf() < 0.3:
				add.call(stones[rng.randi() % stones.size()], rng.randf_range(0.25, 0.6), x, y, z, turn, 0.2)
			continue
		var sunny := Weather.sunniness(Vector3(x, y, z)) > 0.45
		var r := rng.randf()
		if sunny:
			if r < 0.3:
				var s := rng.randf_range(3.5, 7.0)
				pine_xf.append(Transform3D(turn.scaled(Vector3(s, s, s)), Vector3(x, y - 0.2, z)))
			elif r < 0.42: add.call("cherry_tree", rng.randf_range(3.2, 5.0), x, y, z, turn, 0.03)
			elif r < 0.56: add.call("bamboo", rng.randf_range(2.0, 3.6), x, y, z, turn, 0.03)
			elif r < 0.7: add.call("flower_bush", rng.randf_range(0.9, 1.7), x, y, z, turn, 0.05)
			elif r < 0.9: add.call("grass_patch" if r < 0.8 else "flower_patch", rng.randf_range(0.35, 0.6), x, y, z, turn, 0.1)
			else: add.call(stones[rng.randi() % stones.size()], rng.randf_range(0.6, 1.6), x, y, z, turn, 0.2)
		else:
			if r < 0.5:
				var s := rng.randf_range(3.5, 7.5)
				pine_xf.append(Transform3D(turn.scaled(Vector3(s * rng.randf_range(0.8, 1.0), s, s * rng.randf_range(0.8, 1.0))), Vector3(x, y - 0.2, z)))
			elif r < 0.74:
				var s2 := rng.randf_range(0.7, 1.6)
				bush_xf.append(Transform3D(turn.scaled(Vector3.ONE * s2), Vector3(x, y - 0.1, z)))
			elif r < 0.86:
				var s3 := rng.randf_range(0.6, 2.2)
				rock_xf.append(Transform3D(turn.scaled(Vector3(s3, s3 * rng.randf_range(0.5, 0.9), s3 * rng.randf_range(0.8, 1.3))), Vector3(x, y - s3 * 0.2, z)))
			else:
				add.call(stones[rng.randi() % stones.size()], rng.randf_range(0.5, 1.8), x, y, z, turn, 0.2)
	# Filter after sampling to keep all unrelated placements on the same RNG stream.
	var keep := func(at: Vector3) -> bool:
		var p := Vector2(at.x, at.z)
		return not LOWER.covers(at.x, at.z) and not MedusaShrine.AREA.has_point(p) and MedusaShrine.trail_at(p).x >= 3.4 and not HoneyBog.wetland_planting(at.x, at.z) and not STUMP_WOOD.doorstep(p)
	bush_xf = bush_xf.filter(func(xf: Transform3D) -> bool: return keep.call(xf.origin))
	rock_xf = rock_xf.filter(func(xf: Transform3D) -> bool: return keep.call(xf.origin))
	for key in more:
		more[key] = more[key].filter(func(entry: Array) -> bool: return keep.call(entry[2]))
	pine_xf = pine_xf.filter(func(xf: Transform3D) -> bool: return not LOWER.covers(xf.origin.x, xf.origin.z) and not HoneyBog.wetland_planting(xf.origin.x, xf.origin.z) and not STUMP_WOOD.doorstep(Vector2(xf.origin.x, xf.origin.z)))
	var jade_surface := visual_surface_vertices()
	var kit_pine := pine_kit()
	if not kit_pine.is_empty():
		_plant_pine_groups(kit_pine, pine_xf, jade_surface)
	else:
		trees = _instances(_pine_mesh(), pine_xf.filter(func(xf: Transform3D) -> bool: return keep.call(xf.origin) and not _lookout_view(xf.origin)))
	var kb := kit_mesh("bush_snow")                                          # the pack's snowy bush and rocks
	if not kb.is_empty():
		for i in bush_xf.size():
			var xf: Transform3D = bush_xf[i]
			bush_xf[i] = Transform3D(xf.basis.scaled(Vector3.ONE * (kb[1] as float) * 1.1), xf.origin)
		bushes = _ground_cover(kb[0], _glacier_fit_batch(kb[0],bush_xf,jade_surface,true), "SnowyBushes")
	else:
		bushes = _instances(_bush_mesh(), bush_xf)
	var kr := kit_mesh("boulders")
	if not kr.is_empty():
		for i in rock_xf.size():
			var xf: Transform3D = rock_xf[i]
			var hh: float = xf.basis.get_scale().y
			rock_xf[i] = Transform3D(xf.basis.scaled(Vector3.ONE * (kr[1] as float) * 1.1), xf.origin + Vector3.DOWN * hh * 0.15)
		# Keep broad decorative rock slabs from overhanging the shrine's lift apron.
		var rock_bounds := (kr[0] as Mesh).get_aabb()
		var lift_apron := Vector2(GoatShrine.BASE.x, GoatShrine.BASE.z)
		rock_xf = rock_xf.filter(func(xf: Transform3D) -> bool:
			if Vector2(xf.origin.x, xf.origin.z).distance_to(lift_apron) > GoatShrine.BASE_R + 1.2:
				return true
			var footprint := xf * rock_bounds
			return maxf(footprint.size.x, footprint.size.z) <= 8.0
		)
		for i in rock_xf.size():
			rock_xf[i] = _seat_jade_verge(rock_xf[i], rock_bounds, jade_surface, true)
		rocks = _ground_cover(kr[0], _glacier_fit_batch(kr[0],rock_xf,jade_surface), "Boulders")
	else:
		rocks = _instances(_rock_mesh(), rock_xf)
	var extra_n := 0
	for kit in more:                                                         # everything else, by kind
		var km := kit_mesh(kit)
		if km.is_empty():
			continue
		var xfs: Array = []
		for e in more[kit]:
			xfs.append(Transform3D((e[0] as Basis).scaled(Vector3.ONE * (km[1] as float) * e[1]), e[2]))
		xfs = _glacier_fit_batch(km[0],xfs,jade_surface,kit in ["cherry_tree","bamboo","flower_bush"],kit in ["grass_patch","flower_patch"])
		if StringName(kit) in CULLED_SCATTER:
			extras[kit] = _ground_cover(km[0], xfs, kit)
		else:
			extras[kit] = _instances(km[0], xfs, false)
		extra_n += xfs.size()
	plants = pine_xf.size() + bush_xf.size() + rock_xf.size() + extra_n


func _ground_cover(mesh: Mesh, xfs: Array, label: String) -> Node3D:
	if _foliage_cells_supported() and not xfs.is_empty():
		return preload("res://scripts/pine_render_chunks.gd").add_to(self, mesh, xfs, label)
	return _instances(mesh, xfs, false)


## A kit piece's mesh, for planting by the hundred: [mesh, scale for 1 m tall], or [] if it isn't there.
static var _kit_meshes := {}
static func kit_mesh(name: String) -> Array:
	if not _kit_meshes.has(name) and GROVES.has(name): _kit_meshes[name] = _grown(name)
	if not _kit_meshes.has(name):
		_kit_meshes[name] = []
		var path := "res://assets/models/kit/%s.glb" % name
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m: Mesh = (mi as MeshInstance3D).mesh
				var h := m.get_aabb().size.y
				if h > 0.001:
					_kit_meshes[name] = [m, 1.0 / h]
					break
			n.free()
	return _kit_meshes[name]


## The pack's pines were blobs of plaster: these stand where its trunks stood, as high as they were, but they're grown by the land tool's
## own plants (scripts/land/plants.gd). [seed, foot, height], and how much snow's on them.
const GROVES := {
	"pines": [[[0, Vector3(-0.003, -0.141, -0.096), 0.863], [1, Vector3(-0.290, -0.051, 0.104), 0.585], [2, Vector3(0.111, -0.037, 0.394), 0.21], [5, Vector3(0.394, -0.021, -0.158), 0.17]], 0.72],
	"pine_clump": [[[3, Vector3(0.02, 0.0, -0.02), 0.870], [4, Vector3(-0.30, 0.0, 0.17), 0.64], [2, Vector3(0.30, 0.0, 0.24), 0.46], [6, Vector3(0.24, 0.0, -0.30), 0.24]], 0.80],
	"sunny_pines": [[[0, Vector3(-0.003, -0.141, -0.096), 0.863], [1, Vector3(-0.290, -0.051, 0.104), 0.585], [2, Vector3(0.111, -0.037, 0.394), 0.21], [5, Vector3(0.394, -0.021, -0.158), 0.17]], 0.12]}


static func _grown(name: String) -> Array:
	var mesh: Mesh = preload("res://scripts/land/plants.gd").grove(GROVES[name][0], GROVES[name][1], load("res://scripts/visual/how_fine.gd").lite); return [mesh, 1.0 / float(GROVES[name][0][0][2])]


## The snowy pines (a cluster).
static func pine_kit() -> Array:
	return kit_mesh("pines")


# Keep tall trees to the sides of the southern viewing terrace. Cull
# after the variety rolls so windbreaks elsewhere keep their exact shape.
static func _lookout_view(p: Vector3) -> bool:
	return p.z > LOOKOUT_Z and p.z < 93.0 and absf(p.x) < 8.0 + (p.z-LOOKOUT_Z)*.42


## Use the same sampled roots and tree budget, but break up the repeated grove silhouettes.
## A separate random stream keeps the surrounding rock, flower and bush layout unchanged.
func _plant_pine_groups(kit_pine: Array, candidates: Array, surface_vertices: PackedVector3Array) -> void:
	var pine_mesh: Mesh = kit_pine[0]
	var pine_unit: float = kit_pine[1]
	var clump := kit_mesh("pine_clump")
	var clump_mesh: Mesh = clump[0] if not clump.is_empty() else null
	var clump_unit: float = clump[1] if not clump.is_empty() else 1.0
	var pine_width := _pine_width_per_height(pine_mesh, pine_unit)
	var clump_width := _pine_width_per_height(clump_mesh, clump_unit) if clump_mesh != null else pine_width
	var sunny_mesh: Mesh = kit_mesh("sunny_pines")[0]
	var cold_xf := []
	var open_xf := []
	var clump_xf := []
	var variety := RandomNumberGenerator.new()
	variety.seed = 4073
	for i in int(candidates.size() * 0.7):
		var original: Transform3D = candidates[i]
		var scale := original.basis.get_scale() * 1.6
		var sunlit := Weather.sunniness(original.origin) > 0.45
		var roll := variety.randf()
		var use_clump := not sunlit and clump_mesh != null and roll < 0.24
		# The clump GLB includes a single flat, wide molded snow shelf. It
		# cannot follow the Jade pass shoulders or the Bee Cave scree.
		var bee_scree := _bee_scree_pines(original.origin)
		var glacier := _glacier_bank(original.origin)
		if use_clump and (glacier or bee_scree or _near_jade_pass(original.origin, 14.0)):
			use_clump = false
		var width_factor := variety.randf_range(0.76, 1.0)
		var height_factor := lerpf(0.88, 1.03, variety.randf()) if sunlit else lerpf(0.94, 1.04, variety.randf())
		var p := Vector2(original.origin.x, original.origin.z)
		if _lookout_view(original.origin) or MedusaShrine.AREA.has_point(p) or MedusaShrine.trail_at(p).x < 3.4:
			continue
		var root := original.origin + Vector3.DOWN * scale.y * 0.04
		var turn := original.basis.orthonormalized()
		var asset_unit := clump_unit if use_clump else pine_unit
		# Wider groups stay inside the previous footprint beside trails; don't add new roots.
		var spread := minf(1.0, pine_width / clump_width) if use_clump else 1.0
		var shape := Vector3(scale.x * width_factor * spread, scale.y * height_factor, scale.z * spread)
		var xf := Transform3D(turn * Basis.from_scale(shape * asset_unit), root)
		var selected_mesh := clump_mesh if use_clump else pine_mesh
		xf = _seat_jade_verge(xf, selected_mesh.get_aabb(), surface_vertices)
		if bee_scree:
			xf = _seat_bee_scree_pine(xf, selected_mesh.get_aabb().size.y, surface_vertices)
		if glacier:
			xf = glacier_pine_seat(xf, selected_mesh.get_aabb().size.y, surface_vertices)
			if not xf.origin.is_finite():
				continue
		# Cull only final canopies overlapping the sluice; all random draws
		# above still run so unrelated trees and ground cover do not change.
		if use_clump:
			clump_xf.append(xf)
		elif sunlit:
			open_xf.append(xf)
		else:
			cold_xf.append(xf)
	trees = _pine_grove(pine_mesh, cold_xf, "SnowyPines")
	_pine_grove(sunny_mesh, open_xf, "SunnyPines")
	if not clump_xf.is_empty():
		_pine_grove(clump_mesh, clump_xf, "SnowyPineClumps")



## The visible Tarn hillside only. This does not change the hillside height,
## paths, physics or seeded placements outside the photographed area.
static func _glacier_bank(at:Vector3)->bool:
	return at.x>64.0 and at.x<125.0 and at.z>-35.5 and at.z<17.0 and at.y>17.0


func glacier_pine_seat(initial:Transform3D, mesh_height:float, surface:PackedVector3Array)->Transform3D:
	var xf:=initial
	var height:=initial.basis.y.length()*mesh_height
	# Try the original grove first, then small steps onto the nearest shelf.
	# Changing only the stem spacing avoids burying the uphill canopy while
	# preserving the scale of the tree line.
	for ring in 4:
		for i in (1 if ring==0 else 8):
			var angle:=TAU*float(i)/8.0
			xf.origin=initial.origin+Vector3(cos(angle),0.,sin(angle))*(.96*ring)
			var y:=visual_surface_y(xf.origin.x,xf.origin.z,surface)
			if not is_finite(y) or absf(y-initial.origin.y)>3.1:continue
			for spread:float in [1.0,.84,.68,.55,.44]:
				xf.basis=Basis(initial.basis.x*spread,initial.basis.y,initial.basis.z*spread)
				var lo:=INF
				var hi:=-INF
				var safe:=true
				for foot:Vector3 in BEE_PINE_FEET:
					var p:=xf*foot
					var ground:=visual_surface_y(p.x,p.z,surface)
					if not is_finite(ground):safe=false;break
					lo=minf(lo,ground-p.y)
					hi=maxf(hi,ground-p.y)
				if safe and hi-lo<=clampf(height*.16,.30,.82):
					xf.origin.y+=lo-.055
					glacier_grounding.reseated+=1
					glacier_grounding.pine_stands+=1
					return xf
	glacier_grounding.culled+=1
	return Transform3D(initial.basis,Vector3(INF,INF,INF))


func _glacier_fit_batch(mesh:Mesh, source:Array, surface:PackedVector3Array, rooted:=false, mat:=false)->Array:
	var result:Array=[]
	var feet:=PackedVector3Array()
	var height_at:=func(q:Vector2)->float:return visual_surface_y(q.x,q.y,surface)
	for tf:Transform3D in source:
		if not _glacier_bank(tf.origin):
			result.append(tf)
			continue
		if feet.is_empty():feet=PROP_SEATING.supports(mesh,.21 if rooted or mat else .33)
		var center:=tf.origin
		var bounds:=mesh.get_aabb()
		var world_height:float=bounds.size.y*tf.basis.y.length()
		var candidate:=tf
		if mat:
			var dx:=visual_surface_y(center.x+.28,center.z,surface)-visual_surface_y(center.x-.28,center.z,surface)
			var dz:=visual_surface_y(center.x,center.z+.28,surface)-visual_surface_y(center.x,center.z-.28,surface)
			var normal:=Vector3(-dx,.56,-dz).normalized()
			if normal.y<.74:
				glacier_grounding.culled+=1
				continue
			candidate.basis=Basis(Quaternion(Vector3.UP,normal))*tf.basis
		var fitted:=false
		var basis:=candidate.basis
		var origin:=candidate.origin
		for width:float in [1.0,.82,.65,.52]:
			candidate.basis=Basis(basis.x*width,basis.y,basis.z*width)
			candidate.origin=origin
			var fit:=PROP_SEATING.fit(candidate,feet,height_at,.04 if rooted else .023,clampf(world_height*.38,.16,.73),rooted)
			if not is_finite(fit.x):continue
			candidate.origin.y+=fit.x
			fitted=true
			glacier_grounding.reseated+=1
			result.append(candidate)
			break
		if not fitted:glacier_grounding.culled+=1
	return result


## The scarp above Bee Cave. Outside it, retain the original scatter and
## its snow clumps; no change to the bog floor, walks, or physical terrain.
static func _bee_scree_pines(at: Vector3) -> bool:
	return at.x > -214.0 and at.x < -155.0 and at.z > -212.0 and at.z < -143.0 and at.y > -27.5


## Local-space trunk ends in the trimmed "pines" kit (not the snow-slab clump).
## The smaller trunks don't share the tallest tree's ground plane.
const BEE_PINE_FEET := [Vector3(-0.003, -0.141, -0.096), Vector3(-0.290, -0.051, 0.104),
	Vector3(0.111, -0.037, 0.394), Vector3(0.394, -0.021, -0.158)]


func _seat_bee_scree_pine(xf: Transform3D, mesh_height: float, surface: PackedVector3Array) -> Transform3D:
	var shape := xf.basis
	var height := shape.y.length() * mesh_height
	var down := 0.0
	# Fit the trunks to the actual rendered triangles, not the uncarved
	# collider. Tuck a wider grove into the pocket rather than burying
	# half its height on uneven ground. Instance count and RNG stay fixed.
	for width: float in [1.0, 0.77, 0.60, 0.48]:
		xf.basis = Basis(shape.x * width, shape.y, shape.z * width)
		var lo := INF
		var hi := -INF
		for foot: Vector3 in BEE_PINE_FEET:
			var world := xf * foot
			var fit := visual_surface_y(world.x, world.z, surface) - world.y
			lo = minf(lo, fit)
			hi = maxf(hi, fit)
		down = lo
		if hi - lo <= height * 0.24:
			break
	xf.origin.y += down - 0.15
	return xf


## Close enough to the Jade pass to intersect the lane even as a full-size
## kit model. Leave the rest of the seeded scatter and western forest alone.
static func _jade_pass_foot(p: Vector2) -> Vector2:
	var closest := p
	var dist := INF
	var trail:=Valley.public_trail()
	for i in trail.size() - 1:
		var a: Vector3 = trail[i]
		var b: Vector3 = trail[i + 1]
		var q := Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.y), Vector2(b.x, b.y))
		var d := p.distance_squared_to(q)
		if d < dist:
			dist = d
			closest = q
	return closest


static func _near_jade_pass(at: Vector3, reach: float) -> bool:
	if at.x < -108.0 or at.x > -8.0 or at.z < -56.0 or at.z > 11.0:
		return false
	var p := Vector2(at.x, at.z)
	return p.distance_to(_jade_pass_foot(p)) < reach


## Scatter previously cleared the path using only the asset pivot, before
## scaling to game size. Protect the actual footprint and use the rendered
## surface, whose steep-slope relief can sit above or below the collider.
func _seat_jade_verge(xf: Transform3D, bounds: AABB,
		surface: PackedVector3Array, slab := false) -> Transform3D:
	if not _near_jade_pass(xf.origin, 17.0):
		return xf
	var box := xf * bounds
	var c := Vector2(box.get_center().x, box.get_center().z)
	var foot := _jade_pass_foot(c)
	var delta := c - foot
	var d := delta.length()
	var radius := Vector2(box.size.x, box.size.z).length() * 0.5
	# Prefer shrinking the occasional exceptional kit footprint to moving
	# a grove far up the mountainside or scattering it into another trail.
	var scale := minf(1.0, (maxf(1.2, d - Valley.TRAIL_W - 0.42) + 1.3) / maxf(radius, 0.1))
	if scale < 1.0:
		xf.basis = xf.basis.scaled(Vector3(scale, minf(1.0, sqrt(scale) + 0.08), scale))
		box = xf * bounds
		c = Vector2(box.get_center().x, box.get_center().z)
		foot = _jade_pass_foot(c)
		delta = c - foot
		d = delta.length()
		radius = Vector2(box.size.x, box.size.z).length() * 0.5
	# At kinks, the closest line can change as the object moves. Remeasure
	# against the joint so there is no overlap from the adjoining segment.
	for i in 3:
		var push := Valley.TRAIL_W + 0.28 + radius - d
		if push <= 0.001:
			break
		var side := delta.normalized() if d > 0.001 else Vector2.UP
		xf.origin += Vector3(side.x, 0, side.y) * (push + 0.02)
		c += side * (push + 0.02)
		foot = _jade_pass_foot(c)
		delta = c - foot
		d = delta.length()
	box = xf * bounds
	var y := visual_surface_y(xf.origin.x, xf.origin.z, surface)
	var lowest := y
	var reach := 0.42 if slab else 0.32
	for dx: float in [-reach, reach]:
		for dz: float in [-reach, reach]:
			var q := xf * (bounds.get_center() + Vector3(bounds.size.x * dx, 0, bounds.size.z * dz))
			lowest = minf(lowest, visual_surface_y(q.x, q.z, surface))
	var sink := maxf(0.22, (y - lowest) - 0.02)
	if slab:
		# Stone feet vanish into snow, but angular tops remain visible. On a
		# sharp slope the wide flat plate is intentionally mostly buried.
		xf.origin.y += lowest - box.position.y - 0.20
	else:
		xf.origin.y = y - sink
	return xf


func _pine_grove(mesh: Mesh, transforms: Array, label: String) -> Node3D:
	if _foliage_cells_supported():
		return preload("res://scripts/pine_render_chunks.gd").add_to(self, mesh, transforms, label)
	var grove := _instances(mesh, transforms, false)
	grove.name = label
	return grove


static func _pine_width_per_height(mesh: Mesh, unit_height: float) -> float:
	var box := mesh.get_aabb()
	return maxf(0.01, maxf(box.size.x, box.size.z) * unit_height)


func _instances(mesh: Mesh, xfs: Array, plain := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if plain:                                                                 # (the made-here meshes: vertex colours)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.95
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mi.material_override = m
	add_child(mi)
	return mi


## A snowy pine, 1 m tall (scaled up): a trunk and three tiers, each with snow on top.
static func _pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(st, Vector3(0, 0, 0), 0.05, 0.04, 0.25, Color(0.35, 0.22, 0.14), 6)
	var tiers := [[0.15, 0.36, 0.42], [0.42, 0.28, 0.36], [0.66, 0.19, 0.34]]
	for t in tiers:
		_cone(st, Vector3(0, t[0], 0), t[1], 0.0, t[2], Color(0.12, 0.3, 0.2), 9)
		_cone(st, Vector3(0, t[0] + t[2] * 0.45, 0), t[1] * 0.62, 0.0, t[2] * 0.55, Color(0.9, 0.93, 1.0), 9)
	st.generate_normals()
	return st.commit()


static func _bush_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [[Vector3(0, 0.28, 0), 0.4], [Vector3(0.25, 0.22, 0.1), 0.3], [Vector3(-0.22, 0.2, -0.08), 0.28]]:
		_blob(st, p[0], p[1], Color(0.14, 0.34, 0.2))
		_blob(st, p[0] + Vector3(0, p[1] * 0.55, 0), p[1] * 0.6, Color(0.92, 0.94, 1.0), 0.45)
	st.generate_normals()
	return st.commit()


static func _rock_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blob(st, Vector3(0, 0.35, 0), 0.5, Color(0.42, 0.42, 0.46), 1.0, 0.25)
	_blob(st, Vector3(0, 0.62, 0), 0.36, Color(0.92, 0.94, 1.0), 0.35)
	st.generate_normals()
	return st.commit()


static func _cone(st: SurfaceTool, base: Vector3, r0: float, r1: float, h: float, col: Color, n: int) -> void:
	for k in n:
		var a0 := TAU * k / n; var a1 := TAU * (k + 1) / n
		var p0 := base + Vector3(cos(a0) * r0, 0, sin(a0) * r0); var p1 := base + Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var q0 := base + Vector3(cos(a0) * r1, h, sin(a0) * r1); var q1 := base + Vector3(cos(a1) * r1, h, sin(a1) * r1)
		for v in [p0, q0, p1, p1, q0, q1]:
			st.set_color(col); st.add_vertex(v)


## A lumpy ball ([squash] flattens it; [rough] knobbles it).
static func _blob(st: SurfaceTool, c: Vector3, r: float, col: Color, squash := 0.8, rough := 0.12) -> void:
	var rings := 5; var segs := 8
	var pts := []
	for i in rings + 1:
		var row := []
		var t := PI * i / rings
		for k in segs + 1:
			var a := TAU * k / segs
			var bump := 1.0 + rough * sin(a * 3.0 + i * 1.7) * sin(t * 2.0)
			row.append(c + Vector3(sin(t) * cos(a), cos(t) * squash, sin(t) * sin(a)) * r * bump)
		pts.append(row)
	for i in rings:
		for k in segs:
			var a: Vector3 = pts[i][k]; var b: Vector3 = pts[i][k + 1]; var e: Vector3 = pts[i + 1][k]; var f: Vector3 = pts[i + 1][k + 1]
			for v in [a, b, e, b, f, e]:
				st.set_color(col); st.add_vertex(v)


# ------------------------------------------------------------------ the look

static var _mat: ShaderMaterial

## Snow wherever it can lie; dark rock (with strata) on the steep faces; haze into the distance.
static var _land_mat: ShaderMaterial
## The land's own: the same look, reading the paths, ash and the bog's green from its vertex colours.
static func land_material() -> ShaderMaterial:
	if _land_mat == null:
		_land_mat = material().duplicate() as ShaderMaterial
		_land_mat.set_shader_parameter("marks", true)
		_land_mat.set_shader_parameter("path_stone", Mats.stone_texture())
		# A true material replacement on one natural approach, not a tint
		# over the stock painted flagstones. The authored court stays intact.
		_land_mat.set_shader_parameter("frost_tread_color",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
		_land_mat.set_shader_parameter("frost_tread_normal",preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp"))
		_land_mat.set_shader_parameter("frost_tread_roughness",preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp"))
		_land_mat.set_shader_parameter("frost_tread_gain",1.0)
		_land_mat.set_shader_parameter("tarn_snow_color",preload("res://assets/shared/world_detail/snow_02_color.webp"))
		_land_mat.set_shader_parameter("tarn_snow_normal",preload("res://assets/shared/world_detail/snow_02_normal.webp"))
		_land_mat.set_shader_parameter("tarn_snow_roughness",preload("res://assets/shared/world_detail/snow_02_roughness.webp"))
		var placement=preload("res://scripts/visual/terrain_placement_map.gd")
		_land_mat.set_shader_parameter("biome_placement_map", placement.lookup_texture())
		_land_mat.set_shader_parameter("biome_map_origin", placement.ORIGIN)
		_land_mat.set_shader_parameter("biome_map_extent", placement.EXTENT)
		_land_mat.set_shader_parameter("biome_map_strength", 1.0)
		# Same imported resources as Cloud Dock, not one copy per terrain chunk.
		_land_mat.set_shader_parameter("regional_rock_color", preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		_land_mat.set_shader_parameter("regional_rock_relief", preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
		_land_mat.set_shader_parameter("regional_rock_strength", 1.0)
		_land_mat.set_shader_parameter("mountain_detail", 1.0)
		_land_mat.set_shader_parameter("summit_cliff_detail", 1.0)
	return _land_mat


static func set_handheld_materials(enabled: bool) -> void:
	if _mat:
		_mat.set_shader_parameter("handheld_materials", enabled)
	if _land_mat:
		_land_mat.set_shader_parameter("handheld_materials", enabled)


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		var base_code := """
shader_type spatial;
render_mode diffuse_burley;
ROCK_WEATHERING_INCLUDE
SNOW_FACET_INCLUDE
FROST_TREAD_INCLUDE
ALPINE_CLOUD_INCLUDE
global uniform vec4 alpine_cloud_sun_weather;
uniform vec3 rock : source_color = vec3(0.3, 0.3, 0.35);
uniform vec3 rock2 : source_color = vec3(0.5, 0.48, 0.5);
uniform vec3 snow : source_color = vec3(0.88, 0.9, 0.98);
uniform vec3 shade : source_color = vec3(0.72, 0.76, 0.92);
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D path_stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tarn_snow_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tarn_snow_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tarn_snow_roughness : filter_linear_mipmap, repeat_enable;
uniform bool painted = false;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_rock_normal = false;
uniform bool has_snow_normal = false;
uniform bool handheld_materials = false;
uniform sampler2D biome_placement_map : filter_linear_mipmap, repeat_disable;
uniform vec2 biome_map_origin = vec2(-310.,-1050.);
uniform vec2 biome_map_extent = vec2(540.,1200.);
uniform float biome_map_strength = 0.;
uniform float biome_surface_detail : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D regional_rock_color : source_color, filter_linear_mipmap, repeat_enable;
// Linear normal XY and roughness in B, deliberately not tagged as a Z normal.
uniform sampler2D regional_rock_relief : filter_linear_mipmap, repeat_enable;
uniform float regional_rock_strength : hint_range(0.0, 1.0) = 0.0;
uniform float brassworks_basalt_gain : hint_range(0.0, 1.0) = 1.0;
uniform float mountain_detail : hint_range(0.0, 1.0) = 0.0;
uniform float summit_cliff_detail : hint_range(0.0, 1.0) = 0.0;
uniform float mountain_normal_gain : hint_range(0.0, 1.0) = 1.0;
uniform float snow_glint_gain : hint_range(0.0, 1.0) = 1.0;
uniform bool marks = false;          // (the land itself: its vertex colours carry the paths, the ash, the bog's green)
varying highp vec3 wpos;
varying vec3 wnorm;
varying float worn;
varying float burnt;
varying float green;
varying float heat;
float h21(highp vec2 p) {
	highp vec3 f = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	f += dot(f, f.yzx + 19.19);
	return fract((f.x + f.y) * f.z);
}
float vn(highp vec2 p) { highp vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	worn = marks ? COLOR.r : 0.0;
	burnt = marks ? COLOR.g : 0.0;
	green = marks ? COLOR.b : 0.0;
	heat = marks ? COLOR.a : 0.0;
}
// Decode linear OpenGL +Y normals as gradients in increasing texture U/V.
vec2 normal_slope(sampler2D map, vec2 uv) {
	vec2 rg = texture(map, uv).rg * 2.0 - 1.0;
	return rg * vec2(1.0, -1.0) / sqrt(max(1.0 - dot(rg, rg), 0.09));
}
vec3 rock_slope(vec3 p, vec3 w) {
	vec2 a = normal_slope(rock_normal, p.zy);
	vec2 b = normal_slope(rock_normal, p.xz);
	vec2 c = normal_slope(rock_normal, p.xy);
	return vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z;
}
// Distances to the dry way up to the cave mouth (HoneyBog.DRY_TRAILS), in world metres.
float local_track(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}
// World-height surface gradient on the already-rendered ground. Keep the
// height field independent of fwidth, so grazing slopes do not flicker.
vec3 ground_relief(vec3 view_p, vec3 n, float height, float gain) {
	vec3 px = dFdx(view_p);
	vec3 py = dFdy(view_p);
	vec3 sx = cross(py,n);
	vec3 sy = cross(n,px);
	float area = dot(px,sx);
	vec3 g = sign(area) * (sx*dFdx(height) + sy*dFdy(height)) / max(abs(area),.0000003);
	return normalize(n - gain*g / max(1.0,length(g)*.70));
}
float tarn_spill_distance(vec2 p) {
	vec2 a=vec2(97.0,-15.6), b=vec2(88.0,-9.8);
	vec2 c=vec2(85.7,-7.8), d=vec2(81.6,-.6), e=vec2(79.6,7.6);
	return min(min(local_track(p,a,b),local_track(p,b,c)),
		min(local_track(p,c,d),local_track(p,d,e)));
}

float glacier_pool_edge(vec2 p, float h, vec2 center, vec2 radii, float water_y, float fray) {
	vec2 q = (p-center)/radii;
	float a = atan(q.y,q.x+.00001);
	float rim = length(q)/(1.0+sin(a*3.0+.62)*.105+cos(a*5.0-1.1)*.043);
	float band = smoothstep(.66,.81,rim)*(1.0-smoothstep(1.10,1.29,rim+fray*.08));
	float above = h-water_y;
	return band*smoothstep(-.56,-.28,above)*(1.0-smoothstep(.52,1.62,above+fray*.48));
}

void fragment() {
	highp float meters_per_pixel = max(length(dFdx(wpos)), length(dFdy(wpos)));
	float normal_detail = 1.0 - smoothstep(0.62, 3.1, meters_per_pixel);
	highp vec2 ground = wpos.xz;
	float grit_scale = 1.0-smoothstep(.065,.29,meters_per_pixel);
	float n = vn(wpos.xz * 0.08) * 0.6 + vn(wpos.xz * 0.4) * 0.4;
	// The smoothed vertex normals point up even partway up a near-vertical
	// cliff. Consult the real face before deciding where snow can settle.
	highp vec3 geometric = cross(dFdx(wpos), dFdy(wpos));
	float face_up = abs(geometric.y) * inversesqrt(max(dot(geometric, geometric), 1e-20));
	float alpine = (marks ? 1.0 : 0.0) * smoothstep(-9.0, 2.0, wpos.y) * (1.0 - smoothstep(.02,.40,burnt));
	vec4 zone=vec4(0.,0.,0.,1.);
	float map_weight=0.;
	float map_extent_weight=0.;
	if (marks && max(biome_map_strength,regional_rock_strength) > .001) {
		highp vec2 map_uv=(ground-biome_map_origin)/biome_map_extent;
		float edge=min(min(map_uv.x,map_uv.y),min(1.0-map_uv.x,1.0-map_uv.y));
		map_extent_weight=smoothstep(.002,.025,edge);
		map_weight=map_extent_weight*biome_map_strength;
		vec4 atlas=texture(biome_placement_map,clamp(map_uv,vec2(0.),vec2(1.)));
		map_weight*=atlas.a*(1.0-.84*smoothstep(.23,.72,worn));
		zone=vec4(atlas.rgb,max(0.,1.-dot(atlas.rgb,vec3(1.))));
		zone/=max(.003,dot(zone,vec4(1.)));
	}
	float upness = normalize(wnorm).y;
	float slope_up = mix(wnorm.y, mix(upness, face_up, .28), alpine);
	float steep = 1.0 - abs(slope_up);
	// Oblique cross joints split the mass into long stone shoulders.
	// Keep world coordinates at full precision out to the furthest summit.
	highp vec2 side = vec2(wpos.x+wpos.z,wpos.y);
	highp vec2 strike = vec2(dot(ground,vec2(.83,.557))-.17*wpos.y,
		wpos.y+.19*wpos.x-.25*wpos.z);
	highp vec2 crosscut = vec2(dot(ground,vec2(-.557,.83))+.31*wpos.y,
		wpos.y-.16*wpos.x+.11*wpos.z);
	float field = vn(strike*vec2(.094,.068)+vec2(6.1,3.7));
	float cross_field = vn(crosscut*vec2(.152,.074)+vec2(3.8,-2.3));
	float band = field*.57+cross_field*.43;
	float grit = vn(strike*vec2(.68,1.03)+cross_field*.81)*.54
		+vn(crosscut*vec2(1.52,1.93)+field*1.7)*.46;
	highp vec2 blocks = vec2(strike.x + crosscut.x*.21,strike.y+.24*crosscut.x)
		*vec2(.205,.316) + vec2(cross_field,field)*.82 + (grit-.5)*.091;
	vec2 split_dist = abs(fract(blocks)-.5);
	vec2 joint = (1.-smoothstep(vec2(.006),vec2(.033,.046)+meters_per_pixel*.23,split_dist))
		*vec2(smoothstep(.26,.59,field),smoothstep(.39,.72,cross_field));
	// Joints in the exterior should terminate and stagger, not align like
	// mortar courses. Leave dedicated Cloud Dock slate and props unchanged.
	float dock_hall = smoothstep(76.0,84.0,wpos.x) * (1.0-smoothstep(150.0,159.0,wpos.x))
		* smoothstep(-83.0,-76.0,wpos.z)*(1.0-smoothstep(-55.0,-45.0,wpos.z));
	float fractured_exterior = (marks ? regional_rock_strength : 0.0) * (1.0-dock_hall);
	if (fractured_exterior > .001) {
		vec2 patch_axis = vec2(field-cross_field, .66*grit+.34*field-.5);
		vec2 broken_dist = abs(fract(blocks + patch_axis*vec2(.40,.34))-.5);
		vec2 broken = 1.-smoothstep(vec2(.008),vec2(.045,.058)+meters_per_pixel*.18,broken_dist);
		broken *= vec2(smoothstep(.24,.72,field*.50+grit*.50),
			smoothstep(.23,.69,cross_field*.73+(1.0-grit)*.27));
		joint = mix(joint,broken*.83,fractured_exterior);
	}
	// The High Lake cirque is exposed folded stone, not regular quarried
	// ashlar. Break up procedural horizontal/mineral grid lines on natural
	// rock here, while leaving bridge masonry and other biomes unchanged.
	float cirque= (marks ? 1.0 : 0.0)*smoothstep(-154.,-134.,wpos.x)*(1.-smoothstep(110.,134.,wpos.x))
		*smoothstep(-887.,-870.,wpos.z)*(1.-smoothstep(-757.,-741.,wpos.z))*smoothstep(148.,155.,wpos.y);
	// Extend the cirque's triplanar slope treatment to the hidden woods.
	float house_rock=(marks ? 1.0 : 0.0)*(1.-smoothstep(.56,1.,length((wpos.xz-vec2(137.,-899.))/vec2(37.,33.))));
	cirque=max(cirque,house_rock);
	// Local east wall above Summit Camp, outside the playable slab. Reuse
	// the existing scan projections rather than stretching snow down
	// the newly broken steep beds. No texture samples elsewhere change.
	float summit_bounded=(marks ? summit_cliff_detail : 0.0)
		*smoothstep(13.2,15.0,wpos.x)*(1.0-smoothstep(21.7,24.0,wpos.x))
		*smoothstep(-191.0,-186.0,wpos.z)*(1.0-smoothstep(-166.5,-162.0,wpos.z))
		*smoothstep(14.4,17.0,wpos.y);
	float summit_face=summit_bounded*smoothstep(.19,.62,steep);
	cirque=max(cirque,summit_face);
	float seam = max(joint.x,joint.y)*(1.-smoothstep(.08,.52,meters_per_pixel));
	float winding_crack=abs(fract((strike.y+.48*crosscut.x+field*1.3+cross_field*.81)*.177)-.5);
	float natural_joint=(1.-smoothstep(.011,.071,winding_crack))
		*smoothstep(.34,.77,field*.69+cross_field*.31)*(1.-smoothstep(.23,1.35,meters_per_pixel));
	seam=mix(seam,natural_joint*.36,cirque);
	vec3 r = mix(rock,rock2,smoothstep(.15,.85,band));
	r *= mix(1.,.73+grit*.40,steep);
	float lee = dot(wnorm.xz,vec2(.74,.67));
	float pocket = (n-.5)*.24 + (band-.5)*.22 + (grit-.5)*.16 + lee*.056;
	// Wind leaves small tongues of snow in sheltered notches. Bare
	// vertical slabs, the bog and the volcanic ground keep their masks.
	float shelf = smoothstep(.22,.59,face_up)*smoothstep(.23,.63,steep);
	float settle = slope_up + pocket + shelf*(.11+.12*cross_field);
	float lie = mix(smoothstep(.42,.62,wnorm.y+(n-.5)*.18),
		smoothstep(.53,.74,settle),alpine);
	// Read placement from the generated map. Keep snow behavior contextual:
	// an alpine cell may still expose a steep face, and warm cells shed snow.
	lie *= mix(1.,clamp(zone.r*.88+zone.a*.56+zone.g*.07+zone.b*.055,0.,1.),map_weight*.62);
	// The atlas sets the climate, not the exact snow line. Deposit on actual
	// ledges and in lee-side folds; clear steep faces even within one texel.
	float climate_detail = map_weight * biome_surface_detail;
	float white_ground = climate_detail * zone.r * smoothstep(-6.0, 6.0, wpos.y)
		* (1.0 - smoothstep(.025, .25, burnt));
	float wind_shelter = smoothstep(.32,.73,cross_field*.55+n*.45+lee*.14);
	// Favor continuous normals; the geometric face only nudges the
	// result. A hard face-angle cutoff would outline every terrain triangle.
	float deposit_up = mix(max(upness,0.0),face_up,.16);
	float ledge_snow = smoothstep(.39,.86,deposit_up + wind_shelter*.20)
		* smoothstep(.12,.35,deposit_up);
	lie = mix(lie, ledge_snow, white_ground*.59);
	lie *= 1.0-summit_face*.85*(1.0-smoothstep(.29,.67,deposit_up));
	vec3 s = mix(shade, snow, smoothstep(0.75, 0.98, wnorm.y));                          // blue-ish where it tilts
	vec3 micro_slope = vec3(0.0);
	if (painted) {                                                    // the painted rock, three ways on (triplanar)
		vec3 bw = wnorm*wnorm; bw *= bw; bw /= max(.001,bw.x+bw.y+bw.z);
		float k = smoothstep(.21,.74,band);
		// Limit shear of the painted detail. Large UV excursions stretched
		// the same black fissure across entire snowbanks on the upper pass.
		highp vec3 q = wpos + vec3(field-.5,(field-cross_field)*.7,cross_field-.5)*1.75;
		q.y += .21*wpos.x-.19*wpos.z;
		vec3 pr = texture(rock_tex,q.zy*.095).rgb*bw.x + texture(rock_tex,q.xz*.095).rgb*bw.y + texture(rock_tex,q.xy*.095).rgb*bw.z;
		if (!handheld_materials) {
			highp vec3 q2 = vec3(q.x*.81+q.z*.58,q.y+.16*q.x,q.z*.81-q.x*.58);
			vec3 broad = texture(rock_tex,q2.zy*.051+.31).rgb*bw.x
				+ texture(rock_tex,q2.xz*.051+.31).rgb*bw.y + texture(rock_tex,q2.xy*.051+.31).rgb*bw.z;
			pr = mix(pr,broad,k*.82);
		}
		r = mix(r,pr*vec3(1.0,.98,.96),.34) * (.92+.16*band);
		// The source remains a painted detail layer, not a full repeated field.
		vec2 snow_uv = vec2(dot(ground,vec2(.81,.585)), dot(ground,vec2(-.585,.81))) * .078;
		snow_uv += vec2(n-.5,band-.5)*.25;
		vec3 brush = texture(snow_tex,snow_uv).rgb;
		if (!handheld_materials) {
			brush = mix(brush,texture(snow_tex,ground.yx*.041+vec2(.49,.13)).rgb,k*.74);
		}
		// High Lake's near-vertical snow shelves cannot use the old XZ
		// paint alone; the texture stretches into long blue streaks.
		// Project the same fine snow scan along the actual wall axes,
		// with the normal gradients transformed back into world space.
		float slope_snow=cirque*smoothstep(.08,.56,steep)*smoothstep(.12,.42,lie);
		if (slope_snow>.005) {
			float wall_weight=smoothstep(.18,.82,abs(wnorm.x)/(abs(wnorm.x)+abs(wnorm.z)+.001));
			vec2 frost_x=vec2(wpos.z+wpos.y*.13,-wpos.y+wpos.z*.09)*.43+vec2(n*.18,band*.26);
			vec2 frost_z=vec2(wpos.x-wpos.y*.14,-wpos.y-wpos.x*.08)*.43+vec2(band*.21,n*.17);
			vec3 snow_scan=mix(texture(tarn_snow_color,frost_z).rgb,texture(tarn_snow_color,frost_x).rgb,wall_weight);
			brush=mix(brush,snow_scan,slope_snow*.95);
			float resolved=1.-smoothstep(.09,.53,meters_per_pixel);
			if (resolved>.02) {
				vec2 raw_x=texture(tarn_snow_normal,frost_x).rg*2.0-1.0;
				vec2 raw_z=texture(tarn_snow_normal,frost_z).rg*2.0-1.0;
				vec2 nx=raw_x*vec2(1.0,-1.0)/sqrt(max(1.0-dot(raw_x,raw_x),.09));
				vec2 nz=raw_z*vec2(1.0,-1.0)/sqrt(max(1.0-dot(raw_z,raw_z),.09));
				vec3 scoured_snow=mix(vec3(nz.x,-nz.y,0.),vec3(0.,-nx.y,nx.x),wall_weight);
				micro_slope+=scoured_snow*slope_snow*resolved*.39;
			}
		}
		s *= mix(vec3(.96),brush*1.05,.34);
		if (has_rock_normal && lie < .999 && normal_detail > .01) {
			vec3 near_rock = rock_slope(q * .095,bw);
			vec3 far_rock = near_rock;
			if (!handheld_materials) {
				far_rock = rock_slope(q * .051 + vec3(.31),bw);
			}
			micro_slope += mix(near_rock, far_rock * 0.43, k) * (1.0-lie) * 1.04;
		}
		if (has_snow_normal && lie > .001 && normal_detail > .01) {
			vec2 near_snow = normal_slope(snow_normal, snow_uv);
			near_snow = vec2(.81*near_snow.x-.585*near_snow.y,.585*near_snow.x+.81*near_snow.y);
			vec2 far_snow = near_snow;
			if (!handheld_materials) {
				far_snow = normal_slope(snow_normal, ground.yx*.041+vec2(.49,.13)).yx;
			}
			vec2 g = mix(near_snow, far_snow * 0.36, k);
			// The broad map shapes the drift; a mipmapped close layer gives the
			// fresh surface softness without hard, bright speckles at distance.
			vec2 powder = vec2(0.0);
			if (!handheld_materials) {
				powder = normal_slope(snow_normal, ground*.57+vec2(n*.13,band*.22));
			}
			micro_slope += vec3(g.x, 0.0, g.y) * lie * 0.33;
			float unpacked = 1.0 - smoothstep(0.3, 0.8, worn);
			micro_slope += vec3(powder.x, 0.0, powder.y) * lie * unpacked * 0.16;
		}
	}
	// Cold slate under the snow, with iron on the weather side.
	float cut = smoothstep(.25,.64,steep) * alpine;
	vec3 glacial = mix(vec3(.21,.255,.32),vec3(.47,.445,.414),smoothstep(.24,.81,band*.69+grit*.31));
	r = mix(r, (r*vec3(.72,.81,.94)+glacial)*.53 * (1.0-.47*seam), cut);
	s *= mix(vec3(1.0), mix(vec3(.78,.864,.95),vec3(.91,.95,.99),cirque), alpine * smoothstep(.055,.52,steep));
	// Cloud Dock is cut into broken glacial slate, not the generic
	// repeating rock face. This mask is isolated from other mountains.
	if (wpos.x > 76.0 && wpos.x < 159.0 && wpos.z > -83.0 && wpos.z < -45.0) {
		float region = smoothstep(76.0,84.0,wpos.x) * (1.0-smoothstep(150.0,159.0,wpos.x));
		region *= smoothstep(-83.0,-76.0,wpos.z) * (1.0-smoothstep(-55.0,-45.0,wpos.z));
		float shale = smoothstep(.18,.82,field*.64+grit*.36);
		vec3 slate = mix(vec3(.24,.28,.33),vec3(.44,.42,.39),shale);
		r = mix(r, slate*(.98-.28*seam), region*.63);
		micro_slope *= mix(1.0,.43,region*(1.0-lie));
	}
	// imperfections: nothing out here is clean
	// - on the rock: lichen and grime blotches, dark wet streaks down the faces, little cracks
	float lich = smoothstep(0.62, 0.8, vn(wpos.xz * 0.9 + wpos.y * 0.3)) * (1.0 - steep * 0.5);
	r = mix(r, r * vec3(0.78, 0.86, 0.62), lich * 0.6);
	r *= 1.0-smoothstep(.62,.87,cross_field)*.26*steep;
	r *= .88+grit*.21;
	// Dapple the great bare faces with irregular erosion ribbons at the
	// metre scale; stay continuous across the native mesh triangles.
	float gully=vn(vec2(strike.x*.19,strike.y*.058)+vec2(6.4,7.8));
	float strata_roll=vn(vec2(crosscut.x*.115,crosscut.y*.24)+vec2(3.1,5.2));
	float broken_bed=smoothstep(.27,.77,gully*.66+strata_roll*.34);
	r*=mix(vec3(1.),mix(vec3(.73,.78,.83),vec3(1.24,1.17,1.10),broken_bed),
		cirque*smoothstep(.32,.77,steep)*(1.-lie)*.72);
	// A few uneven broad wind-packed drifts, not a repeated sine ripple.
	// Connected lee-side banks get a rounded shoulder and warmer thin crests.
	vec2 dr = vec2(ground.x*.79+ground.y*.61,ground.y*.79-ground.x*.61);
	float powder_mass = vn(dr*vec2(.17,.33)+vec2(n*1.48,-n*.74));
	float shelter = vn(dr*vec2(.072,.12)+vec2(7.3,-2.1));
	float bank_noise = vn(dr*vec2(.46,.93)+vec2(shelter*1.69,n*.91));
	float drift = smoothstep(.27,.73,powder_mass*.73+bank_noise*.27);
	float loose = smoothstep(.20,.82,shelter*.63+powder_mass*.37);
	// Broken powder facets sit in the lee of each drift. These are pale
	// patches in a joined layer, not an isolated cast of colored stones.
	float splint = vn(dr*vec2(1.31,3.42)+vec2(bank_noise*1.57,-powder_mass*1.19));
	float crust = smoothstep(.32,.70,splint*.68+bank_noise*.32);
	float snow_body = .14*drift+.047*bank_noise+.036*crust;
	float rock_mask = 1.0-smoothstep(.25,.83,lie);
	vec4 geology = vec4(0.0,1.0,0.0,0.0);
	if (!handheld_materials && rock_mask > .025) {
		geology = wr_relief(wpos,true);
	}
	float weather_band = 1.0-smoothstep(.13,.74,meters_per_pixel);
	float weather_chip = 1.0-smoothstep(.036,.23,meters_per_pixel);
	r *= 1.0 + rock_mask*((geology.y-1.0)*weather_band + geology.w*weather_chip);
	// World-scale regional rock is independent of the earlier snow/bog pilot
	// alpha. Only exposed steep terrain is eligible, never a deck or path.
	float local_ash=smoothstep(.13,.58,burnt);
	float local_wet=smoothstep(.24,.72,heat)*(1.0-local_ash);
	float local_snow=alpine*(1.0-local_ash-local_wet);
	vec4 rock_zone=mix(vec4(local_snow,local_wet,local_ash,1.0-local_snow-local_wet-local_ash),
		zone,map_extent_weight);
	float exposed_rock = (marks ? regional_rock_strength : 0.0)
		* smoothstep(.20,.64,1.0-max(face_up,upness*.74))
		* (1.0-smoothstep(.20,.50,worn))
		* (1.0-smoothstep(.22,.73,lie));
	float rock_rollout = exposed_rock * (1.0-smoothstep(.42,1.48,meters_per_pixel));
	// Keep the authored Cloud Dock's lower-green tarn and thermal bog floor.
	rock_rollout *= 1.0-smoothstep(.19,.72,heat)*(1.0-smoothstep(.40,.77,steep));
	rock_rollout *= 1.0-.81*dock_hall;
	float regional_rough=.90;
	float scanned_cinder=1.0;
	// Two world-aligned wall projections avoid the stretching of a single
	// plane. Only sample relief close enough to resolve it; no extra draw calls.
	// Two opposing bedding angles disrupt the scan's repeated horizontal
	// seams without adding a texture read or moving across region boundaries.
	const float bedding = .21;
	highp vec2 uvx = vec2(wpos.z, -wpos.y + wpos.z*bedding)*.168
		+ vec2(field*.22,cross_field*.27);
	highp vec2 uvz = vec2(wpos.x, -wpos.y - wpos.x*bedding)*.168
		+ vec2(cross_field*.22,field*.27);
	vec2 xx=dFdx(uvx), xy=dFdy(uvx), zx=dFdx(uvz), zy=dFdy(uvz);
	if (rock_rollout>.004) {
		float side_weight=smoothstep(.31,.69,abs(wnorm.x)/(abs(wnorm.x)+abs(wnorm.z)+.001));
		vec3 scanned=mix(textureGrad(regional_rock_color,uvz,zx,zy).rgb,
			textureGrad(regional_rock_color,uvx,xx,xy).rgb,side_weight);
		vec3 palette=rock_zone.r*vec3(.89,.968,1.10)+rock_zone.g*vec3(.74,.84,.71)
			+rock_zone.b*vec3(.97,.76,.66)+rock_zone.a*vec3(1.11,1.04,.92);
		float strata_depth=(.80+.38*band)*(1.0-.29*seam);
		r=mix(r,scanned*palette*strata_depth,rock_rollout*.74);
		scanned_cinder=clamp(.69+dot(scanned,vec3(.31,.54,.15))*1.33,.72,1.28);
		float grit_span=1.0-smoothstep(.25,.68,meters_per_pixel);
		if (grit_span>.025) {
			vec3 a=textureGrad(regional_rock_relief,uvx,xx,xy).rgb;
			vec3 b=textureGrad(regional_rock_relief,uvz,zx,zy).rgb;
			vec2 ga=a.rg*2.0-1.0;
			vec2 gb=b.rg*2.0-1.0;
			// Transform the packed slopes with the same bedding shear as the
			// color. Keep the existing mip and distance fade on both axes.
			vec3 g=mix(vec3(gb.x+bedding*gb.y,gb.y,0.),
				vec3(0.,ga.y,ga.x-bedding*ga.y),side_weight);
			float stone_gain=dot(rock_zone,vec4(.90,.44,.59,.83));
			// Replace more of the competing painted grain, especially on
			// exposed stone shoulders. Don't sharpen the damp bog to dry slate.
			micro_slope=micro_slope*(1.0-rock_rollout*grit_span*.43)
				+g*rock_rollout*grit_span*stone_gain;
			regional_rough=mix(.90,clamp(mix(b.b,a.b,side_weight),.68,.96),grit_span*.72);
		}
	}
	// Alternate a broader bed of rock and a finer chipped face. Three
	// projections keep the scan from smearing over slanted shoulders.
	float alpine_rock = mountain_detail * exposed_rock * (1.0-dock_hall)
		* (1.0-smoothstep(.16,.58,burnt)) * (1.0-smoothstep(.10,.42,heat))
		* (1.0-smoothstep(.11,.42,worn)) * smoothstep(15.0,46.0,wpos.y);
	float close_grain = alpine_rock * (1.0-smoothstep(.10,.55,meters_per_pixel));
	highp vec2 ux = vec2(wpos.z,-wpos.y+wpos.z*.18)*.37+vec2(field,cross_field)*.28;
	highp vec2 uz = vec2(wpos.x,-wpos.y-wpos.x*.18)*.37+vec2(cross_field,field)*.28;
	highp vec2 uy = vec2(wpos.x,wpos.z)*.37+vec2(field+cross_field,band)*.28;
	vec2 xdx = dFdx(ux), xdy = dFdy(ux), zdx = dFdx(uz), zdy = dFdy(uz);
	vec2 ydx = dFdx(uy), ydy = dFdy(uy);
	if (close_grain > .012) {
		if (!handheld_materials) {
			vec3 w = pow(abs(normalize(wnorm)),vec3(3.0));
			w /= max(.001,dot(w,vec3(1.0)));
			vec3 color = textureGrad(regional_rock_color,ux,xdx,xdy).rgb*w.x
				+ textureGrad(regional_rock_color,uy,ydx,ydy).rgb*w.y
				+ textureGrad(regional_rock_color,uz,zdx,zdy).rgb*w.z;
			r = mix(r,color*vec3(.90,.94,1.02)*(.82+.33*band),close_grain*.88);
			float resolved = close_grain * (1.0-smoothstep(.09,.33,meters_per_pixel));
			if (resolved > .012) {
				vec3 rx = textureGrad(regional_rock_relief,ux,xdx,xdy).rgb;
				vec3 ry = textureGrad(regional_rock_relief,uy,ydx,ydy).rgb;
				vec3 rz = textureGrad(regional_rock_relief,uz,zdx,zdy).rgb;
				vec2 a = rx.rg*2.0-1.0;
				vec2 b = ry.rg*2.0-1.0;
				vec2 c = rz.rg*2.0-1.0;
				vec3 chips = vec3(0.,a.y,a.x-.18*a.y)*w.x + vec3(b.x,0.,-b.y)*w.y
					+ vec3(c.x+.18*c.y,c.y,0.)*w.z;
				micro_slope = mix(micro_slope,chips*1.56,resolved*.92*mountain_normal_gain);
				regional_rough = mix(regional_rough,clamp(dot(vec3(rx.b,ry.b,rz.b),w),.70,.97),resolved*.60);
			}
		} else {
			// Strengthen the existing grain at the same sample budget.
			micro_slope *= 1.0 + close_grain * .42 * mountain_normal_gain;
		}
	}
	// Broader bedding remains after close grain mips away.
	r *= 1.0 + alpine_rock * (.28*(band-.52)+.12*(cross_field-.48)-.11*seam);
	micro_slope -= wnorm * dot(wnorm, micro_slope);
	vec3 physical_bed = vec3(0.0);
	if (!handheld_materials && rock_mask>.035 && weather_band>.02) {
		float span = clamp(meters_per_pixel*.72,.075,.29);
		// Where the scan resolves, let its fractures lead rather than
		// stacking a strong repeating procedural ridge over the same rock.
		physical_bed = rock_mask * (1.0-close_grain*.64)
			* wr_gradient(wpos,wnorm,geology,span,weather_band*.72,weather_chip*.58);
	}
	vec3 detailed_normal = normalize(wnorm + micro_slope * normal_detail - physical_bed);
	NORMAL = normalize((VIEW_MATRIX * vec4(detailed_normal, 0.0)).xyz);
	// Subtle cool accumulation in the hollows; exposed shale happens in a
	// few connected streaks, not isolated oval stones sprinkled on the snow.
	s *= mix(vec3(.91,.94,.98),vec3(1.03,1.026,1.012),drift);
	s *= 1.0 + (.17*crust-.074) * (.35+.65*grit_scale);
	float exposure = smoothstep(.50,.77,(1.0-loose)*.61+(1.0-drift)*.39);
	exposure *= smoothstep(.26,.70,steep+.24*(1.0-shelter)) * lie * step(wpos.y,120.0);
	vec3 bare = mix(vec3(.39,.346,.292),vec3(.53,.47,.386),bank_noise);
	s = mix(s,bare,exposure*.51);
	// Round the honey bog: broad moss in warm gutters rather than a
	// uniform flat field. Dedicated mud/water/ash logic below still owns it.
	float moss = smoothstep(.12,.58,green+(powder_mass-.5)*.28)
		*(1.0-smoothstep(-20.0,-8.0,wpos.y));
	vec3 grass = mix(vec3(.236,.327,.146),vec3(.392,.431,.211),shelter*.64+bank_noise*.36);
	grass = mix(grass,vec3(.533,.447,.20),smoothstep(.64,.86,powder_mass)*.34);
	s = mix(s,grass,moss*(.88+.12*bank_noise));
	// Only the shared base blends here. Authored trails, mud, thermal
	// ground and special landmarks keep their higher-priority passes.
	vec3 regional = zone.r*vec3(.87,.94,1.02)+zone.g*vec3(.74,.82,.68)
		+zone.b*vec3(.58,.54,.51)+zone.a*vec3(1.04,1.0,.94);
	r *= mix(vec3(1.),regional,map_weight*.62);
	// Exposed shoulders and scoured cuts vary inside the same alpine cell.
	// Reuse the existing joint/rock fields: no additional texture reads.
	float scoured = (1.0 - smoothstep(.23,.65,deposit_up)) * wind_shelter;
	r *= mix(vec3(1.0),mix(vec3(1.105,1.068,1.023),vec3(.74,.82,.91),scoured),
		white_ground*(1.0-lie)*.68);
	ALBEDO = mix(r,s,lie);
	// The path keeps its authored center. Its edges break along local banks,
	// and shallow packed ruts read under side lighting instead of a smooth
	// flat stripe outlined by a white halo.
	float ragged = worn + (powder_mass-.5)*.23 + (bank_noise-.5)*.16+(splint-.5)*.10;
	float pk = smoothstep(.30,.69,ragged)*(1.0-smoothstep(.35,.66,steep));
	float tread_core = smoothstep(.43,.91,ragged);
	float compacted = smoothstep(.28,.76,bank_noise*.54+shelter*.46);
	float slate_gutter = smoothstep(.28,.75,powder_mass*.49+(1.0-bank_noise)*.51);
	vec3 damp_earth = vec3(.409,.346,.287);
	vec3 dry_earth = vec3(.591,.531,.458);
	vec3 earth = mix(damp_earth,dry_earth,compacted);
	earth = mix(earth,earth*vec3(.87,.935,1.06),slate_gutter*.36);
	vec3 packed = mix(vec3(.64,.66,.69),vec3(.805,.799,.776),compacted*.73+drift*.27);
	vec3 pathc = mix(packed,earth,tread_core*(.64+.22*slate_gutter));
	float exposed_chalk = smoothstep(.24,.78,splint*.67+slate_gutter*.33);
	// Tiny light seams in compact ground, not the old dark pebble overlay.
	pathc *= 1.0 + (.21*exposed_chalk-.090) * (.55+.45*grit_scale);
	if (pk > .025 && grit_scale > .007 && !handheld_materials) {
		// Dry shale is a low-contrast fine brush, never dark polka dots.
		float dry_brush = vn(dr*vec2(4.8,8.2)+vec2(bank_noise,drift));
		pathc *= .96 + .075*grit_scale*dry_brush;
	}
	float frost_area = marks ? frost_approach_weight(ground,wpos.y) : 0.0;
	vec2 frost_ground_dx=dFdx(ground), frost_ground_dy=dFdy(ground);
	float scan_coverage = 0.0;
	float scan_rough = .85;
	vec2 scan_slope = vec2(0.0);
	float shoulder = smoothstep(.13,.35,ragged)*(1.0-smoothstep(.44,.64,ragged))
		* lie * mix(.18,.76,drift);
	// On the cold through paths, stone is laid under the snow. Break the
	// joints with spindrift and bury the edges in the existing terrain.
	float trail = alpine * (1.0 - smoothstep(-242.0,-187.0,wpos.z));
	// At Summit Camp, continue the same flagstone scale through the trail
	// mouth, then hand off to the ordinary mountain material uphill.
	float summit_join = step(abs(wpos.y-13.0),2.0) * (1.0-smoothstep(1.9,3.6,abs(wpos.x-.52)));
	summit_join *= smoothstep(-199.0,-191.5,wpos.z) * (1.0-smoothstep(-190.0,-186.0,wpos.z));
	summit_join *= marks ? 1.0 : 0.0;
	trail = max(trail,summit_join*.94);
	vec2 tread_uv = ground * mix(vec2(.38,.43),vec2(.45),summit_join);
	vec2 tx = dFdx(tread_uv);
	vec2 ty = dFdy(tread_uv);
	if (pk * trail > .001) {
		vec3 slabs = textureGrad(path_stone, tread_uv, tx, ty).rgb;
		float powdered = smoothstep(.52, .84, drift*.45 + bank_noise*.35 + splint*.20);
		float reveal = smoothstep(.28,.76,ragged) * (1.0-.83*powdered);
		vec3 tread = mix(slabs * vec3(.82,.88,.96), pathc, .28);
		pathc = mix(pathc, mix(packed*vec3(.87,.92,1.0), tread, reveal), trail);
		if (frost_area > .001) {
			// Real gravel stays exposed in the compressed tread. Scanned
			// color replaces the old slabs; wider drift pockets bury the edge.
			vec2 uv_a = ground*.50+vec2(.21,.13);
			mat2 turns = mat2(vec2(.48,.877),vec2(-.877,.48));
			vec2 uv_b = turns*(ground*.43)+vec2(.62,.26);
			vec2 grad_a_x=frost_ground_dx*.50, grad_a_y=frost_ground_dy*.50;
			vec2 grad_b_x=turns*(frost_ground_dx*.43), grad_b_y=turns*(frost_ground_dy*.43);
			float blend = smoothstep(.21,.78,vn(ground*.34)+.12*(bank_noise-.5));
			vec3 scan=textureGrad(frost_tread_color,uv_a,grad_a_x,grad_a_y).rgb;
			if (!handheld_materials) {
				vec3 alt = textureGrad(frost_tread_color,uv_b,grad_b_x,grad_b_y).rgb;
				scan=mix(scan,alt,blend*.84);
			}
			float clear = mix(.94,.36,powdered) * smoothstep(.28,.69,ragged);
			vec3 compressed_scan = scan*mix(vec3(1.28,1.31,1.35),vec3(.94,.96,1.04),slate_gutter*.48);
			vec3 banked = mix(packed*vec3(.94,.979,1.04),compressed_scan,clear);
			pathc=mix(pathc,banked,frost_area);
			scan_coverage=pk*clear*frost_area;
			if (!handheld_materials && meters_per_pixel<.22) {
				scan_rough=textureGrad(frost_tread_roughness,uv_a,grad_a_x,grad_a_y).r;
				vec2 na=textureGrad(frost_tread_normal,uv_a,grad_a_x,grad_a_y).rg*2.0-1.0;
				vec2 nb=textureGrad(frost_tread_normal,uv_b,grad_b_x,grad_b_y).rg*2.0-1.0;
				vec2 tilt=mix(na,transpose(turns)*nb,blend*.84);
				scan_slope=tilt*vec2(1.0,-1.0)*(1.0-smoothstep(.055,.22,meters_per_pixel));
			}
		}
	}
	ALBEDO = mix(ALBEDO,pathc,pk*.94);
	ALBEDO = mix(ALBEDO,s*vec3(1.018,1.014,1.01),shoulder*.21);
	float track_height = .077*bank_noise-.079*compacted+.049*exposed_chalk;
	float snow_weight = lie * (1.0-moss*.72);
	float top_height = mix(snow_body*snow_weight,track_height,pk);
	float top_gain = (1.0-smoothstep(.13,.49,meters_per_pixel))*(1.0-smoothstep(.39,.72,steep));
	NORMAL = ground_relief(VERTEX,NORMAL,top_height,top_gain*(handheld_materials ? .59 : .77));
	if (scan_coverage > .001 && !handheld_materials) {
		vec3 sample_tilt=vec3(scan_slope.x,0.0,scan_slope.y);
		sample_tilt-=wnorm*dot(sample_tilt,wnorm);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(sample_tilt,0.0)).xyz*scan_coverage*.49);
	}
	// scorched: black ash and cinders (round Mount Gloom)
	float ash = 0.0;
	if (burnt > 0.0) {
		ash = smoothstep(0.1, 0.6, burnt + (vn(wpos.xz * 0.5) - 0.5) * 0.4);
		vec3 cinder = mix(vec3(0.07, 0.06, 0.06), vec3(0.2, 0.17, 0.16), vn(wpos.xz * 1.9)) + vec3(0.25, 0.06, 0.0) * smoothstep(0.86, 0.9, vn(wpos.xz * 4.0)) * burnt;
		// Keep the charcoal/ember palette; the scan only varies exposed ash rock.
		cinder *= mix(1.0,scanned_cinder,rock_zone.b*rock_rollout*.76);
		ALBEDO = mix(ALBEDO, cinder, ash);
	}
	float fresh_cover = lie * (1.0 - pk * 0.83) * (1.0 - ash);
	ROUGHNESS = mix(mix(0.92, 0.72, pk * lie), 0.973, fresh_cover);
	ROUGHNESS = mix(ROUGHNESS,regional_rough,rock_rollout*(1.0-ash*.50)*(1.0-fresh_cover));
	// Glacier: use the bank's scanned powder rather than the painted base.
	// The region and slope masks leave the riverbed, trail and other areas alone.
	if (marks && wpos.x>59.0 && wpos.x<121.0 && wpos.z>-32.0 && wpos.z<16.0 && wpos.y>19.55) {
		float local = smoothstep(59.0,68.0,wpos.x)*(1.0-smoothstep(111.0,121.0,wpos.x));
		local *= smoothstep(-32.0,-24.0,wpos.z)*(1.0-smoothstep(10.0,16.0,wpos.z));
		float powder = local*smoothstep(.29,.72,lie)*(1.0-pk*.83);
		float granules = 1.0-smoothstep(.11,.77,meters_per_pixel);
		vec2 snow_uv_a = ground*vec2(.40,.50)+vec2(bank_noise,drift)*.19;
		vec2 snow_uv_b = ground.yx*vec2(.78,-.68)+vec2(.22,.43);
		vec3 soft = textureGrad(tarn_snow_color,snow_uv_a,dFdx(snow_uv_a),dFdy(snow_uv_a)).rgb;
		vec3 fine = textureGrad(tarn_snow_color,snow_uv_b,dFdx(snow_uv_b),dFdy(snow_uv_b)).rgb;
		vec3 powder_color = mix(soft,fine,granules*.46)*mix(vec3(.74,.805,.89),vec3(.97,.99,1.0),drift);
		ALBEDO=mix(ALBEDO,powder_color,powder*.92);
		vec2 snow_push = (textureGrad(tarn_snow_normal,snow_uv_b,dFdx(snow_uv_b),dFdy(snow_uv_b)).rg*2.0-1.0)*granules;
		vec3 nx = vec3(snow_push.y,0.,snow_push.x);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(nx,0.)).xyz*powder*.72);
		float crust_rough=textureGrad(tarn_snow_roughness,snow_uv_a,dFdx(snow_uv_a),dFdy(snow_uv_a)).r;
		ROUGHNESS=mix(ROUGHNESS,clamp(crust_rough,.77,.98),powder*.93);
		float scale_break = vn(ground * vec2(.183,.271)+vec2(.27,.61));
		float crust_seam = smoothstep(.38,.64,drift*.61+scale_break*.39);
		float small_h = (soft.r-.56)*.18+(fine.r-.53)*.105*granules;
		NORMAL=ground_relief(VERTEX,NORMAL,small_h*powder,granules*.86);
		ALBEDO*=mix(1.0,mix(.83,1.08,crust_seam),powder*.63);
		// Mineral grit exposes its own surface in the wind-scoured hollows;
		// melt-stained crust sits between the grit and clean snow.
		vec2 streak_uv = vec2(ground.x*.77-ground.y*.63,ground.y*.77+ground.x*.63);
		// Same field as TerrainDressingLayout.pocket(): dirty exposed
		// strips align loosely with the procedural grass and gravel.
		float cover_a=sin(ground.x*.54-ground.y*.39)*cos(ground.y*.44+ground.x*.27);
		float cover_b=sin(ground.x*.22+ground.y*.38)*cos(ground.y*.15-ground.x*.36);
		float scatter_mix=clamp(.5+cover_a*.27+cover_b*.20,0.0,1.0);
		float scour = mix(vn(streak_uv*vec2(.15,.48)+vec2(1.2,.75)),scatter_mix,.50);
		float sediment = smoothstep(.47,.81,scour*.61+(1.0-drift)*.25+bank_noise*.14);
		float transition = smoothstep(.17,.56,lie)*(1.0-smoothstep(.76,1.0,lie));
		float blemish = sediment*local*(.47+.53*transition)*(1.0-pk*.85)*(1.0-smoothstep(.45,.83,steep));
		if (blemish>.015 && meters_per_pixel<1.20) {
			vec2 small_uv = streak_uv*vec2(.54,.70)+vec2(.14,.62);
			vec3 gravel = textureGrad(frost_tread_color,small_uv,dFdx(small_uv),dFdy(small_uv)).rgb;
			float specks = smoothstep(.53,.79,vn(streak_uv*2.37));
			vec3 dirty_snow = mix(powder_color*vec3(.74,.77,.79),
				gravel*vec3(.74,.78,.78),transition*.64+specks*.30);
			ALBEDO=mix(ALBEDO,dirty_snow,blemish*.79);
			ROUGHNESS=mix(ROUGHNESS,mix(.78,.90,specks),blemish*.49);
			vec2 grit_n=textureGrad(frost_tread_normal,small_uv,dFdx(small_uv),dFdy(small_uv)).rg*2.0-1.0;
			vec3 texture_grit=vec3(.77*grit_n.x+.63*grit_n.y,0.,-.63*grit_n.x+.77*grit_n.y);
			texture_grit-=wnorm*dot(wnorm,texture_grit);
			NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(texture_grit,0.)).xyz*blemish*granules*.94);
		}
		float fractured = local*(1.0-smoothstep(.36,.72,lie))*(1.0-smoothstep(.18,.45,pk));
		if (fractured>.01 && wpos.y>20.3 && face_up<.88) {
			vec3 fractured_color = mix(textureGrad(regional_rock_color,uvz*1.61,zx*1.61,zy*1.61).rgb,
				textureGrad(regional_rock_color,uvx*1.61,xx*1.61,xy*1.61).rgb,smoothstep(.30,.68,abs(wnorm.x)));
			ALBEDO=mix(ALBEDO,fractured_color*vec3(.53,.56,.60),fractured*.73);
		}


	}

	ROUGHNESS=mix(ROUGHNESS,clamp(scan_rough,.5,.98),scan_coverage);
	SPECULAR = mix(0.27, 0.19, fresh_cover);
	RIM = fresh_cover * 0.12;
	// First the snow thins into slush around warm rock, then grit gives way
	// to dark peat and moss. Break the authored gradient into irregular tongues.
	// The hidden cottage is a muddy snow-swamp, not a paved town square.
	// World-space mask leaves the rest of the road and snow systems alone.
	float cottage_mud = 0.0;
	if (marks && wpos.x>126.0 && wpos.x<148.0 && wpos.z>-904.0 && wpos.z<-888.0) {
		vec2 yard=(wpos.xz-vec2(137.0,-896.7))/vec2(8.3,5.6);
		float scuff=vn(wpos.xz*.77)*.29-.12;
		cottage_mud=(1.-smoothstep(.43,1.04,length(yard)+scuff))
			*(.67+.25*vn(wpos.xz*.37));
	}
	float thaw_heat=max(heat,cottage_mud);
	if (thaw_heat > 0.015) {
		vec2 p = wpos.xz;
		float noise1 = vn(p * 0.34);
		float noise2 = vn(p * 1.21 + vec2(17.7,-5.4));
		float fine = vn(p * 8.3);
		float pooling = vn(p*vec2(0.54,0.21) + vec2(5.6,-4.1));
		float thaw = clamp(thaw_heat + (noise1-0.48)*0.32 + (noise2-0.49)*0.14,0.0,1.0);
		float exposed = smoothstep(0.13,0.62,thaw) * (1.0-smoothstep(0.45,0.93,steep)) * smoothstep(0.015,0.28,thaw_heat);
		float snow_pockets = smoothstep(0.43,0.85,noise2*0.60+pooling*0.40)
			* smoothstep(0.21,0.47,thaw) * (1.0-smoothstep(0.53,0.73,thaw));
		float wet = smoothstep(0.46,0.93,thaw);
		float rock_chips = smoothstep(0.72,0.86,fine) * (1.0-smoothstep(0.39,0.71,noise2));
		float mudflow = smoothstep(0.33,0.65,pooling*0.72+fine*0.28);
		float ditch = 1.0-smoothstep(0.22,0.75,noise1);
		vec3 grit_base = mix(vec3(0.115,0.102,0.094),vec3(0.29,0.23,0.173),noise2);
		vec3 slush = mix(vec3(0.50,0.55,0.60), vec3(0.75,0.73,0.66), fine);
		vec3 peat = mix(vec3(0.095,0.071,0.043), vec3(0.255,0.187,0.101),noise2);
		vec3 moss_bed = mix(vec3(0.13,0.18,0.085),vec3(0.30,0.36,0.147),noise1);
		vec3 wet_ground = mix(moss_bed,peat,mudflow*0.77 + ditch*0.14);
		float flora = smoothstep(0.66,0.88,fine * 0.59 + noise2 * 0.41) * (1.0-mudflow);
		wet_ground += vec3(0.043,0.062,0.019) * flora;
		vec3 thawed_land = mix(grit_base,wet_ground,wet);
		thawed_land = mix(thawed_land,vec3(0.38,0.31,0.229),rock_chips*mix(0.61,0.30,wet));
		float grainscale = 1.0;
		if (painted) {
			vec3 chips = texture(rock_tex,p * 0.68 + vec2(0.08,0.61)).rgb;
			grainscale = mix(0.66,1.34,dot(chips,vec3(0.31,0.54,0.15)));
		}
		thawed_land *= mix(grainscale,1.0,mudflow*wet*0.65);
		thawed_land = mix(thawed_land,slush,snow_pockets*0.70);
		ALBEDO = mix(ALBEDO,thawed_land,exposed);
		float micro = mix(fine,noise2,0.34);
		float gx = mix(vn(p*8.3+vec2(0.27,0.0)),vn(p*1.21+vec2(17.82,-5.4)),0.34)-micro;
		float gz = mix(vn(p*8.3+vec2(0.0,0.27)),vn(p*1.21+vec2(17.7,-5.28)),0.34)-micro;
		vec3 thaw_normal = vec3(gx,0.0,gz)*0.68;
		if (has_rock_normal) {
			vec2 stone_grain = normal_slope(rock_normal,p * 0.68 + vec2(0.08,0.61));
			thaw_normal += vec3(stone_grain.x,0.0,stone_grain.y) * (0.33-wet*0.19);
		}
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(thaw_normal*exposed,0.0)).xyz);
		float damp = smoothstep(0.40,0.76,pooling) * wet;
		ROUGHNESS = mix(ROUGHNESS,mix(0.83,0.34,damp),exposed*0.88);
		SPECULAR = mix(SPECULAR,0.24+damp*0.12,exposed);
	}
	// The sheltered east tarn keeps short alpine grass and wet grey scree,
	// a separate palette from the warm honey regions high above the snow line.
	if (green > 0.025 && wpos.x > 72.0 && wpos.x < 127.0 && wpos.z > -34.0 && wpos.z < 17.0) {
		float patch=vn(wpos.xz*0.42);
		float heath=smoothstep(0.04,0.57,green+(patch-0.5)*0.23)
			*(1.0-smoothstep(0.30,0.68,steep))*smoothstep(0.025,0.17,green);
		vec3 tundra=mix(vec3(0.18,0.23,0.15),vec3(0.36,0.39,0.235),vn(wpos.xz*0.89));
		tundra=mix(tundra,r*0.72,smoothstep(0.60,0.90,patch)*0.56);
		ALBEDO=mix(ALBEDO,tundra,heath*0.92);
		ROUGHNESS=mix(ROUGHNESS,0.83,heath);
	}
	// Apply the new scans after the old green wash, not underneath it.
	if (marks && wpos.x>72.2 && wpos.x<116.0 && wpos.z>-29.0 && wpos.z<17.0 && wpos.y>19.85) {
		// Replace the soft green color beside the authored spillway with
		// scanned dirt and broken shale, not more tint on the old paint.
		// Leave the spillway itself, trail and the snow-covered ground alone.
		float bank_distance=tarn_spill_distance(ground);
		float edge_fray=(vn(ground*.47)-.5)*2.15;
		float splash_mask=smoothstep(.46,1.21,bank_distance)*(1.0-smoothstep(7.9,15.2,bank_distance+edge_fray));
		float visible_bank = max(1.0-smoothstep(.48,.86,lie),smoothstep(.045,.26,green)*.96);
		float slope_bank=splash_mask*smoothstep(72.2,77.6,ground.x)
			*smoothstep(19.85,21.35,wpos.y)*visible_bank
			*(1.0-smoothstep(.17,.53,pk));
		if (slope_bank>.008) {
			// The bank color follows several broad, broken erosion ribbons.
			// Scanned grit breaks those ribbons into a material at close range.
			vec2 grade_axis=vec2(ground.x*.64+ground.y*.77,ground.y*.64-ground.x*.77);
			float gulley=vn(grade_axis*vec2(.26,.81)+vec2(4.6,1.8));
			float shale_breaks=vn(grade_axis*vec2(.51,.29)+vec2(.2,9.4));
			float moss_crumbs=vn(grade_axis*1.08+vec2(3.5,.8));
			float bedding_ribs=vn(vec2(wpos.y*.73+grade_axis.x*.103,grade_axis.x*.41));
			float bed_pockets=smoothstep(.36,.76,shale_breaks*.58+bedding_ribs*.42);
			float shale_mask=smoothstep(.31,.75,.38*steep+.52*bed_pockets+.18*gulley);
			float damp=(1.0-smoothstep(2.18,6.45,bank_distance))*(.64+.36*gulley);
			vec2 g0=grade_axis*vec2(.28,.34)+vec2(gulley,shale_breaks)*.33;
			vec2 g1=grade_axis.yx*vec2(.68,-.62)+vec2(2.1,.6);
			vec3 dirt0=textureGrad(frost_tread_color,g0,dFdx(g0),dFdy(g0)).rgb;
			vec3 dirt1=textureGrad(frost_tread_color,g1,dFdx(g1),dFdy(g1)).rgb;
			float coarse_mix=smoothstep(.24,.75,shale_breaks*.85+moss_crumbs*.15);
			vec3 earth_read=mix(dirt0,dirt1,coarse_mix*.76);
			float soil_value=dot(earth_read,vec3(.32,.55,.13));
			earth_read=mix(vec3(soil_value)*vec3(.96,1.0,1.03),earth_read,.38);
			float moss_patch=smoothstep(.55,.87,moss_crumbs)*(.38+.62*gulley)*(1.0-shale_mask*.80);
			earth_read*=mix(vec3(1.05,1.015,.94),vec3(.77,.87,.62),moss_patch*.80);
			float fine_sediment=smoothstep(.51,.83,coarse_mix*.70+(1.0-bedding_ribs)*.30);
			earth_read*=mix(.98+.18*gulley,.69+.19*moss_crumbs,damp*.75);
			earth_read=mix(earth_read,earth_read*vec3(1.18,1.10,.95),fine_sediment*(1.0-damp)*.58);
			float wall_mix=smoothstep(.28,.73,abs(wnorm.x)/(abs(wnorm.x)+abs(wnorm.z)+.001));
			vec2 rock_a=uvx*1.73+vec2(gulley*.19,shale_breaks*.16);
			vec2 rock_b=uvz*1.73+vec2(shale_breaks*.21,gulley*.17);
			vec3 shale=mix(textureGrad(regional_rock_color,rock_b,dFdx(rock_b),dFdy(rock_b)).rgb,
				textureGrad(regional_rock_color,rock_a,dFdx(rock_a),dFdy(rock_a)).rgb,wall_mix);
			vec3 pale_fracture=mix(vec3(.86,.91,.95),vec3(1.19,1.15,1.07),bedding_ribs);
			shale*=mix(pale_fracture,vec3(.40,.46,.51),damp)*(.88+.23*shale_breaks);
			// Sediment fans out as the last shallow reach loses grade.
			vec2 toe_axis=(ground-vec2(83.1,3.1))/vec2(3.8,3.9);
			float gravel_fan=(1.0-smoothstep(.36,1.08,length(toe_axis)+(moss_crumbs-.5)*.23))
				*(1.0-smoothstep(21.7,23.8,wpos.y));
			vec3 sorted_gravel=mix(dirt0,dirt1,.37)*vec3(.98,.94,.87);
			vec3 bank_material=mix(earth_read,shale,clamp(shale_mask*.88+damp*.28,0.0,.94));
			ALBEDO=mix(ALBEDO,mix(bank_material,sorted_gravel,gravel_fan*.73),slope_bank*.98);
			float texture_range=1.0-smoothstep(.13,.91,meters_per_pixel);
			if (texture_range>.012) {
				vec2 soil_normal=textureGrad(frost_tread_normal,g1,dFdx(g1),dFdy(g1)).rg*2.0-1.0;
				vec2 ra=textureGrad(regional_rock_relief,rock_a,dFdx(rock_a),dFdy(rock_a)).rg*2.0-1.0;
				vec2 rb=textureGrad(regional_rock_relief,rock_b,dFdx(rock_b),dFdy(rock_b)).rg*2.0-1.0;
				vec3 grit_slope=vec3(.77*soil_normal.y+.64*soil_normal.x,0.,.64*soil_normal.y-.77*soil_normal.x);
				vec3 shale_slope=mix(vec3(rb.x,rb.y,0.),vec3(0.,ra.y,ra.x),wall_mix);
				vec3 mineral_slope=mix(grit_slope,shale_slope,shale_mask);
				mineral_slope-=wnorm*dot(mineral_slope,wnorm);
				NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(mineral_slope,0.)).xyz*texture_range*slope_bank*.92);
			}
			ROUGHNESS=mix(ROUGHNESS,mix(.92,.54,damp*.70),slope_bank);
		}
	}
	// Washed grit and wet slate only at the two actual pool levels.
	// The height/shore masks leave the overlook trail and upper snow intact.
	if (marks && ground.x>71.0 && ground.x<119.5 && ground.y>-31.5 && ground.y<15.0) {
		float fray = vn(ground*.55)*2.0-1.0;
		bool upper = ground.y < -6.0;
		float pool_y = upper ? 32.35 : 19.35;
		float rim = upper ? glacier_pool_edge(ground,wpos.y,vec2(103.,-19.),vec2(12.6,9.2),pool_y,fray)
			: glacier_pool_edge(ground,wpos.y,vec2(78.,8.),vec2(5.65,4.9),pool_y,fray);
		if (rim>.01) {
			float grain_break = vn(ground*vec2(.92,1.44)+vec2(1.7,5.0));
			float wet = 1.0-smoothstep(.05,1.16,wpos.y-pool_y+fray*.20);
			float shale = smoothstep(.38,.76,grain_break*.67+steep*.58);
			vec2 guv = vec2(.82*ground.x+.57*ground.y,-.57*ground.x+.82*ground.y)*.66;
			vec2 suv = ground*.43+vec2(.19,.37);
			vec3 grit = textureGrad(frost_tread_color,guv,dFdx(guv),dFdy(guv)).rgb*vec3(.95,.92,.85);
			vec3 slate = textureGrad(regional_rock_color,suv,dFdx(suv),dFdy(suv)).rgb*vec3(.67,.75,.83);
			vec3 color = mix(grit,slate,shale);
			ALBEDO = mix(ALBEDO,color*mix(1.18,.67,wet),rim*.93);
			ROUGHNESS = mix(ROUGHNESS,mix(.91,.48,wet),rim*.87);
			float detail = 1.0-smoothstep(.11,.64,meters_per_pixel);
			if (detail>.01) {
				vec2 g = textureGrad(frost_tread_normal,guv,dFdx(guv),dFdy(guv)).rg*2.0-1.0;
				vec2 s = textureGrad(regional_rock_relief,suv,dFdx(suv),dFdy(suv)).rg*2.0-1.0;
				vec2 bump = mix(vec2(.82*g.x-.57*g.y,.57*g.x+.82*g.y),s,shale);
				vec3 tangent_bump = vec3(bump.x,0.,bump.y);
				tangent_bump -= wnorm*dot(wnorm,tangent_bump);
				NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(tangent_bump,0.)).xyz*rim*detail*1.11);
			}
		}
	}
	// Carl's lower lee bench sits above the snowy valley but below the
	// exposed bell yard. A compact damp meadow rolls back into snow.
	if (marks && wpos.x > -114.5 && wpos.x < -93.0 && wpos.z > -465.0 && wpos.z < -446.0) {
		vec2 p = wpos.xz;
		vec2 local = (p - vec2(-104.3,-456.2)) / vec2(8.4,6.9);
		float drape = 1.0-smoothstep(.63,1.20,length(local)+(vn(p*.77)-.5)*.22);
		float heath = drape*(1.0-smoothstep(.37,.81,steep));
		float patch = vn(p*1.38)*.57+vn(p*4.53)*.43;
		vec3 green_warm = mix(vec3(.19,.25,.135),vec3(.36,.39,.20),patch);
		vec3 tread = mix(vec3(.27,.224,.175),vec3(.42,.365,.266),patch);
		ALBEDO = mix(ALBEDO,mix(green_warm,tread,smoothstep(.14,.66,worn)),heath*.94);
		ROUGHNESS = mix(ROUGHNESS,.89,heath);
	}
	// Dark ribs cut across sediment beds on the broad, high backdrop.
	if (marks && wpos.x < -135.0 && wpos.x > -221.0 && wpos.z < -116.0 && wpos.y > -23.0) {
		float region = 1.0-smoothstep(-155.0,-135.0,wpos.x);
		float north = 1.0-smoothstep(-154.0,-139.0,wpos.z);
		float west = (1.0-smoothstep(-215.0,-203.0,wpos.x)) * smoothstep(-147.0,-128.0,wpos.z);
		float face = smoothstep(0.20,0.67,steep) * max(north,west) * region;
		if (face > 0.01) {
			vec2 p = wpos.xz;
			float runoff = vn(p * vec2(0.23,0.106) + vec2(wpos.y*0.053,-wpos.y*0.036));
			float ribs = vn(vec2((p.x+p.y*0.31)*0.39,wpos.y*0.13 + runoff*1.7));
			float fines = vn(vec2(side.x*1.68,wpos.y*1.27));
			float strataTone = mix(1.14,0.73,smoothstep(0.29,0.83,ribs));
			vec3 broken = (r * strataTone + vec3(0.114,0.107,0.092)*runoff) * (0.78 + 0.42*fines);
			ALBEDO = mix(ALBEDO,broken,face*0.82);
			float small_rib = vn(vec2((p.x+p.y*0.31)*0.39+0.13,wpos.y*0.13+runoff*1.7))-ribs;
			vec3 groove = vec3(small_rib*0.37,0.0,-small_rib*0.24);
			groove -= wnorm * dot(wnorm,groove);
			NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(groove*face,0.0)).xyz);
		}
	}
	// In the bog, rock grit packs into a dry trail and wet silty moss sits beside it.
	// Branch out early for all other regions and for materials without landscape marks.
	if (marks && wpos.x > -215.0 && wpos.x < -147.0 && wpos.z > -172.0 && wpos.z < -104.0) {
		vec2 p = wpos.xz;
		float area = smoothstep(-215.0, -195.0, p.x) * (1.0 - smoothstep(-164.0, -147.0, p.x));
		area *= smoothstep(-172.0, -145.0, p.y) * (1.0 - smoothstep(-118.0, -104.0, p.y));
		float floor_band = 1.0 - smoothstep(-26.0, -19.0, wpos.y);
		float track = min(local_track(p, vec2(-176.0, -127.0), vec2(-178.7, -131.0)),
			local_track(p, vec2(-178.7, -131.0), vec2(-181.0, -135.65)));
		float shoulder = vn(p * 0.66 + 2.8);
		float gritfield = vn(p * 5.0);
		float chip = smoothstep(0.66, 0.88, gritfield);
		float dirt = (1.0 - smoothstep(1.12, 2.52, track + (shoulder - 0.5) * 0.8))
			* smoothstep(-136.1, -135.3, p.y) * (1.0 - smoothstep(-127.2, -125.6, p.y));
		float cliff = smoothstep(0.28, 0.65, steep);
		float damp = smoothstep(0.36, 0.73, shoulder) * (1.0 - dirt);
		// Keep the dry route legible. Peat and wet sheen occupy low ground
		// beside it, not arbitrary dark patches painted across the path.
		float bank_wet = smoothstep(-.09,.27,(shoulder-.5)*.52+(-wpos.y-29.1)*.34)
			* (1.0-dirt) * (1.0-cliff);
		damp = mix(damp,bank_wet,climate_detail*zone.g*.69);
		vec3 gravel = mix(vec3(0.24, 0.22, 0.178), vec3(0.43, 0.405, 0.34), vn(p * 1.14));
		gravel = mix(gravel, vec3(0.53, 0.50, 0.43), chip * 0.52);
		vec3 sponge = mix(vec3(0.19, 0.21, 0.125), vec3(0.35, 0.42, 0.213), shoulder);
		sponge = mix(sponge, vec3(0.18, 0.191, 0.153), damp * 0.4);
		sponge *= (0.83 + 0.33 * gritfield) * (1.0 - damp * climate_detail * zone.g * .25);
		float cover = area * floor_band * mix(0.88, 1.0, dirt) * (1.0 - cliff);
		ALBEDO = mix(ALBEDO, mix(sponge, gravel, dirt), cover);
		float strata = band*.66+grit*.34;
		float seams = seam;
		vec3 slate = r * mix(vec3(0.78, 0.90, 0.96), vec3(1.10, 1.07, 0.96), strata);
		slate *= 1.0 - seams * 0.3;
		ALBEDO = mix(ALBEDO, slate, area * cliff * 0.75);
		vec2 grad = vec2(vn(p * 5.0 + vec2(0.17, 0.0)), vn(p * 5.0 + vec2(0.0, 0.17))) - gritfield;
		vec3 ground_lit = vec3(grad.x, 0.0, grad.y) * mix(0.43, 0.70, dirt) * cover;
		vec3 cliff_lit = micro_slope * seams * area * cliff * 0.44;
		vec3 local_slope = ground_lit + cliff_lit;
		local_slope -= wnorm * dot(wnorm, local_slope);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(local_slope, 0.0)).xyz);
		ROUGHNESS = mix(ROUGHNESS, mix(0.90, 0.54, damp * 0.89), cover);
		SPECULAR = mix(SPECULAR, mix(0.21, 0.39, damp), cover);
		RIM *= 1.0 - cover;
	}

	// Continue the two local paver drifts over the existing ground surface.
	// No snow decal, shadow caster, mesh, collision or extra texture sample.
	if (marks && wpos.y > 146.2 && wpos.y < 151.5 &&
			ground.x > -89.5 && ground.x < -70.5 && ground.y > -776.0 && ground.y < -762.1) {
		vec2 axis=vec2(.9985,.055);
		vec2 v=ground-vec2(-81.4,-764.82);
		vec2 q=vec2(dot(v,axis),dot(v,vec2(-axis.y,axis.x)));
		float drift_edge=1.0-smoothstep(0.28,1.0,length(q/vec2(4.65,1.73))+
			(vn(ground*2.35)-.5)*.33+(vn(ground*5.8)-.5)*.17);
		float drape=smoothstep(-.38,.23,q.y)*(1.0-smoothstep(.96,1.70,q.y));
		float body = drift_edge*drape*smoothstep(.43,.83,wnorm.y);
		float pockets = smoothstep(.33,.74,.59*vn(ground*3.8)+.41*vn(ground*8.1));
		float mix_in = clamp(body*(.43+.51*pockets),0.0,.76);
		vec3 powder_edge = mix(vec3(.61,.63,.67),vec3(.78,.79,.81),vn(ground*1.28));
		ALBEDO=mix(ALBEDO,powder_edge,mix_in);
		ROUGHNESS=mix(ROUGHNESS,.96,mix_in);
	}

	// High Lake: a snow-covered alpine basin is not a uniformly white
	// painted surface. Snow settles into lee pockets and the rocky toe
	// exposes mineral deposits and meltwater streaks. Scope to the raised
	// ravine only; preserve existing route paint, other biomes and geometry.
	if (marks && wpos.x > -147.0 && wpos.x < 125.0 && wpos.z > -878.0 && wpos.z < -750.0 && wpos.y > 150.0) {
		float lake_local = smoothstep(-147.0,-130.0,wpos.x)*(1.0-smoothstep(110.,125.,wpos.x))
			*smoothstep(-878.,-866.,wpos.z)*(1.0-smoothstep(-763.,-750.,wpos.z));
		float route_clear = 1.0-smoothstep(.13,.58,worn);
		vec2 qlake=(ground-vec2(16.,-812.))/vec2(76.,47.);
		float theta=atan(qlake.y,qlake.x);
		float contour=1.0+.081*sin(theta*3.0+.58)+.065*cos(theta*5.0-1.6)+.040*sin(theta*9.0);
		float radius=length(qlake)/contour;
		float lee_fold=vn(dr*vec2(.13,.37)+vec2(5.7,8.6));
		float granular=vn(dr*vec2(.61,1.17)+bank_noise*.7);
		float break_up=.6*lee_fold+.4*granular;
		float skim=1.0-smoothstep(.38,.72,face_up+lee_fold*.17);
		float frost_bank=lake_local*route_clear*smoothstep(.26,.69,lie);
		// Granular powder retains cool reflections rather than blue paint
		// on every slope. Soft patches stay attached to their lee side.
		float powder_tone=.91+.13*smoothstep(.25,.81,break_up);
		ALBEDO=mix(ALBEDO,ALBEDO*vec3(powder_tone*1.014,powder_tone*1.005,powder_tone*.98),frost_bank*.83);
		float waterline=smoothstep(.956,1.005,radius)*(1.0-smoothstep(1.09,1.17,radius));
		waterline*=smoothstep(152.0,152.30,wpos.y)*(1.0-smoothstep(154.2,156.8,wpos.y));
		float ashfree=1.0-smoothstep(.06,.36,burnt);
		float wind_scour=frost_bank*skim*smoothstep(.61,.82,break_up)*.68;
		float thaw_bank=waterline*lake_local*route_clear*ashfree*smoothstep(.30,.64,break_up);
		float mineral_cover=clamp(max(wind_scour,thaw_bank),0.,.72);
		if (mineral_cover>.006) {
			vec2 pebble_uv=dr*vec2(.43,.61)+vec2(lee_fold*.25,granular*.29);
			vec3 sediment=textureGrad(frost_tread_color,pebble_uv,dFdx(pebble_uv),dFdy(pebble_uv)).rgb;
			float saturated=waterline*(1.0-smoothstep(152.45,154.05,wpos.y));
			vec3 soil=sediment*mix(vec3(1.05,1.02,.94),vec3(.72,.79,.81),saturated);
			float gravel=skim*smoothstep(.43,.78,granular);
			vec3 stone=textureGrad(regional_rock_color,uvz,zx,zy).rgb*vec3(.85,.89,.91);
			ALBEDO=mix(ALBEDO,mix(soil,stone,gravel),mineral_cover);
			ROUGHNESS=mix(ROUGHNESS,mix(.91,.60,saturated),mineral_cover*.89);
			SPECULAR=mix(SPECULAR,mix(.25,.36,saturated),mineral_cover*.82);
			fresh_cover*=1.0-mineral_cover;
			float near_pixels=1.0-smoothstep(.11,.54,meters_per_pixel);
			if (near_pixels>.02) {
				vec2 bump=textureGrad(frost_tread_normal,pebble_uv,dFdx(pebble_uv),dFdy(pebble_uv)).rg*2.0-1.0;
				vec3 terrain_bump=vec3(.79*bump.x-.61*bump.y,0.,.61*bump.x+.79*bump.y);
				terrain_bump-=wnorm*dot(wnorm,terrain_bump);
				NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(terrain_bump,0.)).xyz*near_pixels*mineral_cover*.65);
			}
		}
	}

	// Brassworks mountain wall: world-aligned scanned mineral instead of
	// warped heightfield paint. Keep the walking deck, trails and lake out.
	if (marks && brassworks_basalt_gain > .001 && wpos.x > -200. && wpos.x < -141.
			&& wpos.z > -923. && wpos.z < -857. && wpos.y > 170.5) {
		vec2 rel=ground-vec2(-205.,-905.);
		vec2 axis=normalize(vec2(205.,-20.));
		float along=dot(rel,axis), across=dot(rel,vec2(axis.y,-axis.x));
		float bounded=smoothstep(-46.,-40.,across)*(1.-smoothstep(-9.,-4.,across))
			*smoothstep(17.,24.,along)*(1.-smoothstep(53.,61.,along));
		float wall=brassworks_basalt_gain*bounded*smoothstep(170.5,174.5,wpos.y)
			*smoothstep(.24,.68,steep)*(1.-smoothstep(.09,.45,worn));
		if (wall>.005) {
			vec3 face=normalize(cross(dFdx(wpos),dFdy(wpos)));
			if (dot(face,wnorm)<0.) face=-face;
			vec3 rock_n=normalize(mix(wnorm,face,.48));
			float blend=pow(abs(rock_n.x),3.)/max(pow(abs(rock_n.x),3.)+pow(abs(rock_n.z),3.),.0001);
			float bands=vn(vec2(wpos.y*.29+along*.047,across*.17));
			float broad=vn(vec2(along*.18,across*.13+wpos.y*.08));
			vec2 xwall=vec2(wpos.z,wpos.y+wpos.z*.075)*.28;
			vec2 zwall=vec2(wpos.x,wpos.y-wpos.x*.063)*.28;
			vec3 a=textureGrad(regional_rock_color,xwall,dFdx(xwall),dFdy(xwall)).rgb;
			vec3 b=textureGrad(regional_rock_color,zwall,dFdx(zwall),dFdy(zwall)).rgb;
			vec3 mineral=mix(b,a,blend);
			vec2 xwide=xwall*.53+vec2(.13,.41), zwide=zwall*.53+vec2(.47,.09);
			vec3 seam_tex=mix(textureGrad(regional_rock_color,zwide,dFdx(zwide),dFdy(zwide)).rgb,
				textureGrad(regional_rock_color,xwide,dFdx(xwide),dFdy(xwide)).rgb,blend);
			mineral=mix(mineral,seam_tex,smoothstep(.28,.75,broad)*.52);
			float strat=wpos.y*.21+across*.043+along*.028+bands*.25;
			float seam=(1.-smoothstep(.03,max(.12,fwidth(strat)*1.35),abs(fract(strat)-.23)));
			mineral*=mix(vec3(.65,.59,.55),vec3(1.03,.91,.81),smoothstep(.15,.88,broad))*(1.-seam*.24);
			mineral+=vec3(.037,.021,.011)*smoothstep(.56,.87,bands);
			ALBEDO=mix(ALBEDO,mineral,wall*.93);
			ROUGHNESS=mix(ROUGHNESS,.94,wall);
			SPECULAR=mix(SPECULAR,.19,wall);
			fresh_cover*=1.-wall;
			vec3 n=rock_n;
			float close=1.-smoothstep(.16,.80,meters_per_pixel);
			if(close>.012) {
				vec2 nx=textureGrad(regional_rock_relief,xwall,dFdx(xwall),dFdy(xwall)).rg*2.-1.;
				vec2 nz=textureGrad(regional_rock_relief,zwall,dFdx(zwall),dFdy(zwall)).rg*2.-1.;
				vec3 slopes=mix(vec3(nz.x,nz.y,0.),vec3(0.,nx.y,nx.x),blend);
				slopes-=rock_n*dot(slopes,rock_n);
				n=normalize(rock_n+slopes*close*.69);
			}
			vec3 local_n=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
			if(dot(local_n,NORMAL)<0.) local_n=-local_n;
			NORMAL=normalize(mix(NORMAL,local_n,wall*.91));
		}
	}

	// The new east-cliff skin and the original surroundings share this
	// geographically bounded scan finish. Sample the actual wall planes
	// in world metres; never smear the town's XZ snow paint along a face.
	if (summit_bounded>.005) {
		vec3 face=normalize(cross(dFdx(wpos),dFdy(wpos)));
		if(dot(face,wnorm)<0.) face=-face;
		vec3 rock_n=normalize(mix(wnorm,face,.38));
		vec3 weights=pow(abs(rock_n),vec3(3.0));
		weights/=max(.001,dot(weights,vec3(1.0)));
		vec2 ux=vec2(wpos.z*.94+wpos.y*.34,-wpos.z*.34+wpos.y*.94)*.47;
		vec2 uz=vec2(wpos.x*.92-wpos.y*.39,wpos.x*.39+wpos.y*.92)*.47;
		vec2 uy=vec2(wpos.x,wpos.z)*.47;
		vec3 mineral=textureGrad(regional_rock_color,ux,dFdx(ux),dFdy(ux)).rgb*weights.x
			+textureGrad(regional_rock_color,uy,dFdx(uy),dFdy(uy)).rgb*weights.y
			+textureGrad(regional_rock_color,uz,dFdx(uz),dFdy(uz)).rgb*weights.z;
		float bedding=vn(vec2(wpos.z*.24,wpos.y*.23+.07*wpos.z));
		float grit=vn(vec2(wpos.z*.73,wpos.y*.82));
		if(!handheld_materials) {
			vec2 broad_x=vec2(wpos.z*.91-wpos.y*.42,wpos.z*.42+wpos.y*.91)*.26+vec2(.27,.62);
			vec2 broad_z=vec2(wpos.x*.89+wpos.y*.45,-wpos.x*.45+wpos.y*.89)*.26+vec2(.46,.13);
			vec3 alternate=textureGrad(regional_rock_color,broad_x,dFdx(broad_x),dFdy(broad_x)).rgb*weights.x
				+textureGrad(regional_rock_color,uy*.55,dFdx(uy)*.55,dFdy(uy)*.55).rgb*weights.y
				+textureGrad(regional_rock_color,broad_z,dFdx(broad_z),dFdy(broad_z)).rgb*weights.z;
			mineral=mix(mineral,alternate,smoothstep(.2,.8,bedding)*.62);
		}
		mineral*=vec3(.91,.97,1.05)*mix(.72,1.19,smoothstep(.18,.84,bedding*.75+grit*.25));
		float physically_up=min(rock_n.y,face.y+.09);
		float cap=smoothstep(.54,.82,physically_up+(bedding-.5)*.12);
		// The high rim catches wind-packed powder, but the steep cut
		// remains bare. Keep a few connected snowy crest lengths.
		float rim=smoothstep(32.5,35.1,wpos.y)*smoothstep(.21,.55,physically_up)
			*smoothstep(.28,.67,bedding+.12);
		cap=max(cap,rim);
		vec3 snow_scan=textureGrad(tarn_snow_color,uy*1.2,dFdx(uy)*1.2,dFdy(uy)*1.2).rgb;
		ALBEDO=mix(ALBEDO,mix(mineral,snow_scan*vec3(.91,.95,1.0),cap),summit_bounded*.95);
		ROUGHNESS=mix(ROUGHNESS,mix(.86,.95,cap),summit_bounded*.9);
		SPECULAR=mix(SPECULAR,.21,summit_bounded);
		fresh_cover=mix(fresh_cover,cap,summit_bounded);
		float close=1.0-smoothstep(.13,.53,meters_per_pixel);
		if(close>.014) {
			vec2 a=textureGrad(regional_rock_relief,ux,dFdx(ux),dFdy(ux)).rg*2.0-1.0;
			vec2 b=textureGrad(regional_rock_relief,uy,dFdx(uy),dFdy(uy)).rg*2.0-1.0;
			vec2 c=textureGrad(regional_rock_relief,uz,dFdx(uz),dFdy(uz)).rg*2.0-1.0;
			vec3 detail=vec3(0.,a.y,a.x)*weights.x+vec3(b.x,0.,b.y)*weights.y+vec3(c.x,c.y,0.)*weights.z;
			detail-=rock_n*dot(rock_n,detail);
			vec3 fine=normalize(rock_n+detail*.76*close*(1.0-cap));
			vec3 local_n=normalize((VIEW_MATRIX*vec4(fine,0.)).xyz);
			if(dot(local_n,NORMAL)<0.)local_n=-local_n;
			NORMAL=normalize(mix(NORMAL,local_n,summit_bounded*.9));
		}
	}

	// Surface-only highlight: exposed earth, thaw, ash and distant slopes
	// do not get glitter. The same pattern is used on authored paver margins.
	if (marks) {
		float powder_glint = smoothstep(.36,.79,fresh_cover) * smoothstep(.46,.80,face_up)
			* (1.0-smoothstep(.03,.19,heat)) * (1.0-moss) * smoothstep(-12.0,-4.0,wpos.y);
		vec2 crystal = snow_facet_glints(ground,CAMERA_POSITION_WORLD-wpos,meters_per_pixel,powder_glint,snow_glint_gain);
		ALBEDO *= mix(vec3(1.0),vec3(.64,.75,.89),crystal.y*.59);
		EMISSION += vec3(.90,.97,1.0) * crystal.x * 1.22;
	}

	// Sample the visible cloud layer along the sun ray. Soft edges and a
	// retained ambient floor keep shadows readable without dirtying snow.
	float sun_cloud = smoothstep(.17,.49,alpine_cloud_sun_weather.y) *
		(1.0-smoothstep(.60,.94,alpine_cloud_sun_weather.w));
	if (marks && sun_cloud > .002) {
		vec2 cloud_at = alpine_cloud_coord(wpos,alpine_cloud_sun_weather.xyz,TIME);
		float cloud_edge = alpine_cloud_cutoff(alpine_cloud_sun_weather.w);
		float shade_cloud = smoothstep(cloud_edge-.042,cloud_edge+.104,alpine_billows(cloud_at));
		float cloud_mask = shade_cloud*sun_cloud*smoothstep(-52.0,-22.0,wpos.y);
		ALBEDO *= mix(vec3(1.0),vec3(.76,.82,.92),cloud_mask);
		EMISSION *= 1.0-cloud_mask*.65;
	}

	RIM_TINT = 0.23;
}
"""
		sh.code = base_code.replace("ROCK_WEATHERING_INCLUDE",Mats.WEATHERED_ROCK.code).replace("SNOW_FACET_INCLUDE",preload("res://shaders/snow_facet_glints.gdshaderinc").code).replace("FROST_TREAD_INCLUDE",preload("res://shaders/frostbite_stony_tread.gdshaderinc").code).replace("ALPINE_CLOUD_INCLUDE",preload("res://shaders/alpine_cloud_field.gdshaderinc").code)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("handheld_materials", Mats.handheld_materials_enabled())
		var pr := Mats.painted("rock"); var ps := Mats.painted("snow")
		if pr and ps:
			_mat.set_shader_parameter("rock_tex", pr)
			_mat.set_shader_parameter("snow_tex", ps)
			_mat.set_shader_parameter("painted", true)
			var rn := Mats.painted("rock_n")
			var sn := Mats.painted("snow_n")
			if rn:
				_mat.set_shader_parameter("rock_normal", rn)
				_mat.set_shader_parameter("has_rock_normal", true)
			if sn:
				_mat.set_shader_parameter("snow_normal", sn)
				_mat.set_shader_parameter("has_snow_normal", true)
	return _mat
