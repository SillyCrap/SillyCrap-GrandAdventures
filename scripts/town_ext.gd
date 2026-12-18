extends Node3D
class_name TownExt
## The town beyond the plaza (after the reference photos):
##  - the lower street: a long flagstone street through the plaza's south wall, lined with two-storey wooden
##    shophouses with balconies and lanterns, ending at a stone lookout over the valley;
##  - the valley city: hundreds of tiled roofs stepping down into the valley and up the slopes, with a great
##    pagoda rising in the middle (one MultiMesh, so it's cheap);
##  - cliff temples: orange-roofed pavilions perched on stilts along the canyon tops and the summit walls.

const STREET_Z0 := 16.0
const STREET_Z1 := 58.0
const STREET_X := 8.0
# Three lived-in terraces sit beside the original town floor. The wide
# through-route remains at the delivery and quest actors' original height.
const LOWER_LANE := [
	Vector3(0,0,17.9), Vector3(0.25,0,21.5), Vector3(0.50,0,26.3),
	Vector3(-1.60,0,32.9), Vector3(-1.68,0,38.7), Vector3(-0.2,0,44.0),
	Vector3(1.65,0,49.0), Vector3(1.44,0,54.0), Vector3(0.2,0,59.3),
]
const TERRACE_ROUTES := [
	[Vector3(-5.0,0,33.8), Vector3(-6.3,0,33.9), Vector3(-8.30,0.88,32.4), Vector3(-9.70,0.84,32.0)],
	[Vector3(-5.1,0,40.75), Vector3(-6.4,0,41.40), Vector3(-8.42,1.79,43.7), Vector3(-9.78,1.74,43.46)],
	[Vector3(5.05,0,34.7), Vector3(6.17,0,35.55), Vector3(7.26,0.46,36.35), Vector3(8.43,1.91,40.14), Vector3(9.15,1.88,40.90), Vector3(10.18,1.86,41.05)],
]
const SHELF_BOUNDS := [
	[Vector3(-15.90,0.84,24.80), Vector3(-8.79,0.84,34.65)],
	[Vector3(-16.05,1.74,36.4), Vector3(-8.91,1.74,45.0)],
	[Vector3(8.91,1.86,32.7), Vector3(16.60,1.86,43.75)],
]
var level
var shophouses: Array = []
var pavilions: Array = []
var skyline: MultiMeshInstance3D
var paths: Array = []               # [points] of each mountain-side path
var sky: SkyLife                   # far penguin flocks and sky lanterns
var dolphins: SkyDolphins          # the great sky dolphins
var clouds: SkyClouds              # cartoon clouds and high wisps
var drifts: Array = []             # snowbanks you can hop over
var pond: Node3D                    # the frozen pond by the lookout
var snowman: Snowman                # the rat kids' snowman
var pots: Array = []                # smashable pots and vases
var statues: Array = []
var perch_gold: Node3D              # the reward at the top of the terrace path


func build(level_) -> TownExt:
	level = level_
	name = "TownExt"
	_street()
	_skyline()
	_cliff_temples()
	_mountain_paths()
	_land()
	sky = SkyLife.new().build()
	add_child(sky)
	dolphins = SkyDolphins.new().build()
	add_child(dolphins)
	clouds = SkyClouds.new().build()
	add_child(clouds)
	return self


# ------------------------------------------------------------------ the lower street

func _street() -> void:
	level.ground(Vector3(-STREET_X, 0, STREET_Z0), Vector3(STREET_X, 0, STREET_Z1 + 4.0))
	# The original continuous floor stays under the curved stone lane.
	level.snow_ground.walkway(LOWER_LANE, 4.7)
	level.ground(Vector3(-14, 0, STREET_Z0), Vector3(-STREET_X, 0, STREET_Z1 + 4.0))
	level.ground(Vector3(STREET_X, 0, STREET_Z0), Vector3(14, 0, STREET_Z1 + 4.0))
	_lane_paving()
	_masonry_benches()
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	# Each facade follows its particular corner of the lane, not a grid.
	for e in [
			[Vector3(-11.8,0.0,20.43), 1.82, 4.35],
			[Vector3(-13.02,0.84,28.56), 1.47, 5.75],
			[Vector3(-13.17,1.74,39.33), 1.25, 5.50],
			[Vector3(-12.2,0.0,48.22), 1.93, 4.40],
			[Vector3(-10.9,0.0,55.05), 1.60, 4.53],
			[Vector3(11.25,0.0,21.95), -1.26, 4.92],
			[Vector3(11.95,0.0,28.53), -1.75, 5.38],
			[Vector3(13.51,1.86,36.63), -1.71, 5.64],
			[Vector3(11.83,0.0,45.03), -1.39, 4.72],
			[Vector3(11.73,0.0,53.88), -1.92, 4.85],
		]:
		shophouses.append(_shophouse(e[0],e[1],e[2],rng))
	for z in [23.1, 31.3, 39.0, 47.1, 55.1]:
		var at_z: float = z
		var centre := _lane_x(at_z)
		for side in [-1.0, 1.0]:
			var actual_z: float = at_z + side * (0.37 + sin(at_z * 0.5) * 0.66)
			_lamp_post(Vector3(centre + side * (3.3 + 0.32*sin(actual_z*0.57)), 0, actual_z))
	# a little gateway where the street leaves the plaza
	var gate := Architecture.paifang(9.0, 4.8)
	gate.position = Vector3(0, 0, STREET_Z0 + 1.5)
	add_child(gate)
	_lookout()


static func _lane_x(z: float) -> float:
	for i in LOWER_LANE.size()-1:
		var a:Vector3 = LOWER_LANE[i]
		var b:Vector3 = LOWER_LANE[i+1]
		if z <= b.z:
			return lerpf(a.x,b.x,clampf((z-a.z)/(b.z-a.z),0,1))
	return LOWER_LANE[-1].x


# Preserve the walkable town floor underneath, making the swept stone
# follow the skewed gathering places and subtly widen toward the lookout.
func _lane_paving() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LOWER_LANE.size():
		var p:Vector3 = LOWER_LANE[i]
		var width := 1.70 + .23*sin(i*.94)
		var crown := .28
		if i == 0 or i == LOWER_LANE.size()-1:
			width = 1.25
			crown = .018
		for pair in [Vector2(-width-.74,0.005),Vector2(-width,crown),Vector2(width,crown),Vector2(width+.74,0.005)]:
			st.add_vertex(p + Vector3(pair.x,pair.y,0))
	for i in LOWER_LANE.size()-1:
		for k in 3:
			var j := i*4+k
			st.add_index(j);st.add_index(j+1);st.add_index(j+4)
			st.add_index(j+1);st.add_index(j+5);st.add_index(j+4)
	st.generate_normals()
	var surface := st.commit()
	var base := StaticBody3D.new()
	base.name = "LowerTownContourLane"
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface
	mesh.material_override = Mats.stone()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(mesh)
	var collider:=CollisionShape3D.new()
	var shape:=surface.create_trimesh_shape()
	shape.backface_collision=true
	collider.shape=shape
	base.add_child(collider)
	add_child(base)


func _masonry_benches() -> void:
	var wood := Mats.dark_wood()
	for i in SHELF_BOUNDS.size():
		var a:Vector3 = SHELF_BOUNDS[i][0]
		var b:Vector3 = SHELF_BOUNDS[i][1]
		var c := (a+b)*.5
		var w := b.x-a.x
		var d := b.z-a.z
		var side := -1.0 if c.x < 0 else 1.0
		var ledge := StaticBody3D.new()
		ledge.name = "ShophouseStoneBench%d" % i
		ledge.position = c
		var size := Vector3(w,c.y+0.9,d)
		var stone := Mats.stone()
		Architecture._box(ledge,size,Vector3(0,-size.y*.5,0),stone)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new();shape.size=size
		collider.shape=shape;collider.position.y=-size.y*.5
		ledge.add_child(collider)
		# Foundation shoulders and capped seams make the shelves read as built
		# out of the natural grade rather than as hovering rectangles.
		for z in [-d*.37,-d*.10,d*.28]:
			Architecture._box(ledge,Vector3(.55,c.y+.30,.82),
				Vector3(-side*(w*.5+.15),-c.y*.5-.15,z),stone)
		Architecture._box(ledge,Vector3(.24,.23,d+.16),
			Vector3(-side*w*.50,-0.16,0),stone)
		# A handrail on the exposed long edge, leaving the stair mouth open.
		var landing:Vector3=TERRACE_ROUTES[i][-1]
		var edge := -side*(w*.5-.12)
		for z in range(-floori(d*0.5),floori(d*0.5)+1):
			if absf(c.z+z-landing.z)<2.25:
				continue
			Architecture._box(ledge,Vector3(.13,.84,.13),Vector3(edge,.42,z),wood)
			if absf(c.z+z+0.5-landing.z)>2.7 and z<floori(d*.5):
				Architecture._box(ledge,Vector3(.10,.12,1.08),Vector3(edge,.75,z+.5),wood)
		add_child(ledge)
		_bench_ramp(TERRACE_ROUTES[i],i)


# Use one continuous collision surface through each bend, not separate
# oriented boxes that can catch a pet's feet where ramp sections overlap.
func _bench_ramp(points: Array,index: int) -> void:
	paths.append(points)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := PackedVector3Array()
	for i in points.size():
		var p:Vector3=points[i]
		var a:Vector3=points[maxi(0,i-1)]
		var b:Vector3=points[mini(points.size()-1,i+1)]
		var tangent:Vector3=(b-a).slide(Vector3.UP).normalized()
		var side := tangent.cross(Vector3.UP) * 1.25
		vertices.append(p-side)
		vertices.append(p+side)
	for i in vertices.size():
		st.add_vertex(vertices[i])
	for i in points.size()-1:
		var j := i*2
		st.add_index(j);st.add_index(j+2);st.add_index(j+1)
		st.add_index(j+1);st.add_index(j+2);st.add_index(j+3)
	st.generate_normals()
	var surface := st.commit()
	var ramp := StaticBody3D.new()
	ramp.name="MarketContourRamp%d"%index
	var mi:=MeshInstance3D.new()
	mi.mesh=surface
	mi.material_override=Mats.stone()
	mi.position.y=.024
	ramp.add_child(mi)
	var collider:=CollisionShape3D.new()
	var shape:=surface.create_trimesh_shape()
	shape.backface_collision=true
	collider.shape=shape
	ramp.add_child(collider)
	add_child(ramp)


## A two-storey wooden shophouse facing the street: the house, a balcony with a railing across the upper
## floor, red lanterns under the eaves, and an awning-shaded shop front.
func _shophouse(at: Vector3, yaw: float, w: float, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = at; root.rotation.y = yaw
	# The plaza already uses axially simplified straight-taper posts on Android.
	# Keep the same stone drums, full round edge, paint and shadows here too.
	var house := Architecture.house(w, 4.5, 2, "grey" if rng.randf() < 0.75 else "red", true, false, OS.has_feature("android"))
	root.add_child(house)
	var wood := Mats.dark_wood()
	Architecture._box(root, Vector3(w * 0.86, 0.18, 1.0), Vector3(0, 3.35, 2.55), wood)            # balcony floor
	Architecture._box(root, Vector3(w * 0.86, 0.08, 0.08), Vector3(0, 4.25, 3.0), Mats.lacquer())   # rail
	for k in int(w * 1.6):
		var x := -w * 0.43 + k * (w * 0.86) / maxf(1.0, int(w * 1.6) - 1)
		Architecture._box(root, Vector3(0.05, 0.85, 0.05), Vector3(x, 3.85, 3.0), wood)            # balusters
	Architecture._box(root, Vector3(w * 0.7, 0.08, 1.1), Vector3(0, 2.6, 2.75), Mats.lacquer())     # shop awning
	for sx in [-w * 0.32, w * 0.32]:
		add_child.call_deferred(HangingLantern.new().build(root.transform * Vector3(sx, 3.2, 3.1), 0.35))
	add_child(root)
	return root


func _lamp_post(at: Vector3) -> void:
	var b := StaticBody3D.new(); b.position = at
	var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.07; pm.bottom_radius = 0.1; pm.height = 3.2
	pm.material = Mats.dark_wood(); post.mesh = pm; post.position.y = 1.6; b.add_child(post)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.12; sh.height = 3.2
	cs.shape = sh; cs.position.y = 1.6; b.add_child(cs)
	var lamp := MeshInstance3D.new(); var lm := SphereMesh.new(); lm.radius = 0.28; lm.height = 0.5
	lm.material = Mats.lantern_paper(); lamp.mesh = lm; lamp.position.y = 3.25; b.add_child(lamp)
	var lt := OmniLight3D.new(); lt.light_color = Color(1, 0.55, 0.3); lt.light_energy = 0.7; lt.omni_range = 5.0
	lt.position.y = 3.2; b.add_child(lt)
	add_child(b)


## The end of the street: a stone terrace with a balustrade, looking out over the valley city.
func _lookout() -> void:
	var z := STREET_Z1 + 3.6
	var b := StaticBody3D.new(); b.position = Vector3(0, 0, z)
	Architecture._box(b, Vector3(STREET_X * 2.0 + 12.0, 1.0, 0.4), Vector3(0, 0.5, 0), Mats.stone())
	for k in 14:
		Architecture._box(b, Vector3(0.3, 1.2, 0.3), Vector3(-13.0 + k * 2.0, 0.6, 0), Mats.stone())
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(STREET_X * 2.0 + 12.0, 4.0, 0.6)
	cs.shape = sh; cs.position.y = 2.0; b.add_child(cs)                        # (nobody falls off the end)
	add_child(b)


# ------------------------------------------------------------------ the valley city

## One little house for the far city: a pale body, a dark tiled roof with snow along the ridge (vertex colours).
static func far_house_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := Color(0.55, 0.36, 0.22); var tile := Color(0.22, 0.24, 0.3); var snow := Color(0.92, 0.94, 1.0)
	var box := [Vector3(-0.5, 0, -0.4), Vector3(0.5, 0.7, 0.4)]
	_cube(st, box[0], box[1], wall)
	# a hipped roof: four sloping faces from the eaves (overhanging) up to a short ridge
	var e := [Vector3(-0.68, 0.7, -0.55), Vector3(0.68, 0.7, -0.55), Vector3(0.68, 0.7, 0.55), Vector3(-0.68, 0.7, 0.55)]
	var r0 := Vector3(-0.3, 1.15, 0); var r1 := Vector3(0.3, 1.15, 0)
	_tri(st, e[0], r0, r1, tile); _tri(st, e[0], r1, e[1], tile)
	_tri(st, e[2], r1, r0, snow); _tri(st, e[2], r0, e[3], tile)
	_tri(st, e[1], r1, e[2], tile); _tri(st, e[3], r0, e[0], tile)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for v in [a, b, c]:
		st.set_color(col); st.add_vertex(v)


static func _cube(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z),
		Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	for f in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2]]:
		_tri(st, p[f[0]], p[f[1]], p[f[2]], col); _tri(st, p[f[0]], p[f[2]], p[f[3]], col)


func _skyline() -> void:
	# TownExt's little colored houses are just a distant lookout backdrop.
	# The old side-slope scatter put them over the walkable Jade Valley pass,
	# on guessed elevations rather than real ground. Playable towns build
	# separately; all of these proxies belong beyond the terrain's south edge.
	const FAR_FLOOR := -36.5 # backdrop snow plane in MountainLevel._far_mountains()
	const FIRST_ROW := Terrain.Z1 + 33.0
	const HOUSE_COUNT := 260
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = far_house_mesh()
	mm.instance_count = HOUSE_COUNT
	for i in HOUSE_COUNT:
		var z := rng.randf_range(FIRST_ROW, 260.0)
		var x := rng.randf_range(-130.0, 130.0) * (0.35 + (z - STREET_Z1) / 260.0)
		var scale_xz := rng.randf_range(3.7, 6.1)
		var yaw := rng.randf() * TAU
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_xz, scale_xz * rng.randf_range(0.8, 1.3), scale_xz))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, FAR_FLOOR - 0.16, z)))
	skyline = MultiMeshInstance3D.new()
	skyline.name = "FarSouthSkyline"
	skyline.multimesh = mm
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skyline)
	# The backdrop landmarks share the same foundation. Leave the real
	# Jade Valley pagodas and their playable collision entirely unchanged.
	for p in [[Vector3(12, FAR_FLOOR - 0.12, 175), 2.4, 7], [Vector3(-70, FAR_FLOOR - 0.12, 159), 1.4, 5], [Vector3(80, FAR_FLOOR - 0.12, 151), 1.3, 5]]:
		var pg := Architecture.pagoda(6.0, p[2])
		pg.scale = Vector3.ONE * p[1]
		pg.position = p[0]
		for body in pg.find_children("*", "StaticBody3D", true, false):
			body.free()
		add_child(pg)


# ------------------------------------------------------------------ cliff temples

## A pavilion perched on a cliff: a platform on tall wooden stilts, red pillars, a railing, and one or two
## tiers of orange glazed roof.
func _pavilion(at: Vector3, size: float, tiers: int, stilts: float, yaw := 0.0) -> Node3D:
	var root := Node3D.new(); root.position = at; root.rotation.y = yaw
	var wood := Mats.dark_wood()
	Architecture._box(root, Vector3(size + 1.0, 0.3, size + 1.0), Vector3(0, 0.15, 0), wood)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			Architecture._box(root, Vector3(0.22, stilts, 0.22), Vector3(sx * size, -stilts * 0.5, sz * size), wood)
	var y := 0.3
	for t in tiers:
		var s := size * (1.0 - t * 0.25)
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				Architecture._pillar(root, Vector3(sx * s, y, sz * s), 2.2, 0.12)
		y += 2.2
		var r := Architecture.roof(s, s, 0.9, 0.9, 0.6, Mats.roof("gold"))
		r.position.y = y
		root.add_child(r)
		y += 0.6
	Architecture._box(root, Vector3(size + 0.9, 0.08, 0.06), Vector3(0, 1.1, (size + 0.9) * 0.5), Mats.lacquer())
	add_child(root)
	pavilions.append(root)
	return root


func _cliff_temples() -> void:
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	# along the canyon's rims, looking down into it
	_pavilion(Vector3(-5.5, top + 1.5, c0 - 3.0), 3.2, 2, 6.0, PI * 0.5)
	_pavilion(Vector3(6.0, top + 1.0, c0 - 9.0), 2.6, 1, 5.0, -PI * 0.5)
	_pavilion(Vector3(-6.5, top + 0.5, c1 + 4.0), 2.8, 1, 4.0, PI * 0.5)
	_pavilion(Vector3(5.0, top + 2.0, c1 + 1.5), 3.6, 2, 7.0, -PI * 0.5)
	# above the way to the summit, on the walls either side
	_pavilion(Vector3(-15.0, top + 0.5, -140.0), 3.0, 2, 5.0, PI * 0.5)
	_pavilion(Vector3(15.5, top + 0.5, -158.0), 2.6, 1, 4.0, -PI * 0.5)
	_pavilion(Vector3(-14.5, top + 1.0, -172.0), 3.4, 3, 6.0, PI * 0.5)


# ------------------------------------------------------------------ mountain-side paths

## A path of stone steps from point to point (stairs where it climbs, flagstones where it's level), with a
## railing of carved stone "log" posts and rails along the open side. [walkable]: a smooth ramp under the steps
## so the pets can climb it.
func path(points: Array, width := 1.8, open_side := 1.0, walkable := true, finish := &"") -> void:
	paths.append(points)
	var stone := Mats.stone()
	var log_mat := StandardMaterial3D.new(); log_mat.albedo_color = Color(0.74, 0.7, 0.62); log_mat.roughness = 0.95
	for i in points.size() - 1:
		var a: Vector3 = points[i]; var b: Vector3 = points[i + 1]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var run := flat.length()
		if run < 0.05:
			continue
		var dir := flat / run
		var side := dir.cross(Vector3.UP) * open_side                     # the open (railed) side
		var yaw := atan2(dir.x, dir.z)
		var rise := b.y - a.y
		if walkable:                                                     # the ramp you actually walk on
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new(); var sh := BoxShape3D.new()
			var slope_len := sqrt(run * run + rise * rise)
			sh.size = Vector3(width, 0.3, slope_len + 0.2)
			cs.shape = sh
			body.add_child(cs)
			body.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(rise, run)), (a + b) * 0.5 - Vector3(0, 0.15, 0))
			add_child(body)
		# The west lookout uses real timber geometry over the same walkable ramp.
		var kit_drew := false
		if finish == &"cliff_stairs":
			kit_drew = _lookout_stair_finish(a, yaw, run, rise, width)
		elif finish == &"platform_wood":
			kit_drew = _lookout_landing_finish(a, b, yaw, run, width)
		# the steps you see
		var n := maxi(1, int(run / 0.5)) if absf(rise) > 0.1 else maxi(1, int(run / 1.2))
		for k in (0 if kit_drew else n):
			var t0 := float(k) / n; var t1 := float(k + 1) / n
			var p0 := a.lerp(b, t0); var p1 := a.lerp(b, t1)
			var step := MeshInstance3D.new(); var bm := BoxMesh.new()
			bm.size = Vector3(width, 0.22, run / n + 0.04); bm.material = stone
			step.mesh = bm
			step.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3((p0.x + p1.x) * 0.5, maxf(p0.y, p1.y) - 0.11, (p0.z + p1.z) * 0.5))
			add_child(step)
		# the railing: posts every ~1.6 m, two rails between them
		var posts := maxi(1, int(run / 1.6))
		var prev := Vector3.ZERO
		for k in (0 if kit_drew and finish == &"cliff_stairs" else posts + 1):
			var p := a.lerp(b, float(k) / posts) + side * (width * 0.5 - 0.1)
			var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.09; pm.bottom_radius = 0.1; pm.height = 1.1
			pm.material = log_mat; post.mesh = pm; post.position = p + Vector3(0, 0.55, 0)
			add_child(post)
			if k > 0:
				for h in [0.5, 0.95]:
					var rail := MeshInstance3D.new(); var rm := CylinderMesh.new(); rm.top_radius = 0.06; rm.bottom_radius = 0.06
					var d := p - prev; rm.height = d.length(); rm.material = log_mat
					rail.mesh = rm
					rail.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (p + prev) * 0.5 + Vector3(0, h, 0))
					add_child(rail)
			prev = p
		if walkable:                                                     # and the railing stops you falling off
			var rb := StaticBody3D.new()
			var rcs := CollisionShape3D.new(); var rsh := BoxShape3D.new()
			rsh.size = Vector3(0.2, 1.2, maxf(0.3, sqrt(run * run + rise * rise) - 1.6))   # (stops short of the ends: no snagging on the way on or off)
			rcs.shape = rsh; rb.add_child(rcs)
			rb.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(rise, run)), (a + b) * 0.5 + side * (width * 0.5 + 0.15) + Vector3(0, 0.6, 0))   # (just outside the walkable width)
			add_child(rb)


## Fit the banked kit flight to the existing lookout ramp without importing its collision.
## The wood mesh's +X points uphill; deform only its run, leaving the original baked UVs intact.
func _lookout_stair_finish(a: Vector3, yaw: float, run: float, rise: float, width: float) -> bool:
	var art := Kit.place(self, "cliff_stairs", a, yaw - PI * 0.5, 1.2590747)
	if art == null:
		return false
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := instance.get_active_material(0)
	var shell := instance.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = shell[Mesh.ARRAY_TANGENT]
	var y_scale := rise / 0.64
	var z_scale := width / 0.36
	for i in positions.size():
		var v := positions[i]
		# The last quarter of the source mesh is its level rock cap, not more stairs.
		# Keep that cap short enough to end on the turn rather than through its deck.
		var x_scale := run * (0.945 / 0.915 if v.x <= 0.305 else 0.095 / 0.325)
		var local_x := (v.x + 0.61) * x_scale if v.x <= 0.305 else run * 0.945 + (v.x - 0.305) * x_scale
		positions[i] = Vector3(local_x, (v.y - 0.06) * y_scale - 0.04, v.z * z_scale)
		var n := normals[i]
		normals[i] = Vector3(n.x / x_scale, n.y / y_scale, n.z / z_scale).normalized()
		if i * 4 + 3 < tangents.size():
			var t := Vector3(tangents[i * 4] * x_scale, tangents[i * 4 + 1] * y_scale, tangents[i * 4 + 2] * z_scale).normalized()
			tangents[i * 4] = t.x; tangents[i * 4 + 1] = t.y; tangents[i * 4 + 2] = t.z
	shell[Mesh.ARRAY_VERTEX] = positions
	shell[Mesh.ARRAY_NORMAL] = normals
	shell[Mesh.ARRAY_TANGENT] = tangents
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shell)
	instance.mesh = fitted
	instance.set_surface_override_material(0, material)
	return true


func _lookout_landing_finish(a: Vector3, b: Vector3, yaw: float, run: float, width: float) -> bool:
	var art := Kit.place(self, "platform_wood", (a + b) * 0.5 - Vector3.UP * 0.95, yaw, 0.8845613)
	if art == null:
		return false
	# Keep the deck's top near the existing plate; its rail and walk collision are unchanged.
	art.scale = Vector3((width + 0.04) / 0.7751409, 3.45, (run + 0.06) / 0.8845613)
	# This dormant kit model is only used here; bring its fresh orange timber in line
	# with the older stair without adding a material layer or another sampled texture.
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var timber := instance.get_active_material(0) as BaseMaterial3D
	if timber != null:
		timber.albedo_color = Color(0.77, 0.74, 0.70)
	return true


## Stone pillars holding a path up off the ground below.
func _piers(points: Array, below: float) -> void:
	for p in points:
		var h: float = p.y - below
		if h < 0.5:
			continue
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.6, h, 0.6); bm.material = Mats.stone()
		m.mesh = bm; m.position = Vector3(p.x, below + h * 0.5, p.z)
		add_child(m)


func _mountain_paths() -> void:
	var t: float = level.TERRACE_TOP
	# up the terrace's west wall: a switchback of steps to a little lookout perch (a gold nugget for the climb)
	var lane1 := [Vector3(-12.9, t, -28.5), Vector3(-12.9, t + 4.6, -37.0)]
	var lane2 := [Vector3(-10.9, t + 4.6, -38.0), Vector3(-10.9, t + 9.2, -29.6), Vector3(-10.9, t + 9.2, -28.6)]   # (starts clear of the landing's crossing)
	path(lane1, 1.8, 1.0, true, &"cliff_stairs")                                       # (railed on the side over the terrace...)
	path([Vector3(-13.9, t + 4.6, -38.8), Vector3(-9.8, t + 4.6, -38.8)], 3.6, -1.0, true, &"platform_wood")   # the turn: a landing, railed at the back
	path(lane2, 2.2, -1.0)                                      # (...and this one too, once it's above the first)
	path([Vector3(-9.3, t + 4.6, -40.4), Vector3(-9.3, t + 4.6, -37.2)], 0.4, 1.0, false)   # a rail across the landing's open end...
	var stop := StaticBody3D.new(); stop.position = Vector3(-9.0, t + 5.2, -38.8)                    # ...that stops you, just past it
	var scs := CollisionShape3D.new(); var ssh := BoxShape3D.new(); ssh.size = Vector3(0.2, 1.2, 3.6); scs.shape = ssh
	stop.add_child(scs); add_child(stop)
	_piers([lane2[1], lane2[2], lane1[1]], t)
	var perch := _pavilion(Vector3(-11.9, t + 9.2, -27.4), 2.6, 1, 0.0, 0.0)
	var floor_ := StaticBody3D.new(); floor_.position = Vector3(-11.9, t + 9.05, -27.4)
	var fcs := CollisionShape3D.new(); var fsh := BoxShape3D.new(); fsh.size = Vector3(3.8, 0.3, 3.4); fcs.shape = fsh
	floor_.add_child(fcs)
	for wall in [[Vector3(0, 0.75, -1.75), Vector3(3.8, 1.2, 0.2)], [Vector3(1.95, 0.75, 0), Vector3(0.2, 1.2, 3.4)]]:   # railed in
		var wcs := CollisionShape3D.new(); var wsh := BoxShape3D.new(); wsh.size = wall[1]; wcs.shape = wsh; wcs.position = wall[0]
		floor_.add_child(wcs)
	add_child(floor_)
	_piers([Vector3(-11.9, t + 9.0, -27.4)], t)
	perch_gold = GoldNugget.new().build(Vector3(-11.9, t + 9.2, -27.0))
	add_child(perch_gold)
	# scenery: stairways along the canyon tops between the cliff temples, and up the summit walls
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	path([Vector3(-5.5, top + 1.5, c0 - 5.5), Vector3(-8.5, top + 0.3, c0 - 12.0), Vector3(-6.5, top + 0.5, c1 + 6.0)], 1.4, 1.0, false)
	path([Vector3(5.0, top + 2.0, c1 + 4.0), Vector3(8.0, top + 0.3, c0 - 15.0), Vector3(6.0, top + 1.0, c0 - 11.5)], 1.4, -1.0, false)
	path([Vector3(-15.0, top + 0.5, -143.0), Vector3(-14.0, top + 0.3, -160.0), Vector3(-14.5, top + 1.0, -169.0)], 1.4, 1.0, false)


# ------------------------------------------------------------------ the lie of the land

## Not a flat floor: snowbanks heaped against the walls and lamp posts (low enough to hop, high enough to
## matter), boulders, a few pines down the street, and a frozen pond by the lookout.
func _land() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 41
	var snow: Material = level.snow_mat
	var banks := [   # [centre, size (x, height, z), turn]
		[Vector3(-6.6, 0, 22.5), Vector3(1.6, 0.6, 3.2), 0.1], [Vector3(6.7, 0, 27.0), Vector3(1.5, 0.55, 2.8), -0.1],
		[Vector3(-7.36, 0, 38.95), Vector3(0.8, 0.43, 1.35), 0.0], [Vector3(6.6, 0, 46.0), Vector3(1.5, 0.5, 2.0), 0.2],
		[Vector3(-6.4, 0, 53.0), Vector3(1.8, 0.65, 2.6), -0.15], [Vector3(11.0, 0, -12.0), Vector3(2.4, 0.8, 1.4), 0.6],

		[Vector3(9.5, 0, 12.0), Vector3(2.0, 0.6, 1.4), 0.3], [Vector3(-11.5, 0, 55.5), Vector3(2.6, 0.9, 2.0), 0.2],
	]
	for b in banks:
		drifts.append(_mound(b[0], b[1], b[2], snow))
	for at in [Vector3(-12.5, 0, 50.0), Vector3(12.0, 0, 56.5), Vector3(-12.6, 0, 40.0), Vector3(12.5, 0, -6.0)]:
		var r := rng.randf_range(0.6, 1.1)
		_mound(at + Vector3(0, -r * 0.25, 0), Vector3(r, r * 0.8, r * 1.2), rng.randf() * TAU, Mats.stone(), true)
	var pine := StandardMaterial3D.new(); pine.albedo_color = Color(0.13, 0.32, 0.22); pine.roughness = 0.9
	for at in [Vector3(-11.8, 0, 47.0), Vector3(-12.6, 0, 52.5), Vector3(12.2, 0, 49.5), Vector3(11.6, 0, 53.5), Vector3(12.8, 0, 46.0)]:
		add_child(PineTree.new().build(at, rng.randf_range(3.2, 5.0), pine, snow))
	_pond(Vector3(6.0, 0, 50.5), Vector2(2.1, 2.8))
	snowman = Snowman.new().build(Vector3(-5.0, 0, 50.0))
	add_child(snowman)
	_garden()


## A smooth heap (a squashed half-sphere), with a matching solid shape so you can climb it.
func _mound(at: Vector3, size: Vector3, turn: float, mat: Material, whole := false) -> Node3D:
	var b := StaticBody3D.new()
	b.position = at; b.rotation.y = turn
	var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 20; sm.rings = 10
	if not whole:
		sm.is_hemisphere = true; sm.height = 1.0
	var mi := MeshInstance3D.new(); mi.mesh = sm; mi.material_override = mat
	mi.scale = size
	b.add_child(mi)
	var pts := PackedVector3Array()
	for v in sm.get_faces():
		pts.append(v * size)
	var cs := CollisionShape3D.new(); var sh := ConvexPolygonShape3D.new(); sh.points = pts
	cs.shape = sh
	b.add_child(cs)
	add_child(b)
	return b


## A frozen pond: clear ice over dark water, the snow packed flat round it and heaped at the rim.
func _pond(at: Vector3, r: Vector2) -> void:
	pond = Node3D.new(); pond.name = "Pond"; pond.position = at
	var water := MeshInstance3D.new(); var wm := CylinderMesh.new(); wm.top_radius = 1.0; wm.bottom_radius = 1.0; wm.height = 0.02
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.08, 0.16, 0.26)
	wm.material = dark; water.mesh = wm; water.scale = Vector3(r.x, 1, r.y); water.position.y = 0.01
	pond.add_child(water)
	var ice := MeshInstance3D.new(); var im := CylinderMesh.new(); im.top_radius = 1.0; im.bottom_radius = 1.0; im.height = 0.04
	im.material = Mats.ice(); ice.mesh = im; ice.scale = Vector3(r.x, 1, r.y); ice.position.y = 0.05
	pond.add_child(ice)
	add_child(pond)
	var g = level.snow_ground
	if g:                                                                       # no snow on the ice
		for k in 18:
			var a := TAU * k / 18.0
			for f in [0.0, 0.35, 0.7]:
				g.stamp(at + Vector3(cos(a) * r.x * f, 0, sin(a) * r.y * f), maxf(r.x, r.y) * 0.45, 1.0, 0.9)


# ------------------------------------------------------------------ gardens, pots and statues

## Flower pots and porcelain vases by the doors (smash them!), evergreen bushes and winter roses in the
## beds, and stone statues: a pair of guardian cats at the street gate and the town hero in the plaza.
func _garden() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	for z in [19.0, 34.0, 46.0, 56.0]:                                  # pots along the shop fronts
		_pot(Vector3(-7.5, 0, z), "pot", rng.randf_range(0.9, 1.15))
	for z in [19.0, 24.0, 31.0, 44.0, 55.0]:
		_pot(Vector3(7.5, 0, z), "pot", rng.randf_range(0.9, 1.15))
	for at in [Vector3(-9.2, 0, 57.8), Vector3(9.2, 0, 57.8), Vector3(-10.2, 0, 13.2), Vector3(10.4, 0, -10.2), Vector3(-3.4, 0, 19.0), Vector3(3.4, 0, 19.0)]:
		_pot(at, "vase", rng.randf_range(0.9, 1.2))
	for at in [Vector3(-11.0, 0, 9.6), Vector3(10.8, 0, 2.5), Vector3(-10.6, 0, -1.0), Vector3(11.0, 0, 44.0), Vector3(-10.70, 1.74, 44.35)]:
		_pot(at, "pot", rng.randf_range(1.0, 1.3))
	# bushes and rose beds
	for at in [Vector3(-10.5, 0, 58.6), Vector3(10.6, 0, 58.4), Vector3(-7.2, 0, 31.3), Vector3(11.4, 0, 30.0),
			Vector3(-11.3, 0, 21.0), Vector3(11.2, 0, 20.5), Vector3(-11.4, 0, -11.0), Vector3(11.6, 0, 6.5)]:
		_bush(at, rng.randf_range(0.8, 1.3), false, rng)
	for at in [Vector3(-7.3, 0, 21.6), Vector3(7.3, 0, 21.6), Vector3(-4.8, 0, 58.6), Vector3(4.6, 0, 58.6), Vector3(-1.6, 0, -11.4), Vector3(1.6, 0, -11.4)]:
		_bush(at, rng.randf_range(0.7, 0.95), true, rng)
	# statues: guardian cats (Gomez, in stone) at the street gate, and the town hero in the plaza
	_statue("gomez", Vector3(-5.6, 0, 20.5), PI * 0.5, 1.6)              # (just through the gate, facing in)
	_statue("gomez", Vector3(5.6, 0, 20.5), -PI * 0.5, 1.6)
	_statue("belton", Vector3(3.0, 0, -3.0), PI * 0.75, 2.2, "OUR HERO")


func _pot(at: Vector3, kind: String, sc: float) -> void:
	var p := Smashable.new().build(at, kind, sc)
	add_child(p)
	pots.append(p)


## A round evergreen bush with snow on top; rose bushes are darker and dotted with red winter roses.
func _bush(at: Vector3, size: float, roses: bool, rng: RandomNumberGenerator) -> void:
	var b := StaticBody3D.new(); b.position = at
	var leaf := StandardMaterial3D.new(); leaf.albedo_color = Color(0.1, 0.3, 0.16) if roses else Color(0.16, 0.38, 0.2); leaf.roughness = 0.9
	var snowm := StandardMaterial3D.new(); snowm.albedo_color = Color(0.92, 0.94, 1.0); snowm.roughness = 0.95
	for k in 3:                                                            # a few lumps make a bush
		var m := MeshInstance3D.new(); var sm := SphereMesh.new()
		var r := size * rng.randf_range(0.42, 0.55)
		sm.radius = r; sm.height = r * 1.6; sm.material = leaf
		m.mesh = sm; m.position = Vector3(rng.randf_range(-0.3, 0.3) * size, r * 0.7, rng.randf_range(-0.3, 0.3) * size)
		b.add_child(m)
		var cap := MeshInstance3D.new(); var cm := SphereMesh.new(); cm.radius = r * 0.75; cm.height = r * 0.5; cm.material = snowm
		cap.mesh = cm; cap.position = m.position + Vector3(0, r * 0.62, 0); b.add_child(cap)
	if roses:
		var red := StandardMaterial3D.new(); red.albedo_color = Color(0.82, 0.06, 0.14); red.roughness = 0.5
		red.emission_enabled = true; red.emission = Color(0.3, 0.0, 0.02)
		for k in 9:
			var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.07 * size; fm.height = 0.1 * size; fm.material = red
			f.mesh = fm
			var a := rng.randf() * TAU
			f.position = Vector3(cos(a) * 0.45 * size, rng.randf_range(0.35, 0.85) * size, sin(a) * 0.45 * size)
			b.add_child(f)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = size * 0.5; sh.height = size * 0.9
	cs.shape = sh; cs.position.y = size * 0.45
	b.add_child(cs)
	add_child(b)


## A stone statue of one of the townsfolk on a plinth.
func _statue(who: String, at: Vector3, turn: float, tall: float, plaque := "") -> void:
	var b := StaticBody3D.new(); b.position = at; b.rotation.y = turn
	var stone := Mats.stone()
	Architecture._box(b, Vector3(1.3, 0.7, 1.3), Vector3(0, 0.35, 0), stone)
	var path := "res://assets/models/folk/%s.glb" % who
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		m.scale = Vector3.ONE * tall
		m.position.y = 0.7
		b.add_child(m)
		var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.62, 0.63, 0.68); grey.roughness = 0.95
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = grey
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0] if m.find_children("*", "AnimationPlayer", true, false).size() > 0 else null
		if ap:
			ap.stop()
	if plaque != "":
		var l := Label3D.new(); l.text = plaque; l.font_size = 48; l.pixel_size = 0.006; l.outline_size = 8
		l.modulate = Color(0.95, 0.85, 0.5); l.position = Vector3(0, 0.4, 0.67)
		b.add_child(l)
	var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.3, 0.7 + tall, 1.3)
	cs.shape = sh; cs.position.y = (0.7 + tall) * 0.5
	b.add_child(cs)
	add_child(b)
	statues.append(b)
